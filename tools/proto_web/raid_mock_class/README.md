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
- Wave construction rules (`LEVERS.WAVE`): heat, difficulty, counters from squad `counterFrom` (2: squad 1 is plain
  patrols), at least `minTypes` kinds per squad from squad `fromSquad`, a rotating majority kind at `majShare`, other
  counters at `otherShare`; `majority` forces one kind (bench only) as a strict majority of every squad from squad 1, at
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
Morale: `UNIT` (base morale per kind), `RALLY_TICKS`, `RALLY_MORALE`, `RALLY_GROW`, `RALLY_CAP`, `REV_GRACE`, `STOP_MAX`, `STOP_GRACE`, `STOP_STREET`, `SLOW_FLOOR`.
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

## Round 6 balance pass (designer targets 2026-12-16, DECISIONS "Raid mock P round 6 balance targets")
Targets: smart's mean integrity lost per raid under 1.0 (unburned evidence at the first arrival; a win loses 0); the six
archetypes within 20 points of each other (max minus min; each build a niche); each loses MORE than 20 points when its
counter is the squad majority; random and no-picks greedy under 10%; Pyre not the best; the corp never reads the build;
no predictive indicators.

What the bench showed first (`diag`, 8 deals x 12 cells per archetype): most losses came from squads 1 and 2, not the final
push. Squad 1 had no counter kinds at all, and the bench's "counter majority" started at squad 2 (and was not a majority
in 2- or 4-unit squads), so a counter could not touch the squads that decide the raid. Stops did nothing past the grace
tick: every unit walked a tick after each stop, which at a street's end is a step onto the site, so JAM / FOLLOW-UP
strength and chain measured zero.

Rule changes (all behind levers):
1. **Forced majority from squad 1, strict.** `WAVE.majority` (the bench's "counter is the squad majority") now fills every
   squad from squad 1 with a strict majority (a 2-unit squad that must mix kinds keeps one). Neutral rules unchanged:
   new lever `WAVE.counterFrom` = 2 keeps squad 1 plain patrols.
2. **Per-street stop budget replaces the grace tick.** `STOP_GRACE` 1 -> 0; new `STOP_STREET` = 24: no unit takes more than
   24 stop ticks on one street (the budget resets on its next street). Still no endless stop-lock; HARDENED's immunity
   after a stop is the counter.
3. **Counters bite** (levers): SPRINTER slows bite 15% (`SPRINT_RES` 0.5 -> 0.15); BREACHER x9 (`BREACH_MULT` 3 -> 9);
   HARDENED 12 ticks immune (`HARD_IMMUNE` 4 -> 12); DISCIPLINED ignores 90% of morale damage and rallies at once
   (`DISC_ARMOR` 0.5 -> 0.9, `DISC_RALLY` 0.5 -> 0.1); FORENSICS cuts the upgrade burn 35% each (`FORENSICS_CUT` 0.2 -> 0.35).
4. **Axis strength** (levers): `SLOW_FLOOR` 0.25 -> 0.1 (slows can bite deeper); `RALLY_TICKS` 6 -> 9; JAM and FOLLOW-UP
   cooldown 3 -> 2; HOT OVER [0.15, 0.3] -> [0.4, 0.7], RAMP [0, 0.1] -> [0, 0.2]; AIM MORALE [1, 3.2] -> [2, 4.5];
   `SCRUB_LAND` 0.5 -> 0.35 (the bare burn lands a little earlier).
5. **Bots** (bench only): Stasis places its GUNNERs at the site (all routes meet there), Terror its GUNNERs at barricades.
   `bal.js --style Arch:CLASS=style` overrides a style for experiments.
6. **Price bench:** the STOP probe runs at strength 2 (at 4 a jam is over `STOP_MAX` and buys nothing more); `PRICE`
   re-calibrated to `node bal.js --price 12`.
7. **Page:** units on one spot fan out side by side and their tags alternate rows; an entry label lifts above units
   standing on it (no more "FORENSICS" over "ENTRY NOW").

## Round 6 bench numbers after the balance pass (`node bal.js 24`, 24 deals x 12 cells = 288 raids per bot)
| bot | overall | vs counter majority | drop | integrity lost / raid | raids losing > 1 |
|---|---|---|---|---|---|
| Labyrinth | 46% | 12% (NAV) | 34 | 1.61 | 41% |
| Glacier | 49% | 24% (SPRINTER) | 26 | 1.38 | 32% |
| Fortress | 57% | 31% (BREACHER) | 26 | 1.45 | 34% |
| Stasis | 39% | 13% (HARDENED) | 26 | 1.97 | 48% |
| Terror | 44% | 17% (DISCIPLINED) | 27 | 1.98 | 45% |
| Pyre | 46% | 13% (FORENSICS) | 33 | 1.96 | 45% |
| greedy | 45% | | | 1.82 | 42% |
| smart (foresight, 24 deals x 12 cells, `--smart 24 --no-counter`) | 78% | | | **0.60** | 16% |
| random | 3% | | | 5.24 | 95% |
| greedy, no picks | 9% (25/288) | | | 3.43 | 73% |

All targets met: smart loses 0.60 integrity per raid (under 1.0); spread 17 points (Fortress 57 to Stasis 39); every
archetype loses 26 to 34 points to its counter majority; random 3%, no-picks 9%; Pyre is not the best (Fortress is).
Niches by layout: Stasis and Terror are PLAZA builds (61% / 63%), Pyre and Fortress GRID builds, Labyrinth PLAZA.
Price bench: 12 of 16 pieces calibrated; CHAIN, AREA, WALL, COUNT measure 0 or below and keep design values.
