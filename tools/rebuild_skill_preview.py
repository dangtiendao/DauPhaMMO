#!/usr/bin/env python3
"""
Tự động đóng gói trang Preview Studio:
    tools/skill_vfx_preview.html

Cách dùng:
    python -B tools/rebuild_skill_preview.py
    python -B tools/rebuild_skill_preview.py --focus player/cast_palm
    python -B tools/rebuild_skill_preview.py --focus skill/toai_thach_chuong
    python -B tools/rebuild_skill_preview.py --focus flame/di_hoa_19_thanh_lien
"""

from __future__ import annotations

import argparse
import base64
import json
import sys
from pathlib import Path
from typing import Any

sys.dont_write_bytecode = True

TOOLS_DIR = Path(__file__).resolve().parent
PROJECT_DIR = TOOLS_DIR.parent
STATE_PATH = TOOLS_DIR / "skill_upgrade_state.json"
HTML_PATH = TOOLS_DIR / "skill_vfx_preview.html"


def res_to_abs(p: str) -> Path | None:
    if not p:
        return None
    if p.startswith("res://"):
        rel = p[6:].lstrip("/")
        fp = PROJECT_DIR / rel
    else:
        fp = PROJECT_DIR / p
    return fp if fp.exists() else None


def file_b64(p: Path | None) -> str:
    if p is None or not p.exists():
        return ""
    raw = p.read_bytes()
    ext = p.suffix.lower().lstrip(".") or "png"
    if ext == "jpg":
        ext = "jpeg"
    return f"data:image/{ext};base64,{base64.b64encode(raw).decode('ascii')}"


def res_to_rel_url(p: str) -> str:
    """Trả về URL tương đối tính từ tools/skill_vfx_preview.html kèm mtime để tránh bloat base64."""
    fp = res_to_abs(p)
    if fp is None:
        return ""
    rel = fp.relative_to(PROJECT_DIR).as_posix()
    mtime = int(fp.stat().st_mtime)
    return f"../{rel}?t={mtime}"


def build_payload(focus_override: str = "") -> dict[str, Any]:
    if not STATE_PATH.exists():
        import process_skill_art as psa  # noqa: E402
        state = psa.init_state()
    else:
        state = json.loads(STATE_PATH.read_text(encoding="utf-8"))

    if focus_override and "/" in focus_override:
        k, iid = focus_override.split("/", 1)
        state["active_focus"] = {"kind": k, "id": iid}
        STATE_PATH.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")

    player_idle_b64 = file_b64(res_to_abs("res://assets/sprites/player/tieu_viem_idle.png"))

    player_poses = []
    for p in state.get("player_poses", []):
        sheet_p = res_to_abs(p.get("sheet_path", ""))
        leg_p = res_to_abs(p.get("legacy_backup", ""))
        item = dict(p)
        item["has_new"] = sheet_p is not None
        item["sheet_b64"] = file_b64(sheet_p)
        item["legacy_b64"] = file_b64(leg_p)
        player_poses.append(item)

    skills = []
    for s in state.get("skills", []):
        sid = s.get("id", "")
        ic_p = res_to_abs(s.get("icon_path", ""))
        vfx_p = res_to_abs(s.get("vfx_path", ""))
        leg_p = res_to_abs(s.get("legacy_backup", ""))
        item = dict(s)
        item["has_vfx_new"] = vfx_p is not None
        item["icon_b64"] = file_b64(ic_p)
        item["legacy_b64"] = file_b64(leg_p)
        item["vfx_b64"] = res_to_rel_url(s.get("vfx_path", ""))
        tiers: dict[str, str] = {"lv1": item["vfx_b64"]}
        ready_tiers: list[int] = [1] if vfx_p is not None else []
        for mlv in (5, 10, 15, 20):
            mp_str = f"res://assets/sprites/vfx/vfx_{sid}_lv{mlv}.png"
            m_url = res_to_rel_url(mp_str)
            tiers[f"lv{mlv}"] = m_url
            if m_url:
                ready_tiers.append(mlv)
        item["vfx_tiers"] = tiers
        item["ready_tiers"] = ready_tiers
        skills.append(item)

    flames = []
    for f in state.get("flames", []):
        vfx_p = res_to_abs(f.get("vfx_path", ""))
        item = dict(f)
        item["has_vfx_new"] = vfx_p is not None
        item["vfx_b64"] = file_b64(vfx_p)
        flames.append(item)

    return {
        "active_focus": state.get("active_focus", {"kind": "player", "id": "cast_palm"}),
        "player_idle_b64": player_idle_b64,
        "player_poses": player_poses,
        "skills": skills,
        "flames": flames,
    }


HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<title>DauPhaMMO — Skill, Flame & Cast Animation Studio</title>
<style>
  :root {
    --bg: #080d14;
    --panel: #0f1722;
    --panel2: #152030;
    --border: #2c415c;
    --gold: #ffd166;
    --jade: #2ec4b6;
    --text: #e2e8f0;
    --muted: #94a3b8;
    --ok: #22c55e;
    --review: #f59e0b;
    --redraw: #ef4444;
    --pending: #475569;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0; font-family: "Segoe UI", system-ui, sans-serif;
    background: radial-gradient(circle at top, #111d2d 0%, var(--bg) 65%);
    color: var(--text); min-height: 100vh;
  }
  header {
    display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between;
    gap: 12px; padding: 14px 20px; background: rgba(15, 23, 34, 0.96);
    border-bottom: 1px solid var(--border); position: sticky; top: 0; z-index: 20;
  }
  .title { font-size: 18px; font-weight: 700; color: var(--gold); letter-spacing: 0.3px; }
  .subtitle { font-size: 12px; color: var(--muted); }
  .stats { display: flex; gap: 10px; flex-wrap: wrap; }
  .pill {
    padding: 5px 10px; border-radius: 999px; font-size: 12px; font-weight: 600;
    background: var(--panel2); border: 1px solid var(--border);
  }
  .main { max-width: 1440px; margin: 0 auto; padding: 16px 20px 40px; display: grid; gap: 18px; }
  .stage-card {
    background: var(--panel); border: 1px solid var(--gold); border-radius: 12px;
    padding: 16px; display: grid; grid-template-columns: 1.15fr 1fr; gap: 18px;
    box-shadow: 0 12px 32px rgba(0, 0, 0, 0.45);
  }
  @media (max-width: 980px) { .stage-card { grid-template-columns: 1fr; } }
  .stage-head { display: flex; align-items: center; justify-content: space-between; gap: 10px; margin-bottom: 10px; }
  .stage-name { font-size: 19px; font-weight: 700; color: var(--gold); }
  .badge {
    display: inline-block; padding: 3px 9px; border-radius: 6px; font-size: 11px; font-weight: 700;
    text-transform: uppercase; letter-spacing: 0.4px;
  }
  .st-approved { background: rgba(34, 197, 94, 0.2); color: #86efac; border: 1px solid var(--ok); }
  .st-in_review { background: rgba(245, 158, 11, 0.22); color: #fde68a; border: 1px solid var(--review); }
  .st-redraw { background: rgba(239, 68, 68, 0.22); color: #fca5a5; border: 1px solid var(--redraw); }
  .st-pending { background: rgba(71, 85, 105, 0.35); color: #cbd5e1; border: 1px solid var(--pending); }
  .canvas-wrap {
    position: relative; background: radial-gradient(circle at center, #1b2a3e 0%, #0a1019 72%);
    border: 1px solid var(--border); border-radius: 10px; overflow: hidden;
    display: flex; flex-direction: column; align-items: center; justify-content: center;
  }
  canvas { image-rendering: pixelated; display: block; }
  .controls {
    display: flex; flex-wrap: wrap; gap: 8px; align-items: center;
    padding: 10px 12px; width: 100%; background: rgba(8, 13, 20, 0.85); border-top: 1px solid var(--border);
  }
  button, select {
    background: var(--panel2); color: var(--text); border: 1px solid var(--border);
    border-radius: 6px; padding: 6px 10px; font-size: 12px; cursor: pointer;
  }
  button:hover { border-color: var(--gold); }
  button.active { background: #1e3a5f; border-color: var(--jade); color: #fff; }
  .compare-row { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 12px; margin-top: 10px; }
  .box {
    background: var(--panel2); border: 1px solid var(--border); border-radius: 8px; padding: 10px;
    display: flex; flex-direction: column; align-items: center; gap: 8px;
  }
  .box-label { font-size: 11px; color: var(--muted); font-weight: 600; text-transform: uppercase; }
  .px-img { image-rendering: pixelated; border: 1px solid rgba(255,255,255,0.12); background: #070b11; }
  .grid-sheet-box {
    margin-top: 12px; background: #070b11; border: 1px solid var(--border); border-radius: 8px; padding: 10px;
  }
  .tabs { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; }
  .filter-bar { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; margin-top: 6px; }
  .catalog-grid {
    display: grid; grid-template-columns: repeat(auto-fill, minmax(230px, 1fr)); gap: 10px;
  }
  .card-item {
    background: var(--panel); border: 1px solid var(--border); border-radius: 9px; padding: 10px;
    display: flex; gap: 10px; align-items: center; cursor: pointer; transition: transform .1s, border-color .1s;
  }
  .card-item:hover { border-color: var(--jade); transform: translateY(-1px); }
  .card-item.selected { border-color: var(--gold); background: #172334; }
  .card-meta { min-width: 0; flex: 1; }
  .card-title { font-size: 13px; font-weight: 700; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .card-sub { font-size: 11px; color: var(--muted); margin-top: 2px; }
</style>
</head>
<body>
<header>
  <div>
    <div class="title">⚔ DauPhaMMO — Skill, Flame &amp; Cast Animation Preview Studio</div>
    <div class="subtitle">Chuẩn 4×4 (16 frame · 20–24 FPS) + Icon 56×56 · Duyệt từng mục 1 trước khi vẽ tiếp</div>
  </div>
  <div class="stats" id="statsBar"></div>
</header>

<div class="main">
  <section class="stage-card" id="reviewStage"></section>

  <section>
    <div class="tabs" id="tabBar">
      <button data-tab="player" class="active">1. Hoạt Họa Nhân Vật (4)</button>
      <button data-tab="skill">2. 57 Đấu Kỹ Độc Bản</button>
      <button data-tab="flame">3. 28 Hỏa Chủng / 23 Dị Hỏa</button>
      <input id="searchInput" placeholder="Tìm tên / ID chiêu..." style="margin-left:auto; padding:6px 10px; border-radius:6px; border:1px solid var(--border); background:var(--panel2); color:var(--text); min-width:220px;">
    </div>
    <div class="filter-bar" id="filterBar"></div>
  </section>

  <section class="catalog-grid" id="catalogGrid"></section>
</div>

<script>
const DATA = __PAYLOAD_JSON__;

let currentTab = DATA.active_focus.kind || "player";
let selected = { kind: DATA.active_focus.kind || "player", id: DATA.active_focus.id || "cast_palm" };
let selectedTier = "lv1";
let elemFilter = "all";
let statusFilter = "all";
let animPlaying = true;
let animFps = 22;
let animFrame = 0;
let lastTick = performance.now();
let outfitTint = "#1E1B2E";

const imgCache = new Map();
function loadImg(b64) {
  if (!b64) return null;
  if (imgCache.has(b64)) return imgCache.get(b64);
  const im = new Image();
  im.src = b64;
  imgCache.set(b64, im);
  return im;
}

function getItem(kind, id) {
  if (kind === "player") return DATA.player_poses.find(x => x.id === id) || DATA.player_poses[0];
  if (kind === "flame") return DATA.flames.find(x => x.id === id) || DATA.flames[0];
  return DATA.skills.find(x => x.id === id) || DATA.skills[0];
}

function renderStats() {
  const countApproved = arr => arr.filter(x => x.status === "approved").length;
  const countReview = arr => arr.filter(x => x.status === "in_review").length;
  const countTier = mlv => DATA.skills.filter(s => (s.vfx_tiers && s.vfx_tiers[`lv${mlv}`])).length;
  document.getElementById("statsBar").innerHTML = `
    <span class="pill">👤 Cast Pose: <b>${countApproved(DATA.player_poses)}/${DATA.player_poses.length}</b></span>
    <span class="pill">⚔ Đấu Kỹ (Lv.1): <b>${countApproved(DATA.skills)}/${DATA.skills.length}</b></span>
    <span class="pill" style="border-color:#52B788;color:#80ED99;">Lv.5: <b>${countTier(5)}/${DATA.skills.length}</b></span>
    <span class="pill" style="border-color:#4CC9F0;color:#90E0EF;">Lv.10: <b>${countTier(10)}/${DATA.skills.length}</b></span>
    <span class="pill" style="border-color:#C77DFF;color:#E0AAFF;">Lv.15: <b>${countTier(15)}/${DATA.skills.length}</b></span>
    <span class="pill" style="border-color:#FFD166;color:#FFE599;">Lv.20: <b>${countTier(20)}/${DATA.skills.length}</b></span>
    <span class="pill">🔥 Hỏa Chủng: <b>${countApproved(DATA.flames)}/${DATA.flames.length}</b> (${countReview(DATA.flames)} chờ)</span>
  `;
}

function renderStage() {
  const item = getItem(selected.kind, selected.id);
  if (!item) return;
  const statusLabel = {
    approved: "ĐÃ DUYỆT OK",
    in_review: "CHỜ XÁC NHẬN",
    redraw: "CẦN VẼ LẠI",
    pending: "CHƯA NÂNG CẤP"
  }[item.status] || item.status;

  let compareHtml = "";
  let sheetSrc = "";
  let gridCols = 4, gridRows = 4;

  if (selected.kind === "player") {
    sheetSrc = item.sheet_b64 || "";
    compareHtml = `
      <div class="compare-row">
        <div class="box">
          <div class="box-label">Tham chiếu Idle (96×96)</div>
          <canvas id="refIdleCanvas" width="96" height="96" class="px-img"></canvas>
        </div>
        <div class="box">
          <div class="box-label">Bản Cũ (${item.legacy_b64 ? "8×1" : "Chưa có"})</div>
          ${item.legacy_b64 ? `<img src="${item.legacy_b64}" class="px-img" style="max-width:100%; max-height:96px;">` : `<span style="color:var(--muted);font-size:12px;">Chưa có</span>`}
        </div>
      </div>`;
  } else if (selected.kind === "skill") {
    const tiers = item.vfx_tiers || { lv1: item.vfx_b64 || "" };
    sheetSrc = tiers[selectedTier] || tiers.lv1 || item.vfx_b64 || "";
    const tierDefs = [
      { k: "lv1", lbl: "Lv.1 (512px)", col: "#94A3B8" },
      { k: "lv5", lbl: "Lv.5 (512px)", col: "#52B788" },
      { k: "lv10", lbl: "Lv.10 (640px)", col: "#4CC9F0" },
      { k: "lv15", lbl: "Lv.15 (768px)", col: "#C77DFF" },
      { k: "lv20", lbl: "Lv.20 (768px)", col: "#FFD166" },
    ];
    compareHtml = `
      <div class="box" style="margin-top:8px;">
        <div class="box-label">Mốc Tiến Hóa VFX 4×4</div>
        <div style="display:flex; flex-wrap:wrap; gap:6px; justify-content:center;">
          ${tierDefs.map(td => {
            const hasT = Boolean(tiers[td.k]);
            const isA = selectedTier === td.k;
            return `<button class="${isA ? "active" : ""}" style="border-color:${isA ? td.col : (hasT ? td.col : "#334155")}; opacity:${hasT ? 1 : 0.45};" onclick="selectTier('${td.k}')">${hasT ? "✦" : "○"} ${td.lbl}</button>`;
          }).join("")}
        </div>
      </div>
      <div class="compare-row">
        <div class="box">
          <div class="box-label">Icon Cũ / Mới</div>
          <div style="display:flex; gap:10px; align-items:center;">
            ${item.legacy_b64 ? `<img src="${item.legacy_b64}" width="56" height="56" class="px-img">` : "-"}
            ${item.icon_b64 ? `<img src="${item.icon_b64}" width="56" height="56" class="px-img">` : "-"}
          </div>
        </div>
        <div class="box">
          <div class="box-label">So Sánh Gốc Lv.1 vs ${selectedTier.toUpperCase()}</div>
          <div style="font-size:11px; color:${sheetSrc ? "#86efac" : "#fca5a5"};">${tiers[selectedTier] ? "Đã nạp Sprite tiến hóa riêng" : "Đang hiển thị bản Lv.1 fallback"}</div>
        </div>
      </div>`;
  } else {
    sheetSrc = item.vfx_b64 || "";
    compareHtml = `
      <div class="compare-row">
        <div class="box">
          <div class="box-label">Bảng Màu Nguyên Tác (${item.tier || "Hỏa Chủng"})</div>
          <div style="display:flex; gap:8px; align-items:center;">
            <span style="width:28px;height:28px;border-radius:6px;background:${item.core_hex};border:1px solid #fff;"></span>
            <span style="width:28px;height:28px;border-radius:6px;background:${item.mid_hex};border:1px solid #fff;"></span>
            <span style="width:28px;height:28px;border-radius:6px;background:${item.outer_hex};border:1px solid #fff;"></span>
          </div>
          <div style="font-size:11px;color:var(--muted);">Rank #${item.rank || "-"} · ${item.mid_hex}</div>
        </div>
      </div>`;
  }

  document.getElementById("reviewStage").innerHTML = `
    <div>
      <div class="stage-head">
        <div>
          <div class="stage-name">#${item.index} · ${item.name}</div>
          <div style="font-size:12px; color:var(--jade); margin-top:2px;">ID: <code>${item.id}</code> ${item.grade ? "· " + item.grade : ""} ${item.element_scope ? "· Hệ: " + item.element_scope : ""}</div>
        </div>
        <span class="badge st-${item.status}">${statusLabel}</span>
      </div>
      <div style="font-size:13px; color:#cbd5e1; margin-bottom:10px; line-height:1.45;">${item.description || ""}</div>
      <div class="canvas-wrap">
        <canvas id="liveCanvas" width="480" height="320"></canvas>
        <div class="controls">
          <button id="btnPlay">${animPlaying ? "⏸ Tạm dừng" : "▶ Chạy"}</button>
          <button id="btnPrev">⏮ Frame -1</button>
          <button id="btnNext">⏭ Frame +1</button>
          <span style="font-size:12px; color:var(--gold);" id="frameLbl">Frame 0/15</span>
          <select id="fpsSel">
            <option value="12" ${animFps===12?"selected":""}>12 FPS</option>
            <option value="18" ${animFps===18?"selected":""}>18 FPS</option>
            <option value="22" ${animFps===22?"selected":""}>22 FPS (Chuẩn)</option>
            <option value="24" ${animFps===24?"selected":""}>24 FPS</option>
          </select>
          <select id="outfitSel" title="Màu áo test">
            <option value="#1E1B2E">Thường Phục</option>
            <option value="#8B1E24">Hỏa Bào</option>
            <option value="#1D4ED8">Băng Lam</option>
            <option value="#6D28D9">Tử Lôi</option>
            <option value="#D97706">Viêm Đế Kim</option>
          </select>
        </div>
      </div>
    </div>
    <div>
      ${compareHtml}
      <div class="grid-sheet-box">
        <div class="box-label" style="margin-bottom:8px;">Lưới 4×4 Đầy Đủ (16 Khung Hình)</div>
        ${sheetSrc ? `<img src="${sheetSrc}" class="px-img" style="width:100%; max-width:440px; height:auto;">` : `<div style="padding:36px; text-align:center; color:var(--muted); font-size:13px;">Chưa có sheet 4×4 mới cho mục này — đang chờ vẽ qua Chrome Gemini MCP.</div>`}
      </div>
    </div>
  `;

  document.getElementById("btnPlay").onclick = () => { animPlaying = !animPlaying; renderStage(); };
  document.getElementById("btnPrev").onclick = () => { animPlaying = false; animFrame = (animFrame + 15) % 16; drawLiveFrame(); };
  document.getElementById("btnNext").onclick = () => { animPlaying = false; animFrame = (animFrame + 1) % 16; drawLiveFrame(); };
  document.getElementById("fpsSel").onchange = e => { animFps = parseInt(e.target.value, 10); };
  document.getElementById("outfitSel").value = outfitTint;
  document.getElementById("outfitSel").onchange = e => { outfitTint = e.target.value; drawLiveFrame(); };

  const refC = document.getElementById("refIdleCanvas");
  if (refC && DATA.player_idle_b64) {
    const im = loadImg(DATA.player_idle_b64);
    const drawIdle = () => {
      const ctx = refC.getContext("2d");
      ctx.imageSmoothingEnabled = false;
      ctx.clearRect(0, 0, 96, 96);
      if (im.complete && im.naturalWidth > 0) {
        const cw = im.naturalWidth / 4, ch = im.naturalHeight / 2;
        ctx.drawImage(im, 0, 0, cw, ch, 0, 0, 96, 96);
      }
    };
    if (im.complete) drawIdle(); else im.onload = drawIdle;
  }
  drawLiveFrame();
}

function drawLiveFrame() {
  const c = document.getElementById("liveCanvas");
  if (!c) return;
  const ctx = c.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  const W = c.width, H = c.height;
  ctx.clearRect(0, 0, W, H);

  // Nền sân đấu 2.5D
  ctx.strokeStyle = "rgba(148, 163, 184, 0.12)";
  ctx.lineWidth = 1;
  for (let gx = 0; gx <= W; gx += 48) { ctx.beginPath(); ctx.moveTo(gx, 0); ctx.lineTo(gx, H); ctx.stroke(); }
  for (let gy = 0; gy <= H; gy += 48) { ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(W, gy); ctx.stroke(); }

  const cx = W * 0.5, footY = H * 0.68;
  ctx.fillStyle = "rgba(0,0,0,0.45)";
  ctx.beginPath();
  ctx.ellipse(cx, footY, 34, 12, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = outfitTint;
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.ellipse(cx, footY, 44, 16, 0, 0, Math.PI * 2);
  ctx.stroke();

  const item = getItem(selected.kind, selected.id);
  const lbl = document.getElementById("frameLbl");
  if (lbl) lbl.textContent = `Frame ${animFrame}/15`;

  // Vẽ nhân vật
  let pSheetB64 = DATA.player_idle_b64;
  let pCols = 4, pRows = 2;
  if (selected.kind === "player" && item.sheet_b64) {
    pSheetB64 = item.sheet_b64;
    pCols = 4; pRows = 4;
  } else {
    const approvedCast = DATA.player_poses.find(x => x.sheet_b64);
    if (approvedCast) { pSheetB64 = approvedCast.sheet_b64; pCols = 4; pRows = 4; }
  }
  const pIm = loadImg(pSheetB64);
  if (pIm && pIm.complete && pIm.naturalWidth > 0) {
    const fIdx = animFrame % (pCols * pRows);
    const cw = pIm.naturalWidth / pCols, ch = pIm.naturalHeight / pRows;
    const sc = 2.0;
    const dw = cw * sc, dh = ch * sc;
    ctx.drawImage(pIm, (fIdx % pCols) * cw, Math.floor(fIdx / pCols) * ch, cw, ch, cx - dw * 0.5, footY - dh + 18, dw, dh);
  }

  // Vẽ VFX 4x4 nếu đang xem skill hoặc flame
  if (selected.kind === "skill" || selected.kind === "flame") {
    const tiers = item.vfx_tiers || {};
    const vSrc = selected.kind === "skill" ? (tiers[selectedTier] || tiers.lv1 || item.vfx_b64 || "") : (item.vfx_b64 || "");
    const vIm = loadImg(vSrc);
    if (vIm && vIm.complete && vIm.naturalWidth > 0) {
      const vf = animFrame % 16;
      const vw = vIm.naturalWidth / 4, vh = vIm.naturalHeight / 4;
      const tierBoost = selectedTier === "lv20" ? 1.28 : (selectedTier === "lv15" ? 1.22 : (selectedTier === "lv10" ? 1.15 : (selectedTier === "lv5" ? 1.08 : 1.0)));
      const targetPx = 128.0 * 1.9 * tierBoost;
      const dw = targetPx, dh = targetPx;
      ctx.save();
      ctx.globalCompositeOperation = "lighter";
      ctx.drawImage(vIm, (vf % 4) * vw, Math.floor(vf / 4) * vh, vw, vh, cx - dw * 0.5, footY - dh * 0.62, dw, dh);
      ctx.restore();
    }
  }
}

function renderCatalog() {
  const q = (document.getElementById("searchInput").value || "").toLowerCase().trim();
  const fb = document.getElementById("filterBar");
  let list = [];
  if (currentTab === "player") {
    list = DATA.player_poses;
    fb.innerHTML = "";
  } else if (currentTab === "skill") {
    list = DATA.skills.filter(s => (elemFilter === "all" || s.element_scope === elemFilter));
    const elems = ["all", "shared", "hoa", "bang", "loi", "phong", "doc", "moc"];
    fb.innerHTML = elems.map(el => `<button class="${elemFilter===el?"active":""}" onclick="setElemFilter('${el}')">${el === "all" ? "Tất cả Hệ" : el.toUpperCase()}</button>`).join("");
  } else {
    list = DATA.flames;
    fb.innerHTML = "";
  }
  if (q) {
    list = list.filter(x => (x.name || "").toLowerCase().includes(q) || (x.id || "").toLowerCase().includes(q));
  }
  const grid = document.getElementById("catalogGrid");
  grid.innerHTML = list.map(x => {
    const isSel = (selected.kind === currentTab && selected.id === x.id);
    const thumb = currentTab === "skill" ? (x.icon_b64 || "") : (x.vfx_b64 || x.sheet_b64 || "");
    const tag = x.status === "approved" ? "✅" : (x.status === "in_review" ? "🟡" : (x.status === "redraw" ? "🔴" : "⬜"));
    return `
      <div class="card-item ${isSel ? "selected" : ""}" onclick="selectItem('${currentTab}','${x.id}')">
        ${thumb ? `<img src="${thumb}" width="44" height="44" class="px-img">` : `<div style="width:44px;height:44px;border:1px dashed var(--border);display:flex;align-items:center;justify-content:center;font-size:16px;">${currentTab==="flame"?"🔥":"✦"}</div>`}
        <div class="card-meta">
          <div class="card-title">${tag} #${x.index} ${x.name}</div>
          <div class="card-sub">${x.id} ${x.element_scope ? "· " + x.element_scope : ""}</div>
        </div>
      </div>`;
  }).join("");
}

window.setElemFilter = el => { elemFilter = el; renderCatalog(); };
window.selectTier = t => { selectedTier = t; animFrame = 0; renderStage(); };
window.selectItem = (kind, id) => {
  selected = { kind, id };
  animFrame = 0;
  renderStage();
  renderCatalog();
};

document.querySelectorAll("#tabBar button").forEach(btn => {
  btn.onclick = () => {
    document.querySelectorAll("#tabBar button").forEach(b => b.classList.remove("active"));
    btn.classList.add("active");
    currentTab = btn.dataset.tab;
    renderCatalog();
  };
});
document.getElementById("searchInput").oninput = renderCatalog;

function loop(now) {
  if (animPlaying && (now - lastTick) >= (1000 / animFps)) {
    lastTick = now;
    animFrame = (animFrame + 1) % 16;
    drawLiveFrame();
  }
  requestAnimationFrame(loop);
}

renderStats();
renderStage();
renderCatalog();
requestAnimationFrame(loop);
</script>
</body>
</html>
"""


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--focus", default="", help="e.g. player/cast_palm or skill/toai_thach_chuong")
    args = ap.parse_args()

    payload = build_payload(args.focus)
    html = HTML_TEMPLATE.replace("__PAYLOAD_JSON__", json.dumps(payload, ensure_ascii=False))
    HTML_PATH.write_text(html, encoding="utf-8")
    print(f"[PreviewStudio] Built {HTML_PATH} ({len(html) // 1024} KB), focus={payload['active_focus']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
