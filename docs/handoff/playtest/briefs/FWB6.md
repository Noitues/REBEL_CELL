# FWB6 (B3a): the live wheel - drawn from a fight state, not from per-still SVGs

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-fw @ 3ac0d83fb (four-wedge core FWB1-FWB5 + the locked look lab, merged). Continue on port-fw.
Plan: docs/design/v2/FOUR_WEDGE_INTEGRATION_PLAN.md B3 (on claude/four-wedge-proto-abf076). Look lock: DECISIONS
"2026-12-07 LOCK" (lab 2514adf2a, kit art-pass a852e7c4). B3 is split: B3a (this) live wheel; B3b hand + input + forecast,
a playable fight scene; B3c SEND IT playback + turn loop + end; B3d the card texture gaps.
Why: tools/fw_lab draws each still from the kit's per-still SVGs (vector/wheel/<still>/wedge_ink.svg, full.svg) plus
<still>_state.json. A real fight has states no still covers, so the SVG layers must be generated from state, in Godot.
Source of those SVGs: the art generator chain in D:/rc_art/wv1 (art/wv1 @ 28030eb68), tools/art_pipeline/wheel/wv1_lib.js,
wv1_pages.js, wv2..wv6.js (~1,200 lines) and tools/art_pipeline/fourwedge/fw13_lib.js; read-only.
Items:
1. View model: a pure RefCounted (scripts/ui/fw or scripts/core/four_wedge, your call; no Node) that turns FwState + the
   FwResolver forecast into the dict shape of <still>_state.json (wedges, needles, status_tags, buff_tags, drips, forecast
   arches / pen marks as the generator consumes them). Unit tests: field-by-field on hand-built states.
2. Generator port: GDScript that emits the same SVG layers (wedge_ink, hub, wedge_st, needles, full; pen / paint lists if
   the generator makes them) from that dict. Parity test: for each of the 5 kit stills, the SVG generated from
   <still>_state.json equals the kit's SVG (normalized: whitespace, number format to 2 dp, id names). List any part that
   cannot be equal, with the reason.
3. The lab draws from generated SVG, not kit SVG: in-band counts on the 5 stills stay as FW9 (idle 3, idle_clean 14,
   corp_attack 1, ours_attack 5, spin_end 13 of 18).
4. One live proof: a seeded FwFight (golden fight 01, turn 2) drawn through the view model + generator; capture it.
Owns: the new view model + generator files, tools/fw_lab, their tests. Not: scripts/core/four_wedge rules (read only),
the kit (generated), takeover / b_fight_view, art-pass files.
Done when: `check.py pre --base 3ac0d83fb` green; parity tests pass; sheet D:/rc_tmp/captures/fwb6/parity_sheet.png with the
5 stills + the live proof frame.
Stop when: 2.5 h or 150k context -> commit, HANDOFF with what is left (a partial generator with its parity per layer is fine).
Report: the RESULT block of common.md, <= 15 lines.
OPUS-BECAUSE: porting a 1,200-line SVG generator to exact text parity and designing the state->view seam; Sonnet tends to
approximate geometry and drift from the source instead of matching it.
