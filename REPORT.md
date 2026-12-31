# Acting in the raid's close shots: F, G, H, I, K

Branch `claude/helper-firstnight` at 04a72e045 (from the clock branch 3675084d, with walls c1129bfd and hub batch 20 joined).

- `films/combos/names.jpg`: all five at the name; one still each beside it (`*_name.jpg`)
- `films/combos/five_combos_old_new.mp4`: before | now
- `films/combos/five_combos_first.mp4`, `five_combos_later.mp4`: the first time, and every time after

| | what happens now | name, first (before) | close shot ends (before) |
|---|---|---|---|
| I MUTINY | a trooper shoots at its own commander, muzzle and tracer light both, the commander rears back | 2.25 s (2.92) | 4.17 s (6.17) |
| G BOOMERANG | they skid into the foam inside one lit line; sticker and "12" badges away until the camera leaves | 2.00 s (2.67) | 3.92 s (4.83) |
| H BLIND PANIC | torches whirl, two collide in a shower of sparks, one shoots into the air; one loop round all | 1.83 s (2.50) | 3.58 s (4.67) |
| F STAMPEDE | closer; bent forward and jostling; dust, litter and light burst from the corner as they break loose | 2.17 s (2.33) | 4.17 s (4.33) |
| K MARKET DAY | the stall lights the street; push in; one last car slams in, the trooper is knocked back | 2.92 s (3.00) | 4.83 s (4.83) |

## Not as asked, or open
- F: the camera is closer, not lower. Its pitch is one number for the whole board (`low_pitch`).
- G: the line is a closed loop round the street, not an open arc. In a raid where it would leave the picture it is kept inside.
- H: a false-orders sticker still lies at the lower right, partly under STEP.
- F: the roofs left and right still fill much of the picture and are dull.
- No blind critic has scored these yet.

## Checks
- Schema smoke, content validation, parse check: pass.
- Tests selected against the hub (batch 20): 1226 tests, 1 failing, 37 pending. The failing one is `test_no_bare_id_sort`: `tools/transition_lab/world_cost.gd` uses `took.sort()`. That file is the same in the hub; it was not touched here.
- The boomerang test was changed on purpose: it now wants sticker and badges away while the shot is on. Three tests are new.
- `test_no_spot_flashes_more_than_three_times_a_second` passes; it counts the torches only. `flash_limit.py` was not run on these films.
- Schema: `shot_color` in `RaidBoardLookData`. No row of docs/CURRENT.md changes.

