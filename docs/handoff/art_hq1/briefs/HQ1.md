# HQ1 — HQ art pass after PCW1 (art-pass A-227, item E)

Designer, 2026-11-29 (words kept): "HQ updates need an art pass. New stickers, rework the circuitry lines to from the
side panels, dont want those just straight across. No directly line from repair to a wedge."

Base: adfc271da (port-campaign-b; PCW1 merged at e5ee1cbe3). Branch art/hq1, worktree D:/rc_art/hq1.
Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md (if present).

## Target state (and what NOT to do)
1. New stickers for the PCW1 pieces, made with the existing sticker kit (die-cut edge, bevel, drop shadow; hq_ig5 finish):
   - the six doctrine stickers on the /root wheel (root_doctrine_layer.gd; one motif per doctrine:
     discipline, ghost, hardline, leak, open_source, scorched), readable at their placed size, each its own art;
   - the REPAIR wedge pick (what the player clicks to pick the wedge to repair);
   - the BENCH tag (talents, BENCH-tag talents).
   NOT: plain text chips, flat rectangles, holo (stickers never go holo), new red, faces or people.
2. Circuitry from the side panels (hq_circuit_wires.gd / talent_circuit.gd) is routed like a PCB: orthogonal runs with
   45-degree bends, vias, around the wheel and other panels, entering the platter at the rim. NOT straight lines across.
   Deterministic (seeded by panel id), procedural, no magic numbers (constants or config).
3. No line connects REPAIR to a wedge. REPAIR's trace (if any) ends at the platter rim or stops at the panel.
4. Everything procedural in Godot (A-202). Keep b_hq_screen.gd's public behaviour; look-only changes.

## Owns / Not
Owns: scripts/ui/b_hq/{root_doctrine_layer,hq_circuit_wires,hq_platter_look,b_hq_look}.gd, scripts/ui/kit/talent_circuit.gd,
new files under scripts/ui/kit/hq_stickers/, tools/b_capture/hq1_capture.gd, tests for the above.
Not: scripts/core, scripts/state, scripts/data, content (read-only). Build agent PHB2 is changing HQ ARCHIVE size, A key,
page sizes and doctrine slots on port-b/phb2: do not touch those; if b_hq_screen.gd needs a seam, keep it minimal and
list it in the report.

## Done when
- Capture sheet D:/rc_tmp/critic/hq/hq1/hq1_sheet.png: before (adfc271da) | after, for /root with doctrines placed,
  a damaged wedge with the REPAIR pick showing, and the talents page with a BENCH tag. Use tools/b_capture/pcw1_capture.gd
  as the starting point; capture via tools/run_windowed.py only.
- A test that the circuit router is deterministic, avoids panel rects, and that no trace endpoint lies on a wedge
  for REPAIR. Added to tests/test_manifest.json.
- QUICK `python tools/dev/check.py pre --base adfc271da` green; schema smoke + validate_content green.
- Committed on art/hq1 in small commits.

## Stop when
2.5 h, or 150k context, or 45 min without progress -> report HANDOFF with what is left.

Report: the RESULT block of common.md, <= 15 lines, with the sheet path and the sha.
