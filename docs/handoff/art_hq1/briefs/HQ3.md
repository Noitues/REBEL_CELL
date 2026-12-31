# HQ3 — HQ art pass round 3 (art-pass A-227, designer notes 2026-11-29)

Designer, verbatim:
"1. ok with circuit lines running behind the headers and such
2. Circuit lines running downard should be closer to their UI panels, not jutting out into space
3. ditch the leak label
4. ditch the blue arc next the leak label.  If you are trying to indicate adjacency synergy between doctrines, then do that at the
   wedge shared borders, not as outside arcs"

Base: dfe68c9be (art/hq1), worktree D:/rc_art/hq1. Rules: docs/process/agent_rules/common.md.
Standing (designer): add nothing that was not approved.

## Target state
1. Keep lanes running behind the WORKSHOP header (accepted).
2. Each side panel's downward drop column runs right beside its own panel's edge (a small fixed gap from config), not out in
   the open space between panel and wheel. Lanes and the rise into the rim as in round 2.
3. Remove the doctrine combo name tab ("LEAK" etc.) from /root.
4. Remove the outer combo arc. When two adjacent doctrine wedges form a combo, mark it ON THEIR SHARED BORDER only: the
   radial seam between the two wedge stickers drawn as a bright seam (the pair's colours) from inner to outer radius. Nothing
   outside the wheel's rim.
## Owns / Not
As HQ2. Do not touch the wedge stickers' look except where the seam meets them.
## Done when
- D:/rc_tmp/critic/hq/hq3/hq3_sheet.png: round 2 (dfe68c9be) | round 3, rows: whole HQ, wheel close-up with an adjacent combo
  pair placed, REPAIR selected.
- Tests: drop column within the configured gap of its panel; no combo tab / arc nodes; combo seam lies on the shared radial edge.
  QUICK `python tools/dev/check.py pre --base dfe68c9be` green. Committed on art/hq1.
## Stop when
90 min, or 120k context, or 30 min without progress -> HANDOFF.
Report: RESULT block <= 12 lines with sheet path and sha.
