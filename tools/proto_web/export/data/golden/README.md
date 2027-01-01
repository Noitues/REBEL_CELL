# Golden runs

Each file is one recorded run: a scenario (`scenario` id or, for the designer's logged fights, an inline `spec`), the ordered move ids,
and after EVERY move a digest of the game state. The port's tests replay `moves` through the port's rules and compare digests
(or the subset it implements). `index.json` lists the files and the coverage.

Files: `fights/NN_<scenario>.json`, `raids/NN_<scenario>.json`. Header fields: `kind`, `id`, `scenario`, `spec`, `driver` (how the moves were
generated: `seed_string` + policy; designer logs say `recorded`), `moves` (ids, the string the page accepts in `CMA.move(id)`), `steps`
(one line per move: `{move, forecast, digest}`). `forecast` = the page's own line for END TURN (`end — ...`) or START ROUND (`round — ...`)
as shown BEFORE that move, in exact-forecast mode (`CMA.dev.exact(true)`), else null. Preview must equal the result: the forecast text names
the health / segments / units the move then produces.

## Fight digest (after each move)
`screen, turn, rot, energy, phase, outcome, health [rhp, rhpMax],`
`segments` (12 strings `owner:TYPE:hp:virus:statuses`, owner = u / c, statuses `NAME=n,...` sorted),
`pointers` (the pointer positions `ptrs(s)`), `intent`, `intent2` (the displayed pointer intent),
`hand` (`id:CARD` + `+` upgraded, `++` double), `draw_pile` (card ids in array order: the draw takes the LAST), `discard_pile`, `exhaust_pile` (ids in order),
`runner_status`, `corp_status` (sorted maps), `marks`, `charges`, `walls`, `sealed`, `disarm`, `perm_disarm`, `plan_step` (the wheel plan step name of the CURRENT turn),
`chain`, `esc_steps`, `powers`. When the fight is over (`screen` leaves `fight`), the digest is `{screen, last}`.
The fight stream (`iseed`, initial state) follows `rng.json` ("fight"): fight seed = the scenario spec seed, the state is `(seed*2654435761)|0`.

## Raid digest (after each move)
`screen, round, front, core, credits, phase, doctrine, ops [id, class, level, xp, spot], weapons [id, key, star, mod, holder op id],
devices [id, kind, cell, hp], dev_inventory (ids), walls, contested, slots [id, cell, kind, match, units]`; and after a `round` move
`last_round {round, from, to, core_from, core_to, kills, breaches, contested, frames[]}` where each tick frame is
`{t, queued, units [id, kind, hp, pos, lane, cell, status letters H=held S=slowed J=jammed], walls [{cell,hp}], pops, fired, calls, kills}`.

## Order of resolution
See `../../ENGINE_ORDER.md` (fight A, raid round B). In short, the fight END TURN is: seals drop, own0 snapshot, virus / charges, walls down,
spin + pointers (armed protocols), plan step, counterattack, escalation, clean-up, health tick, win / lose check, redraw. The raid round: wave entry,
then per tick ranged corp units, operator weapons / turrets / sentries in spot order, corp movement (every `stepTicks`), walls take pressure, frame recorded.

## Driver and replay
`driver.policy` is informative (a seeded LCG random legal-move policy, one continue after the end); the MOVES are authoritative. The replayer
`../../replay_golden.js` loads the page fresh for each file, replays the moves and compares digests (`canon()` = JSON with sorted keys).
Refused moves are never recorded. Raid placement moves use the numeric spot (`place:OID@SPOT`) and the node number (`dplace:ID@NODE`).
RNG note: the digests depend on the page's RNG (`rng.json`); a port that does not reproduce the algorithm bit-for-bit cannot match hands,
wheel layouts or wave draws, only rule-level properties (health rule, ownership transitions given a position).

## Coverage (51 fights, 32 raids; generated 2026-11-14 from build v34-1; `index.json` has the machine-readable form)
Fights (49 chosen by greedy coverage over 358 candidates + the designer's 2 logged fights): all 29 wheel archetypes, all 3 upgrade tiers (base, +, ++),
13 of 14 uniques played (U_DEAD is in a deck but never reached by the seeded policy), 21 of 25 statuses seen in a digest (NOT seen: THROTTLED, STUN,
WALL, PWALL as digest statuses: walls are in `walls`, the others are applied and removed within one END TURN), 23 of 24 plan step names (not seen:
the SIGNATURE:CRUSH combined step), all 8 segment types, 3 builds-by-class decks of the ref sets. Cards played: 153 of 174 (not covered: junk, unreachable or rare cards: list by
diffing `cards.json` against the `hand` fields).
Raids: all 16 library layouts, all 8 doctrines, all 10 unit letters, all 11 device kinds, all 25 weapons held, the 7 chains (tags), 19 of the 109 recorded rounds
have a contested site (sites contested and retaken are in `last_round.contested` and the aftermath is NOT part of the raid digest: retake / take-back happens in
`aftermath(C)`, which these raid files do not run through: they end at the round result or the `continue` that leaves the raid screen).

## V53 (build v53-1): campaigns and the cell layer
`campaigns/` now holds 7 bot-played campaigns under cellRule 1 (the default): seeds 2, 3, 4, 5, 6 and two STRESS goldens of seed 3 whose header carries `levers` (CL overrides applied before `newCampaign`; the replayer and the export honour them): `03_seed3_am2` = `{activeMax: 2}` (a thin raid crew: /root cracks up to 6 wedges, 2 aimed repairs, stickers switched off on cracked wedges) and `04_seed3_am2scorch` = `{activeMax: 2, botCellFirst: "b_cell_doctrine_scorched"}`. Every checkpoint digest gains `cell` (`root_dmg`, `root_hits`, `doc` = `wedge:id,...`, `doc_ms`, `doc_offer`, `doc_q`, `doc_runs`, `doc_held`, `scorch`, `fx`, `combos`, `bench`) while `C.cellOn`; see ENGINE_ORDER section M. Fight and raid goldens are unchanged from v52 (their scenarios are built with cellRule 0). Not covered by a golden (the bot never produces them): a benched operative holding a BENCH talent, a site raid lost with SCORCHED EARTH placed, LEAK on the reward page: `cell_fixture.js` checks those.
