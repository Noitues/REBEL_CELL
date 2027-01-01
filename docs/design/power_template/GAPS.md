# Gap evaluation (designer item A.4, 2026-11-30)

Two ways: (a) against Slay the Spire (`STS_AUDIT.md`), (b) our own interconnectedness (`OUR_INVENTORY.md`,
`data/our_tag_census.csv`, `data/our_objects.csv`). Rulings B and D folded in (section 4). Fixes named here are
template slots for the depth pass, not content.

## (a) Against StS: axes and hook patterns we lack

| # | gap | StS | us | template answer |
|---|---|---|---|---|
| A1 | **Payoffs name cards, not tags** | payoffs read a tag (Strike: 22 carriers, 14 readers; Shiv 14 / 20) | 246 "Partners:" name links on cards against 78 tag filters; a new card joins a build only if someone edits other cards' text | `family` is the hook axis; partner lines become hints (designer 4A) |
| A2 | **Card type is not hooked** | Attack named by 120 objects, Power 28, Skill 36 | card kind: 13 values, 1 reader (MARK) | keep 3 kinds that mean something (ATTACK, POWER, POS), give each readers; the rest fold into family |
| A3 | **Keywords are not hooked** | Exhaust 100 carriers / 41 readers, Retain 12 / 14, Ethereal 18 / 17 | EXHAUST on 37 cards, 0 readers; no Retain / Ethereal | ON_EXHAUST trigger, exhaust zone, RETAIN keyword slot |
| A4 | **No "per count of a tag" scaler on the deck or hand** | "for each X in hand / draw / exhaust" (46 per-count objects) | counts are of board state (virus, marks, takes this turn); none counts cards of a family | PER_COUNT(family in hand / deck / exhaust) |
| A5 | **No universal scaler per family** | Strength (74 readers), Dexterity (23), Focus (14) | FOCUS exists (1 reader); PLATING, THORNS, SHROUD, TEMPO, WEAKENED made but never read | each family names one scaler (TAG_TEMPLATE 2B) and gets readers |
| A6 | **No in-run growth of one object** | "permanently increase this card's damage" (25), enchantments (22) | cards only upgrade + / ++; raid weapons grow by stars (that one is ours, StS has none) | PERMANENT scaler; a card-modifier slot is optional (not proposed) |
| A7 | **No consumables** | 64 potions, used in a pinch, own rarity | none | ruled (P2): **assists**, one use per fight from each benched operative, restocked at a shop (TAG_TEMPLATE 9) |
| A13 | Random final boss | (StS: 3 acts, random boss per act) | 3+ HQ bosses, one random per campaign; held tier 3 sites switch abilities off | `boss_ability` tags; every family needs an answer to each boss (TAG_TEMPLATE 9) |
| A8 | **Thin trigger vocabulary per object** | 25 trigger kinds spread over relics and powers; turn start alone 88 | netrun 24 trigger ids, most used once; cards use 0 triggers (all on-play) | the fixed trigger list in TAG_TEMPLATE 5 |
| A9 | **Zones are not hookable** | hand 161, draw pile 57, discard 25, exhaust pile 7 | hand size, discard size, junk in hand | zones as a filter / scaler axis |
| A10 | **Run-level triggers** | on pickup 80, map rooms 41, potion use 28, rest / merchant | cell doctrines touch rewards and routes (4), nothing reads them | campaign `run_event` triggers for doctrines, implants, relics |
| A11 | Rarity as hook | rarely hooked (34) | never hooked | none needed (K6 makes rarity a reward axis) |
| A12 | Difficulty layer | 10 ascension levels + 20 modifiers | Heat 0-100, corp doctrines | equivalent; out of this template |

What we have that StS does not: a placement layer (range, position, crossing), merges and stars, a crew of operatives
with wheels and seams, a corp-side target model. The template keeps all of them as hookable axes.

## (b) Our interconnectedness

### Per tag

| status | n | tags |
|---|---|---|
| ORPHAN (carried, nothing reads it) | 37 | card kinds ATTACK, POWER(*), BLOCK, CHAIN, DELAY, DISABLE, DRAW, ENERGY, FIRE, POS, SPLASH, VIRUS; classes FIXER / GUNNER / HACKER / SAPPER / NEUTRAL; archetypes; keywords EXHAUST, INNATE, SPIKE, ONE_PER_CELL; campaign tags CREW / INFO / WAR; damage kinds PIERCE_ARMOR, PIERCE_LINE; DEVICE; WEAPON_SLOT; suppression defenses; NO_GO |
| ONE-SIDED, made never read | 14 | netrun PLATING, THORNS, SHROUD, TEMPO, WEAKENED, STUN, BRITTLE, TETHER, TRACED, JAMMED; raid EXPOSED (read only by the SHRED seam); CREDITS; integrity heals; stack multiply |
| THIN (one maker or one reader) | 15 | raid KIT (1 reader), weapon type BUILD (1), card kind MARK (1), FOCUS (1), CORRODE (1) ... |
| CORP-ONLY (only enemies carry it) | 9 | ARMORED, FAST_AIR, CROWD, LEAD_UNIT, HURT, LOW_HP, segment type, low integrity, corp buffs |
| UNANSWERED (enemies carry it, nobody reads it) | 4 | AIR beyond Bike / Drone, RANGED (Sniper, Mortar, EMP Drone, Flanker), FLANKER, WRECKER |
| LINKED | 33 | all 12 fight tags, 10 raid roles, 5 weapon types, AREA, JAMMED, HELD, TAKE |

(*) POWER is read as "powers in play" (state), not as a card kind.

Readers per tag on the LINKED side are low for several families: FIRE 2 readers (20 carriers), POWER 2 (14), CHAIN 3
(18), SPLASH 3 (17), ENERGY 4 (20), raid DAMAGE 3, ECON 2, SUPPORT 2, KIT 1. Healthy ones: VIRUS 15, DISABLE 18,
POINTER 14, MARK 12, raid BLOCK 14, JAMMED 8, SILENT 7.

### Per object (viable build check)

Goal: every card, implant, doctrine, talent and weapon has a viable build, two or more where possible. Proxy used here:
3+ tag links to other growers **and** a place in a reference build (`builds.json`, `rbuilds.json`). It is structural:
it says a build *can* exist, not that it wins.

| object type | OK | thin | no tag link | no build at all |
|---|---|---|---|---|
| card (160) | 151 | 7 | 0 | 0 |
| implant (53) | 49 | 4 | 0 | 0 |
| unique (14) | 14 linked (no reference build yet) | 0 | 0 | 0 |
| talent (48) | 21 + 15 wheel talents linked | 11 | 0 | **1** |
| weapon (25) | 25 | 0 | 0 | 0 |
| mod (11) | 4 | 3 | 4 | 0 |
| device (11) | 8 | 3 | 0 | 0 |
| trait (18) | 9 | 6 | 3 | 0 |
| raid relic (4) | 1 | 0 | 3 | 0 |
| site asset (6) | 0 | 0 | 6 | 0 |
| cell doctrine (7) | 1 (HARDLINE) | 0 | 1 (ENTRENCH) | **5** |

## 3. Objects with no viable build, or only a thin one

**No build at all (6).**

| object | why | template fix |
|---|---|---|
| CELL DISCIPLINE (doctrine) | campaign XP rule; no family, nothing reads CREW | family + BOTH face (ruling B), e.g. on RIG / INTEL |
| GHOST PROTOCOL (doctrine) | netrun opening rule; INFO read by nobody | family STEER or MOMENTUM + a raid face |
| LEAK (combo doctrine) | route information | INFO as a campaign tag with readers (run_event), or a family |
| OPEN SOURCE (doctrine) | reward-page rule | same |
| SCORCHED EARTH (doctrine) | HQ rule (K3 rework pending) | family GUARD or FUSE + both faces |
| W_CHAIN (wheel seam talent) | reads "any two talents forming a chain"; 3 of 7 seams cannot be built (V58a) | seams become family pairs (12 families x 12) |

**Thin (one or two links).**

- Cards (7): BURST (FIRE), CONVERGENCE, FOOTHOLD, OVERWATCH, SLIPSTREAM, TEMPO ENGINE, TWIN (all POWER). The FIRE and
  POWER families have 2 readers each.
- Implants (4): AUTOLOADER, CORTEX, DEAD MAN'S SWITCH (FIRE), POWER CELL (POWER).
- Talents (11): BANK, HAGGLE, HEAD, PACK (ECON), CROSS, HOLSTER, LEARN, STAR, TRAINER (KIT), OVERSEER, REACH (SUPPORT).
  ECON, KIT and SUPPORT have 1-2 readers.
- Devices (3): BEACON, DECOY, MAST (SUPPORT).
- Mods (7): Flak Rounds and Tungsten Rounds read a target kind but no grower makes or counts it (counter-only);
  Belt Feed, Hot Load, Chokepoint Sights, Lone Wolf Rig carry no family; Long Barrel (SUPPORT) thin.
- Traits (9): BRAWLER, GHOST, OVERCLOCK, TWOGUN, INVESTOR, TINKER thin; CROSSFIRE, MASTER, STOIC carry no family.
- Raid relics (3 of 4) and all 6 site assets carry no family: they sit in reference builds by hand only.

**No reference build yet** (linked by tag only): the 14 uniques, the 15 wheel talents, the 7 chain seams, the 4
classes, DEFRAG and SWEEP (neutral junk answers). The reference builds predate them; adding them is a data task.

## 4. Rulings B and D folded in

**B (talents, doctrines and implants in both modes).**

| | today | template |
|---|---|---|
| talents with a netrun effect | 1 of 48 (CHAIN RUNNER) | 48 of 48 (`scope = BOTH`, one family effect with two faces) |
| cell doctrines acting in both | 0 of 7 | 7 of 7 |
| implants with a raid effect | 0 of 53 | about a third, on the same family, plus implants that power assists (designer 6A) |
| shared vocabulary | fight tags and raid roles are separate sets (BLOCK is a homonym) | 12 families map each fight tag to a raid role (designer 1A) |

**D (weapon ideas).** Axes the ideas imply and our status:

| axis | today | gap |
|---|---|---|
| target kind (infantry, air, vehicle, robot, shielded, boss) | units carry air / armor / ranged / flank / wreck as rules; growers read only FAST_AIR and ARMORED (2 talents, 2 mods) | VEHICLE, ROBOT, BOSS, SHIELDED do not exist; AIR, RANGED, FLANKER, WRECKER are unanswered |
| armor / penetration | armor 1-2 on Heavy / Riot; PIERCE on 7 objects, read by nobody | damage kinds (8), SHIELD and EVASION defenses |
| area | AREA made by 15, read by 10 (healthy) | shapes LINE, CHAIN, SPLIT, GLOBAL; delivery INDIRECT, DELAYED, TRAP |
| status effects | JAMMED, HELD linked; EXPOSED one-sided | BURNING, FROZEN, PULLED, DISABLED, MARKED (raid), KNOCKED |
| new roles | 11 raid roles; REDIRECT 2 carriers, MEND 4 | TRAP (FUSE family) and RATE (SURGE family) |

All 20 ideas place on the template axes (TAG_TEMPLATE section 7); none needs an axis outside it.

## 5. Ranked list for the depth pass (what to fill first)

1. Families decided (1A): give talents and doctrines their second face (B): 48 + 7 objects.
2. Enemy bodies + behavior pairs (answer 2) and damage types + tags (answer 3): every UNANSWERED behavior gets a weapon, mod or talent that reads it.
3. Readers for the thin families: FIRE / SURGE, POWER / RIG, ECON / FLOW, KIT, SUPPORT / INTEL (each to 5+ readers).
4. Readers for the made-never-read statuses (PLATING, THORNS, WEAKENED, STUN, TEMPO, SHROUD, raid EXPOSED).
5. Families on the label-less raid objects: 4 mods, 3 traits, 3 relics, 6 site assets.
6. Doctrines: 5 with no build (section 3).
7. Card kinds and keywords: fold into families (4A); EXHAUST gets triggers.
8. Reference builds: add uniques, wheel talents, seams.
