# Report of group runend (newest first)

## Report 26: one of a thing is singular — f7f7e931aa

**f7f7e931aa** on claude/helper-runend: one commit, for 33. It stands on a merge of your 77bced6a3 with my e7e08c02fc (report 25); it also applies alone on 77bced6a3.

- The helper: `Counted.of(n, "run")` in `scripts/core/counted.gd`. Capitals stay capitals; a plural without an s is given ("way on", "ways on"). One test over it, `test_counted`.
- The end page: "CELL 02 // 1 RUNS" → "CELL 02 // 1 RUN"; "Sapper, 1 runs" → "Sapper, 1 run"; also "1 netrun", "1 campaign won".
- The same everywhere else the game counts: credits, stickers, cards, wedges, turns, segments, slots, sites, hacks, weapons, devices, stars, sectors, schematics, entries, raid assets; in the raid blocks, steps, units, corners, pieces, roadblocks, traps, credits.
- "health lost" and "3 of 12" have no plural to mend. Left alone: texts of the old raid that no screen shows, and raid_b.tres / the combo cards, where the number is fixed in the data and is never 1.
- It touches words only, in six files of `scripts/core/raid_b`; nothing in `scripts/ui/raid_board`.

Import and parse_check clean on the merged tree. Smoke clean. test_counted is among the scripts below.

Tests picked for the whole difference to 77bced6a3 (116 scripts, in the quick step and 8 batches): 58 + 9 + 136 + 118 + 95 + 186 + 94 + 104 + 177 tests, 1 failing.
- The one failing is `test_playtest_tools`: its Python tool asks for Windows (`ctypes.windll`), so it cannot pass on this machine. Its files are the same as in 77bced6a3.
- Half of batch 6 ran out of memory here and wrote no results. Its 9 scripts were then run one by one, and all 9 pass; they are not in the numbers above.

## Report 25: e7e08c02fc for batch 33, wide check green

**e7e08c02fc**, on batch 32 (9cb1183fc). **Wide check against it:** parse and smoke clean (no content file touched, so no content check); the quick step 57 tests, then 130 tests in 8 batches; 0 failing, 0 pending.

**What is in it, on top of 32:**
1. The two raid waits of Report 24, measured again on 32: 2.8 s each from the second raid on.
2. **The ring stays.** Once the place a raid wants has its ring, only the way is drawn anew. The new test fails on the old code (18 pictures without the ring) and passes now.
3. **The sudden red.** It was the scar of what they burned, drawn only when the city was given back. Now the ground goes dark, and the scar and the smoke over it come while the camera goes up.

**Pictures:** `films/ring_stays_after.jpg` (before: `news_of_a_raid_after.jpg`), `films/scar_comes_after.jpg` (before: the last row of `keep_to_city_later.jpg`), film `films/evening_raid_later.mp4` (new). The colours differ from the older strips because 32 has city's new ones.

**For your join with cityraid:** cityraid has built on my 36784a73b. In `RaidLive.show_on` my merge with 32 settled one line; what is right is both together: `view.open(model, model.frames.size() - 1, false, seen, near)`. With `0` in place of the frame count a raid that was left in the middle would open at its beginning.

**The designer's rule on tests:** the tests I added set up their state. My lab for the evening films still lets a bot play the raid; no test uses it, and it proves nothing about winning. I give it the evidence number when I film next.

**Free from here.** Nothing of mine is open except the clean-up script of hold, when it comes, and a walk of the evening on 33, if you want one.

## Report 24: the two raid waits, 2.8 s each; for 33, not for 32

**36784a73bc** on `claude/helper-runend`, one commit on top of 139b8077ac, still batch 30. **32 stays with 139b8077ac.** I bring this onto 32 when it is out, mend the ring there, run the wide check and then hand you one hash for 33.

| Joint, from the second raid on | Your limit | First raid (as before) | Now |
|---|---|---|---|
| TO THE POSTS -> START | 3.0 | 4.0 | 2.8 |
| KEEP -> city | 3.0 | 4.0 | 2.8 |

- **TO THE POSTS:** the board had a short opening for later raids already. The campaign never asked for it, because nobody told the board that a raid had been opened before. Now it is told.
- **KEEP:** the way back runs 1.75 times as fast; same pictures, nothing cut, a press ends it.

**Tests:** test_raid_from_city 1, test_cityraid_joined 5, test_city_round 11, test_raid_left 2, 0 failing; the check for the short opening fails on the old code. No wide check of this hash yet.

**Films:** `films/evening_raid_later.mp4` (the raid part as a later raid), strips of every second frame `films/to_the_posts_later.jpg` and `films/keep_to_city_later.jpg`. The first raid's length is in `evening_raid_after.mp4`.

**Seen, not mended:**
1. **The lost ground turns red in one picture.** After KEEP it goes dark, stays dark while the camera goes up, and becomes red at once when MARKET comes. The colours are city's; I look at it on 32 and mend it there if it is still so, unless you say it is city's.
2. **The campaign does not remember what a raid has shown.** The names of combos and the kinds of traps are shown at first-time length again in every raid: the board can take the list of what was seen, but it is always handed an empty one, and it is not saved. This touches the save. **Question for you:** mine, or cityraid's?

## Report 23: the final numbers on film, all inside your limits

At **139b8077ac** (the hash you have for 32), a later run on batch 30, 12 fps:

| Joint | Your limit | Before | Now |
|---|---|---|---|
| last pick -> report | 3.5 | 5.2 | 3.1 |
| report -> city, all told | 3.5 | 5.1 to 5.5 | 3.3; with a tier's word 3.4 |
| pick -> street | 1.4 | 2.0 | 1.3 |

**Films:** `films/evening_run_after.mp4`, `films/evening_raid_after.mp4`; the ones from before are `evening_run.mp4` and `evening_raid.mp4`.
**Strips, every third frame:** `films/keep_to_city_before.jpg` and `_after.jpg` (the jump), `films/news_of_a_raid_before.jpg` and `_after.jpg` (the false way).

These pairs are not from the same state: "before" is my own join on batch 29, "after" is batch 30, where cityraid has moved the camera at KEEP. Same seed, same place lost. They are 1280x720, not 1920x1080.

**New, found in the "after" strip, not mended yet:** when a run brings a raid, the red ring round the wanted place goes on, off, on, off and on again within about 1.5 s, before it stays with the way. It blinked once before; since my mend of the false way it blinks twice, because the news now rings the place sooner. Cause: `CityView` starts the ring afresh whenever its model is shown again (`_follow`) and when the way is found (`draw_way_again`). city is changing both functions, so I leave 139b8077ac as it is and mend this on 32: a ring that has been shown stays. It is no reason to hold my hash back, but you should know it is in there.

**Left from the table of Report 20:** #6 event, #7 shop walls, #8 SKIP, #9 ROSTER are with their owners. #2 is done.

**The longest waits now:** TO THE POSTS -> START 4.0 s, KEEP -> city 4.0 s, both once per raid. **Question for you:** shall I bring these two down as well, to 3 s say? Until you answer I leave them.

**Next, when 32 is out:** the same walk on it, with an eye on city's camera move when a raid's way becomes known.

## Report 22: 139b8077ac for batch 32, wide check green

**139b8077ac against 3aed80c93 (batch 30):** parse, smoke and content clean; the quick step 54 tests, then 332 tests in 8 batches; 0 failing, 0 pending. It can go into 32. It stays on batch 30, as you said.

**What is in it:** batch 30, the four mends of Report 20 (KEEP without a jump, no false way in the news, the small photo and the lost place's sign), the shorter waits of Report 21, and the lab.

**For your join:**
- `answer_view.gd`, `b_reward_screen.gd` (two lines) and `b_city_page.gd` (three lines) are files other groups work in too. The group "the city answers" and fight are told.
- city has changed `CityView.draw_way_again` on its branch: it moves the camera when a raid's way becomes known. I have not seen the two together. I look at that joint once 32 is out.

**Still open:** the film of the final numbers is rendering. 139b8077ac only changes five numbers after the last film, so the times inside your limits are by calculation until then.

## Report 21: on batch 30, the waits shortened; wide check running, do not merge yet

`claude/helper-runend` is at **139b8077ac**: batch 30 (3aed80c93) merged in, the mends of Report 20, and your shorter waits. **The wide check against 3aed80c93 is running now, and the evening is filmed again after it.** The hash for 31 comes with that result.

Measured on film (12 fps, a later run) at 451e1bcefe, one step before this hash:

| Joint | Your limit | Before | Measured |
|---|---|---|---|
| last pick -> report | 3.5 | 5.2 | 3.0 |
| report -> city, all told | 3.5 | 5.1 to 5.5 | 3.4; with a tier's word 3.7 |
| pick -> street | 1.4 | 2.0 | 1.5 |

Two of these were still over your limit, so 139b8077ac makes the news and the pick a little faster, and gives TAKEN 0.2 s more to be read. By its numbers all three are now inside; the film will show it.

- MOVE IN can be answered earlier than the table says: it is there as soon as the camera rests, while the news goes on.
- The campaign's first run keeps its length, but not the pick: that is faster from the first fight on.
- A tier that brings new places, and their HQ opening, keep their time. Such a run takes longer than 3.5 s.
- The mends of Report 20 show in the new film: no jump after KEEP, no false way, the small photo at its place. On batch 30 the KEEP stickers no longer lie under the bar (#2 of the table is done).

## Report 20: one whole evening walked, joint by joint; three faults mended

`claude/helper-runend` is at **9d888d9987**, still on batch 29: batch 30 was not on the hub when I looked.

**What was walked.** The real game with the mouse, eight rooms (six fights, an event, a shop), then a second evening that ends in a raid. It is filmed on the state I joined here myself (firstnight 11b984f01, helper-1 a9180cccb, fight 7db1eef1c), because batch 30 is not out. The state before the mends: `films/evening_run.mp4`, `films/evening_raid.mp4`, 1280x720, 12 fps. Times are read from 12 fps, so they are good to about 0.1 s.

**Faults, worst on top:**

| # | Where | What one sees | Whose | State |
|---|---|---|---|---|
| 1 | KEEP -> city | The picture jumps to the whole city for 0.8 s, then back to the raid, then goes up. A cut. | mine | mended |
| 2 | KEEP | The offered play lies half under the evidence bar, HQ's coin on it: hard to see and to press | cityraid | told |
| 3 | run won -> city, raid announced | A red way comes from SOLACE HQ; after MOVE IN another one, the real one, from the other side | mine | mended |
| 4 | raid over -> city | The runner's small photo stands in the water for 2 s, then is gone | nobody's | mended |
| 5 | raid over -> city | The runner's card keeps the sign of the lost place until all is over | nobody's | mended |
| 6 | event | The STASH box is there, and gone, from one frame to the next; every other room has a way in | rooms | told |
| 7 | shop -> street | One goes in between blue walls and comes out between green ones | rooms | told |
| 8 | reward page | SKIP needs a second press, CONTINUE; by design (RW11) | fight | your decision, below |
| 9 | HQ table, ROSTER | Two BACK side by side; POSTS directly under the corner signs | panels | told |

**Seconds until one can act:**

| Joint | Seconds |
|---|---|
| last pick -> the run's report (TAKEN lies between) | 5.2 |
| report -> the city can be answered | 5.1 to 5.5 |
| TO THE POSTS -> START | 4.0 |
| KEEP -> the city is mine again | 4.0 before the mend |
| the raid's last step -> NEXT | 3.8 |
| DEFEND -> TO THE POSTS | 2.7 |
| pick -> street | 2.0, after every fight |
| ENTER -> fight | 1.5 to 1.6 |
| NEXT -> KEEP | 1.4 |
| fight won -> reward page | 1.3 |
| street -> shop, and back | 0.9, 1.0 |
| street -> event, and back | 0.8, 0.8 |
| HQ table, a book closed, back to the city | 0.3, 0.9, 0.3 |

I shortened none of these. A press ends the long ones at once; the walk did not press.

**The mends, and what is checked:**
- #1: `RaidFromCity._leave` gave the city the one camera back before the board had gone. The new check fails on the old code and passes now.
- #3: the news now say which place they want and draw no way until the rules have found it. The city at rest did so already.
- #4, #5: `CityHand.pin`, used by `RaidOver`.
- Passing, 0 failing: test_raid_from_city 1, test_cityraid_joined 4, test_b_city_page 14, test_raid_left 2. **No wide check of this hash yet**; I run it against batch 30.
- An "after" film of the raid evening is rendering now. Until it is in the next report, the mends are proven by tests, not by pictures.

**Seen on the side:** test_raid_from_city can turn red by chance: once in five runs the engine could not draw a trap's sticker as it peels off (`raid_board_glyphs.gd:141`). It is the raid board's; cityraid is told.

**Question for you:** #8, should SKIP on the reward page go on at once? It saves a press after every skipped fight. I would say yes; fight changes nothing until you answer.

## Report 19: wide check of 5a468f4c85 green, for batch 30

**5a468f4c85 against 1a3cbdab0:** 459 tests in 8 batches, 0 failing, 1 pending; parse, smoke and content clean. It can go into 30.

**For the merge into 30:** NETWORK is gone with firstnight's 11b984f01. What I had made to keep it off the coins goes with it: `_network_up` and its call in `b_city_page.gd`, `network_at` and `network_air` in `city_view_look_data.gd`, and in `test_b_city_page.gd` the half of `test_network_never_lies_...` that looks for the sign. `BCityPage.clear_of` and `CityView.coins_at_rest` may stay if city wants them for its line; otherwise they can go too.

**Pair for "under our mark"**, 1920x1080, same state and frame: `films/under_our_mark_before.jpg`, `films/under_our_mark_after.jpg`.

**The walk of one evening:** the lab is on my branch (7e5490f4f3, `tools/transition_lab/evening_lab.tscn`; nothing of the game is changed by it). I am filming it now on a state I joined here from firstnight 11b984f01, helper-1 a9180cccb and fight 7db1eef1c. fight's commit conflicts with helper-1's in seven files. I put those together only for the film, without tests, and push nothing of it: the real joining is yours. The table comes first, then the mends, on your batch 30.

## Report 18: the way into a run, its weakest joins mended; the playtest bridge; on batch 29

`claude/helper-runend` is at **5a468f4c85**, with your batch 29 (1a3cbdab0) merged in. When hold's script has a hash, I run it first and merge after.

**Checks.** On the merged tree parse is clean and these pass: test_b_run_end 11 tests, test_b_city_page 13, test_b_stage 15, test_tools2_move_coverage 2, test_suite_integrity 8; 0 failing. The wide check of this hash is starting now; its result comes in the next report. `test_playtest_tools` cannot pass on this machine: it needs Windows (`ctypes.windll`).

**The way in, joint by joint** (first run, FOG HARBOR, seed 2; the times are the same before and after):

| Part | Time |
|---|---|
| JACK IN until the street's page is up | 6.5 s (later runs: 3.0 s of dive) |
| ENTER until the fight's page is up | 2.0 s, without rooms' 0.3 s less |

There is no cut in it. Mended:

1. **The runner stayed behind.** The photo faded out as the dive began, and a card stood in the street. Now the photo comes down with the camera and lands in that card.
2. **The chosen place went dark on the way**, so one fell into any part of the city. Now it stays lit until the street's lights take over.
3. **NETWORK lay on CRANE YARD's coin** once FOG HARBOR was chosen, and that place could not be pressed. Now it goes up until it lies on no coin that can be taken.
4. **The runner's card blinked out** for about 0.2 s as the fight's page came in. Now it stands until the page is whole.

**Pairs, 1920x1080, same state and frame** (`films/way_in_*_before.jpg` and `_after.jpg`): `1_network`, `2_way_down_high`, `3_way_down_low`, `4_before_the_street`, `5_runners_card`. The last pair is one frame apart, because the way down ends one frame later at 12 fps; both show the page at the same strength. The film is `films/port_way_in.mp4`.

**The playtest bridge.** While a run's end is in the picture, a tester is offered only what is seen: `to_the_city`, or `continue` at the lost fight. With the report over it, the report's own moves. Three of the run-end tests now go on through that list. I have not played a whole run through the harness.

**Under our mark:** what was taken goes below it now, the mark stays free: `films/port_won_implant.mp4`, filmed anew at 43b7f39359. Its before / after pair follows.

**Files of others I changed:** city's `city_view.gd`, `city_view_look_data.gd` and `b_city_page.gd`, and `world/city_run_way.gd`. City is told. Nothing of rooms.

**Seen and left alone:**
- With a place chosen, PUT SOMEONE ON A PLACE runs over RAVEN MAST's coin (city is told).
- From about 1.2 to 1.6 s after ENTER the camera rests before the open store, with a slice of the ring already showing at its left. Rooms are told; their 0.3 s may have dealt with it.
- The three equal windows at the first choice: rooms do them next.

## Report 17: wide check of 8d1709373b; one red test that is panels', for 29

`claude/helper-runend` is at **2944d190f0**: what was taken goes round **under** our mark now. test_b_run_end 11 tests, 0 failing; not filmed yet.

**Wide check of 8d1709373b against 8a4df26e3:** 1719 tests, **1 failing**, 4 pending; parse, smoke and content clean.

- **For 29:** the failing one is `test_tools2_move_coverage.gd`, `test_every_move_head_...`: "move head 'op' (b_start_pairs.gd) is not named in MovesB.HEADS". It fails alone too. It came in with panels 13299781a5, not with my changes, and is still so on their 34b2732b1a. One line in `scripts/ui/kit/moves_b.gd` should mend it. Panels are told; I did not touch it.
- `test_shared_transitions.gd` left a mouse setting behind; batch 28 names a fix for that.

**The way in** (city, photo to a place, down into the street, first room): being filmed now. I have asked rooms which files they are in.

## Report 16: the way out of a won run, its three weakest places mended

`claude/helper-runend` is at **8d1709373b**, with panels 13299781a5 merged in (portraits, their finished report). Hub 28 is not in it: I wait for your 29.

I went through a won run picture by picture, from TAKEN to the city at rest. It is one take without a cut. The three weakest places:

1. **TAKEN had no moment of its own.** The report covered it about 0.7 s after it landed, and half of a TO THE CITY came up that nobody could ever press. Now no verb comes when a report follows, and the picture stands 0.7 s longer (`RunEndLookData.page_after`). A press goes on at once.
2. **What was taken went nowhere.** It fell out of the picture with the papers. Now its chip, note or photo comes off the sheet, stops beside the runner's photo and slips behind it, and they go home together (`TakenPiece`). With SKIP nothing comes along.
3. **The city's news stumbled.** The names of the places flashed up, vanished and came back; then nothing happened for some 2 s before TIER 2 OPEN, because that wait was made for places that light up and here none did. Now the names come once, after the camera's last move. A tier that brings no new place in reach is told at once, and its word hangs clear of the names.

Two small ones with them: the +$ stands over the money, where BACK TO HQ covered it before; and the report's photo of the site no longer has a strip of the runner's photo at its edge.

**Films, each with its sheet (.jpg):**

- `films/port_won_implant.mp4`: the new implant is taken. All of the above is in it.
- `films/port_won_operative.mp4`: the new operative is taken. Filmed one step earlier: TIER 2 OPEN still lies over PEPPER MARKET there.
- `films/port_lost_face.mp4`: a lost run with the new portraits. Filmed before these changes, which do not touch it.

**Files of others I changed:** `answer_view.gd`, `opening.gd`, `city_hand.gd`, `city_news.gd` and their two look data (the city's news); `b_netrun_reward_view.gd` (panels: one new function, `piece_of`). Both groups are told.

**One thing I left:** on its way the piece passes over our mark on the house for about half a second. If that bothers you, it can go below the mark (`RunEndLookData`, `piece_*`).

**Checks on 8d1709373b:** parse of the whole tree clean, smoke and content clean. test_b_run_end 11, test_city_answer 11, test_city_news 11, test_b_city_page 12, test_suite_integrity 8 tests, 0 failing. The wide check runs now; its result comes in the next report. The one for 44e3a656bc is done: 398 tests, 0 failing, 1 pending.

**Next:** that result, then your 29.

## Report 15: nobody left, with the run's own picture AND the photos of all the lost; who is down has no post

`claude/helper-runend` is at **44e3a656bc**.

**The two fit together.** I merged my branch with end 765fed077 on trial (here only, not pushed) and filmed it: `films/port_core_nobody_all.mp4` (sheet .jpg). At their HQ the camera stays where the run left it, FLINT and MOTH come in to OZZY's photo, then it rises past the Core with its halls still open, our ground goes dark, the photos fall, the file comes. No cut. In a street it joins the same way; I looked at that without the others' photos.

**One thing to change, in end's file:** the Heat line vanished at once when their stage began. `RunEndStage.hand_over` can now let it fall with the word. In `scripts/ui/b/b_campaign_end.gd`, `_last_lights`, `told.hand_over()` has to become **`told.hand_over(false)`**. The film has it. I have written that to end. Until it is in, all works as before.

**How I solved the three conflicts of that trial**, if it is of use to you for 28 and 29:

- `b_game.gd`, `_show_end`: `end.setup(gs, last.hand_over())`, and after it my `take_over` for the case that `ending.stage` is still there.
- `b_stage.gd`: end's `not view.has_room()`; in `_shut` my branch for the last room's lock, asked only when `not lock.stays`.
- `helix_route_rig.gd`: mine whole (`HelixWindows`), so end's `_put_out` and its fading of the climb's haze are not in. With mine first in `BRunEnd._place`, end's `EndCrown` is not reached for a run lost in the last room.

**Who is down has no post:** no sign on the crossed photo and no small one at the place, from the moment the loss shows (`city_hand.gd`, test in test_b_city_page). City knows.

**Giving up:** understood, nothing is added.

**Checks on 44e3a656bc:** parse of the whole tree clean; test_run_end_stage 7, test_b_run_end_at_hq 7, test_b_city_page 12 tests, 0 failing. The wide check against 8a4df26e3 runs now; its result comes in the next report. The trial merge itself had its parse check and the films, no tests.

**Next:** that result; then hub 28 when you tell me it is out. WON and LOST wait for the portraits.

## Report 14: 27 merged; the last runner lost joins the campaign's end; the tiny photo is gone

`claude/helper-runend` is at **4e2068aa19**, with hub 8a4df26e3 merged in. Ready for you to take.

Films, each with its sheet (.jpg):

- `films/port_core_nobody.mp4`: **the last runner lost at their HQ.** Word, photo and Heat line fall off, and the end's camera sets off from the very picture the run left. The Core keeps its open halls until the camera is over the whole city, then the case file comes. No cut. Before, the photo was dropped at once and the Core lost its halls under the camera.
- `films/port_nobody.mp4`: the same in a street, joined the same way.
- `films/port_core_up.mp4`: **dying at their HQ outside a fight** (`down_street_core`). See the question below. The name of one of the boss's powers (LONG SEALS) hung over the whole fall; it is hidden now.

**The tiny crossed photo:** the city's hand keeps a small photo at the place of each posted runner, and it took its fade from the picture before. So it stood there whole for one picture. Mended in `city_hand.gd` (`fade`). The film shows it gone.

**Question: giving up a run.** I found no such move in today's game: not in the rules (`street_session.gd`), not in the pause menu. So there is nothing to film under that name. What plays DOWN without a fight is a runner who dies outside one, and the film shows that: the lab calls the rules' own `street_death` on the climb. I have added no way to give up. If one is meant to exist, tell me whose it is; the picture for it is ready.

**`by_mouse`:** batch 27 had it mended already, nothing for me to do.

**Checks on 4e2068aa19** (against 8a4df26e3): parse of the whole tree, smoke, import and validate clean. The scripts chosen by the diff, 55 of them in eight batches: 398 tests, 0 failing, 1 pending. The step before them: 23 tests, 0 failing. `test_b_run_end_at_hq` has 7 tests now (2 new), 0 failing. The full suite was not run.

**Files of others I changed:** `campaign_end_view.gd` (end: new `take_over`, nothing else touched), `b_game.gd`, `city_hand.gd` and `answer_view.gd` (city).

**Two things to know**

- The merge commit 573cf62bf8 has git's default message without the attribution lines. It was pushed before I noticed, and I do not rewrite a pushed branch.
- **Corrected:** an earlier version of this report spoke of a level sign on the crossed photo in `port_core_up`. It is no level sign: it is the sign of the place the runner was posted at, which the city draws on everybody in the hand who has a post. It appears as the city takes the photo over. The small crossed photo at that place in the overview belongs to the same design and stays until the loss is told. I changed neither. If you do not want them on somebody who is dead, that is a small change in city's `city_hand.gd`; say so and I or city make it.

**Passed on:** raidend wants old raid saves opened with `BOldRaidSave.open`. That belongs into doors' `BCampaignLoader` now; I told both.

**Next:** WON and LOST wait for panels' one source of portraits.

## Report 13: reading saves ahead is doors' work, mine is out

Doors has your ruling A already: `BCampaignLoader` on `claude/helper-doors` (96e4d0f277) reads the slot CONTINUE would open as soon as the title stands, away from the main thread. My `BSaveAhead` did the same and nothing used it, so it is removed from `claude/helper-runend`, now **c7c1782205**. On it: parse check of the whole tree clean, test_suite_integrity 8 tests, 0 failing. Report 12 stands otherwise; the word for batch 27 is still to come.

## Report 12: a run lost at their HQ falls out over the lit city; the word on 16ba4eb0d; one question about a World shader

**The run lost at their HQ** is on `claude/helper-runend` at **16639632a8**. Films, each with its sheet (.jpg): `films/port_core.mp4` (lost in a room of the climb), `films/port_core_last.mp4` (in the last room), `films/port_core_net.mp4` (safety net).

- From a room: photo, DOWN, the room goes dark, the camera goes back out of the Core's window, tips over and falls beside the Core to over the lit city. The city takes over from there, no cut.
- From the last room: its door opens, the Core stands behind it, and the camera falls out there.
- Caught by the net: it stays before the window, SAFETY NET USED.
- Taking their HQ stays the campaign's end, as before.
- **Two faults in the running game mended on the way:** (1) in the last room's fight every refresh of the screen went into the room anew and lost the ring (`b_stage.gd`). (2) When a run at their HQ handed over to the city, the whole Core lit up for one picture (`helix_powers.gd`).
- **Files of others I changed:** `scripts/ui/b/b_stage.gd`, `scripts/ui/rooms/helix_route_rig.gd`, `scripts/ui/rooms/helix_powers.gd`. New: `helix_windows.gd` (what opened the halls in the rig, moved out so that it goes on until the city has the picture), `end_core.gd`.
- Not filmed: giving up at their HQ, and the last runner lost there.
- Known, small: in port_core a tiny crossed photo shows for one picture (1/12 s) as the city takes over. Not explained yet.

**Question: may World's shader get one number changed?** The Core's window is torn when the camera is close: parts of the strand stand before the opening. It is so on the way IN on the climb too, today, not only in my end. Cause: `shaders/city_view/genome_core.gdshader`, `in_room()`, clears the strand only `h.x * 0.5` before the window; with `h.x * 0.9` it is whole. Picture: `films/core_window_before_after.jpg` (left today, right with 0.9; above on the way in, below the choice). It also makes the windows on the climb larger, which was approved as it is.
I had this change in my own tree for some renders before I remembered that World's shaders are not mine to edit. I took it out again before the commit: it was never pushed, and the three films are made with the shader as it is, so they show the torn window. Whoever owns it can put it in, or tell me to.

**Checks**

- **16ba4eb0d (batch 26): no test failed.** All eight batches ran, 0 failing in each; parse, smoke, import, validate clean. But batch 8 ended with exit 1: `SETTINGS LEAK test_hq_table.gd: by_mouse`. The hub 561ea7fa9 without my work does the same when that script runs alone, so it is not from this branch. It keeps the runner from saying green until somebody resets `Settings.by_mouse` there, as test_pause_page does.
- **For batch 27, no word yet.** The full check runs on 20eb2e6a92, which has 53adc9571 in it. So far parse, smoke, import, validate clean; batch 1: 125 tests, batch 2: 176, batch 3: 207 (1 pending), 0 failing. Five batches to go.
- 16639632a8 is that hash plus the one-line light fix. On it: parse check of the whole tree clean, test_b_run_end_at_hq 5 tests, 0 failing; test_the_climb 14, 0 failing. Before it, on the tree of 20eb2e6a92: test_b_run_end 9, test_b_stage 9, test_run_end_stage 7, test_no_bare_id_sort 2, test_suite_integrity 8, 0 failing.

**Next:** the word for batch 27, then WON and LOST filmed again with the right face in the photo.

## Report 11: buying before a raid is there; the full check so far

**Buying before a raid** is on `claude/helper-runend` at 53adc9571c. Film `films/port_buy.mp4`, picture `films/port_buy.jpg`.

- FOR THIS RAID beside MARKET turns the hand from the people to a roadblock and the five traps, each with its price. "2 OF 3" and "1 OF 2" over them; grey, the price struck out and NOT ENOUGH CREDITS when it is too dear. No other words.
- A bought piece flies to the upper right, on the very place the raid's own hand has for it. A press there gives it back for what it cost.
- Bought and given back pieces are inputs of the campaign, so a save keeps them.
- Tests on this hash: test_b_city_page 11, 0 failing. Before the last small change also test_city_view 19 and test_raid_b_bag 4, 0 failing. The full check of this hash has NOT been run.
- Not seen yet: the pile going down with the camera to the posts. That needs cityraid's way into the raid, on their branch; the two lines they need are with them.

**Saves read ahead (your ruling A):** `BSaveAhead` is there and tested (3, 0 failing), not joined to the title. Doors is changing the title and the loading right now, so I sent them the three places to call it and touch neither.

**The full check of 16ba4eb0d** (batch 25 merged): parse, smoke, import, validate and the changed tests (59) are clean; the first of eight batches has 146 tests, 0 failing. Seven run on. I report the word when they are through, at once if one is red.

## 2026-12-31, 10: 7c887ed7e was RED. On batch 25 now: 16ba4eb0d, its check is running

- **The word on 7c887ed7e: red**, by two tests: `test_the_climb` (my run's end took a fight lost on the climb; city's `at_their_hq` line mends it) and `test_tools1_bot` (only in the long run, alone it passed; your batch 24 gives the bot's raid its own seed and stops it at a lost campaign). The rest of that run did not finish: one test process was killed for lack of memory, one ran into the one hour limit. No other test had failed up to there.
- **For cityraid's d1add5bb3, which stands on it:** take 16ba4eb0d in, it has both mended.
- **Hub 561ea7fa9 merged (16ba4eb0d):** import clean, parse check of the whole tree clean; `run_tests:` test_b_run_end 4, test_the_climb 14, test_suite_integrity 8, test_raid_b_fought 4, test_run_on_street 3, test_b_stage 9, all 0 failing and all without leaks. The two checks of older hashes were stopped for it.
- **The loading time** is helper 1's now, all of it, by your order; I keep off those files.
- **The run lost at their HQ** (falling out of the Core's window over the lit city): taken, after the raid work.

## 2026-12-31, 9: 7c887ed7e is NOT the green hash. d4efbc68f is the next one, its check is running

- **What the precommit of 7c887ed7e found:** (1) `test_the_climb` red, my fault: my run's end took over a fight lost on the climb. Mended with the line city gave me; all 13 pass. (2) `test_tools1_bot` red in the long run, but it passes alone, on the hub and on my branch: it depends on what ran before it. Not explained yet; I look at it again if it comes back.
- **The precommit cannot finish on this machine as it is:** its two test processes grew to 7.6 and 6 GB by themselves. One was killed, the other ran into the one hour limit. So I now run the same steps and the same 200 scripts in eight batches (`run_tests.py --shard K/8`), one after another; checked that every script is in exactly one of them.
- **On the hub too, not mine:** `test_the_climb` leaves `RoomLock`s behind at the end (5 objects leaked), so the runner says FAILED with 0 failing tests. I saw the same on 6e97064a9 without my changes.
- **(2) of your order, done:** a raid of the new kind stands in the campaign's list of raids and counts for held raids. Held means: everything was burned. (The site they come for is lost in every raid, so that could not be the measure.) test_raid_b_fought 4, test_raid_b_campaign 11, 0 failing.
- **(3), measured:** ten late raids with eight sites cost **3.0 s** when a save is loaded with nothing kept, **5.9 s** when a play stays after every one (`tools/raid_b/time_replay.gd`). One saving is in already: what may stay is worked out again only when something did stay (it was 3.9 s before).

**A question, as you asked before anything cleverer.** The cache of streets is not enough. Finding the streets is about a sixth of the first number and a third of the second, and they depend on all our ground, the lasting works and the raid's number, not only on the site; a cache in memory is also empty when the game starts. The moves themselves are more than half of the first number. Three ways:
  - A (my pick): replay the save away from the main thread, while the title's way into the city plays. Nothing in the rules changes, nothing new in the save. The usual campaign has four Heat raids and few after them, so about 1 to 2.5 s.
  - B: the save also carries how the campaign stood after the last raid, and only what came later is replayed. Fast, but the save is then no longer just seed and inputs.
  - C: leave it as it is.
  I go on with buying before a raid (4) meanwhile; nothing there depends on the answer.

## 2026-12-31, 8: on the hub's batch 23. `claude/helper-runend` 7c887ed7e (NOT green yet: its one precommit against 6e97064a9 is running, alone)

- **Hub 6e97064a9 merged.** Import clean, parse check of the whole tree clean; `run_tests:` test_b_run_end 4, test_suite_integrity 8, test_run_on_street 3, test_raid_b_fought 3, test_b_stage 9, all 0 failing. Two conflicts: one line of `run_on_street.gd` (both sides kept) and the test manifest (the hub's `test_hq_table` put in again).
- **A finished raid is one input of the campaign** (`gs.move("raid_b:" + the player's moves)`), as agreed with cityraid. The campaign plays the raid again from what the player did and works out the result itself; the board hands over none. Refused, with nothing changed, when no raid waits or it is not over.
- **Which raid waits and which follows** (`RaidBCampaign.waiting`, `following`): a crossed Heat mark's first, then the one after a lost boss, which is the last kind and comes for our HQ.
- **KEEP IT HERE** offers only places in the streets of the raid just fought (your ruling with cityraid).
- **Films of the won and the lost run looked at, not published:** the loot lies over the street as you ordered, no violet, the three tabs cover nothing. But the runner's photo had the wrong face: every class was shown as the hacker, up to the moment the city took the photo over. Mended and tested; the films are made again after the precommit.
- **Still open, mine, next:** a raid of the new kind does not count in the campaign's list of raids yet (the armory's fresh goods and the end page's count hang on it) nor for the milestone of held raids. Then buying before a raid.
- Not measured: how long loading a save takes with several such raids in it; every one is played again and its streets are searched again.

## 2026-12-31, 7: on the hub's batch 22. `claude/helper-runend` c54688a61 (NOT green yet: precommit comes after the film)

- **294dc0838 on its own: given up.** You want one green hash on this hub, so I stopped both of its unfinished checks. It never got a line. (One half had been killed for lack of memory, because I ran a test of my own beside it. No failing test had shown up in what had run.)
- **Hub 61e6c9cd4 merged:** import and smoke test 0, parse check of the whole tree clean; `run_tests:` test_b_run_end 4, test_run_bridge 4, test_suite_integrity 8, test_b_stage 9, all 0 failing.
- **The bar over the loot keeps the old Heat** until the city counts (city's hint). Tested.
- **PAUSE, HQ and CREW over a run's end:** my test demanded none, because they knew nothing of this game. With batch 22 they do, so now they are there as everywhere, and the test demands that they are the game's own. Whether they cover anything the film will show.
- **Now:** films of the won and the lost run; then ONE precommit against the hub, with nothing else running. That hash is the one to take.

## 2026-12-31, 6: the raid goes back into the campaign, raidend's J2.13 merged. `claude/helper-runend` 343b20ca9 (no precommit of it yet)

- **The way back:** `RaidBCampaign.take`: sites, people, credits, our HQ, the campaign's end. Heat stays, as in the browser.
- **Bought pieces and HAGGLER:** raidend's c99d63a1c is merged. The raid gets the bag when it begins (`RaidBShop.hand_over`), so buying does not make it look for its streets again. A bought piece never stays. My own number 4 is gone.
- **Tests:** parse check of the whole tree clean, import and smoke test 0; `run_tests:` test_raid_b_after 5, test_raid_b_next 7, test_raid_b_campaign 8, test_suite_integrity 8, test_no_bare_id_sort 2, test_b_campaign_save 10: all 0 failing (the save test before the merge).
- **Your two answers** stand in DECISIONS, marked as yours for now. Checked in the code: only runs raise Heat, or moving somebody to a site already won. So no raid comes before the first run.
- **KEEP IT HERE, please object if you want it otherwise:** cityraid's board can show it already (up to three stickers, the work at its place, KEEP NOTHING, before the camera goes back). So they show it, I keep the rules, and I build no second one.
- **Open:** a raid's moves must become inputs of the session, because a save is replayed. Told to cityraid; I build the session's side when their raid runs in the game.
- **EARLY WARNING** (f1d2ef50d): "A raid shows all its groups from the start.", J2.13's own words and exactly the rule. Changed in the prototype page, exported, imported; `check_import` and `validate` 0, test_import_b 17 and test_pcw1_cell_doctrine 12, 0 failing. Two things to know: until the new raid is in, the line promises more than the old raid shows; and `strings.csv` is some 130 lines behind the tree, I changed only this one line of it.


## 2026-12-31, 5: the loot over the street. `claude/helper-runend` d7302a439 (NOT to be taken yet)

**Precommit of 294dc0838: late, by my mistake.** I edited the loot page in the same tree while the check was running on it, so that run proves nothing and I stopped it. A new one runs on the untouched 294dc0838 (base 29a047df4) since about 05:45Z; nobody edits there. Please wait with 294dc0838 until its line is here.

**The loot after TAKEN lies over the street:** built. Photo and TAKEN go out at their side, the street a third darker, the two papers slide in from below and leave the same way; no picture of their own. Any press ends the move at once. Parse check clean on the changed files; `run_tests: 4 tests, 0 failing` (test_b_run_end), 3 and 8 for the two page tests. **Not yet seen in a picture:** the film follows once the precommit is through (both at once had run the machine out of memory).

**The campaign told to the raid:** `RaidBCampaign.stand(c, kept)` gives cityraid what `RaidBScout` needs, out of the campaign we play. The thirteen districts of both cities are the same. `run_tests: 5 tests, 0 failing` (test_raid_b_campaign). It only reads; the way back into the campaign comes next. I put it before the buying because cityraid waits for it, and the buying needs it too.

**Two questions to the designer, in DECISIONS:** the raid's upgrades have no source in this campaign (a raid gets none); and the campaign starts with no district of ours, so a raid before the first won run goes straight for our HQ.

**A mistake of mine found and put right:** `RaidBScout` did not notice when only the talents, EARLY WARNING or what stands in the streets had changed, and would have given the older raid back. It is in 294dc0838 too; nothing in the game calls it yet. `run_tests: 7 tests, 0 failing` (test_raid_b_next).

**KEEP IT HERE:** I asked cityraid for one stop before the camera leaves the raid map. **Next:** the film of the loot, the way back into the campaign, then buying.

## 2026-12-31, 4: the run's end in the joined game, and what a raid leaves behind. `claude/helper-runend` 294dc0838

**1. The end of a run, up to the city, on fight's tree: done.** Filmed in the joined game (`b_game`), no cut in any of them:
- **Lost** (`port_lost`): DEFEAT, the ring goes to them, the photo comes out of its hub, DOWN, everything falls, out by the window, street, TO THE CITY, climb, news.
- **The net caught them** (`port_net`): the photo falls and is pulled back up; white sticker SAFETY NET USED; they are back in the hand in the city.
- **Won** (`port_won`): TAKEN, the loot, climb, news. MOVE IN / BACK TO HQ wait at the place.
- The same net and the Continue into an end in the old game: `game_net`, `game_end_continue`.
- Credits lost: no line in the picture; the city counts them down.
- One press fewer after a lost fight: DEFEAT has its CONTINUE already, so the end has none of its own.
- Grey walls at the start of a film are my film lab, which does not wait for the street; I cut those 4 seconds off. In the game the camera waits.

**2. What stays after a raid, and the raid's end in the campaign: the rules are done, no page yet.**
- `RaidBAfter`: ground, HQ, people, the newest upgrade, unused pieces, works on lost ground. `RaidBKeep` and `RaidBBuild`: the best plays, where each may go, what it becomes. `RaidBShop`: prices, bag, taking back.
- The next raid is now given what still stands, the talents and EARLY WARNING. Evidence is J2.13's 16/62/64/50.
- Against browser build J2.13: 19 raids of 6 campaigns, 0 differ, with 385 questions about where a work may go and 16 plays kept. Half of those raids are recorded as if all had burned, because the browser's bot hardly ever manages that. The next raids recorded anew from J2.13: 164 questions, 0 differ.
- **Not in it:** bought pieces are not handed to the raid yet, and HAGGLER is not paid yet. Both need fields in raidend's raid (asked). Nothing calls these rules in the game yet: that is the join of the raid.
- The six fight and netrun numbers of J2.13 are in `docs/DECISIONS.md` with what each would change here.

**3. Who has what of the raid** (agreed with raidend's message)
| Part | Who |
| --- | --- |
| Everything inside a raid, talents, upgrades, pieces standing in it, bought pieces in it, the traps that pay a HAGGLER counted | raidend |
| Which raid comes, its streets, what it is given; what it leaves; the raid's end in the campaign; buying; paying the HAGGLER | runend |

**4. Proposal: where the pieces are bought. I build nothing of it before you agree.**
- **Place:** the city, at the stop before a raid, where their order already hangs over the city (F1). No new page: one more sign, FOR THIS RAID, beside MARKET.
- **Look:** a press opens a strip of our own stickers at the lower edge, where the hand lies: ROADBLOCK, then the five traps, each with its price. The city stays in view with the raid's way drawn on it.
- **Buying:** a press on a sticker puts it on a pile on the right, and the credits count down. A press on the pile takes the last one back for what it cost.
- **What it says:** the price is the next one's and changes at once. "2 of 3" beside the roadblocks, "1 of 2" beside the traps. Greyed with the reason when full or too dear.
- **After it:** the pile goes along with the camera to the posts, and lies in the raid's hand marked FOR THIS RAID.
- A raid that comes at once has no stop, so nothing can be bought (browser rule).

**5. Proposal: KEEP IT HERE.** On the city after the raid, once what was lost has been told: up to three stickers in the hand, each with its play ("Round 2: ONYX's FOAM and a container ..."). The one under the mouse shows its work at its place on the map; a click there or anywhere else it fits puts it down for good; KEEP NOTHING beside them. It needs a height at which single streets can be told apart. Would you give this picture to me, to city or to raidend?

**Checks on 294dc0838** (fight 29a047df4, city bb7cd13f7 and raidend ba28ee4ff are merged in)
- `parse_check.gd` on the whole tree: exit 0, without `docs/handoff/ends_port`, which Godot ignores on purpose.
- `test_b_run_end` 4 tests, `test_b_stage` 9, `test_city_view` 19, `test_run_bridge` 4, `test_raid_b_after` 3, `test_raid_b_next` 6, `test_no_bare_id_sort` 2, `test_suite_integrity` 8: 0 failing.
- Precommit against fight 29a047df4: NOT done yet, see report 5.

**For you**
- `docs/CURRENT.md`, two rows to change when you join: "How a run ends" is now also true for the joined game, with the safety net; "Rules of the whole game" is J2.13. I left the page alone.
- For city: ROSTER and ARCHIVE appear at the start of the climb; MENU waits for the news. All three should wait.

**Next, without waiting:** the fields for bought pieces and the HAGGLER as soon as raidend has them. Pictures of 4 and 5 after your answer.

## 2026-12-31, 3 (short state): the safety net is mine, answer to end

**Finished:** the ends joined to the city, bcaaede49 (your batch 17). Aim, orders and ahead for the new raid, 74214ff60.

**Under way, on top of the hub (batch 19), not pushed yet:** the safety net picture, the lime place with its yellow ring, the held-back achievement line, Enter on the end's buttons without focus. Hash and films follow here.

**Answer to end: I build the safety net.** One case for the boss and for an ordinary lost fight.
- **The fact:** screen `reward`, `offer.kind == K_LOST` and `offer.saved`. `offer.boss` says it was the boss. Do not ask `c.safety_net`: it is already false by then.
- **The picture (edge `RunEndStage.NET`):** as DOWN up to CONTINUE. Then photo and DOWN fall with the fight, DOWN falls on, and the photo is pulled back up to its place, not crossed out. Their lights stay on. No new sound.
- **Who shows what:** up to the press: my stage, with fight's `lay_fight` as in DOWN. After an ordinary run: the climb, and the runner is back in the hand. After the boss: the same climb, then the retry raid's own opening, called by end or raidend after `verb_pressed`.
- **For the city's caller:** make the turn with `CityTurn.of(..., p_lost = false, ..., p_caught = true)`. Without `caught` the city would show the place as won.
- **Table "Rewards: who holds the camera":** my rows are confirmed (last rack, lost fight, `nreward` over TAKEN's last stand).

**Two questions, neither stops me**
1. The photo goes back to its place and stays, instead of out at the top as end proposed, because the city takes it over from there without a cut. At rest a white sticker says SAFETY NET USED (the port's words), so the player learns the net is spent. Is that right?
2. The port's loss page also names the credits that were lost. They are not on the picture, because the designer wanted no numbers page. Leave them out?

## 2026-12-31, 2: aim, orders and ahead for the new raid. On `claude/helper-runend` 74214ff60

**What is there.** `RaidBNext` says which site they want, draws the streets and fills raidend's `RaidBOrder`; it also answers for the raid a netrun would draw. `RaidBScout` finds an announced raid in a worker and keeps it. The streets are not saved: after loading, the campaign asks again and gets the same ones. Nothing in the game calls it yet; that is for the campaign's own round.

**Against the browser:** 40 campaigns, 3,863 questions, 0 differ.

**This hash contains raidend's 5e7411334** (raid port, slice 1), because the orders are theirs. If you want the join without it, take bcaaede49. raidend has the interface from me.

**Not in it yet:** pieces that still stand from earlier raids, talents, and the upgrade that shows a later group early. `RaidBOrder` has no fields for them; I add them when raidend's slices do.

**Checks**
- Precommit against bcaaede49, run on 38e4738f6: parse, smoke, validate, rules 0; 1,785 tests, 0 failing, 37 pending. **It still ended red**: one shard left one object behind at exit.
- That leak comes and goes: the same 53 scripts leaked in 2 of 3 runs here, in none of one run each on the hub and on bcaaede49, so I cannot say from which version it is. By its number the object was made around the lock test of `test_room_lock.gd` (the street of a run), which uses no raid code. Not mended.
- After that run only the recorded file was renamed; `test_raid_b_next` passes on it (5 tests).
- `parse_check.gd` on the whole tree: the same two lab scripts as before.

**Next:** I wait for your review. Without other orders I go on with the missing fields once raidend has them.

## 2026-12-31, 1: both ends of a run go on to the city. Ready: `claude/helper-runend` bcaaede49

**The join.** After TO THE CITY the camera climbs from the street to the city, and the city tells what the run changed. Won (TAKEN) and lost (DOWN) are filmed in the real game: last fight, loot, end, climb, news. No cut in either. `claude/helper-city` cf7afb49 is merged; most of the join was already in it. The switch is still `on` in `city_view_look.tres`.

**Mended: the game stood still after every third won run.** `hq_event_every_runs` is 3: our HQ then owes an event. The run's last picture stayed on the screen for good, because each side waited for the other. CONTINUE at the title had the same fault. Now the city tells the run first, then the event opens.

**Mended: a lost run that ends the campaign.** Its last picture used to vanish in one frame; it now fades into the campaign's end page.

**Quitting in the climb is safe.** The save has no open run from the moment of the press (tested won and lost).

**Two places still change by a fade, not by the one camera**, because the pages behind them are old ones: city to the HQ's event, and last run to the end of the campaign.

**Rulings on the raid's ground are in:** one city for every campaign (`city_seed`, `RaidBGround.the_city()`); the corp's HQ stands at its drawn tower (`corp_at`). The browser's place stays for the comparison only (`corp_by_seed`). `RaidBDice` is by now a thin cover over `ProtoRng` on raidend's branch.

**Checks**
- Flow test `tests/unit/test_run_end_to_city.gd`: 5 tests, 0 failing. It covers won, lost, owed event, end of campaign, and CONTINUE with an owed event. The two about owed events fail without the change.
- Precommit against the hub (ae68bcf99), run on 41fc70291: parse, smoke, validate, rules 0; 2,233 tests, 1 failing, 94 pending. The failing one, `test_no_bare_id_sort`, was mine since R2: sorts of plain numbers that were not on its list. I checked their types and listed them; it passes on bcaaede49. The whole precommit was not run again after that one-file change.
- `parse_check.gd` on the whole tree: only `hq_compound_lab.gd` and `landmark_review.gd` fail, as before (`CitySpikeConfig` is missing; not mine).

**R2, in case the earlier report never reached you:** 200 campaigns with 14 raids each against the browser, 95,215 answers, 0 differ.

**Films** (`films/`, each with a sheet): `game_end_won`, `game_end_lost`, `game_end_owed`, `game_end_over`.

**For `docs/CURRENT.md`:** row "How a run ends": from "in the labs" to "in the game".

**Seen, not changed:** a place that was just TAKEN turns lime and is offered again in yellow as soon as the news is over, under the same name (RAVEN MAST in `game_end_won`). That is `CityCampaign`'s rule: today's campaign has several sites at one place. To a player it looks as if the win was taken back.

**Question:** should such a place stay lime, with the next site shown some other way, until the new campaign rules are in? I go on without the answer.
