# Group: combos and powers
Eleven names, eleven pictures:

| Combo | What only this one has |
|---|---|
| CRUSH | shadow on a crowd, flat, digits |
| ROADBLOCK FOR GOOD | wall across the road, new red route |
| WIPEOUT | somersault over foam |
| SPILL | slides on its side, black skid, gets up |
| BACKFIRE | truck thrown back, roadblock stands |
| STAMPEDE | packed crowd runs off a block |
| BOOMERANG | the sticker flies round and draws the loop |
| BLIND PANIC | torches whirl in the black |
| MUTINY | the star left alone, small loop |
| BUSY HANDS | blue-white spark along a cable |
| MARKET DAY | strings of bulbs, a star of streets |

## Rhythm
Plain bot, 48 raids, named combos a raid:

| | Raid 1 | 2 | 3 | Last |
|---|---|---|---|---|
| ROADBLOCK FOR GOOD | 0.1 | 1.3 | 1.0 | 1.1 |
| CRUSH | 0 | 0.6 | 0.6 | 0.4 |
| WIPEOUT | 0.1 | 0.5 | 0.4 | 0.1 |
| All others | 0.1 | 0.3 | 0.3 | 0.1 |

BACKFIRE, SPILL, MARKET DAY, MUTINY: never. About two names, 7 s a raid. Three lengths: first in a campaign (4.6-6.1 s), later (3.0-4.6), **again in the same raid: on the map, 1.2 s, name and loop only**.

## Shared pieces
1. FLASHOVER's cues (`raid_board_cues.gd`) with new facts: landed, turned, cable.
2. Framing by cause AND victim; a drop lands at the victims' end.
3. Doomed units act until their cue.
4. Orders as a front: signs turn one by one.
5. Torch cones; street fronts (fire, bulbs, spark).
6. Drop shadow, two sizes.
7. `site_beat`: marker or beacon first.
8. Exit: peel, wipe, out 0.55 s, STEP full.

## Conflicts
- One drop, two names: CRUSH close, ROADBLOCK FOR GOOD on the map. MUTINY before BLIND PANIC (today's list order is wrong).
- BACKFIRE wins over "roadblock breaks".
- **A combo wins over a roadblock breaking elsewhere in the same step** (today BOOMERANG is pinned on the wrong truck).
- BOOMERANG alone: loop before name.
- HARBOR waits for `turn_end`. SPILL waits for the barrier's slap.
- GUNNER's drive belongs to group 2's `works` / `roadblock`.
- Fire touches a unit only in FLASHOVER and BACKFIRE.

## Rule questions (default)
1. Same combo twice in a raid: short, on the map (yes).
2. MARKET DAY's far corners: cars and foam shown thin, street passable (yes).
3. BUSY HANDS: saved trap ready at once (yes).
4. GUNNER's move is the one beyond the ordinary (yes).

## Build order
1. Export `thrown`, `along`, `boat`, `by`; name priority; map length.
2. Drop and shadow: ROADBLOCK FOR GOOD, CRUSH, FREIGHT YARD.
3. WIPEOUT, then SPILL (same bike).
4. Orders front: STAMPEDE, BOOMERANG; cones: BLIND PANIC, MUTINY.
5. FIXER, GUNNER, other sites.
6. BACKFIRE, BUSY HANDS.
7. Stall: MARKET, MARKET DAY.
