# FW6: four-wedge look proof, pass 6 (designer ruling on FW5, 2026-12-07)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ 68c757d8f (FW5; read its commit + docs/handoff/STATE_screens.md). Continue on port-b/fw-lab.
Kit: tools/fw_lab/kit (art-pass 5a79153d). Score on bands v3.
Designer on FW5 (verbatim): "1. Card: The shield doesn't have the zine effect (red circle) 2. Wheel: See White Circles
1. Can we make the biohazard symbol more crisp and less blurry. 2. Circled is one of the grease pen vs stencil number that
is difficult to read 3. The red biohazard is super blurry, can we sharpen that up too. And reference a real biohazard
symbol, currently it looks a little off."
Items (art-pass placed each circle):
a. Card FORTIFY: the gem (blue shield shape right of the 3) lacks its halftone dots. Draw them now with the kit textures.
   Defer to B3 only if it truly needs a shader, and say why.
b. idle: the virus glyph on the cyan wedge, top left, next to "4", is blurry: make it crisp (find the cause: raster
   scale, filtering, an SVG rasterized small then scaled up; fix the cause, not with a sharpen).
c. mid_sendit_ours_attack: the number next to the shield tag on the top-right pink wedge is grease pen; the ref has a
   stencil stamp. Draw it as the stencil stamp, and check every other number placement for the same miss.
d. mid_sendit_corp_attack: the red biohazard SEND IT stamp on the lower pink wedge is very blurry: make it crisp.
e. Biohazard shape: art-pass is redrawing it as the real symbol, one mask-free compound path, in
   docs/handoff/art_fw1/port/refs/icons/biohazard.svg + biohazard.json (D:/rc_art/art-pass). If that commit has landed,
   refresh the kit and make tools/fw_lab/fw_bio_glyph.gd draw that path (every site: wedge tags, stamps). If not, leave
   fw_bio_glyph.gd's geometry alone and report that e is open; the coordinator sends the sha.
Owns / Not: as FW1-FW5. Not: paint / drips / pooling, the SEND IT glow outline (accepted).
Done when: `check.py pre --base 68c757d8f` green; sheet D:/rc_tmp/captures/fw6/parity_sheet.png + parity.json; in-band
count per still vs FW5; a crop pair (ref | godot) for each of a-d (and e if done), at 2x zoom so blur is visible.
Stop when: 90 min or 120k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
