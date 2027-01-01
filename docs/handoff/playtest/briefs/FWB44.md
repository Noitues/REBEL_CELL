# FWB44: talent wheel tray, drag and highlight (art NF32)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE> (after FWB43). NEW branch port-b/fwb44 in NEW worktree D:/rc_tmp/fwb44/wt. Pattern: FWB41.
Designer 2026-12-11 (art-pass DECISIONS "tray / drag / highlight build (NF32); ..."): "4A, majors should be the stencil on
the sticker beside the name, sort of taped on and slightly overlapping the name"; "5 ... the stencil cut is what is dragged
for majors and the sticker for minors"; "6B, ... a quick, bit outside the lines scribble"; "1 default".
Kit: D:/rc_art/art-pass @ a828dbee, docs/handoff/art_fw1/port/refs/perks/talent_wheel/ui/ + ui.json; README "NF32 tray /
drag / highlight"; compositor + check tools/art_pipeline/port_export/export_nf32.py; golden frame_major.png,
frame_minor.png. Read with `git -C D:/rc_art/art-pass show`; never edit art.
Items:
1. Import ui/ + ui.json as is into assets/fw/kit/talent_wheel/ui/.
2. Tray: the name 9-patch (rim / fill / ink, family gradient-map tint) with the 73 baked names; name rule from ui.json (min
   cap 30, two lines above 252 px, never shrunk); MAJOR adds the picto sticker tilted +7 deg, 21 px over the name's left
   end, tape across the join; tray scale 0.8. Every number from ui.json.
3. Drag: MAJOR drags stencil_card + ticks with the holes cut at runtime from the picto mask (the README's shader recipe;
   example_cut_AP.png is a reference); MINOR drags its tray sticker at 1.35x, tilted -4 deg, with a shadow.
4. Highlight: on valid slots only, highlight_streak tile + the stroke recipe (6-9 strokes, overshoot up to 24 px, seeded by
   crc32 of the slot id, multiply, #D4FF00): deterministic per slot, no RNG service needed (a hash, not randomness).
5. Tests: the name rule over all 73 names; majors get the sticker and minors do not; the stroke count / overshoot per slot
   id is stable and inside the recipe; highlight only on the rules' valid slots; the drag ghost type per talent kind.
6. Parity: frame_major and frame_minor vs captures (tools/run_windowed.py only, muted); sheet D:/rc_tmp/fwb44/parity_sheet.png.
7. DECISIONS "2026-12-11 FWB44".
Owns: the talent wheel view's tray / drag / highlight pieces, a shader for the stencil cut, imported files, tests. Not:
rules (valid slots come from the rules), art content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity sheet exists, misses listed with crops.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, sheet path.
