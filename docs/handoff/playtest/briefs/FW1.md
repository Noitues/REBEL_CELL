# FW1: four-wedge look proof (PORT_CONTRACT item 6): FORTIFY card + the wheel rebuilt in a Godot lab

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-campaign-b (sha in the launch prompt). Branch port-b/fw-lab.
Kit (read-only, art-pass @ 438cf24c, D:/rc_art/art-pass/docs/handoff/art_fw1/port/, start with README.md): port_params.json
(palette, sizes, die-cut, fonts, wheel geometry, SEND IT timings, "drips", "proof_card"), cards_layout.json, sendit_motion.json,
refs/cards/FORTIFY.png, refs/wheel/ (5 stills, each with _state.json + _id.png region mask; bands.json = capture size, wheel box,
per-region mean/p99 bands, PROPOSED), UNREACHABLE.md (build with its proposed techniques for now). Handoff:
docs/handoff/art_fw1/PORT_HANDOFF.md on art-pass. Drips: DripPass from art/notebook-nb1 @ 9eca36563
(scripts/ui/kit/notebook_art/drip_pass.gd; fetch from D:/rc_art/art-pass); bring that file in, wheel-only (no card face has drips).
Owns: a lab under tools/fw_lab/ (scene + capture script), the kit copied in as data (e.g. tools/fw_lab/kit/, or read by path
at capture time), a param loader, drip_pass.gd if missing, one flow test. Not: scripts/core, scripts/state, the takeover
fight/resolver (fight rules are PAUSED until four-wedge lands), existing combat views, generated content.

Items:
1. FORTIFY card face rebuilt from port_params + cards_layout (stencil 3, DEFEND leaf, NOW title color, NOW mark), at the
   ref's size.
2. The wheel (direction A) rebuilt from each still's _state.json: 12 wedges (ours = paint on torn paper, corp = clinical
   plates), ARCHES reach, THREAT scan ring, needles, buffs / statuses; drips per "drips" knobs with the die-cut stop line
   and pool. Fixed states only: no rules engine.
3. Captures via tools/run_windowed.py (one windowed Godot) at bands.json's capture size; parity sheet
   (tools/dev/parity_sheet.py or tools/visual_qa/parity_sheet.py, whichever takes region masks) ref | Godot | diff per
   region, against the proposed bands. Report per region: mean / p99 vs band. Tune nothing in the kit; if a band looks
   wrong, report the measured number.
4. Flow test: the lab scene loads, builds the card and wheel from the kit, no errors.
Done when: `check.py pre --base <launch sha>` green; sheet at D:/rc_tmp/captures/fw1/parity_sheet.png with per-region
numbers in D:/rc_tmp/captures/fw1/parity.json; regions outside band listed with the top 3 gaps and crops.
Stop when: 2 h or 150k context, or 2 h without parity improving -> commit, HANDOFF with the top 3 gaps.
Report: the RESULT block of common.md, <= 15 lines, with the sheet path and the in/out-of-band count.
