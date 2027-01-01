# FWB35: talent wheel segments filled with the zoomed perk art (art NF14, variant B)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb35 in NEW worktree D:/rc_tmp/fwb35/wt.
Designer 2026-12-10 (DECISIONS "talent wheel segments filled with perk art"): each talent wheel segment is filled with its
perk icon, "zoomed way into the icon, then cropped the wedge shape out". Art NF14 at D:/rc_art/art-pass @ a4880023:
docs/handoff/art_fw1/port/refs/perks/talent_fill/ (talent_fill.json, svg/, png/) and README.md section NF14 + variant B.
`fit_b` = variant B (the designer's words), `fit` = variant A (whole picto inside). Sheet: D:/rc_tmp/critic/nf14/sheet_b.png.
Items:
1. Import talent_fill.json + the png/svg it names into the shipped kit (assets/, not tools/: EXPORT1 moved the kit to
   assets/fw/kit; reads via res:// that work in a .pck).
2. Talent wheel view: each segment draws its perk art clipped to the segment polygon (texture + UV transform from
   `fit_b`: anchor_px, centre_uv, scale; mask = the segment's own polygon), under the existing state marks (owned /
   offered / locked stay readable). A config switch picks `fit_b` (default) or `fit`. A talent without fill data keeps
   today's look.
3. Tests: every talent in the wheel has fill data or is listed; the clip polygon equals the segment polygon; the
   switch changes the transform.
4. Capture beside the art sheet: D:/rc_tmp/fwb35/talent_wheel.png and a side-by-side with sheet_b.png
   (tools/run_windowed.py only).
5. DECISIONS "2026-12-10 FWB35".
Owns: talent wheel view + its art lookup, imported files, a config key, tests. Not: rules, art content (import as is).
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths, talents without fill data.
