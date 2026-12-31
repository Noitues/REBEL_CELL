# PZ2L4 — designer review of the real-street netrun look (art-pass, 2026-11-29)

Base: 70deb14c0 (port-campaign-b, with art/pz2-look merged). Branch art/pz2l4, worktree D:/rc_art/pz2l4.
Rules: docs/process/agent_rules/common.md, then the city rules file.

STANDING (designer, verbatim): "don't add things that weren't approved" / "Stop inventing new things". Every visible piece you
use must already exist in the repo as an approved kit piece or model. If an item seems to need something new, stop and list it
under NEEDS instead of making it.

## The designer's notes (verbatim, as logged by build)
## 2026-11-29 Designer review of the real-street netrun look (PZ2L, art/pz2-look) -> art-pass round PZ2L4
Designer (words kept, target states):
1. "why are there orange boxes with numbers? That was never part of the design, don't add things that weren't approved." -> remove
   them (likely the next-room number tags, NetrunB4Marks.pick_numbers from A-184 / E6; to be confirmed against the capture).
2. "When framing the netrun for focus, centering the current isn't the goal, but left side of the screen is the focus. Generally I
   don't want a ton of wasted space in any part of the view. For the full netrun view, that is difficult to accomplish, and can be
   acceptable there as the temporary view." -> focus framing: current room at the left side, the next rooms filling the rest; little
   empty space. Overview may keep some.
3. "The zoom out view we lose the building window coloring and some of those details. We may want to break the zoom out rule for LOD
   for full netrun looks to ensure a cohesive view of the netrun" -> the netrun overview keeps the close-LOD window colors / detail
   (exception to the zoom-out LOD rule for the netrun).
4. "the non-netrun room nodes scenery (building windows, facades, etc) need to be darkened when we reveal the netrun room nodes" ->
   on reveal, everything that is not a room node dims.
5. "I want more flavor showing up on my streets. Signs are tiny, few lamp posts, no holograms" -> bigger signs, more lamp posts,
   holograms on the netrun street (existing kit pieces).
6. "Where did the car model come from? Again, don't add things. We had a hover car model way back when, use that or not at all. Stop
   inventing new things" -> use the old hover car model, or no car.
7. "The underground flavor seems to be missing or maybe these seeds just show none. Some variation in the ground look would be useful."
   -> underground dressing present where there are underground rooms; ground look varies.
8. "if we have no underground and in areas not near an underground, we should not be revealing the underground, and just keep the road
   and such view. If we have a ton of foreground, we can show the ghosted buildings as long as they don't interfere with the netrun room
   view" -> the section cut opens only near underground rooms; elsewhere the road stays; foreground buildings may ghost if they do not
   cover rooms.
Standing (designer, repeated): add nothing that was not approved; reuse existing approved pieces.

## Done-state per note
1. Find what draws the orange numbered boxes in the current capture (suspected NetrunB4Marks.pick_numbers, A-184 / E6) and
   remove it (config off + draw gated, or delete). If it is drawn by build-side code you do not own, say which file/line.
2. Focus frame: current room near the left edge of the safe rect; next rooms fill to the right; little empty space top/bottom.
   Overview may keep some empty space. Config knobs, no literals.
3. Netrun overview keeps the close LOD (lit window colours, facade detail) on the netrun's buildings: a netrun-only exception.
4. When the room nodes reveal, every non-room surface (facades, windows, street, props) dims; the rooms keep their light.
5. Bigger signs, more lamp posts, holograms along the netrun street, using existing kit pieces only (name each piece used).
6. Car: find the old hover car model (search the repo/history: hover, car, vehicle); use it, or show no car. Remove the
   current car model from the netrun either way.
7. Underground dressing shows wherever there are underground rooms (check whether the captured seeds have any; pick one that
   does); ground look varies along the street (existing ground materials/variants).
8. The section cut opens only near underground rooms; elsewhere the road/street level stays as is. Foreground buildings may
   ghost only where they do not cover rooms.

## Owns / Not
Owns: scripts/city3d/*, scripts/ui/b/b_street_view.gd, scripts/ui/b/netrun_b4_marks.gd, city shaders, city_config knobs,
tests for these, capture helpers in tools/b_capture or D:/rc_tmp/critic/world/pz2l/.
Not: core/state/data/content (except city_config knob defaults), b_hud_books.gd, HQ files.

## Done when
- D:/rc_tmp/critic/world/pz2l/pz2l4_sheet.png: rows = a seed WITH underground rooms and a seed WITHOUT; columns = before
  (70deb14c0) overview | after overview | before focus | after focus | after reveal (dimmed). Labelled.
- Tests for each rule item (framing left-anchor, LOD exception flag, reveal dim, no pick numbers, cut only near underground).
- QUICK `python tools/dev/check.py pre --base 70deb14c0` green; schema smoke + validate_content green. Committed on art/pz2l4.
## Stop when
3 h, or 180k context, or 45 min without progress -> HANDOFF listing done / left.
Report: RESULT block <= 20 lines: per note done/left, pieces used for 5 and 6, sheet path, sha, NEEDS.
