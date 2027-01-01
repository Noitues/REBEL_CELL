# FW5: four-wedge look proof, pass 5 (designer ruling on FW4, 2026-12-07)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ 75476bb47 (FW4; read docs/handoff/STATE_screens.md + its commit). Continue on port-b/fw-lab.
Kit: tools/fw_lab/kit (art-pass 9d594493). Score on bands v3.
Designer on FW4 (verbatim, numbered): "1. Virus Symbol appears to be color inverted on godot 2. Some numbers in godot are
drawn with grease pen when reference has a stencil stamp. Stencil is easier to read, let's do that. 3. The reference and
godot are too dark on the corp jammed wedge icon, need to make the gray disable icon brighter 4. generally paint effect and
paint drips and paint pooling seem fine to me 5. Ok with the brighter send it glow outline 6. Agree with your issues on the
fortify card. If the answer is a shader, that is fine, lets address in fight screen build."
Items:
1. VIRUS icon: fill and ink are swapped vs the reference; match the ref's colors on every still and card that shows it.
2. Wedge numbers: wherever the reference draws a stencil-stamp number, draw the stencil stamp (Big Shoulders Stencil 900,
   kit placements), not the grease-pen glyph. List each number site you changed.
3. Corp JAMMED (disable) icon: brighter grey. Art-pass is re-exporting the reference with the new grey; if
   docs/handoff/art_fw1/port in D:/rc_art/art-pass has a commit after 9d594493 touching refs/wheel, refresh the kit and
   match it; otherwise put the grey in one named constant, set it brighter, and say so in the report.
Accepted, do not touch: paint / drips / pooling; SEND IT glow outline (in band by ruling). FORTIFY chevron, gem dots and
the "1" texture move to B3: do not work on them.
Owns / Not: as FW1-FW4.
Done when: `check.py pre --base 75476bb47` green; sheet D:/rc_tmp/captures/fw5/parity_sheet.png + parity.json; in-band
count per still vs FW4; a crop pair (ref | godot) for each of items 1-3.
Stop when: 90 min or 120k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
