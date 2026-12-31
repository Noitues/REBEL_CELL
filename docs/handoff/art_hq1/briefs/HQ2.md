# HQ2 — HQ art pass round 2 (art-pass A-227, designer notes 2026-11-29)

Designer, verbatim:
"1. Circuitry lines should run down through the lower grouping point then up to the wheel
2. Stickers for the HQ wheel needs to be wedge shaped and take over the wedge on the wheel
3. Those stickers should have no words, just the icons
4. No repair sticker. We select repair and then select a wedge. No need for added line
5. The odd roundabout yellow circuitry is odd, just dongenerally straight lines
6. Remove the 17 of 20 sectors intact UI."

Base: 9b6a9dc48 (art/hq1), worktree D:/rc_art/hq1. Rules: docs/process/agent_rules/common.md.

## Target state (and what NOT to do)
1. Traces from each side panel run DOWN to the grouping point under the wheel (the bus where the wheel's lower trunk fans
   out), then UP into the wheel. Straight runs, plain right-angle turns (a 45-degree chamfer at a corner is fine).
   NOT: loops, roundabout detours, curls around panels (the yellow trace hooking around the wheel's lower left in round 1),
   nor straight lines across the screen into the wheel. Simplify or replace HqPcbRouter to do this; keep it deterministic.
2-3. Doctrine stickers: wedge-shaped (annular sector), filling the wedge they sit on (inner to outer radius, the wedge's
   angle, a small inset), icon only, no words. Keep the sticker finish (die-cut edge, bevel, shadow); the doctrine colour
   fills the wedge. The icon is centred in the wedge and upright, readable at the wheel's size.
4. No REPAIR sticker and no line. Flow: the player selects REPAIR, then a wedge. Remove the REPAIR pick sticker (NextTag);
   the damaged / selectable wedges keep their existing wedge highlight only.
6. Remove the "N of 20 sectors intact" line under "HQ // OUR SERVER" (keep the header).
Everything procedural; no magic numbers.

## Owns / Not
Owns: what HQ1 touched (hq_circuit_wires, hq_pcb_router, root_doctrine_layer, hq_stickers kit, talent_circuit, b_hq_screen
seams), tests, tools/b_capture/hq1_capture.gd. Not: core/state/data/content; build's PHB2 areas (ARCHIVE book, A/V key,
page sizes, doctrine slot rules).

## Done when
- D:/rc_tmp/critic/hq/hq2/hq2_sheet.png: round 1 (9b6a9dc48) | round 2, same three rows as hq1_sheet plus a row with
  REPAIR selected and a wedge hovered.
- Tests updated (router: every side-panel trace passes through the bus point; no trace segment crosses the wheel except
  the final rise; doctrine sticker polygon lies inside its wedge). QUICK `python tools/dev/check.py pre --base adfc271da`
  green. Committed on art/hq1.
## Stop when
2 h, or 150k context, or 40 min without progress -> HANDOFF.
Report: RESULT block <= 15 lines with sheet path, sha, and the b_hq_screen.gd seams.
