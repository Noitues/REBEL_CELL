# ENGINE_ORDER: the order of resolution of the prototype (campaign_auto.html, build v47-2; section F, stationed cells, is new in v37, section G, site raids, in v38, G.7 in v39, section H, fight plans, in v45 = the prototype section G, section I, merge anytime, in v46 = the prototype section H, section J, raid routes, in v47 = the prototype section I)

Written from the code (function names in `backticks`; all are in `tools/proto_web/campaign_auto.html`, source text of the
main ones is in `data/code_only.json`). Every number named here is a lever (`data/levers.json`). Where a part was NOT traced
line by line, it says so at the end ("Not traced"). Words: "segment" = one of the 12 wheel segments (index 0 = the runner's
start segment), "owner" = `us` or `corp`.

## A. One netrun (fight) turn

### A1. Start of fight: `newFight(cfg, seed, deck)` (TK)
1. `cfg` comes from `fightCfg(R, node)` (strength row `TK.TIER[row]`, wheel `ARCHS[arch]`, implants, levers).
2. Stream: `rng = (seed * 2654435761) | 0` (double product, then ToInt32); see `rng.json`.
3. Runner health `rhp = cfg.rhp0`, `rhpMax`. Start statuses `cfg.startRs` (runner), wheel statuses `cfg.wst` (corp, `ST[k].init()`).
4. Segment types: expand `ARCHS[arch].layout` ("TYPE:n,..."), pad with NODE to 11, truncate to 11, then ONE `shuffle` of the type list.
   Segment 0 = `{owner:us, type:NODE, hp:startHp}`; segments 1..11 are the corp's with `hp = TYPES[t].hp + hpBonus - soft.hp (+ counter key hp)`.
5. SLEEPER implant: segment 6 becomes ours with `flipHp`. `iseed = seed`; `escOrder = escOrderOf(seed, types)`; `intentTo(s, 8)` (the pointer intent display).
6. Implant starting effects (PLATED, CORTEX, EMITTER, THORNCOAT). Draw pile = `shuffle(deck copy)`, then stable sort so cards with `inn` (innate) come LAST in the array (they are drawn first: `draw` pops from the end), `draw(s)` the opening hand, `startImps(s,cfg)`.

### A2. Playing a card: `play(s, handIndex, target)`
1. Refuse if outcome set, card not `playable` (junk, cost, `playHp` health, targeting rules `canTarget`).
2. Pay: `cost = cardCost(s,c)`; a 0-cost card counts toward `freeN` (the `freePerTurn` cap); `en -= cost`; the card leaves the hand to `discard` (or `exh` when `ex`).
3. Unique `playHp`: health is paid at play (the only health cost the player CHOOSES; can end the fight as `lost`).
4. `d.fn(s,c,t2,ev)`: the card's effect (hand-written, `code_only.json` TK.CARDS.<id>.fn), then `afterPlay` (CHAIN / echo / ++ rider `up2Run`), `sealFix`.
5. POWER kind with ENRAGE wheel: `cs.ENRAGE += stEnrage`. ROOTACCESS draw. TWIN BREACH repeat. Kind counters. PRIMED draw on the first takeover.
6. `bossCheck` (boss phase change at owned >= bossP2 / bossP3: phase 2 adds `purge` integrity to every corp segment), `check`: owned == 12 -> `won`, owned == 0 -> `lost`.
   A segment broken to 0 integrity changes owner with `flipHp` (`flip`), and does nothing until the next END TURN (it is in `ev.fresh`).

### A3. END TURN: `endTurn(s)` -> `resolve(s)` (TK), in this exact order
`resolve` first: `ev = newEv()`; `s.ph = "end"`; then
1. `sealDrop` (last turn's seals expire), `preResolve` (OVERWATCH / OVERSEER, TEMPOENGINE, LEDGERCHIP, AUTODOC, U_MARK spread, U_DISABLE hits).
2. **`own0` = the owner of every segment, captured NOW (after step 1, before anything below).** This is the health baseline (see A5).
3. Escalation counts: `n0 = escN(s)`, ramp `m0 = rampN(s)`; STALL (`s.stall`) subtracts one; `s.escD = rampDmg(s, ramp)` = damage added to corp protocol / counterattack hits.
4. OVERCHARGE implant: unspent energy -> integrity on your weakest segment. TRACKER implant: mark ticks. 
5. Virus ticks: corp segments with virus (`virusDmg`, ANTIVIRUS caps, PYRE bonus); CORROD E status ticks; YOUR segments' virus ticks (`pro.virus`); QUARANTINE / PURGE wheel-counter clears.
6. `chargesTick` (DELAYED charges: TIME BOMB / TIME LOCK count down; at 0 `fireCharges`), DEFUSE counter.
7. Walls of the previous plan fall: `ev.wallsDown`, `s.walls = []`.
8. Pointers: `spinNow` -> `s.rot += spin`; `firePointers(s, ev, 1)`: for each pointer position (`ptrs(s)` = [0,4,8], or [0,3,6,9] with p4/boss phase 2+), segment `i = mod(p - rot)`: if ours -> `fire(s,i)` (GHOST pointer extra; U_FIRE twice); if corp (and not freshly taken, not JAM) -> its TYPE is armed; escalation arms extra types (`escArms`); then each armed type's protocols run for every corp segment of that type (`proto` via `fire`), unless disarmed.
9. Second spin (`spin2Now`, only some wheels) -> `firePointers(..., 2)`.
10. SWARM brood (`broodNow`): every 2nd END TURN from `broodFrom`: all corp segments +floor(SPAWNERs x broodHp), capped by `broodMax` per start SPAWNER.
11. **Plan step `seqRun(s, ev)`** (skipped when JAMmed): `seqStepAt(s,turn)` = `SEQS[arch][(turn-1) % len]` (boss: `BOSSSEQ[bp-1]`) + optional signature step every 3rd turn; effects in order: strike, inflict status, junk in, shield, retake, WALL, SEAL, LOCK CRUSH / LOCK WAVE (`aimc` / `aimw`: locks a target, lands NEXT END TURN), CRUSH, WAVE, purge.
12. Boss phase 3: the CORE segment fires. LOCK ON powers fire. FAILOVER counter.
13. **Counterattack**: every unsealed corp segment adjacent to one of yours deals `counter (+ bp3) + escD` to it (`hit(...,"counter")`, summed per target).
14. `bossCheck`; **escalation step** (`ev.escStep`): every corp segment `+escHp` integrity (capped by `escHpMax` unless the caps lifted `capOff`); SOFT OPENING end bonus.
15. Clean-up: player SEALs removed, `statusEnd` (statuses tick down per their `dur` rule: `statuses.json`), jam / nudge / reverse / blackout / lockon reset, GUARD resets (U_BLOCK keeps), COUNTERMEASURE / BULWARK cleared, `s.turn++`, `ph = "play"`.
16. `healthTick(s, ev, own0)` (A5), then `check(s)` (win / lose).
`endTurn` then: hand discarded (GLITCH exhausted, not discarded); energy = `cfg.energy` (- U_ENERGY) + bonusE (+ CAPACITOR carry, FUSION, FEEDBACK; DRAIN cap; THROTTLED subtracts); JAMMED HAND adds draw penalty; per-turn counters reset; `draw(s, drawPen)`: draws until the hand holds `cfg.hand - drawPen` cards (`uHand` with U_TWICE, + OVERFLOW), then `bonusD` extra draws (`draw1`, `drawCeil` caps draws per turn during play). `draw1` pops the END of the draw pile; when the pile is empty the discard pile is sorted by card id ascending, then `shuffle`d with the fight stream and becomes the draw pile (no reshuffle during the play phase unless `drawing`).

### A4. Win / lose
`check`: you own all 12 -> `won`; you own 0 -> `lost`. Runner health 0 (`healthTick`) -> `lost`, `dead = true`. In a street the runner is then lost for good unless the once-per-campaign safety net applies (`streetDeath`).

### A5. Health loss: the exact rule (`healthTick`)  [verified]
Health is lost at the END of `resolve` (after the turn counter increments) from these terms, in this order:
1. `lost` = number of segments `i` with `own0[i] == us` and owner now `corp`. `own0` is the ownership at the START of `resolve` (after `sealDrop` and `preResolve`, before the virus ticks, pointers, plan and counterattack). So: a segment you took during your play phase counts as "owned at the start of END TURN" and costs health if retaken; a segment lost and taken back inside the same END TURN costs nothing; a segment that was corp's at the start costs nothing even if it flips twice.
2. `hpCost = lost * hpPerLoss` (1).
3. `+ burnHp * (BURN cards in hand at END TURN)`.
4. If `hpCost > 0` and the runner has TRACED: `hpCost *= 2`, TRACED removed.
5. Direct trace `ev.trace` (only from TURRET / NODE protocols when `cfg.hitRunner > 0`; capped per hit `traceMax` and per fight `traceFight`; **`hit` is 0 on every row in v34, so it never fires**), added AFTER doubling.
6. `+ ev.crushPen` (`crushPen` for each CRUSH that took its segment, `wavePen` for each WAVE-lost segment).
7. SHROUD (runner status) absorbs min(SHROUD, hpCost) health.
8. `rhp -= hpCost`. Then if you own 0 segments: THROWN OUT: `rhp -= hpWipe` (8) and you re-enter on segment 0 (owner us, `startHp`).
9. `rhp <= 0` -> `lost`.
The v33 "opening trace" (a fixed health cost at END TURN 1, 2 whatever you owned) was REMOVED in v34. Nothing replaces it.
Other health changes: card heal (`cardHeal`, +1 / +2 on TIME LOCK-type healing cards: `ucost` etc. in card fn), `playHp` unique cost at play time, street-level heals (terminals, racks, patch).

## B. One raid round: `AM.resolveRound(s)`  (s = raid state from `newState` / `makeRaid`)
Precondition: no result yet and `phase == "plan"`. Order:
1. Wave of the round (`s.waves[round-1]`, unit letters of `UNITS`) enters the corp list (`fresh`); flankers start `flankBack` cells before the end.
2. Per unit reset; **entry order**: `enter` tick = `1 + entryStagger*(lane-1) + floor(index / ENTRY)` (units sorted fresh last, then id); flankers enter at `flankTick`.
3. Fielded operators sorted by spot. `teamOf` synergies. Operator calc `opCalc`: each weapon becomes an `act` (shots, dmg, reach, tags, star riders); wall weapons (NAIL, BARRIER, CHARGE) add wall hp on `wallCellFor(spot)`; BARRICADE devices add wall hp; FORTIFIER +3 on walls within 1; MENDER / DRONE set `mend`.
4. Turrets (defense slots) and SENTRY devices become acts too (turret hits 1 shot of `TURD`).
5. **For tick t = 1..TICKS (8):**
   a. units with `enter == t` become `on`; `rangedPhase(t)`: Snipers / Mortars / EMP / Flankers shoot first (a DECOY in reach takes it, else the front-most / nearest operator in reach; ties: GHOST last, then distance, then id; pin = lose that many shots / support).
   b. every operative weapon, turret and sentry acts IN SPOT ORDER (acts array order), `reps = 1 + (t==1 ? t1extra : 0) + (hose ? 1 : 0)`; each shot picks `c = live units in reach (inR: shape/reach) that the shot would damage`, sorted by `ld` (remaining distance to the end: remOf asc, then unit id; for COOL HAND / big / vs heavy sort by hp desc first); first = target. Damage `dmgOf` (adds, then multipliers, then armor, min 0); splash, pierce, pline, knockback, chain shots (`chain` up to `chainMax`, each kill gives another shot when the weapon's star rider allows). Kill -> `kill()` records, chains.
   c. **corp movement** only when `t % stepTicks == 0`: units move lead-first (`ld` order). A jammed unit skips (and the jam clears), a slowed unit skips (`slow--`); each of `spd` steps: if the next cell has a wall with hp, it stops there (`bt++`) and adds `smash` pressure (summed if `WALLSUM`, else max); spikes / reflect / mend counter-hits apply; else it advances: devices on the cell trigger (MINE bursts, TAR slows, SHOCK hits, LURE holds, GATE reroutes to the longest path), CLAYMORE; reaching the end breaches (`core -= br`).
   d. walls take their pressure (+ erosion `wallErode` after `wallErodeFrom` held unit-ticks); a broken wall blasts (`blasts`); menders heal; frame `{t, queued, units, walls, pops, fired, calls, kills}` is recorded (this is what the golden digest stores).
6. End of round: each path's front = farthest cell any non-flank corp unit reached; `front` (scalar) = worst path scaled; survivors regroup there. Credits per operative, XP / level-ups (`rollOffer` for talents, uses the raid stream), devices overrun by the front are lost, **site contest**: a claimed slot whose depth the front reached (`slotDepth >= 0`) with no defender (`slotDef` false) is `contested` for this round. Operators in the new no-go zone are moved to the nearest free legal cell (or benched). `leak` totals. `core <= 0` -> `lost`; `round >= ROUNDS` -> `won`; else `round++`, interest + INCOME credits, shop re-roll (`rollShop`).
7. Chains (`ev.chains`): tags added in `hit` when a damage rider fires (`CHAIN_IDS`); chain bonuses are inside `dmgOf` (`CH` block: PIN + SNIPE, HELD + BOMBARD, SHRED + ANY, REDIRECT + HELD, SUPPORT + REACH, BLOCK + MEND); `data/chains.json` lists which roles make a chain "ready".
8. "Auto-move" of operators: only the no-go relocation in step 6 (there is no other automatic move).
Preview: `AM.forecast` / the page's `previewState` run the same `resolveRound` on a clone (exact mode, lever `forecast`); `CMA.state()` shows it in the `round` move line (recorded in the golden files as `forecast`).

## C. Raid in the campaign (`beginRaid`, `aftermath`)
1. `heatAdd(C, n)` raises Heat; when Heat crosses a threshold `heatRaid1/2/3` (25/50/75) for the first time (`C.fired`) the threshold is pushed to `C.raidQ`; the PURGE at `heatPurge` (100).
2. `maybeRaid(C)` (called after a move; not on the end screen, not while a raid is active): pops one threshold -> `beginRaid`: `rctx = {thr, idx, purge, st (1..3), interlude: !!C.run (a raid can interrupt a street), seed: thr*131 + raids so far, name}`; `routeFor(C, thr)` picks the source site (one draw from the "raid source" stream) and the route to HQ along 1-3 paths over claimed / corp sites; `initSlots` creates the defense slots on claimed sites of the route; `terrRD` builds the raid shop levels; screen = `brief`.
3. `deploy` -> `makeRaid` -> `AM.newState` (layout via `gridFromLayout` / `genLayout`, doctrine via `doctrineOf` / Heat, waves via `doctrineWave`, unit hp scaled by `heatPctOf`).
4. Rounds as in B. After the result: `aftermath(C)`:
   a. grade (`gradeOf`: overrun / held ...); Heat change `-raidVent` (held) or `-raidVentLost`;
   b. HQ integrity damage only if the front reached the HQ (`core < coreMax`): `hqHitOf0(tier)` capped by `hqCapOf`; repair `hqRepair` when held;
   c. credits: clean-raid bonus, kept leftover credits; crew keeps level / XP / talents; weapons not kept unless a relic says so (`carryOn`);
   d. **taken back**: if the HQ was reached and `raidTakeBack`, the LAST claimed site on the route becomes `taken` (reclaim by a short street); 
   e. **retake**: contested sites (not the source, not the last) -> the one nearest the entrance becomes `taken` (`retakeMax` per raid, `retakeHeat` Heat) unless `retakeBar` says the raid held enough;
   f. relic offer (`relicOffer`, order from the operatives stream), recruit offer, `screen = "after"`; `nextStep` -> map or HQ.

## D. Street flow and campaign flow
1. Site visit: `enterSite(C, site)` -> `startStreet` -> `streetGen(seed, st, opts)` (order of draws in `street_gen.json`); the runner picks a node layer by layer (`go:NODEID` to a linked node of the next layer).
2. A fight node: `enterNode` -> `startStreetFight` -> `fightCfg` (row = node.tier) -> `newFight(cfg, fightSeed(C,n), fightDeck(C,op))`. Runner health carries over the whole street (`R.hp`), `runHp<class> + runHpPerLv*lv` at start.
3. Fight end `finishFight(C)`: records, credits (over-cap segments, fast win), Heat (street fights add none; elite taken `heatElite`), boss -> `end`; lost -> `streetDeath` (safety net once, else operative lost for good + unbanked loot gone); won -> `offer = {cards: rollOffer(C, [class], 3, rich, rewardClass), imps (elite only: 2), powerPick on the last T3 rack (rollPowers), uq: uniqueRoll on the T3 rack}`; screen `reward`.
4. Shop / terminal nodes: prices in `campaign.json`; remove / upgrade / transform / reroll use per-operative use counters (`useOf`).
5. Claim: `claimSite(C, s)`: site -> `claimed`, assets by kind (`siteUnits`), unlocks the next tier of the chain, extracts the T3 hack (3 of 5 open the Corp HQ), Heat `heatHack` etc. (`clearHeatItems`). HQ street: boss wheel; win = campaign won.
6. Loss: HQ integrity 0, the BLOCK SERVER lost, or no operative left.

## E. Traced in S0b (build v36-1): damage, protocols, boss variants, rolls, shops, merge, generator

### E1. A hit on a segment: `hit(s,i,d,ev,src)` -> `hitMods` -> `hit0` (src = null for a card, "virus", "pro", "counter", "tether", "cm")
Order inside `hit` (TK): (1) `g.hp<=0` returns 0. (2) `hitMods` (corp targets only, `d>0`): BAFFLE (variant f) damp on area hits `ceil(d*(100-dampPct)/100)`, min 1; U_PLAGUE virus bonus (FOCUS, EXPOSED);
MARKSMAN / HOLLOWPOINT card bonuses; runner `FOCUS` added to card damage; runner `STATIC` cuts card damage by `stStaticPct` (min 1); target `EXPOSED` adds `ceil(d*stExposedPct/100)` to a card or an unattributed area hit;
CONVERGENCE; SHAPED area bonus; counter `firebreak` caps card damage after `cntFbAfter` plays while a corp FIREWALL lives. (3) GUNNER `gunFirst`: first damaging card each turn +`gunFirst`.
(4) `hit0` runs; (5) after it: U_SPLASH area hits apply EXPOSED + CORRODE; the `mirror` counter reflects `cntMirrorDmg` onto the neighbors of an ICE hit by area; COUNTERMEASURE (`s.cm[i]`) returns its damage to the attacking segment.

`hit0(s,i,d,...)` order: a sealed corp segment returns 0 (`SEALED`); our PS-sealed segment returns 0 and pays (`psPay`); hostile protocol damage gets `+escD +ENRAGE`; FIREWALL shield `-1` (not for virus, tether, shield-ignoring area);
runner HEATSINK `-1`, BLACKOUT `-1`; our BULWARK `-bulwark` (unless `ignoreBlock` / the breach counter); our GUARD absorbs a hit that would do damage (once per guard; refund energy once per segment); HACKER spoof `-hackSpoof` once per END TURN; `d<=0` returns 0;
corp target: ADAPT cuts the dominant source by `stAdaptCut` (min 1) and the damage tally by source (`dmgBy`) is kept; then `g.hp -= d`; TETHER passes the hit to the segment `stTetherLink` away (not across a wall), BRITTLE passes the overkill to the lowest-index live corp neighbor,
runner THORNS reflects `stThorns` per stack at the attacker; `hp<=0` records the cause and calls `flip(s,i,ev)` (ownership changes).

### E2. A corp protocol: `fire(s,i)` (corp) -> `proto(s,i,ev)`; ours: `fire` (us)
`proto` order: sealed / scrambled segments do nothing; a STUN segment loses STUN and gets `STUNCD`; WEAKENED lowers every protocol damage by `stWeakDmg`. The `breach` counter on that type sets `ignoreBlock`. Then by type (P = the strength row `cfg.pro`):
TURRET `P.turret` to each adjacent segment of ours; NODE `P.node` to ours within `P.reach` (`withinx`, walls stop it); ICE `+P.ice` virus on adjacent ours (not PS-sealed); RELAY `+P.relay` hp to adjacent corp; SPAWNER `P.spawnDmg` to adjacent ours, then retakes our adjacent segment with hp <= `P.spawn` (lowest hp, then lower index);
CACHE `drawPen += P.cache`; FIREWALL clears virus on itself and neighbors, neighbors `+P.fw`; CORE every corp segment `+1`, `2` damage to adjacent ours. TURRET and NODE also add `ev.trace` (`cfg.hitRunner`, cap `traceMax`; dormant at 0). Then the wheel's RETAKE (`cfg.retake`) and `cntProto` (counter effects).
`fire` for OUR segment (pointer on it, or the U_FIRE / AUTOLOADER paths): ICE `+1` hp; NODE `nodeDmg(+aut)` to corp in reach; TURRET `turretDmg(+aut)`; RELAY `+2` hp to adjacent own; FIREWALL `+1`; SPAWNER `+1` energy (END TURN: bonusE); CACHE draw 2 (END TURN: bonusD 2); CORE 1 damage to every corp segment. `reachOf` = neighbors (+ `uFireRange` either side with U_FIRE).
A segment freshly flipped in END TURN does not fire that END TURN (`ev.fresh`).

### E3. Plan steps and boss variants: `seqStepAt(s,t)` (v35 / v36)
`list[(t-1) % len]` from `SEQS[arch]` (after `wsApply` / `rareApply`) or `BOSSSEQ[bp-1]`; the signature step is combined every 3rd turn into the name `STEP + SIGNATURE-NAME` (this is the combined `SIGNATURE: CRUSH` step of the coverage list). Boss variants (`cfg.pv` letters, several stack) then append to the step, in this order:
a AUTOCLAVE A: `+ STERILIZE` (`scrub n=purgeAN`: removes that much virus from every corp segment after the END TURN ticks, `scrubVirus`); b AUTOCLAVE B: every `purgeBEvery`-th turn `+ STERILIZE ALL`; c AUTOCLAVE C: no step, `scrubC` after the ticks: corp FIREWALLs cleanse virus on their neighbors (`purgeCFw` extra FIREWALLs, `purgeCShield` 0 = FIREWALL does not shield);
d DEMINER: every `defEvery`-th turn `+ DEFUSE` (`defuse n=defN`: removes your TIME BOMBs, oldest first, BEFORE charges tick); e CAISSON: every `compEvery`-th turn `+ COMPARTMENTS` (a `wall` step, `compN` walls splitting the corp segments into equal groups, rule `split` in `wallPick`); f BAFFLE: area damage on damped segments is cut (see E1), `dampFw` extra FIREWALLs.
Junk plan steps (`SQ`): `bn` DUMP BURN (2 BURN), `dc` DEAD CODE (`junkDead`), `lk` LEAK (`junkLeak`), `tl` TOLL (`junkToll`), `hs` HANDSHAKE (`junkHand`), `gl` GLITCH; the effect `junk` calls `junkIn(s,card,n)`: n cards with ids 9001.. are appended to the draw pile, which is then SHUFFLED (`shuffle(s, L)` on the fight stream).
The campaign boss roll uses the variants only when `purgeBossPct` / `blastBossPct` > 0 (a hash of the HQ street seed in `streetGen`).

### E4. `uniqueRoll(C,op)` pick order
`idx = C.uq.sites.length` (every visit counts); `chance = uniquePct(idx)`; stream `uqStream(C,idx)` (rng.json "unique roll"); ONE draw `roll = floor(rnd*100)`; hit when `uniquePerCampaign > 0`, none found yet, and (`forced` or `roll < chance`).
On a hit: `dom` = the builds dominant in the deck; score `sc(k)` = 4 if the unique's build is dominant + 2 if its class is the runner's + 1 if a build of that class; the list is `shuffle(stream, UNIQS not banned)` (one Fisher-Yates on the SAME stream, after the roll) then STABLE-sorted by `sc` descending (JS sort is stable: ties keep shuffle order; GDScript must use a stable merge); offer = the first `uniqueOffer`.

### E5. Safehouse / workshop move legality: `shopWhy(C,w,id)`, `wsWhy(C,w,x)` (null = legal; the string is the refusal)
`shopWhy` delegates `WSK` words to `wsWhy`. heat: Heat > 0 and credits >= `shopHeatCost` (`shopHeat` + `shopHeatStep` per buy this visit). net: no safety net yet and credits >= `shopNet`. hq: `hqHp < hqMax` and credits >= `shopHqCost` (+`shopHq`).
remove: some deck above 6 cards; the card exists; that operative's deck > 6; price `remP(op)` unless `freeShop`. upgrade: card exists, not at `maxUp`; price `upgP`. `wsWhy`: slot (operative exists, bought < `buySlotMax`, price `wsSlotCost`), inv (< `buyInvMax`, `buyInv`), dev (kind in `WS_DEVK`, not already star 2, `buyDevStar`),
repair (HQ below max, `repairCost`, +`repairAmt`), order (one pending order, weapon not rare, star 1..`orderStarMax`, `wsOrderCost`), depot (< `depotMax`, `buyDepot`), vault (not built, `buyVault`). `restoreWhy`: no net yet and `heat + netRestoreHeat <= 5`. Street shop / mainframe moves: `mfMove` (one free card action per visit, `freeShop`; more cost credits).

### E6. Node entry: `enterNode(C,n)` / `enterSite`
`enterNode`: push the node id on the path, `R.hpAt[layer] = R.hp`; fight node -> `startStreetFight` (`fightCfg` with `{type, f: tier, arch, pv}`, `rhp0 = R.hp`, the boss adds HQ-Heat and short-crew health bonuses, hacks adjust); shop node -> `C.offer = {mf, buy: rollOffer(C,[cls],3,true,rewardClass), freeOk (first street of a tier-1 site only), impSale: rollImps(C,1)[0]}`, screen `safe`;
other -> event offer `{imp: rollImps(C,1)[0], ups: first 2 of shuffle(C, deck cards without an upgrade)}`, screen `event`. Draw order there: rollOffer (campaign stream), then rollImps, then the shuffle. `enterSite(C,id,opId)` is legal only on screen `map` with an open or taken site; it starts the street via `streetGen` (rng.json "street").

### E7. Raid shop rolls and merge (AM, stream = raid round state)
`rollShop(s)` = `rollWShop`, `rollDShop`, `rollMShop` in this order. `rollWShop`: pool `wpool` = `WK` order without rare weapons (LONG when the longrifle relic is held) and without banned ones; `SHOP` slots each `rarPick(s, pool, rarity)`; an empty pool leaves `null`. `rollDShop`: `shopDevices` slots over `DEVK` order. `rollMShop`: `modShop` slots over `MODK` order.
`rarPick`: weights `rarW(s, rarity)` = lever `rw<C|U|R><raid no 1..4>`; if the total <= 0 a plain `pick`; else ONE draw `x = rnd*total`, walk the keys subtracting weights (the first key whose weight exceeds the remainder). `reroll` redraws the WEAPON shop only (`rollWShop`), cost `REROLL + rerollStep * rrN` unless a free reroll remains.
`merge(s,k,st)`: needs `canMerge` (`mergePlan`: `mergeN` = 3 copies, 2 with the armorer relic, of the same weapon at the same star, not owned by an operative; unheld copies first, then lower id; a starter weapon at that star counts); pays `mergeFee` (only for the star-4 merge, `s4Fee`); mods of the consumed copies go to the mod bag; the kept copy gets star + 1.

### E8. Raid layout generator: `genLayout(spec)` / `genPaths(W,H,np,r,minLen,att)`
`genLayout` tries `att = 0..399` with a fresh stream per attempt (rng.json "raid layout"); the first attempt that passes the checks (lengths, one entry per path, road cells <= `W*H*0.62` (0.70 after attempt 150), longest shared run <= `gridMaxRun` (+1 after 150), shared cells <= 45% of roads (55%), 2+ paths need >= 2 crossings and >= 1 choke) wins; a fixed fallback of straight roads exists and is never expected.
`genPaths` draw order (one stream `r` per attempt; `ri(a,b) = a + floor(rnd*(b-a+1))`): (1) shuffle the three HQ approach cells (Fisher-Yates from the end, `ri(0,i)`); (2) entry rows on the west edge: np=1 one `ri(0,H-1)`; np=2 `ri(0,floor((H-1)/2))` and `ri(ceil(H/2),H-1)`; np=3 fixed top / middle / bottom; then a Fisher-Yates shuffle of the rows;
(3) two shared hubs `h1` (x `ri(2,mid-1)`, y `ri(1,H-2)`) and `h2` (x `ri(mid+1,W-3)`, y `ri(1,H-2)`, moved if it shares h1's row); (4) per path waypoints (np=1: two random mid points, np=2: h1, h2, np=3: h1 / h1+h2 / h2) then the approach cell and the HQ; (5) per path one `rnd()<0.5` per leg for horizontal-first; loops are cut; too-short paths zig-zag to the far wall up to 3 times (drawing `ri` and new leg orientations again).
Samples: `layouts.json` -> `generator.samples`. Sites are then placed on the nearest free road cell (no draws).

## F. Stationed cells (v37, lever `stationing`, 0 = every rule above unchanged)
Written from the code (`campaign.json` -> `stationing` lists the levers, state fields and move ids; the functions are in `code_only.json` under `campaign.*`).
1. **Station** per operative (`C.stn.at`): `HQ` or a claimed site; new campaign and every recruit: HQ. `stationCap` per site, HQ unlimited.
2. **Launch** `site:SITE@OPID` (`siteWhy` / `reachInfo`): the target must be open or taken AND adjacent to the operative's station (grid: column = tier, row = chain; one step along a chain or to the next chain at the same tier; our HQ is next to every tier 1 site, the Corp HQ next to every tier 3 site). An operative at HQ may also run REMOTE at any open site next to a claimed site: `remoteHeat` added by `heatAdd` at launch (a threshold crossing queues the raid: it fires as an interlude). Launch sets `C.stn.last`, clears `regroup`, counts `launches[station]` (not from HQ).
3. **Advance**: when a street is won (`streetOver`), `claimSite` runs, then `C.adv = {op, site}` and no raid starts until `advance:yes|no` (`maybeRaid` refuses while `C.adv`). Free, ignores pins. A lost runner leaves no operative: the site they ran from is a dormant tap (claimed, nobody stationed).
4. **Restation** `station:OPID@DEST:heat|cr|free` on the map only: not to the current station, DEST = HQ or a claimed site with room. `pinRule` 0: only the regroup (free, once each, set when a raid resolves, closed by the next launch); 1: anyone, priced; 2: the last runner is pinned, the rest free; 3: the last runner is pinned, the rest priced. Price: Heat `restationHeat`, or `restationCost + restationStep x paid` credits (`paid` counts every paid move since the last raid). A Heat price that crosses a threshold queues and starts that raid at once (`maybeRaid`). If no operative can launch (`noRun`), every operative may fall back to HQ for free (dead-end guard).
5. **Raid start** (`beginRaid`): `routeFor` takes the trace road when `raidToTrace` is on and a site has launches (`traceRoad`: layered Dijkstra on (cell, passed the site); the site with the most launches, ties by site id; a road that would revisit a cell falls back to the usual road); else the usual random corp-held source. `rosterOf`: HQ operatives fight at HQ, operatives stationed on a claimed road site fight there, the rest sit out (`reinforce` > 0: an off-road operative within that many grid steps joins the nearest road site, ties by site id). `raidForecast` runs the same two functions ahead of time.
6. **Briefing**: `evac:OPID` (`evacuate` on) for an operative on the road: the site becomes `taken` (retook), the operative moves to HQ, the road / slots / terrain are rebuilt without the site.
7. **Placement**: the raid engine keeps its placement phase, but an operative's legal cells are limited to `stnSpread` cells of their site's cell or `stnHqSpread` of the HQ cell (`whyCell`); `makeRaid` puts each unplaced operative on the nearest legal cell (cell id breaks ties). A raid with no operative at all runs with an empty roster (slots only).
8. **Aftermath** (`aftermath` -> `stnAfterRaid`): pins clear (`last`), `paid` and `launches` reset, everyone may regroup, and an operative at a site the raid took falls back to HQ.

## G. Site raids (v38, lever `siteRaid`, 0 = section F exactly)
Functions in `campaign_auto.html`: `siteRaidTarget`, `siteRaidRoute`, `siteRosterOf`, `recallRosterOf`, `smallTrim`, `smallHp`, `smallLv`, `smallEvacEnd`, `aftermath`.
1. Heat 25 / 50 / 75 raids (not scenarios of kind raid, unless the spec has `site`): `routeFor` returns `siteRaidRoute`. Target = claimed site with the most launches since the last raid (ties: smaller id), else the latest claimed site (`claimedAt`), else HQ.
2. Layout = cross of lanes of `siteRaidRadius` cells meeting on the site cell (the engine site), one core cell behind it on the side of the first neighbor that is ours (W, N, S, E); a lane per side whose neighbor is not ours; none: one lane from the nearest corp-held site. A plain layout object in `gspec.layout`.
3. `makeRaid`: `AM.newState` with `ROUNDS = siteRaidRounds`, `CORE = siteRaidCore`, `INCOME` scaled; `smallTrim` keeps `siteRaidWavePct<tier>` percent of each wave (evenly spaced units, at least one); `smallHp` multiplies unit health by `siteRaidHp<tier>` percent.
4. Roster: target operative (stn kind site), supporters from claimed sites next to the target (stn kind support, side = direction of their site; cells within `stnSupSpread` of the target and strictly on that side), the rest sit out. Empty roster allowed.
5. Result: lost = outcome lost or the target contested; site becomes taken (retook), its operative to HQ, no HQ damage, Heat as overrun; held = Heat vents as held. Evacuate ends the raid at once (same loss, no fight).
6. PURGE (Heat 100, `purgeRecall`): road raid, everyone fights, no placement restriction, usual random road (no trace).
7. No raid inside a street (v39, lever `raidWaitStreet` 1; designer 2026-11-15): `maybeRaid` returns false while a street runs (`C.run`), so a threshold crossed mid-street stays in `C.raidQ` and fires when the street ends (won, lost or left), after `claimSite` and the advance choice (`C.adv`). 0 = the v38 interlude between two street nodes.

## Traced in S0b, still NOT traced (reasons)
- `mfMove` per-card detail and the recruit flow (`recruit:K`, the pool is drawn with `orand`): the legality rules are in E5 / `afterDone`; the pool draw order comes from the S0b RNG audit (`rng.json` `draw_order`). Left for slice S5 to trace against the audit.
- The card effect functions (174) and unique effects (`code_only.json`) belong to slice S1b.
- The bot decision logic (not part of the rules).

## H. Fight plans (v45, lever `planRule`, 1 default; 0 = sections A to G as written, the v44 seeded fight; the prototype's section G)
Designer 2026-11-16: "the setup and sequence is fixed for the whole fight ... an opening sequence of turns then a sequence that repeats for the rest of the fight, and an enrage sequence if we reach a turn threshold. Only randomness should be which enemy we face." Data: `data/fight_plans.json` (one record per wheel x strength row; shape in the `note` of that file). Code: `PLANS`, `planOf`, `planKeyOf`, `planRec`, `planTl`, `planPart`, `intentTo`, `seqStepAt`, `junkIn`, `newFight`, `fightCfg` in `campaign_auto.html`.
With a plan (`cfg.planKey` set; not for the boss variants `pv`, which stay on the v44 path):
1. `fightCfg` attaches the plan (`planKeyOf(node)`: `arch:row` for rows 1-6, `arch:e<row>` for an elite on that strength row, `boss:boss`), sets `startHp = plan.setup.start` (the old `OPEN_START` table is not read), `escFrom = plan.enrageTurn` (+1 with FAILSAFE; lever `enrageTurn` > 0 overrides every plan) and `escDmgFrom` from it.
2. `newFight`: the layout shuffle still runs (it consumes the fight stream, so YOUR deck shuffle and draws are exactly the v44 ones for a given seed) but its result is thrown away: the corp segments are `plan.setup.types` with integrity `plan.setup.hp[i] + (cfg.hpBonus - plan.setup.hpBonus0) - soft.hp` (the second term is the Heat / boss / lever delta on top of the authored row bonus); segment 0 has `startHp`; `escOrder = plan.setup.escOrder`; `openGuard` does nothing (no spin shift, no start-hp top-up).
3. Spins (A3.8): `intentTo` reads the plan turn record `[spin, spin2, step, sig]` of turn t (the boss: phase 1 record): turn t is `opening[t-1]` while t <= openLen, else `loop[(t - openLen - 1) % loop.length]`. `spin2` is only used by GYRO.
4. Plan step (A3.11): `seqStepAt` reads `step` (a key of `SQ`, null = none) and `sig` (1 = the SIGNATURE step is added) of the same record; the boss uses the record of its CURRENT phase (`plan.phases[bp-1]`, same indexing by the global turn). `softOn` (elite soft opening) still suppresses the step.
5. Junk (A3.11): `junkIn` inserts the n junk cards into the draw pile at fixed depths `floor((len+1)*(k+1)/(n+1))` (k = 0..n-1) without a random call.
6. Escalation (A3.14) is unchanged: the arm count, the integrity step and the damage ramp are the same formulas of the turn since `escFrom` (STALL still delays them); `plan.enrage` lists those values per enrage turn (rows `arm`, `hp` = total integrity added so far, `dmg` = the ramp, for the first `escCapTurns` enrage turns, then `tail` per further turn once the caps lift). The wheel's script (spins, steps) does not change when the enrage starts: the loop simply keeps running while the pressure rows rise. A test checks the rows against the engine formulas.
Every other random call of a fight is on the PLAYER side: the deck shuffle at the start, the discard reshuffle when the draw pile runs out, and the card effects that use the fight stream. With the same plan, the same moves and the same draw order the corp side is identical for any fight seed.

## I. Merge anytime (v46, lever `mergeAnytime`, 1 default; 0 = v45, merges only in raid setup; the prototype section H)

On the city map (not in a netrun, not on an advance choice, not in a raid) an operative's weapons merge by the raid-setup rule: `AM.mergePlan` on a stand-in state (equipped locker entries, the operative's starters, spare locker entries, the shared carry, in that order; the bought weapon last). Same copies (`mergeN`: 3, 2 with ARMORER), same star, a starter counts and is the survivor, else the lowest-id equipped copy, else the lowest id; a star 4 result costs `s4Fee` campaign credits. The survivor is never a carry copy. Mods: survivor's own, else the first consumed one, the others are lost (no city mod bag). Moves: `lmerge:OPID:KEY:STAR`; `arm:w:STATION:I@OPID:m` pays the offer price and merges at once (the bought weapon is not stored, so a full locker does not refuse it and the spare cap holds). Code: `lkState`, `lkPlan`, `lkWhy`, `lkApply`, `lkMove`, `lkMoves`, `armWhy` / `armMove` (flag `:m`). No save fields are added. Raid setup and between rounds are unchanged.

## J. Raid routes (v47 = the prototype section I, lever `routeRule`, 1 default; 0 = v46 exactly: Heat 100 is the recalled PURGE)

Designer 2026-11-16: every raid has the taken sites as its primary target and our HQ as its end point; no special PURGE (Heat 100 is a normal raid, just stronger). Functions in `campaign_auto.html`: `routeOn`, `routePath`, `routeStops`, `routeNext`, `applyCarry`, `routeLv`, `routeSeed`, `setupStop`, `settleCash`, `settleCrew`, `settleStock`, `stnFallback`, `routeFallTx`, `routeBannerHtml`; edited: `beginRaid`, `routeFor`, `siteRaidRoute` (target override), `siteRosterOf`, `srTier`, `smallLv`, `raidCfg`, `dockLv`, `makeRaid`, `rRound` (hook), the raid `continue` move, `aftermath`, `evacWhy`, `smallEvacEnd`.
1. Applies to campaign raids and to scenarios with `site` (`siteRaidOn`); the legacy road raids of scenarios without `site` (the `raid100-*` PURGE scenarios) are unchanged.
2. `beginRaid`: the target is chosen as in F (launches, latest, HQ). `routeStops(target)` = [target, the claimed sites on its shortest street path to our HQ (the last `routeMaxStops`-1 of them, those nearest HQ), "HQ"]. Path: from the target step west or toward our HQ row (the two steps that shorten the way), the LOWER SITE ID wins a tie and a site beats the Border Rd; only claimed sites are listed. Target "HQ" (no claimed site): [HQ]. `C.rctx.{stops, stopIdx 0, fell [], supUsed [], carry null, slog []}`. Heat 100 (`heatPurge`) is routed like 25 / 50 / 75 (no recall, `C.rctx.purge` false, name "Raid 4 (Heat 100)"); its size comes from `siteRaidWavePct100`, `siteRaidHp100` (and `raidHp100`, `heat75Pct` as before) and `siteRaidRounds100` (0 = `siteRaidRounds`).
3. Stop 1 is exactly the v46 site raid (F): same street, slots, roster, waves. Round by round it is identical to v46 (bench check: 36 raids, every round digest equal).
4. After each real round (`rRound`): if the site stop's target is contested (the front reached it with nothing guarding it) and the raid has not ended, the raid state ends at once (`result` lost, `result.fall` 1). A core that falls ends the stop as before; contested on the last round is also a fall (`result.fall` 1).
5. `continue` on a stop that FELL (`siteLostNow`) calls `routeNext`: (a) the units that move on = the corp units alive (`s.corp`) + `routeLeakCarry` percent of the units that breached the core in the falling round (lowest ids first); the waves = `s.waves.slice(roundsPlayed)`; (b) `settleCash` / `settleCrew` / `settleStock` (raid credits kept, XP, levels, talents, weapons to lockers, site stock) as at a raid end; (c) the site becomes taken (as in aftermath), `fell` gets its id, every operative who SUPPORTED the fallen stop is added to `supUsed`; (d) the operative of the fallen site stays on that site until the raid ends (then it falls back to HQ, `stnAfterRaid`); lever `routeFallbackFight` 1 = it falls back at once and defends the HQ stop; (e) the next stop is the next claimed id after `stopIdx` (or "HQ"); `carry = {units:[{k,hp,lane}], waves, rounds: max(routeMinRounds, ROUNDS - roundsPlayed), from}`; `setupStop` builds that stop (`siteRaidRoute` with the target override, `why "route"`; HQ: the small HQ layout with `siteRaidHqLanes` lanes); the screen is `brief` (slots, deploy; no Armory: the raid is running; no evacuation). An evacuation at stop 1 is a fall in round 0 (all waves move on).
6. `makeRaid` at a later stop: state seed = raid seed xor imul(stopIdx, 0x9E3779B1) (shop rolls differ, the doctrine does not); `ROUNDS` = `carry.rounds`; `applyCarry`: `s.corp` = the carried units (hp x `routeCarryPct`/100, at least 1, at the start of their lane; the lane index is folded onto the new lane count), `s.waves` = the carried waves (each wave thinned to `routeNextWavePct` percent as `smallTrim` does; none left: one empty wave). Roster (`siteRosterOf`): the defender stationed there, supporters from claimed neighbors except those in `supUsed` (`routeSupOnce`); the HQ stop (target "HQ", dock radius `dockRadiusHq`): the operatives stationed at HQ, with the HQ site stock (`stockKey` "HQ"); nobody there = an empty roster, the units walk in.
7. A stop that HOLDS (`siteLostNow` false) or the HQ stop ends the raid: `aftermath` as in F / E with these differences. The grade is overrun when any stop fell (Heat vent as an overrun raid, no relic). HQ damage only for an HQ stop that a unit reached: `routeHqPerUnit` 1: `routeHqDmg` x units that reached it (`result.leaked`), capped by `hqRaidCapPct`; 0: the v46 flat hit per raid by tier. A raid that held at its first stop never touches HQ. Record: `rec.fell` (ids), `rec.stops` (id, kind, ops fielded, lost, round, fall, killed, leaked, units, carried, waves, hq).
8. Save: `C.rctx` (stops, stopIdx, fell, supUsed, carry, slog) is plain data and saves with the campaign; a save at the briefing of a later stop, or inside it, plays out identically.

Moves: none added (the stop transition is the existing `continue`, then `deploy`). Dead with `routeRule` 1 in the campaign: `purgePct`, `purgeRecall`. Still read: `heatPurge`, `raidHp100`, `dockRadiusHq`, `dockMaxHq`, `siteRaidHqLanes`, `hqHit*` (only with `routeHqPerUnit` 0), `hqRaidCapPct`.
