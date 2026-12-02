# NW4 — netrun wedge identity: design planning + key frames (redesign)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: worktree D:/rc_art/nw4, branch art/nw4 from 432a0c8f9. Ruling: art-pass docs/DECISIONS.md entry
"Tagged desk wash picked; netrun wedge look rejected, redesign from planning (NW3 -> NW4)". Read the designer's words.
Owns: docs/handoff/art_nw4/* (design doc + notes), tools/b_capture/nw4/* (key-frame capture). Not: game views, kits.

What failed (do not repeat): W2 (art/nw1-w2 7f8fa6b17, sheets D:/rc_tmp/critic/nw3/r5/) gave each type an edge
profile + pattern that meant nothing, capsule projectiles, and primitive shapes tweened in straight lines ("PowerPoint").

Phase 1 = planning, not the animation build. Study first, then design:
- What each type DOES: content/b/protocol/b_protocol_*.tres (T TURRET, N NODE, R RELAY, C CACHE, F FIREWALL, I ICE,
  S SPAWNER, CORE), docs/GDD.md netrun/takeover sections; ownership (ours = acid, corp = slate) stays.
- The project's themes and look: docs/DESIGN_PILLARS.md, docs/ART_BIBLE.md, docs/STYLE_GUIDE.md (§5 timings),
  docs/APPROVED_PLATES.md, the netrun 3D city/street, the sticker + grease-pen + spray-stencil language (the designer
  liked the doctrine wheel: D:/rc_tmp/critic/dv8/dv8_sheet.png; tagged HQ desk D:/rc_tmp/critic/dv14/mid/m_wash2.png).
- How the wheel is drawn and spun today: scripts/ui/b/b_fight_view.gd (wedges ~1482-1518), FX choice
  scripts/ui/b/b_fight_play.gd _fx3c_start (~533-587).

Deliver:
1. docs/handoff/art_nw4/NW4_DESIGN.md: (a) the theme reading and 2 identity directions (e.g. each wedge is a physical
   cell "device" sticker/stencil with a real-world object metaphor; or another you can defend), each tied to the pillars;
   (b) per type card, ours vs corp: purpose in one line, static read at 1x (silhouette/emblem/material, not edge noise),
   signature action as beats (anticipation, travel/contact, impact, follow-through, settle) with frame timings,
   what makes it unmistakable vs the other 7; (c) the quality bar and the Godot techniques to hit it (hand-keyed sprite
   frames / AnimationPlayer curves with easing, tapered trails, GPU particles, hit-stop, squash, screen kick, layered
   FX, decals left behind), and cost per type.
2. Key-frame board rendered in Godot: for the recommended direction, all 8 types static on the wheel (1x and 3x crop),
   and for each type 4 key frames of its action (anticipation, action, impact, settle) at real size. A second, lighter
   board for the other direction (statics + 2 types' key frames). Sheets D:/rc_tmp/critic/nw4/nw4_dirA.png, nw4_dirB.png.
3. ≤ 7 designer questions in plain words with your defaults.
No people (no hands, eyes, faces, skulls), red only for the Prism beam, US spelling, mouse + keyboard.

## Done when / Stop when
Doc + both boards exist and are committed. Windowed only via tools/run_windowed.py holding
D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag, remove only if yours). QUICK
`python tools/dev/check.py pre --base 432a0c8f9` green; `QUICK=1 git commit`. Never run python with cwd D:/rc_tmp.
Stop at 3 h or 45 min without progress -> HANDOFF. Report: RESULT block <= 12 lines.
