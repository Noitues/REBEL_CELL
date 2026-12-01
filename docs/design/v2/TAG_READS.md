# TAG_READS: where the page decides by a NAME of another object (TS-B, page v60-1)

Source: `tools/proto_web/campaign_auto.html`, found by sweeping the page for `.k===`, `.kd===`, `tags.includes`, `rl.includes`, `has("..")`, name sets
(`DISABLERS`, `AOE_CARDS`, `ROLE_*`, `CHAINS`, `SYN`, `DOCTRINE_*`, `STARTER_BIAS`, `TP`, `JUNKPRI`) and the bots. Check: `node tools/proto_web/export/tag_reads_check.js`
(proves every SAME row below by evaluating the name read and the tag read over every object the row can see; lists every DIFF row). The tables the tag
reads go through are `TAGDATA` in the page (fight tag -> family, raid role -> family, weapon type -> fire_pattern / damage_tags, status -> state_id); the exporter
`tags_derive.js` reads them from the page, so export and engine cannot disagree.

Verdict: SAME = the tag read selects exactly the objects the name read selects today (switched by lever `tagHooks`, default 1; 0 = name reads).
DIFF = a different set (NOT switched at either lever value; the objects that enter or leave are listed for a ruling). NO TAG = no tag of the schema selects the
set (the name IS the object, a text-only partner list, or a bot value): not a read of another object's tag, listed so the next drop knows.

Counts: SAME 13 rows (W1, R1, R1b, 8 chain groups, U1, K1), DIFF 10 rows (6 chain groups, U2, K2, K3, S1), NO TAG 12 rows (H1 to H12).

## SAME (switched by `tagHooks` 1)
| id | where (function) | reads today | tag read that replaces it | objects |
|---|---|---|---|---|
| W1 | `wCalc` (SILENT x2 / x3, HEAVY, AUTO volley, AKIMBO, SWARMTAC, TECH synergy), `synMatchW`, `gh` techOf (EMP), tab `tool` / `pickStarters` (synergy weapon type) | `WPN[k].tags.includes("AUTO" / "HEAVY" / "TECH" / "SILENT" ...)` | `wHas(tags, T)`: `fire_pattern` (AUTO HEAVY BUILD TECH) or `damage_tags` (EXPLOSIVE SILENT) of the weapon row (`TAGDATA.weapon_type_axis`) | 25 weapons x 6 tags |
| R1 | `wCalc` (v28 roles): `r.snipe`, `r.shredder`, `r.econ` | `rl.includes("SNIPE" / "SHRED" / "ECON")` on the item roles | `rolesFam(rl, family)`: HUNT / CORRODE / FLOW (`TAGDATA.raid_role_family`; the three roles are the only roles of their family) | every subset of the 10 roles |
| R1b | `wCalc`: `r.econ` | trait names SCAVENGER, INVESTOR and talent names HEAD, BANK, HAGGLE, PACK | roles of the operative's traits and talents (`ROLE_TR`, `ROLE_T`) that sit in family FLOW: the same 2 traits and the same 4 talents | 10 traits, 17 talents |
| C (8 groups) | `chainsReady` -> `grpHas` | chain group names a role: `[BOMBARD]`, `[SNIPE]`, `[SHRED]`, `[REDIRECT]`, `[SUPPORT]` (x1), `[SNIPE, BOMBARD]`, `[ECON]`, `[SLOW, BLOCK, SNIPE, BOMBARD, SHRED, REDIRECT, MEND]` | the crew's families against the families of the group: a group is read by family only when it is family-exact (every role of a family it names is in the group) | 1024 role sets per group |
| U1 | `resolveRound` `dmgOf` (TANK talent) | `u.k === "H" \|\| u.k === "R"` | enemy `armor > 0` (`enemies.json` `armor`; Heavy 1, Riot 2) | 10 units |
| K1 | `TK` `cost0` / `costNote` (HACKER class synergy: MARK cards cost less), `play` (GUNNER: first CHAIN card), EXPLOIT / MOMENTUM (`s.kinds`), POWER reads in `cost0`, `why`, `play`, `up2Cost`, `afterPlay`, `rollOffer`, `rollPowers`, `transformPool`, SYSCALL | `kd === "MARK" / "CHAIN" / "POWER"` and `s.kinds.MARK / CHAIN` | `famIs(kd, family)`: `TAGDATA.fight_tag_family` (MARK -> HUNT, CHAIN -> MOMENTUM, POWER -> RIG; one fight tag per family) | 180 cards |

## DIFF (stay on the name read at both lever values; ruling needed)
| id | where | name read | tag read would be | enters / leaves |
|---|---|---|---|---|
| C: HELD group x3 | `chainsReady`: HELD + BOMBARD, PIN + SNIPE (group `[SLOW, BLOCK, REDIRECT]`), REDIRECT + HELD (group `[BOMBARD, SNIPE, BLOCK]`) | role BLOCK | family GUARD | ENTER: DRONE (device, MEND), MENDER (talent, MEND): a mender would count as a block |
| C: BLOCK + MEND | `chainsReady` groups `[BLOCK]` and `[MEND]` | roles BLOCK, MEND (two roles) | one family GUARD for both | `[BLOCK]` gains DRONE, MENDER; `[MEND]` gains NAIL, CHARGE, BARRIER, WIRE, BULWARK, BARRICADE, FORT, DEMO: the chain would fire with a block and no mender (the chain is defined by the two roles) |
| C: SHRED + ANY | `chainsReady` group `[SNIPE, BOMBARD, SLOW, BLOCK, DAMAGE]` | role DAMAGE (a plain gun) | DAMAGE has no family (colorless) | LEAVES: every crew whose only matching item is a plain gun; ENTERS DRONE, MENDER via GUARD |
| U2 | `dmgOf` (SKEET talent) | `u.k === "B" \|\| "D"` | speed FAST or layer FLYING | ENTERS: E (EMP Drone, flying) |
| K2 | `TK.DISABLERS` (ROOT ACCESS draw, SNARE weak) | SCRAMBLE DISARM SPOOF LOCKDOWN STALL SIGNALLOSS FLATLINE | family JAM (fight tag DISABLE) | ENTERS SOFTSPOT, DEADLOCK, CORDON; LEAVES SCRAMBLE, DISARM, STALL (names with no card row) |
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
| H10 | `rewardPools`, `rollOffer` pools | card ids in pools | the offer table (gap C8, `rarity5Rule`) |
| H11 | `ARCHS`, `PLANS` step ids (`SQ[...]`) | corp plan step names | corp-side script, no player object |
| H12 | bot `CMP_BOT` pick lists (class cards, `domBuilds` `B.cards.includes(c.k)`) | card ids per build | the build IS the partner list (`builds.json`); family of the build is derived from it, so reading family back adds nothing |
