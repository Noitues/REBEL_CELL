# FW7: four-wedge look proof, pass 7 (designer ruling on FW6, 2026-12-07) - last pass before art-pass locks

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ a07f7a4ee (FW6; read its commit). Continue on port-b/fw-lab.
Kit: tools/fw_lab/kit (art-pass 1218c3a4; refresh only if art-pass has a newer docs/handoff/art_fw1/port commit). Bands v3.
Designer on FW6 (via art-pass): "2. A 3. A". 2A = bring back the soft dark halo; 3A = after these fixes art-pass checks and
locks the card + wheel look, no more designer review unless something breaks. The red SEND IT stamp stays exactly as FW6
(being re-asked): do not touch it.
Items:
1. Halo: the wide soft dark halo behind the wedge biohazard glyph, as in the ref (FW6 dropped wvKnock). Draw it as a
   pre-baked soft sprite or a soft shape, not an SVG filter ThorVG smears; the glyph itself stays crisp. Every wedge glyph
   site that has the halo in the ref. Crop pair at 4x.
2. ours_attack: FW5 had 5/18 in band, FW6 4/18. Find which region dropped and why (diff parity.json fw5 vs fw6:
   D:/rc_tmp/captures/fw5 and fw6). Fix it if it is ours; if the cause is the new refs, say so with numbers.
3. Capture the 4 VIRUS cards (CARRIER, INCUBATE, PAYLOAD, VIRUS) once, ref | godot, scored on bands v3 like FORTIFY.
   Use the lab's card path; extend it to pick a card by id if it is FORTIFY-only. No card-look fixes unless trivial; list
   the gaps.
Owns / Not: as FW1-FW6. Not: the red stamp, paint, the SEND IT outline.
Done when: `check.py pre --base a07f7a4ee` green; sheet D:/rc_tmp/captures/fw7/parity_sheet.png + parity.json; in-band
count per still vs FW6; crops for item 1, the item 2 region, and the 4 cards.
Stop when: 90 min or 120k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
