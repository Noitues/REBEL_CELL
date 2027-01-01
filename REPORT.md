# Reports of group "doors" (newest first)

# doors: the crash at quitting is found and mended — 3e133312c (1 Jan, 02:48 UTC)

On top of 77bced6a3, one commit; for the next batch.

- **It was our own, and on 9cb1183fc too.** From the title or the city the exit is clean; after a first JACK IN it died every time (6 of 6, old hub and new).
- **No thread**: all workers are idle when it happens; the foam thread and the threaded loads have nothing to do with it.
- **Cause**: `BCityPage._run`, a static variable, keeps the run that is open and with it the whole campaign. The engine takes the scripts down while those objects still hang on
  them, and releases memory twice. It is let go now when the tree ends. After it: 12 of 12 clean, and six other kinds of start clean as well.
- It came after everything was saved, so no save was ever in danger.
- The seams test fails from now on if the program does not end cleanly; `play_by_mouse.py` says DIED AT QUITTING.
- Rule written in DECISIONS: a static that holds a running campaign lets it go at `root.tree_exiting`. Seen in a window only once, before the mend; not run again there.

**Checks**: the 12 scripts that name the city page (93 tests) and the seams test, none failing. Not the selected run, not the full suite. I am free until 33 is out.

# doors: batch 32: every seam set up and gone through; one whole campaign by mouse, won; three faults mended — 77bced6a3 (1 Jan, 02:20 UTC)

On hub 1ed323f75, merged. For the next batch: this hash.

**Faults a player can meet, mended** (each with a test that is red without it)
1. **Something taken in an event, then at once to the title**: a script error for every room of the street, some fifty in a row (`world_route_rig.gd`).
2. **The loot after the last fight of a tier 3 site** (programs, implant and uniques on one page; `b_reward_screen.gd`): REROLL hung three quarters below the picture, the uniques
   were violet arrows called U_PLAGUE and U_DEAD and said nothing. Now all of it is in the picture, they have the face and the words of their cards, and REROLL hangs from the
   page's edge beside the programs.
3. **The talent pick with a full wheel** (`talent_pick_panel.gd`, panels'): DISCARD pushed LATER out of the picture. They lie side by side.

**The seams**, each set up by moves and numbers, all through: first run, raid won / lost / left, the HQ falls, run won / lost, the last of the cell lost, last site, campaign
won, boss lost. They are the test `test_play_by_mouse` now (about 2.5 minutes) and `play_by_mouse.py --seams all`. For it there are two more developer's moves, `dev:hq:N` and `dev:crew:N`,
off in the shipped game.
**The end page after a lost campaign, in a window**: GET OUT / STAY, the HQ falls, NEXT, the file closed, the report, NEW CAMPAIGN. All of it stands.
**The one whole campaign**: title to victory and home by mouse, fights and raids forced: 2526 presses, nothing found. The whole runs before it, lost or cut off, found the faults above.
WIPEOUT: in the code that is the raid's scene of a bike in FOAM, not an end, so I did not set it up. If you meant something else, tell me.

**For others, not touched**
- **Raid board (cityraid)**: whoever is still bound to a post from the last raid can be picked up all the same. Then START is gone, every other post says "Nell stays at the PISTON
  GARAGE until this raid is over", and they stay in the hand; only a second press on their photo brings START back, and nothing says so. My mouse took 40 presses without finding it.
  Proposal: whoever is bound cannot be picked up, or falls back to their post by themselves when another post refuses.
- **End page**: "CELL 02 // 1 RUNS" and "Sapper, 1 runs".
- **At quitting** the program sometimes dies with "corrupted size vs. prev_size" (about one run in seven, headless and in a window, here on Linux). It comes after everything is saved;
  with memory checked on every release nothing is wrong before that. I did not find what causes it. To repeat: `play_by_mouse.py --seams whole --steps 12`.

**Checks**: the tests that touch what changed against 1ed323f75: 154 scripts, 1127 tests, 0 failing, 3 pending. Not the full suite.
# doors: batch 31: a raid that is left goes on; two faults of the first ten minutes — bef3b9eda (31 Dec, 23:10 UTC)

On hub b568aae30 (branch moved there by fast-forward). For the next batch: this hash. Your message on batch 32 and the new rule came as this was done: 32 and the seams are next.

**First ten minutes, two faults seen in the pictures, both mended** (`b_roster_book.gd`, panels'; test red without, green with it)
1. **ROSTER wrote an inner name to the player**: "NEXT LEVEL: RESONANCE / CT_STATIC / NECRO". What is learned of another class now has its name (STATIC BURST ...).
2. **BRINGS TO A RAID with nothing under it** on a FIXER's page, who brings no trap: there is their raid print now, TRAP AGAIN.
Eighteen fresh starts by mouse beside that: nobody stuck, no error. The mouse reads every page for such names now (INNER NAME).
To judge, not touched: the guide's note in the first fight takes a press like a sticker, but on its last line nothing answers; "Slap Stack" is the only sign not in capitals.

**A raid that is left goes on**: left in plan, walking, event, choice, report and KEEP, 31 times in 6 raids: the same moves and the same picture, and the board stood again after 0.1 to 0.5 s.
Left before the board is the player's (the camera still tips down) it stands at DEFEND again; nothing was laid then, so nothing is lost.

**Whole campaigns by mouse**, title to end and home: five of six came to their end (all lost), one was cut off after 1500 presses. Nothing found.
**The end in a window**: won (last fight, tower, OVERTHROWN, THEIR FILE, report, NEW CAMPAIGN, new city) and lost up to the city after the raid with PAUSE, HQ and CREW. All pressable signs are in the picture.
Not seen in a window: the report page after a lost campaign.

**Checks**: the tests that touch what changed against b568aae30: 11 scripts, 62 tests, 0 failing, 1 pending. Not the full suite.

# doors: batch 30 played by the mouse, and left from every page — be831311b (31 Dec, 21:15 UTC)

On hub 3aed80c93. For batch 31: this hash. New switch `--everywhere`: it goes home to the title once from every kind of page it meets, continues, and compares
the campaign and the signs on show. 21 runs, about 8000 presses.

**Found and mended**
- **A raid left in the middle was an engine error each time** (every one of the four runs that did it; the player sees nothing of it): the ribbons of fire of BACKFIRE had gone before
  their owner. One line in `raid_board_backfire.gd` (cityraid's), test red without and green with it.

**Left for the title and continued, the same campaign and the same page each time**: city map, before a raid (DEFEND), street, room choice over the city, fight, loot, loot after a lost fight,
event, store, page after a netrun, a new operative, **the raid upgrade sheet over the city** (left once; it lies there again), and a raid. No page came back empty.

**As you said, still so in 30**: a raid left in the middle begins again before its first step (4 of 4).

**The new pages**: upgrades were picked and pieces bought with the mouse, stores and loot pages used as before. No crash, no freeze, nobody stuck, no sign covered, cut off or outside.
**Picture check in a window**, three short runs on 30 (raid, store, last boss, CREW, HQ table; 120 presses): nothing found.

**Not looked at**: leaving from the page of a campaign's end (it is over there), and the upgrade sheet and the end in a window.

**Checks**: the tests that touch what changed against 3aed80c93: 4 scripts, 37 tests, 0 failing. Not the full suite.

Next: batch 31 when you name its hash, first of all a raid that is left and goes on. Nothing of mine is open.

# doors: the picture check for raid, street and loot — 36ee491cc (31 Dec, 19:50 UTC)

For batch 30: this hash. Against 54db77f26 only the tool changed.

Three more short runs in a window (130 presses in all): the raid (plan and steps), street, fight, loot page, CREW, HQ table. **Every sign that can be pressed is in the
picture, and nothing that looks like a sign is dead.** Two alarms on the way were the check's own fault, both looked at in their pictures: START and STEP of the raid
(the board sets their light in every frame, so hiding them did not hold), and BACK on a book that was just closing. The check is mended and was run again on raid and loot.
Not looked at with a window: the end of a campaign and the store.

**A correction to the report below**: "ten more long runs" were eight.

Next: batch 30's parts when you name its hash. Nothing of mine is open.

# doors: stores, NEW CAMPAIGN, the picture check — 54db77f26 (31 Dec, 19:00 UTC)

On hub 1a3cbdab0 (batch 29), with 9d2f5eaf8 (PATCH) in it.

**Found and mended, worst first**
1. **Left for the title from the end of a won run, the campaign comes back broken**: while the picture of the run's end has the screen, CONTINUE shows no page at all;
   on the loot page it was a script error in every frame. That picture outlived the way home (`b_run_end.gd`, runend's). Test: red without, green with it. 0528043c3
2. **A netrun card burned in a raid**: once it had burned out, the row of cards still asked it, a script error in every frame until the next step
   (`raid_burn_row.gd`, cityraid's file, one handler added). Test: red without, green with it. 0528043c3

**(b) On purpose**
- Stores: nine visits with $454: stickers, PATCH, UPGRADE, implants, REMOVE, TRANSFORM, all bought with the mouse. Nothing found (PATCH was the one before).
- NEW CAMPAIGN after an end: four runs went on into a second campaign, three of them to its end too (won, then lost). Nothing found.
- Ten more long runs of up to 500 presses beside these. No crash, nobody stuck.

**(a) The picture check**: one short run in a window, 60 presses: title, new campaign, crew, city, HQ table, first fight. Each sign is taken away for a frame; if nothing changes
in its place, nobody could see it. Every sign it could press was in the picture (the check itself is proven: a drawn button 100 %, an empty and a covered one 0 %).
The other way round, "looks like a sign and takes no press": only headings and what is greyed out. **Not looked at yet with a window**: raid, street, loot, CREW's pages, the end.
In no log of the long runs was there a sign that was pressed more than once and never answered.

**For cityraid, no fault, a number**: late in a campaign (raid at the last boss) asking the board what lies under the mouse takes long: about 200 places took 2.5 to 3 s, so roughly
12 ms for each move of the mouse on this machine (`RaidBoardHands.aim` → `_street` → `bar_at` for every street, each against every site). Early raids: far less.

**Checks**: the tests that touch what changed against the hub: 49 scripts, 343 tests, 0 failing, 1 pending (on f459bdb49; after it only the tool changed, its short test is green).

Next: the picture check for raid, street and loot; then batch 30.

# doors: one more for batch 29 — 9d2f5eaf8 (31 Dec, 17:30 UTC)

On top of d53945a68, small. **PATCH cannot be bought with the mouse in any store** since the counter was rebuilt: the hit area of the box of parts lay too far
up and left, right over it (`b_offer_view.gd`, fight's). Mended, with a test (red without, green with it). The tests that touch the change: 6 scripts, 41 tests, 0 failing.

**Long runs on the merged state** (d53945a68): eight runs of up to 900 presses, from the title, raids, HQ, the last boss. No crash, no freeze, nobody stuck, no script error.
3 won, 2 lost, 3 unfinished (each time the raid that begins again after CONTINUE: your answer is read, thank you; cityraid and raidend build it).

**A correction**: I wrote that a seed gives the same presses again. Nearly, not always: what is loaded beside the game takes its own time. So a find is
repeated from its save (`--save=<file>`), not from its seed. `docs/TEST_SUITE.md` says so now.

Next: the picture check (`--window`), the store and NEW CAMPAIGN after an end on purpose, then the parts of batch 30.

# doors: the mouse that plays, ready to join — d53945a68 (31 Dec)

Stands on hub 1df95d010 (batch 28 and the HQ table's BACK).

**The tool**: `python3 tools/playtest/play_by_mouse.py --runs 1,2,3:raid_incoming,4:hq_ready --steps 400 --jobs 2`. Described in `docs/TEST_SUITE.md`,
rules that came out of it in `docs/DECISIONS.md`. The seed gives the same presses again. It also goes home to the title now and then, presses BREACH
and compares the campaign: 39 times in the last long batch, always the same campaign.
**The short version is a test**: `tests/integration/test_play_by_mouse.gd` (one run left and continued, one raid; about 3 minutes, tier full).

**What was played**: about 25 long runs of 300 to 1000 presses: from the title, raids, HQ, the last boss. Won, lost and unfinished ones. Before the merge,
the last eight runs had no crash, no hang and nobody stuck. Not played: a picture check (`--window` exists, never tried), the shop on purpose, NEW CAMPAIGN after an end in long runs.

**Found, worst first**
| | What the player meets | Whose | State |
|---|---|---|---|
| 1 | The street: no room can be chosen with the mouse | doors | mended 50f624820 (you have it) |
| 2 | **The run at their HQ freezes for minutes** (3 of 6 runs from `hq_ready`): a pencil line that ends a million px away was searched px by px | world, rooms (`street_route_overlay.gd`) | mended a499e26b5, test |
| 3 | **The game crashes** on CONTINUE after a reward when cards and implant are both skipped: one press sends two moves, the second freed the button | doors (`BView.bury`) | mended c10ef515e, 5c8643b6a, test |
| 4 | After DEFEND a press on the calling place opens the HQ table over the raid's announcement: no way on | doors, cityraid | mended a4547f458, test |
| 5 | A raid that takes the last of the crew: script error, no way back | cityraid (`raid_over.gd`) | mended 6b771e1b7, test |
| 6 | The HQ table could be opened over a raid by its tab, and could not be left from the NETWORK map | doors, panels | mended bcecb865a, 6b771e1b7, tests |
| 7 | **A raid left in the middle for the title starts over after CONTINUE**, at DEFEND. TECH_SPEC says a raid resumes where it was left | cityraid, raidend | **open**, too large for me to do in passing |
| 8 | TO THE CITY lies over the HQ table's archive | doors | mended c10ef515e, test |
| 9 | Left for the title from the NETWORK map, TO THE CITY hangs over the title; a press on it broke the way back in | doors | mended d53945a68, test |
| 10 | The page of combos in a raid closes only beside the sheet | cityraid | open, theirs |
| 11 | Over a campaign's raid PAUSE, HQ and CREW show the campaign's facts, not the raid's: `RaidPanels.mount` is called in tests and labs only | cityraid, panels | open |

**Question to you** (nothing waits for it): 7, is it meant? A raid that starts over can be tried again as often as one likes. If it should resume, the raid's
steps have to go into the save.

**Checks**: the tests that touch what changed against hub 1df95d010, in the copy, 2 shards: 81 scripts, 563 tests, 0 failing, 1 pending. Not the full suite.
The long runs above were before the merge with batch 28; on the merged state only the short version and three brisk runs have played. Long runs on it start now,
their findings come here next.

**For others**: `LevelWay` (city) gives the photo back in the moment it ends, not a frame later. end's line for SCREEN_END and their `run_bridge.gd`, raidend's
`b_campaign_loader.gd` (8a564d7b8) and firstnight da775d08b are not in this hash; no objection to any of them.

# doors: the mouse that plays, first find — 50f624820 (31 Dec)

**In the street no room can be chosen with the mouse** (in 27 and 28 too): the empty page frame of `BGame` lies over the street and takes every press.
Only the keys 1 to 3 worked. Mended in 50f624820, with a test that presses (red without the change, green with it). It stands on hub 8a4df26e3 + firstnight
d4a6c74e7. `check.py pre` run, no wide run yet. Worth taking early, everybody with a mouse meets it.

The tool plays headless, about one press a second: title, first night, city, a whole run with fights and home again. More seeds, raids, HQ and the end
are running next; the list of findings follows here.

# doors: for batch 27 — finished hash 96e4d0f27 (31 Dec, 11:29 UTC)

One branch with everything you named: hub 814cab38e, panels 3067e4b2b, firstnight 768a3d86e.

**Wide run** (cba46215a against the hub, 2 shards, complete, no crash): 180 scripts, 1311 tests, 1 failing, 3 pending.
The one was `test_tools2_move_coverage`: panels took the old HQ screen away, and the test did not look where a talent is taken now
(`TalentPickPanel.move_text`; the move itself was never missing). Mended in 96e4d0f27, that test is green. After it I ran this test only, not the
wide run again: the commit changes nothing but the test file.

**firstnight d4a6c74e7 stands on top of this hash** (the guided fight's house, the ring read when the door opens). They report 180 selected scripts,
0 failing. If you take that one you have both; I have not looked at their two new commits yet and merge them next.

**Your points**
1. `test_import_b`: green. The importer's extra fields are out again, the levels have a file of their own. This takes back what my last report said
   about the importer. The bare sort (`end_campaign.gd:79`) sorts whole numbers (`Array[int]`), so it stands in the test's list of proven ones.
2. firstnight's hooks aa8326802: yes, taken as they are, `title_city.gd` too. START to the first operative's page is filmed, without a cut.
3. SEED only on the new campaign's page. NEVER SLEEP hangs under the sign, clear of its edge and of CONTINUE's line.
4. RESTART FIGHT and RESTART RAID are out; only the campaign, same seed.
5. First operative: the implant's name stands on the post-it only, START has panels' strip.

**runend's BSaveAhead is not needed**: `BCampaignLoader` already reads the save CONTINUE would open on a thread as soon as the title stands, and
the way in covers the wait if somebody is quicker. I told runend. What is left is making the replay itself cheaper (helper 1).

**Also mended**: `test_ptt2_wheel2_view` failed only after other scripts. A notebook closed at once left a deferred lambda behind
(`b_roster_book.gd`). Shown by running the same 24 scripts in the same order: red without the change, green with it.

**Small change in end's file**: `campaign_end_view.gd`, `is_up` and `told` are public now.

**Seen in the films, not mine to change**: on the end page the three tabs (PAUSE, HQ, CREW) lie over the case file's own tab.

**Open**: H1, H3, H5, NEW CAMPAIGN over a running one, and resume (end). A4 waits for the campaign rules.

Films (`films/`): `s5_new` (START, first night, first operative), `s5_run`, `s5_city`, `s5_room` (CONTINUE and home again), `s5_slots`, `s5_lost`,
`s5_won`, `s5_next` (from a lost end to a new campaign), `s5_again` (restart the campaign). Pictures: `s5_title.jpg`, `s5_first_operative.jpg`.

## 31 Dec, 08:25 UTC: slice 5 (title and doors) stands on hub bbf5a785b: `claude/helper-doors` = b3d3fdf4c

**Not finished checking:** the wide test run on this hash is going now; its result comes here next. The tests of title, doors, slots, city page and pause pass.

Picture `films/s5_title.jpg`, film `films/s5_run.mp4` (title, BREACH, street, home again; no cut, no wait over the roofs).

**The critics' points on the title**
- One menu: the sticker is the button, its plain word stands beside it in marker (CONTINUE, NEW CAMPAIGN). MORE, THE CELL, the slots and the new campaign's page are notebook paper with tape. No blue frame and no pad hint is left. OPTIONS and the quit and delete questions are the pages PAUSE has.
- The hang over the harbour: the street only began to build after BREACH. It is now built while the player looks at the title.

**In the game now:** three slots with the port's saves, the old single save taken over once; START and CONTINUE to the city, the street or the room; MAIN MENU home; the end of a campaign over the city (`BEndPage`) and home with its light; RESTART FIGHT, RAID and CAMPAIGN from PAUSE; the loot sheet's corner has a smallest size.

**Found and mended on the way**
- Looking at NEW CAMPAIGN built another city each time, and cities stay in memory (about 170 MB each). It now offers one city until a campaign has begun.
- Fourteen older test scripts wrote into the player's real save slots. A test run now has slots of its own.
- The next content import would have wiped `levels_won` and `level_max`. The importer now writes them.

**Rows changed:** `docs/CURRENT.md`: Title; Raids at their HQ, end of a campaign. `docs/DECISIONS.md`: two entries of 31 Dec.

**Question for the designer, not blocking:** may the page for the first operative lie over the live city, as it does now?

**With others:** firstnight builds A3 and A6 on b3d3fdf4c and writes its own small hooks into my files. I made a small change in end's `campaign_end_view.gd` (signal `is_up`, `told` is public). Seen, not mine: on the page for the first operative the implant's name lies under its post-it.

## 2026-12-31: the three small ones after H7

**Finished: `claude/helper-doors` 16a0d41b0.** Hub e97eec75 is merged in. Please take my branch up to this hash: what comes after it carries fight's joined tree (see Next).

1. DISPATCH after an abandoned campaign: "We stop here. Lie low." With everybody in the roster alive: "We stop here. Nobody was lost. Lie low." For every corporation (`content/voice/dispatch_any.tres`). I wrote "lost" and not "taken", because the roster only knows who is dead. The lines are plain text in the .tres; no text export was made. DISPATCH's later voices (drift) have no version of their own.
2. The light that could jump: it did. From the dark title into a run of another campaign the light came back only in part; now it is all there when the camera is down. Film `films/title_dark_other_run_and_back.mp4`.
3. A campaign that ends straight out of a run: `films/H7_in_the_game_lost_out_of_a_run.mp4`, `films/H7_in_the_game_won_out_of_the_boss_run.mp4`. In the first the lab sets the loss itself, because in the rules as they are a lost run does not end a campaign. In the second the real rules end it. The boss's fight itself is skipped. Found and mended on the way:
   - The streets glowed white while our light went out.
   - A tooltip of the run's end showed over the street.
   - The light of the house went out in one step as the camera set off.
   - **After every run**, not only the last: the lit room and the shutters changed in one step when TO THE CITY was pressed. Now all of it stays until the camera has left. Film of an ordinary return: `films/run_won_to_city_to_title.mp4`.

Files outside my group: `end_world.gd` (`stands_with`), `netrun_scene.gd` (`finish_run`), `hq_scene.gd` (`end_line`), a comment in `voice_line_data.gd`.

Tests: wide run of 16a0d41b0: 1872 tests, **1 failing**, 88 pending. The one is `test_anim_r4_combat`, `test_loot_not_taken_falls_before_the_page_leaves`; alone it passes (3 of 3), and it passed in the wide run an hour before. Cause, as I read it: `loot_sheet.gd` draws the peeling corner as soon as `peel_t` is over 0, and right at the start that triangle has no area, which Godot reports as an error. Not from my change (the file is as it was in October) and not mended by me; it wants a smallest size before it draws. Schema and content checks pass.

Not done: one line on the slots page about the old `campaign_b.save`. It comes with the port's saves, there is nothing to say yet.

**Next:** fight says that slice 1 and batches 12 to 18 are on `claude/helper-fight` 6cd214a44 and that slice 5 (launch, new campaign, CONTINUE, into a run, end to title) is mine. I merge that tree into `claude/helper-doors` and do it there. If you want it on another branch, say so.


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
