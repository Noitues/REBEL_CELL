# TAG_READS: where the page decides by a NAME of another object (TS-B, page v60-1)

Source: `tools/proto_web/campaign_auto.html`, found by sweeping the page for `.k===`, `.kd===`, `tags.includes`, `rl.includes`, `has("..")`, name sets
(`DISABLERS`, `AOE_CARDS`, `ROLE_*`, `CHAINS`, `SYN`, `DOCTRINE_*`, `STARTER_BIAS`, `TP`, `JUNKPRI`) and the bots. Check: `node tools/proto_web/export/tag_reads_check.js`
(proves every SAME row below by evaluating the name read and the tag read over every object the row can see; lists every DIFF row). The tables the tag
reads go through are `TAGDATA` in the page (fight tag -> family, raid role -> family, weapon type -> fire_pattern / damage_tags, status -> state_id); the exporter
`tags_derive.js` reads them from the page, so export and engine cannot disagree.

Verdict: SAME = the tag read selects exactly the objects the name read selects today (switched by lever `tagHooks`, default 1; 0 = name reads).
DIFF = a different set (NOT switched at either lever value; the objects that enter or leave are listed for a ruling). NO TAG = no tag of the schema selects the
set (the name IS the object, a text-only partner list, or a bot value): not a read of another object's tag, listed so the next drop knows.

Counts (FX1, page v67-1; FX2 v67-2 changes row U2 only): SAME 13 rows (W1, R1, R1b, 8 chain groups, U1, K1), SAME2 7 rows (switched by lever `tagReads2`: 5 chain groups naming BLOCK or MEND, U2, K2), DIFF 4 rows (SHRED + ANY, U1b, K3, S1), NO TAG 12 rows (H1 to H12).

**FX1 (designer 2026-12-01, B5 "B. If we are getting interactions we don't want, we should consider new tags")**: three name reads moved to the tag, lever `tagReads2` (campaign, 1; 0 = the name reads of v66-1). The SAME2 rows below are the rows that moved; their "side effects" column lists every OTHER object whose behavior changes, so an unwanted interaction can be answered with a new tag.

## SAME (switched by `tagHooks` 1)
| id | where (function) | reads today | tag read that replaces it | objects |
|---|---|---|---|---|
| W1 | `wCalc` (SILENT x2 / x3, HEAVY, AUTO volley, AKIMBO, SWARMTAC, TECH synergy), `synMatchW`, `gh` techOf (EMP), tab `tool` / `pickStarters` (synergy weapon type) | `WPN[k].tags.includes("AUTO" / "HEAVY" / "TECH" / "SILENT" ...)` | `wHas(tags, T)`: `fire_pattern` (AUTO HEAVY BUILD TECH) or `damage_tags` (EXPLOSIVE SILENT) of the weapon row (`TAGDATA.weapon_type_axis`) | 25 weapons x 6 tags |
| R1 | `wCalc` (v28 roles): `r.snipe`, `r.shredder`, `r.econ` | `rl.includes("SNIPE" / "SHRED" / "ECON")` on the item roles | `rolesFam(rl, family)`: HUNT / CORRODE / FLOW (`TAGDATA.raid_role_family`; the three roles are the only roles of their family) | every subset of the 10 roles |
| R1b | `wCalc`: `r.econ` | trait names SCAVENGER, INVESTOR and talent names HEAD, BANK, HAGGLE, PACK | roles of the operative's traits and talents (`ROLE_TR`, `ROLE_T`) that sit in family FLOW: the same 2 traits and the same 4 talents | 10 traits, 17 talents |
| C (8 groups) | `chainsReady` -> `grpHas` | chain group names a role: `[BOMBARD]`, `[SNIPE]`, `[SHRED]`, `[REDIRECT]`, `[SUPPORT]` (x1), `[SNIPE, BOMBARD]`, `[ECON]`, `[SLOW, BLOCK, SNIPE, BOMBARD, SHRED, REDIRECT, MEND]` | the crew's families against the families of the group: a group is read by family only when it is family-exact (every role of a family it names is in the group) | 1024 role sets per group |
| U1 | `resolveRound` `dmgOf` (TANK talent) | `u.k === "H" \|\| u.k === "R"` | enemy `armor > 0` (`enemies.json` `armor`; Heavy 1, Riot 2) | 10 units |
| K1 | `TK` `cost0` / `costNote` (HACKER class synergy: MARK cards cost less), `play` (GUNNER: first CHAIN card), EXPLOIT / MOMENTUM (`s.kinds`), POWER reads in `cost0`, `why`, `play`, `up2Cost`, `afterPlay`, `rollOffer`, `rollPowers`, `transformPool`, SYSCALL | `kd === "MARK" / "CHAIN" / "POWER"` and `s.kinds.MARK / CHAIN` | `famIs(kd, family)`: `TAGDATA.fight_tag_family` (MARK -> HUNT, CHAIN -> MOMENTUM, POWER -> RIG; one fight tag per family) | 180 cards |

## SAME2 (FX1: switched by `tagReads2` 1; 0 = the name read; a ruled move, so the tag read selects a DIFFERENT set than the name and the side effects are listed)
| id | where (function) | name read (lever 0) | tag read (lever 1, the engine) | side effects: every other object whose behavior changes (name: before -> after) |
|---|---|---|---|---|
| C: BLOCK + MEND (5 groups) | `chainsReady` -> `grpHas` via `grpFamExact`: groups `[BLOCK]`, `[MEND]` (chain BLOCK + MEND), `[SLOW, BLOCK, REDIRECT]` (HELD + BOMBARD, PIN + SNIPE), `[BOMBARD, SNIPE, BLOCK]` (REDIRECT + HELD) | the role names BLOCK / MEND | family GUARD: BLOCK and MEND are one group (GUARD is exempt from "every role of the family is in the group") | `[BLOCK]`, `[SLOW,BLOCK,REDIRECT]`, `[BOMBARD,SNIPE,BLOCK]` groups: DRONE (device, role MEND) and MENDER (talent, MEND) now count as a block: HELD + BOMBARD, PIN + SNIPE, REDIRECT + HELD and BLOCK + MEND are met by a crew with a mender and no block (64 / 64 / 64 / 256 of 1024 role sets gain it, none lose it). `[MEND]` group (BLOCK + MEND): NAIL, CHARGE, BARRIER, WIRE, BULWARK (weapons), BARRICADE (device), FORT (talent), DEMO (trait) now count as a mender (256 role sets gain it). Result in play: the chain bonus (`chainsReady`, raid result) fires for those crews; 38 raid goldens differ only in `chains_ready`. NOT moved: group `[SNIPE, BOMBARD, SLOW, BLOCK, DAMAGE, TRAP, RATE]` (SHRED + ANY) stays on names (DAMAGE has no family), so a mender does not count there. |
| U2 | `resolveRound` `dmgOf` (SKEET talent; the ANTIAIR mod "Flak Rounds" sets the same read) | `u.k === "B" || "D"` (Bike, Drone) | enemy layer FLYING or speed FAST (`enemies.json` `layer` / `speed`, page `UNITS[k].air` or `UNITS[k].fast`; FX2, page v67-2: the Bike carries `fast:true`, exported on `speed` FAST) | ENTERS E (EMP Drone, flying). The Bike (speed FAST) STAYS: FX1 dropped it, FX2 keeps it through the FAST tag. Units with FAST: B only (the C5 units A, Z, K, N have no FAST or FLYING value: unchanged; K moves every 2nd step = SLOW). Result: +2 now lands on B, D, E (before FX2 at lever 1: D, E; at lever 0: B, D). Text of the talent and the mod: "+2 damage on flying and fast units". `export_proto.js` `unit_tags.skeet` still lists the lever-0 names ["B","D"]; `unit_tags.skeet_tags` ["FLYING","FAST"] is the lever-1 read. `tag_reads_check.js` runs the real resolver on every unit at both lever values. |
| K2 | `isDisabler` (was the name list `TK.DISABLERS`): implant ROOT ACCESS (draw) and implant SNARE (weak) | SCRAMBLE DISARM SPOOF LOCKDOWN STALL SIGNALLOSS FLATLINE | family JAM (fight tag DISABLE) | ENTERS SOFT SPOT, DEADLOCK, CORDON (ROOT ACCESS now draws and SNARE now weakens after them). LEAVES SCRAMBLE, DISARM, STALL (names with no card row: inert). 4 fight goldens re-recorded (08, 26, 29, 43). |

## DIFF (stay on the name read at both lever values; ruling needed)
| id | where | name read | tag read would be | enters / leaves |
|---|---|---|---|---|
| C: SHRED + ANY | `chainsReady` group `[SNIPE, BOMBARD, SLOW, BLOCK, DAMAGE]` | role DAMAGE (a plain gun) | DAMAGE has no family (colorless) | LEAVES: every crew whose only matching item is a plain gun; ENTERS DRONE, MENDER via GUARD |
| K3 | `TK.AOE_CARDS` (shield cut, CLUSTER PACK) | OVERLOAD SALVO DETONATE SHRAPNEL BARRAGE FIRESTORM ORBITAL SCATTER SHOCKWAVE FALLOUT DOMINO BROADCAST GUNLINE | family BLAST (fight tag SPLASH) | ENTERS none; LEAVES OVERLOAD, SALVO (no card row), DETONATE (MARK), ORBITAL (POS), DOMINO (CHAIN), BROADCAST (DRAW), GUNLINE (FIRE) |
| S1 | `stackSum` (EXPOSED, WEAKENED, CORRODE, TETHER, BRITTLE) | five status names | state_id in {CORRODE, EXPOSED, WEAKENED, MARKED} | ENTERS TRACED (state_id MARKED, like TETHER) |

## NO TAG (not switched; nothing to read)
| id | where | what it reads | why |
|---|---|---|---|
| H1 | W19 star-4 `tx` ("partners: VOLLEY, BULLET HOSE, SCRAPPER ...") and card `tx` "Partners: SHORT FUSE, DEADLINE ..." | card / synergy names | hint text for the player (kept; the plan: partner lists stay as hint text) |
| H2 | `DOCTRINE_SYN`, `DOCTRINE_PUN`, `RBUILDS.answers`, `STARTER_BIAS` | synergy, build and weapon names per doctrine / class | counter hints and bot starter picks; selection by tag would change the sets (STARTER_BIAS SAPPER lists NAIL BARRIER FLAMER CHARGE: BUILD would add WIRE and drop FLAMER) |
| H3 | `SYN` (14 trait synergies), `has("DEADEYE")` ... | trait id x weapon type | the synergy is an object of its own (TRAIT_SYNERGY); the weapon side is already W1 |
| H4 | `dockDev`, `opCalc`, `beacOn` | device names BEACON, MAST, BARRICADE, DECOY, GATE | one device's own rule (what it does), not a payoff over another object |
| H5 | `talents` bot (BANK, LEARN, MENDER bench rule; value table `TP`), `TKB.VAL`, `JUNKPRI` | talent / card names | bot valuations keyed by name: a value per object, no tag gives one |
| H6 | `TK` `playable`, `cost0`, `resolve0` | HANDSHAKE, TOLL, BURN, LEAK, GLITCH, DEADCODE | each junk card's own effect; keyword JUNK selects all six, the rules differ per card |
| H7 | `pwr(s, "U_*")`, `UQCOST`, `CATALYST`, `SPLICE` + `U_KEY` | unique and power names | the unique / power is the rule; a payoff over "every POWER" is K1 |
| H8 | `statusRows`, `stSegN(g, "EXPOSED" ...)`, status keys on segments | status ids | identity: `state_id` equals the id for CORRODE, EXPOSED, STUN, WEAKENED, SEALED, JAMMED (no switch needed); TETHER, TRACED -> MARKED and BRITTLE -> WEAKENED, PLATING / THORNS / SHROUD / WALL -> GUARDED would merge ids that rules treat apart |
| H9 | `applyUq`, `DOK` (doctrine ids), `ROLEK`, `CLASS_ROLES`, `CLASSSYN` | class and doctrine ids | class is its own axis (`class`); CLASSSYN reads the card kind through K1 |
| H10 | `rewardPools`, `rollOffer` pools | card ids in pools | BUILT in C8 (v72-1, `rarity5Rule`): `rollOffer` with a context rolls the offer table (`offer_table.json`: fight type x tier -> rarity5 percents), then picks a card of that rarity from the class / neutral pool (class gate and families unchanged); `rewardPools` (the netrun-complete page: op, imp, impup, wpn, upg) lists pool KINDS, not card ids, and stays hand-written |
| H11 | `ARCHS`, `PLANS` step ids (`SQ[...]`) | corp plan step names | corp-side script, no player object |
| H12 | bot `CMP_BOT` pick lists (class cards, `domBuilds` `B.cards.includes(c.k)`) | card ids per build | the build IS the partner list (`builds.json`); family of the build is derived from it, so reading family back adds nothing |
