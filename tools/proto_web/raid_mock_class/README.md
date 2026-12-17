# Raid Mock P: Class Installations (round 8: many short waves, outposts, odds levers; round 7: critic round 6b fixes; round 6: build axes, morale, signs, priced pieces)

Browser page `index.html` (open it directly; no server). Rules: `class_sim.js` (deterministic UMD sim, every number in
`LEVERS` at the top). Node play: `node_api.js`. Bots and the balance bench: `bal.js`. Hidden prices: `price.js`.
Checks: `node check.js` (exit 0 = pass). Spec: `docs/design/raid_breach/MOCKS.md` "Mock P round 8" (and rounds 7, 6); rulings:
`docs/design/raid_breach/BUILD_DIMENSIONS.md`, `docs/design/raid_breach/CRITICS_P6.md` with DECISIONS 2026-12-16.

## How to play (5 lines)
1. Setup: pick a class chip, click rooftops to place the installations; click a SAPPER then a street to aim its barricade.
2. Click a HACKER: its reachable junctions are ringed (none within 1 street of the site); click one, then a street there, to put up a false sign.
3. Start. 7-10 short waves (by map), a pause after each: take 1 of 4 offers (keys 1 to 4; once you hold a family one DEEPENS it), 2-3 rerolls per raid; move, aim, re-sign: all free.
4. Run (Space). Win = the burn of all the evidence finishes before any corp unit reaches the site.
5. Read the map: morale rings, ROUTED units walking back, sign arrows, OUTPOST diamonds (red = taken: later squads enter there), "N streets, M long" tags, the NAV shield ring, the wave marks and the 85% mark on the burn bar.

## Round 8: what changed (MOCKS.md "Mock P round 8", designer direction DECISIONS 2026-12-16 "more, shorter waves")
1. **7-10 short waves** (`LAYOUTS`): RIVER 10, GRID 8, PLAZA 7, a pause and four offers after every wave. Each wave is a small
   squad early (1-2 units, slow, low morale) and grows to the final push (8 units, fastest, steadiest). The bare burn clock is
   derived so that it reaches the push mark exactly at the final push's own tick (`SCRUB_LAND` 0: finish = last tick / `PUSH_AT`).
   Rerolls scale with the waves (`REROLLS` 2 + floor(waves x `REROLL_PER_WAVE` 0.1): RIVER 3, GRID and PLAZA 2).
   Builds deepen past the capstone: a family stacks up to `FAM_CAP` 4 picks, the `CAP_AT` 3rd is the capstone, `STACK_CURVE`
   [1, 2.5, 4.5, 6.5], so a good run holds about two capstones by the end (bench: 2.0 per raid, reach 100%).
2. **Tension to the end.** Three new levers carry it:
   - `WAVE_MARKS`: every wave launches at its tick or at its own burn mark (`PUSH_AT` x its tick / the final tick), whichever
     comes first; at least `MIN_GAP` (2) ticks run between waves; the burn waits at the mark of a wave not yet launched (the
     excess is lost). A fast burn brings the waves sooner instead of skipping them: every raid sees all its waves and its
     final push. The marks are thin ticks on the burn bar (static, corp side only).
   - `WAVE_ADVANCE`: a wave whose walk from the front would land after the bare finish (+ `FINAL_SLACK` + the layout `slack`)
     enters at the `NEAR_POOL` nodes (at least `ADV_HOPS` 3 streets from the site) whose walk lands nearest it, as the final
     push always did. Late waves and the final push enter nearer the site.
   - Early waves are slow (speed 0.3-0.5 of a unit's pace) and light, so their long time on the map does not decide the raid;
     the corp curve (count, morale, armor, speed) climbs to the final push.
3. **Outposts** (`OUTPOST.on`, default on; nodes fixed per layout: RIVER 16 / 23 / 26, GRID 10 / 17 / 25, PLAZA 16 / 19).
   A real corp unit walking to the site that reaches an outpost takes it (logged; it keeps walking). From the next wave the last
   round(n x `OUTPOST.share` 0.34) units of each squad of `OUTPOST.minN` (2) or more enter at the taken outposts (in turn, from a
   seeded start). Drawn as diamonds (green held, red taken) with the next squad's outpost routes; in the legend; in the node API
   state (`outposts`, `nextSquadSpawns`). Never reads the build.
4. **Offer odds** `RARITY_TILT` and `DUP_TILT` (both 0 = the round 7 draw exactly; check.js compares 480 draws with a copy of the
   round 7 code): each rarity step weighs (1 + tilt)x more; a deck card of a family already held weighs (1 + tilt)x more.
5. **Walls and the NAV.** `NAV_WALL` 0.1 -> 0.03 (units walk into barricades and must break them: BLOCK is a block) and new
   `NAV_AVOID`: a unit a NAV shields counts a seen barricade at its full break time, so it walks round walls when that is
   shorter (the NAV counters the maze: signs, hidden barricades).
6. **Counters and pieces** (levers): `BREACH_MULT` 9 -> 30 and new `BREACH_WRECK` 0.95 (a barricade a BREACHER breaks comes back
   almost broken; only FIXERs repair it); SIGNAL gains a STOP piece [3, 1.2] (a unit that takes its sign is jammed; capstone
   +`CAP.SIGNAL_STOP` 4), `SIGN_ADD_MAX` 2 -> 4; walls up (BLAST WALL [5, 8], COUNT [1, 0.4]; DELAY WALL [5, 6], COUNT [1, 0.8]);
   REWIRE RATE [3, 2] -> [0.5, 0.4] (support was carrying Fortress); slows up (CHILL [1, 0.3, 0.03], VIRUS [1.2, 0.35, 0.03]);
   break down (HOT OVER [0.22, 0.45], AIM MORALE [1.2, 3.2]); JAM STOP [2.5, 4]; burns rebalanced for the longer raid:
   SMOKE [14, 7], WIPE [5, 3], and the placement-free THERMITE [1, 0.5] and SCORCH [1, 0.8] cut hard (they won raids for the
   random bot); corp: `WAVE.difficulty` 1.45, `WAVE.otherShare` 0.2 -> 0.1, `FINAL_SLACK` 0 with every layout `slack` -4.5.
7. **Prices:** the price bench margin is now per unit (each unit's walk from its own spawn to the site, averaged, minus the burn
   finish; `--mean` gives the round 7 whole-raid margin), so wave timing does not leak into the probes.
Bench additions: wave thirds (early / mid / late) of the squad whose unit came in first, and of the wave running at the loss;
capstones per raid; outposts taken and outpost spawns per raid; a greedy outposts-off control and a greedy small-tilt run.
check.js section 15 covers every item. The bot greedy now also covers every drawn route with a GUNNER or HACKER at each pause
(`coverRoutes`: watch, then adjust).

## Round 8 bench (`node bal.js 24`, 24 deals x 12 cells = 288 raids per bot; smart: `node bal.js 12 --bots smart --smart 12 --no-counter`)
| bot | overall | vs counter majority | drop | integrity lost / raid | capstone reach (caps / raid) | losses by wave thirds E / M / L (squad of the first unit in) |
|---|---|---|---|---|---|---|
| Labyrinth | 40% | 30% (NAV) | 10 | 0.72 | 100% (2.0) | 24 / 38 / 38 |
| Glacier | 61% | 35% (SPRINTER) | 26 | 0.36 | 100% (2.0) | 11 / 29 / 61 |
| Fortress | 65% | 45% (BREACHER) | 20 | 0.37 | 100% (2.0) | 22 / 40 / 38 |
| Stasis | 64% | 18% (HARDENED) | 45 | 0.43 | 100% (2.0) | 17 / 54 / 29 |
| Terror | 60% | 26% (DISCIPLINED) | 34 | 0.40 | 100% (2.0) | 4 / 12 / 83 |
| Pyre | 65% | 14% (FORENSICS) | 51 | 0.28 | 100% (2.0) | 6 / 27 / 67 |
| greedy | 68% | | | 0.34 | 100% (1.9) | 11 / 29 / 60 |
| smart | 98% (141/144) | | | 0.02 | | 33 / 0 / 67 (3 losses) |
| random | 18% | | | 1.99 | 34% (0.4) | 39 / 35 / 27 |
| greedy, no picks | 0% (1/288) | | | 2.33 | | |
| greedy, signs off (control) | 63% | | | 0.39 | | signs worth 6 points to greedy |
| greedy, outposts off | 67% | | | 0.31 | | 11 / 25 / 64; greedy wins 2 points more with outposts on (noise) |
| greedy, tilt RARITY 0.25 / DUP 0.5 | 68% | | | 0.32 | 100% (2.0) | |

By the time of the loss (the wave running when the first unit came in) 98-100% of every archetype's losses fall in the last
third of the waves (random 75%): no raid is decided in the early waves any more (round 7: S1 and S2 decided most raids).

Against the designer targets: smart's integrity lost 0.02 (under 1.0: met); greedy's last-third share 60% (at least half:
met; Glacier 61, Terror 83, Pyre 67, Fortress 38, Labyrinth 38, Stasis 29); Pyre 65% ties Fortress and sits under greedy, not
strictly best but tied for best among the archetypes (borderline); no-picks greedy 0% (met); counter drops Glacier 26,
Stasis 45, Terror 34, Pyre 51 (met), Fortress 20 (exactly at the line: missed, "more than 20"), Labyrinth 10 (missed);
archetype spread 25 points (Labyrinth 40 to Fortress / Pyre 65: missed, target 20); random 18% (missed, target under 10).

Why the misses (traced, not tuned away):
- **Labyrinth** is the weak build and its counter barely bites. Its MISDIRECT pieces add little: on a lattice most streets have
  an equal-length neighbor, so a false sign costs a unit about one street; hidden DELAY barricades now block every unit that
  is not NAV-shielded (NAV_WALL 0), which is BLOCK value the NAV does not counter. The NAV shields only itself and its street
  (designer ruling 6b), so a NAV majority still leaves units unshielded. Raising sign count, the sign jam (SIGNAL STOP) and
  the capstone moved it 38-51% with the NAV drop stuck at 4-17 over eight bench rounds.
- **Fortress vs BREACHER**: a barricade broken by one BREACHER is broken for the whole stack, and the rotating default squads
  already carry BREACHERs, so the forced majority adds less than for other counters. `BREACH_MULT` 9 -> 30 and `BREACH_WRECK`
  0.95 (a wall a BREACHER breaks comes back almost broken) took the drop from 1-10 to 20-23.
- **random**: 10 picks per raid (RIVER) put even random builds at two-plus families each; blocking walls (NAV_WALL 0) on the
  RIVER bridges hold units wherever random puts its SAPPERs. Raising corp morale (`WAVE.difficulty` 1 -> 1.45) moved random
  19 -> 18 while the archetypes fell; morale is not what decides random's raids.
- **Outposts** are taken in most raids (2.0-2.4 of 2-3 per raid, 5.7-8.1 outpost spawns) but change little: from mid-raid on
  `WAVE_ADVANCE` already brings the late waves nearer the site than the outposts, so a unit entering at an outpost is not much
  closer than its squad. A bigger `OUTPOST.share`, outposts nearer the site, or outposts with `WAVE_ADVANCE` off would give
  them weight (not tried: the targets above came first).

Price bench (`node bal.js --price 12`, per-unit margin): PRICE re-calibrated for STOP 1.12, MORALE 3.83, OVER 13.67, RAMP 37.19,
CRIT 3.74, SLOW 1.35, SIGN 12.67, RATE 1.04, BURN 0.75 (each within 15% by construction at 12 seeds). Flagged, kept at design
values (saturated or sign-flipping between 6 and 12 seeds): CHAIN (0.13 vs 2), REVERSE (0.47 vs 5.76), LINGER (0.04 vs 0.49),
AREA (0.41 vs 3), WALL (-0.10 vs 0.4), COUNT (-0.75 vs 3), VULN (0.08 vs 1.36). Units already held behind 50+ HP walls, the
street stop budget and integer floors make these probes measure near zero; a per-wave probe (ticks bought on one squad) is
the next step.

## Round 7: what changed (MOCKS.md "Mock P round 7", designer answers DECISIONS 2026-12-16)
1. **Final push at 85%** (`PUSH_AT` 0.85): its tick or the mark, whichever first.
2. **Signs:** 1 base sign per HACKER (`SIGN_N`); no sign on a junction within `SIGN_SITE_GAP` (1) street of the site (`siteHops`);
   SIGNAL adds at most `SIGN_ADD_MAX` (2) signs. A NAV shields only itself and units on its own street (a unit on a junction is
   on every street there; ghosts shield ghosts): shielded units ignore signs and see hidden barricades. Drawn as a cyan ring
   (dashed on shielded units). Next-squad routes from an entry count as shielded only if a NAV enters there.
3. **Slow:** slows no longer multiply. The strongest slow counts in full, every other source adds `SLOW_STACK` (15%) of its
   depth; `SLOW_FLOOR` 0.1 -> 0.3. Family pieces may take a third coefficient (amount = a + b x + c x^2): CHILL SLOW
   [0.8, 0.15, 0.025], VIRUS SLOW [1, 0.2, 0.025], so a first C pick slows about 10-12% and an R capstone stack reaches the
   70% cap; LINGER grows faster than depth (CHILL LINGER [1, 1]). A SLOW amount never reads past the floor (no "slow 145%").
4. **Deepen offer** (`DEEPEN` 1): once you hold a family, one of the 4 offers is a seeded random held family under
   `FAM_CAP` (any class); the other 3 stay one per class from the remaining classes. Before the first pick: one per class.
5. **LOCKDOWN** stays hidden; a locked SAPPER builds nothing new but its standing barricades stay up as they are.
6. **Counters from squad 1** (`WAVE.counterFrom` 1); **2 rerolls** per raid (`REROLLS` 2).
7. **Burn up:** SMOKE [23, 11.7], THERMITE [4, 2], WIPE [5, 3], SCORCH [5, 3] (were [0, 4.375], [0, 2.5], [0, 4.375], [0, 0.8]).
   One C burn pick now brings the burn finish 6.6 to 8.3 ticks earlier on the bench (`node bal.js --famvalue 6 --first`;
   one pause is about 11 ticks; round 6: 0.9 to 4.9).
8. **Fixes:** a unit on a junction counts as on every street that meets there, so a unit crossing a short street in one
   tick stands at one of its ends at every tick and can be hit (the stop budget at a junction counts on the street it came
   by); every integer piece is at least 1 from strength 1 (SIGNAL C: +1 sign, +1 reach; BLAST COUNT now [0.5, 0.25]);
   trap families: MARK gains AREA [0.5, 0.25] and VULN [2, 1.5], REWIRE RATE [3, 2] with AREA [0.5, 0.25] (reach 1 = sharing
   a junction); wall hit points are whole numbers (never "12 of 11.25"); a tie logs "a tie is a loss" and the evidence left;
   the legend says shots go to the unit nearest the site, explains STOP SPENT (new status), the slow rule, the sign limits
   and the deepen offer; under DECOY every unit reads "unconfirmed" in the unit list until its first junction (real and ghost
   alike, so the list does not give the ghosts away).
Bench additions: `node bal.js` reports capstone reach and losses by squad (FINAL = the final push) per bot, and a greedy
signs-off control; `--famvalue [seeds] [--fams A,B]` measures ticks bought per family pick (C x1 and R x3); `--first`
measures the race on the first arrival instead of the mean arrival (bench and price bench).

## Round 7 bench (`node bal.js 24`): balance NOT tuned this round
The coordinator ruled mid-round that round 8 moves to 7-10 shorter waves, so the rule items were finished and tested and
the numbers below are reported as they stand (targets not met; see the hand-back). PRICE levers were not re-calibrated:
after the junction rule the price bench probes saturate (most pieces measure near 0 or below on either margin), so the
calibration waits for the round 8 wave structure.

| bot | overall | vs counter majority | drop | integrity lost / raid | capstone reach | losses by squad (first unit in) |
|---|---|---|---|---|---|---|
| Labyrinth | 49% | 23% (NAV) | 26 | 1.29 | 85% | S1 39%, S2 37%, S3 23%, final 1% |
| Glacier | 41% | 28% (SPRINTER) | 14 | 1.59 | 84% | S1 43%, S2 40%, S3 16%, final 1% |
| Fortress | 45% | 41% (BREACHER) | 4 | 1.46 | 84% | S1 40%, S2 38%, S3 21%, final 1% |
| Stasis | 64% | 13% (HARDENED) | 51 | 1.01 | 89% | S1 44%, S2 45%, S3 10%, final 1% |
| Terror | 72% | 45% (DISCIPLINED) | 27 | 0.88 | 88% | S1 43%, S2 41%, S3 13%, S4 3%, final 1% |
| Pyre | 72% | 36% (FORENSICS) | 36 | 0.78 | 61% | S1 76%, S2 23%, S3 1% |
| greedy | 64% | | | 0.98 | 73% | S1 46%, S2 35%, S3 19% |
| smart (`--smart 24 --no-counter`) | 91% | | | 0.19 | 7% | S1 62%, S2 35%, final 4% |
| random | 18% | | | 3.25 | 2% | S1 68%, S2 28%, S3 3%, final 1% |
| greedy, no picks | 18% | | | 2.31 | | |
| greedy, signs off (control) | 50% | | | 1.23 | | signs worth 14 points to greedy (6b: 20-25) |

Against the designer targets: archetype spread 31 points (target 20: missed); counter drops 4 to 51 (Glacier 14 and Fortress 4
under 20: missed); random 18% and no-picks greedy 18% (target under 10%: missed); Pyre ties Terror for best at 72% (not
strictly below: borderline); smart under 1.0 integrity lost (met). The junction rule (no blind spots) and the burn rise made
every bot stronger; the final push still causes about 1% of losses (squads 1 and 2 decide raids). These are the inputs for
the round 8 wave structure, not tuned here.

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
