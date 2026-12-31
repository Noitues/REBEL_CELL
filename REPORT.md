# Reports of the raid-clock helper, newest first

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
