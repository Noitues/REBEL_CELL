# Reports of group "end", newest first

## Raid, TABLE: where the long pictures are (nothing built yet, sits on f21fd98be)

**The rules already think on other threads while a turn plays.** What still holds up a picture is the board taking in the new state, three computations of the rules that stand on the main thread, and the two crossings.

The game's own time in ms, without the drawing, no graphics card, window 320 x 180, two runs each. "Small" is the first raid (seed 2), "large" the last raid with 5 sites (seed 3). Each raid was played with the mouse from the city and back to it.

| Where | small: usual / longest | large: usual / longest | pictures over 50 in the large one |
|---|---|---|---|
| City, a raid waits, then DEFEND and down to the board | 6 / 123, 121 | 8 / 237, 240 | 1, 1 |
| Planning | 10 / 43, 43 | 14 / 93, 94 | 9, 9 |
| A turn: a step | 8 / 28, 27 | 18 / 81, 88 | 21, 22 |
| A turn: an event | 12 / 28, 28 | 13 / 106, 105 | 1, 1 |
| The end | 4 / 30, 28 | 12 / 62, 66 | 2, 2 |
| The way home | 3 / 107, 104 | 5 / 194, 199 | 1, 1 |
| The city again | 1 / 81, 77 | 2 / 118, 125 | 1, 1 |

**What makes them** (stopwatches on the main thread only):

| Picture | ms, two large runs | What it waits for |
|---|---|---|
| Down to the board | 237, 240 | the whole board is opened in one picture (about 180 of it) |
| The way home | 194, 199 | the campaign plays the whole raid again to check it (about 170); also in the small raid (about 97 of 105) |
| The city again | 118, 125 | about 30: the city's music is made in that picture; most of the rest is not measured, I take it to be the old board being cleared away |
| Event 36 (a container falls) | 106, 105 | the container with its wreck (27), the way drawn anew (23), the rest the board |
| START of a round | 71 to 94 | the rules work out what each roadblock has bought (`RaidBPlaying.plan`, about 55 to 65) |
| Steps 21 and 66 | 76, 78 and 62, 66 | who is nearest: a search through all streets for every corner (`RaidBoardFront`, 32 to 52) |
| Steps 39 and 52 | 77, 81 and 81, 88 | foam that was not made ahead (21 to 41) |
| Steps 50 to 64 | 51 to 71 | the sum of many small things, with 15 to 20 for the heaps of units |

**Corrections to my own probe, so nobody compares wrongly:** before this the clock missed what happens inside a click, and the probe pressed DEFEND before the game had warmed its shaders. Both are right now.

**What I build next**, biggest first, same picture each time: the way home, down to the board, START, `RaidBoardFront`, the music, then foam and event 36. Steps 50 to 64 last, and only if one thing stands out.

**This touches `scripts/ui/raid_board`**, which others are working in. I keep to single functions there and list each file with the hash. If somebody has `raid_board_front.gd`, `raid_board_endings.gd` or `raid_board_effects.gd` open right now, tell me and I leave it.

**What this cannot say:** whether these are the 61 pictures a second of the designer's card. That was an average; the usual picture here (8 to 18 ms on this slow machine) fits a processor-bound raid, but only `python tools/card_minute.py` on the card decides.

## f21fd98be: FINISHED, the ring comes onto the door without a jerk; one pen for every ring

Sits on 2faa7b226, which you have merged. **Take this hash.**

**1. The ring.** It is now made over several pictures, and the work begins while the workers are still painting its wedges. The door gets it only when it is whole.

Longest pictures walking into a fight (the game's own time, ms, no graphics card, two runs each, window 640 x 360):

| | before | after |
|---|---|---|
| The ring comes onto the door | 145 / 124 | gone; the longest picture before the page is now 36 / 34, a piece of the page |
| The fight's page is due | 60 / 53 | 72 / 69 |
| Longest of the whole walk | 145 / 124 | 72 / 69 |

**The page's picture got a little worse here** (by 10 to 15 ms): the ring is finished later, so the page begins later, and at about 8 pictures a second more of it is left over. In a window of 160 x 90, where more pictures come, the longest is 47 / 53. On a real card I expect neither, but have not seen it: `python tools/card_minute.py` decides.

**Same picture:** three fights, made in pieces against made at once: **0 of 255** difference, from the first picture on.

**2. The arrows.** The first ring of a fight and the ring on the door now have the pen of the later rings. First against later ring: 1 of 255 (film grain). Later rings before against now: 3 of 255 at most, film grain too. Picture: `films/ring_pen_before_after.png` (left before, right now).

**I told you one thing wrong:** the first ring was thicker in every window, at 1920 x 1080 too, not only in others. So the first ring of every fight looks a little finer now than the designer has seen it, and so does the ring on the door.

**Files:** `fw_wheel_view.gd`, `ring_picture.gd`, `b_stage.gd`, `fight_page_ahead.gd`, `fw_spray_stage.gd`, `fw_wedge_paint.gd`, `fw_pen_layer.gd`, `fw_fight_view.gd`, `fw_fight_screen.gd`, and `grease_pencil_mark.gd` (a new switch, off for every other pencil mark).

**Tests:** the check before a commit and 22 scripts around ring, lock, pen, fight, street and campaign pass; two are new or extended (`test_ring_bit_by_bit`, `test_fight_page_ahead`). Not run: the full suite and the raid set.

No row of CURRENT.md changes. I have no open order now.

## 2faa7b226: FINISHED, the page of a fight is made while the camera flies in

Sits on 45ae12b10 (below), so it holds that and the street's jerks too: **take this hash.**

**What changed.** The fight's page used to be built, filled and drawn for the first time in one single picture. Now it is made in about ten pieces, one in a picture, while the camera flies into the room. It lies there unseen and takes no mouse and no keys until it is due. Who skips the way gets the rest at once.

The game's own time (ms), walking into a fight, no graphics card, two runs each:

| | before | after |
|---|---|---|
| The picture in which the page is due, window 160 x 90 | 147 / 153 | 51 / 45 |
| The same, 640 x 360 | 118 / 127 | 54 / 56 |
| The other pieces | - | each under 34 |

**The rest in that picture is most likely this machine.** It draws about 8 pictures a second here, so three to five small steps are still waiting when the page is due, and are then done together. Handing over the page itself takes 1 to 2 ms. I have not seen it on a real card: `python tools/card_minute.py` on the designer's computer decides.

**Same picture:** three fights (training, purge, autoclave), the page made at once against the page made ahead, pixel by pixel: only the film grain differs (2/255 at most). The first picture shown is already the finished one. The comparison found a fault of mine (the pen's arrows too thin); it is mended and has a test.

**Files:** in `b_game.gd` only `_show_fw`. Also `fight_page_ahead.gd` (new), `b_stage.gd`, `room_passage.gd`, `fw_fight_screen.gd`, `fw_fight_view.gd`, `fw_wheel_view.gd`, `fw_end_stamp.gd` (one shader compiled three times for every fight: now once).

**Tests:** the check before a commit passes; the new test (5) and twelve fight, street and campaign scripts pass. Not run again on this hash: the raid set (no raid file changed since 45ae12b10) and the full suite.

**Seen, not touched:** in a window other than 1920 x 1080 the pen's arrows on a fight's first ring are thicker than on every later ring. It was so before. Should they be alike, and which?

**Next, if you want it:** the longest jerk left on this way is the ring coming onto the door, about 130 to 150 ms in one picture, early in the walk; it was there before. It can be spread the same way, but that changes how `fw_wheel_view.gd` draws. May I, or is somebody in that file?

No row of CURRENT.md changes.

## 45ae12b10: FINISHED. A raid cannot get stuck; and the signs no longer vanish

**Your question, campaign 3: it was only my tool.** In its third raid everybody was posted, and nobody at the site they come for. The player that plays raids for my tool looked only at people without a post, found none and gave up. In the game one posts somebody at that site and goes on. The tool does so now, and campaign 3 runs to its end (626 moves, four raids, HQ lost).

**Can a player get stuck all the same?** I looked for it:

| Checked | Result |
|---|---|
| All four raids, crew of 0 to 4, 1 / 2 / 3 / 5 sites, people tied to sites in every way (with four people and five sites every 23rd), every posting that can be reached: 20,687 | from each there is a way on to the planning |
| 4,950 raids played from there with nothing more done | all end, the longest after 24 steps |
| By real mouse in the game: everybody sent elsewhere first | one press on a person, one on the site, and it goes on |
| By real mouse: everybody lives at another site and may not leave it | the raid begins with nobody there, and is played to its end |

The sites and people of those come from one campaign (number 3). The two by mouse are tests now (`test_raid_by_hand`).

**The signs:** answer's 6b174061a is in (all signs were gone for a picture whenever a jolt moved the map up or to the left).

**Tests:** the three hand tests and the plain rules pass; the raid set (63 scripts, 628 tests) passes: 0 failing, 1 pending.

It holds the street's jerks (e2e15d255, below) too: take this hash for 34.

## e2e15d255: FINISHED, the jerks of the street, on hub 33 (4e4bc53d4)

**The street's jerks were our own warming up.** While the camera stands in the street, the game gets about sixty shaders ready for what may come next (rooms, fight, raid). Each was compiled whole inside one picture.

The game's own time for a picture (ms), 640 x 360, no graphics card, measured twice before and twice after:

| Street | before | after |
|---|---|---|
| standing 40 s: usual | 1.3 / 1.3 | 1.1 / 1.2 |
| standing: 1 in 100 slower than | 45.7 / 38.2 | 2.9 / 2.9 |
| standing: longest | 110 / 46 | 3.2 / 3.4 |
| walking into a fight (7 s): longest | 456 / 228 | 130 / 142 |
| standing and walking: pictures over 33 ms | 9 / 7 | 2 / 2 |

What was done:
1. **Shaders** are compiled by a worker (`first_uses.gd`). In a separate test that only compiled the raid's shaders, a picture still waited for about half of each, because the engine holds a lock.
2. **The route's pencil lines:** on the way into a room every link was cut free of windows, stickers and chips in each picture, also those 30,000 px beside the screen (up to 217 ms). What is out of sight is left out, and a line is held only against what stands by it (`street_route_overlay.gd`).
3. **The ring of a fight** was drawn twice, for the door and for the fight screen; now once. The blurred icons under it are worked out by a worker (`fw_kit.gd`, `fw_wedge_paint.gd`, `fw_wedge_store.gd`: **the fight group's files**).

**Same picture?** Old and new line code side by side in a real walk: 43 pictures, no difference in what can be seen (112 of 129 links were never in sight). The icons are tested pixel by pixel. Whole pictures were not compared: the city moves, two runs are never alike.

**Still there:** two long pictures on the way into a fight, when the ring hangs on the door and when the fight page is built (about 120 to 140 ms here). The page is built in one go (`BGame._show_fw`); spreading it out means touching `b_game.gd`, so I have not. Say so if you want it.

**Tests:** precommit run (45 tests) 0 failing; the fight, lock, climb and street scripts that use the changed files all pass. No wide run.

**Not known:** the real card. There the driver's own work comes on top, and the designer's 129 jerks were measured there. `python tools/card_minute.py` on this hash tells.

## 627a199cb: FINISHED, the papers at the won and the lost end, on hub 33 (4e4bc53d4)

Eight campaigns were played by the rules with the **real city raids in them** (the quick bot skips those), and every line of their file was put beside what the rules say. Campaign 3 stopped in a raid my tool did not finish, so seven count: five won, two lost.

**Two things were not true. Both are mended:**

| It said | Why it was wrong | Now |
|---|---|---|
| A living runner DECEASED; the one who was really lost was missing (both lost campaigns) | the crew book took every loss for the one on the last run, but a raid can catch somebody else | the book goes by the call sign |
| DECEASED for somebody caught in a raid, and "AT LARGE" under the photo of somebody they have | the rules say "caught: gone for good"; the photo knew only alive or dead | CAPTURED on the sheet and under the photo |

The first also touched the page of those who are gone before the file (`EndCampaign.lost`); it is right now, too. They still count in "of the crew lost".

True as they were: netruns and who ran them, raids with heat, evidence and what our HQ lost, hacks, sites held and taken, HQ, heat and its marks, class, level, posts, how it was closed.

- Stills `papers_won_33.jpg`, `papers_lost_33.jpg`, films `papers_won_33.mp4`, `papers_lost_33.mp4` (2 pictures a second, for reading; made just before hub 33 came in). The won film comes from the quick bot, so its file says "raids none".
- **Changed outside my files:** `scripts/state/b_crew_book.gd` (no rule, not in the digest), `scripts/ui/b/b_end_page.gd` (one line).
- **Tests on 627a199cb:** test_end_campaign 12 (one new), test_b_campaign_end 7, test_hq_edges 15, test_end_to_title 4, test_run_end_stage 9, test_b_run_end_at_site 8, test_suite_integrity 8. Before the merge: test_b7_end_screen 15, test_raid_b_campaign 12, test_panels_pages 11. All pass. No wide run.

Now: what jerks while walking in the street.

## FINISHED, take it for 33: `eb87ef0fc` on `claude/helper-end`

Hub 1ed323f75 + answer 0b18b513f + hold add5c252b + clock 0e4c89d37 + walls 7284e792e + the cut in the processor's work. answer, clock, walls and hold can start their next round on it.

**Tests.** The raid set ran once on the full join: all passed except three scripts (`test_raid_from_city`, `test_raid_board_event`, `test_raid_by_hand`). One was an error of the join (mended), one looked for the sparks in their old place, and in one the test hand clicked the middle of a street where the roadblock no longer lies. All three pass now. After that the precommit run: parse, schema and content clean, 328 tests, 0 failing. After the last small change only `test_raid_voice` and `test_raid_board_event` ran again (pass). Not run on the join: the full suite and the end tests (those come with the papers).

**Table**, own work in ms per picture, in a window: usual / 1 in 100 / longest. The first two columns are on one base (132eba053, without and with my work). The third is the full join just before the headlight change below. There is no "without" for it, as walls' branch already has my work in it.

| | without | with | full join |
|---|---|---|---|
| map at rest | 16.6 / 18.4 / 18.4 | 5.2 / 7.3 / 7.3 | 4.8 / 6.8 / 6.8 |
| planning | 11.0 / 12.6 / 12.6 | 4.1 / 5.6 / 5.6 | 3.8 / 5.2 / 5.2 |
| close | 18.9 / 27.7 / 27.7 | 9.7 / 14.2 / 14.2 | 8.6 / 10.4 / 10.4 |
| a turn plays | 24.5 / 37.8 / 37.8 | 8.6 / 12.1 / 12.1 | 8.2 / 13.1 / 13.1 |
| WIPEOUT | 19.4 / 29.9 / 116 | 9.0 / 16.6 / 33 | 8.5 / 15.9 / 31 |
| a container drops | 43.9 / 222 / 316 | 10.8 / 26.5 / 47 | 10.9 / 27.2 / 45 |

Your third is reached on the map, in a turn and for the container; planning is just short of it. **Close down in the street and in WIPEOUT it is a little under half, not a third.**

**Same picture.** On 132eba053, old against new: 0 pixels differ in WIPEOUT, in the container, in BUSY HANDS and in WIPEOUT with reduced motion. On the full join, everything drawn anew against only what moves: 0 pixels differ in WIPEOUT, in the container and with reduced motion. Blackout, the full board and BLIND PANIC were not compared that way; I stopped that run for the films. Foam worked out in a thread gives the same body (new test).

**Flash, hold's measure, 24 pictures a second, light, limit 25 %.** Red is 4.8 % at most (BACKFIRE).

| CRUSH | FOR GOOD | WIPEOUT | SPILL | BACKFIRE | STAMPEDE | BOOMERANG | BLIND PANIC | MUTINY | BUSY HANDS | MARKET DAY | FLASHOVER |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 16.2 | 0.6 | 19.7 | 20.9 | 7.8 | **25.4, now 12.5** | 0.4 | 16.2 | 5.1 | 3.0 | 16.4 | 9.2 |

STAMPEDE was over by a real flash: the jam's headlights blinked twice right after the camera's dive. **They blink once now** (one line in answer's `raid_board_voice.gd`, in DECISIONS). WIPEOUT and SPILL are higher than in clock's own table (11.3 and 5.5); I did not look for the reason.

**Stills:** `films/twelve/all_twelve.jpg`, and each one alone under its name beside it. I looked at all twelve at small size: name, loop and contact are there in each. Two things to see, both left alone: **BOOMERANG's loop is about twice as thick as the others** (it is so in hold's and clock's versions too), and in **SPILL the three dots lie on the loop's line**.

**The counts up to 10 in the hand** are mended: see the entry below.

**What else changed in others' files, for their next round:** `RaidBoardHands.count` (cityraid: a card says what is in hand, not the mast's pool); answer's `_torn` is only asked when there is more than one wrong route; `raid_by_hand.gd` clicks where the roadblock lies (`marks.bar_at`).

Next for me: the papers at the won and lost end, on this base, with the end tests.

## Where I stand (03:15 UTC): all five joined, tests green; still to come: flash and stills of the twelve, final times

`572d8da33` on `claude/helper-end` = hub 1ed323f75 + answer 0b18b513f + hold add5c252b + clock 0e4c89d37 + walls 7284e792e + my cost work. **Not the final hash yet**, about an hour and a half of runs to go.

**The counts up to 10 in the hand: found.** Not the capture tool, and the rules do not give too much: **the card said a wrong number.** The RADIO MAST's free traps are for all kinds together, and every kind with none in hand showed the whole pool: 10 left read as JAM 10, FOAM 10, CAR FIRE 10, BLACKOUT 10. It came with the hub (cityraid's 8758f23b1, meant so there); walls' base was older. Evidence: in 15 raids of campaigns played by the rules no kind ever went over 4 in hand, all of it brought, given by an upgrade or bought. Such a card now says 1 and stays lit; the mast's own cards say how many there are. Test and DECISIONS changed, cityraid told. Yours to turn round if you want it otherwise.

## The joined raid board: hub 1ed323f75 + answer f0b4e6a22 + hold 447c6a4dd + walls eff451274 + its cost (tests still running)

Hash so far: **132eba053 (lab on top)** on `claude/helper-end`. **Where I stand (01:45 UTC):** four of five joined, measured, pixel-compared; 68 scripts of the raid set ran on it without a failure. Left: hold add5c252b, clock b3c8f83d5, walls 7284e792e (walls' own newest, in place of c6b44f722), answer 0b18b513f, then tests once, flash and stills of the twelve, the hand's counts. About 3 hours on this machine, most of it runs. I push each step.

**Cost, both columns from the same base** (`joined-before` = the same four hashes without my work), windowed, one after the other, ms a picture of the raid's own work on the main thread:

| Stand | before: usual / 1 in 100 / longest | now: usual / 1 in 100 / longest |
|---|---|---|
| map at rest | 16.6 / 18.4 / 18.4 | **5.2** / 7.3 / 7.3 |
| planning | 11.0 / 12.6 / 12.6 | **4.1** / 5.6 / 5.6 |
| down in the street | 18.9 / 27.7 / 27.7 | **9.7** / 14.2 / 14.2 |
| a turn is played | 24.5 / 37.8 / 37.8 | **8.6** / 12.1 / 12.1 |
| WIPEOUT | 19.4 / 29.9 / **116** | **9.0** / 16.6 / **33** |
| a container comes down | 43.9 / 222 / **316** | **10.8** / 26.5 / **47** |

The aim of a third is met on the map, in a turn and while planning nearly; **down in the street it is half, not a third**: I go on there.

**The picture is the same**: stills of both versions at the same moments, pixel by pixel, 0 pixels different: wipeout (10 moments), drop (9), busy (9), wipeout with reduced motion (map, plan, event, end). On the way this found two faults of mine (a sign one picture behind, a sign that stayed away), mended before this hash. Reduced motion is compared too, and the raid's end.

**Foam from another thread** is the same body: it is worked out by the same lines from the same numbers, no randomness; the stills of WIPEOUT lie in the middle of it.

**What the joining needed by hand**: two tables of where roadblocks lie (cityraid's `RaidBoardBars`, walls' `_bars`) are one now, with walls' rule (a plate takes room too) in cityraid's class; `sparks()` has hold's shower and clock's `fan`; "dim" (clock) and "dims" (answer) both count.

**For a part of its own**: whoever draws on the map's layers draws on the sheet it is handed (`on`), and says with `beats(layer)` if it moves by itself all the time; without a word it is drawn while something happens and rests after it.

## Raid board, cost on the processor: what costs what, and where it stands (WIP, not to be joined yet)

Hash so far: `c0fc1ae80` on `claude/helper-end`, marked WIP: hub b568aae30 (batch 31) + raid-hold 1ccac8503. Still to come: pictures laid over each other, the raid set of tests, the table windowed on the final hash.

**How it is measured**: `tools/raid_board_lab/raid_cost.tscn` plays the recorded raid "wipeout" and stops at five stands; `tools/dev/script_profile.gd` lists every function with its time and calls, and the longest picture by itself. This machine is slower than the designer's and has no card, so compare the columns, not the numbers alone.

**Before** (ms a picture, windowed, the raid's own work on the main thread):

| Stand | usual | 1 in 20 | 1 in 100 | longest | draw calls |
|---|---|---|---|---|---|
| map at rest | 15.8 | 21.2 | 31.7 | 48.5 | 1005 |
| planning | 11.3 | 12.1 | 12.6 | 12.8 | 785 |
| down in the street | 18.1 | 18.8 | 19.8 | 20.1 | 226 |
| a turn is played | 23.4 | 24.7 | 27.3 | 27.3 | 161 |
| an event | 18.4 | 20.3 | 24.1 | **102** | 226 |

**What it was**
1. The camera worked out its directions (sines and all) for every single point it projected: about 5,000 points a picture for the pencil's way round the machines alone, 12 of the 14 ms down in the street.
2. On the map everything was drawn anew in every picture, though at rest only the first one's halo, the crosshair, our crew's beacons and what is armed move.
3. The heaps of signs were laid twice a picture; some 30 parts were asked for each unit though 5 have an answer; 968 shader values were set for the light of a house that was not lit.
4. The ~100 ms picture is not a shader: it is the riot foam's body (a net of some thousand knots), worked out in the very picture in which it bursts.

**Now, scripts only, headless, same machine, one after the other** (ms a picture, usual / longest):

| Stand | before | now |
|---|---|---|
| map at rest | 6.2 | 1.5 / 2.5 |
| planning | 4.1 | 1.0 / 1.5 |
| down in the street | 14.7 | 5.2 / 5.3 |
| a turn is played | 21.6 | 5.5 / 9.0 |
| an event | 14.0 / about 80 | 5.4 / **21** |

The foam is worked out in another thread while the camera flies to the trap. "Before" here was measured without batch 31; the final table takes both from the same base.

**Next from me**: the pixel comparison, tests, the final table, then the hash without WIP.

**For the others**: a part of the board may say `beats(layer)`: BEATS (moves by itself all the time), SETTLES (the rule: only while something happens), STILL. Small lines of this kind are in rams (walls), posting and bridge (hold). I saw walls' 8d8dd1418 and hold's 447c6a4dd; I have not taken them. Both touch the same functions of `raid_board_marks.gd` and `raid_board_fuse.gd`: if they are finished, tell me and I join them into mine, so that you do not have to.

**firstnight's two remarks on my pages** (raid upgrade asked before the first raid; KEEP RUBBLE says nothing of its use): both seem right to me; I do them when you say so.

## db1f7109c: FINISHED (on hub 40d1ec4f8), the papers after batch 30

**Checked against helper-1's ad45e938e (their batch 30), not the joined batch: that is not out yet.** I look once more when it is.

I had the bot play six whole campaigns by the new rules (three won, three lost), put every line of the file beside the rules, and filmed one won and one lost end there. True as they were: crew, class, level, runs of each, who is dead or caught, sites, HQ, heat, how it was closed. Not true, or not the game's word any more:

| It said | Why it was wrong | Now |
|---|---|---|
| "HQ HIT, HELD" for a raid | in the raid on the city that grade means they found evidence; our HQ may not have been hit | EVIDENCE FOUND, and ", HQ -4" only if it was; else NOTHING FOUND |
| "PURGE:" before every raid at heat 100 | the rules know no PURGE any more, the file guessed it from the heat | only if the rules say so: today never |
| "raids 3 (2 clean, 1 damaged)" | counted raids that found evidence as clean | "3 (2 without result)", or "none" |
| NETWORK AT CLOSURE, "NODES AT THE END" | NETWORK is gone, and they are sites everywhere else | SITES AT CLOSURE, SITES AT THE END |
| "exploits" | HQ and city say hack | hacks |
| "AT LARGE (reserve)" | whoever is at home and not benched stands in the raid | AT LARGE |
| "1 operatives lost" | grammar | "1 of the crew lost" |

Nothing on the papers spoke of weapons, traits or upgrades. **I did not add the upgrades:** what they know of us can stay short. Say so if you want a line.

- Stills `papers_won.jpg`, `papers_lost.jpg`; films `papers_won.mp4`, `papers_lost.mp4` (2 pictures a second: for reading the papers, not for judging motion). The campaign of the won film had no raids, so the raid lines with evidence are held by a test, not filmed.
- The old end page of the port (`b_end_screen.gd`) still writes PURGE. No player sees it; left alone. The test that compares the two now leaves that word out.

**Tests**: test_end_campaign 11 (one new), test_hq_edges 15, test_b_campaign_end 7, test_b7_end_screen 15, test_suite_integrity 8 on db1f7109c; the first three and test_file_leaves 6 also on batch 30's rules. All pass, no script errors in the films. No wide run.

## e82a00ce3: FINISHED (on ed37a918f, with hub 1df95d010)

- **"We stop" begins at once.** The photos lie in the city's hand and rise from exactly there, larger, into the row: nobody is gone in between. The 2.5 s were a camera trip from the city's stand to the same stand; it is left out when the camera stands there already. If it stands elsewhere the photos wait in their places until it has arrived; I have not filmed that case. From a climb they come from below, as before (filmed again, no errors).
- Film: `stopped_hand.mp4` (in place of `stopped_faces.mp4`). The sheet of the four stays as it is: its picture has not changed.
- Files outside my group: `run_bridge.gd` and `b_game.gd` (doors), `city_hand.gd` (city: one new function, `seats()`, where each photo lies). Both are told.
- **A failing test of mine since 42211d8a9, mended:** `test_city_round` still asked for HQ and CREW over the file, which your order took away. I had not run it then. It asks for PAUSE alone now. If you see that test red in 29, this is the cure.
- The critics' three points (one word, LV, Fixer and Gunner) are in ed37a918f, below.

**Checked on this code**: test_run_end_stage 8, test_b_campaign_end 7, test_end_to_title 4, test_city_round 10, test_city_view 23, test_first_night 4, test_run_bridge 4, test_hq_edges 15, test_world_panels 5, test_panels_pages 10, test_suite_integrity 8: all pass. No wide run.

## ed37a918f: FINISHED (on a59c3df4c; take this one, not 905ec8cb0), after the two blind critics

- **One word on their paper.** AT LARGE, red, stays alone on the report. Our yellow word is **OURS** and lies on the lit city under the Core, on no paper; it goes down with the papers on the way home. A test holds it clear of both sheets. Lost keeps their CASE CLOSED. The word is my choice: say so if you want another. Still: `file_ours.jpg`.
- **JINX and NELL: two different campaigns, no mistake.** `whole_game` shows the panels with a campaign it builds itself and the end with one the bot plays, both from seed 2. In the first JINX is Gunner and NELL Fixer, in the second the other way round. I printed the crew from the rules beside the file for both: every name has the same class. A test now holds name, class and level of the file against the roster. If the critics shall not stumble over it again, the tool needs one campaign for both chapters.
- **LV** in the file instead of R. Two more places in the code say R: `crew_card.gd`, which nothing uses any more, and the old map `b_map_view.gd`. Neither is mine, I left both.

**A mistake of mine:** I pushed 905ec8cb0 and reported it as passing before I had read the result; my new test failed there. The game was right, the test measured the empty margin round the sticker. It measures what is drawn now, and it fails when the word is put on their report (tried).

**Checked**: test_hq_edges 15 on ed37a918f; before that last change, which is in the test only: test_end_campaign 10, test_file_leaves 6, test_b_campaign_end 7, test_b7_end_screen 15, test_suite_integrity 8. All pass. Film of won to the title: no script errors. No wide run.

## a59c3df4c: FINISHED (on 5327d6388), "we stop" has faces

- The crew's photos come up whole and stay while our ground goes dark. By the light of our HQ alone they are turned face down, one after another; then that light goes out; then the photos are taken off and the new campaign's ground comes on. 5.1 s, it was 5.0. I took "face down", not the notebook: one move, no new object.
- Film `stopped_faces.mp4`; from inside a climb it plays the same (filmed, looked at, not uploaded). New sheet of the four: `four_ends.jpg`, no captions. For you: top left won, top right nobody left, bottom left HQ falls, bottom right we stop. Only "we stop" is a new still; the other three are the ones from before.
- The light of our last lamp is wider and softer than before. "Nobody left" uses the same lamp, so it changes there too; I have not filmed that one again.
- Up to eight photos; a test checks that all of them are on the screen, face up until the last light, face down before it goes out.
- Files outside my group: a comment in `run_bridge.gd` (doors), and in `runner_photo.gd` exactly runend's own line for the class, so that it joins without a clash.

**Two things I saw and did not change:**
- **One person, two faces.** `CityHandPhoto` (city hand, nobody left, we stop) always takes face no. 0 of a class; the won row and the file take the face that belongs to the name (`PortraitBust.variant_for`, "the same on every screen"). So Ozzy has a visor and a mohawk in the city and is bald in the file, and two Gunners look like twins. One line in `city_hand_photo.gd`, for city.
- **A pause before "we stop"** when it starts on the city map: about two and a half seconds of empty city, while the camera travels from where it stands to where it stands (`run_bridge.gd`, `_rise`). The photos in the hand vanish at its start. For doors, if you want it shorter.

**Checked**: test_run_end_stage 8, test_b_campaign_end 7, test_suite_integrity 8 on the final code; test_b_run_end 4 and test_end_campaign 10 before the last touch to lamp and film scene. All pass. No wide run.

## 5327d6388: FINISHED (42211d8a9 with hub 446b3f84e, batch 28)

**The weakest of the four ends: "we stop".** Stills: `four_ends.jpg` (one sheet, no captions). For you, not for the critics: top left won, top right nobody left, bottom left HQ falls, bottom right we stop. "Nobody left" is a frame of runend's film with my photos; the other three are mine, "we stop" from batch 27, won and HQ falls from 28.
- Why: at its best moment it is a dark map with one small light. Nothing says who stopped, or that it was the player. "Nobody left" has the same map and the same lights going out, and the crossed photos on top. Side by side, "we stop" reads as that picture with something missing.
- What it has and does not use: the operative's photo is there for about a second and gone before the lights go out. My proposal, not built: the crew's photos stay, uncrossed, until the last light. Tell me if I shall.

**The city with HQ falling, mouse alone**: done, nothing out of reach. DEFEND, TO THE POSTS, photo, post, START, STEP until HQ is at 0, the file, PAUSE and back, MAIN MENU. All four ends are now played that way. The scene is in the branch: `b_end_mouse.tscn -- won | nobody | fell | stopped | won_next | nobody_next`.

**Found on the way, not mine, a player with only the mouse is stuck:** the HQ table (the map's HQ or MARKET sticker). It covers the tabs, a press beside the books does nothing when none is open, and only Esc leads back to the city. Tried on the city map with presses in all four corners. Place: `hq_table.gd`, `_beside`.

**Wide run on 765fed077, all twelve groups through**: 3985 tests, 3 failing, none from my changes as far as I can tell:
- `test_playtest_tools`: needs Windows.
- `test_title_stickers`: old import files on my machine; passes in a clean tree.
- `test_city_pg2` (`test_switch_off_is_todays_city...`): the city's fingerprint differs from the stored one on all three seeds. I changed nothing in the city's rules. I suspect the numbers were taken on Windows, but have not proved it: please have it run once there.
- `by_mouse`: hybrid and lanewheel input tests still left it changed in 28; mended here, the runner passes all `_input` tests (54).
The wide run was not repeated on 5327d6388.

**Not in yet:** `hand_over(false)`. The hub at 446b3f84e has neither the call nor runend's argument for it, so the Heat line still vanishes at once there. I put it in when runend's branch is in the hub. For the join: runend's branch and 28 clash in `b_game.gd` (`_show_end`), `b_start_pairs.gd`, `test_manifest.json` and `CURRENT.md`.

**Checked on 28 with mine**: test_hq_edges 15, test_b_campaign_end 7, test_panels_port 13, test_suite_integrity 8: all pass. Films of won and HQ falls: no script errors.

## 42211d8a9: FINISHED (on 765fed077 and hub 64addcd7c), the file can be read, only PAUSE when it is over

**The file (panels' no. 14)**: `file_words.jpg`
- CASE CLOSED and AT LARGE lie where the report is empty, right of NETWORK AT CLOSURE, a little smaller. Our yellow CASE CLOSED (won) sits on the sheet's top corner. A test holds the stamp against every line of the report, at both ends.
- PAUSE, HQ, CREW: once the campaign is over only PAUSE stays, tab and key. HQ and CREW answer nothing any more; the file has both. It is a new panel mode, `over`. The folder's own tab moved left, clear of PAUSE.
- **For panels:** `panel_layer.gd` and `panel_tabs.gd` are changed for it, and `test_panels_port`: it opened CREW after the only operative was lost, in a campaign that was over. It has a second person now and all its checks are as before.
- Merge with 28: `hq_won.gd` got `panel_mode()`, nothing where EndCrown was.

**"stopped" filmed again** on batch 27: `stopped_27.mp4`, no cut, no error.

**My endings with the mouse alone** (doors' `MousePlayer`; only the last fight is won or lost by the test key)
- Won, nobody left, and NEW CAMPAIGN from both files: everything needed is on the screen and can be pressed, from CONTINUE to the title or the new campaign's page.
- We stop (PAUSE, RESTART THE CAMPAIGN, once more): the same, to the first PICK of the new campaign.
- Our HQ falls: done since, see above.
- **For doors:** in a raid the page of combos closes only by a press on the dark ground round it. The tool aims at the middle, finds the sheet there and is stuck. A player can get out, but nothing on that page says how.
- My scene for this waits outside the branch until the tool is in the hub.

**Wide run on 765fed077** (fast tier, 479 scripts): first try lost, one shard grew past 5 GB and the machine killed it. Now in twelve groups, two at a time. Groups 1 to 6 are through, 2 tests failing, neither from my changes:
- `test_playtest_tools`: needs Windows (`ctypes.windll`).
- `test_title_stickers`: only on my machine, old ignored import files of the deleted SIMULATE art. It passes in a clean tree.
- Three prototype input tests (`test_shared_transitions`, `test_proto_hybrid_input`, `test_proto_combat_input`) are reported as leaving the setting `by_mouse` changed.
Groups 7 to 12: see above.

**Checked on 42211d8a9's code**: test_hq_edges 15, test_file_leaves 6, test_b_campaign_end 7, test_end_to_title 4, test_panels_port 13, test_panels_pages 10, test_panels_raid 3, test_world_panels 5, test_b7_end_screen 15, test_b_run_end 4, test_suite_integrity 8, test_b_run_end_at_site 8, test_panels_port_rules 2, test_title_stickers 5: all pass.

## 765fed077: FINISHED for batch 28, merged once with hub batch 27 (8a4df26e3)

**A correction first.** On 32a5f5948 I told you our HQ falls "without a cut". That was wrong: my own film `joined_fell.mp4` shows the dark city map for 3 frames between the black house and the rise. It is mended here (when the raid stands in the World already, nothing waits any more) and I looked at every frame from the black house to the rise, at 10 a second: `fell_house.mp4`.

**Done**
- Our HQ's last look (`fell_house.mp4`, `fell_house.jpg`): the quarter steps back, the camera comes a little closer, their machines run in and stand round it, cold light climbs, then the floors go out one by one from the street up, our pink sign burns alone, blinks once and goes last, black for a good second, then up.
- Words on the file: STATUS TREATED (HQ LOST), photo "HQ 0/20", row "HQ 0 / 20"; a raid that hit the HQ without taking it reads "HQ HIT, HELD". The stamp sits higher: it covered "(HQ LOST)".
- The notes on the folder (and the loose sheets when we won) stir a little in gusts, one after another. Larger MAIN MENU / NEW CAMPAIGN were in 88a9eda68.

**Found on the merged tree and mended: there were two HQs of ours in every raid.** Since 27 the title builds our house (`OurHouse`) into the World for good, and the raid's city has its own; the World's stood right in front of the raid's. While the raid's front is over it the World's own is hidden. City and doors should know.

**Files outside my group**: `raid_board_endings.gd`, `raid_board_view.gd` (`come_closer`, `open_on`), `raid_board_stage.gd` (`hush_left`), `raid_end_look_data.gd`, `world_raid.gd` (the two houses), `hq_lost.gd`.

**Conflicts**: 5. Hub's side for CURRENT.md's HQ and title rows, TEST_SUITE.md, the manifest (plus my two scripts) and a uid; in `b_city_page.gd` the hub's lines, `places()` stays public because the end asks for it. CURRENT.md: the rows on the end of a campaign and on our HQ falling are mine.

**My slip**: commit 6b1c144e1 carried a film frame (`d.png`, 1.4 MB) in the root. It is out of the tree since the merge, but it stays in the branch's history.

**Checked**
- On 765fed077: test_raid_end 27 pass; films `fell`, `won`, `nobody` from start to title without a script error.
- On the merge just before (65939949a): test_b_campaign_end 7, test_city_round 10, test_file_leaves 6, test_end_to_title 4, test_end_campaign 10, test_hq_edges 14, test_suite_integrity 8, all pass.
- **Not yet**: a wide run on batch 27. It is starting now, two at a time; its result comes here. `stopped` was not filmed again after the merge.

## 2026-12-31, FINISHED on hub batch 26, waiting for batch 27: `88a9eda68` on claude/helper-end (your small points on the last file)
**Your message "do not merge 26 now" reached me after I had merged it.** `32a5f5948` (below) already holds 26, the crash fix and our HQ falling in a raid. I merge 27 once you say it is out, and give you the hash for 28. Nothing to join before that.

- **The two verbs:** MAIN MENU and NEW CAMPAIGN are larger and stand in one row under the sheets, the same size and place at every end. They no longer lie on the folder's edge after a loss.
- **The last picture keeps moving:** papers go on falling from the Core for as long as it stands, and cars drive in lanes over the roofs: white, cyan and pink over our city, fewer and colder over a lost one. They are real things in the World, stand still with an open pause, and fade on the way home.
- **The bar after RESTART:** another campaign's numbers stand at once, seen frame by frame on film. The old bar is still there in 26.
- **Look:** `films/h6_alive.jpg` (won, nobody left), `films/h6_alive_won.mp4`.
- **A crash of my own on the way,** found by filming, not by the tests: the cars were freed too early on the way home. Mended before this push, with a test.
- **Tests:** the six scripts round the file and the title pass (49 tests). No wide run; that comes on 27.
- **Outside my folders:** `b_game.gd` (three lines in `refresh`), `file_leaves.gd`, new `shaders/city_view/sky_cars.gdshader`.

## 2026-12-31, FINISHED: `32a5f5948` on claude/helper-end (the crash in city_parcels; our HQ falls in a raid; hub batch 26 merged in)
Your orders of 07:11 and 08:05 reached me only at 09:00, after slice 5 was done. Join this hash; it contains `7a39c9ca1` and your `814cab38e`.

### 1. The crash in city_parcels
**Nothing of ours is shared. It is a fault in Godot 4.7.2, and its current master still has it.** A line that compares or calculates with a value of unknown type fills a small cache the first time it runs. Godot marks that cache as filled before the function pointer is in it. A second thread on the same line at that moment calls an empty pointer: signal 11. Line 421, `if hit == null`, is such a line. So is every `object == null`.

| | before | after |
|---|---|---|
| Small stand-in: 400 such lines, 4 threads at once | 6 of 6 processes crash | 0 of 6 with a type test in place of `== null` |
| The real plots code, a fresh copy every time | 0 crashes in 18,000 tries on 16 blocks and 500 on the whole city | 0 in 18,000 and 400 |

**I could not make the real code crash,** so there is no rate for it, only "rarer than about 1 in 6,000 first runs here". That line 421 was this fault is my reading of the backtrace and the engine's source; the stand-in proves the fault, not your one crash.

**Mended:** `FirstRun` lets the first item of each kind of threaded work run alone; the others wait for it once, later ones run freely. `CityParallel.map` and the four groups of worker tasks go through it (city records, chunks, bake slices, the fight's backdrop). Line 421 asks `is Vector2` now. **No plot changed:** same digest before and after on seed 1, and the city's own tests pass. Cost: about 0.3 s, once, at the first city of a session.

**What it leaves open:** a line the first item does not reach, and single worker tasks beside the main thread (the raid's scout, for one). In threaded code: known types, no `== null` on a Variant. It is in DECISIONS. Somebody should report it to Godot; I have not.

### 2. Our HQ falls in a raid
Film `films/joined_fell.mp4`, picture `films/joined_fell.jpg`: the black house on the raid's board, up over the city, our last light out, the file ("home server BREACHED"), the title. No cut.
- It hangs in `BCampaignEnd`, so photos, file and way home are the same as at the other ends. `CityRound` got `rise_from_hq` for it; `close_file` uses it too.
- If the last of us is lost in a raid that our HQ survives, "nobody left" plays from the map (test only, no film).
- **For runend:** the file still says "raids 0" there; it reads `gs.c.raids`, which you said you fill.

### 3. Merging batch 26
- runend's `55f51f207` had switched off the run's end at their HQ, because it had no street. It has the Core now (`EndCrown`), so I took that switch out again.
- Two tests of doors were behind the hub. I put in doors' own lines from their newer tip.

### Tests
- **Wide selection on `7a39c9ca1`, one process each: 186 scripts, 182 pass.** The four: `test_no_bare_id_sort` (mine, a list of Heat numbers, now on its list), `test_stfx2_every_sticker` and `test_tools1_bot` (doors; pass now), `test_ws1_weapon_cards` (another test's save left in the shared user folder; passes alone).
- **On the merged tree: 26 scripts round what I touched, all pass.** The wide selection was not run again after the merge.
- **Films after the merge:** won and nobody left looked through again, both right. `fell` was filmed just before it.

`docs/CURRENT.md`: four rows changed (how a run ends, raids at their HQ, the end of a campaign, our HQ falls) and the raid's row loses its "straight to the file". The two questions in the report below still stand.

## 2026-12-31, FINISHED, contained in `32a5f5948` above: `7a39c9ca1` on claude/helper-end (the end of a campaign in the played game)
**Every end of a campaign runs in the joined game but one:** our HQ falling in a raid (done since, see above).

Picture: `films/joined.jpg` (row 1 won, row 2 nobody left, row 3 we stop). All films are the joined game, played by the pilot.

| End | Film | What you see |
|---|---|---|
| Boss beaten (H3, H6, title) | `films/joined_won.mp4` | The last fight's papers fall, its ring parts with the door, the Core goes dark and comes back ours, file, title |
| Nobody left (H5, H6) | `films/joined_nobody.mp4` | DOWN at the head of the Core, the others come to the photo, our ground goes dark from the edge inward, HQ last, file |
| We stop, out of a run | `films/joined_street.mp4` | Up from the climb, our people leave, our lights go out, the new campaign's ground comes on under the same camera |
| We stop, from the city | `films/joined_stopped.mp4` | The same without the way up |

**Merged in:** your batch 23 (6e97064a9), doors 9b704e748, city 6eb7bfa85 (with runend and fight), rooms 9de2d7a22.

**Bugs found on the way, all mended here:**
- **Boss fight (rooms / fight):** every move hung a new lock and sent the camera into the last room again. Now `WorldRouteView.has_room()`.
- **The file told every defeat as "home server BREACHED".** doors had joined an older copy of my adapter. Why it closed, how each raid went and who was caught are back.
- **A lost boss fight cut to a house in the street.** It now ends at the Core (`EndCrown`).
- **Our ground did not go dark in the played city:** the World's fronts overrule the plain ground state, which the lab never showed.
- **A small leak on the hub:** a lock for a room without a place was never freed (`RoomLock.hang`).

**Files outside my group:** `b_game`, `b_stage`, `b_city_page`, `b_end_page`, `b_run_end`, `world_route_view`, `helix_route_view`, `helix_route_rig`, `room_lock`, `run_bridge`, `campaign_end_view`, `city_view_ground` (one question, `has_front`). In `test_b_run_end` I took runend's own two new lines.

**Tests:** the 14 scripts that name what I changed: all pass, one process each. The selection against the hub is 201 scripts because of the merges. Run in 4 shards it ran out of memory here (about 4 GB a process), so it is running one script at a time. The result comes here.

**Two questions, neither holds me up:**
1. **We stop** plays on RESTART CAMPAIGN in the pause, the only way to a new campaign over a running one since there are three slots. It shows no file, because another campaign follows at once. Right so?
2. Deleting a slot in the title's list plays nothing. I left it plain.

**Seen, not mine:** after RESTART the bar at the top counts down from the old campaign's Heat and money to the new one's.

`docs/CURRENT.md` (two rows), DECISIONS, PORT_ENDS and the leak lines in TEST_SUITE are up to date; `docs/handoff/ends_port` is gone, its files are in the game.

## 2026-12-31, finished: `052e1d421` on claude/helper-end (the other leak too, and a freeze the game could have had)
There were two leaks. The first (plain RefCounted, 5 to 7 of them) is mended in 138250f49, see below. This is your single DummyMesh.

- **What it is:** Godot's headless renderer loses meshes when two threads make them at once. Shown outside our code: 173 to 235 lost per run with two threads, 0 when they take turns, 0 with the real renderer. Ours were made on a thread by `CityMeshes` and by the street's furniture models. **Players never had it.**
- **It also failed tests at random:** the run that leaked the mesh was also the one in which `test_anim4b_run_drag_drop` broke with "unimplemented base type".
- **Mended:** headless, both are made on the main thread. The game keeps its threads.
- **A freeze, found because the new timing hit it every time** (`e48d5ba15`, a commit of its own): a street thrown away while it is still being planned could stop the game for good, main thread and a worker each waiting for the other. The code is the same in the real game; I have not seen it freeze there. **Please take this one in any case, and fight needs it too.**
- **A smaller gap closed:** `CityMeshes` could miss that a job was done and then never ask again.
- **Proof:**

| Run | Before | Now |
|---|---|---|
| 110 scripts around streets, rooms and World, four at a time | 1 of 4 with the DummyMesh | 0 leaks, 0 hangs in 4 of 4 |
| The four scripts of the first leak | 3 of 10 leaked | 0 of 40 |
| `test_art7_netrun` (the freeze) | hung every time with the mesh change alone | 3 of 3 pass |
| Selection against the hub | | 407 tests, 0 failing, 2 pending, PASSED |

- **One thing I could not explain:** in the round before the last, one of four runs did not finish; it stopped in `test_whole_loop`. After it I changed only how a finished job is named. Since then that script ran 110 times alone and 4 times in the big set without stopping. If a gate ever hangs there, tell me the hash.
- **Runend's object near `test_room_lock`:** 15 runs of that script alone, with and without the first repair, never leaked, so I cannot say which of the two it was. The script is in the big set above, which is clean.
- **Changed in a test:** `test_the_camera_waits_high_up...` starts its dive two frames later, because its dive of 0.4 s (6.4 s in the game) fell into the one long frame; it now also checks that the street is not there yet. The test I added in 138250f49 is written anew, as headless no longer loads models on the side.
- **Runend builds the net's picture** (`RunEndStage.NET`) and has confirmed its rows of the camera table. After the boss, the retry raid follows on their `verb_pressed`: raidend's or mine, please say which.
- No full suite. **Next:** slice 5 when slice 1 is on fight's branch.

## 2026-12-31, finished: `138250f49` on claude/helper-end (batch 19 merged; the leak is found)
- **The leak:** your first suspicion was right. A street asks for 7 furniture models on the side. Thrown away while they load, it left them to "a later street" (`WorldStreetBuilder._late`); at the quit there is none. In ten runs with a count printed, the three that leaked (6, 7, 5 objects) had 6, 7, 5 models left there; the others had 0.
- **Mended:** they are taken when the root leaves the tree, or at once when the quit itself throws the street away. Asked in turns, never taken before the status says loaded.
- **Proof:** the four scripts side by side, 0 leaks in 40 runs (before: 8 of 19 without my last change, 9 of 14 with it, 3 of 10 on the merged tree). Also a quit straight after a street was asked for: 6 leaked before, 0 now, headless and in a window. A new test in `test_world.gd`.
- **Same hole in `RunManager.warm`:** a scene warmed and never opened. Quitting in the middle of that load gave 10 errors, now none. 28 small objects still leak there, also when the scene is taken as it should be, but not with a plain `load`. I take that for the engine's own and left it. Tests never go that way (scene switching is off).
- **Not explained:** your single DummyMesh. It may be one of these models, I did not see it myself. If it comes again, send me the shard's list of scripts.
- **For fight:** the joined tree has the same builder and needs this change; it comes with the hub.
- **DOWN with the photo pulled back up, my half:** `EndCampaign.net_caught(gs)`, true at their HQ and after an ordinary run. The picture itself is runend's.
- **Tests:** selection against the hub, 318 tests, 0 failing, 2 pending, runner PASSED (before `net_caught`, which touches only the hand-over folder). Adapter in the port's tree 10 of 10. No full suite.
- **Next:** slice 5 when slice 1 is on fight's branch.

## 2026-12-31, finished: `c18ee0360` on claude/helper-end (first part of slice 5)
- **Our folder now says what the port's end page said better:** what closed the campaign, the raids one by one (a sheet of its own), CAPTURED for who was at our HQ, "last seen" for the others, and after a win a pink heart and "for NAME" at our dead. Picture: `films/port_file_lines.jpg` (on the right I set one of the crew to dead, as nobody fell in the won campaign I recorded).
- **Seen in today's game:** only the heart. The other lines need facts only the port has.
- **Different from the port:** somebody caught is no longer counted in "still at large".
- **Tests:** adapter in the port's tree 10 of 10, its raid words checked against the port's own page. Selection against my last push: 134 tests, 0 failing, 2 pending (put-off text sizes), but the runner says **FAILED**, twice, because of 4 to 6 objects leaked at exit.
- **That leak is not from this change:** I ran the four scripts of that shard side by side: 8 of 19 runs leak without my change, 9 of 14 with it. Alone they do not. Scripts: `test_parity_endings`, `test_m14_12q_words`, `test_city_round`, `test_file_leaves`. The objects have a reference count of 0, so perhaps a thread still at work when the game quits; I have not found which. **It can turn your gate red at random.**
- **City has answered:** they fill the five lengths from `EndCampaign.powers` once both are in one tree, and show a length lighting up again. Nothing for me to do.
- **Runend:** no answer yet about DOWN with the photo pulled back up. I do not build it meanwhile.
- **Fight's tree** (c9ce90689) has neither the hub's batches 12 to 17 nor `BStage`. The rest of slice 5 (the ends put up in the game, NEW CAMPAIGN over a running one, resume) starts when slice 1 is on it.

## 2026-12-31, finished: `d851319cf` on claude/helper-end
- **The file leaves out what the campaign does not keep:** schematics, "down", ICE and annex B are gone for a port campaign; today's game still prints them. Your three rulings are in PORT_ENDS.md and DECISIONS.md. Tests: 116 selected against my last push, 0 failing, 0 pending; the adapter's test in the port's tree 10 of 10.
- **Asked, answers awaited in their REPORT.md:** city about the five lengths (they fill them from `EndCampaign.powers`; who shows a length lighting up again), runend about DOWN with the photo pulled back up and the camera table.
- **The 67 pending tests:** none hides a fault that I could prove in what we keep. I ran 64 of them another way:

| How many | Why pending | What I found |
|---|---|---|
| 55 | big text, high contrast, gamepad: put off by the designer | run once with the switch open: 51 pass. The 4 that fail: mouse words without a pad version (2), a key hint after a change to pad and back, a loot card under pad focus. All are about the pad |
| 8 | `test_city_shaders_render` needs a renderer | run in a window: all 8 pass. Worth a windowed run at each gate, as nothing else runs them |
| 2 | `test_city3d_grid`: the old flat city no longer matches the 3D one | not run; the port has dropped this test, so it goes with the join |
| 1 | `test_plan1_b_repro`, the control click | in a window the test runner's own window lies over the button, so it can never pass there |
| 1 | `test_anim_p1_flow`, "no placed route map" | not run another way; gives up without checking anything. JOIN_PLAN already takes this script out |

- **Two more, found with the switch open, at text 2.0 only (both pass at 1.0):** a toast covers Breaker's result chips, and the codex's Back button runs under the ticker. Both belong to the put-off group.
- **One open doubt:** in a window `test_plan1_b_repro` also says that Esc and Z do not clear an aimed card (headless it passes), and then it ran out of time. The runner's window may be swallowing the keys; I did not prove it. It tests the old fight screen, which the port has not got. Worth one try by hand in the port's fight: aim a card, press Esc.
- **Next:** slice 5 when fight's joined tree is up. No question open to you.

## 2026-12-31, finished: `0fc946c9e` on claude/helper-end (my part of the join)
- **Page:** `docs/handoff/raid_reintegration/PORT_ENDS.md`. **Adapter, test and hand-over:** `docs/handoff/ends_port/`. **Picture:** `docs/handoff/raid_reintegration/stills/port_ends.jpg`: H1, H3 and H6 with facts recorded from two real campaigns of the port, played by its own bot.
- **The boss's five powers are our five lengths, one to one:** sites A3 to E3 from the lowest up. City's README says the bars have no meaning there; that line is wrong, `EndCampaign.powers(gs)` gives them. Other than in J2.12, a power burns again when they retake its site.
- **The port forgets a lost operative's class, where they fell and who won a site.** A small record, `BCrewBook`, keeps it; it needs a variable and one line in the port's session, changes no rule, and old saves rebuild it.
- **Changed in our own game:** H1 is short from the second way up on, also when the safety net caught the first one.
- **Tests:** in the port's tree the new test 10 of 10, and five of its own test scripts green with the change (its full suite not run). There I used a stand-in for `CityViewGround`. On our branch 1110 selected, 0 failing, 67 pending (not looked into); full suite not run.
- **Not built:** the new lines of the file (cause of the end, CAPTURED, raids one by one; ICE and schematics out). The present game still uses that file, so this is slice 5. Until then the file prints "ICE 0" and "schematics 0" in a port campaign.
- **For fight:** the page follows your JOIN_PLAN, but we have not talked. Please read "Rewards: who holds the camera"; rooms and runend should confirm its first four rows.

**Questions to you** (I go on with the first part of each):
1. Our folder stays the last paper and takes over what the port's page says better. Right?
2. When the safety net catches somebody at their HQ nobody falls, and we have no picture. Proposed: DOWN, with the photo pulled back up. runend owns DOWN.
3. The port has no way to give up a campaign, so "we stop" (H5, H6) has no caller. Play it when NEW CAMPAIGN is chosen over a running one, or take it out?

## 2026-12-31, finished: `4943a7243` on claude/helper-end
- **The light's edge after the win is warm.** H3's light runs over the city with an amber edge; open ground at the shore glows amber as it passes, too. Look: `films/H3.mp4`, 9.8 s to 12.3 s. `World.tint_front` holds only while H3 runs; the city view and raids keep their white edge. H6 won needed nothing: no light runs there, the city is already lit. `films/won_title.mp4` is older and still shows the white edge.
- **`test_the_run_ends_verdicts_are_stickers` passes.** It waits until the run end is there (at most 30 s) instead of two frames. Only the test changed.
- **Tests:** 1078 selected against the hub, 0 failing, 65 pending (not looked into); the runner ends green, also without the leftover node of last time. The full suite was not run.
- **H1b with rooms:** all four points are agreed. They build on `HqPose`, `GenomeCore` and `HqLastRoom`. On my side one thing is left: `HqApproach.go_in` and its test go out once their way in is on the hub.
- **Questions to you:** none. I am free for a next task.

## 2026-12-30, finished: `eda8c59d8`
- The city on a computer without Vulkan, and the line on the title. Pictures in `films/opengl`. `bits.png` and `raid_fx_layer.gd` are in use and stay.
