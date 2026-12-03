# Golden runs

Each file is one recorded run: a scenario (`scenario` id or an inline `spec`), the ordered move ids, and a digest of the game state.
The port's tests replay `moves` through the port's rules and compare digests (or the subset it implements). `index.json` lists the
files and the coverage. Build: `v39-2` (see `../export_info.json`; stationed cells, site raids and no raid inside a street are ON in every run: levers `stationing`, `siteRaid`, `raidWaitStreet` 1, crew 4).

Files: `fights/NN_<id>.json` (63: 49 chosen by coverage, 12 hand-scripted `scripted_*`, the designer's 2 logged fights), `raids/NN_<id>.json` (35: 32 road / library raids + the 3 site raids `siteraid-25-1`, `siteraid-50-2`, `siteraid-75-0` the prototype session chose for v38),
`campaigns/NN_seedS_<won|lost>.json` (3). Header fields: `kind`, `id`, `scenario`, `spec`, `driver` (how the moves were generated: `seed_string` +
policy, `scripted: true` + the script, or `recorded`), `rng` (`streams` = the streams the run draws from, `seeds` = the seed and initial state of each: see
`../rng.json`), `moves`, `steps` (one line per move: `{move, forecast, digest}`). `forecast` = the page's own line for END TURN (`end — ...`) or START ROUND
(`round — ...`) as shown BEFORE that move, in exact-forecast mode (`CMA.dev.exact(true)`), else null. Preview must equal the result: the forecast text names
the health / segments / units the move then produces.

## Fight digest (after each move)
`screen, turn, rot, energy, phase, outcome, health [rhp, rhpMax],`
`segments` (12 strings `owner:TYPE:hp:virus:statuses`, owner = u / c, statuses `NAME=n,...` sorted),
`pointers` (the pointer positions `ptrs(s)`), `intent`, `intent2` (the displayed pointer intent),
`hand` (`id:CARD` + `+` upgraded, `++` double), `draw_pile` (card ids in array order: the draw takes the LAST), `discard_pile`, `exhaust_pile` (ids in order),
`runner_status`, `corp_status` (sorted maps), `marks`, `charges`, `walls` (corp WALLs, the `WALL` status), `player_walls` (YOUR WALLs raised by BULKHEAD / CORDON: the `PWALL` status),
`sealed`, `disarm`, `perm_disarm`, `plan_step` (the wheel plan step name of the CURRENT turn; a signature fight adds SIGNATURE: CRUSH on every 3rd turn, see ENGINE_ORDER),
`chain`, `esc_steps`, `powers`.
When the fight is over (`screen` leaves `fight`), a lost or won fight keeps its FULL final state under `last_fight` in the digest of every later screen
(the campaign digest below plus `last_fight`), so the end state of the fight (health, segments, piles) is compared too, not only `{screen, last}`.
The fight stream (`iseed`, initial state) follows `rng.json` ("fight"): `rng.seeds.fight_seed` / `fight_state_at_start` in the header.

## Raid digest (after each move)
`screen, round, front, core, credits, phase, doctrine, ops [id, class, level, xp, spot], weapons [id, key, star, mod, holder op id],
devices [id, kind, cell, hp], dev_inventory (ids), walls, contested, chains_ready (the chain ids a round start would fire), slots [id, cell, kind, match, units]`;
and after a `round` move `last_round {round, from, to, core_from, core_to, kills, breaches, contested, chains (ids and counts), frames[]}` where each tick frame is
`{t, queued, units [id, kind, hp, pos, lane, cell, status letters H=held S=slowed J=jammed], walls [{cell,hp}], pops, fired, calls, kills}`.

## Raid aftermath (screen `after`)
The raid goldens do not end at the round result: the driver continues through the aftermath (`relic:first`, `continue`, a recruit pick or skip) and ends on the map.
The digest of the `after` screen is `{screen, aftermath{grade, tier, doctrine, rounds, reached, killed, leaked, front, core, core_max, heat_before, heat_delta, heat_after,
hq_before, hq_damage, hq_raw, hq_capped, hq_after, taken_back, retaken, retake_blocked_why, retake_heat, contested, route_sites, credits_clean, credits_kept, credits_now,
recruit_offered, relics_offered, relic_taken, crew, crew_stats, syn, procs}, campaign, recruit pool}`. Coverage tags `after:*` name the outcomes seen (grade, retake, take-back,
recruit, relic).

## Campaign digest (every screen that is not a fight or a raid)
`screen, heat, hq [hp, max], credits, step, result, end_kind, safety_net, imps, hacks, kit, ops_unlocked, lost_ops, crew [cs, cls, lv, xp, traits, tal, deck {n, h = FNV-1a of the
card tags}], sites ("id:state:takenCount,..."), fights_n, raids_n, moves, stations` (v37: `{at (operative id -> station), last (the pinned last runner), paid, launches, regroup, adv (pending advance), n (counters)}`; null when the page has no stations). In the raid digest every `ops` entry ends with the operative's station site (`HQ`, a site id, `support:<from site>:<side>` for a v38 site-raid supporter, or null); a site raid adds `site_raid` {kind, target, why, n, core, lanes [side, from, far], rounds, core_max, income, waves (sizes)}. Decks are compared by size and hash, not card by card.

## Full-campaign goldens (`campaigns/`)
Three whole campaigns played by the page's own bots (`CMA_BOT` for the campaign, `AMR_BOT` for the raid setup): seed 2 WON (3,500 moves), seed 3 WON (4,444 moves),
seed 4 WON (4,184 moves). Re-recorded on v39 (SY2: stationed cells, site raids, raids wait for the street end): the moves include `station:`, `advance:` and `evac:` ids. The bots only make moves; they never steer design. A file holds the move list and `checkpoints` (not a digest per move): one at the end of every node
(`node_end`), every street (`street_end`), every raid (`raid_end`, the aftermath), after every `bot:raid_setup` (`raid_setup`) and the campaign end (`campaign_end`).
Each checkpoint is `{at (index into moves), move, kind, screen, digest}`.

**Pseudo-moves.** The bot changes the raid directly (placement, drafting, slot kinds, talents: AMR_BOT), and those changes are not moves of the page. To make a plain move list
replayable, two pseudo-moves are recorded: `bot:brief_slots` (the page's `botSlots(C)`, before `deploy:`) and `bot:raid_setup` (`AM.BOT.talents / auction / draft / devDraft /
talents / setup / late`, before every `round`). The Godot port does NOT port the bot: the checkpoint after each `bot:raid_setup` holds the raid setup state (placement, holds,
devices, ops, weapons), and the port INJECTS that state into its raid and then continues with the recorded `round` moves. Everything else in `moves` is an ordinary page move
(`op:`, `start`, `recruit:`, `site:`, `go:`, `play:`, `end`, `continue`, `card:`, `imp:`, `ws:`, `buy:`, `deploy:`, `round`, `relic:`, ...).

## Order of resolution
See `../../ENGINE_ORDER.md` (fight A, raid round B, E1-E8 for fire / hit / plan variants / unique roll / shop / enterNode / rollShop / merge / genPaths). In short, the fight END TURN is:
seals drop, own0 snapshot, virus / charges, walls down, spin + pointers (armed protocols), plan step, counterattack, escalation, clean-up, health tick, win / lose check, redraw.
The raid round: wave entry, then per tick ranged corp units, operator weapons / turrets / sentries in spot order, corp movement (every `stepTicks`), walls take pressure, frame recorded.

## Driver and replay
`driver.policy` is informative (a seeded LCG random legal-move policy, one continue after the end; scripted fights say `scripted: true` and carry the script, grammar in
`export_proto.js` above `scriptedFight`); the MOVES are authoritative. The replayer `../../replay_golden.js` loads the page fresh for each file, replays the moves and compares digests
(`canon()` = JSON with sorted keys); for campaigns it also runs the pseudo-moves and compares each checkpoint. Refused moves are never recorded. Raid placement moves use the numeric
spot (`place:OID@SPOT`) and the node number (`dplace:ID@NODE`).
RNG note: the digests depend on the page's RNG (`rng.json`); a port that does not reproduce the algorithm bit-for-bit cannot match hands, wheel layouts or wave draws, only rule-level
properties (health rule, ownership transitions given a position). `rng.json` `draw_order` gives the order in which each function draws.

## Known defects (PORT_SPEC section 13.1): `known_defect` steps
An END TURN step whose forecast line promises a health that the real turn then undercuts (the thrown-out turn that the forecast read as 0) is flagged `"known_defect": "forecast_vs_result"` in its file and listed under the header key `known_defects` (and as `known_defects: n` in `index.json`). It is a recorded page defect, NOT a target: S4's forecast test must skip the page's forecast on such a step; the digests of every step still compare (they are the page's real result). The detector runs over all 929 END steps of the fight goldens (exact-forecast mode, health `A→B` against the digest): in this selection it flags 0 steps (the defect needs one owned segment at 6 integrity next to two corp neighbors, which no recorded run reaches; the designer's own PILEDRIVER run is not a golden). The port's own test starts from that state (PORT_SPEC 13.1a).

## Coverage (63 fights, 35 raids, 3 campaigns; build v39-2; `index.json` has the machine-readable form)
Fights: the coverage universe is every tag the game can produce: cards played (`card:`), upgrade tiers (`up:`), uniques played (`uq:`), statuses APPLIED (`st:`, counted when the
fight applies them, not only when they sit in a digest; WALL and PWALL count when `walls` / `player_walls` are non-empty), plan step names including SIGNATURE: CRUSH (`plan:`), boss
variants (`bossvar:`: AUTOCLAVE A / B / C, DEMINER, CAISSON, BAFFLE), junk kinds (`junk:`), wheel archetypes (`arch:`), segment types, implants, outcomes. 349 tags in the universe,
349 covered, `fights_uncovered` is empty (`fights_uncovered_reasons` is empty: no id needed a written reason). The seeded random policy covers most (388 candidates, 49 chosen by greedy
coverage); the 12 hand-scripted fights in `golden_sources/scripted_fights.json` (fixed seeds, scripted card plays) reach the rest: 24 cards the policy never played (SHOCK, WEAKEN,
SPOTLIGHT, CORDON, OPENWIDE, CASCADE, TRIPWIRE, ACIDRAIN, DISSOLVE, ABLATIVE, BARBED, MIRRORPLATE, FIREBREAK, FIELDREPAIR, BREAKWATER, AUDIT, SALVAGE, FALSEFLAG, HIJACK, DEBUG,
DEFRAG, SWEEP, FACTORYRESET, the unique U_DEAD), STUN, WALL, PWALL, and the plan step SIGNATURE: CRUSH (an elite piledriver: `spec.type: "elite"`; the combined step is tagged on the
turns where the signature adds the crush, `turn % 3 == 0`). Plan steps only run at strength rows 5 and 6 (and the boss, and the piledriver / tsunami wheels): rows 1-4 have no plan.
Raids: all 16 library layouts, all 8 doctrines, all 10 unit letters, all 11 device kinds, all 25 weapons held, the 7 chains, contested and retaken sites, the aftermath outcomes
(`after:*`): 86 tags, all covered, 32 raids chosen from 119 candidates (the v37 candidate set; SY2 added the 3 site raids on top without re-running the raid selection: the 9 site-raid scenarios of v38 are not in the port's raid universe, the prototype session's v38 select chose these 3 for its own tags). Campaigns: 3 won (v39; v37 had seed 3 lost), so the campaign goldens no longer hold a lost campaign.

Replay env (V58e): `RC_LEVERS_CL='{bossProto:0,dmgTypeRule:0,shieldRule:0,behaviorRule:0,weaponC6:0,boss1Ruled:0,tagReads2:0,wheel2:0,overCapPay:1,mfFreeMove:1,stashUp:0,rosterRule:0,cellRule:0,wheelRule:0,streetBranch:0,gridSource:0,bossHpBase:3,gap1129:0,siteShield:0,stickerFixed:0,aimRepair:0,junkGlitch:1,hqRaidCapPct:20,mixRule:0,siteRaidHp50:130,siteRaidHp75:200,siteRaidHp100:320,scope2:0,implPrice2:0,assist2:0,weaponC6b:0,boss1Camp:0,boss2Proto:0,boss3Proto:0,implTrig2:0,corpAllAct:0,boss4Proto:0}' RC_LEVERS_LV='{allAct:0,drawReshuffle:0}'` (export/README.md has the full command).
