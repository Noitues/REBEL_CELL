# Reports of group "answer", newest first

## Paused. The raid set on `b24056d47` was NOT green; one failure may be a real fault in the merged 37

Stopped in script 57 of 65 (473 tests begun; `test_raid_walls` and the pre-check had not run). Three tests fail. I did not run them on the base, but all three touch what I changed. Nothing is mended yet, because of the pause.

1. **`test_raid_by_hand`, `test_brief_preview_is_pure`: the raid played by hand gets STUCK. Look at this before 37 goes to a player.** A ROADBLOCK in hand is pressed on its place (street 140) again and again and is not set down ("DEAD CLICK", 24 times). Suspected, not checked: my change that draws a roadblock at the edge of the large sign when its street lies under it, so the press no longer finds that street.
2. **`test_raid_board_bars`** (the same street with and without the table): up to 11 points of its grid give another street than expected, in MIDDLE and LAST. Probably the same cause, or the test's own slow count does not know the new place.
3. **`test_raid_board_view`, `test_a_name_keeps_out_of_the_panels`**: counts 5 panels, there are 8 now (page, carried stickers, extra card). Only the number in the test looks out of date.

If 37 must go out before I may work again: the change to take back is `at_door` in `raid_board_bars.gd` (from `60d34f0e3`). Without it a roadblock can lie under the large sign again; its tests in `test_raid_walls` would then fail.

## For 37: `b24056d47`, your four points on top of `60d34f0e3`. Raid set and pre-check are running on it, results follow here

All pairs in `films/evening35/` are new (left `0ba4a5a98`, right `b24056d47`), same names.

- **a. The yellow note** keeps off the places they come for, their names and hearts, as long as another side of the site is free: `9_sent_far_off_jam_5_to_3`. A test points at every site of both raids.
- **b. 1ST, 2ND, 3RD** in lighter red pencil, half as large again: `2b_numbers`. A bare number is now only the group that comes in.
- **c. TALLOW is whole** on the photo (`9_sent_to_hq_roadblock_3_to_4`). A long name is written smaller; tested with every callsign of the roster.
- **d. `test_no_small_mark_lies_on_a_beacon`** shows its case again and passes: three kinds without room are set on six corners whose lower side a light takes. It no longer depends on recorded moments.

The wide run on `60d34f0e3` was stopped for this hash: 12 of 65 scripts done, no failure.

## Evening 35, the raid's four points: built, `60d34f0e3` (on `0ba4a5a98`). Raid set and pre-check are running, results follow here

Pairs (left before, right now) in `films/evening35/`. Stills, no films.

| | Now | Pair |
|---|---|---|
| **1** | A sign never leaves its place, and there is no spike. The hearts and the name look for room round it. Roadblocks in a street under the large sign lie at its edge, traps beside it with their pin. RAVEN MAST can be seen again | `1_signs_two_places`, `1_signs_three_places` |
| **8** | CONTAINER stands at the right edge, the map keeps 40 px more off the hand, and the hearts keep off its row | `8_container_off_the_hearts` |
| **9** | A photo held over a place: on each card that would change the old number is struck out and the new one stands beside it, red for less, lime for more. Worked out by the rules on a copy, so it is what happens | `9_sent_far_off_jam_5_to_3`, `9_sent_to_hq_roadblock_3_to_4` |
| **2b** | Red pencil 1, 2, 3 before the names, in the order of the paper | `2b_numbers` |

**Point 9, is the rule meant so? Yes.** `RAID_RULES.md` line 429: other sites keep their ability, "but a post outside the three places brings no traps. The page says so before you confirm." The city's words for a site promise only its ability, which a far post keeps: no contradiction. But nothing in the game said that the person's own traps are lost; the struck numbers say it now.
**Why it came so suddenly:** until the last one was posted everybody's traps counted, then all losses came at once. Now each loss comes with its own post. What is brought in the end is the same.

**What you should know**
- **New, not good yet:** the yellow note on a site can lie over HQ's name while you point there, since the hearts now stand above the sign (right half of `9_sent_far_off_jam_5_to_3`). It goes when the pointer leaves. I would let the note keep off the hearts; say so if you want it in this batch.
- The numbers are small; the 1 is the weakest. The map also has the red circled 2 (where the second group comes in). Circled and not circled, they did not confuse me, but look at it.
- Point 8's pair: recorded raid CRUSH, its container put into the hand by me, as that raid had none. The old board fails the new test there and in one more raid.
- `test_no_small_mark_lies_on_a_beacon` fails on `0ba4a5a98` too: its recorded pictures no longer show the case. Not mended.
- A hidden class is renamed: `RaidBoardSignPlace` is `RaidBoardPlatePlace`; the tree must be imported again after the merge.
- `docs/CURRENT.md`: no row changes. `docs/DECISIONS.md` has the entry.

## Raid set passed. One lint failure of mine is in the merged `d5878bfe3`: please take `c775a8758` for 34

- **Raid set on `2e694196f`** (hub 33 + my changes): 626 of 627 passed, 1 pending, none failed.
- **The pre-check failed there on `test_visual_lint_static`**: the paint of JAM's pale car was written as a literal colour in `raid_board_pinch.gd`. Since `d5878bfe3` is merged for 34, the same test will fail there.
- **Cure: `c775a8758`**, four lines in that one file, the picture is the same. On it: pre-check passed (78 tests), visual lint 8 of 8, `test_raid_hold` 25 of 25. The raid set was not run again after these four lines; the full suite not at all.
- The pairs against hub 33 are in `boards/batch34/` (`*_hub33.jpg`).

## Hub 33 (`4e4bc53d4`) has the vanishing signs: please take `6b174061a`. My branch sits on hub 33 now: `2e694196f`

- **Hub 33 went out without the cure.** At every jolt up or to the left all signs on the raid map are gone for one or two pictures. `6b174061a` (one line, one test) goes on top of it without a conflict.
- **`2e694196f`** = hub 33 + that cure + your five small lists (described below). Against hub 33 only the files of those changes differ. STAMPEDE's single blink is left as it is.
- **Pairs** against hub 33 are being made now: same names in `boards/batch34/` with `_hub33`. After them the raid set and the pre-check run on `2e694196f`; the earlier run on `d5878bfe3` was stopped for it, without a result. The results come here.

## FIRST, for 33: signs vanish for a picture in eb87ef0fc; the cure is `6b174061a`. And your list for 34, built: `d5878bfe3`

**1. A fault in the joined board `eb87ef0fc` (also in my `0b18b513f`).** Whenever a jolt moves the map up or to the left, all signs on it (units, sites, traps, posts) are gone for one or two pictures: as the KILL SWITCH machine lands, and each time a ROADBLOCK is set down. Cause: the sheets the signs are drawn on had no size, and the engine leaves such a one out once its corner is off the screen. **Cure: one line and a test, commit `6b174061a`, alone on top of `eb87ef0fc`.** End has been told by message. My message to you about it was refused by the system (this session would have to be confirmed on a trusted device), so it stands here.

**2. Your list for 34**, on `eb87ef0fc`, hash **`d5878bfe3`** (contains the cure). Stills 1920x1080 in `boards/batch34/`:

| | Now | Stills |
|---|---|---|
| BLACKOUT | The edge of the dark is soft over about one house and uneven. Two lamps are lit in the black picture; the one it is about has its lamp last now, it was dazzled | `blackout_1.90`, `_2.15`, `_2.90` |
| JAM | The car before the legs is pale, and the legs are clear of it. The dots have no black ground (clock's) | `jam_1.66`, `_2.20`, `_3.00` |
| KILL SWITCH | Shadow and a short burst of dust where it hits the ground; it lies beside the trap's sign; the card burns in the picture until then | `kill_switch_1.45`, `_1.95`, `_2.10` |
| FALSE ALARM | Beam a third stronger, clean edge; whom it touches throws up an arm, then turns | `false_alarm_1.45`, `_1.60`, `_2.75` |
| ROADBLOCK | More dust and jolt at the landing; the broken red line lies there 0.3 s longer | `roadblock_0.70`, `_0.80`, `_1.20` |

**The common rule** (flash short and before the name, damage uncovered under it): looked at in BUSY HANDS, BACKFIRE and STAMPEDE. All three keep it already; nothing changed.

- **Flashes** (hold's measure, limit 25 %), light: BLACKOUT 9.6 %, JAM 9.1 %, the other three 0.1 % or less. Red: 0.2 % at most.
- **Tests:** `test_raid_voice` 38 of 38; two of its tests stated the old order of the lamps and now state the new one. The raid set and the pre-check are running on `d5878bfe3`; the result comes here. Full suite not run.
- One thing to know: the shadow under the KILL SWITCH machine is hard to see, because the night map is dark there. The dust and the jolt carry the landing.

## The raid set on 0b18b513f: one failure, a bug of mine, mended in `207ebf185`

- **Raid set on `0b18b513f`: 567 of 569**, 1 pending, 1 failed: `test_a_raid_is_lost_by_hand`. Pre-check passed (134 tests). Full suite not run.
- **The bug** (new in the ROADBLOCK change): when the way round leaves nothing of the old line, the code still tried to break it: script errors, and that line was not drawn for the moment. **`0b18b513f` alone should not go out.** End found and mended it on their own in `639b6d3a4`; 33 through end's board has the fix.
- **`207ebf185`** has the same line as end, so the two meet without a conflict, and one small test more. `test_raid_hand` and `test_raid_by_hand` pass on it, 19 of 19. The whole raid set was not run again on it.
- **For 34**: your list is noted (soft edge and lamps, lighter car, landing of KILL SWITCH, stronger beam, thud of ROADBLOCK, short flash before the name). I start once you name end's hash.

## For end: joining 0b18b513f; and hold's flash measure on JAM and BLACKOUT (1 Jan, after 01:42 UTC)

**Flashes, with hold's measure** (`flash_limit.py` of add5c252b, films of `0b18b513f` at 24 a second, limit 25 % of the worst window): **JAM 4.9 % light, 0.1 % red. BLACKOUT 5.1 % light, 0.0 % red. Both pass.** This settles the "7" and "6" in the report below: detail dragged by the camera (counted without hold's softening, JAM would be 29.7 %).

**For end**, from a dry merge of `0b18b513f` with `132eba053`; read, not built or tested:

1. `raid_board_figures.gd`, two places, both sides wanted:
   - `lamp_at` and `fire_spots` as yours; `strike` as mine: `Vector4(strike.x, strike.y, strike.z, strike.w * float(q.get("heeds", 1.0)))`.
   - `dim` as yours (with `q.get("dim", 1.0) *`), then my two lines `if q.has("blind"): … &"dark", q["blind"]` after it.
2. `raid_board_route.gd`:
   - Keep my `cut` and your `_flat`. `pause` goes: nothing uses it any more.
   - **A clash git does not show:** you have `var _broken`, I have `func _broken(wrong)`. Rename my function (say `_torn`) where it stands and in its one call.
   - In `_write`: my block from `var wrong := …` to the end of the `else`, without the two lines that call `_write_turns`; your `_lay_flat` below does that now. My copy of `_write_turns` goes, if the merge leaves one.
3. `raid_ground.gdshader`: the first two lines mine (`rb_dark_next`, 0.14 and the neutral torch tones), the two `ALBEDO` lines yours (`rb_burning` with eye and wet, `rb_struck_street`). `vec2 edge` goes: `rb_dark_edge` no longer exists, and any other call of it has to go too.

Then `test_raid_hand`, `test_raid_hold` and `test_raid_voice` tell whether mine survived. Ask me here or by message about anything else. I do not merge 132eba053 myself.

The whole raid set on `0b18b513f` is still running; its result comes here.

## The five changes for 33, built; end's board is not out yet (1 Jan 01:41 UTC)

**Hash: `0b18b513f`** on `claude/helper-answer`, on top of 983131548. End's joined board (`132eba053`) is still marked WIP, "not to be joined yet", so this is **not on it yet**. I merge it as soon as it is out, run the wide check on the result and report that hash. A dry merge with 132eba053 conflicts in three files: `raid_board_figures.gd`, `raid_board_route.gd`, `raid_ground.gdshader`.

**983131548 has a bug:** a roadblock slid along its street after it had landed. Fixed in `f0b4e6a22`; end's WIP already has it. 983131548 should not go out without it.

1. **BLACKOUT**: whole houses go dark, no ring from close or on the map. Tube light leaves the machines as the dark reaches them; visor and chest sign stay. The lamp sits on the head and points where the head looks; three to four search in the picture. The street is dark, not blue. On the map the houses beside the dark have all their lights on, which shows the reach now that the ring is gone.
2. **JAM**: the hit holds for 0.7 s, then the camera draws back to the queue locked round the same machine. The legs keep their ink, no dust at the contact. 0.7 s longer the first time, 0.6 s later.
3. **KILL SWITCH**: a bolt from the burning card, visor out, knees, ground, and only then bits. It gets smaller before it hides a sign, a site or a trap (tested). The red way passes on once it lies.
4. **FALSE ALARM**: the beam goes from the rear to the front; whom it touches is red and turns. Soft beam with rain in it, feet planted. Back on the map every fooled sign flips, with an arrow round it.
5. **ROADBLOCK set down**: the line breaks in the landing picture, the way round is complete about 0.4 s later.

**Pairs** (before = 983131548), in `films/pairs/`: blackout_1_lights_out, jam_2_stuck, kill_switch_2_falls, false_alarm_1_light, roadblock_film. They replace the files of the same names; the key has a fourth set. jam_2 is taken at 3.0 s, when the new camera has drawn back. The stills are 1920x1080; the roadblock film is 1280x720, the most the film tool gives. Whole films of the other four: `films/five_moments/`.

**Flashes at 24 a second**, my own count on the films (limit: three flashes, six turns, over a quarter of a field of view): KILL SWITCH 2 turns, FALSE ALARM 4, ROADBLOCK 0, BLACKOUT 4 while the lights go out. JAM: 6 in the second round the hit, exactly at the limit. BLACKOUT reads 6 and JAM 7 while the camera moves; JAM's 7 is over the count. By brightness of larger areas JAM has one flash, so I read the rest as edges moving past, but that is my reading, not a measurement.

**Checked**: test_raid_hand 16/16. test_raid_voice 34/34 before the last touches to BLACKOUT, and its new test alone after them. test_raid_hold: all passed in its last run; what changed after that is a test and nothing in the game. The whole raid set and the pre-check are running on `0b18b513f`; the result comes here. Full suite not run.

Boards (`trap_dark`, `trap_jam`, `burn_card`, `false_alarm`, `roadblock`) and DECISIONS are up to date. No row of CURRENT.md changes.

## 31 Dec, 23:53 UTC: the pairs, with hub `9cb1183fc` as before where it differs

**BLACKOUT, JAM and KILL SWITCH are in `9cb1183fc` already.** I made their pictures from it: JAM, KILL SWITCH and the first moment of BLACKOUT look the same before and after. So these pairs stay against `1df95d010`, the hub before them.

| Pair in `films/pairs/` | Before |
|---|---|
| `blackout_1_lights_out`, `blackout_2_search`, `jam_1_contact`, `jam_2_stuck`, `kill_switch_1_hit`, `kill_switch_2_falls` | `1df95d010` |
| `blackout_3_torch` (new: the torch glows, it was a hard white star) | `9cb1183fc` |
| `false_alarm_1_light`, `false_alarm_2_they_turn`, `false_alarm_film` | `9cb1183fc` |
| `roadblock_film` | `9cb1183fc` |

"After" is `983131548` everywhere. Which is which: `films/pairs_key.md`. If you took the pairs of 23:43, take FALSE ALARM and ROADBLOCK again.

- With `9cb1183fc` the edge of the screen is the same on both sides; against `1df95d010` the old one still gives itself away.
- The rest of the 23:43 entry holds: the camera moved in BLACKOUT and JAM (against `1df95d010`) and in FALSE ALARM, and the old FALSE ALARM is over after 1.2 s.

**Read:** `983131548` goes into 33 through end's joined raid board; I have not merged 32. Further changes start from end's joined hash. The rule for tests (they set up the state they need) is noted.

## 31 Dec, 23:43 UTC: the pairs are ready

**The finished hash is still `983131548`** (entry below). All pairs show hub `1df95d010` against it: the same raid, turn and second, no captions. They are in `films/pairs/`; which is which is in `films/pairs_key.md`.

| | First moment | Second moment |
|---|---|---|
| BLACKOUT | `blackout_1_lights_out` | `blackout_2_search` |
| JAM | `jam_1_contact` | `jam_2_stuck` |
| KILL SWITCH | `kill_switch_1_hit` | `kill_switch_2_falls` |
| FALSE ALARM | `false_alarm_1_light` | `false_alarm_2_they_turn` |

The stills are 1920x1080. There are two film pairs as well: `false_alarm_film` and `roadblock_film` (1280x720, the film tool makes no larger ones). A ROADBLOCK set down is all movement, a still hardly shows it.

**Before you give them to the critics**
- **The camera is not the same in BLACKOUT, JAM and FALSE ALARM.** My version changed where it stands. The second and the place are the same.
- **The pairs are not quite blind.** The old version has the old edge of the screen (names as a list, not as photos).
- **FALSE ALARM, second moment:** the old version was over after 1.2 s, so its picture is the map at rest; mine is at 3.6 s.

**What I see myself**
- BLACKOUT, the search: the box and the scout that set it off are out of the picture by then; only the walker with its torch is in it.
- JAM: the dots over the cars still stand on black pills. That is in clock's hands.
- ROADBLOCK set down stays small: it is on the wide map, without a camera move, as ruled.

**Next:** I wait for your judging. No question open.

## 31 Dec, 23:10 UTC: `983131548` is finished, for batch 32

**Take `983131548` (claude/helper-answer).** Batches 30 and 31 (b568aae30) are merged into it, plainly.

**Tests**
- All raid tests ran on `c6c16b8da`, alone: 564 of 567 passed, 2 failed, 1 pending (the usual SENTRY one).
- Both failures were in `test_raid_backfire_leaves.gd`, new in batch 31. It asks for the old fire ribbons of BACKFIRE, which my version no longer has. I took those two lines out; its check of the jet stays.
- `983131548` differs from `c6c16b8da` in that test file only. That file and the BACKFIRE / BUSY HANDS tests pass on it (28 of 28). I did not run the whole raid set a second time.
- Pre-check on `c6c16b8da`: passed (105 tests). The full suite was not run.

**In it**
- BACKFIRE, BUSY HANDS, STAMPEDE: your small mends, and the contact at its peak while the name stands.
- FALSE ALARM from close and ROADBLOCK set down: in it, seen by me, **not judged yet**. Their films follow the pairs.

**For your list**
- CURRENT.md, row "Raid: view", is changed: the camera also dives for the first FALSE ALARM of a raid.
- Files of others I touched in `scripts/ui/raid_board`: marks, part, view, cues, figures, torches, route, placing, rams, event, stage, debris, trails, glare, voice.
- The yellow ring is as it was; clock builds it.

**Next:** the pairs of BLACKOUT, JAM and KILL SWITCH.

## 31 Dec, 21:55 UTC: `c6c16b8da` is in test, in place of `6aececb4c`

**Do not take `6aececb4c`.** 554 of its 557 raid tests passed, 2 failed, 1 pending; its pre-check was stopped, as the version was replaced.
- STAMPEDE: the walker ran too far too fast and left the known road. Its head start is capped now.
- The other was an old test: it expected the red line after 0.25 s, but a ROADBLOCK set down lets it wait 0.8 s. The test asks for a longer wait now.
- The raid played by hand passes again.

**`c6c16b8da` (claude/helper-answer)** is that, with your batch 31 (b568aae30) merged and the new rule: **the contact stays at its peak while the name stands.** Seen on film before the merge:
- BUSY HANDS: from the name on it hangs in the second jerk and shakes, current and flash on until it goes to pieces (1.25 s; it was 0.95 s).
- BACKFIRE: high fire behind the truck, its light and sparks go on for the 1.2 s.
- STAMPEDE: it lies in the headlights under the foot all the time.
- The yellow ring is untouched: clock builds it. In STAMPEDE it still cuts through the cars, in BUSY HANDS it touches the box and the door.

**Tests:** 82 of 82 in the four changed test files, before merging batch 31. All raid tests and the pre-check run now on `c6c16b8da`, alone. I report it as finished when they are through, then make the pairs of BLACKOUT, JAM and KILL SWITCH.

## 31 Dec, 20:30 UTC: do NOT take `052b3e90e`; `6aececb4c` is being tested in its place

**`052b3e90e` has two real faults, both in STAMPEDE.** 535 of 539 raid tests passed, 3 failed, 1 pending. The pre-check ran out of time (1700 s) before it had finished.
- Two of the pack cut the corner and left the street. Mended: they get into the street first, then run down it.
- The name stood about 280 px from the one that fell. Mended: it stands on the victim.
- The third failure ("dead click" in the raid played by hand) also fails alone, so it was not the load. It is the test: the press ended a scene that still played. Your batch 30 counts that correctly; I have merged it (3aed80c93).

**`6aececb4c` (claude/helper-answer) has, seen on film:**
- BACKFIRE: a wall of fire, the truck leans and shows its lit sign; smoke and pale ring gone.
- BUSY HANDS: the cutters darker and at the claw, one white-cyan flash, light over the wet crossing.
- STAMPEDE: the foot on the scout in the headlights, the post gone, the walker out of the picture before the name.
- FALSE ALARM from close, the first time in a raid; ROADBLOCK set down on the map. Neither has been judged yet.
- In STAMPEDE and FALSE ALARM the board stirred up dust every frame at one spot; that was the "rocks". Off where a scene leads its units.

**Tests:** on `6aececb4c` all raid tests and the pre-check run now, alone. Only the five STAMPEDE tests have passed on nearly this version. I report the hash as finished when the run is through.

**Next:** the pairs of BLACKOUT, JAM and KILL SWITCH, once the run is done (films and tests not together).

**Files of others touched:** raid_board_marks, part, view, cues, figures, torches, route, placing, rams, event. CURRENT.md, row "Raid: view", has changed (FALSE ALARM has the camera the first time in a raid).

## 18:21 UTC: "previously freed object" in BACKFIRE
- The check was there; the loop round it was the fault: `for ribbons: RaidBoardTrails in [...]` assigns the freed object to a typed variable before `is_instance_valid` is asked. For walls: untyped, or one `if` each.
- `052b3e90e` has no such loop in BACKFIRE any more, so it goes away when you take that. My new FALSE ALARM had the same one: mended in `eebc5537c`. A raid opened and the game closed on that version: log clean. I did not reproduce the message on the hub's version.
## 18:17 UTC: your answer to the six pairs is in hand
- `052b3e90e` (the version the pairs show): full raid run about a quarter through, no failure so far. I hand it over when it and the pre-check are done.
- `a19f16a2d` (head of my branch, **work in progress, no film seen**): your small mends. BACKFIRE: high fire behind its flight, truck leaning to us, keeps the fire's colours until it lies, black clouds and pale rings out. BUSY HANDS: smaller, darker cutters at the claw, one white-cyan flash in the wires, a band of light over the crossing. STAMPEDE: no lamp post in the crowd, a foot comes down on the fallen one with a knock, the rest a band darker and gone sooner, name under the victim.
- Then, one after the other: these three filmed, the pairs BLACKOUT, JAM, KILL SWITCH at 1920x1080, FALSE ALARM, ROADBLOCK.
## 18:14 UTC: BUSY HANDS, BACKFIRE, STAMPEDE wait for their tests; FALSE ALARM and ROADBLOCK are built, not filmed
- **Finished and tested, for batch 30: `b99ec8f75`** (BLACKOUT on the map). Nothing newer is finished yet.
- `052b3e90e` (the three scenes after the critic, the BLACKOUT torch): the full raid run is on its way, about 110 of 530 tests so far. Please do not take it before I report.
- `244d36a7a` (head of my branch, **work in progress**): FALSE ALARM from close the first time in a raid, and the ROADBLOCK set down with weight, both after the critic's boards. The hand tests pass; no film seen yet, so the pictures can still change.
- CURRENT.md, row "Raid: view", changes with it: FALSE ALARM has the camera the first time in a raid.
- Files of others touched there: `raid_board_rams.gd` (a bar can be nudged), `raid_board_route.gd` (a pause between wipe and write), `raid_board_placing.gd`, `raid_board_event.gd`, `raid_board_cues.gd`, `raid_board_view.gd`.
- Next, once the run is over: the pairs BLACKOUT, JAM, KILL SWITCH at 1920x1080 from `1df95d010` and now, then films of these two.
## 31 Dec, 18:59: BUSY HANDS, BACKFIRE, STAMPEDE built to the critic's answers; the torch of BLACKOUT is round

**Not to be taken yet, and not pushed to my work branch:** all raid tests and the pre-check are running on it now. The hash comes with their result. It stands on clock's `2cfba861e` and on my `b99ec8f75`.

Pairs, 1280x720, no captions, in `films/pairs/` (`_x` and `_y`; which is which: `films/pairs_key.md`; before = clock's stills of round 5):

| Scene | Moment 1 | Moment 2 | Film |
|---|---|---|---|
| BUSY HANDS | `busy_hands_1_contact` | `busy_hands_2_name` | `films/busy_hands_new.mp4` |
| BACKFIRE | `backfire_1_flight` | `backfire_2_name` | `films/backfire_new.mp4` |
| STAMPEDE | `stampede_1_breaks_loose` | `stampede_2_name` | `films/stampede_new.mp4` |

- **BUSY HANDS:** the arm stays in the box, the body is thrown back three times against it. The picture is framed a little further to the left than before, so that the thrown body fits in: the camera of this pair is not exactly the same.
- **BACKFIRE:** the wedges at the upper right were light ribbons behind the truck; they are gone. The jet under the truck is still a flat shape, only thinner and less white.
- **STAMPEDE:** I read "falls from the front of the pack" as the one right before the bumpers. As they break loose they are still one close group for about half a second; they are apart by the time the name comes, 0.4 s later than before. Moment 1 shows that group.
- **BLACKOUT:** `films/blackout_torch.mp4`. The glare swells twice as the torch swings past. The film shows it a little longer than it is now: I shortened the peak afterwards.

**Next:** test result and hash; pairs for BLACKOUT, JAM, KILL SWITCH against hub `1df95d010` (they need films, so after the tests); then FALSE ALARM and ROADBLOCK.

## 31 Dec, 17:35: BLACKOUT on the map is tested, take `b99ec8f75` for batch 30

- All raid tests: 530, 529 pass, 0 fail, 1 pending (SENTRY golden, not ours). Pre-check: 141 tests, 0 failing. Not run: the full suite.
- It contains hub `1df95d010`. In that merge `raid_board_endings.gd` had a conflict; both sides are kept.
- Changed outside my own files: `raid_board_marks.gd`, `raid_board_stage.gd`, `raid_board_props.gd`, `raid_board_part.gd`, `raid_board_figures.gd`, the building and street shaders.
- Film `films/blackout_map.mp4`, sheet `films/blackout_map_sheet.jpg`.

The critic's answers to the five boards have arrived; BUSY HANDS, BACKFIRE and STAMPEDE are being built to them on clock's `2cfba861e`. Nothing of those is in `b99ec8f75`.

## 31 Dec, 16:30: boards for the critics, before anything is built

Nothing below is built. While they are judged I do what needs no board: the pairs for BLACKOUT, JAM, KILL SWITCH, and the torch of BLACKOUT.

**BLACKOUT on the map is new since `53d495824`:** `b99ec8f75`, film `films/blackout_map.mp4`, sheet `films/blackout_map_sheet.jpg`. Your message of 13:55 (map first) reached me only after I had done the close one. **Do not take that hash yet:** all raid tests are running on it.

### BUSY HANDS (`boards/busy_hands.jpg`, painted over clock's stills of round 4)
Built on clock's box, cutter and cable, which stay. In one sentence: the current comes down the cable, through the cutter, into the scout, and it cannot let go.

| | What is seen |
|---|---|
| 1. The current comes (0.45 s) | A thin white-hot thread runs along the cable on the road and lights the road beside it. The scout still cuts, one small spark at the cutter |
| 2. Contact (0.3 s) | One main arc from the box through the cutter into its chest, thin, with fine branches. From there arcs crawl along its limbs and jump from the feet to the road. Hard blue-white light on the side of the scout that looks to the box, and a pool of it on the road |
| 3. It cannot let go (1.1 s, under the name) | Three jerks, each another pose, all six limbs, each weaker. Smoke from its joints, its eye flickers and goes out |
| 4. It falls to 0s and 1s | Beginning at the chest, where the current went in |

- The grey star on the ground is gone. The arcs change shape, but the light on the road flares only with the three jerks (mind the flash limit).
- The troopers at the cars stand one body's width further from it; nobody stands in the loop.

### BACKFIRE (text only: same shot, same times)
While the jet burns: orange light on the truck's underside and tail, the rims of its rear wheels glowing. From the blast on: its tail scorched black, a trail of smoke behind it in the air, and it smokes as it lies. The pale wedges at the upper right go: I look for where they come from first.

### STAMPEDE (text only: same shot up to the name)
The pack stays in the picture until the name stands. It runs in a loose line, a body's width between any two, each in another pose, with the dark road between them. The loop goes round all of them instead of the empty road, and the one that fell is the nearest to us, in front.

### FALSE ALARM
What it does: those it fools turn round. From close only the first time in a raid, as you decided; that is a new line in CURRENT.md row 51. After that on the map as today.

1. The nearest trooper of the group, large, from the front, walking toward us with the others behind it.
2. The alarm goes off behind them: a red light turns on a wall at the end of the street, and its beam passes over their backs.
3. The front one stops in mid-step, its head goes round first, then the gun, then all of it. Those behind have turned already, and it walks into the back of one.
4. They run back into the red light. The street before us is empty.

### ROADBLOCK set down
On the map, no close look. In one sentence: it is heavy, and the street feels it.

1. It falls out of the hand on to the street (0.15 s), with its shadow growing under it.
2. It lands: dust to both sides along the street, and the lines of that street jump and settle, the nearest most.
3. The next car brakes: its headlights dip, it stands across the lane.
4. The red line runs up against it, bends back and takes its new way, instead of jumping to it. The signs that are turned away show a turned arrow for a moment.

**Order I build in:** BUSY HANDS, BACKFIRE, STAMPEDE, FALSE ALARM, ROADBLOCK.

## 31 Dec, the three weakest are done again: take `53d495824` (claude/helper-answer)

Films, 24 frames a second, and sheets in `films/`: `blackout`, `jam` (each the first time, then the later, shorter version), `kill_switch`. The verdict on all six is the entry below.

- **JAM:** one of them in the middle. It sees the headlights come; the taxi behind it takes its legs, the second car stops at its knees, and between the two bumpers it beats on the hood.
- **BLACKOUT:** the power box blows in its face, the city goes black behind it, then its torch is the first to come on and swings into our eyes.
- **KILL SWITCH:** camera and map stay. Whoever it ends rises large out of its own sign, sees the ash come, is struck, stands without light, and breaks from the head down into 0s and 1s.

**Longer than their boards:** JAM 3.4 / 2.7 s instead of 3.0 / 2.2, so that one sees it beat. BLACKOUT is 3.7 / 2.9 s. FOAM and CAR FIRE keep hold's times.

**hold's `f014b351e` is merged in this hash.** Two things came to light with it and are repaired: the last arrow of FALSE ORDERS was never written before POWER added its own (`ARROWS_LONG` 270 to 290), and the merge had brought back a test of the last car of MARKET DAY, which is gone since STAMPEDE's batch.

**Others' files:** `hold.tres` (only JAM, JAM_LATER, numbers PINCH_), `test_raid_hold.gd` (JAM's two times, one new test), `voice.tres`, `hand.tres` (KILL_), `raid_board_ash.gd`, `raid_board_dark.gd`, `raid_board_glare.gd`, `raid_board_figures.gd` (who has its torch out counts as none), `raid_board_cues.gd` (three look words). New: `raid_board_pinch.gd`, `raid_board_torches.gd`, `raid_board_looming.gd`.

**Checks:** all raid tests once: 518, 515 passing, 2 failing, 1 pending. The two failures were the old MARKET DAY test and a real fault (a BLACKOUT skipped over asked the next event for its corner). Both repaired and those files run again alone, with BLACKOUT's own: 24, 58 and 32, all passing. All raid tests together were not run a second time. Pre-check against the hub: 378 tests, 0 failing; it began before those two repairs. Not run: the wide selection and the full suite.

**CURRENT.md:** the BLACKOUT row has one more half sentence. DECISIONS.md and the three storyboards are up to date.

**What to look at yourself**
- BLACKOUT from close is rare: only one of the recorded raids has it. Mostly its map version is seen, and that is as before.
- When JAM holds only scouts or trucks, the cars come the same way, but nobody beats: only a trooper has arms. Not filmed.
- JAM's film: a scout stands half in the picture at the upper left.

**For you to decide, I go on with the default if I hear nothing:** a unit stands large *over* the map for two seconds in KILL SWITCH, where until now the map had signs only. Default: only where a card destroys somebody. If you like it, the same picture would lift FALSE ALARM and the ROADBLOCK set down, which are still below STAMPEDE.

I am free.

## 31 Dec: what is not a combo, held against STAMPEDE

Sheet: `films/singles_before.jpg` (as they are today, before any change). hold's `f014b351e` is merged on my side, so FOAM and CAR FIRE are the newest.

| | Against STAMPEDE | What is missing |
|---|---|---|
| JAM alone | below | They stand large enough, but the cars park politely round them: nobody is hit, nobody is boxed in, no light in their faces |
| BLACKOUT alone | well below | The one it is about turns its back, its torch shines away from us, and after the dark nothing happens to anybody |
| ROADBLOCK set down, and who turns | below, on the map | The red line jumps to its new way at once; no mark of theirs shows that it was *turned away* |
| KILL SWITCH | well below, on the map | It destroys one of theirs for good, and that is a puff the size of a thumbnail |
| ACCELERANT | right for what it is | It is about the fire in the bar, nobody to show. I would leave it |
| FALSE ALARM | below, on the map | They turn hollow and look back, in one wave; readable, small, no jolt |

Of these only JAM and BLACKOUT may have the close camera (first trap of a turn). The other four stay on the map by CURRENT.md row 51, and are made larger there, not closer.
**I now redo: BLACKOUT, KILL SWITCH, JAM**, in that order.

Also seen: of the recorded raids only one has a BLACKOUT alone that comes close (`raid_panic.json` 3). In the others whoever it gets stands too far from its power box, or it gets nobody. So its map version is what is mostly seen.

## 31 Dec, BACKFIRE is finished: take `cff2440a0` (claude/helper-answer)

- **Film:** `films/backfire.mp4`, 24 frames a second, the first time and then the later, shorter version. **Sheet:** `films/backfire_sheet.jpg`.
- **The picture before the name:** seen from the side, in one line: our roadblock, the truck with its nose in it, the car right behind its tail. The car shoots a white-hot jet under the truck, that breaks at the plough. The truck still shoves while its tail is lifted. Held 0.8 s.
- **Then:** the blast throws it over its tail, wheels up, and it comes down on the burning car. Name on it, loop round truck and car, digits 1.6 s later. The roadblock stands.
- **The second truck** waits at the right edge, mostly out of the picture. It still goes to digits together with the first one, so that is hardly seen now.
- **At the top of its flight** the plough goes behind the health bar for a moment (about 0.2 s).
- **Not filmed:** a car that burns a street away. The jet then comes from right behind the truck.
- **Others' files:** `raid_board_backfire.gd`, `blast.tres` (only BACKFIRE), `raid_board_trails.gd` (one new switch, off for everybody else), `test_raid_blast.gd`.
- **Checks:** all raid tests 509, 508 passing, 0 failing, 1 pending (the SENTRY golden, not from this work). Pre-check against the hub: 151 tests, 0 failing. Visual lint passed before the last small change to the flight, not repeated alone since. Not run: the wide selection and the full suite.
- **CURRENT.md:** no row changed. DECISIONS.md and `docs/storyboards/raid/backfire.md` are up to date.

clock never answered; both combos are done now. I am free.

## 31 Dec, STAMPEDE is finished: take `96d234253` (claude/helper-answer)

- **Film:** `films/stampede.mp4`, 24 frames a second, the first time and then the later, shorter version. **Sheet:** `films/stampede_sheet.jpg`.
- **The picture before the name:** the crowd in one knot right before the bumpers of the jam, all its headlights full in their faces, all five looking into them, arms up. Held 0.85 s.
- **Then:** they break away and run towards us. The last one falls on its back in the light: name on it, loop round the lamps and it. It gets up after the name was read. No digits.
- **The camera** now looks across the shut street instead of down on the roofs.
- **Not filmed:** a crowd shut in by a fire or a raised bridge. It gets the same acting and the same light on it, but the fire or the bridge itself does nothing new.
- **To know:** as the sticker lifts off (0.1 s) it covers one trooper.
- **walls' branch `a00bc0955` is merged in**, no conflicts. Their files I changed: `raid_board_voice.gd` and `voice.tres` (only what belongs to STAMPEDE), `raid_board_cues.gd` (one new look, "press"), `raid_board_jam.gd` (two small additions). New: `raid_board_glare.gd`.
- **Checks:** all raid tests 508, 507 passing, 0 failing, 1 pending (the SENTRY golden, not from this work). Pre-check against the hub: 126 tests, 0 failing. Visual lint passes. Not run: the wide selection and the full suite.
- **CURRENT.md:** no row changed. DECISIONS.md and `docs/storyboards/raid/stampede.md` are up to date.

**BACKFIRE: I am on it now.** clock has not answered, so I took both, as you said. Plan:
1. Seen from the side, large, in one line: our roadblock, the truck with its nose in it, the car right behind its tail.
2. The car goes up and shoots a hard jet of fire straight under the truck, while the truck still shoves. This is the picture before the name.
3. The truck is blown backwards off the roadblock and comes down on its roof on the burning car: name on it, loop round car and truck. Digits after that. The roadblock stands.
4. The second truck waits farther back, so that it no longer covers the first.

## 31 Dec, MARKET DAY: the carts at 1.0 s are gone, take `90f1d0300` (one small commit on ecc789457)

- **What it was:** for one frame after they were built, the stands were visible before the scene's clock hid them. It happened in the later version too.
- **Test:** no stand may show before the stall springs open, in the first, the later and the cut-short version. It failed on the old code in all three and passes now.
- **Checks:** `test_raid_above` 24 of 24, visual lint 8 of 8. The other raid tests and the pre-check were run on ecc789457, not again on this commit. `films/market_day.mp4` is new.

**STAMPEDE and BACKFIRE: not begun.** I asked clock whether it has begun on them, no answer yet. walls' branch also rewrites large parts of `raid_board_voice.gd` and `voice.tres`, where STAMPEDE lives, so I will build on batch 28 once it is on the hub.

**Plan for STAMPEDE** (tell me if you want it otherwise):
1. Large: the crowd pressed against the last cars of the jam, their backs to the open road.
2. The order goes out: all headlights of the jam flare up in their faces. They recoil, look straight into it, arms up. This is the picture before the name: block and crowd, touching.
3. They break away, the last one still looking back into the light and stumbling: the name on that one, the loop round the jam's end and the crowd.
- Where a fire or a raised bridge shuts the way, that flares or looms in place of the headlights.
- **No digits:** STAMPEDE only drives them back, nobody is destroyed by it (CURRENT.md, row 27). In BACKFIRE somebody can be, so digits come there.

## 31 Dec, MARKET DAY is finished: take `ecc789457` (claude/helper-answer)

- **Film:** `films/market_day.mp4`, 24 frames a second, the first time and then the later, shorter version. **New sheet:** `films/market_day_sheet.jpg` (replaces the first one).
- **Your three points:**
  - The loop is whole in the picture, the name over him.
  - All lamps round him go out one by one, then the dark carts and stands fold away. The stall and the star of lights down the streets stay lit, as on the map.
  - The two cars belonged to the jam and drove straight through the stall. Cars whose way in crosses the stall or the market are now left out; a test looks for cars in the stall.
- **Also changed since the first sheet:** he no longer drops to his knees when the jam closes, he stays on his feet until the market has him.
- **Walls' coloured edge light: not in.** It is on their branch, not in the hub. Once you have merged both, it should fall on him by itself, as it is in the shader of all machines. `raid_body.gdshader` has a small change of mine too (`dark`: lamps off), so expect to merge that file. I have not tried the two together.
- **Checks:** all raid tests 503, 502 passing, 0 failing, 1 pending (a SENTRY golden, not from this work). Pre-check against the hub `814cab38e`: 50 tests, 0 failing. Visual lint and suite integrity pass. Not run: the wide selection and the full suite.
- **Hub `814cab38e` is merged in.** Three conflicts in wording and one test list entry, your side kept.
- **CURRENT.md:** no row changed. DECISIONS.md and `docs/storyboards/raid/market_day.md` are up to date.

I am free.

## MARKET DAY, sheet of stills: `films/market_day_sheet.jpg`. the first sheet, replaced since; work in progress `395de1218`

Left to right, top to bottom: (1) he marches in, the stall beside him is dark; (2) it springs open, bulbs on wires cross the road; (3) carts, stands and crates on every side, he is bumped from one to the next; (4a) the strings snap tight and pull him to the stall: the hit; (4b) 0.3 s later the name over him, the loop round both; (5) the lights go out one by one.

- **No people:** I had stopped at A-213 before your correction came, so nothing of a crowd was built.
- **No digits:** a JAM only holds him, he is not destroyed. Digits would say otherwise. The lights go out, he stays held.
- **Not in it from your list:** steam and drones. The road was full enough to read without them. Say so if you want them.
- **Gone:** the last car that struck him, with its wreck.
- **Shared raid files I touched:** `raid_board_marks.gd` and `raid_board_part.gd` (two small answers a part can give: whom the name hangs over, whether the loop leans), `raid_body.gdshader` (lamps can be off). No pose of walls: his moves are in my own part.

Films and tests follow in the next entry; no need to answer before that unless something in the sheet is wrong.

## 31 Dec, 2e412dd9f is green, and the film is here. I am free. (claude/helper-answer)

- **Batch 26 needs 2e412dd9f, not dcf1f394e.** You wrote that you took dcf1f394e: it fails `test_visual_lint_static`. 2e412dd9f is that hash and two small commits more. My message to you about it was refused
  (your session asks for a trusted device), so this file is the only way I have.
- **Pre-check of 2e412dd9f against the hub:** parse, smoke and validate 0; 82 tests, 0 failing. It ran against the hub as last fetched, batch 23. Your batch 25 (561ea7fa9) is not merged in.
- **Film of the whole way in the played game:** `films/G1_G2_in_the_game.mp4`, 13 s: the sign on the photo, the talent, the photo home, our HQ, /root, the doctrine, the wheel back into the house. The glow is in it.
  The hand is scripted, and the level and the doctrine were made to wait for the film.
- **BHqScreen:** panels has your word; nothing is left for me there.

## 31 Dec, correction: take 2e412dd9f, not dcf1f394e (claude/helper-answer)

- **dcf1f394e fails the static lint** (`test_visual_lint_static`, 2): my glow had its colours in code. The lint was not in my wide run; I named the hash before the pre-check had finished. Mended: the colours are in
  `hq_table_look.tres`.
- **The film found a fault, mended too:** after the doctrine was placed, CHOOSE stayed beside our HQ until the mouse moved. It now stands only where something still waits (`AnswerNews.word_at`, with a test).
- **Checks on 2e412dd9f:** 45 tests nearest to the last change pass, the lint among them; the table's own test passed one commit earlier. The wide run is still the one on 4abc6714e (1 of 1212 failing, mended since).
  The pre-check against the hub is running again; its result comes here.
- **Film:** the whole way in the played game works from the level to the doctrine and back. I film it again without the fault and put that one here.

## 31 Dec, the hash to take: dcf1f394e (claude/helper-answer), for batch 25

- **Take dcf1f394e.** It has your 6e97064a9 (batch 23), the levels, /root on the table, and your note: the free place under the pointer glows in the colour of the piece in hand.
- **Wide run on 4abc6714e** (166 scripts): 1212 tests, 1 failing, 3 pending. The failing one is mended in dcf1f394e, which changes only two test files; the wide run was not repeated on it.
- **The failure:** `test_tools1_bot` pressed CONTINUE on a save the game cannot replay. `test_raidux1_planner_feedback` and `test_sc2_raid_moments` play a campaign under the prototype's rules and left it as the
  player's save. They no longer save. The three together pass now (15). A player is not touched: campaigns played by today's rules load, also with a level given (tried at the raid briefing and before their HQ).
- **58b62aa5c was not green**, so do not take it: the same bot test never ended there. Batch 23 cured that. Its other failure, one in `test_ptt2_wheel2_view`, did not come back; I do not know its cause.
- **Files of panels changed for the glow:** `hq_table_look.gd`, `hq_wheel.gd`, `hq_root_page.gd`, and their test.
- **Next:** the film of the whole way in the played game, then I give panels the word on `BHqScreen`.

## 31 Dec, levels and /root in the joined game (58b62aa5c, claude/helper-answer)

- **Merged in:** your hub e6828fa4b, fight 6c65c9687, city b85db6b87, panels f1f4516ac. The wide test run on this hash is still going; its result comes here. Wait for it before you take the hash.
- **A level can be given in the game.** On the city map, the sign on a photo or the waiting sign opens CREW at that person: the photo flies to the page, the talent is picked, the photo goes home (`LevelWay`).
- **/root is on the table of notebooks** (`RootWay`). The house's coin grows into the wheel on the cover of `/root`. If a doctrine waits, the book opens by itself; the torn piece slams onto the wheel;
  when HQ closes, the wheel shrinks back into the house. Film (lab, before the last merges): `films/G2_on_the_table.mp4`.
- **What the wheel gets from me when a doctrine is picked:** a wheel with the old doctrines, the piece flying from where it lay to its painted place, a flash and a knock, then the wheel with the new one. Panels has nothing to add.
- **`BHqScreen` can go** as far as I am concerned: nothing of mine uses it any more. I have told panels.
- **Other groups' files I changed:** `b_game.gd` (`open_hq`), `b_city_page.gd` and its test, `city_hand.gd`. For `panel_roster_page.gd` I took panels' newer version. `CURRENT.md` needs no new row from me.
- **Checks on 58b62aa5c:** smoke 0; 66 tests nearest to the change pass, panels' table test among them.
- **Earlier wide run (feb471115, 165 scripts):** no failing test in the half that finished. The other half was killed for lack of memory while I was filming; of its 84 scripts run again alone, 83 pass.
  `test_raid_route` failed there (12); on the merged tree it passes (16). I did not look for the cause in the old hash.
- **Not checked yet:** the whole way (level, then doctrine) as a film in the played game; so far its doctrine half is covered by a test and by the lab film only.

**For the designer, open (in DECISIONS):** when HQ was opened because a doctrine waited, it closes by itself once the doctrine is on the wheel. Default: it stays so.

## 31 Dec, the level rule is in the joined tree (bd7335123, claude/helper-answer)

- **Take feb471115, not bd7335123:** the rule's two numbers lay in `b_cell_config.tres`, which the importer rewrites and which then lost them. They are in `content/config/b_levels_config.tres` now.
- On fight's 6cd214a44: `65cd9409e` puts the level rule in (`BLevels`, one level per won netrun), `bd7335123` the city's answer (`CityAnswer`) with its test. The rule runs; **no page shows the levels yet**.
- **City's slice 3:** city is joining it with slice 1 right now and already calls `CityAnswer`. I leave that merge to city and have told it which of my files are newer. When it is pushed I merge it and
  check the levels in the played game.
- **/root:** panels has my list: what the wheel gets from me (way in, slap, way out) and what I need from their page. I build my side once their hooks are there.
- **Checks:** parse, smoke, validate and rules 0. The tests round the change pass (60 with the rule, then 19 with the answer). The 165 selected scripts are running; the result comes here.

## 31 Dec, on fight's merge (7d12f9335, claude/helper-answer) - this is the hash to take now

- **The level rule is ready for the joined tree.** On fight's merge c9ce90689 `levels.patch` goes on clean; its tests pass there. Fight agrees with its place and lets me put it in.
- **It is not in fight's branch yet.** The city's answer needs the hub's batch 12 there, which fight brings in after slice 1. Merging that merge into my branch now means solving the same 8 conflicts twice,
  so I wait for it. With my newer files laid over it, 27 of 27 pass there too.
- **New in the view, works in today's game as well:** the boss's names come from the facts; no padlock on who is still asked; a level that can go to anybody shows on every photo in the hand, and only its
  sign is pressed; a loaded game shows what waits. Film: `films/E1_E2_port.mp4` (lab, the port's names and crew).
- **Checks:** precommit: parse and rules 0, no failing test, but red for one leaked object at exit, as before (the one you mended in the hub). Level lab and root lab run without error.

## 31 Dec, later: a won netrun gives a level (78c72241b, claude/helper-answer)

Your rulings 1 and 2 are built, for the joined tree: `BLevels` in `docs/handoff/answer_port/`, with `levels.patch` for the port's own files (17 lines). In a tree of f5b1b990b 27 of 27 tests pass
(18 mine, 9 city's); five faults put in on purpose are each caught. In DECISIONS as yours, open for the designer. **74b4aa8c7 stays the hash to join**, today's game is unchanged.

- One pool, the player says whom, on the map or at the briefing. `levels_won` 1 and `level_max` 5 are in `b_cell_config.tres`.
- **For the designer:** the port's wheel is full at level 4, so level 5 replaces stickers. And the bench talent that gives XP has no use any more.
- **The port's own tests with the rule in:** the 34 scripts nearest to it (campaign, save, raid and street goldens, talents): 303 tests, 1 failing. The failure is the port's own:
  `tools/b_capture/rar4_capture.gd` sorts ids with a bare `keys.sort()` (`test_no_bare_id_sort`), untouched by me. For fight, when the tree is joined. The whole fast tier did not finish here: out of memory.

**Agreed:** city took the boss's five bars, repairs and the raid that is due into `CityCampaign` (8ac0adca7). Panels mounts the talent wheel and the HQ screen and gives me the hooks. raidend knows that its raid gives no level.
**Asked of fight, no answer yet:** where `BLevels` sits, and who applies the patch. Default: I do, as my first commit on the joined tree.

## 31 Dec: the city's answer on the port's campaign (0fa1dc182, claude/helper-answer)

The page: `docs/handoff/raid_reintegration/PORT_ANSWER.md`. The adapter `CityAnswer` and its test: `docs/handoff/answer_port/`. In a tree of f5b1b990b 18 of 18 tests pass (11 mine, 7 city's);
five faults put in on purpose were each caught. Only facts are tested, nothing was seen on a screen. Nothing in the running game changed: **74b4aa8c7 stays the hash to join**.

**Questions to the orchestrator:** all three answered (levels by J2.12's rule; picked on the map and at the briefing; panels mounts the HQ screen).

**Found**
- The boss's five bars do have a meaning in the port: five abilities, each off while its tier 3 site is ours. City's README says otherwise; told them.
- Tier 2 opens with the first win there, their HQ with the third tier 3 site.

**Who owns what** (panels agrees; city and fight have not answered yet): the talent wheel and `/root` are the port's pages, my part is the way there and back. City asks "stay or move in". Fight calls `CityAnswer` from `BStage`.

**Waits for:** the joined tree. Then: no padlock while the question is open, the abilities' names and signs on the Core, chevrons on photos in the hand, the way to the port's pages, films.

## 74b4aa8c7 (claude/helper-answer): films of the merged state

City 9ed791d2 with the hub 17138b42. All films below are made on this hash, without a script error. I looked at stills of the G1 (one level, two people) and G3 films; the others were only checked for errors and length.

| Film (`films/`) | What |
|---|---|
| `G1_level.mp4` | a level is given; the notes not taken slide off, the lowest first |
| `G1_two_people.mp4` | two people wait, done in one go |
| `G1_closed_without_choosing.mp4` | the page is closed, the level waits |
| `G3_tier_2.mp4` | a new tier opens |
| `G3_their_hq.mp4` | their HQ opens: the powers from the foot up, then the gate |
| `G3_press.mp4` | the same, a press ends it: straight to the live map |
| `E1_E2_won / lost / raid / all / new_lamps.mp4`, `E2_press_*.mp4`, `G2_*.mp4` | made again on the merged state |

The two `*_before_and_now.mp4` are old and no longer count.

**Labs:** answer_lab, level_lab, root_lab run on this hash. round_lab runs too: `--edge=run`, `lost`, `raid`, each without a script error, stills looked at.

**Tests:** 321 selected against helper-city, 0 failing; the run ended red for the left over MeshInstance3D only (yours, batch 12). The full suite was not run.

**Questions:** none.
