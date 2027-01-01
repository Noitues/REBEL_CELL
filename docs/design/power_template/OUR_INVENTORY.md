# Our power growers: tags, states and hooks today (designer item A.2, 2026-11-30)

Source: the prototype export `tools/proto_web/export/data/*.json` at game-v2 4356c8853 (V58e), as merged into the port
at e64d6de08. The port's `content/b/` is generated from the same export by `tools/import_b/import_b.gd` (card 180,
implant 53, talent 32, talent_wheel 16, unique 14, cell_doctrine 7, trait 18, trait_synergy 14, device 11, mod 11,
chain 7, class 4, relic 5), so it holds the same objects. Read-only: nothing in content, scripts or the export changed.

Script: `D:/rc_tmp/sts_codex/scripts/our_inventory.py` (reads the export; writes the tables below).
Tables: `data/our_objects.csv` (one row per object: carried tags, produced states, hooks, partners, reference builds,
verdict) and `data/our_tag_census.csv` (one row per tag: carriers, producers, hookers, corp-side carriers, status).

How the read works. A **carried** tag is a field on the object (a card's `builds`, a weapon's `roles` and `type_tags`).
A **produced** state is what its ops make (a `virus` op makes VIRUS, an `r_act jam` makes JAMMED). A **hook** is an op
that reads a tag or state: a condition (`if seg_marked`), a selector (`corp_infected`), a count (`status_stacks FOCUS`),
a trigger (`on: take`), a rule mod of that tag (`chain_keep`), or a raid field that filters a target (`tank_dmg`).
This is what the engine keys on, so it is stricter than the V58a audit's keyword read of the text (that audit counts
"names", this one counts "reads"). Card "Partners:" lines are counted apart, as **named** links.

## 1. The power growers

| object type | n | scope | carried axes today | rarity / tier | class |
|---|---|---|---|---|---|
| card | 160 (+6 junk, +14 unique cards) | netrun | fight tag (`builds`, 1-2), kind (13), archetype (5), target (6), cost, exhaust / innate / one-per-cell | common 66, uncommon 58, rare 33, start 3 | 4 classes (1-3 each) or neutral 41 |
| unique (capstone power) | 14 | netrun | fight tag (12) or CLASS (2) | unique | one class each |
| implant | 53 | **netrun only** | fight tag (`build`), spike | common 16, uncommon 30, rare 7 | none |
| talent (old list) | 32 | **raid only** (COMBO also netrun) | raid role (wheel tag) | major 24 + 8 old signatures | 8 name a class in text |
| talent (wheel) | 16 | raid only | raid role, tier | signature 4, minor 11, seam 1 | signatures: one class each |
| weapon (+ star 3 / 4 riders) | 25 | raid | weapon type (6), raid role (0-2), cost | common 8, uncommon 14, rare 3 | starter bias for 0-2 classes |
| mod | 11 | raid | raid role (7 of 11 have none) | common 4, uncommon 4, rare 3 | none |
| device | 11 | raid | raid role, "device" | common 4, uncommon 6, rare 1 | signature for 4 |
| trait | 18 | raid | raid role (role table) | - | class signature for 13 |
| trait synergy | 14 | raid | (none: it reads a weapon type and a trait) | - | - |
| chain seam | 7 | raid | (none: it reads two role groups) | - | - |
| raid relic | 4 | raid | (none) | - | - |
| site asset (emplacement) | 6 | raid | (none) | - | - |
| cell doctrine sticker | 7 (1 combo) | 1 netrun, 2 raid, 4 campaign; **0 both** | campaign tag (CREW, INFO, WAR) | sticker / combo | - |
| class | 4 | both | netrun archetype, 2 raid roles, weapon types | - | itself |

Not growers but hook targets: corp units (10, raid), corp doctrines (8 wave mixes), corp segment types (8, netrun),
statuses (25), junk cards (6), the raid mix / counter tables.

## 2. Tag axes we have

| axis | values | carriers | who reads it |
|---|---|---|---|
| fight tag (netrun "build") | BLOCK CHAIN DELAY DISABLE DRAW ENERGY FIRE MARK POINTER POWER SPLASH VIRUS | cards, uniques, implants | its *state* is read (marks, virus, charges, guard...), the label itself only through the build's own cards |
| card kind | ATTACK 61, POWER 26, BLOCK 11, MARK 9, CHAIN 9, DRAW 9, POS 9, DELAY 8, FIRE 8, DISABLE 7, SPLASH 6, VIRUS 6, ENERGY 5 | cards | **1 reader** (MARK); POWER read as "power in play" |
| card archetype | engine, chain, control, virus, start | cards, classes | nobody |
| class | FIXER GUNNER HACKER SAPPER (+ neutral) | cards, uniques, talents, traits, weapons, devices | pool gates only; no effect reads it |
| keyword | EXHAUST 37, SPIKE 6, INNATE 1, ONE_PER_CELL 1 | cards, implants | nobody |
| raid role | BLOCK BOMBARD DAMAGE ECON KIT MEND REDIRECT SHRED SLOW SNIPE SUPPORT | weapons, devices, mods, traits, talents | minors (+1 per same-tag talent), chain seams, a few fields |
| weapon type | AUTO BUILD EXPLOSIVE HEAVY SILENT TECH | weapons | trait synergies, 3 talents, SILENT multiplier |
| damage kind | PIERCE_ARMOR (7), PIERCE_LINE (2) | weapons, talents, synergies | nobody |
| damage shape | AREA (splash / blast) | 15 producers | 10 readers |
| target state (raid) | JAMMED, HELD, EXPOSED, HURT, LOW_HP | jams, tar, slick, knockback, shred | OVERRIDE, COIL, BLACKOUT, OPPORTUNIST, seams, EXEC |
| target kind (raid) | FAST_AIR, ARMORED, CROWD, LEAD_UNIT | **corp units only** | SKEET / Flak Rounds, TANK / Tungsten, RESONANCE, POINTMAN |
| range band / position | NEAR, FAR, BAND; CROSSING, ALONE, ONE_WEAPON, DUG_IN | placement | CQB, BRAWLER, SCOPE, CROSSFIRE, LONER, MASTER, ENTRENCH |
| trigger (raid) | ON_KILL 11, ROUND_START 4, FIRST_SHOT 2, ON_SMASH 2 | engine | talents, traits, synergies, weapon riders |
| campaign tag | CREW, INFO, WAR | doctrine stickers | nobody |
| netrun statuses | FOCUS, PLATING, THORNS, SHROUD, TEMPO (buffs); CORRODE, EXPOSED, WEAKENED, STUN, BRITTLE, TETHER (on corp); TRACED (on you) | cards, implants | EXPOSED 3, FOCUS 1, CORRODE 1; the rest 0 |

## 3. Hooks we have (by object type)

| object type | filter | scale | trigger | rule | named partner |
|---|---|---|---|---|---|
| card | 78 | 21 | 0 | 0 | **246** |
| unique | 4 | 2 | 10 | 10 | 0 |
| implant | 15 | 2 | 28 | 10 | 0 |
| talent | 20 | 16 | 5 | 0 | 0 |
| weapon | 19 | 1 | 5 | 0 | 0 |
| mod | 5 | 0 | 1 | 0 | 0 |
| trait | 9 | 1 | 3 | 0 | 0 |
| trait synergy | 31 | 0 | 5 | 0 | 0 |
| chain seam | 31 | 0 | 0 | 0 | 0 |
| raid relic | 1 | 1 | 0 | 0 | 0 |
| cell doctrine | 2 | 0 | 0 | 0 | 0 |

Netrun triggers in use: play.after 9, end.pre 7, take 6, fight.start 4, guard_block 3, turn.energy 3, lose_seg 3,
end.health / end.status 3, power_played 2, pointer.lands_ours / pointer.lands_corp, draw_junk, take_virus, hit.*,
area_hit, proto.run (1 each). Netrun counts in use: taken_this_turn, x, prev, drawn_this_turn, seg_virus, guns_owned,
discard_size, hand_size, marks_held_corp, seg_corrode, seg_exposed, powers_in_play, status_stacks (FOCUS, PLATING,
THORNS, CORRODE...), energy_unspent, overkill. Raid scalers: same-tag talents touched (minors), auto operators near,
stars above 1, units on the node.

## 4. Tag census (carried + produced vs read)

From `data/our_tag_census.csv` (123 tag rows + 5 corp-only rows):

| status | n | examples |
|---|---|---|
| LINKED (made and read, 2+ each side) | 33 | all 12 fight tags; raid roles BLOCK, BOMBARD, SLOW, SNIPE, SHRED, ECON, MEND, REDIRECT, SUPPORT, DAMAGE; AUTO, SILENT, HEAVY, EXPLOSIVE, TECH; AREA; JAMMED; HELD; TAKE |
| THIN (1 on one side) | 15 | raid KIT, weapon type BUILD, card kind MARK, status FOCUS, CORRODE |
| ENGINE (event / placement) | 12 | ON_KILL, ROUND_START, FIRST_SHOT, ON_SMASH, range bands, positions, stars |
| ORPHAN (a label nothing reads) | 37 | 12 of 13 card kinds, 4 classes + neutral, keywords (EXHAUST 37 cards), campaign tags CREW / INFO / WAR, damage kinds PIERCE, device kind, weapon slot |
| ONE-SIDED, made never read | 14 | PLATING, THORNS, SHROUD, TEMPO, WEAKENED, STUN, BRITTLE, TETHER, TRACED, netrun JAMMED, raid EXPOSED (only a seam), CREDITS, INTEGRITY |
| ONE-SIDED, read never made | 3 | the W_CHAIN pair, X cost, a state no grower makes |
| CORP-ONLY (read on enemies) | 9 | ARMORED, FAST_AIR, CROWD, LEAD_UNIT, HURT, LOW_HP, segment types, low integrity, corp buffs |
| UNANSWERED (corp carries, nobody reads) | 4 | AIR beyond Bikes + Drones (EMP Drone), RANGED (Sniper, Mortar, EMP Drone, Flanker), FLANKER, WRECKER |

## 5. Scope today (ruling B check)

| object type | netrun | raid | campaign | both |
|---|---|---|---|---|
| implant | 53 | 0 | 0 | 0 |
| talent | 0 | 47 | 0 | 1 (CHAIN RUNNER) |
| cell doctrine | 1 (GHOST PROTOCOL) | 2 (HARDLINE, ENTRENCH) | 4 | **0** |
| class | - | - | - | 4 (a netrun passive + raid roles) |

## 6. Build check per object

Verdict per object in `data/our_objects.csv`: partners = other growers linked through a tag (it carries / makes what
they read, or reads what they carry / make); reference builds = `builds.json` (12 netrun) and `rbuilds.json` (9 raid).

| verdict | cards | implants | uniques | talents | weapons | mods | devices | traits | synergies | seams | relics | assets | doctrines | classes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| OK (3+ links and a reference build) | 151 | 49 | - | 21 | 25 | 4 | 8 | 9 | 14 | - | 1 | - | - | - |
| THIN (reference build, 1-2 links) | 7 | 4 | - | 11 | - | 3 | 3 | 6 | - | - | - | - | - | - |
| LINKED, no reference build | 2 | - | 14 | 15 | - | - | - | - | - | 7 | - | - | 1 | 4 |
| reference build only, no tag link | - | - | - | - | - | 4 | - | 3 | - | - | 3 | 6 | - | - |
| standalone (counter / event only) | - | - | - | - | - | - | - | - | - | - | - | - | 1 | - |
| **NONE** | - | - | - | 1 | - | - | - | - | - | - | - | - | 5 | - |

The wheel talents, uniques and seams have no reference build only because the reference builds predate them (v19); they
are linked by tag. The named lists are in GAPS.md section 3.
