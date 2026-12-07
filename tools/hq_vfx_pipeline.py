#!/usr/bin/env python3
"""
Pipeline Vẽ Lại VFX 2048x2048 Siêu Liên Mạch (Phương án A+ · 85 Chiêu · 568 Lượt Gemini).

Kiến trúc chống đứt mạch & bảo vệ 6 tab song song trên cùng 1 tài khoản (u/0 -> u/8 ?pageId=none):
  - Phạm vi: 28 Tuyệt Kỹ Dị Hỏa [X] (4 phase) + 57 Đấu Kỹ Lv.1 (4 phase) + 57 Đấu Kỹ Lv.20 Apex (4 phase, neo ảnh Lv.1)
             = 142 job x 4 phase = 568 lượt gọi Gemini.
  - Mốc Lv.5 / Lv.10 (từ Lv.1 mới) & Lv.15 (từ Lv.20 mới) được tái tạo 100% OFFLINE (0 quota) bằng Pillow.
  - Lập lịch cấp Chiêu (Job-Level Scheduling): 6 tab chạy 6 chiêu KHÁC NHAU. Bên trong 1 chiêu chạy tuần tự
    p1 -> p2 -> p3 -> p4; mỗi Phase mới BẮT BUỘC đính kèm file PNG Phase trước (upload_file theo pageId)
    và phải vượt cổng validate_2x2_phase_image() trước khi mở khóa sang Phase kế tiếp.
"""

from __future__ import annotations

import argparse
import base64
import json
import re
import sys
from pathlib import Path
from typing import Any

from PIL import Image

sys.dont_write_bytecode = True

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import process_skill_art as psa  # noqa: E402

PROJECT_DIR = psa.PROJECT_DIR
STAGING_DIR = TOOLS_DIR / "_staging"
HQ_RAW_DIR = STAGING_DIR / "hq_raw_v2"
QUEUE_PATH = STAGING_DIR / "hq_v2_queue.json"

GEMINI_ACCOUNTS = [
    f"https://gemini.google.com/u/{i}/app?pageId=none" for i in range(9)
]

DIRECTIONAL_BEHAVIORS = {
    "flame_wave", "flame_dash", "thunder_blink", "ice_dragon_lance",
    "wind_blade_wave", "poison_needles", "eternal_ruler_cleave", "toai_thach",
    "bat_cuc_bang", "flame_dragon_stun",
}

GROUND_ISO35_BEHAVIORS = {
    "flame_plaza_seal", "purifying_lotus_array", "glacier_domain", "wood_thorn_domain",
    "poison_fog_zone", "wind_cyclone_zone", "space_lock", "ocean_seal",
    "flame_lava_lotus_zone", "flame_slow_cloud", "flame_emperor_domain",
    "flame_blackhole_drain", "flame_yinyang_pull", "flame_pack_rush",
    "ten_golden_puppets", "yellow_springs_wrath", "flame_tsunami_shred",
}

SHIELD_HOLLOW_BEHAVIORS = {
    "flame_shield", "ice_shield", "wood_bark_shield", "flame_earth_shield",
    "flame_guard_aura", "flame_buff", "flame_buff_tier2", "flame_buff_tier3",
    "xiao_clan_crest", "thunder_overdrive", "wind_haste_buff",
    "woeful_poison_body", "flame_life_bloom", "flame_star_heal",
}

LAYOUT_CAMERA_RULES = {
    "directional": (
        "LOCKED CAMERA & LAYOUT [DIRECTIONAL 0°]: Fixed flat 2D horizontal side-view aiming strictly RIGHTWARD (0 degrees). "
        "Anchor emission slightly left-center; never clip weapon/beam/needle tip — keep >=10% pitch-black margin on all quadrant edges."
    ),
    "ground_iso35": (
        "LOCKED CAMERA & LAYOUT [2.5D ISOMETRIC 35°]: Fixed 35-degree tilted top-down perspective matching a ground ellipse (~1.0:0.56 width:height) "
        "with rising 3D energy pillars/runes/lotus/crystals anchored strictly at quadrant center (256, 256). NEVER switch to flat 90° top-down or pure horizontal side view."
    ),
    "hero_burst": (
        "LOCKED CAMERA & LAYOUT [HERO BURST 25-30°]: Fixed centered 2.5D frontal high-angle (~25-30° tilt), centered strictly at (256, 256). "
        "Keep exact motif geometry, scale anchor, and angle across every frame."
    ),
    "shield_hollow": (
        "LOCKED CAMERA & LAYOUT [SHIELD HOLLOW CENTER]: Fixed frontal protective aura/barrier circling a HOLLOW/TRANSPARENT CENTER space "
        "so a martial arts hero standing at center remains clearly visible, energy swirling around the perimeter."
    ),
}


def classify_layout(behavior: str, skill_id: str = "") -> str:
    if behavior in DIRECTIONAL_BEHAVIORS:
        return "directional"
    if behavior in GROUND_ISO35_BEHAVIORS:
        return "ground_iso35"
    if behavior in SHIELD_HOLLOW_BEHAVIORS:
        return "shield_hollow"
    if skill_id in ("toai_thach_chuong", "bat_cuc_bang"):
        return "directional"
    return "hero_burst"


def _make_anchored_phase_prompt(
    title: str,
    concept: str,
    colors: str,
    layout_kind: str,
    milestone_label: str,
    phase_idx: int,
    has_anchor_image: bool,
) -> str:
    cam_rule = LAYOUT_CAMERA_RULES[layout_kind]
    base_rules = (
        "Create ONE ultra-crisp 2D Xianxia anime/donghua RPG combat VFX sprite sheet (Battle Through The Heavens / Genshin Impact style) "
        "arranged in a clean seamless 2x2 grid (Top-Left, Top-Right, Bottom-Left, Bottom-Right = 4 sequential frames) "
        "strictly on a 100% solid unbroken pitch-black #000000 background. "
        "CRITICAL CONSTRAINTS: NO white borders, NO white frames, NO dividing grid lines, NO boxes, NO text, NO numbers, "
        "NO dark grey fog smudges, and keep >=10% unbroken black #000000 margin inside every quadrant. "
        f"{cam_rule} "
        f"Subject: '{title}' [{milestone_label}] — {concept}. Palette: {colors}."
    )
    if phase_idx == 1:
        anchor_note = (
            " Using the attached Lv.1 base skill image ONLY as motif, palette, and camera anchor, upgrade it dramatically into its supreme Emperor-tier Apex Lv.20 form "
            "(extra divine gold-white halo accents, denser celestial rune layers, grander climax aura) while keeping the EXACT SAME camera angle & subject identity. "
            if has_anchor_image
            else ""
        )
        return (
            f"{base_rules}{anchor_note}"
            "Part 1/4 — IGNITION & OPENING (Frames 1–4): "
            "Top-Left (Frame 1): sharp ~20% initial spark/sigil igniting cleanly at the fixed pivot center; "
            "Top-Right (Frame 2): ~45% expanding elemental ring/wind-up streaks; "
            "Bottom-Left (Frame 3): ~70% signature form rising/unfurling unmistakably; "
            "Bottom-Right (Frame 4): 85% complete recognizable structure poised to erupt into full peak."
        )
    if phase_idx == 2:
        return (
            f"{base_rules} "
            "Part 2/4 — PEAK ERUPTION (Frames 5–8) CONTINUING DIRECTLY FROM ATTACHED PART 1 IMAGE: "
            "Examine Frame 4 (Bottom-Right) of the attached 2x2 sheet and continue seamlessly with 100% IDENTICAL camera angle, fixed pivot center, brush lineweight, motif geometry, and palette. "
            "Top-Left (Frame 5): surges smoothly outward right after Frame 4 (~90% quadrant); "
            "Top-Right (Frame 6): full multi-layer elemental bloom/blades/pillars unleashed; "
            "Bottom-Left (Frame 7): blazing white-hot core peak explosion with crisp radial shockwaves; "
            "Bottom-Right (Frame 8): stabilizes at 88% full peak majesty beginning a smooth clockwise rotational energy flow into Part 3. DO NOT fade out yet."
        )
    if phase_idx == 3:
        return (
            f"{base_rules} "
            "Part 3/4 — SUSTAIN LOOP CLIMAX (Frames 9–12) CONTINUING DIRECTLY FROM ATTACHED PART 2 IMAGE: "
            "Examine Frame 8 (Bottom-Right) of the attached 2x2 sheet. Maintain 100% IDENTICAL camera angle, scale (~85-90%), and fixed pivot. "
            "Draw Frames 9–12 as a seamless LOOPABLE peak sustain cycle for 1–5 seconds of active presence: "
            "runes, petals, flames, and qi streams swirl continuously clockwise (30° -> 60° -> 90° -> wrapping cleanly back toward Frame 9) at constant blazing intensity. "
            "ABSOLUTELY NO disappearing, NO shrinking, NO empty frames, NO angle or creature switching."
        )
    return (
        f"{base_rules} "
        "Part 4/4 — GRACEFUL DISSIPATION (Frames 13–16) CONTINUING DIRECTLY FROM ATTACHED PART 3 IMAGE: "
        "Examine Frame 12 (Bottom-Right) of the attached 2x2 sheet with 100% IDENTICAL camera angle & pivot. "
        "Top-Left (Frame 13): core brightness dims smoothly as outer structures break into glowing energy ribbons; "
        "Top-Right (Frame 14): subject dissolves into swirling luminous embers/petals/shards drifting outward; "
        "Bottom-Left (Frame 15): sparse ~10% delicate fading sparks; "
        "Bottom-Right (Frame 16): almost vanished cleanly back into pure #000000 void. Never morph into a different object."
    )


def _skill_colors_desc(element_scope: str) -> str:
    return {
        "hoa": "blazing white-gold core (#FFF3B0), vivid scarlet-orange flame (#FF7B00), crimson ember edge (#9E2A2B)",
        "bang": "glacial white core (#E0FBFC), crystalline cyan-ice (#70D6FF), deep abyssal sapphire rim (#1D3557)",
        "loi": "blinding violet-white plasma core (#F8F7FF), electric amethyst lightning (#C77DFF), indigo shock edge (#4C1D95)",
        "phong": "emerald-white gale core (#ECFDF5), razor jade wind (#80ED99), deep teal vortex rim (#0F766E)",
        "doc": "toxic neon-lime core (#ECFCCB), venomous emerald mist (#84CC16), dark violet poison edge (#581C87)",
        "moc": "vital jade-white life core (#F0FDF4), radiant spring emerald (#4ADE80), ancient golden-wood aura (#15803D)",
        "shared": "radiant white-gold core (#FFF3B0), imperial amber-gold qi (#FFB703), crisp bronze-crimson outer edge (#9A3412)",
    }.get(element_scope, "radiant white-gold core, vivid elemental body, crisp dark-contrasted outer rim")


def build_queue(preserve_existing: bool = True, reset_all: bool = False) -> dict[str, Any]:
    skills_raw = json.loads(psa.SKILLS_JSON.read_text(encoding="utf-8"))["skills"]
    flames_raw = json.loads(psa.FLAMES_JSON.read_text(encoding="utf-8"))["flames"]

    prev_map: dict[str, dict[str, Any]] = {}
    prev_acc_idx = 0
    prev_tabs: dict[str, str | None] = {f"tab_{i}": None for i in range(6)}
    if preserve_existing and not reset_all and QUEUE_PATH.exists():
        old = json.loads(QUEUE_PATH.read_text(encoding="utf-8"))
        prev_acc_idx = int(old.get("active_account_idx", 0)) % len(GEMINI_ACCOUNTS)
        prev_tabs = old.get("tab_assignments", prev_tabs)
        for j in old.get("jobs", []):
            prev_map[j["id"]] = j

    jobs: list[dict[str, Any]] = []

    def _add_4phase_job(
        jid: str,
        kind: str,
        priority: int,
        title: str,
        concept: str,
        colors: str,
        layout_kind: str,
        milestone_label: str,
        out_rel: str,
        extra: dict[str, Any],
        depends_on: str = "",
        p1_anchor_rel: str = "",
    ) -> None:
        prev = prev_map.get(jid, {})
        prev_phases = prev.get("phases", {}) if isinstance(prev.get("phases"), dict) else {}
        phases: dict[str, Any] = {}
        for p_idx in (1, 2, 3, 4):
            pkey = str(p_idx)
            raw_rel = f"tools/_staging/hq_raw_v2/{jid}_p{p_idx}.png"
            anchor_rel = p1_anchor_rel if p_idx == 1 else f"tools/_staging/hq_raw_v2/{jid}_p{p_idx - 1}.png"
            prev_p = prev_phases.get(pkey, {}) if isinstance(prev_phases.get(pkey), dict) else {}
            p_done = bool(prev_p.get("done", False)) and (PROJECT_DIR / raw_rel).exists()
            phases[pkey] = {
                "prompt": _make_anchored_phase_prompt(
                    title=title,
                    concept=concept,
                    colors=colors,
                    layout_kind=layout_kind,
                    milestone_label=milestone_label,
                    phase_idx=p_idx,
                    has_anchor_image=bool(anchor_rel),
                ),
                "raw_path": raw_rel,
                "anchor_path": anchor_rel,
                "done": p_done,
                "retries": int(prev_p.get("retries", 0)),
                "last_error": str(prev_p.get("last_error", "")),
            }
        all_p_done = all(phases[str(k)]["done"] for k in (1, 2, 3, 4))
        job_rec: dict[str, Any] = {
            "id": jid,
            "kind": kind,
            "priority": priority,
            "layout": layout_kind,
            "out_rel": out_rel,
            "depends_on": depends_on,
            "phases": phases,
            "done": bool(prev.get("done", False)) and all_p_done and (PROJECT_DIR / out_rel).exists(),
        }
        job_rec.update(extra)
        jobs.append(job_rec)

    # Priority 1: 28 Tuyệt Kỹ Dị Hỏa [X] (28 x 4 = 112 lượt)
    for f in flames_raw:
        fid = f["id"]
        fsk = f.get("flame_skill", {})
        sname = fsk.get("name", f.get("name", fid))
        behav = str(fsk.get("behavior", "aoe"))
        layout_k = classify_layout(behav, f"fskill_{fid}")
        colors = f"blazing core {f.get('core_hex', '#FFF3B0')}, main body {f.get('mid_hex', '#FF7B00')}, outer rim {f.get('outer_hex', '#9E2A2B')}"
        concept = f"{f.get('name', fid)} signature art — {fsk.get('description', f.get('lotus_effect', ''))} (duration {fsk.get('vfx_duration', 2.5)}s)"
        _add_4phase_job(
            jid=f"flame_vfx_{fid}",
            kind="flame_vfx_2048",
            priority=1,
            title=sname,
            concept=concept,
            colors=colors,
            layout_kind=layout_k,
            milestone_label="Strange Flame [X] Ultimate",
            out_rel=f"assets/sprites/vfx/vfx_fskill_{fid}.png",
            extra={"flame_id": fid, "skill_id": f"fskill_{fid}"},
        )

    # Priority 2: 57 Đấu Kỹ Lv.1 Master (57 x 4 = 228 lượt)
    for s in skills_raw:
        sid = s["id"]
        sname = s.get("name", sid)
        behav = str(s.get("behavior", "melee_burst"))
        layout_k = classify_layout(behav, sid)
        colors = _skill_colors_desc(str(s.get("element_scope", "shared")))
        concept = f"{s.get('description', '')} (behavior: {behav}, radius: {s.get('radius_px', 120)}px, duration: {s.get('vfx_duration', 2.0)}s)"
        _add_4phase_job(
            jid=f"master_{sid}",
            kind="skill_master_2048",
            priority=2,
            title=sname,
            concept=concept,
            colors=colors,
            layout_kind=layout_k,
            milestone_label="Lv.1 Master Form",
            out_rel=f"assets/sprites/vfx/vfx_{sid}.png",
            extra={"skill_id": sid, "milestone": 1},
        )

    # Priority 3: 57 Đấu Kỹ Lv.20 Apex (57 x 4 = 228 lượt, phụ thuộc master_<sid> & neo Lv.1_p2.png)
    for s in skills_raw:
        sid = s["id"]
        sname = s.get("name", sid)
        behav = str(s.get("behavior", "melee_burst"))
        layout_k = classify_layout(behav, sid)
        colors = _skill_colors_desc(str(s.get("element_scope", "shared"))) + ", plus imperial celestial gold accents (#FFD166)"
        concept = f"{s.get('description', '')} — Evolved Apex Lv.20 form (denser sacred runes, celestial shockwaves, maximum grandeur)"
        _add_4phase_job(
            jid=f"apex_{sid}",
            kind="skill_apex_2048",
            priority=3,
            title=sname,
            concept=concept,
            colors=colors,
            layout_kind=layout_k,
            milestone_label="Lv.20 Emperor Apex Form",
            out_rel=f"assets/sprites/vfx/vfx_{sid}_lv20.png",
            extra={"skill_id": sid, "milestone": 20},
            depends_on=f"master_{sid}",
            p1_anchor_rel=f"tools/_staging/hq_raw_v2/master_{sid}_p2.png",
        )

    queue = {
        "version": "2.0",
        "accounts": GEMINI_ACCOUNTS,
        "active_account_idx": prev_acc_idx,
        "tab_assignments": prev_tabs,
        "jobs": jobs,
    }
    STAGING_DIR.mkdir(parents=True, exist_ok=True)
    HQ_RAW_DIR.mkdir(parents=True, exist_ok=True)
    QUEUE_PATH.write_text(json.dumps(queue, ensure_ascii=False, indent=2), encoding="utf-8")
    return queue


def load_queue() -> dict[str, Any]:
    if not QUEUE_PATH.exists():
        return build_queue()
    return json.loads(QUEUE_PATH.read_text(encoding="utf-8"))


def save_queue(q: dict[str, Any]) -> None:
    QUEUE_PATH.write_text(json.dumps(q, ensure_ascii=False, indent=2), encoding="utf-8")


def print_status(q: dict[str, Any]) -> None:
    acc_idx = int(q.get("active_account_idx", 0)) % len(GEMINI_ACCOUNTS)
    by_kind: dict[str, list[int]] = {}
    phases_done = 0
    phases_total = 0
    for j in q.get("jobs", []):
        k = j["kind"]
        st = by_kind.setdefault(k, [0, 0])
        st[1] += 1
        if j.get("done"):
            st[0] += 1
        for pinfo in j.get("phases", {}).values():
            phases_total += 1
            if pinfo.get("done"):
                phases_done += 1
    print(f"[HQv2Queue] active_account={GEMINI_ACCOUNTS[acc_idx]} (idx={acc_idx}/8) | phases={phases_done}/{phases_total}")
    for k, (d, tot) in by_kind.items():
        print(f"  {k:20s}: {d}/{tot} jobs done")


def _find_job(q: dict[str, Any], job_id: str) -> dict[str, Any] | None:
    for j in q.get("jobs", []):
        if j["id"] == job_id:
            return j
    return None


def _is_job_unlocked(q: dict[str, Any], job: dict[str, Any]) -> bool:
    dep_id = str(job.get("depends_on", ""))
    if not dep_id:
        return True
    dep = _find_job(q, dep_id)
    return bool(dep and dep.get("done"))


def _next_unlocked_phase_for_job(q: dict[str, Any], job: dict[str, Any]) -> dict[str, Any] | None:
    if job.get("done") or not _is_job_unlocked(q, job):
        return None
    phases = job.get("phases", {})
    for k_i in (1, 2, 3, 4):
        pk = str(k_i)
        pinfo = phases.get(pk, {})
        if not pinfo.get("done"):
            if k_i > 1 and not phases.get(str(k_i - 1), {}).get("done"):
                return None  # Strict lock: Phase k-1 must be done before Phase k
            anchor_rel = str(pinfo.get("anchor_path", ""))
            anchor_abs = str(PROJECT_DIR / anchor_rel) if anchor_rel else ""
            if anchor_rel and not Path(anchor_abs).exists():
                return None
            return {
                "job_id": job["id"],
                "kind": job["kind"],
                "layout": job.get("layout", "hero_burst"),
                "phase": pk,
                "raw_path": str(PROJECT_DIR / pinfo["raw_path"]),
                "anchor_path": anchor_abs,
                "out_rel": job.get("out_rel", ""),
                "prompt": pinfo["prompt"],
                "retries": int(pinfo.get("retries", 0)),
            }
    return None


def get_next_tab_jobs(q: dict[str, Any], num_tabs: int = 6) -> list[dict[str, Any]]:
    """
    Lập lịch an toàn theo cấp Chiêu (Job-Level Scheduling):
    - Mỗi tab (tab_0..tab_{N-1}) giữ ĐỘC QUYỀN 1 job riêng từ Phase 1 -> Phase 4.
    - Hai tab không bao giờ chạy cùng 1 chiêu; Phase k+1 không bao giờ được giao trước khi Phase k hoàn tất.
    """
    tabs: dict[str, str | None] = q.setdefault("tab_assignments", {f"tab_{i}": None for i in range(num_tabs)})
    acc_idx = int(q.get("active_account_idx", 0)) % len(GEMINI_ACCOUNTS)
    acc_url = GEMINI_ACCOUNTS[acc_idx]

    used_jobs: set[str] = set()
    # Giải phóng các tab đã xong job
    for ti in range(num_tabs):
        tkey = f"tab_{ti}"
        jid = tabs.get(tkey)
        if jid:
            jb = _find_job(q, jid)
            if jb is None or jb.get("done") or not _is_job_unlocked(q, jb):
                tabs[tkey] = None
            else:
                used_jobs.add(jid)

    # Cấp job mới cho những tab đang rảnh
    for ti in range(num_tabs):
        tkey = f"tab_{ti}"
        if tabs.get(tkey):
            continue
        for jb in q.get("jobs", []):
            jid = jb["id"]
            if jid in used_jobs or jb.get("done") or not _is_job_unlocked(q, jb):
                continue
            tabs[tkey] = jid
            used_jobs.add(jid)
            break

    save_queue(q)
    out: list[dict[str, Any]] = []
    for ti in range(num_tabs):
        tkey = f"tab_{ti}"
        jid = tabs.get(tkey)
        if not jid:
            continue
        jb = _find_job(q, jid)
        if jb is None:
            continue
        nxt = _next_unlocked_phase_for_job(q, jb)
        if nxt is not None:
            nxt["tab"] = ti
            nxt["account_idx"] = acc_idx
            nxt["account_url"] = acc_url
            out.append(nxt)
    return out


def decode_and_complete_phase(
    q: dict[str, Any],
    step_file: Path,
    job_id: str,
    phase: str,
    force_accept: bool = False,
) -> dict[str, Any]:
    txt = step_file.read_text(encoding="utf-8")
    m = re.search(r'"b64":\s*"([^"]+)"', txt)
    if not m:
        raise ValueError(f"No b64 payload found in {step_file}")
    img_bytes = base64.b64decode(m.group(1))

    target_job = _find_job(q, job_id)
    if target_job is None:
        raise KeyError(f"Job not found: {job_id}")
    pinfo = target_job["phases"][str(phase)]
    raw_abs = PROJECT_DIR / pinfo["raw_path"]
    raw_abs.parent.mkdir(parents=True, exist_ok=True)
    raw_abs.write_bytes(img_bytes)

    gate = psa.validate_2x2_phase_image(raw_abs, int(phase))
    retries = int(pinfo.get("retries", 0))
    if not gate["ok"] and not force_accept and retries < 2:
        pinfo["retries"] = retries + 1
        pinfo["last_error"] = gate["reason"]
        pinfo["done"] = False
        save_queue(q)
        return {
            "job_id": job_id,
            "phase": phase,
            "accepted": False,
            "retry_needed": True,
            "retries": pinfo["retries"],
            "gate": gate,
            "stitched": False,
        }

    pinfo["done"] = True
    pinfo["last_error"] = "" if gate["ok"] else f"forced_after_retries:{gate['reason']}"
    result: dict[str, Any] = {
        "job_id": job_id,
        "phase": phase,
        "accepted": True,
        "retry_needed": False,
        "raw_saved": str(raw_abs),
        "gate": gate,
        "stitched": False,
    }

    if all(p.get("done") for p in target_job["phases"].values()):
        parts = [PROJECT_DIR / target_job["phases"][str(k)]["raw_path"] for k in ("1", "2", "3", "4")]
        out_abs = PROJECT_DIR / target_job["out_rel"]
        rep = psa.stitch_four_2x2_to_vfx_4x4(parts, out_abs, bg_mode="black", cell_px=512, crisp_alpha=True, sharpen=True)
        target_job["done"] = True
        result["stitched"] = True
        result["report"] = rep
        if target_job["kind"] in ("skill_master_2048", "skill_apex_2048"):
            sid = str(target_job.get("skill_id", ""))
            if sid:
                psa.build_offline_milestones(sid)
                result["offline_milestones_updated"] = sid

    save_queue(q)
    return result


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init-queue", action="store_true")
    ap.add_argument("--reset-queue", action="store_true")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--next-tab-jobs", type=int, default=0)
    ap.add_argument("--next-compact", type=int, default=0)
    ap.add_argument("--rotate-account", action="store_true")
    ap.add_argument("--set-account", type=int, default=-1)
    ap.add_argument("--decode-step", default="")
    ap.add_argument("--decode-multi", nargs="+", default=[])
    ap.add_argument("--job", default="")
    ap.add_argument("--phase", default="1")
    ap.add_argument("--force-accept", action="store_true")
    args = ap.parse_args()

    if args.init_queue or args.reset_queue:
        q = build_queue(preserve_existing=(not args.reset_queue), reset_all=args.reset_queue)
        print_status(q)
        return 0

    q = load_queue()
    if args.set_account >= 0:
        q["active_account_idx"] = args.set_account % len(GEMINI_ACCOUNTS)
        save_queue(q)
        print(f"[HQv2Queue] Set account -> {GEMINI_ACCOUNTS[q['active_account_idx']]}")
        return 0

    if args.rotate_account:
        q["active_account_idx"] = (int(q.get("active_account_idx", 0)) + 1) % len(GEMINI_ACCOUNTS)
        save_queue(q)
        print(f"[HQv2Queue] Rotated account -> {GEMINI_ACCOUNTS[q['active_account_idx']]}")
        return 0

    if args.decode_multi:
        steps_root = Path(args.decode_step) if args.decode_step else None
        for spec in args.decode_multi:
            parts_s = spec.split(":")
            if len(parts_s) != 3:
                raise ValueError(f"Expected step_path_or_id:job_id:phase, got {spec}")
            sp_str, jid_s, ph_s = parts_s
            sp_path = (steps_root / sp_str / "output.txt") if (steps_root is not None and sp_str.isdigit()) else Path(sp_str)
            res = decode_and_complete_phase(q, sp_path, jid_s, ph_s, force_accept=args.force_accept)
            print(json.dumps(res, ensure_ascii=False))
        print_status(q)
        nxt = get_next_tab_jobs(q, 6)
        compact = [
            {"tab": b["tab"], "job_id": b["job_id"], "phase": b["phase"], "anchor_path": b["anchor_path"], "prompt": b["prompt"]}
            for b in nxt
        ]
        print(json.dumps(compact, ensure_ascii=False, separators=(",", ":")))
        return 0

    if args.decode_step:
        if not args.job:
            ap.print_help()
            return 2
        res = decode_and_complete_phase(q, Path(args.decode_step), args.job, args.phase, force_accept=args.force_accept)
        print(json.dumps(res, ensure_ascii=False))
        return 0

    if args.next_tab_jobs > 0:
        nxt = get_next_tab_jobs(q, args.next_tab_jobs)
        print(json.dumps(nxt, ensure_ascii=False, indent=2))
        return 0

    if args.next_compact > 0:
        nxt = get_next_tab_jobs(q, args.next_compact)
        compact = [
            {"tab": b["tab"], "job_id": b["job_id"], "phase": b["phase"], "anchor_path": b["anchor_path"], "prompt": b["prompt"]}
            for b in nxt
        ]
        print(json.dumps(compact, ensure_ascii=False, separators=(",", ":")))
        return 0

    print_status(q)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
