# World: reports (newest first)

## 31 Dec 2026: finished hash `951ed1cb`

`claude/helper-world` 951ed1cb = 3c58cb7b + `claude/helper-city` cf7afb49 + the two points below. Its message still says WIP because I pushed it while the checks ran; it is finished.

**1. Half height, together with city's `their_life`** (`films/world_half_height.jpg`; rows: down before, down after, up before, up after)
- The dark patch is gone, down and up.
- city's fix and mine lit the same panes, mine partly in warm light. city's rule is that all that is warm is ours, so my line is out and its cold colours stay.
- I kept my share of lit windows: about 26 % on a near house, 40 % on a high one, a little more in lively quarters (city had 17 % and 29 %). For city to know: `world_house.gdshaderinc`.

**2. Signs together with THE BLOOM** (`films/world_signs_bloom.jpg`; sites 1, 7, 11; left without, right with 3.4 layers)
- Every sign stays readable, and the three open rooms stay clear.
- FOUND: on a side wall the veins were straight stripes (site 7, the PAWN house). They now turn the corner and die away in the depth.
- For rooms to know: `wb_wall` in `world_bloom.gdshaderinc` has a new last argument, `deep`, 0.0 on a front.

**Checks**
- Parse, smoke, validate, rules: pass. 1929 tests, 0 failing, 94 pending. Full suite not run.
- The run still ends RED: 6 objects are left at the exit of one shard. The same scripts leave the same 6 on the hub (75797be5) without my work. No script leaves them alone; I do not know which combination does.
- `whole_loop` ran from the city to its end with point 1. Point 2 came after it and was looked at in stills only.

**Not mine, needs an owner**
- `test_art11_campaign_end.gd`, `test_the_run_ends_verdicts_are_stickers`, FAILS when run alone, on the hub too (3 of 3 here, 1 of 1 there). It passes in the shard. It waits two frames, but `_show_end` first waits for the street to be built. It should wait until `run_end` is there. I did not touch it (runend's).
- The leak of `trails` I reported before did not show up in this run.

**CURRENT.md:** no row changed. **Questions:** none. No open order.
