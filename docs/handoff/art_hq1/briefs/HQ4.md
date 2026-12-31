# HQ4 — finish and ship the HQ art pass (art-pass A-227, designer 2026-11-29)

Designer, verbatim: "for the HQ build, thin out the synergy border on the wheel, and our UI panels are crossing eachother on the
right, can you fix that?  Once fixed, send it over to build"

Base: e0de23cfc (art/hq1). First merge port-campaign-b 3bc15d788 into art/hq1 (merge-tree says clean) so the fix is made on the
layout build runs today. Rules: docs/process/agent_rules/common.md. Add nothing that was not approved.
## Items
1. Combo seam on the shared wedge border: thinner (about a third of today's width, ink underlay to match). Constant, not literal.
2. Right-hand panel stack (REPAIR, BUILD, DEPOT / VAULT, CITY SERVICES): their tilted frames / halos cross each other. Target:
   each panel's frame, halo and header stay inside its own band with a consistent gap; nothing overlaps (the REPAIR price "$8"
   included). Find whether the cause is our frames (HqTiltFrame halos) or the stack layout; fix at the cause; if it is a
   build-side layout line, keep the change minimal and list it as a seam.
## Done when
- D:/rc_tmp/critic/hq/hq4/hq4_sheet.png: round 3 | round 4: whole HQ, right-stack 2x crop, wheel close-up with the combo pair
  (no stretched crops: keep aspect).
- Test: right-stack panel rects (frame + halo) do not intersect at 1920x1080 and 1280x720; seam width constant.
- QUICK `python tools/dev/check.py pre --base 3bc15d788` green. Committed on art/hq1 (merge commit + fix commits).
## Stop when
75 min or 30 min without progress -> HANDOFF.
Report: RESULT block <= 12 lines: sha, sheet, cause of the crossing, every b_hq_screen.gd seam since adfc271da.
