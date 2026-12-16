# Raid Mock P: Class Installations (round 6: build axes, morale, signs, priced pieces)

Browser page `index.html` (open it directly; no server). Rules: `class_sim.js` (deterministic UMD sim, every number in
`LEVERS` at the top). Node play: `node_api.js`. Bots and the balance bench: `bal.js`. Hidden prices: `price.js`.
Checks: `node check.js` (exit 0 = pass). Spec: `docs/design/raid_breach/MOCKS.md` "Mock P round 6"; rulings:
`docs/design/raid_breach/BUILD_DIMENSIONS.md`.

## How to play (5 lines)
1. Setup: pick a class chip, click rooftops to place the installations; click a SAPPER then a street to aim its barricade.
2. Click a HACKER: its reachable junctions are ringed; click one, then a street there, to put up a false sign.
3. Start. At every pause take 1 of 4 offers (one per class, keys 1 to 4), move installations, aim, re-sign: all free.
4. Run (Space). Win = the burn of all the evidence finishes before any corp unit reaches the site.
5. Read the map: morale rings, ROUTED units walking back, sign arrows, "N streets, M long" tags, the 75% mark on the burn bar.

## Round 6: what changed
- Six build axes, all live at once: MISDIRECT (longer road: signs, hidden barricades), SLOW, BLOCK, STOP, BREAK (morale
  damage until a rout), BURN; SUPPORT families multiply the others. Six archetypes: Labyrinth (SIGNAL + DELAY), Glacier
  (CHILL + VIRUS), Fortress (BLAST + REWIRE), Stasis (FOLLOW-UP + JAM), Terror (HOT + AIM + HAYWIRE), Pyre (the four burns).
- Morale replaces will: at 0 a unit ROUTS, walks back toward its entry for `RALLY_TICKS`, then rallies with
  `RALLY_MORALE` (+ `RALLY_GROW` per earlier rally, capped at `RALLY_CAP`) and comes again. HAYWIRE's REVERSE is the
  direct walk-back (folded into the rout walk-back, per the rulings).
- One small shared stat set (16 pieces, `PIECES`): every family is built from it; offers show stats only.
- Hidden pricing: `LEVERS.PRICE` = ticks bought per unit of each piece; `price.js` sums a family's pieces; `node bal.js
  --price [seeds]` re-measures each piece on the bench and flags any piece more than 15% off its lever.
- Spoof is gone: false SIGNS are placed (and taken down) at setup and every pause, never while the corp walks. Each unit
  takes a sign once. NAV squads ignore signs and see hidden DELAY barricades; a squad with a NAV follows it.
- Corp counter kinds (never chosen from the build): NAV (MISDIRECT), SPRINTER (SLOW, slows bite `SPRINT_RES`),
  BREACHER (BLOCK, `BREACH_MULT`x break), HARDENED (STOP, `HARD_IMMUNE` ticks of stop immunity after a stop),
  DISCIPLINED (BREAK, `DISC_ARMOR` morale armor, fast rally, no direct walk-back), FORENSICS (BURN, upgrade burn
  `FORENSICS_CUT` slower per one on the map).
- Wave construction rules (`LEVERS.WAVE`): heat, difficulty, at least `minTypes` kinds per squad from squad `fromSquad`,
  a rotating majority kind at `majShare`, other counters at `otherShare`; `majority` forces one kind (bench only) at
  `forcedShare`.
- Final push: the last squad launches at its tick or when the burn reaches `PUSH_AT` (75%, the static red mark on the
  burn bar), whichever comes first.
- Combos are live where the two installations' zones share a junction. The 3rd pick of a family is a CAPSTONE that
  changes the class's base action (table below).
- Barricade damage carries over between waves; only FIXERs repair; a LOCKDOWN-locked SAPPER's barricades drop.
- DECOY: ghost squads (`DECOY_GHOSTS`) spawn with the real ones, drawn exactly alike, and vanish at their first junction.
- Reroutes are drawn only (no log line); MEND noise trimmed; the LEAD unit and every unit tag rank by walking distance
  ("2 streets, 18 long"); the pause summary lists every live unit by distance. No predictive indicators of our side: no
  projected finish, no ticks-to-break, no upgrade-impact preview (check.js scans the page and the node state).

## Families, pieces, capstones
| class | family | axis | pieces | capstone (3rd pick) |
|---|---|---|---|---|
| GUNNER | FOLLOW-UP | STOP | STOP, CHAIN | the base pin hits every unit on the target's street |
| GUNNER | HOT | BREAK | OVER, RAMP | the base shot leaves PANIC (morale loss per tick for a few ticks) |
| GUNNER | AIM | BREAK | MORALE, CRIT, AREA | the base shot always crits (x2 morale) |
| GUNNER | SMOKE | BURN | BURN | every base shot burns evidence |
| SAPPER | DELAY | MISDIRECT | COUNT, WALL | the base barricade is hidden too |
| SAPPER | BLAST | BLOCK | WALL, COUNT | a broken barricade regrows once at half size |
| SAPPER | VIRUS | SLOW | SLOW, LINGER, AREA | a unit that breaks its barricade stays slowed for 6 ticks |
| SAPPER | THERMITE | BURN | BURN | a broken barricade burns a lump of evidence |
| HACKER | SIGNAL | MISDIRECT | SIGN, AREA | a unit that takes a false sign is jammed 2 ticks |
| HACKER | JAM | STOP | STOP, CHAIN | the base jam hits two units |
| HACKER | HAYWIRE | BREAK | REVERSE, CHAIN | the base jam ends with a walk-back of 3 ticks |
| HACKER | WIPE | BURN | BURN | every base jam burns evidence |
| FIXER | CHILL | SLOW | SLOW, AREA, LINGER | the base slow reaches one street further |
| FIXER | MARK | SUPPORT | VULN | the marks reach one street further |
| FIXER | REWIRE | SUPPORT | RATE | the base repair is x3 and works on barricades being broken |
| FIXER | SCORCH | BURN | BURN | scrubs even while units are on its streets |

A piece's amount = a + b x effective strength (`LEVERS.FAM[family][piece] = [a, b]`); effective strength = the picks'
average strength x `STACK_CURVE` (1 / 2.5 / 4.5 for 1 / 2 / 3 picks), capped at `STR_MAX`. Combos: KILLBOX
(FOLLOW-UP + BLAST), CHAINPIN (AIM + JAM), COVER (HOT + MARK), GHOST (DELAY + SIGNAL), REGROW (VIRUS + CHILL), FIREWALL
(HAYWIRE + REWIRE).

## Levers (all in `class_sim.js` LEVERS)
Clock: `EVIDENCE`, `SCRUB_LAND`, `RATE`, `LAYOUTS` (waves, squad sizes `n`, `morale`, `armor`, `speed` per wave), `FINAL_SLACK`.
Morale: `UNIT` (base morale per kind), `RALLY_TICKS`, `RALLY_MORALE`, `RALLY_GROW`, `RALLY_CAP`, `REV_GRACE`, `STOP_MAX`, `STOP_GRACE`, `SLOW_FLOOR`.
Counters: `SPRINT_RES`, `BREACH_MULT`, `HARD_IMMUNE`, `DISC_ARMOR`, `DISC_RALLY`, `FORENSICS_CUT`; waves: `WAVE`.
Push: `PUSH_AT`, `FIRST_ARRIVAL_MIN`. Base actions: `GUN_*`, `WALL_*`, `NAV_WALL`, `HACK_*`, `SIGN_N`, `SIGN_REACH`, `FIX_*`.
Build: `FAM`, `CAP` (capstone numbers), `STACK_CURVE`, `STR`, `STR_MAX`, `FAM_CAP`, `COMBO_X`, `KILL_X`, `COVER_MULT`, `CHAIN_PIN`, `REGROW`.
Prices: `PRICE`, `PRICE_REF`. Commanders: `CMD_MORALE`, `SIEGE_X`, `OW_SIZE`, `LOCK_FIRST`, `DECOY_GHOSTS`; bonus rooftops `BONUS_AMP`, `BONUS_SPEED`.

## Playing from node
```js
const { Game } = require('./node_api.js');
const g = new Game({ seed: 3, layout: 'GRID' });
g.legal();                       // place / move / aim / sign / unsign / start / pick / reroll / skip / run / undo
g.apply({ type: 'sign', inst: 'H1', node: 23, seg: 'h3_2' });
g.state();                       // everything the screen shows (no projection), incl. pauseSummary and leadUnit
Game.replay({ seed: 3, layout: 'GRID' }, g.history());
```

## Bench
`node bal.js 24` (archetype bots, greedy, random; each archetype also against its counter as squad majority),
`node bal.js 6 --bots smart --smart 6 --no-counter` (the foresight bot), `node bal.js --price 12` (price bench),
`node price.js [FAMILY ...]` (the hidden price table).

## Round 6 bench numbers (`node bal.js 24`, 24 deals x 12 cells = 288 raids per bot)
| bot | overall | vs counter majority | drop |
|---|---|---|---|
| Labyrinth | 43% | 20% (NAV) | 24 |
| Glacier | 35% | 32% (SPRINTER) | 3 |
| Fortress | 51% | 45% (BREACHER) | 6 |
| Stasis | 16% | 16% (HARDENED) | 0 |
| Terror | 36% | 32% (DISCIPLINED) | 3 |
| Pyre | 41% | 29% (FORENSICS) | 12 |
| greedy | 34% | | |
| smart (foresight, 6 deals x 12 cells) | 67% | | |
| random | 1% | | |
| greedy, no picks | 8% | | |

Targets met: Pyre not the best, random under 10%, no-picks greedy under 10%. Missed: smart 67% (target 75-95%); Stasis under 30%; the spread is
35 points (target within 7 of the mean); only Labyrinth loses 20+ points to its counter. Why (measured): most losses come
from the final push (8 units from near entries); STOP is capped per unit (`STOP_MAX`, `STOP_GRACE`) and SLOW by
`SLOW_FLOOR`, so the counter kinds blunt axes that were not deciding the raid anyway. Price bench: 11 of 16 pieces
calibrated to the bench; STOP, CHAIN, AREA, WALL, COUNT measure 0 or below (saturated probes) and keep design values.
