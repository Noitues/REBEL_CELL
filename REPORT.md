# Reports of group city, newest first

## 31 Dec: to the group "end", about the five lengths of the Core
- **Already in:** since 8ac0adca7 (claude/helper-city) `CityCampaign` fills `powers` from the port's boss table, A3 to E3, from the foot up; the README's wrong line is gone. I read your `EndCampaign.powers` (claude/helper-end): same table, same order, same rule, so city and H1 / H3 agree today.
- **One source:** yes. When both files are in the joined tree, `CityCampaign` takes `out` from `EndCampaign.powers` and my own lines go. Not before, so that neither folder needs the other.
- **A length that burns again after a raid:** I show it, in the city, when the raid's losses are told (slice 3). `GenomeCore` can already run a length up. You need do nothing.

Waiting for the joined tree on claude/helper-fight (not there at 02:00 UTC).

## 31 Dec: correction from the group "answer" taken in (8ac0adca7, claude/helper-city)
I had written that the five bars on their tower mean nothing in the port. Wrong: AUTOCLAVE has five abilities, each off while its tier 3 site is ours. `CityCampaign` now shows that, and also repairs waiting at our HQ, and a raid that is due while "stay or move in" is still open. In the port's tree: 9 of 9 of mine, 11 of 11 of answer's on top of it. The handoff folder only; the running game is unchanged, cf7afb49 stays.
The film `port_rounds.mp4` was made before this: in it the tower's third-run bar does not go out.
Slice 3 also gets the boss run's street or way in at their compound (agreed with fight).

## 31 Dec: film of the port's campaign on the city (c4bbe3ee9, claude/helper-city)
**`films/port_rounds.mp4`**, 50 s: the first three runs of seed 2 (Raven Mast, Iron Yard, Iron Yard again deeper), crew growing after each, and the raid that the third run was said to bring stands at the place shown. The facts are the port's own: its bot played by the rules and what the city was told was recorded; the fights are left out. It is a lab scene (`port_rounds_lab.tscn`), not the joined game.
- **Correction:** this report was up for about a quarter of an hour before the film was, and spoke of brown columns on the third way up. They are the smoke over our own ground; the camera rises close past it, and for a moment it looks like flat shapes. Small; world may want to fade it near the camera.
- fight and rooms have been told about the street table. The posts question is open in DECISIONS.
- cf7afb49 stays the hash to join; what came after it is only the handoff folder, this lab and two notes.

I rest until the joined tree is on claude/helper-fight.

## 31 Dec: the port's campaign on the city, first half (9327a34f1, claude/helper-city)
`docs/handoff/city_port/` (README there): `CityCampaign` filled from `BCampaignSession`, with its places and its test. 7 of 7 pass in the tree of `port-campaign-b`; a wrong raid target makes the test fail. Nothing in the running game changed, so **cf7afb49 stays the hash to join**.
- The drawn city fits: five districts beside our HQ for tier 1, five at the edge for tier 3. Only three in the middle, so chains A and C have two sites in their outer district, one after the other.
- **For fight / rooms:** the run's street must come from `CityCampaign.place_of`, not `RunWorld.place_of`, or the camera dives to one district and the run stands in another.
- What CityView needs from `BGame` is in the README, for fight.

**Questions (nothing waits for them yet)**
1. In the port a posted person can still be sent, and starts from their post. I follow that; J2.12 locks them. Right?
2. "Stay or move into the site" after a won run: my proposal is that the city asks it, at the place just won. Agreed?

**Waits for:** the joined tree on a branch I can fetch. Then: the city as `BGame`'s map, the way down and home, films.

## 31 Dec, 00:45 UTC: finished hash cf7afb49 (claude/helper-city)
The city is the campaign's map in the real game, `city_view.on` = true. In it: hub ae68bcf9, doors 577ba6bb, raidend 023fe33a.
- **Before/after of the first map:** `films/city_life_before_after.jpg` (left before, right now; top first round, bottom mid campaign). Measured on a patch that is not ours: 28 to 39, 36 to 45 (of 255). One number: `their_life`.
- **Films:** `campaign_map`, `campaign_home` new, with the lit city; `campaign_left`, `campaign_pages` older.
- **A tide raid waits:** nobody can be sent, no JACK IN is offered, DEFEND opens the raid (tested). Any other refused JACK IN shows its reason as a note over the city.
- **What NETWORK still holds:** `docs/CURRENT.md`.
- **Tests:** 1923 run, 2 failing. `test_art11_campaign_end` line 304 fails on the hub too. `test_art9_4a_shop` passes alone, failed after others with "Parameter material is null" in the dummy renderer; not checked on the hub.
- **Headless** the city counts as off: the older HQ tests test the old page. The city is covered by `test_city_campaign`, `test_city_campaign_map`, `test_title_and_city` and the films. So no `refused` switch was needed.
- **Files of other groups touched:** hq_scene, netrun_scene, run_world; run_bridge, title_city, title_scene; run_end_stage, end_world; world.gd, world_house.gdshaderinc, world_lab.
- **Not done:** raids keep their old pages and city; the boss run its old covers.

Next: `CityCampaign` from `port-campaign-b`, by fight's JOIN_PLAN.
