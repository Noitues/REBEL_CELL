# Reports of group "doors" (newest first)

## 2026-12-31: H7 in the game, from the end of a campaign to the title

**Finished: `claude/helper-doors` 39e1be024.** Hub dc1cd70e is merged in. Nothing is WIP.

- With the city on, `hq_scene.show_end` opens the new page `CampaignEndView` in place of the lock and the dossier. The camera rises from where it is over the whole city. Lost or abandoned: our light goes out, ours at home last. Won: the light runs out from the Core. Then end's `HqCaseFile` comes down. Agreed with end; its file is unchanged.
- MAIN MENU: the scene changes under the paper, then the file leaves and the camera flies home. NEW CAMPAIGN flies on to the page of choices, in the same slot as before.
- The title stays dark after a loss and is all ours after a win, until another campaign is saved. A new campaign brings its own light with the camera.
- BREACH offers only a running campaign. One that is over opens from the slots.
- Films: `films/H7_in_the_game_lost.mp4`, `_won`, `_new_campaign`, `_opened_again`, `_abandoned`. No cut in the frames I looked at. They come from `campaign_map_game.tscn -- --edge=LOST|WON|AGAIN|FILE|STOP`.
- Tests: wide run of 697f5e2a5: 1492, 0 failing, 80 pending. 39e1be024 changes only the flight from the title up to the file and has a test of its own; for it I ran `test_end_to_title` alone (10 pass). The run end's verdict test, which failed in my last reports, passes now.

Files outside my group: `hq_scene.gd` (the end page), `pause_menu.gd` (one line: ABANDON goes through `RunBridge` when the city is on), `genome_core.gd` (`even`), `run_manager.gd` (`latest_slot(true)`). A row for PROGRAM / CURRENT: H6 and H7 are in the game.

Not in it, or not right yet:
- H3 (the win at their HQ) and H5 (nobody left) are not mounted in the game. After a win the light and the file come without H3's scene.
- The end was started on the city page or loaded from a save. Not filmed: a campaign that ends in the old raid's page, or straight out of a run.
- After an abandoned campaign DISPATCH still says "The home server is gone". That line is wrong there and was before; it needs a line of its own.
- If the campaign saved last was lost and another one with an open run is taken up, the city's light may jump when that run is left for the title. Not checked.

The two menu rows are agreed with panels: they own the rows and the two presses (`restart_fight_pressed`, `restart_campaign_pressed`), I do what follows. Nothing is built before the port's campaign is in.

Next: title and the port's menu become one. Fight's tree is up at c9ce90689, still with hub a27142ef; batches 12 to 17, with my flights to and from the city, are to follow on it. I start when they are there. The old `campaign_b.save` goes into the first free slot once and is never deleted.

Question: if all three slots are taken, where does the old `campaign_b.save` go? My advice: it stays where it is and is tried again when a slot is free. I go on with that unless you say otherwise.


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
