# Reports of group "doors" (newest first)

## 2026-12-31: START and CONTINUE end on the city view

**Finished: `claude/helper-doors` 9eaebf31.** Nothing is WIP. Merged in: `claude/helper-city` cf7afb49 (the city is on) and with it the hub ae68bcf9.

- START flies from their Core, CONTINUE from the title, both to the city view, without a cut; the campaign's page comes under the standing camera. Film: `films/START_to_the_city.mp4`. CONTINUE is in `films/title_city_title_round2.mp4`.
- `HeldPicture` stays only for a build or a screen without the city.
- The test for clearing the last light front is more exact now: none of the ended campaign's fronts is left, the new campaign's own may be there. It fails when the clearing is taken out.
- Wide run: 1953 tests, 1 failing: `test_art11_campaign_end`, `test_the_run_ends_verdicts_are_stickers`. It fails alone too, and did on hub 45d1446d without my work. Likely cause: `_show_end` waits for the street (`_wait_street_ready`), the test looks after two frames. Not touched; it is for end or rooms.

**Read: the port's menu** (`port-campaign-b` f5b1b990b, `scripts/ui/b_menu/b_menu_screen.gd`). It is start menu and pause menu in one. Nothing changed yet.

Questions for the orchestrator:
1. Saves: the port has one file (`user://campaign_b.save`), our title has campaign slots. Which stays? My advice: our slots, with the port's save format in each.
2. The port's rows RESTART THE CAMPAIGN (SAME SEED), RESTART THIS FIGHT / RAID, SAVE, LOAD and OPEN LOG FOLDER have no place with us. My advice: the two restarts go into our pause panel, OPEN LOG FOLDER into the title's MORE; SAVE and LOAD go, because we save by ourselves and CONTINUE loads.

Waiting for others: H7 into the game (H3 / H6); A4 into the game (campaign rules); the port's branch, before title and menu become one.

## 2026-12-30: P2 out of a room

Finished then: `claude/helper-doors` 97cbb1fd, contained in 9eaebf31. Films: `films/P2_out_of_a_room.mp4`, `films/title_city_title_round2.mp4`.
