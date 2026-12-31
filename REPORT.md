# Raid close shots F, G, H, I, K: second round

Branch `claude/helper-firstnight` at 0d4068160. It holds clock d4ffa6dc and the hub up to 61e6c9cd4.

- `films/combos/names.jpg`: all five at the name; one still each beside it (`*_name.jpg`)
- `films/combos/five_combos_old_new.mp4`: before the first round | now
- `films/combos/five_combos_first.mp4`, `five_combos_later.mp4`: the first time, and every time after

## What was asked
1. Symbols: those of turned machines glow now, a bright rim round lit red, inside the dimming too.
2. BOOMERANG: one loop drawn by hand, tilted, uneven, its ends cross.
3. The violet stickers are away during BLIND PANIC and MUTINY, and back after it.
4. MARKET DAY: no bulb hangs before the trooper. The taxi is spun round and tipped, its bonnet stands up, glass flies. The bonnet is small in the picture (see the still).
5. STEP: nothing done, as you said.
6. `flash_limit.py`, share of the worst window; the limit is 25 %. All pass.

| | first: light | first: red | later: light | later: red |
|---|---|---|---|---|
| STAMPEDE | 3.4 % | 0.1 % | 3.8 % | 0.0 % |
| BOOMERANG | 1.2 % | 0.0 % | 1.0 % | 0.0 % |
| BLIND PANIC | 1.4 % | 0.0 % | 1.6 % | 0.0 % |
| MUTINY | 4.6 % | 0.5 % | 3.5 % | 0.2 % |
| MARKET DAY | 3.6 % | 0.0 % | 0.4 % | 0.0 % |

STAMPEDE keeps clock's camera from the side; bent bodies, dust and burst are in it. Times at the name and at the end are those of the first round.

## Found on the way
- With the hub joined, `test_no_spot_flashes_more_than_three_times_a_second` failed in BLIND PANIC: 4 flashes at one spot. Mended in the shot, the test is as it was: the glance before the whirl is 28 degrees instead of 65, and torches swing into the whirl instead of jumping. It is now at 3, which is the limit, not under it.

## Checks
- Parse check, schema smoke, content validation: pass.
- Tests selected against the hub, on 98bb14d33: 96 scripts, all ran, 2 with a failure. One was the flash test above. After mending it: voice, above, walls, no_bare_id_sort and suite_integrity, 78 tests, 0 failing. The other 91 scripts were not run again after that change.
- Still failing, not from here: `test_art1_material_kit`. The hub's `shaders/kit/lock_drain.gdshader` is not in the kit register and does not include rc_common.
- One of two shards was killed for memory (8.4 GB) at `test_city_lint_sweep`; its 48 scripts then ran one by one.

## For joining
- helper-raid-hold 3f5423b11 conflicts with this branch in `raid_board_view.gd`, `raid_car.gdshader` and `test_raid_above.gd`. Not resolved here.
- No row of docs/CURRENT.md has to change. No blind critic has scored this round.
