# Tag template for every power grower (designer item A.3, 2026-11-30)

**Status: breadth template, designer answers 1-7 applied (2026-11-30); v1.2 (2026-12-02) and v1.3 one vocabulary (2026-12-06) in `ADDENDUM_v1_1.md`.** It names the axes, the values, which object types carry which axes and the hook
vocabulary. It adds no content and changes no numbers. Depth (filling each cell with objects, then balance) is built on
it afterwards by the prototype session, routed by the port coordinator. Machine-readable copy: `data/tag_template.json`.
The designer answered `QUESTIONS.md` 1-7 on 2026-11-30 (DECISIONS); the answers are written in here.

Built from: the StS structure (`STS_AUDIT.md`), our current tags (`OUR_INVENTORY.md`), designer rulings B (talents and
doctrines act in raids AND netruns; implants may act in raids), C (template breadth first), D (raid weapon ideas: target
type, armor / penetration, area, status), K5 / T1 (identity and bounds per object type), K6 (5 rarity tiers), R3 (raid
roles as rock-paper-scissors with more than 3 types).

## 1. Principles (taken from the StS audit)

1. **Every tag is hookable.** A value goes on an object only if some other object can read it. Labels nothing reads are
   either given readers or deleted (37 orphans today).
2. **Payoffs name a tag, not a card.** "Partners: X, Y" stays as a hint for players and bots; the rule reads the tag.
3. **One family vocabulary across both modes.** A netrun tag and a raid role that do the same job share one family, so a
   talent, doctrine or implant can say one thing that works in both (ruling B).
4. **Each family has makers and readers** (setup and payoff), at roughly 3:1 to 1:2, and one family-wide scaler.
5. **Small, fixed hook vocabulary** (section 5): new objects pick from it; a new verb needs a ruling.
6. **Rarity is a reward axis**, not a hook axis (K6 table decides offers).

## 2. The axes

### A. Identity axes (every power grower)

| axis | values | notes |
|---|---|---|
| `object_type` | card, unique, implant, talent, weapon, weapon_rider, mod, device, trait, trait_synergy, chain_seam, raid_relic, site_asset, cell_doctrine, class, **assist** (designer P2, section 9) | corp-side types in D |
| `scope` | NETRUN, RAID, CAMPAIGN, BOTH | ruling B: talent and cell_doctrine must be BOTH; implant NETRUN or BOTH |
| `rarity` | COMMON, UNCOMMON, RARE, EPIC, UNIQUE (K6) + STARTER | talents use `tier` instead |
| `tier` (talents) | SIGNATURE, MAJOR, MINOR, SEAM | T1 framing decided by the prototype session |
| `class` | FIXER, GUNNER, HACKER, SAPPER, NEUTRAL | a pool gate **and** a hookable tag (e.g. "per HACKER in the crew") |
| `family` | 1-2 of the 12 families (B) | the main hook axis, both modes |
| `price` / `cost` | energy cost (cards), credits (shop items), raid cost (weapons, devices, mods) | numbers stay in levers |

### B. The 12 families (cross-mode tags) (designer: A)

**v1.3 (designer 2026-12-06): one vocabulary in both modes.** The family words below are the four-wedge words, raids
included (the old template word in brackets). FLOW and INTEL are the ENERGY and DRAW pools, not build families; HAYWIRE and
DRAIN join. Elsewhere in this document an old family word reads as its new one. Rename table and new states:
`ADDENDUM_v1_1.md` section 7; data: `data/tag_template.json` and `data/tag_status_sheet.json`.

Each family has a netrun face (the current fight tag) and a raid face (a raid role, existing or new). A family-wide
scaler is the thing payoffs count.

| family | netrun face (today's tag) | raid face (role) | what it does in both | its scaler (counted by payoffs) |
|---|---|---|---|---|
| REFLECT (was GUARD) | BLOCK: guard, plating, thorns | BLOCK + MEND: barricades, walls, repair | stop and punish the push | guard / barricade hp |
| JAM | DISABLE: weaken, stun, jam, wall | SLOW: jam, tar, stun, freeze, foam | switch enemy actions off, hold them | jam stacks / held units |
| VIRUS (was CORRODE) | VIRUS: virus, corrode, exposed | SHRED: strip armor, melt, burn **[new: BURN]** | damage that grows over time / softens | virus / burn stacks, EXPOSED |
| BLAST | SPLASH: neighbors | BOMBARD: splash, blast, cluster | area | units / segments hit |
| MARK (was HUNT) | MARK: marks, execute | SNIPE: single target, execute, priority | pick one, kill it | marks / priority targets |
| DELAY (was FUSE) | DELAY: charges in N turns | TRAP: mines, delayed strike, orbital beacon **[new role]** | set now, pay later | charges / armed traps |
| AIM (was STEER) | POINTER: move the corp spin | REDIRECT: gate, lure, pull, knockback | move where the enemy acts | moves / redirected units |
| ENERGY (pool) (was FLOW) | ENERGY: energy, refunds | ECON: credits, interest, discounts | resource now | energy / credits |
| DRAW (pool) (was INTEL) | DRAW: payloads, recycle | SUPPORT: reach, spotting, peek | more options, more reach | cards drawn / reach granted |
| HOT (was SURGE) | FIRE: segments fire again, FOCUS | RATE: shots, actions per tick, chain lightning **[new role from DAMAGE]** | more activations | fires / shots |
| FOLLOW-UP (was MOMENTUM) | CHAIN: on take, keep going | ON-KILL chains: extra shot on kill, kill pay | win one, win the next | takes / kills this turn or round |
| REWIRE (was RIG) | POWER: rules that last the fight | KIT: slots, stars, merges, traits | permanent upgrades of the machine | powers in play / stars / slots |
| HAYWIRE (new, v1.3) | HAYWIRE: a corp wedge's action lands on both neighbors, whoever owns them | - (netrun only today) | turn their actions on their own side | haywire actions / corp-on-corp damage |
| DRAIN (new, v1.3) | DRAIN: heals hurt foes, hits heal, wedges spend their own health | - (netrun only today) | health is a weapon | health drained / paid |

`DAMAGE` stays as the raid "colorless" role (plain damage, no family), like StS colorless cards.

### C. Damage and weapon tags (designer answer 3, 2026-11-30)

Three separate things, each hookable: what the damage **is** (type), how it **behaves on a hit** (damage tags), and
how the weapon **fires** (fire pattern). A hit has exactly one type and any number of tags.

**Damage type** (one per hit; the element)

| type | is | strong vs | weak vs | its state | family it feeds | netrun face |
|---|---|---|---|---|---|---|
| KINETIC (normal) | bullets, blades, slugs | unarmored INFANTRY | ARMOR (cut per hit) | - | none (colorless) | a payload hit |
| ENERGY | lasers, plasma, arcs | ARMOR (ignores it) | SHIELD (absorbs more) | EXPOSED (melt) | HUNT / SURGE | turret / node fire |
| BURN | thermite, flame | INFANTRY, groups | ROBOT | BURNING (ticks) | CORRODE | (fire tick) |
| CRYO | freeze rounds, coolant | FAST | VEHICLE | SLOWED → FROZEN | JAM | stun / delay a protocol |
| SONIC | resonators, shock | SHIELD, RANGED (shatters shots), SWARM | ARMOR | STUN | JAM / BLAST | disable |
| VIRUS (corruption) | code, nanites, EMP-borne malware | ROBOT, VEHICLE, devices | INFANTRY | CORRUPTED (ticks, spreads) | CORRODE | virus (exists) |

Considered and folded: EMP is ENERGY + the DISRUPT tag (it breaks shields and stops machines); acid / toxin is BURN or
VIRUS (no seventh type); explosive is a tag, not a type (below). The netrun already splits damage into payload, area,
fire and virus (ADAPT reads those), so the same words work in both modes.

**Damage tags** (any number per hit; how it lands)

| tag | does | today |
|---|---|---|
| PIERCE | passes through SHIELD (designer: "how damage is affected by shields") | new |
| AP (armor-piercing) | ignores ARMOR | AP ROUNDS, Pulse Lance, BREACHER |
| EXPLOSIVE | area on impact (the cell, or a radius) | weapon type today; becomes this tag |
| LINE | continues down the lane through every unit | Pulse Beam, OVERPENETRATION |
| CHAIN | jumps to the next nearest unit | new (tesla) |
| SPLIT | divides its shots across fast or flying targets | new (micro-missiles) |
| INDIRECT | arcs over walls and blockers | Mortar Tube |
| DELAYED | lands N ticks later | new (orbital beacon) |
| TRAP | fires on contact | mines, claymore |
| DISRUPT | stops a ROBOT / VEHICLE / device for a tick; breaks shield | new (EMP) |
| KNOCKBACK | pushes the unit back N cells | KNOCKBACK synergy |
| DOT | the damage repeats each tick (BURN, VIRUS carry it) | CORRODE, virus |
| SILENT | no noise, no reveal | weapon type today |

**Fire pattern** (weapon type; the trait-synergy key): AUTO (many small shots), HEAVY (few big), RAMP (grows on the same
target), ALPHA (big first shot), BUILD (places a wall / object), TECH (jams, tricks). EXPLOSIVE and SILENT move to the
tag list; the existing synergies that name them keep working because they read the tag.

| axis | values | notes |
|---|---|---|
| `delivery` | DIRECT, PLACED (a wall / object), AURA (passive area), + the INDIRECT / DELAYED / TRAP tags | |
| `range_band` | NEAR, MID, FAR (+ reach shape: row, diamond, ring) | exists today |
| `position` | CROSSING, ALONE, LINKED (next to an operator), DUG_IN, NO_GO, FRONT | read by traits, talents, doctrines |

### D. Enemies (designer answer 2, 2026-11-30)

An enemy is **one body + one value from each behavior pair + defense numbers**. Any pair not listed takes its default
(first value), so a unit's card lists only what is unusual about it. Growers read any of these as `IF_TARGET`.

**Body** (what it is; decides which damage types hurt): INFANTRY, VEHICLE, ROBOT, BOSS.

**Behavior pairs** (default first)

| pair | values | what it changes | the answer it invites |
|---|---|---|---|
| speed | NORMAL / FAST / SLOW | cells a tick | CRYO, jams, barricades vs FAST; burst vs SLOW |
| layer | GROUND / FLYING | flies over barricades, mines, tar | flak, SPLIT, anti-air mods |
| reach | MELEE / RANGED | shoots operatives from range | SONIC, decoys, cover, outrange |
| approach | DIRECT / STEALTH | hidden until within N cells or revealed | spotters, NODE intel, AURA, TRAP |
| entry | FRONT / FLANK | enters behind the line | rear guard, LINKED positions |
| focus | OBJECTIVE / OPERATIVES / DEVICES | what it attacks: walks to the site, hunts operatives, smashes devices | decoys, armor vs suppression, cheap devices |
| group | SOLO / SWARM | comes in packs, splits on death | EXPLOSIVE, CHAIN, SONIC |

**Defense numbers**: ARMOR n (cuts each KINETIC hit by n), SHIELD n (a pool that absorbs hits first; PIERCE passes it,
SONIC and DISRUPT break it), HP.

**The enemy list today, re-described** (behavior unchanged; only the words are new; non-default values only):

| unit | body | behaviors | defense |
|---|---|---|---|
| Trooper | INFANTRY | (all defaults) | - |
| Bike | VEHICLE | FAST | - |
| Drone | ROBOT | FLYING | - |
| EMP Drone | ROBOT | FLYING, RANGED, focus OPERATIVES (TECH holders) | - |
| Flanker | INFANTRY | RANGED, FLANK, focus OPERATIVES | - |
| Heavy | INFANTRY | (defaults) | ARMOR 1 |
| Riot | INFANTRY | (defaults) | ARMOR 2 (a SHIELD candidate) |
| Sniper | INFANTRY | RANGED, focus OPERATIVES | - |
| Mortar | VEHICLE | RANGED (INDIRECT), focus OPERATIVES | - |
| Wrecker | VEHICLE | focus DEVICES | - |
| HQ boss abilities | BOSS | per ability (section 9) | per ability |

Empty combinations the depth pass can fill: STEALTH (none today), SLOW (none), SWARM as a unit tag (today only the
SWARM doctrine splits Heavies), FLYING + SWARM, ROBOT + FLANK, any SHIELD unit.

| axis | values | today |
|---|---|---|
| `target_state` (raid statuses) | JAMMED, SLOWED, FROZEN, HELD, BURNING, CORRUPTED, EXPOSED, MARKED, PULLED, KNOCKED, DISRUPTED, STUNNED, REVEALED, HURT, LOW_HP | JAMMED, HELD, EXPOSED, HURT, LOW_HP exist |
| `segment_type` (netrun) | CACHE, CORE, FIREWALL, ICE, NODE, RELAY, SPAWNER, TURRET | exists; the netrun body |
| `segment_state` (netrun statuses) | MARKED, INFECTED (virus), CORRODE, EXPOSED, WEAKENED, STUN, SEALED, CHARGED (a bomb), GUARDED, JAMMED | exists |

### E. Netrun card axes

| axis | values | change |
|---|---|---|
| `card_kind` | keep ATTACK, POWER, POS (move); fold the 10 family-named kinds into `family` | kinds that only restate the family go (designer: A) |
| `keyword` | EXHAUST, INNATE, RETAIN, ONE_PER_CELL, JUNK, UNPLAYABLE, AREA (v1.2: area payloads; combos read it, not card names) | add readers: "whenever you exhaust", "per exhausted payload" |
| `target` | none, corp, corp+virus, ours, adjacent, direction | as today |
| `cost` | 0, 1, 2, 3, X | X exists; 0-cost becomes hookable |
| zone | hand, draw, discard, exhaust | add exhaust-zone and draw-zone readers |
| `lifetime` | DECK (kept for the run, default), FIGHT (gone when the fight ends), TURN (gone at end of turn) | fight-scoped cards: created payloads, corp junk, the Triage boss's triage cards, the Helix boss's mutation cards (coordinator relay, HQ_BOSSES game-v2 2a01c9daa) |
| `origin` | REWARD / STARTER (yours), CREATED (made by your own card or item), CORP (put in by the corp: junk, boss cards) | readers: "per created payload", "whenever a corp card enters your deck", SWEEP-style answers |
| `enters` | DRAW (shuffled in), DISCARD, HAND, EXHAUST | when and where a fight-scoped card arrives: triage cards shuffle into DRAW at fight start; mutation cards go to DISCARD at each phase change; junk by its own rule. Trigger ON_CARD_ENTERS(origin, zone) |

**Delayed charges on both sides (FUSE family).** A delayed charge is a state on a wedge or a cell with a countdown and a
set value; when it ends it resolves against the target's defense: today your DELAY charges (TIME BOMB, SLOW BURN) and,
in the HQ Bloom boss, the corp's **buds** ("exactly like a timebomb: a set value of damage, and if it overcomes our
wedge, take it over"). Template words for both sides: state `CHARGED(n turns, value, owner)`; triggers ON_CHARGE_SET,
ON_DETONATE; filter IF_CHARGED(owner); counters read by the other side: kill or defuse the charge first, or raise
defense + integrity above its value (GUARD family). So FUSE has makers on both sides and GUARD is its natural answer;
a corp FUSE ability tags itself `punishes: low wedge defense` for the boss balance check (section 9).

### F. Campaign axes

| axis | values |
|---|---|
| `campaign_tag` | CREW (bench, XP), INFO (route, rewards, previews), WAR (sites, HQ, raids) |
| `site` | tier 1-3, claimed / lost, HQ; heat 0-100 |
| `run_event` | reward page, shop, rest, netrun start / end, raid start / end, site claimed / lost, level-up, merge |

## 3. Which object type carries which axis

C = carries, R = reads (hooks on), - = no. "1" = exactly one value, "1-2" = one or two.

| axis | card | unique | implant | talent | cell doctrine | weapon | mod | device | trait | trait syn. | seam | relic | site asset | class | assist |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| scope | NR | NR | NR / BOTH | **BOTH** | **BOTH** | RD | RD | RD | RD | RD | RD | RD | RD | BOTH | BOTH (every fight) |
| rarity / tier | C | UNIQUE | C | tier | - | C | C | C | - | - | - | C | - | - | C |
| class | C (pool) | C | R | C (sig.) | - | C (bias) | - | C (sig.) | C (sig.) | - | - | - | - | C | C (the benched operative's) |
| family | C 1-2, R | C 1, R | C 1, R | C 1, R | C 1, R | C 0-2 | C 0-1, R | C 1 | C 1, R | R | R (2) | C / R | C | C 2 | C 1 |
| weapon_type | - | - | R (BOTH) | R | R | C 1-2 | R (fits) | - | R | R | - | R | - | C (affinity) | - |
| damage_type | - | - | R | R | - | C 1 | C (converts) | C | R | R | - | - | - | - | C |
| damage_tags | C (target) | - | R | R | - | C 0-3 | C (adds) | C | R | R | - | - | - | - | C |
| delivery | - | - | - | R | - | C | - | C | R | - | - | - | C | - | - |
| range_band / position | - | - | R (BOTH) | R | R | C (reach) | C | C | R | R | R | - | C | - | - |
| enemy body / behaviors / defense | - | - | R | R | R | R (strong vs) | R | R | R | R | - | - | R | - | R |
| target / segment state | C (applies), R | R | R | C, R | R | C (applies), R | C, R | C, R | R | R | R | - | C | - | C |
| card_kind / keyword / cost / zone | C | C | R | R (BOTH) | R | - | - | - | - | - | - | - | - | R (passive) | R |
| campaign_tag / run_event | - | - | R | R | C, R | - | - | - | - | - | - | R | - | - | C (restock at shop) |
| boss_ability | - | - | R | R | R | R | R | R | - | - | - | - | R | - | R |

## 4. Identity and bounds per object type (T1, K5, T4)

Sizes are a share of a reference output (netrun: the starter attack; raid: the median shooter, 3 damage a tick). The
designer's own numbers are marked (designer); the rest are proposals for the prototype session to measure.

| object type | identity (one line) | bounds |
|---|---|---|
| card | one family action for energy; the deck is the build | 50-100 % of the starter attack; a rare may pay for a setup, ≤ 150 % |
| unique | the capstone rule of one family, with a cost (junk) | one rule change; at most 1 per campaign today |
| implant | one trigger or one rule on a family; NETRUN only (fights, bench, street; raid halves removed, Q7 2026-12-02) | 6-10 per operative lifetime, 1-3 per netrun, the most expensive shop item (designer T4) |
| talent | an operative's growth on its family; works in both modes | active 50-100 %, bench 5-10 % (designer K5); signature = class core (T3: 2-3 per class) |
| cell doctrine | a cell-wide rule on a family or campaign tag, both modes, placed once | 10-25 % on one number, or one rule |
| weapon | the raid damage source: type x kind x shape x delivery, strong vs 1-2 target kinds | 50-150 % of the median shooter by cost; star step 50-100 % |
| weapon rider (star 3 / 4) | one rule unlocked by merging | one rule per star |
| mod | converts or extends a weapon (kind, shape, reach, vs a target kind) | ≤ 50 % of the weapon |
| device | placed effect on the path (trap, wall, aura, redirect) | one job, one target kind or state |
| trait | an operative's fixed personality: position / family / weapon type | 25-50 % in its condition |
| trait synergy | trait x weapon type payoff | x2 class, condition-gated |
| chain seam | two families on one operative's wheel | +1 per seam, ≤ 3 (today) |
| raid relic / site asset | site- or raid-level rule | one rule |
| class | starting pool, 2 families, weapon affinity | - |
| assist (designer P2) | a benched operative's one-time help in a fight (netrun or raid), like an StS potion; restocked by paying at a shop | one use per fight; 5-10 % bench scale is K5 for passives, an assist is a burst: one card-sized effect (50-100 % of the starter attack) |

## 5. Hook vocabulary (the verbs)

Every effect is `[trigger] [filter*] verb [scaler]`. New content must use these; a new verb needs a ruling.

**Triggers (when).** Both modes: ON_FIGHT_START / ON_RAID_START, ON_TURN_START / ON_ROUND_START, ON_TURN_END /
ON_ROUND_END, ON_FIRST (first N per turn / round / fight), ON_EVERY_NTH, ON_APPLY(state), ON_STATE_EXPIRES(state),
ON_DAMAGE_TAKEN, ON_BLOCKED (guard blocks / barricade smashed), ON_LOSE (segment lost / site lost / operative down).
Netrun: ON_PLAY(family | kind | keyword | cost), ON_TAKE, ON_DRAW, ON_EXHAUST, ON_DISCARD, ON_SHUFFLE, ON_POINTER_LANDS,
ON_FIRE, ON_ASSIST_USED (bench; v1.2, was campaign). Netrun street (v1.2): ON_NODE_ENTER(node kind), ON_STREET_REWARD(take | skip). Raid: ON_PLACE, ON_SHOT / ON_FIRST_SHOT, ON_HIT(damage type | tag), ON_KILL(body | behavior), ON_SMASH, ON_UNIT_ENTERS
(range | cell), ON_REDIRECT. Campaign: ON_REWARD (campaign rewards only), ON_SHOP, ON_LEVEL_UP, ON_MERGE, ON_SITE_CLAIMED / LOST, ON_HEAT.

**Filters (only if).** IF_FAMILY(x) of the source; IF_TARGET(body | behavior)(x); IF_TARGET_STATE(x); IF_DEFENSE(armor >= n,
shielded); IF_SEGMENT_TYPE(x); IF_CLASS(x) (holder or crew); IF_WEAPON_TYPE(x); IF_DAMAGE_TYPE(x) / IF_DAMAGE_TAG(x);
IF_POSITION(x) / IF_RANGE(x); IF_COUNT(x) >= n; IF_LOW(hp / integrity <= n); IF_SCOPE(netrun | raid) (the switch that
lets one BOTH effect pick its face).

**Scalers (how much).** PER_COUNT(x in hand / deck / exhaust / field / crew / wheel / played this turn / killed this
round); PER_STACK(state); PER_STAR / PER_LEVEL; EQUAL_TO(x); X_COST; RAMP (per consecutive hit on the same target,
resets on switch); MULTIPLY (x1.5, x2); PERMANENT (this object grows by n each time, for the run).

**Verbs (what).** DAMAGE, APPLY(state), GAIN(resource), DRAW / CREATE(card), MOVE(enemy | pointer), BLOCK / PLACE,
REPEAT (fire again, replay), CONVERT (count x as y: virus ticks count as hits, jammed counts as held), MODIFY_RULE
(keep, extend, double, cost less, reach +), SPREAD (state to neighbors).

**Corp side uses the same words**, so counters are readable: a corp doctrine is a mix of bodies and behaviors; an enemy status is
a `target_state`; `raid_counter` rows become "enemy body or behavior x answered by family / damage type / tag".

## 6. Ruling B in the template

- `scope = BOTH` objects state **one family effect** that has a face in each mode, using `IF_SCOPE` only where the faces
  differ (designer: A). Example of the shape (not content): "JAM family: your jams last 1 longer" reads as DISABLE duration
  +1 in a netrun and jam ticks +1 in a raid.
- Talents (48) and cell doctrines (7) are BOTH. Today 1 talent and 0 doctrines are.
- Implants (designer answer 6): NETRUN by default; about a third become BOTH with a raid half on the same family; and
  implants may also power **assists** (sideline help). The implant is the flexible "defer power" object: the player
  spends credits or a reward now to get power later in a raid, an assist, or a future netrun. Template slot:
  `implant.applies_to` = NETRUN, RAID, ASSIST (one or more), plus the triggers ON_ASSIST_USED and ON_RAID_START.
  **Superseded (2026-12-01 scope, 2026-12-02 Q3 / Q7):** implants are NETRUN only, acting in fights, on the bench
  (ON_ASSIST_USED) and on the street (ON_NODE_ENTER, ON_STREET_REWARD); raid halves are removed. See ADDENDUM_v1_1 section 6.
- Bench effects (K5) are BOTH too: 5-10 % in either mode.

## 7. Ruling D in the template

The designer's 20 weapon ideas, placed on the axes (ideas, not content; names are the designer's examples):

| idea | family | fire pattern | damage type | damage tags | strong vs (body / behavior / defense) | applies |
|---|---|---|---|---|---|---|
| auto-turret | SURGE | AUTO (PLACED) | KINETIC | - | INFANTRY, FAST | - |
| sniper nest | HUNT | HEAVY | KINETIC | AP | BOSS, ARMOR | MARKED |
| flak cannon | BLAST | HEAVY | KINETIC | EXPLOSIVE | FLYING | - |
| railgun | HUNT | HEAVY | ENERGY | LINE, PIERCE | ARMOR, SHIELD, lines | - |
| shotgun barricade | GUARD / STEER | BUILD | KINETIC | KNOCKBACK | INFANTRY, MELEE | KNOCKED |
| siege mortar | BLAST | HEAVY | KINETIC | EXPLOSIVE, INDIRECT | SWARM behind walls | - |
| micro-missile pod | BLAST / SURGE | AUTO | KINETIC | EXPLOSIVE, SPLIT | FAST, FLYING | - |
| thermite | CORRODE | - | BURN | TRAP, DOT | INFANTRY, SWARM | BURNING |
| cluster bombs | BLAST | HEAVY | KINETIC | EXPLOSIVE | VEHICLE groups | - |
| proximity mines | FUSE | BUILD | KINETIC | EXPLOSIVE, TRAP | GROUND, MELEE | - |
| cryo | JAM | TECH | CRYO | - | FAST | SLOWED, FROZEN |
| sonic | JAM | TECH | SONIC | - (AURA) | RANGED, SHIELD, SWARM | STUNNED |
| EMP | JAM | TECH | ENERGY | DISRUPT | ROBOT, VEHICLE, SHIELD | DISRUPTED |
| gravity well | STEER | TECH | - | - (PLACED) | SWARM, FLYING | PULLED |
| riot foam | JAM / GUARD | BUILD | - | TRAP | INFANTRY, GROUND | HELD |
| tesla | SURGE | TECH | ENERGY | CHAIN | SWARM, ROBOT | - |
| prism laser | HUNT | RAMP | ENERGY | - | BOSS, SLOW | - |
| microwave | CORRODE | TECH | ENERGY | LINE | ARMOR, INFANTRY | - |
| plasma | CORRODE | HEAVY | ENERGY | AP | ARMOR | EXPOSED (melt) |
| orbital beacon | FUSE | ALPHA | ENERGY | EXPLOSIVE, DELAYED | BOSS, SLOW groups | - |

A VIRUS weapon is the gap in the list (CORRODE family vs ROBOT / VEHICLE). Every idea lands on template values; the
new values it needs are TRAP and RATE (roles), RAMP and ALPHA (fire patterns), the damage types and tags, the
STEALTH / SLOW / SWARM behaviors, SHIELD, and the BURNING / FROZEN / PULLED / DISRUPTED / STUNNED / MARKED states.

## 9. Assists and HQ bosses (designer, HQ boss pitches round 1 feedback, P2, 2026-11-30)

**Assist = a power-grower object type.** A benched operative gives a one-time assist in every fight (netrun and raid),
like a potion in Slay the Spire: one use, and you pay at a shop to get it back.

| axis | value for an assist |
|---|---|
| `object_type` | ASSIST |
| `scope` | NETRUN (designer 2026-12-01; was BOTH) |
| `class` | the benched operative's class (its family pair sets which assists it can give) |
| `family` | 1 (the hook other items read: "when you use a JAM assist ...") |
| `rarity` | as K6; it may grow with the operative's level |
| `uses` | 1 per fight; restock trigger `ON_SHOP` (paid) |
| hooks it can read / be read by | ON_ASSIST_USED (netrun trigger, v1.2), PER_COUNT(assists left), IF_BENCHED (filter) |

This replaces the "consumable" slot of the first draft (old question 7). Bound: one card-sized burst (50-100 % of the
starter attack, or one rule for one turn / round); bench passives stay at K5's 5-10 %.

**HQ bosses: 3+ bosses, one picked at random at campaign start; each held tier 3 site switches off one boss ability.**
Builds must not count on one boss. Template consequences:

- New corp-side axis `boss_ability`: each boss ability carries the same tags as everything else (body,
  behaviors, `defense`, the `damage_type` it deals, the `segment_state` / `target_state` it uses or is immune to, the family it
  punishes). Growers read those tags, never a boss by name, so a build reads "shielded" or "jams you", not "boss 2".
- `ON_SITE_CLAIMED (tier 3)` is the campaign trigger that switches an ability off; items may read "abilities switched
  off" as a count (a breadth slot; content decides whether any item does).
- **Boss balance target (designer answer 7):** "each boss defeatable on average across all builds equally, but not by
  every build equally". So the depth-pass gate is: (a) the mean win rate over the reference builds is about equal for
  every boss (within a band the prototype sets); (b) a single build may be strong against one boss and weak against
  another; (c) reference builds are a **primary family plus supplemental picks** (StS shape: a main archetype and a few
  off-family answers), and every boss's counter-tags have at least one supplemental answer somewhere in the reward pool
  of the families it punishes. Not required: every family answering every boss.

## 8. What implementing it means (for routing, not done here)

1. Data: add `family`, `scope`, `damage_type`, `damage_tags`, `fire_pattern`, `body`, the behavior pairs and `defense` fields to the
   export rows (prototype) and the matching minimal schema fields (port, `scripts/data/`, logged in DECISIONS).
2. Ops: add the hook verbs that are missing (section 5) as op-vocabulary entries; retire card-name partner hooks.
3. Census: rerun `our_inventory.py` (or a port of it to `tools/proto_web/balance/`) after each content pass; the gate
   is "no ORPHAN, no UNANSWERED, every object at verdict OK".
