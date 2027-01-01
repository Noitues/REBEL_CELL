# Power growth audit (V58a, 2026-11-30)

Designer K5 / T1 (DECISIONS 2026-11-30): "what each tag does, how it interacts with other tags, how many elements utilize each tag, and where any gaps in those numbers exist", then "a clear identity for each power growth object, the bounds they should live in". Data task, no balance change, no new content.

Sources: `tools/proto_web/export/data/` (cards, uniques, implants, talents, talent_wheel, talent_wheel_config, cell_doctrine, weapons, roles, classes, levers) and the 40 bot campaigns of `balance/cover.js` on build v56-1 (`D:/rc_tmp/v56/cover/cover.json`; all 40 were won; the v57 gap1129 content is in the data but not in those runs). Everything below that is a count comes from `node tools/proto_web/balance/tag_census.js` (section 1) or `node tools/proto_web/balance/tag_census.js --all --cover <cover.json>` (sections 2 to 6, the data lines). Two hand tables live in the script and are marked JUDGMENT there: the doctrine sticker to raid tag map and the talent framing table (section 5).

How to read "tag": a **fight tag** is the `builds` tag of a card / the `build` of an implant / unique (12). A **raid tag** is the tag of a wheel talent and the role of a weapon (10 wheel tags plus REDIRECT, which only the roles table has). **Weapon type** and **campaign** tags are listed for completeness. Fight tags and raid tags share the word BLOCK but are separate systems.

## 1. Tags

#### Fight tags (netrun fights)

| tag | what it does | cards | uniques | implants | total |
|---|---|---|---|---|---|
| BLOCK | GUARD / PLATING / THORNS: absorb corp hits, punish them | 21 | 1 | 6 | 28 |
| CHAIN | [NEXT] segment chains: hit, take, keep going | 12 | 1 | 5 | 18 |
| DELAY | charges that go off in N END TURNs | 9 | 1 | 3 | 13 |
| DISABLE | WEAKENED / JAMMED / STUN / walls: switch corp actions off | 17 | 1 | 3 | 21 |
| DRAW | draw payloads, recycle the discard | 11 | 1 | 5 | 17 |
| ENERGY | extra energy, refunds | 12 | 1 | 7 | 20 |
| FIRE | FIRES twice, FOCUS, repeat triggers | 13 | 1 | 6 | 20 |
| MARK | put marks / statuses on corp wedges, then cash them in | 16 | 1 | 3 | 20 |
| POINTER | the corp spin: move or use where pointers land | 12 | 1 | 4 | 17 |
| POWER | POWER cards that last the fight | 10 | 1 | 3 | 14 |
| SPLASH | damage to neighbors of a wedge | 13 | 1 | 3 | 17 |
| VIRUS | CORRODE / EXPOSED stacks that tick damage | 15 | 1 | 5 | 21 |
| **all** |  | 161 | 12 | 53 | 226 |

Fight tags have no talent, doctrine sticker, bench or weapon element (those are raid / campaign objects): the columns are left out. Cards with two tags count under both (DETONATE, SALVO, TIME BOMB); 158 tagged cards, 8 cards with no tag (neutral / junk / starter helpers), unique cards are in the uniques column.

#### Raid tags (a role of a weapon, the tag of a talent)

| tag | what it does | talents sig / major / minor | doctrine sticker | bench talent | weapons | total |
|---|---|---|---|---|---|---|
| BLOCK | barricades: hp, mend, placement | 1 / 1 / 1 | 1 | 0 | 5 | 9 |
| BOMBARD | splash / blast / hits behind | 1 / 2 / 1 | 0 | 0 | 6 | 10 |
| DAMAGE | plain damage, shots, actions per tick | 4 / 5 / 2 | 1 | 0 | 4 | 16 |
| ECON | credits, shop prices, interest | 1 / 3 / 1 | 0 | 1 | 1 | 6 |
| KIT | weapon slots, stars, XP, traits | 0 / 5 / 1 | 1 | 1 | 0 | 7 |
| MEND | repair barricades | 0 / 1 / 1 | 0 | 1 | 0 | 2 |
| REDIRECT | lures / decoys: change where units go | 0 / 0 / 0 | 0 | 0 | 0 | 0 |
| SHRED | armor ignore, bonus to hurt or jammed units | 1 / 3 / 1 | 0 | 0 | 1 | 6 |
| SLOW | jams: hold units in place | 1 / 1 / 1 | 0 | 0 | 2 | 5 |
| SNIPE | long reach, execute low-hp units | 2 / 2 / 1 | 0 | 0 | 8 | 13 |
| SUPPORT | reach, device boosts | 1 / 1 / 1 | 0 | 0 | 0 | 3 |
| **all** |  | 12 / 24 / 11 | 3 | 3 | 27 | 77 |

Total = sig + major + minor + doctrine + weapons (bench talents are already inside the major column, shown again for reference). Weapons with no role (Drone Swarm, Lane Gun, Suppressed Pistol, SMG) count under DAMAGE. Untagged talent: W_CHAIN (the chain seam effect). Doctrine stickers counted by effect text (HARDLINE -> BLOCK, ENTRENCH -> DAMAGE, CELL DISCIPLINE -> KIT); the other four stickers are campaign tags below. Implants and cards carry no raid tag.

#### Weapon type tags (type_tags of a weapon; classes pick weapon types)

| tag | what it does | weapons | classes that favor it | talents naming it | total |
|---|---|---|---|---|---|
| AUTO | many cheap shots a tick | 6 | FIXER, GUNNER, HACKER, SAPPER | 1 | 7 |
| BUILD | barricade and wall weapons | 5 | FIXER, SAPPER | 1 | 6 |
| EXPLOSIVE | splash weapons | 6 | FIXER, SAPPER | 0 | 6 |
| HEAVY | few big hits | 9 | GUNNER | 0 | 9 |
| SILENT | no noise, no reveal | 5 | GUNNER, HACKER | 0 | 5 |
| TECH | jams, reach, tricks | 7 | HACKER | 0 | 7 |

#### Campaign tags (sticker tags of cell_doctrine)

| tag | what it does | stickers | combo stickers | total |
|---|---|---|---|---|
| CREW | bench and crew XP | CELL DISCIPLINE | 0 | 1 |
| INFO | route / reward / first-fight information | GHOST PROTOCOL, LEAK (combo), OPEN SOURCE | 1 | 3 |
| WAR | raid numbers and HQ integrity | ENTRENCH, HARDLINE, SCORCHED EARTH | 0 | 3 |

Tag count: 12 fight + 11 raid + 6 weapon type + 3 campaign = 32.

## 2. Tag x tag interactions

Cell = number of elements that carry both tags. An element carries a tag by its own field, or because its text names the tag's state (a keyword list in the script: for example GUARD / PLATING for BLOCK, CORRODE / EXPOSED for VIRUS, "jam" for SLOW). The keyword read is coarse: it finds "names", not "pays off". The "strongest" elements are the ones that name the most tags. Pairs below 3 elements are left out of the lists here (the full list is in the `--all` output); every pair is in the matrix.

#### Fight tags: cards, uniques, implants (own tag + tags the text names)

| | BLOCK | CHAIN | DELAY | DISABLE | DRAW | ENERGY | FIRE | MARK | POINTER | POWER | SPLASH | VIRUS |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **BLOCK** | - | 14 | 1 | 3 | 2 | 6 | 2 | 3 | 0 | 2 | 0 | 5 |
| **CHAIN** | 14 | - | 2 | 9 | 10 | 19 | 9 | 5 | 5 | 2 | 14 | 9 |
| **DELAY** | 1 | 2 | - | 1 | 1 | 2 | 0 | 0 | 0 | 0 | 4 | 8 |
| **DISABLE** | 3 | 9 | 1 | - | 7 | 1 | 3 | 3 | 1 | 0 | 2 | 5 |
| **DRAW** | 2 | 10 | 1 | 7 | - | 6 | 3 | 4 | 3 | 4 | 1 | 4 |
| **ENERGY** | 6 | 19 | 2 | 1 | 6 | - | 2 | 3 | 1 | 3 | 2 | 0 |
| **FIRE** | 2 | 9 | 0 | 3 | 3 | 2 | - | 1 | 10 | 0 | 2 | 2 |
| **MARK** | 3 | 5 | 0 | 3 | 4 | 3 | 1 | - | 0 | 0 | 3 | 7 |
| **POINTER** | 0 | 5 | 0 | 1 | 3 | 1 | 10 | 0 | - | 0 | 3 | 2 |
| **POWER** | 2 | 2 | 0 | 0 | 4 | 3 | 0 | 0 | 0 | - | 0 | 0 |
| **SPLASH** | 0 | 14 | 4 | 2 | 1 | 2 | 2 | 3 | 3 | 0 | - | 14 |
| **VIRUS** | 5 | 9 | 8 | 5 | 4 | 0 | 2 | 7 | 2 | 0 | 14 | - |

Pairs with elements (count, strongest 1-3 named: the elements that name the most tags; ties by id):

| pair | n | strongest |
|---|---|---|
| CHAIN + ENERGY | 19 | HOT BOOT (card); REACTOR (card); BREAKWATER (card) |
| BLOCK + CHAIN | 14 | HOT BOOT (card); SANCTUARY (card); BREAKWATER (card) |
| CHAIN + SPLASH | 14 | DISCHARGE (card); FEINT (card); FRACTURE (card) |
| SPLASH + VIRUS | 14 | FEINT (card); FIRESTORM (card); EXPOSURE LENS (implant) |
| CHAIN + DRAW | 10 | HOT BOOT (card); REACTOR (card); REDLINE (card) |
| FIRE + POINTER | 10 | JAM (card); ANCHOR (card); AUTOLOADER (implant) |
| CHAIN + DISABLE | 9 | REACTOR (card); REDLINE (card); CORDON (card) |
| CHAIN + FIRE | 9 | REDLINE (card); SANCTUARY (card); CHAIN REACTOR (implant) |
| CHAIN + VIRUS | 9 | SANCTUARY (card); FEINT (card); HIJACK (card) |
| DELAY + VIRUS | 8 | TRIPWIRE (card); ACID CHARGE (card); CASCADE FAILURE (card) |
| DISABLE + DRAW | 7 | REACTOR (card); JAM (card); REDLINE (card) |
| MARK + VIRUS | 7 | DEBUG (card); FIELD REPAIR (card); AUDIT (card) |
| BLOCK + ENERGY | 6 | HOT BOOT (card); BREAKWATER (card); BUFFER (card) |
| DRAW + ENERGY | 6 | HOT BOOT (card); REACTOR (card); HOT STREAK (implant) |
| BLOCK + VIRUS | 5 | DEBUG (card); FIELD REPAIR (card); SANCTUARY (card) |
| CHAIN + MARK | 5 | HOT BOOT (card); HAIR TRIGGER (implant); HUNTER-KILLER (card) |
| CHAIN + POINTER | 5 | PINCER (card); PINPOINT (card); TRIANGULATE (card) |
| DISABLE + VIRUS | 5 | DEBUG (card); FIELD REPAIR (card); AUDIT (card) |
| DELAY + SPLASH | 4 | CLUSTER CHARGE (card); DEADLINE (card); SHAPED CHARGES (implant) |
| DRAW + MARK | 4 | HOT BOOT (card); DEEP SCAN (card); DOSSIER (card) |
| DRAW + POWER | 4 | CATALYST (card); OVERFLOW (card); SLIPSTREAM (card) |
| DRAW + VIRUS | 4 | DEEP SCAN (card); FORTIFY (card); INCUBATE (card) |
| BLOCK + DISABLE | 3 | DEBUG (card); FIELD REPAIR (card); CORDON (card) |
| BLOCK + MARK | 3 | HOT BOOT (card); DEBUG (card); FIELD REPAIR (card) |
| DISABLE + FIRE | 3 | JAM (card); REDLINE (card); COVERING FIRE (card) |
| DISABLE + MARK | 3 | DEBUG (card); FIELD REPAIR (card); AUDIT (card) |
| DRAW + FIRE | 3 | JAM (card); REDLINE (card); OVERCLOCK (card) |
| DRAW + POINTER | 3 | JAM (card); GYRO STABILIZER (implant); NUDGE (card) |
| ENERGY + MARK | 3 | HOT BOOT (card); EXECUTE (card); KILL LIST (card) |
| ENERGY + POWER | 3 | FEEDBACK LOOP (card); TEMPO ENGINE (card); FUSION CORE (card) |
| MARK + SPLASH | 3 | FIRESTORM (card); HUNTER-KILLER (card); DETONATE (card) |
| POINTER + SPLASH | 3 | PINCER (card); TRIANGULATE (card); ORBITAL STRIKE (card) |
Empty pairs (14 of 66): BLOCK+POINTER, BLOCK+SPLASH, DELAY+FIRE, DELAY+MARK, DELAY+POINTER, DELAY+POWER, DISABLE+POWER, ENERGY+VIRUS, FIRE+POWER, MARK+POINTER, MARK+POWER, POINTER+POWER, POWER+SPLASH, POWER+VIRUS

Reading the fight matrix: CHAIN, ENERGY, BLOCK, SPLASH and VIRUS carry most links (CHAIN touches every other tag: it is the connector, partly because the [NEXT] keyword is common). The pairs that exist by design are the card "Partners:" lines (VIRUS + DELAY + MARK + SPLASH, FIRE + POINTER, POWER + DRAW). POWER is isolated: it links only to DRAW, ENERGY, BLOCK and CHAIN, and never to DELAY, DISABLE, FIRE, MARK, POINTER, SPLASH or VIRUS. 14 of 66 pairs are empty.

#### Raid tags: talents, weapons, doctrine stickers (own tag + tags the text names)

| | BLOCK | BOMBARD | DAMAGE | ECON | KIT | MEND | REDIRECT | SHRED | SLOW | SNIPE | SUPPORT |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **BLOCK** | - | 1 | 1 | 0 | 0 | 3 | 0 | 1 | 0 | 0 | 0 |
| **BOMBARD** | 1 | - | 0 | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 0 |
| **DAMAGE** | 1 | 0 | - | 1 | 0 | 0 | 1 | 6 | 4 | 10 | 1 |
| **ECON** | 0 | 0 | 1 | - | 1 | 0 | 0 | 0 | 0 | 0 | 1 |
| **KIT** | 0 | 0 | 0 | 1 | - | 0 | 0 | 1 | 0 | 1 | 0 |
| **MEND** | 3 | 0 | 0 | 0 | 0 | - | 0 | 0 | 0 | 0 | 0 |
| **REDIRECT** | 0 | 0 | 1 | 0 | 0 | 0 | - | 0 | 0 | 0 | 1 |
| **SHRED** | 1 | 1 | 6 | 0 | 1 | 0 | 0 | - | 4 | 4 | 0 |
| **SLOW** | 0 | 1 | 4 | 0 | 0 | 0 | 0 | 4 | - | 3 | 0 |
| **SNIPE** | 0 | 1 | 10 | 0 | 1 | 0 | 0 | 4 | 3 | - | 0 |
| **SUPPORT** | 0 | 0 | 1 | 1 | 0 | 0 | 1 | 0 | 0 | 0 | - |

Pairs with elements (count, strongest 1-3 named: the elements that name the most tags; ties by id):

| pair | n | strongest |
|---|---|---|
| DAMAGE + SNIPE | 10 | Overload Coil (weapon); Drone Swarm (weapon); Rail Rifle (weapon) |
| DAMAGE + SHRED | 6 | OVERRIDE (talent); Rail Rifle (weapon); CHAIN RUNNER (talent) |
| DAMAGE + SLOW | 4 | Overload Coil (weapon); Drone Swarm (weapon); OVERRIDE (talent) |
| SHRED + SLOW | 4 | OVERRIDE (talent); Pulse Beam (weapon); Jammer Rig (weapon) |
| SHRED + SNIPE | 4 | Pulse Beam (weapon); Rail Rifle (weapon); Breach Shotgun (weapon) |
| BLOCK + MEND | 3 | Bulwark Plate (weapon); MENDER (talent); PATCH KIT (talent) |
| SLOW + SNIPE | 3 | Overload Coil (weapon); Drone Swarm (weapon); Pulse Beam (weapon) |
Empty pairs (34 of 55): BLOCK+ECON, BLOCK+KIT, BLOCK+REDIRECT, BLOCK+SLOW, BLOCK+SNIPE, BLOCK+SUPPORT, BOMBARD+DAMAGE, BOMBARD+ECON, BOMBARD+KIT, BOMBARD+MEND, BOMBARD+REDIRECT, BOMBARD+SUPPORT, DAMAGE+KIT, DAMAGE+MEND, ECON+MEND, ECON+REDIRECT, ECON+SHRED, ECON+SLOW, ECON+SNIPE, KIT+MEND, KIT+REDIRECT, KIT+SLOW, KIT+SUPPORT, MEND+REDIRECT, MEND+SHRED, MEND+SLOW, MEND+SNIPE, MEND+SUPPORT, REDIRECT+SHRED, REDIRECT+SLOW, REDIRECT+SNIPE, SHRED+SUPPORT, SLOW+SUPPORT, SNIPE+SUPPORT

Reading the raid matrix: the raid side is thin. 34 of 55 pairs are empty. DAMAGE + SNIPE (10) is mostly weapons that are SNIPE role and have a damage keyword, not a payoff. Real cross-tag payoffs are 7 talent texts: OVERRIDE (reads a jammed unit: SHRED reads SLOW), STATIC BURST and GHOST HAND (jam hits), MENDER and PATCH KIT (mend barricades: MEND reads BLOCK), HAGGLER, PACK RAT, TRAINER and RIG (ECON and KIT read the shop and XP), OVERSEER (SUPPORT reads devices / REDIRECT). Minors boost only talents of their own tag (the wheel "synergy" rule), so the wheel itself never links two tags. The only designed cross-tag link is the chain seam (`chain_order`, +1 damage a hit per seam, 3 seams max):

| seam | talents on each side | reachable today |
|---|---|---|
| HELD + BOMBARD | no talent has HELD | no |
| BLOCK + MEND | FORT + MENDER | yes (one talent each) |
| PIN + SNIPE | no talent has PIN | no |
| SHRED + ANY | COMBO / OVERRIDE / STATIC + anything | yes |
| REDIRECT + HELD | no talent has REDIRECT or HELD | no |
| SUPPORT + REACH | OVERSEER + REACH | yes |
| ECON + COMBO | BANK / HAGGLE / HEAD / PACK + COMBO | yes |

3 of 7 seams cannot be built today (HELD, PIN and REDIRECT have no talent); the seam talent W_CHAIN was held in 0 of 40 bot campaigns.

## 3. Gaps

Computed lists are in the `--all` output (section 3 data). Ranked, most useful to fill first:

| rank | gap | numbers | why it matters |
|---|---|---|---|
| 1 | REDIRECT has no growth object at all | 0 talents, 0 weapons, 0 stickers (only devices LURE / DECOY act on it); 2 of the 7 chain seams need it | a role the designer named (rock-paper-scissors types) with nothing to grow |
| 2 | Raid tags with no signature (capstone) | KIT, MEND, REDIRECT: 0 signatures; all 12 fight tags have a unique | three raid roles end at a major |
| 3 | Raid tags with no weapon | SUPPORT 0, KIT 0, MEND 0, REDIRECT 0; ECON 1, SHRED 1, SLOW 2 | a role without a weapon can only be played through talents |
| 4 | Bench reaches 3 of 11 raid tags | bench talents only ECON (BANKER), KIT (FAST LEARNER), MEND (MENDER); the bots held each in 2 of 40 campaigns | no bench growth exists for the other 8 tags; and the three that exist are XP / economy, not power |
| 5 | Doctrine stickers reach 3 of 11 raid tags | BLOCK (HARDLINE), DAMAGE (ENTRENCH), KIT (CELL DISCIPLINE); 8 tags have none | the sticker object type is about information / HQ, not about tags |
| 6 | Implants and cards have no raid tag | 53 implants and 158 cards sit only on fight tags; 0 raid-side implants | "implants rarer, per operative 6-10" (T4) has nothing raid-side to give |
| 7 | MEND is two talents | 1 major + 1 minor, 0 weapons, 0 signature | the weakest populated raid tag |
| 8 | POWER (fight) is isolated and rare-heavy | 10 cards: 1 common / 3 uncommon / 6 rare; implants 1 / 1 / 1; no link to 7 of 11 other tags | can only be built in one way |
| 9 | Thin implant columns | SPLASH 3 (0 common), DELAY 3, MARK 3, DISABLE 3, POWER 3 (the rest 4 to 7); ENERGY has 7 | at the "fewer than 3" line |
| 10 | Talents the bots never held in 40 campaigns | CQB, CROSS, HAGGLE, OVERSEER, RANGEFINDER, SIGNAL, STATIC, SWARMTAC, TANK, VETHANDS, W_CHAIN, W_PATCH, W_RIG, W_TILL (14 of 48 rows) | content that never ran (7 of the 8 old class signatures; the wheel offers the 4 new class signatures first) |
| 11 | Setup-only / payoff-only | VIRUS and MARK are payoff-heavy (8 of 15 VIRUS and 11 of 16 MARK cards read another tag); DELAY, DRAW, POINTER have few payoffs (DELAY + MARK, POINTER + MARK, FIRE + DELAY: 0) | where to add a payoff / a setup card |

Weapon type tags: AUTO, BUILD, EXPLOSIVE, HEAVY, SILENT, TECH have 5 to 9 weapons each, but only AUTO and BUILD are named by one talent each; no talent supports HEAVY, SILENT, TECH or EXPLOSIVE. Campaign tags: INFO 3, WAR 3, CREW 1.

## 4. Object types

Reference: median shooting weapon = 2 damage a hit, 1 shot, 3 damage a tick (min / median / max 1 / 3 / 4; 20 weapons). A talent's "size" is its added damage divided by the reference hit (2) or shots (1); a card's size is its damage figure divided by FOLLOWUP (3, a starter attack). "Run sees" = per bot campaign on file (min / median / max over 40).

| object | count | identity today | size today (min / median / max) | a run sees | proposed bound (for the designer's ruling) |
|---|---|---|---|---|---|
| card | 158 tagged of 180 (65 common, 57 uncommon, 33 rare) | one tag payload for energy 0 to 3 (median 1), played every fight | 44 cards have one "N damage" figure: 33 / 67 / 367 % of FOLLOWUP (max = a delayed charge text); '+' upgrade x1.4 damage median; the rest not computable | distinct cards seen 54 / 66 / 86; upgrade offers 1 / 6 / 9 | tag payload 50 to 100 % of the starter attack; a rare may pay for a setup, never exceed 150 % |
| unique card | 14 (12 fight tags + 2 class) | a capstone rule for the tag that lasts the fight, with a junk-card cost | not computable (rules) | at most 1 a campaign (uniquePerCampaign 1; 33 / 66 / 100 % at the first / second / third tier 3 site, 3 offered) | one rule change per tag; cost stays |
| signature talent | 12 (8 old, 4 wheel) | the core of an operative, class-fitting | computable 6 of 12: 50 / 100 / 100 % | 1 per operative; talents seen 0 / 7 / 12 per campaign (all kinds) | 50 to 100 % (already there) |
| major talent | 24 | a big add or a rule on the first sheet slot | computable 8 of 24: 50 / 75 / 150 % (SCOPE 150) | see above | active 50 to 100 %: SCOPE down, or a multiplier (section 5) |
| minor talent | 11 | +1 per same-tag talent touched, up to 2 | computable 6 of 11: 50 / 50 / 50 % per touched talent (so 50 to 100 %) | see above | a minor must be smaller than a major: 10 to 25 % per touch |
| implant | 53 (16 common, 30 uncommon, 7 rare) | one trigger or rule for a fight tag; price 9 / 15 / 30 credits | not computable (20 triggers, 10 rule mods, 7 damage mods, 8 start mods, 5 start statuses, 2 cost mods, 1 status extend) | offered 3 / 7 / 9 (+ upgrades 1 / 5.5 / 8); held at the end 30 / 38 / 47 | 6 to 10 per operative over a lifetime, 1 to 3 per netrun (T4); price the highest in the shop (median 15 now, card median 12, max card 18) |
| doctrine sticker | 7 (1 combo) | HQ-level and route-level rule, placed once | ENTRENCH +10 % dug-in damage; HARDLINE +1 of 6 barricade hp (+17 %); OPEN SOURCE +1 reward card (3 to 4); GHOST PROTOCOL 1 wedge; SCORCHED EARTH 1 HQ; CELL DISCIPLINE 50 % XP to the bench | 5 of the pick stickers every campaign (40 of 40) | 10 to 25 % on a number, or one rule |
| bench talent | 3 talents + 1 sticker | work while the operative is benched | BANKER interest cap +2; FAST LEARNER x2 XP (+100 %); MENDER 1 hp a tick; CELL DISCIPLINE 50 % XP: not power, not computable as % of output | each held in 2 of 40 campaigns | 5 to 10 % (K5) |
| weapon | 25 (8 / 14 / 3) | the damage source: shots x damage, reach, a role | shooters 1 / 3 / 4 damage a tick = 33 / 100 / 133 % of the median; 5 builders / jammers have no damage figure | distinct weapons seen 5 / 6 / 11 (weapon offers 1 / 6 / 10) | 50 to 150 % of the median shooter by cost |
| weapon merge | star 2 / 3 / 4 | damage = base x stars; riders at star 3 (10 of 25 weapons) and star 4 (25 of 25) | +100 % of base per star (star 2 +100, star 3 +200, star 4 +300 %); the STAR talent adds a star | merges not measured on file | one star step 50 to 100 % (today 100 %); riders carry the rest |

## 5. The two talent framings

Applied to all 47 raid talents (24 major, 11 minor, 12 signature; W_CHAIN is the seam effect, not a choice). Signatures are core talents and sit outside both framings (they are the thing minors add to). Hand classification per talent is the FRAME table in the script.

**(A) Majors multiply, minors add.**

| | count | ids |
|---|---|---|
| majors that already multiply | 5 of 24 | LEARN (x2 XP), QUICK (second action on tick 1), RESON (per unit on the node), SHOT (+1 shot per weapon), STAR (a star higher = damage x) |
| majors to rewrite | 19 | flat adds (DMG, SKEET, TANK, SCOPE, OVERRIDE, COMBO, FORT, HEAD, MENDER, REACH, SIGNAL, TRAINER: 12) become x1.5 style multipliers; rule or economy majors (AP, BANK, CROSS, EXEC, HOLSTER, PACK, PIERCE: 7) have no multiplier form and would move to minors or signatures |
| minors that fit | 11 of 11 | all flat +1 adds |
| total rewrites | **19** | |

**(B) Majors are big rule breakers, minors are small rule changers.**

| | count | ids |
|---|---|---|
| majors that already break a rule | 7 of 24 | AP (ignores armor), BANK (interest cap), CROSS (extra trait), EXEC (kill threshold), HOLSTER (extra weapon slot), PACK (keep a weapon), PIERCE (hits behind) |
| majors to rewrite | 17 | the numeric majors (DMG, SHOT, QUICK, SCOPE, SKEET, TANK, STAR, LEARN, RESON, OVERRIDE, COMBO, FORT, HEAD, MENDER, REACH, SIGNAL, TRAINER) need a rule to break |
| minors that fit | 0 of 11 | every minor is a +1 number per same-tag talent, none changes a rule |
| minors to rewrite | 11 | |
| total rewrites | **28** | |

Cheaper to reach: framing A (19 rewrites against 28; no minor changes, and the wheel's "same tag, +1 per touch" rule stays as it is). Neither is measured for balance here.

## 6. Outliers against the designer's bounds

Bounds: bench 5 to 10 %, active 50 to 100 % (K5); implants 6 to 10 per operative lifetime and 1 to 3 per netrun (T4).

| bound | what is outside | numbers |
|---|---|---|
| bench 5 to 10 % | FAST LEARNER (+100 % XP) and CELL DISCIPLINE (50 % of the best active operative's XP to each benched) are 10 and 5 times the bound; BANKER (+2 interest cap) and MENDER (1 hp a tick) have no power % | 4 bench effects, 0 inside the bound; bots held each talent in 2 of 40 campaigns (K5: "bots undervaluing them") |
| active 50 to 100 % | LONG SHOT (SCOPE) +3 far damage = 150 % of the reference hit; the 20 other computable raid effects (the chain seam included) sit in 50 to 100 % (7 exactly at 100); the minors sit at 50 % per touch, the same as the major DMG (50 %), so a minor is as big as a major | 21 computable of 48 talent rows (47 choosable + the seam); 27 are rules, economy, reach or XP and cannot be put on the scale; a weapon's merge step is +100 % of base each, star 4 = +300 % total |
| implants per netrun 1 to 3 | median 2.8, but 14 of 40 campaigns were above 3 (max 3.8) | 30 / 38 / 47 implants held over 10 / 14 / 18 netruns |
| implants per operative 6 to 10 | 7.5 / 9.5 / 11.8 if the 4 crew places share the campaign's implants (an upper bound: implants are held by the campaign, not by an operative); 14 of 40 above 10 | the bot "takes every implant" (BASELINE) |

Worst three: (1) bench effects, 5 to 20 times the bound and not power; (2) implant supply, 14 of 40 campaigns over the netrun bound and 7.5 to 11.8 per operative, with the bot taking every one; (3) the active scale: SCOPE 150 %, minors as large as majors (50 % each), and merge steps of 100 % each, so the tiers do not separate by size.

## Not computed

- Talent sizes for rule, economy, reach and XP talents (27 of 47) and card sizes for cards without one "N damage" figure (114 of 158): the effect is conditional or not in damage; no "% of an operative's output" exists for them.
- Implants as % of a deck's output (conditional triggers).
- Implants per operative: the campaign holds the implants, so the per-operative number is campaign implants divided by the 4 crew places.
- Merges and bench use in bot runs (not logged by cover.js); the bot runs are v56-1 (before the v57 gap content), all 40 won.
- Matrix "names" is a keyword read of the text, not a read of the ops; counts are within a few elements, the empty pairs are reliable, the small non-zero ones are not.
