# Raid Mock P: Class Installations (round 5: no predictions of our side, a corp clock, one offer per class)

Open `index.html` in a browser (no server). Check: `node check.js` (exit 0 = pass). Balance: `node bal.js [deals=24] [--only random|greedy|counter|smart] [--smart N] [--power] [--power-only] [--variants picks,nopicks,stack,spread,...] [--smart-power N] [--cells RIVER/LOCKDOWN,...] [--lapse P] [--stack-tip N] [--lev KEY=VALUE ...]` (deal counts are per cell: 3 layouts x 4 commanders = 12 cells; random and greedy take seconds, smart about 2 minutes at 6 per cell). All tuning numbers are `LEVERS` at the top of `class_sim.js`.

Play in 5 lines: 1) pick a map and a corp commander, put the 8 installations on rooftops (the drawn corp routes show where they will walk; HACKERs and SAPPERs can be aimed); 2) Start; 3) at each pause take one of the 4 upgrade offers (one per class), move any installations anywhere (free), press Run; 4) watch the race: the burn bar must finish before any corp unit reaches the site; 5) after the raid draft cards for the next one.

## Round 5 (what changed from round 4)
1. **No predictions of our side.** The projected-finish mark and text are gone, and so is anything that shows what an upgrade does to the result. The burn bar shows the evidence burned, the current burn rate (the clock alone and what upgrades add right now) and the wave marks. Offers and upgrades show stats only, e.g. "THERMITE U: +0.02 burn per standing wall per tick". The barricade "N ticks to break" text is gone everywhere (the HP bar stays).
2. **The corp side of the race (a distance, no clock).** The live unit with the fewest streets left to the site is outlined (LEAD) on the map, and every live unit carries a "N streets to site" tag. No arrival tick is shown or exposed for either side.
3. **Four offers per pause, one per class** (GUNNER, SAPPER, HACKER, FIXER), each a random family from that operative's deck at a random rarity; the layout and the commander are mixed into the seed. The reroll stays (once per raid) and redraws all four. Keys 1 to 4 pick.
4. **Stacking is steep.** The same family picked again on one class: effective strength = the picks' average strength x `STACK_CURVE` (x1 / x2.5 / x4.5 for 1 / 2 / 3 picks), capped at `STR_MAX` (14). The stat tables are linear in strength (the slow and reflect tables saturate). Picking the same family twice beats spreading. Combos are `COMBO_X` (2) times stronger than round 4.
5. **A corp power curve per layout** (fixed, never reads the build): per wave `n` (units), `will` (multiplier) and `speed` (multiplier) in `LAYOUTS`, later squads clearly stronger.
6. **The climax.** `FIRST_ARRIVAL_MIN` (2): no unit reaches the site before the second pause (far entries only early; a unit that gets near waits one street short of the site). The last squad is a **FINAL PUSH** from near entries (marked on the map and the timeline), timed so that its unhindered arrival is a few ticks before the no-upgrade burn finish (`LAYOUTS.*.slack`, `NEAR_POOL`).
7. **Aimed spoof.** A HACKER aims its spoof at a street round its zone (select the HACKER, click a street, or the chips; click again or "no aim" to clear). A unit that reaches either end of that street while it is walking toward the site is sent down the aimed branch (once per unit and junction, at most `SPOOF_MAX` ticks of detour); the drawn routes redraw. There is no automatic spoof any more. Moving the HACKER clears its aim.
8. **Fixes.** DECOY's false route starts from a marked entry. The log gives numbers for every burn gain (SMOKE, WIPE, DRAIN, MEND, THERMITE, SCORCH: the first gain of each source per pause, and a "BURN this wave" summary) and says where a spoof sent a unit. FIXER has a small base slow (`FIX_SLOW`, 0.8 of the speed on its streets). The legend explains PATROL / SCOUT / BREACHER.

## Round 4 (still true)
1. **One win.** The raid is won when the burn of all the evidence finishes before any corp unit reaches the site. The first arrival before that is the loss (the unburned evidence comes off integrity). A unit whose will reaches 0 BREAKS and walks back out: breaking units is delay, not a win. If every unit is out the raid runs on until the burn finishes.
2. **The burn lands in the last wave.** With no upgrades, no FIXER scrub and no bonus rooftops, the burn finishes at the last wave's tick + `SCRUB_LAND` (0.5) x the average gap between waves, derived per layout: RIVER 45 ticks (waves 0..40, gap 10), GRID 38.5 (waves 0..33, gap 11), PLAZA 30 (waves 0..24, gap 12).
3. **Every class can speed the burn.** SMOKE (GUNNER: per pinned unit on its streets, `BURN_PIN`), THERMITE (SAPPER: per standing barricade, `BURN_WALL`), WIPE (HACKER: per jammed unit, `BURN_JAM`), SCORCH (FIXER: its quiet-street scrub x (1 + `SCORCH_X` x strength)), DRAIN (FIXER: stall dealt in its zone, `DRAIN_EV`). MEND is the FIXER's base quiet scrub plus its base slow. An upgrade either buys time or shortens the clock.
4. **Power table** in `bal.js` (`node bal.js 24 --power`): see Balance below.

## Everything from rounds 1 to 3 stays
Free placement (setup and every pause, as often as you like; Undo), one corp commander per raid (LOCKDOWN, DECOY, OVERWATCH, SIEGE), three maps (RIVER 5 waves, GRID 4, PLAZA 3), bonus rooftops (AMP: +20% will drained; OVERCLOCK: cooldowns 20% shorter, a FIXER there scrubs 20% faster), the drawn corp routes with no ETA and no outcome, unit will bars (stall ticks drain it, x2 from the class that beats its type, x0.5 from the class it resists, at 0 the unit BREAKS and walks out), drawn hits with gold x2 and grey x0.5, status badges, the counter hover, combos on shared streets, the roguelike pick (1 of 4 each pause, one reroll per raid, stacks to 3), the draft after the raid, the per-class "Last run" report (now also "burned N evidence").

## The classes (fixed jobs, always on before any upgrade)
GUNNER pins the most advanced unit on its streets (short stop, cooldown). SAPPER keeps one barricade up on a street it covers (click another street round it to aim it; units stop until they break it). HACKER jams one unit for a long stop, or spoofs units at an aimed junction onto the aimed branch. FIXER slows units on its streets a little, scrubs evidence while no unit is in its zone and repairs barricades nobody is breaking. Counter cycle on the corp units: each class beats one unit type x2 and is weak x0.5 against another (hover a unit or an installation).

## How to win (tips; the greedy bot plays by these)
1. The win is the burn. Delay buys time, burn upgrades shorten the clock: against RIVER the corp must be held for about 45 ticks, but every burn family you stack takes ticks off that.
2. Barricade the choke: put each SAPPER beside the street the most drawn routes share and wall it. A wall that stands also feeds THERMITE.
3. Gunners go on the streets those routes share (and on the barricades): a unit held at a wall is pinned there, and SMOKE burns for it.
4. Hackers go at junctions where routes split or meet, so a spoof has a branch to use; a jammed unit feeds WIPE.
5. Fixers go near the site: they scrub while the street is quiet (SCORCH multiplies it) and mend the last walls.
6. At each pause move every installation no route passes onto the streets the next squad's drawn route uses (moves are free).
7. Take a burn family of a class you have installations for; otherwise the offer that completes a combo; otherwise the strongest.
8. Put a GUNNER or HACKER on a bonus rooftop near the shared streets (AMP for drain, OVERCLOCK for faster cooldowns).
9. By commander:
   - **LOCKDOWN:** the locked class is shown a pause ahead: do not spend the pick on it, and keep two classes covering the choke so one lock never opens it. A built FIREWALL shields all.
   - **DECOY:** there is always one more drawn route than squad entries. Wall the streets the routes SHARE; the false one is crossed out once the wave is in.
   - **OVERWATCH:** the square is shown for this pause and the next: do not drain inside it (half value); wall just outside it.
   - **SIEGE:** walls fall twice as fast: build two walls on the same route, REFLECT / VIRUS upgrades on the SAPPER class, and pin units at the wall with GUNNERs.

## Playing from node
`node_api.js` is the API a critic plays through (no DOM, deterministic: the same options and moves give the same raid). Critics play only through it.
```js
const { Game } = require('./node_api.js');
const g = new Game({ seed: 3, layout: 'RIVER', commander: 'SIEGE' });  // layout RIVER|GRID|PLAZA, commander LOCKDOWN|DECOY|OVERWATCH|SIEGE (both optional, seeded default)
g.state();     // everything the screen shows, as plain JSON (see below)
g.map();       // static map: nodes, streets, rooftop blocks (id, row, col, streets round it, valid), site, entry pool
g.legal();     // the legal moves now (grouped: one entry per kind / installation, with the blocks or streets allowed)
g.apply({ type: 'place', cls: 'SAPPER', block: 14 });   // -> { ok, error, events (new log lines), state }; an illegal move changes nothing
g.history();   // the move list so far; Game.replay(opts, moves) rebuilds the same raid
```
Moves (`Game.help()` prints them): `layout {name}` and `commander {name}` (setup), `place {cls, block}` and `unplace {block}` (setup), `move {inst, block}` (setup and every pause, free, any number), `aim {inst, seg}` (a SAPPER aims its barricade at a street round its rooftop), `spoof {inst, seg|null}` (a HACKER aims its spoof at a street round its rooftop: units that reach that junction on their way to the site take that branch; null clears the aim), `undo`, `start` (setup, needs every installation placed), `pick {offer}` (one of the 4 offers; a pick is taken each pause), `reroll` (once per raid), `skip` (only when no offer can be taken), `run` (leave the pause and run to the next pause or the end; needs the pick first). A raid is: place the 8 installations, `start`, then at each pause `pick`, any `move`s, `run`, until `state().phase === 'done'`.

`state()` fields: `phase` (setup, plan, done), `tick`, `layout`, `waves`, `pause`; `burn` {evidence, progress, burned, ratePerTick, projectedFinish (the race: the burn clock only), waveTicks, lastWave, noUpgradeFinish}; `commander` {name, rule, now, offlineClass, overwatchSquare, next... one pause ahead}; `installations` [{id, cls, block, bonus, offline, zone, walls, cooldowns}]; `benchLeft`; `upgrades` per class [{family, rarity, strength, picks}]; `combosLive`; `barricades` [{street, hp, max}]; `units` [{id, streetsToSite, isLead, speed, squad, kind, corpType, weakTo, resists, node, street, progress, will, willMax, status}]; `routes` [{squad, nodes, crossedOut}] (the drawn grease-pen routes: a DECOY false route looks like a real one until its wave spawns, then `crossedOut`); `offers` [{id, family, rarity, strength, stat, statIfStacked, strengthIfStacked, forClass, takeable, burnFamily, blurb}]; `rerollsLeft`; `bonusRooftops`; `briefing` (unit types per squad and what beats them); `corpWillLeft`; `entriesNextSquad`; `result` {kind: 'burn' | 'arrive' (win, tick, lost)}; `log` (last 30 lines).

## Balance (`node bal.js 24 --power`, 24 deals per cell, 12 cells)
Main table (`node bal.js 24`; smart at 24 deals per cell, about 3 minutes): random 10% (28/288), greedy 47% (136/288), smart 94% (271/288). Greedy is screen-only (it cannot tell which DECOY route is false) and takes a burn family of a class it has installations of before a plain upgrade.

| cell | random | greedy | smart |
|---|---|---|---|
| RIVER/LOCKDOWN | 0% | 38% | 83% |
| RIVER/DECOY | 8% | 33% | 96% |
| RIVER/OVERWATCH | 8% | 54% | 100% |
| RIVER/SIEGE | 8% | 42% | 100% |
| GRID/LOCKDOWN | 13% | 46% | 96% |
| GRID/DECOY | 17% | 50% | 100% |
| GRID/OVERWATCH | 17% | 58% | 100% |
| GRID/SIEGE | 17% | 58% | 96% |
| PLAZA/LOCKDOWN | 4% | 38% | 79% |
| PLAZA/DECOY | 8% | 42% | 92% |
| PLAZA/OVERWATCH | 8% | 54% | 96% |
| PLAZA/SIEGE | 8% | 54% | 92% |

Power table (`node bal.js 24 --power-only --smart-power 6`: greedy 24 deals per cell, smart 6 per cell, so smart is noisier; median burn tick = the tick the burn finishes, or for a lost raid the tick it would have finished at the rate it had; last waves are RIVER 40, GRID 33, PLAZA 24):

| variant | greedy | smart | median burn tick greedy (R / G / P) | smart (R / G / P) |
|---|---|---|---|---|
| picks (levels 2, combos, bonus rooftops, starter decks) | 47% | 90% | 36 / 33 / 27 | 36 / 32 / 26 |
| starting installations only (no picks) | 19% | 65% | 42 / 36 / 29 | 42 / 36 / 29 |
| picks without combos | 47% | 90% | 36 / 33 / 27 | 36 / 32 / 26 |
| bonus rooftops off | 47% | 92% | 36 / 33 / 27 | 36 / 33 / 25.5 |
| operative levels all 1 (4 installations) | 12% | 56% | 39 / 35 / 29 | 40 / 36 / 29.5 |
| operative levels all 2 (8 installations) | 47% | 90% | 36 / 33 / 27 | 36 / 32 / 26 |
| operative levels all 3 (12 installations) | 70% | 97% | 32 / 30.5 / 25.5 | 35.5 / 32 / 26.5 |
| starter decks (8 cards per operative) | 47% | 90% | 36 / 33 / 27 | 36 / 32 / 26 |
| full decks (12 cards per operative) | 48% | 90% | 36 / 33 / 27 | 36 / 36 / 29 |

Reading it: levels are the biggest layer (12% / 47% / 70% greedy for 4 / 8 / 12 installations); picks add 28 points for greedy (19% to 47%) and 25 for smart; with no picks the burn lands around the last wave (RIVER 42 vs 40) and with picks it lands before it (RIVER 36). Combos, bonus rooftops and the full 12-card decks add almost nothing for greedy (it rarely builds a combo, 0.18 a raid); the full deck's extra cards are mostly plain upgrades.

Levers: `SCRUB_LAND` 0.5 (the burn's last-wave landing, derived per layout via `scrubNOf`; `SCRUB_N` > 0 overrides it for tests only), `BURN_PIN` / `BURN_WALL` / `BURN_JAM` (per strength), `SCORCH_X`, `FIX_SCRUB`, `DRAIN_EV`, `WILL_UNIT`, `RATE`, `LAYOUTS` (wave times, squad sizes, unit will multiplier), `CMD_WILL`, `LOCK_FIRST`, `BONUS_AMP`, `BONUS_SPEED`, `BONUS_N`, `SIEGE_X`, `OW_HALF`, `OW_SIZE`.
