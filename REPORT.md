# Reports of group "rooms", newest first

## 2026-12-31, frames wait for the street; THE CLIMB: stills

**`78a12bb9`** on `claude/helper-rooms`, merged with hub `e97eec75` (batch 18).
- **Frames and ROUTE on bare walls:** they stay away until the street is built, then come in together (0.2 s). A test covers it
  (`test_world_run_flow`). Not yet seen in a film of a continued run.
- **THE CLIMB, stills** (`stills/`): `rooms_H1b_1_first_room`, `2a_way_in`, `2b_in_the_room`, `3a_crown_ahead`, `3b_crown`.
- New since the last report: room lights, the power names with their crosses, the crown with end's last room, the Bloom climbing the strands as high
  as its front stands, a Ward rest with a rest room's hall, the overview on the side we are on, a test (`test_the_climb`, 6 tests).
- Tests on `78a12bb9`: the five test files touched pass, 41 of 41. The wide run on it is under way. The last wide run, two commits and one hub merge
  earlier (`2e5d3b41`): 1101 tests, 0 failing, 53 pending.

**Missing in the climb:** the boss's warning as the stolen Solace memo (today's campaign has no `HqFacts`; only lab and test call `tell()`), the way in
at the gate from H1, a halt for each power's name, the film (being made).

**For end:** `HqApproach.go_in()` is still needed; I will say here when it can go.

**Questions:** none.

## 2026-12-31, GRID VIEW finished, the climb in work

**Finished: `4023239a`** on `claude/helper-rooms` = GRID VIEW, on hub `45d1446d` + city `9ed791d2`.
- Film: `films/rooms_grid_view.mp4`. There is no old film beside it.
- Wide run: 1085 tests, 1 failing (`test_na26_route_port`, it described the old map page). Changed on purpose to the new behaviour; then it and the
  two street test files pass, 31 of 31. The whole wide run was not repeated after that.
- `docs/CURRENT.md`: the row for GRID VIEW changes (World's city view, class `RunCityLook`). Not touched by us.
- Back walls on the new hub: only the rest room looked at, it is right. The others when batch 11 is in.

**Not finished, do not take: `55e077a9`** = H1b THE CLIMB (WIP). A Solace HQ run opens on the Genome Core, halls behind the oval windows, the way in
through a window into the fight. Missing: room lights, the boss's warning, the crown, the Bloom on the strands, a test of its own, films.

**Noted:** nothing more into the old fight and event pages; in the joined game a run's street comes from `CityCampaign.place_of`.

**Questions:** none.
