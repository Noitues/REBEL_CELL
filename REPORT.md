# Reports of the raid-clock helper, newest first

## 2026-12-31, third: the critics' round (BACKFIRE, BUSY HANDS, STAMPEDE)

**Finished hash: `3eb1cceb`** on `claude/helper-raid-clock` (hub 10a6d450, batch 14, merged). Films: `films/package7` and `films/round2`; stills for a new blind reading: `films/round2/still_*.jpg`.

1. **BACKFIRE.** The still the critics saw (critics_O) is the old general scene, from before my part was joined: three trucks parked on the car, no flames. In the joined scene the flames stand high under and between the two trucks at the peak (`still_backfire_peak`). These are still my own flames. I take hold's fire when it is in the hub. Please note: my class is already called `RaidBoardFlames`, in `raid_board_flames.gd`; if hold's has the same name and file, that merge will conflict.
   **The white chequer** was no rendering fault but a rule in `raid_body.gdshader`: the blocks about to come off a machine were painted solid white. Mended for every machine that breaks up, CRUSH and WIPEOUT too: those blocks now carry a white 0 or 1 on dark, so the body turns into digits before the digits fly (`still_backfire_break_up`). I have looked at it in BACKFIRE and BUSY HANDS only, not in CRUSH or WIPEOUT.
2. **BUSY HANDS.** The bolt leaps off the road into the scout's body and runs down from there into the road; the scout is thrown up stiff, flashes and is covered in digits before it breaks. The sticker is drawn at 0.55 of its size during the event. 3.8 s first, 2.9 later, as before.
3. **STAMPEDE.** Before the order they face the jam and shove at it in waves. Then they turn and really run: bent forward, long strides, 69 m/s instead of 52. The camera no longer runs along with them, which had made the run look like standing still: it holds the jam and the crowd in one picture to the end. 4.3 s first, 3.25 later. No old film beside the new one.

**Hooks, own commit "raid units: ..."** (figures, poses, shader; please check): `runs` and `presses` in a part's `stands()`; `run` in RaidBoardPoses; `rb_digit` in raid_board.gdshaderinc. The voice part now answers `looks("maker")` for STAMPEDE.

**Checks on the merged tree:** parse check and import clean; wide run 247 tests, 0 failing, 3 pending, PASSED, no ERROR lines. test_raid_voice.gd 22/22 (two new: the jam and the run in one picture; the running stride), test_raid_blast.gd 17/17 before the merge and in the wide run. No full suite run.

**What I would still doubt in STAMPEDE:** the jam's cars are dark, so a stranger may not see at once that they are what shuts the way. Brighter tail lights would help, but the jam is hold's.

**Questions:** none. Next for me: hold's fire in BACKFIRE when it is there, or your notes.

## 2026-12-31, second: your two notes on package 7 are done

**Finished hash: `5ea697c3`** on `claude/helper-raid-clock` (hub ad1831c2 merged, which has no batch 12 yet, so the three parts are not in the view's list there; I filmed them with `--parts`).

1. **BACKFIRE:** the pencil's loop lies round the burning wreck and the place where the trucks broke up; the name stands above it. The roadblock stands free at the edge. Same length: 4.1 s first, 3.25 later. Films: `backfire_first_8_old_new`, `backfire_later_8`.
2. **BUSY HANDS:** the scout stands in the middle of the trap. The JAM sticker there is drawn at 0.7 of its size while the event is on, and at full size again after it. The scout is held stiff in the arc for 0.36 s (before: 0.14), so it is seen before the digits. 3.8 s first, 2.9 later (0.2 longer each). With the way back, later is 3.5 s, 0.2 over the board. Films: `busy_hands_first_5_old_new`, `busy_hands_later_5`.

The films "again" and "map" are the earlier ones: neither change is made on the map. "Old" in the old/new films is still the state before package 7.

**Checks on the merged tree:** parse check and import clean; wide run 322 tests, 0 failing, 3 pending, PASSED, no ERROR lines (the leak at exit is gone with your batch). test_raid_blast.gd 17/17; two of its checks follow the new behaviour: the loop holds the place where the trucks broke up (before: the roadblock), and the healed sticker is the small one until the event ends. No full suite run.

**Question: which combo is next?** I built none, because none is left in the list. The rules have 12 named combos (`name_order`). Ten have a scene: MUTINY, BLIND PANIC, CRUSH, BACKFIRE, FLASHOVER, SPILL, WIPEOUT, STAMPEDE, BOOMERANG, BUSY HANDS. The other two are MARKET DAY (walls) and ROADBLOCK FOR GOOD (hold). All other combos work silently by the rules, and by your ruling only named ones dive.
- My proposal: **HIJACK** (FALSE ORDERS on a truck stuck in foam: it drives back, rams its own people and parks as our roadblock). It is the strongest story among the silent ones. It would need your ruling that it gets a name, and a recording: no fixture has one.
- Or take me for FLASHOVER's next round (7.3 of 10 in CURRENT.md), or anything else.
I wait for your answer.

## 2026-12-31: raid package 7 finished

**Finished hash: `5c1728a4`** on `claude/helper-raid-clock` (hub 45d1446d merged). Films: `films/package7`.
Parts to join: RaidBoardBusy, RaidBoardBackfire, RaidBoardSpill.

Seconds of the event, first / later / again / map; the camera's way back (about 0.55 s) comes on top.

| Event | Fixture, step | Seconds |
|---|---|---|
| WIPEOUT | first, 32 -> 33 | 3.8 / 3.5 / again and map not measured anew |
| WIPEOUT, two bikes | wipeout, 7 -> 8 | 3.4 first |
| BUSY HANDS | busy, 4 -> 5 | 3.6 / 2.7 / 1.25 / 0.63 |
| BACKFIRE | backfire, 7 -> 8 | 4.1 / 3.25 / 1.25 / 0.63 |
| SPILL | spill, 7 -> 8 | 3.5 / 2.6 / 1.25 / 0.63 |

`busy_hands_again_5` and `busy_hands_map_5` are from before the scout's last change of place, which shows only up close.

**Hooks (commit 9d7edeed), to check:** `RaidBoardPart.met(unit)`, used in `marks.since()`; `view._go_close` keeps a name that is still to come when the event is already on the board.

**Checks:** parse check and import clean; test_raid_blast.gd 17/17. Wide run: 321 tests, 0 failing, 3 pending, but FAILED by "1 resources still in use at exit" in shard 3. With raid_board_blast.gd of 023fe33a (batch 11), test_raid_blast.gd ends without that error; the wide run was not repeated with it. No full suite run.

**Different from the boards:** BACKFIRE: the second truck waits behind the car and breaks as the first lands on it; others stand farther up the street; no smoke column, scorch or landing dust. SPILL: the troopers behind are outside the picture; no red brake flash.

**Questions:** none. Waiting for the notes on the films.
