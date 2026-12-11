#!/usr/bin/env python3
"""
Local HTTP Server for the Standalone Walk-Grid Alignment Studio (all 137 DauPhaMMO maps).

Staging-first workflow:
  - Drafts save safely to tools/_staging/walk_grids_draft/<map_id>.json (and <map_id>_entities.json)
  - Official promotion copies validated drafts into data/walk_grids/<map_id>.json and source map JSONs.

Usage:
  python -B tools/walk_grid_server.py --port 8765
"""

from __future__ import annotations

import argparse
import json
import math
import shutil
import sys
import urllib.error
import urllib.parse
import urllib.request
from collections import deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
WALK_GRIDS_DIR = ROOT / "data" / "walk_grids"
STAGING_DRAFT_DIR = TOOLS_DIR / "_staging" / "walk_grids_draft"
EDITOR_HTML = TOOLS_DIR / "walk_grid_editor.html"

VALID_CHARS = set(".#~BqezcQEZC")

sys.path.insert(0, str(TOOLS_DIR))
import enrich_map_layouts as eml  # noqa: E402
import audit_map_walkability as amw  # noqa: E402
import patch_walkgrid as pw  # noqa: E402


def draft_grid_path(mid: str) -> Path:
    return STAGING_DRAFT_DIR / f"{mid}.json"


def draft_entities_path(mid: str) -> Path:
    return STAGING_DRAFT_DIR / f"{mid}_entities.json"


def has_draft_for(mid: str) -> bool:
    return draft_grid_path(mid).exists() or draft_entities_path(mid).exists()


def _extract_entities_dict(zd: dict[str, Any], sz: list[int]) -> dict[str, Any]:
    return {
        "default_spawn": list(zd.get("default_spawn", [sz[0] * 0.5, sz[1] * 0.5])),
        "portals": [
            {"id": str(p.get("id", f"portal#{i}")), "pos": list(p.get("pos", []))}
            for i, p in enumerate(zd.get("portals", []))
            if isinstance(p, dict) and len(p.get("pos", [])) >= 2
        ],
        "npcs": [
            {"id": str(n.get("id", f"npc#{i}")), "name": str(n.get("name", "")), "pos": list(n.get("pos", []))}
            for i, n in enumerate(zd.get("npcs", []))
            if isinstance(n, dict) and len(n.get("pos", [])) >= 2
        ],
        "spawns": [
            {"id": str(s.get("enemy_id", s.get("id", f"mob#{i}"))), "pos": list(s.get("pos", []))}
            for i, s in enumerate(zd.get("spawns", []))
            if isinstance(s, dict) and len(s.get("pos", [])) >= 2
        ],
    }


def build_map_catalog() -> list[dict[str, Any]]:
    prop_radii, arena_col_specs, vol1_specs = amw.parse_mmo_database_constants()
    vol1_id_set = {v["id"] for v in vol1_specs}
    entries = eml.iter_all_map_files_and_entries(include_world_maps=True)
    catalog: list[dict[str, Any]] = []

    def add_entry(cat: str, zid: str, zd: dict[str, Any], source_file: str) -> None:
        sz = zd.get("size", [2560, 1600])
        sz_i = [int(sz[0]), int(sz[1])]
        ents = _extract_entities_dict(zd, sz_i)
        props_out = []
        for pr in zd.get("props", []):
            if isinstance(pr, dict) and len(pr.get("pos", [])) >= 2:
                rad = float(prop_radii.get(str(pr.get("type", "")), 0.0))
                if rad > 0.0:
                    props_out.append({"type": str(pr.get("type", "")), "pos": list(pr.get("pos", [])), "r": rad})
        catalog.append({
            "id": zid,
            "name": zd.get("name", zid),
            "category": cat,
            "size": sz_i,
            "bg_rel": str(zd.get("full_map_bg", "")).replace("res://", ""),
            "source_file": source_file,
            "vol1": (cat == "WorldMap" and zid in vol1_id_set),
            "has_draft": has_draft_for(zid),
            "props": props_out,
            **ents,
        })

    for fpath, _root, key_name, maps_dict in entries:
        cat = "MMO" if (key_name == "zones" or "canon_expansion" in str(fpath)) else "WorldMap"
        rel_src = str(fpath.relative_to(ROOT))
        for zid, zd in maps_dict.items():
            if isinstance(zd, dict):
                add_entry(cat, zid, zd, rel_src)
    for cat, zid, zd in amw.build_arena_zone_defs(arena_col_specs):
        add_entry(cat, zid, zd, "")
    return catalog


CATALOG_CACHE: list[dict[str, Any]] = []
CATALOG_BY_ID: dict[str, dict[str, Any]] = {}


def reload_catalog() -> int:
    global CATALOG_CACHE, CATALOG_BY_ID
    CATALOG_CACHE = build_map_catalog()
    CATALOG_BY_ID = {m["id"]: m for m in CATALOG_CACHE}
    return len(CATALOG_CACHE)


reload_catalog()
PROP_RADII_CACHE, _, _ = amw.parse_mmo_database_constants()


def load_effective_entities(mid: str, source: str = "auto") -> tuple[dict[str, Any], bool]:
    meta = CATALOG_BY_ID[mid]
    official_ents = {
        "default_spawn": list(meta["default_spawn"]),
        "portals": [dict(p, pos=list(p["pos"])) for p in meta["portals"]],
        "npcs": [dict(n, pos=list(n["pos"])) for n in meta["npcs"]],
        "spawns": [dict(s, pos=list(s["pos"])) for s in meta["spawns"]],
    }
    de_p = draft_entities_path(mid)
    if source != "official" and de_p.exists():
        return json.loads(de_p.read_text("utf-8")), True
    return official_ents, False


def validate_grid_payload(payload: dict[str, Any]) -> tuple[int, int, int, list[str]]:
    rows_data = payload["rows_data"]
    cols = int(payload["cols"])
    rows = int(payload["rows"])
    ts = int(payload.get("tile_size", 16))
    if cols <= 0 or rows <= 0 or ts not in (16, 32):
        raise ValueError("Invalid grid dimensions or tile_size")
    if not isinstance(rows_data, list) or len(rows_data) != rows:
        raise ValueError("rows_data row count mismatch")
    cleaned: list[str] = []
    for r in rows_data:
        rs = str(r)
        if len(rs) != cols:
            raise ValueError("Row length mismatch")
        bad_ch = set(rs) - VALID_CHARS
        if bad_ch:
            raise ValueError(f"Unsupported tile chars: {sorted(bad_ch)}")
        cleaned.append(rs)
    return ts, cols, rows, cleaned


def evaluate_entities_and_nudge(
    mid: str,
    wg: dict[str, Any],
    ents: dict[str, Any],
    do_nudge: bool = False,
) -> tuple[list[dict[str, Any]], dict[str, Any]]:
    """Check entity overlap & 8-way BFS reachability; optionally compute shore nudges."""
    meta = CATALOG_BY_ID[mid]
    w, h = float(meta["size"][0]), float(meta["size"][1])
    zd_stub: dict[str, Any] = {
        "id": mid,
        "size": [w, h],
        "default_spawn": ents["default_spawn"],
        "portals": ents["portals"],
        "npcs": ents["npcs"],
        "spawns": [{"enemy_id": s["id"], "pos": s["pos"]} for s in ents["spawns"]],
        "props": meta.get("props", []),
    }
    cols = int(wg["cols"])
    rows = int(wg["rows"])
    ts = float(wg["tile_size"])
    rows_data = wg["rows_data"]

    def is_open_cell(x: int, y: int) -> bool:
        return 0 <= x < cols and 0 <= y < rows and rows_data[y][x] in (".", "B")

    def find_safe(px: float, py: float, radius: float, reachable: set[tuple[int, int]] | None) -> list[int] | None:
        bx = max(0, min(cols - 1, int(px // ts)))
        by = max(0, min(rows - 1, int(py // ts)))
        best: tuple[float, list[int]] | None = None
        for rad in range(max(cols, rows)):
            for dy in range(-rad, rad + 1):
                for dx in range(-rad, rad + 1):
                    if max(abs(dx), abs(dy)) != rad:
                        continue
                    nx, ny = bx + dx, by + dy
                    if not is_open_cell(nx, ny):
                        continue
                    if reachable is not None and (nx, ny) not in reachable:
                        continue
                    cx, cy = (nx + 0.5) * ts, (ny + 0.5) * ts
                    if amw.point_state(zd_stub, PROP_RADII_CACHE, cx, cy, radius, True, False, wg) == "walkable":
                        d = math.hypot(cx - px, cy - py)
                        if best is None or d < best[0]:
                            best = (d, [int(round(cx)), int(round(cy))])
            if best is not None:
                return best[1]
        return None

    dsp = ents["default_spawn"]
    sx = max(0, min(cols - 1, int(float(dsp[0]) // ts)))
    sy = max(0, min(rows - 1, int(float(dsp[1]) // ts)))
    if not is_open_cell(sx, sy):
        sd = find_safe(float(dsp[0]), float(dsp[1]), 14.0, None)
        if sd:
            sx, sy = int(sd[0] // ts), int(sd[1] // ts)

    oob_c = max(1, int(math.ceil(96.0 / ts)))
    vis: set[tuple[int, int]] = set()
    if is_open_cell(sx, sy):
        q = deque([(sx, sy)])
        vis.add((sx, sy))
        while q:
            cx, cy = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                nx, ny = cx + dx, cy + dy
                if nx < oob_c or nx >= cols - oob_c or ny < oob_c or ny >= rows - oob_c:
                    continue
                if (nx, ny) in vis or not is_open_cell(nx, ny):
                    continue
                if dx != 0 and dy != 0 and not (is_open_cell(cx + dx, cy) and is_open_cell(cx, cy + dy)):
                    continue
                vis.add((nx, ny))
                q.append((nx, ny))

    trapped: list[dict[str, Any]] = []
    updated_ents = {
        "default_spawn": list(dsp),
        "portals": [dict(p, pos=list(p["pos"])) for p in ents["portals"]],
        "npcs": [dict(n, pos=list(n["pos"])) for n in ents["npcs"]],
        "spawns": [dict(s, pos=list(s["pos"])) for s in ents["spawns"]],
    }

    def chk_point(kind: str, idx_i: int, eid: str, pos: list[float], rad: float) -> None:
        px_v, py_v = float(pos[0]), float(pos[1])
        st = amw.point_state(zd_stub, PROP_RADII_CACHE, px_v, py_v, rad, True, False, wg)
        tc = (max(0, min(cols - 1, int(px_v // ts))), max(0, min(rows - 1, int(py_v // ts))))
        if st != "walkable" or tc not in vis:
            safe = find_safe(px_v, py_v, rad + 2.0, vis)
            trapped.append({"kind": kind, "index": idx_i, "id": eid, "pos": [px_v, py_v], "reason": st if st != "walkable" else "unreachable", "suggested": safe})
            if do_nudge and safe:
                if kind == "default_spawn":
                    updated_ents["default_spawn"] = safe
                elif kind == "portal":
                    updated_ents["portals"][idx_i]["pos"] = safe
                elif kind == "npc":
                    updated_ents["npcs"][idx_i]["pos"] = safe
                elif kind == "spawn":
                    updated_ents["spawns"][idx_i]["pos"] = safe

    chk_point("default_spawn", 0, "default_spawn", dsp, 16.0)
    for i, p in enumerate(ents["portals"]):
        chk_point("portal", i, p["id"], p["pos"], 12.0)
    for i, n in enumerate(ents["npcs"]):
        chk_point("npc", i, n["id"], n["pos"], 10.0)
    for i, s in enumerate(ents["spawns"]):
        chk_point("spawn", i, s["id"], s["pos"], 10.0)

    return trapped, updated_ents


def _promote_single_map(mid: str, force: bool = False) -> tuple[bool, dict[str, Any]]:
    dg = draft_grid_path(mid)
    de = draft_entities_path(mid)
    official_gp = WALK_GRIDS_DIR / f"{mid}.json"

    wg = json.loads(dg.read_text("utf-8")) if dg.exists() else json.loads(official_gp.read_text("utf-8"))
    ents, has_ent_draft = load_effective_entities(mid, "auto")
    trapped, _ = evaluate_entities_and_nudge(mid, wg, ents, do_nudge=False)
    if trapped and not force:
        return False, {"ok": False, "needs_confirm": True, "trapped": trapped, "error": f"{len(trapped)} thực thể đang nằm trên vật cản/không tới được."}

    if dg.exists():
        WALK_GRIDS_DIR.mkdir(parents=True, exist_ok=True)
        shutil.copy2(dg, official_gp)
        dg.unlink()

    if has_ent_draft:
        # Persist entity coordinates cleanly into source map JSON
        entries = eml.iter_all_map_files_and_entries(include_world_maps=True)
        for fpath, root_dict, _key_name, maps_dict in entries:
            if mid not in maps_dict or not isinstance(maps_dict[mid], dict):
                continue
            zd = maps_dict[mid]
            zd["default_spawn"] = [int(round(ents["default_spawn"][0])), int(round(ents["default_spawn"][1]))]
            for i, p_item in enumerate(zd.get("portals", [])):
                if isinstance(p_item, dict) and i < len(ents["portals"]):
                    p_item["pos"] = [int(round(ents["portals"][i]["pos"][0])), int(round(ents["portals"][i]["pos"][1]))]
            for i, n_item in enumerate(zd.get("npcs", [])):
                if isinstance(n_item, dict) and i < len(ents["npcs"]):
                    n_item["pos"] = [int(round(ents["npcs"][i]["pos"][0])), int(round(ents["npcs"][i]["pos"][1]))]
            for i, s_item in enumerate(zd.get("spawns", [])):
                if isinstance(s_item, dict) and i < len(ents["spawns"]):
                    s_item["pos"] = [int(round(ents["spawns"][i]["pos"][0])), int(round(ents["spawns"][i]["pos"][1]))]
            fpath.write_text(json.dumps(root_dict, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            break
        # Refresh in-memory catalog entry
        CATALOG_BY_ID[mid]["default_spawn"] = list(ents["default_spawn"])
        CATALOG_BY_ID[mid]["portals"] = ents["portals"]
        CATALOG_BY_ID[mid]["npcs"] = ents["npcs"]
        CATALOG_BY_ID[mid]["spawns"] = ents["spawns"]
        if de.exists():
            de.unlink()

    CATALOG_BY_ID[mid]["has_draft"] = has_draft_for(mid)
    return True, {"ok": True, "id": mid, "has_draft": False, "trapped_count": len(trapped)}


def promote_all_drafts(force: bool = False) -> tuple[list[str], list[dict[str, Any]]]:
    promoted: list[str] = []
    blocked: list[dict[str, Any]] = []
    for m in CATALOG_CACHE:
        mid = m["id"]
        if not has_draft_for(mid):
            continue
        ok, res = _promote_single_map(mid, force=force)
        if ok:
            promoted.append(mid)
        else:
            blocked.append({"id": mid, "trapped": res.get("trapped", [])})
    return promoted, blocked


class WalkGridHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
        pass

    def _send_json(self, code: int, obj: Any) -> None:
        body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _read_json_body(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length)
        return json.loads(raw.decode("utf-8"))

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path
        qs = urllib.parse.parse_qs(parsed.query)
        if path in ("/", "/index.html"):
            data = EDITOR_HTML.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        if path == "/api/maps":
            for m in CATALOG_CACHE:
                m["has_draft"] = has_draft_for(m["id"])
            self._send_json(200, {"maps": CATALOG_CACHE})
            return
        if path.startswith("/api/grid/"):
            mid = urllib.parse.unquote(path[len("/api/grid/"):])
            if mid not in CATALOG_BY_ID:
                self._send_json(404, {"error": f"Unknown map {mid}"})
                return
            source_pref = str(qs.get("source", ["auto"])[0])
            dg = draft_grid_path(mid)
            og = WALK_GRIDS_DIR / f"{mid}.json"
            use_draft_grid = (source_pref != "official") and dg.exists()
            gp = dg if use_draft_grid else og
            if not gp.exists():
                self._send_json(404, {"error": f"Missing grid for {mid}"})
                return
            wg = json.loads(gp.read_text("utf-8"))
            ents, has_ent_draft = load_effective_entities(mid, source_pref)
            trapped, _ = evaluate_entities_and_nudge(mid, wg, ents, do_nudge=False)
            wg["source"] = "draft" if use_draft_grid else "official"
            wg["has_grid_draft"] = dg.exists()
            wg["has_entity_draft"] = has_ent_draft
            wg["has_draft"] = has_draft_for(mid)
            wg["entities"] = ents
            wg["trapped"] = trapped
            self._send_json(200, wg)
            return
        if path.startswith("/api/png/"):
            mid = urllib.parse.unquote(path[len("/api/png/"):])
            meta = CATALOG_BY_ID.get(mid)
            if not meta or not meta.get("bg_rel"):
                self._send_json(404, {"error": "Missing map PNG"})
                return
            p = ROOT / meta["bg_rel"]
            if not p.exists():
                self._send_json(404, {"error": f"File not found: {p}"})
                return
            data = p.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "image/png")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        self._send_json(404, {"error": "Not found"})

    def do_DELETE(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path
        if path.startswith("/api/grid/") and path.endswith("/draft"):
            mid = urllib.parse.unquote(path[len("/api/grid/"):-len("/draft")])
            if mid not in CATALOG_BY_ID:
                self._send_json(404, {"error": f"Unknown map {mid}"})
                return
            if draft_grid_path(mid).exists():
                draft_grid_path(mid).unlink()
            if draft_entities_path(mid).exists():
                draft_entities_path(mid).unlink()
            CATALOG_BY_ID[mid]["has_draft"] = False
            self._send_json(200, {"ok": True, "id": mid, "has_draft": False})
            return
        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path
        if path == "/api/reload":
            cnt = reload_catalog()
            self._send_json(200, {"ok": True, "maps": cnt})
            return
        if path == "/api/promote_all":
            body = self._read_json_body()
            force = bool(body.get("force", False))
            promoted, blocked = promote_all_drafts(force=force)
            self._send_json(200, {"ok": len(blocked) == 0, "promoted": promoted, "blocked": blocked})
            return

        if path.startswith("/api/entities/") and path.endswith("/draft"):
            mid = urllib.parse.unquote(path[len("/api/entities/"):-len("/draft")])
            if mid not in CATALOG_BY_ID:
                self._send_json(404, {"error": f"Unknown map {mid}"})
                return
            try:
                ents = self._read_json_body()
                if "default_spawn" not in ents or len(ents["default_spawn"]) < 2:
                    raise ValueError("Invalid default_spawn")
                STAGING_DRAFT_DIR.mkdir(parents=True, exist_ok=True)
                draft_entities_path(mid).write_text(json.dumps(ents, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
                CATALOG_BY_ID[mid]["has_draft"] = True
                self._send_json(200, {"ok": True, "id": mid, "has_draft": True})
            except Exception as exc:
                self._send_json(400, {"error": str(exc)})
            return

        if path.startswith("/api/grid/"):
            rest = path[len("/api/grid/"):]
            parts = rest.split("/")
            mid = urllib.parse.unquote(parts[0])
            action = parts[1] if len(parts) > 1 else "draft"
            if mid not in CATALOG_BY_ID:
                self._send_json(404, {"error": f"Unknown map {mid}"})
                return

            if action == "promote":
                body = self._read_json_body()
                ok, res = _promote_single_map(mid, force=bool(body.get("force", False)))
                self._send_json(200 if ok else 409, res)
                return

            try:
                payload = self._read_json_body()
                ts, cols, rows, cleaned = validate_grid_payload(payload)
            except Exception as exc:
                self._send_json(400, {"error": str(exc)})
                return

            wg_obj = {"id": mid, "tile_size": ts, "cols": cols, "rows": rows, "rows_data": cleaned}

            if action == "auto_bevel":
                grid_mat = [list(r) for r in cleaned]
                changed = pw._auto_bevel_grid(grid_mat, cols, rows)
                wg_obj["rows_data"] = ["".join(r) for r in grid_mat]
                self._send_json(200, {"ok": True, "changed": changed, **wg_obj})
                return

            if action == "nudge_trapped":
                ents = payload.get("entities")
                if not isinstance(ents, dict):
                    ents, _ = load_effective_entities(mid, "auto")
                trapped, updated_ents = evaluate_entities_and_nudge(mid, wg_obj, ents, do_nudge=True)
                self._send_json(200, {"ok": True, "nudged_count": len(trapped), "entities": updated_ents})
                return

            if action == "draft":
                STAGING_DRAFT_DIR.mkdir(parents=True, exist_ok=True)
                draft_grid_path(mid).write_text(json.dumps(wg_obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
                if isinstance(payload.get("entities"), dict):
                    draft_entities_path(mid).write_text(json.dumps(payload["entities"], ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
                ents, _ = load_effective_entities(mid, "auto")
                trapped, _ = evaluate_entities_and_nudge(mid, wg_obj, ents, do_nudge=False)
                CATALOG_BY_ID[mid]["has_draft"] = True
                self._send_json(200, {"ok": True, "id": mid, "has_draft": True, "source": "draft", "trapped": trapped})
                return

            self._send_json(404, {"error": f"Unknown grid action '{action}'"})
            return

        self._send_json(404, {"error": "Not found"})


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--promote-all", action="store_true", help="Promote all pending drafts from staging and exit")
    ap.add_argument("--reload-server", action="store_true", help="Ask running WalkGridStudio server to reload map catalog")
    args = ap.parse_args()
    if args.reload_server:
        try:
            req = urllib.request.Request(f"http://{args.host}:{args.port}/api/reload", data=b"{}", method="POST")
            with urllib.request.urlopen(req, timeout=2.0) as resp:
                data = json.loads(resp.read().decode("utf-8"))
                print(f"[WalkGridStudio HTTP] Reloaded catalog={data.get('maps', 0)} maps", flush=True)
        except urllib.error.URLError:
            pass
        return 0
    if args.promote_all:
        try:
            req = urllib.request.Request(
                f"http://{args.host}:{args.port}/api/promote_all",
                data=b'{"force":true}',
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=2.0) as resp:
                data = json.loads(resp.read().decode("utf-8"))
                promoted = data.get("promoted", [])
                blocked = data.get("blocked", [])
                print(f"[WalkGridStudio HTTP] Promoted={len(promoted)} drafts | Blocked={len(blocked)}", flush=True)
                return 0 if not blocked else 1
        except urllib.error.URLError:
            pass
        promoted, blocked = promote_all_drafts(force=True)
        print(f"[WalkGridStudio] Promoted={len(promoted)} drafts | Blocked={len(blocked)}", flush=True)
        return 0 if not blocked else 1
    srv = ThreadingHTTPServer((args.host, args.port), WalkGridHandler)
    print(f"[WalkGridStudio] Serving {len(CATALOG_CACHE)} maps at http://{args.host}:{args.port}/", flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
