# VS1 new tonight (V57, 2026-11-30): everything new, for the morning brief

Designer 2026-11-29: "No need to consult me on new things ... If you find you need new things like new animations or
mechanics, implement them but note whats new to me in the AM brief." Solace only. Every id below carries
`new_1129: true` in its export row (`tools/proto_web/export/data/`); the master lever `gap1129` (campaign lever, 1) turns
all of it off at 0 (nothing new is offered, every number below is back to its v56 value). All of it is an OVERNIGHT
default, designer to confirm.

## New content ids

| id | name | what the player sees | slot (data file) | art needed | new mechanic? |
|---|---|---|---|---|---|
| b_cell_doctrine_entrench | ENTRENCH | A 6th doctrine sticker for /root: "DUG IN steps hit 10 % harder." | `cell_doctrine.json` (effect `raid_lever`, lever `dugDmg`, amount 10; same kind as HARDLINE) | sticker (reuse a WAR sticker art, tint) | no |
| b_talent_w_till | TILL | ECON minor on the talent wheel: each kill pays +1 credit per ECON talent it touches. | `talent_wheel.json` (MINOR, tag ECON, op `r_act` field `pay`, the BOUNTYG field) | icon (reuse a minor icon) | no |
| b_talent_w_patch | PATCH KIT | MEND minor: barricades near the operative mend +1 hp a tick per MEND talent it touches. | `talent_wheel.json` (MINOR, tag MEND, op `r_act` field `wall_mend`, the MENDER field) | icon | no |
| b_talent_w_rig | RIG | KIT minor: the operative has +1 armor against suppression per KIT talent it touches. | `talent_wheel.json` (MINOR, tag KIT, op `r_act` field `armor_sup`, the DUG IN armor field) | icon | no |

Signatures: every class already has one (DAMAGE, SNIPE, BLOCK, SLOW = four classes, one each), so none was added.

## New mechanics

None. Every new item reuses an existing effect kind (ENTRENCH = `raid_lever`, like HARDLINE; the three minors = existing raid fields `pay`, `wall_mend`, `armor_sup`). No new animation, no new screen, no new move id.

## Behavior and number changes (not new ids; all behind `gap1129`, old value kept as the lever's old value)

| change | old -> new | slot |
|---|---|---|
| Aimed /root repair dropped (`aimRepair`) | on -> off (`shop:hq:W` / `ws:repair:W` not offered; plain repair mends the lowest cracked wedge first) | campaign lever `aimRepair` |
| Tier 3a / 3b fight integrity (`t3aHp`, `t3bHp`) | +0 -> +5 / +6 on every segment | fight levers (`levers.json`) |
| FIRE card numbers: `fireHardHp` (HARDPOINT), `fireSuppressN` (SUPPRESSION), `b18Focus` (FOCUSED FIRE), `b18Line` (GUN LINE) | 6, 6, 3, 6 -> 12, 10, 6, 10 | fight levers |
| Site raid corp strength: `siteRaidHp25` / `50` / `75`, `siteRaidWavePct75` | 140 / 90 / 80 / 60 -> 170 / 110 / 120 / 80 | campaign levers |
| Bench-only bot policies `botBenchOne`, `botLoseFirst` | absent -> 0 (off; the bench turns them on) | campaign levers (no page rule) |

Art needed tonight: a sticker for ENTRENCH and three minor icons (reuse is fine until the art pass). Nothing else.

## V58b (2026-11-30, page v58-1): new tonight
- `siteShield` (campaign lever, 1; 0 = v57): a fallen site passes EVERY unit that reached its core on to the next stop (v57: 30 %). Reads the designer's "sites are a shield" (K1). One planning line on the raid screen. ENGINE_ORDER section Q.
- Six corp-side raid numbers moved behind it (designer R1, R4, R5, R6 targets): `siteRaidHp50` 130, `siteRaidWavePct50` 90, `siteRaidHp75` 200, `siteRaidWavePct75` 100, `siteRaidHp100` 320, `siteRaidRounds100` 5. These are my numbers, not the port's; the port has no matching values yet.
- New bench table `shield` (balance/bench.js). Targets: see VS1_BALANCE.md "V58b" (several rows off target, with causes).

## V58c (2026-11-30, page v58-2): mirrors of the port's PK1 and one removal (no new content)
- `stickerFixed` (campaign lever, 1; 0 = v58-1): talent stickers cannot be moved (`tal:` refused, reason `sticker_fixed`); a sheet may be placed over an occupied segment and replaces that sticker. Designer T2; port PK1.
- `aimRepair` default 1 (the aimed /root repair is back; designer K4 C; port PK1). Old goldens keep 0.
- `junkGlitch` (fight-plan junk, 0; 1 = v58-1): no corp plan step adds GLITCH. NOISE and the BLOCK SERVER phase 1 step become NO DUMP, LANDFILL dumps a second BURN. Designer playtest item 3: "Couldn't play glitch and it had some illegible text underneath ... just remove it".
- Nothing else new; ENGINE_ORDER section R.

## 2026-11-30 (V59a, page v59-1, master lever `gap1130`: 1; 0 = v58-3, nothing new offered or rolled)
| id | name | what the player sees | slot | art needed | new mechanic? |
|---|---|---|---|---|---|
| PILOTLIGHT (`new_1130: true`) | PILOT LIGHT | implant, FIRE build, uncommon, 16 credits: "every TURRET and NODE you own also fires at END TURN, like a pointer" (fires `pilotN` = 2 times) | implant pool (`implants.json`), FIRE reference deck first implant | an implant icon | no: it reuses the lock-on END TURN fire loop; only `pilotN` is a new lever |

No new corp wheel: the counter wheels of POWER and DISABLE are the existing NULL FIELD (`null`) and FAILOVER wheels, now rolled at tier 3 with the fixed share `cnt3Pct` (not a new id, not a new mechanic). Levers added: `t2Hp`, `t2Pro`, `t2Ctr`, `bossHpAdd`, `fwHp`, `gyHp`, `bkHp`, `nzHp`, `cnt3Pct`, `pilotN` (all read 0 / unused at `gap1130` 0).

## 2026-12-01 C1 + C3 (page v62-1, master lever `gapC1`: 1; 0 = v61-1, every doctrine does what it did)
Every row below carries `new_1201: true` in its export row. No new mechanic: a netrun face is one of the one-rule opening bonuses an upgraded implant of that build already gives (`IUPB`: PLATING 1, SHROUD 1, a TIME BOMB set, 1 virus on every corp wedge) or the sticker's old effect; a raid face is a raid lever the page already has, added in `wsLv` like HARDLINE always did. Bots take stickers in the same fixed order as before, so the new faces are valued the way the old ones were (they apply when the sticker is on /root).

| id | name | family | what the player sees in a netrun | what the player sees in a raid | art needed | new mechanic? |
|---|---|---|---|---|---|---|
| b_cell_doctrine_hardline | HARDLINE | GUARD | every fight opens with PLATING 1 | barricades +1 hp (kept: 6 to 7) | none (sticker text only) | no |
| b_cell_doctrine_entrench | ENTRENCH | FUSE | every fight opens with a TIME BOMB set on the strongest corp wedge | DUG IN steps +10 % damage (kept) | none | no |
| b_cell_doctrine_ghost | GHOST PROTOCOL | INTEL | first fight of a netrun starts with one corp wedge yours (kept) | Flankers arrive 1 round later (`flankFrom` 3 to 4; raid 1 keeps its own lever) | none | no |
| b_cell_doctrine_open_source | OPEN SOURCE | INTEL | one extra card choice on every reward page (kept) | one extra offer in the Resupply (`resupplyOffers` 2 to 3) | none | no |
| b_cell_doctrine_leak | LEAK (combo of the two above) | INTEL | the reward page shows where the next raid comes from (kept) | the Resupply can be rerolled (`resupplyReroll` 0 to 1) | none | no |
| b_cell_doctrine_discipline | CELL DISCIPLINE | RIG | every fight opens with SHROUD 1 | after a raid each benched operative gains half the best XP (kept) | none | no |
| b_cell_doctrine_scorched | SCORCHED EARTH (PROPOSAL, designer K3 rework) | CORRODE | every fight opens with 1 virus on every corp wedge | exposed units take 10 % more from every other source (`chExposePct` 75 to 85; needs a SHRED + ANY chain) | none | no |

Two measuring switches, both default 1 and read only with `gapC1` 1: `c1Net` (the new netrun faces) and `c1Raid` (the new raid faces); at 0 a sticker keeps only the effect it always had. Nothing else reads them.

SCORCHED EARTH replaces the old effect at `gapC1` 1 (the old one, a site lost costs the corp HQ 1 integrity, banked 0 in every bot run). It is a proposal in the same shape as the other six; the old rule is back at `gapC1` 0.

Tag-only (no rule change; `family` in the export, the id listed so the port can show it):
| id | name | family | why that family | art needed | new mechanic? |
|---|---|---|---|---|---|
| DEFRAG | DEFRAG | INTEL | draws 1 per junk card it clears: it already counts junk | none | no |
| SWEEP | SWEEP | INTEL | clears one junk card and draws: the same reader shape, one copy | none | no |
| U_DEAD | DEAD HAND | BLAST | its area hit on a take is the SPLASH build's capstone (the page's own bench plays it as SPLASH) | none | no |
| PILOTLIGHT | PILOT LIGHT | SURGE | a SURGE / FIRE item: fires your guns at END TURN; listed in the FIRE build's implants in `builds.json` (the page's FIRE reference deck already opens with it) | none | no |
| W_CHAIN | CHAIN SEAM | RIG | +1 damage per chain seam on the wheel: it reads the build's structure (KIT) | none | no |
| W_EDGE | SHARP EDGE | SURGE | +1 damage per hit per DAMAGE talent touched (the template's RATE role came out of DAMAGE) | none | no |
| W_TRIGGER | HAIR TRIGGER | SURGE | one more action on tick 1 per DAMAGE talent touched | none | no |
| W_WRECK | WRECKING CREW | SURGE | Sapper signature: +1 damage and one more action on tick 1 | none | no |

## 2026-12-01 C2 (page v63-1, master lever `talentBoth`: 1; 0 = v62-1, every talent does what it did)
Every row below carries `new_1201: true` in its export row (`talents.json`, `talent_wheel.json`). All 48 talents are now scope BOTH with one family. Today's effect is the RAID face (kept, unchanged); the NETRUN face is the fight-opening bonus of the talent's family (the same one-rule opening bonus an upgraded implant of that build gives: PLATING, a virus on every corp wedge, a TIME BOMB, ... = the `IUPB` table; no new rule); the BENCH face is `benchTalentPct` (10) percent of the active value in both modes. Overnight default (designer to confirm): MAJOR talents multiply, MINOR add, SIGNATURE change a rule: the netrun face keeps that shape only as stacks (SIGNATURE 2 stacks, MAJOR / MINOR / SEAM 1; a wheel MINOR counts once per MAJOR it touches, at most `c2StackMax` 3 of a family); the raid effects keep the form they had. Eight talents had no family and take one (DMG, SHOT, QUICK SURGE; SKEET, TANK HUNT; CQB BLAST; SWARMTAC MOMENTUM; VETHANDS RIG). CHAIN RUNNER keeps its own netrun face (+1 energy per segment) and opens nothing.

Netrun-face text on every row (US English, one short line): "Netrun: fights open with <opening>." (SIGNATURE: "(twice)").

| id | name | family | tier | netrun face | raid face | new mechanic? |
|---|---|---|---|---|---|---|
| AP | AP ROUNDS | CORRODE | MAJOR | fights open with a virus on every corp wedge | Its hits ignore armor. (kept) | no |
| BANK | BANKER | FLOW | MAJOR | fights open with one more energy | Raid interest cap +2 (once per crew): spend less, earn more; the credits come home to the Workshop. (kept) | no |
| COMBO | CHAIN RUNNER | CORRODE | MAJOR | +1 energy per segment taken (kept) | Raid: +1 damage on every hit against a unit that was already hit this round. (kept) | no |
| CQB | CLOSE QUARTERS | BLAST | SIGNATURE (SAPPER) | fights open with EXPOSED on every corp wedge (twice) | Sapper: +2 damage on hits within 1 cell of its own cell. (kept) | no |
| CROSS | CROSS-TRAINED | RIG | MAJOR | fights open with SHROUD | Learns one more trait (named on the offer). (kept) | no |
| DMG | HOLLOW POINTS | SURGE | MAJOR | fights open with THORNS | +1 damage per hit. (kept) | no |
| EXEC | EXECUTIONER | HUNT | MAJOR | fights open with the weakest corp wedge MARKED | A hit that leaves a unit at 2 hp or less kills it. (kept) | no |
| FORT | FORTIFIER | GUARD | MAJOR | fights open with PLATING | Barricades on nodes within 1 of its spot +3 hp. (kept) | no |
| HAGGLE | HAGGLER | FLOW | SIGNATURE (FIXER) | fights open with one more energy (twice) | Fixer: every weapon, device and mod in the raid shops costs 1 less (at least 1), once per crew. (kept) | no |
| HEAD | HEADHUNTER | FLOW | MAJOR | fights open with one more energy | Its first kill each round pays 2 credits. (kept) | no |
| HOLSTER | SECOND HOLSTER | RIG | MAJOR | fights open with SHROUD | Holds one more weapon. (kept) | no |
| LEARN | FAST LEARNER | RIG | MAJOR | fights open with SHROUD | Earns double XP. (kept) | no |
| MENDER | MENDER | GUARD | MAJOR | fights open with PLATING | Fixer: every barricade within 2 cells of it mends 1 hp a tick (to the hp it had at the start of the round). (kept) | no |
| OVERRIDE | OVERRIDE | CORRODE | MAJOR | fights open with a virus on every corp wedge | +1 damage to a JAMMED unit, every hit. (kept) | no |
| OVERSEER | OVERSEER | INTEL | SIGNATURE (FIXER) | fights open with one more card in hand (twice) | Fixer: devices right next to it (the TINKER reach, 1 cell) work as if a TINKER stood beside them (MINE +3, SHOCK +2, TAR +1, SENTRY +1, a DECOY's first shot free). Counts once with TINKER. (kept) | no |
| PACK | PACK RAT | FLOW | MAJOR | fights open with one more energy | Keeps one more drafted weapon of any star at the end of a raid (a merged weapon is kept anyway, 1 per operator): it starts the next raid on it. With weapon lockers: its locker also holds one unequipped spare. (kept) | no |
| PIERCE | OVERPENETRATION | BLAST | MAJOR | fights open with EXPOSED on every corp wedge | Each hit also deals 1 to every unit on the node behind the target. (kept) | no |
| QUICK | QUICK DRAW | SURGE | MAJOR | fights open with THORNS | One more action on tick 1. (kept) | no |
| RANGEFINDER | RANGE FINDER | HUNT | SIGNATURE (GUNNER) | fights open with the weakest corp wedge MARKED (twice) | Gunner: no LONG-band damage penalty at any reach. (kept) | no |
| REACH | LONG ARM | INTEL | MAJOR | fights open with one more card in hand | +1 reach. (kept) | no |
| RESON | RESONANCE | BLAST | MAJOR | fights open with EXPOSED on every corp wedge | Its splash hits deal +1 for each other unit on the node (up to +3). (kept) | no |
| SCOPE | LONG SHOT | HUNT | MAJOR | fights open with the weakest corp wedge MARKED | +2 damage on hits at 4 or more nodes from the target. (kept) | no |
| SHOT | EXTRA MAG | SURGE | MAJOR | fights open with THORNS | +1 shot for each shooting weapon. (kept) | no |
| SHRAPNEL | SHRAPNEL | BLAST | SIGNATURE (SAPPER) | fights open with EXPOSED on every corp wedge (twice) | Sapper: its splash and blast damage +2. (kept) | no |
| SIGNAL | SIGNAL BOOST | JAM | MAJOR | fights open with WEAKENED on every corp wedge | Jams +1 and jam reach +1. (kept) | no |
| SKEET | SKEET | HUNT | MAJOR | fights open with the weakest corp wedge MARKED | +2 damage on Bikes and Drones. (kept) | no |
| STAR | STAR POWER | RIG | MAJOR | fights open with SHROUD | Its weapons count one star higher. (kept) | no |
| STATIC | STATIC BURST | CORRODE | SIGNATURE (HACKER) | fights open with a virus on every corp wedge (twice) | Hacker: each unit its jam hits also takes 2 (ignores armor). (kept) | no |
| SWARMTAC | SWARM TACTICS | MOMENTUM | SIGNATURE (HACKER) | fights open with FOCUS (twice) | Hacker: its AUTO weapons fire +1 shot for each other operator within 2 cells who holds an AUTO weapon (up to +3). (kept) | no |
| TANK | TANK BUSTER | HUNT | MAJOR | fights open with the weakest corp wedge MARKED | +2 damage on Heavies and Riots. (kept) | no |
| TRAINER | TRAINER | RIG | MAJOR | fights open with SHROUD | Every fielded operator earns +1 XP a round. (kept) | no |
| VETHANDS | VETERAN HANDS | RIG | SIGNATURE (GUNNER) | fights open with SHROUD (twice) | Gunner: +1 damage a hit per star above 1 of the weapon (a star 3 weapon +2, a star 4 +3). (kept) | no |
| W_ACID | ACID TIPS | CORRODE | MINOR | fights open with a virus on every corp wedge | Enhancer (SHRED): +1 damage to a unit already hit this round for each SHRED talent it touches (up to 2). (kept) | no |
| W_CHAIN | CHAIN SEAM | RIG | SEAM | fights open with SHROUD | Two overlapping talents whose raid roles form a chain: +1 damage per hit for this operative (up to 3 chains). (kept) | no |
| W_DEADSHOT | DEADSHOT | HUNT | SIGNATURE (GUNNER) | fights open with the weakest corp wedge MARKED (twice) | Gunner signature: +2 damage on hits at 4 or more nodes from the target; a hit that leaves a unit at 2 hp or less kills it. (kept) | no |
| W_EDGE | SHARP EDGE | SURGE | MINOR | fights open with THORNS | Enhancer (DAMAGE): +1 damage per hit for each DAMAGE talent it touches (up to 2). (kept) | no |
| W_FOREMAN | FOREMAN | GUARD | SIGNATURE (FIXER) | fights open with PLATING (twice) | Fixer signature: barricades on nodes within 2 of its spot +2 hp. (kept) | no |
| W_FUSE | SHORT FUSE | BLAST | MINOR | fights open with EXPOSED on every corp wedge | Enhancer (BOMBARD): splash damage +1 for each BOMBARD talent it touches (up to 2). (kept) | no |
| W_GHOST | GHOST HAND | JAM | SIGNATURE (HACKER) | fights open with WEAKENED on every corp wedge (twice) | Hacker signature: jams +1 and +2 damage to a JAMMED unit, every hit. (kept) | no |
| W_PATCH | PATCH KIT | GUARD | MINOR | fights open with PLATING | Enhancer (MEND): barricades within 2 of it mend +1 hp a tick for each MEND talent it touches (up to 2). (kept) | no |
| W_RELAY | RELAY | INTEL | MINOR | fights open with one more card in hand | Enhancer (SUPPORT): +1 reach for each SUPPORT talent it touches (up to 2). (kept) | no |
| W_RIG | RIG | RIG | MINOR | fights open with SHROUD | Enhancer (KIT): +1 armor against suppression for each KIT talent it touches (up to 2). (kept) | no |
| W_SANDBAG | SANDBAGS | GUARD | MINOR | fights open with PLATING | Enhancer (BLOCK): barricades on nodes within 1 of its spot +1 hp for each BLOCK talent it touches (up to 2). (kept) | no |
| W_SPIKE | JAM SPIKE | JAM | MINOR | fights open with WEAKENED on every corp wedge | Enhancer (SLOW): each unit its jam hits takes 1 more for each SLOW talent it touches (up to 2). (kept) | no |
| W_TILL | TILL | FLOW | MINOR | fights open with one more energy | Enhancer (ECON): each kill pays +1 credit for each ECON talent it touches (up to 2). (kept) | no |
| W_TRACER | TRACER | HUNT | MINOR | fights open with the weakest corp wedge MARKED | Enhancer (SNIPE): +1 damage on hits at 4 or more nodes for each SNIPE talent it touches (up to 2). (kept) | no |
| W_TRIGGER | HAIR TRIGGER | SURGE | MINOR | fights open with THORNS | Enhancer (DAMAGE): one more action on tick 1 for each DAMAGE talent it touches (up to 2). (kept) | no |
| W_WRECK | WRECKING CREW | SURGE | SIGNATURE (SAPPER) | fights open with THORNS (twice) | Sapper signature: +1 damage per hit and one more action on tick 1. (kept) | no |

Measuring switches `c2Net` / `c2Raid` (default 1, read only with `talentBoth` 1): 0 drops the NEW netrun faces (active opening and bench points) / the NEW raid face (the bench damage). `benchTalentPct` 10 (designer 5 to 10), `talentBand` 0 (the K5 proposals below, applied only at 1), `c2StackMax` 3.

SIGNATURE talents (T3: the class core; the existing ones, kept, 3 per class):
| class | signatures | why (one line each) |
|---|---|---|
| SAPPER | CQB, SHRAPNEL, W_WRECK | CQB: the close-in hit is the BRAWLER line; SHRAPNEL: the splash / blast line; W_WRECK: the one that adds rate (damage + a tick-1 action) |
| HACKER | STATIC, SWARMTAC, W_GHOST | STATIC: jam damage ignoring armor; SWARMTAC: the AUTO volley; W_GHOST: jam stronger + a jammed unit takes more |
| GUNNER | RANGEFINDER, VETHANDS, W_DEADSHOT | RANGEFINDER: no long-range penalty; VETHANDS: the merge sink (damage per star); W_DEADSHOT: far damage plus the execute |
| FIXER | HAGGLE, OVERSEER, W_FOREMAN | HAGGLE: the shop discount; OVERSEER: the device boost; W_FOREMAN: the barricade aura |

K5 band (active value 50 to 100 percent of the number it grows; the numbers are the page's tables `TAGDATA.c2_base`, listed so the designer / port can correct a base). Talents outside the band, old -> proposal (the proposal is applied only at `talentBand` 1: netrun stacks and the three raid levers; "listed" = a hard-coded raid number, not moved):
| id | tier | grows | raid now -> proposal | netrun now -> proposal |
|---|---|---|---|---|
| BANK | MAJOR | interest cap | 2/3 = 67 % | 33 % -> 2 stack(s) |
| CQB | SIGNATURE | damage within 1 cell | 2/2 = 100 % | 200 % -> 1 stack(s) |
| CROSS | MAJOR | traits learned | 1/3 = 33 % -> 2 (listed, hard-coded) | 50 % |
| EXEC | MAJOR | kill threshold hp | 2/7 = 29 % -> 4 (listed, hard-coded) | 100 % |
| HAGGLE | SIGNATURE | shop cost | 1/3 = 33 % -> 2 (listed, hard-coded) | 67 % |
| HEAD | MAJOR | first kill pay | 2/2 = 100 % | 33 % -> 2 stack(s) |
| MENDER | MAJOR | barricade mend a tick | 1/6 = 17 % -> 3 (listed, hard-coded) | 50 % |
| OVERSEER | SIGNATURE | mine damage (as a TINKER) | 3/8 = 38 % -> 4 (listed, hard-coded) | 40 % -> 3 stack(s) |
| PACK | MAJOR | weapons kept | 1/1 = 100 % | 33 % -> 2 stack(s) |
| RANGEFINDER | SIGNATURE | damage kept at long range | 1/2 = 50 % | 200 % -> 1 stack(s) |
| REACH | MAJOR | reach | 1/2 = 50 % | 20 % -> 3 stack(s) |
| SCOPE | MAJOR | damage at 4+ nodes | 3/2 = 150 % -> 2 (lever longShotDmg) | 100 % |
| SHRAPNEL | SIGNATURE | splash damage | 2/2 = 100 % | 200 % -> 1 stack(s) |
| STAR | MAJOR | weapon star | 1/3 = 33 % -> 2 (listed, hard-coded) | 50 % |
| SWARMTAC | SIGNATURE | extra shots (most) | 3/2 = 150 % -> 2 (lever swarmTacMax) | 100 % |
| TRAINER | MAJOR | xp a round | 1/3 = 33 % -> 2 (lever trainerXp) | 50 % |
| W_DEADSHOT | SIGNATURE | damage at 4+ nodes | 2/2 = 100 % | 200 % -> 1 stack(s) |
| W_FOREMAN | SIGNATURE | barricade hp | 2/6 = 33 % -> 3 (listed, hard-coded) | 100 % |
| W_GHOST | SIGNATURE | damage vs a jammed unit | 2/2 = 100 % | 200 % -> 1 stack(s) |
| W_PATCH | MINOR | barricade mend a tick | 1/6 = 17 % -> 3 (listed, hard-coded) | 50 % |
| W_RELAY | MINOR | reach | 1/2 = 50 % | 20 % -> 3 stack(s) |
| W_SANDBAG | MINOR | barricade hp | 1/6 = 17 % -> 3 (listed, hard-coded) | 50 % |
| W_TILL | MINOR | kill pay | 1/2 = 50 % | 33 % -> 2 stack(s) |

Bench face: a talent on a BENCHED operative gives `benchTalentPct` percent of its active value. Netrun: that many points a fight started toward one stack of the family opening bonus (100 points = one stack at the next fight, carried in `C.c2pts`), so a MAJOR on the bench opens one fight in ten; raid: that percent of the active damage-equivalent (100 x value / base) as percent damage to every fielded operative (e.g. a benched DMG: 10 % of 50 % = 5 % damage). New mechanic: none (the opening bonuses are the implant ones, the percent damage is the DUG IN carry). Bots: nothing changed (they pick talents by raid power as before; the new faces apply when the operative is the runner / on the bench).

## 2026-12-01 C4 (page v64-1, master lever `implantRaid`: 1; 0 = v63-1, every implant does what it did)
18 of the 54 implants carry a RAID half: scope BOTH, `applies_to` NETRUN + RAID, on the SAME family, `new_1201: true` in `implants.json`. The netrun effect is untouched. The half gives the operative that carries the implant ONE existing raid effect while that operative is in the raid (the same effect a minor talent of the family grows, read through the same `tc(o, id)` the talent uses, so preview == result), or `imxPct` (15) percent damage (the DUG IN fraction carry). Nobody else gets it: a benched carrier gives nothing; an implant whose carrier left the crew goes to the lowest id. Carrier (overnight default, designer to confirm): the runner that earned it in a netrun, else the operative with the fewest implants (lowest id); the start implant of a pair goes the same way. Families FUSE and STEER have no raid number and get no half (no new mechanic anywhere). Price switch `c4Price` (1): +`c4PriceAdd` (4) credits on every implant with a raid half (priced by value, T4); offer counts are unchanged (measured inside 1-3 per netrun, 6-10 per lifetime). The bot values an implant with a raid half `c4Val` (1) points higher in its reward pick (TKB.IVAL path); in the raid the bots read the half through the same effect list the power estimate reads.

Text: tooltip = the old text + " Raid: <one line>."; the operative's raid card shows a chip "<IMPLANT>: <line>" for each implant it carries with a half.

| id | name | family | netrun effect (unchanged) | raid half | price old -> new | new mechanic? |
|---|---|---|---|---|---|---|
| ACIDTIP | ACID TIP | CORRODE | Acid tip: the first payload each turn that puts virus on a corp segment also gives it CORRODE 1 (VIRUS). | Raid: +1 damage to a unit already hit this round. (existing: ACID TIPS damage to a hit unit (W_ACID)) | 16 -> 20 | no |
| AUTOLOADER | AUTOLOADER | SURGE | Autoloader: TURRETs and NODEs that fire from a payload (not a pointer) deal 1 more. Build: FIRE. | Raid: +15% damage on every hit. (existing: the percent-damage carry (DUG IN / bench), lever imxPct) | 18 -> 22 | no |
| BLASTDOORS | BLAST DOORS | GUARD | Blast doors: a GUARD blocks 1 more hit. Build: BLOCK. | Raid: barricades within 2 of its carrier mend 1 hp a tick. (existing: PATCH KIT barricade mend (W_PATCH)) | 18 -> 22 | no |
| CLUSTERPACK | CLUSTER PACK | BLAST | Cluster pack: the first area payload you play each turn also leaves EXPOSED 1 on every corp segment (SPLASH). | Raid: its carrier's splash damage +1. (existing: SHORT FUSE splash damage (W_FUSE)) | 16 -> 20 | no |
| CORTEX | OVERCLOCKED CORTEX | SURGE | Overclocked cortex: start every fight with FOCUS 1. | Raid: +15% damage on every hit. (existing: the percent-damage carry (DUG IN / bench), lever imxPct) | 17 -> 21 | no |
| DOSSIERCHIP | DOSSIER CHIP | HUNT | Dossier chip: the 2 corp segments with the least integrity start every fight MARKED (MARK). | Raid: +1 damage on hits at 4 or more nodes from the target. (existing: TRACER damage at 4+ nodes (W_TRACER)) | 15 -> 19 | no |
| HAIRTRIGGER | HAIR TRIGGER | MOMENTUM | Hair trigger: start every fight with FOCUS 2 and TRACED 1 (the first health you lose is doubled) (CHAIN, FIRE). | Raid: +15% damage on every hit. (existing: the percent-damage carry (DUG IN / bench), lever imxPct) | 16 -> 20 | no |
| HOLLOWPOINT | HOLLOW POINT | MOMENTUM | Hollow point: payload hits deal +1 on a segment with 3 or less integrity (CHAIN, SPLASH). | Raid: +15% damage on every hit. (existing: the percent-damage carry (DUG IN / bench), lever imxPct) | 10 -> 14 | no |
| LEDGERCHIP | LEDGER CHIP | FLOW | Ledger chip: end a turn with 0 energy left and you get +1 energy next turn (ENERGY). | Raid: each kill pays +1 credit. (existing: TILL kill pay (W_TILL)) | 14 -> 18 | no |
| MARKSMAN | MARKSMAN CHIP | HUNT | Marksman chip: payload hits deal +1 on MARKED segments (MARK). | Raid: +1 damage on hits at 4 or more nodes from the target. (existing: TRACER damage at 4+ nodes (W_TRACER)) | 10 -> 14 | no |
| NEURAL | NEURAL CACHE | INTEL | Neural cache: hand size +1. Build: DRAW. | Raid: +1 reach. (existing: RELAY reach (W_RELAY)) | 20 -> 24 | no |
| PLAGUE | PLAGUE VECTOR | CORRODE | Plague vector: your virus ticks on corp segments deal 1 more. Build: VIRUS. | Raid: +1 damage to a unit already hit this round. (existing: ACID TIPS damage to a hit unit (W_ACID)) | 17 -> 21 | no |
| PLATED | PLATED CHASSIS | GUARD | Plated chassis: start every fight with PLATING 1. | Raid: barricades on nodes within 1 of its carrier +1 hp. (existing: SANDBAGS barricade hp (W_SANDBAG)) | 15 -> 19 | no |
| POWERCELL | POWER CELL | RIG | Power cell: POWER payloads cost 1 less (never below 0). Build: POWER. | Raid: +15% damage on every hit. (existing: the percent-damage carry (DUG IN / bench), lever imxPct) | 26 -> 30 | no |
| ROOTACCESS | ROOT ACCESS | JAM | Root access: SCRAMBLE, DISARM, SPOOF, LOCKDOWN and STALL draw 1. Build: DISABLE. | Raid: each unit its carrier's jam hits takes 1 more. (existing: JAM SPIKE jam damage (W_SPIKE)) | 16 -> 20 | no |
| SHAPED | SHAPED CHARGES | BLAST | Shaped charges: every area hit (OVERLOAD, SALVO, DETONATE, TIME BOMB, SHRAPNEL, BARRAGE, FIRESTORM, ORBITAL STRIKE) deals 1 more. Build: SPLASH. | Raid: its carrier's splash damage +1. (existing: SHORT FUSE splash damage (W_FUSE)) | 17 -> 21 | no |
| SNARE | SNARE | JAM | Snare: a corp segment you SCRAMBLE, DISARM or SIGNAL LOSS is WEAKENED 2 (DISABLE). | Raid: each unit its carrier's jam hits takes 1 more. (existing: JAM SPIKE jam damage (W_SPIKE)) | 10 -> 14 | no |
| THORNCOAT | THORN COAT | RIG | Thorn coat: start every fight with THORNS 1. | Raid: +1 armor against suppression. (existing: RIG armor against suppression (W_RIG)) | 14 -> 18 | no |


## 2026-12-01 C5 (page v65-1, master levers `dmgTypeRule`, `shieldRule`, `behaviorRule`: each 1; all three 0 = v64-1, every hit and every wave is what it was)
Raid side only. The corp never scales off the player's build: the four units sit in FIXED wave sets by Heat band, the raid seed picks the set as before. Order of one hit: type multiplier, armor, shield, integrity (ENGINE_ORDER.md section AA). Machines only, no people.

| id | name | one-line look | body | behaviors | defense | enters (replaces, one for one; same wave size) | `new_1201` |
|---|---|---|---|---|---|---|---|
| A | Aegis Walker | two-legged walker under a humming field emitter | ROBOT | defaults | SHIELD 5 (the pool; no regrow), hp 10 | Heat 50 set 0 (H becomes A: A, B); Heat 100 set 3 (H becomes A: A, D, W, E) | yes |
| Z | Shade Rover | low rover with a dampened hull, no lights | VEHICLE | approach STEALTH (hidden until 3 cells from an operative, 5 with a SPOTTER; a BEACON within 2 reveals it; any hit reveals it) | hp 8 | Heat 75 set 0 (S becomes Z: H, B, Z); Heat 100 set 0 (S becomes Z: H, B, Z, D) | yes |
| K | Crawler | siege tracked hauler, slabs of plate | VEHICLE | speed SLOW (moves on every 2nd step) | armor 1, hp 16 (breach 4, smash 3 as the Heavy) | Heat 75 set 2 (H becomes K: K, D, M); Heat 100 set 1 (R becomes K: K, D, W, M) | yes |
| N | Scrap Swarm | a shoal of scuttling scrap bodies | ROBOT | group SWARM (one wave entry = a pack of 3 bodies) | hp 3 a body | Heat 50 set 1 (D becomes N: R, N); Heat 100 set 2 (B becomes N: R, N, S, F) | yes |

Lever rows (`levers.json`): campaign `dmgTypeRule`, `shieldRule`, `behaviorRule` (1, `old_value` 0); raid `rDmgType`, `rShield`, `rBehavior` (0; `wsLv` sets them from the campaign levers), `dtStrongPct` 150, `dtWeakPct` 50, `dtApPct` 100, `shEnergyMul` 2, `stealthR` 3, `stealthSpot` 2, `slowEvery` 2, `swarmPack` 3, `HPA` 10, `shA` 5, `HPZ` 8, `HPK` 16, `HPN` 3, `shRegrow` 0.

The type x defense table as built (STRONG = +`dtStrongPct`-100 percent of the hit, rounded down; WEAK = -(100-`dtWeakPct`) percent, rounded down, never below 1; armor and shield are their own steps): KINETIC strong vs unarmored INFANTRY, armor cuts it; ENERGY ignores armor, a shield absorbs it `shEnergyMul` times; BURN strong INFANTRY / weak ROBOT; CRYO strong FAST / weak VEHICLE; SONIC strong RANGED, SWARM, breaks a SHIELD / weak ARMOR; VIRUS strong ROBOT, VEHICLE / weak INFANTRY; PIERCE passes a shield; DISRUPT breaks it and jams a machine; AP = the existing armor-ignoring flag (`dtApPct` 100; 50 is the brief's "AP halves armor" reading, listed not chosen). No existing weapon carries BURN, CRYO, SONIC, VIRUS, PIERCE or DISRUPT: those rows are exercised by the fixture and wait for the weapon drop C6.

Text: a weapon card shows its type line ("ENERGY: ignores armor, shields absorb it twice"); the unit sheet shows the unit's type pairings in one line; the unit lines name shield, hidden, slow and pack.

Existing objects whose `strong_vs` gained values (exporter table `OBJECT_STRONG`; each carries `new_1201: true` in `weapons.json` / `devices.json`; no number or rule of the object changed; the engine rule behind each is in the census method note):

| id | type | family | strong_vs added | why (the rule that exists) |
|---|---|---|---|---|
| LONG | weapon | HUNT | OPERATIVES, RANGED | reach 4: it hits the Sniper / Mortar before they close |
| CROSS | weapon | HUNT | SLOW | burst: a SLOW unit stays in reach twice as long |
| MORTAR | weapon | BLAST | SLOW | burst on the node a SLOW unit still stands on |
| CHARGE | weapon | GUARD, BLAST | SWARM | the wall blast hits every body on the node |
| DECOY | device | INTEL | OPERATIVES, RANGED, FLANK | the ranged phase aims at a DECOY in reach first |
| SENTRY | device | HUNT | FLANK | a device at the back shoots a Flanker |
| TAR | device | JAM | DEVICES | a slowed Wrecker does not reach the devices |
| GATE | device | STEER | DEVICES | a redirected Wrecker leaves the devices behind |
| BEACON | device | INTEL | STEALTH | reveals a STEALTH unit within beaconReach |
| MINE | device | BLAST | STEALTH, SWARM | hits a hidden unit unseen; the splash hits every body of a pack |
| SHOCK | device | BLAST | STEALTH | the fence hits a hidden unit |

## 2026-12-01 C6 (page v66-1, master lever `weaponC6`: 1; 0 = v65-1, no new weapon is offered and no new state exists)
Raid side. Eight weapons of the template's 20 ideas (section 7) plus the VIRUS weapon the list lacks, placed on the axes; each has ONE unique effect (what it does that no other weapon does). Machines and devices only, no people. Numbers are levers (`levers.json` raid rows, defaults below); none is tuned (designer B3: pairing numbers are tuned once, after the weapons exist). Rules: ENGINE_ORDER.md section AB; checks: `c6_fixture.js`.

The 21-row mapping (idea -> what is it):

| # | idea | the weapon that is it | tags match? |
|---|---|---|---|
| 1 | auto-turret | existing: the TURRET asset and the SMG (AUTO, KINETIC) | yes; no row added |
| 2 | sniper nest | existing LONG (HUNT, HEAVY, KINETIC, AP at star 4; strong_vs OPERATIVES, RANGED from C5) | all but the MARKED state (no engine rule for it): not added |
| 3 | flak cannon | existing FLAK (BLAST, HEAVY, EXPLOSIVE) | yes |
| 4 | railgun (ENERGY, LINE, PIERCE) | NEW GAUSS (the Rail Rifle is the KINETIC AP rifle; nothing passed a shield) | n/a |
| 5 | shotgun barricade | existing SHOTGUN (HEAVY) and NAIL (BUILD); the KNOCKBACK synergy exists | KNOCKBACK tag not added (the engine reads it from the synergy) |
| 6 | siege mortar | existing MORTAR (EXPLOSIVE, INDIRECT) | yes |
| 7 | micro-missile pod | BUILT in C6b: NEW POD (SPLIT; section C6b below) | n/a |
| 8 | thermite | NEW THERM | n/a |
| 9 | cluster bombs | existing GL (its star-4 CLUSTER) | yes |
| 10 | proximity mines | existing MINE device; CHARGE and WIRE already fire on contact (WIRE is re-roled TRAP) | yes |
| 11 | cryo | NEW CRYO | n/a |
| 12 | sonic | NEW SONIC | n/a |
| 13 | EMP | NEW EMP | n/a |
| 14 | gravity well | existing devices GATE and LURE (PULLED); not a weapon | - |
| 15 | riot foam | existing TAR device and SLICK (SLOWED); HELD comes from a block | - |
| 16 | tesla | NEW TESLA | n/a |
| 17 | prism laser | NEW PRISM | n/a |
| 18 | microwave | existing PULSE (ENERGY, row beam) | LINE tag not added |
| 19 | plasma | existing LANCE (ENERGY, AP, EXPOSED at star 4) | yes |
| 20 | orbital beacon | BUILT in C6b: NEW ORBIT "Strike Marker" (DELAYED; section C6b below; the BEACON device keeps its name) | n/a |
| 21 | VIRUS weapon | NEW WORMP | n/a |

New weapons (every row `new_1201: true`, `n6: true` on the page; stats beside the sibling of the same role at the same star, damage a tick before the type step: EMP 2 = Pulse Beam 2, WORMP 2 = Drone Swarm 2, GAUSS 4 = Rail Rifle 4, SONIC 1 a unit = Slick Grenade 1, CRYO 2 = Pulse Beam 2, TESLA 2 = Drone Swarm 2, PRISM 2 up to 6 = Marksman Rifle 3 / Rail Rifle 4, THERM 2 a tick for 3 ticks = Shaped Charge 4):

| id | name | one-line look | axes | its ONE unique effect |
|---|---|---|---|---|
| EMP | Arc Disruptor | a squat emitter dish on a tripod with crackling coils | JAM, TECH, ENERGY + DISRUPT; cost 3, 1 shot 2, reach 2; strong vs ROBOT, VEHICLE, SHIELD; applies DISRUPTED; role SLOW | the only weapon that stops a ROBOT or VEHICLE cold: it cannot move or fire for `disruptTicks` 3 ticks, and a shield pool is emptied |
| WORMP | Worm Projector | a bulky cable-fed projector with a glowing green port | CORRODE, TECH, VIRUS + DOT; cost 3, 2 shots 1, reach 2; strong vs ROBOT, VEHICLE; applies CORRUPTED; role SHRED | the only weapon whose damage is carried by the target and jumps: CORRUPTED ticks `corDot` 2 for `corTicks` 4 (armor ignored) and passes to the nearest unit within 2 cells when its carrier dies |
| GAUSS | Gauss Railgun | a long rail barrel between two heavy capacitor banks | HUNT, HEAVY, ENERGY + PIERCE + LINE; cost 4, 1 shot 4, reach 3; strong vs ARMOR, SHIELD; role SNIPE (rarity 3) | the only weapon that passes a shield pool whole, and its slug also hits the unit behind its target |
| SONIC | Sonic Resonator | a ring of stacked speaker cones on a pole | JAM, TECH, SONIC, delivery AURA; cost 3, 1 hit 1 on every visible unit in reach 2 a tick; strong vs RANGED, SHIELD, SWARM; applies STUNNED; role SLOW | the only weapon with no aim: it hits EVERY visible unit in reach each tick, breaks shields, and a RANGED unit it hits is STUNNED (`stunTicks` 2: cannot fire or move) |
| CRYO | Cryo Projector | a frosted coolant tank with a wide nozzle | JAM, TECH, CRYO; cost 3, 1 shot 2, reach 2; strong vs FAST; applies SLOWED, FROZEN; role SLOW | the only weapon that stacks a slow into a stop: a hit SLOWS (`slowTicks` 4, every 2nd step), a second hit on a SLOWED unit FREEZES it (`frzTicks` 3, no move) |
| THERM | Thermite Trap | a flat ground plate with a canister of white powder | FUSE, BUILD, BURN + TRAP + DOT, PLACED; cost 3, `trapUses` 2 a round, burn 2 a tick (x star); strong vs INFANTRY, SWARM; applies BURNING; role TRAP | the only placed thing that sets a unit alight when it steps on: BURNING ticks `burnDot` for `burnTicks` 4 (BURN: +50 percent on infantry, half on a ROBOT) |
| TESLA | Tesla Coil | a ribbed spire with a ring of blue arcs | SURGE, TECH + AUTO, ENERGY + CHAIN; cost 3, 2 shots 1, reach 2; strong vs SWARM, ROBOT; role RATE | the only weapon that hits a second cell with one shot: each shot arcs to the nearest other unit within 2 cells of its target |
| PRISM | Prism Laser | a glass prism on a gimbal splitting a thin red beam | HUNT, RAMP, ENERGY; cost 3, 1 shot 2, reach 3; strong vs BOSS, SLOW; role SNIPE | the only weapon whose damage grows: +1 for every earlier hit on the same unit this round, up to +4 |

States (all `state_holder` UNIT, one rule each, never carried into the next round; lifetime counts the tick the state lands, so N ticks show on N-1 frames; shown on the unit by a frame letter D, U, F, L, B, C; DISRUPTED, STUNNED and FROZEN make a unit HELD for the chains):

| state | letter | lifetime lever | rule | answered by / read by |
|---|---|---|---|---|
| DISRUPTED | D | `disruptTicks` 3 | a ROBOT or VEHICLE cannot move or fire | `answered_by_damage_tag` DISRUPT for ROBOT and VEHICLE (C5 table); read by the HELD chains |
| STUNNED | U | `stunTicks` 2 | a RANGED unit cannot fire or move | SONIC answers RANGED (C5 table); read by the HELD chains |
| SLOWED | L | `slowTicks` 4 | moves only every `slowEvery`-th step | CRYO answers FAST (C5 table); read by the CRYO second-hit rule |
| FROZEN | F | `frzTicks` 3 | cannot move | read by the HELD chains |
| BURNING | B | `burnTicks` 4 | `burnDot` x star a tick, BURN type, no armor step | THERM answers INFANTRY |
| CORRUPTED | C | `corTicks` 4 | `corDot` x star a tick, VIRUS type, no armor step; spreads on death | WORMP answers ROBOT, VEHICLE |

Roles: TRAP (THERM, WIRE re-roled) and RATE (TESLA, BOUNTYG re-roled) exist as weapon roles; both are partners in the SHRED + ANY and ECON + COMBO chain groups and count in a crew only with the lever (the re-roles are inert labels at lever 0); the class table gains `CLASS_ROLES6` (SAPPER TRAP, HACKER RATE; the exported class family stays the two old roles: the schema allows two).

Offers (dilution, numbers from `c6_fixture.js`): the new weapons enter the same rarity-weighted shop, Resupply, armory, order list and reward pool with their rarity (seven uncommon, GAUSS rare); the old weapons are 100 percent of the weapon slots without the lever and 75.9 / 75.4 / 73.7 / 72.1 percent in raids 1 / 2 / 3 / 4 with it (one old weapon: 4.2 percent of a slot at the average weight, 3.0 to 3.2 with the lever).

Bots: the placement bot reads the exact forecast, so nothing changed; the draft bot values a weapon by its `WV` entry (new rows added) plus its synergy bonus and buys it through the same shop code (the random-move campaigns of `cell_fuzz.js` / `wheel_fuzz.js` run with the lever on). C5 leftover (lever `rWeapon6`): a TURRET asset reveals a STEALTH unit within `stealthR` cells (the assets-only defense could not touch a Shade Rover or a Crawler).

Existing rows touched (data only): WIRE roles + TRAP, BOUNTYG roles + RATE; no number of an old weapon changed.

Census (`TAG_CENSUS.md`, regenerated): UNANSWERED enemy values 3 -> 0 (ROBOT: EMP, TESLA, WORMP; VEHICLE: EMP, WORMP; SHIELD: EMP, GAUSS, SONIC); ORPHAN tag values 23 -> 20 (damage tags PIERCE, CHAIN, DISRUPT, DOT, TRAP and the types BURN, CRYO, SONIC, VIRUS and the fire pattern RAMP are carried and read; the damage tag LINE is read through GAUSS; the states DISRUPTED, FROZEN, BURNING, CORRUPTED, and the old SLOWED and STUNNED are read by the new ops condition `r_unit_state`; INDIRECT stays orphan); FUSE raid readers 0 -> 3 and raid makers 2 -> 4; SURGE raid readers 6 -> 9; JAM raid makers 11 -> 14; the MOMENTUM raid maker line is NOT filled (no C6 weapon pays on a kill). The weapon x unit kill table (`balance/c6_kill_table.js`, ten entries of one unit, one level-3 GUNNER on the reference spot, eight ticks, kills; the Scrap Swarm is 30 bodies):

```
weapon	T	B	H	R	D	S	W	M	F	E	A	Z	K	N
SMG	3	2	0	0	4	0	1	0	0	0	1	3	0	12
PULSE	0	1	0	0	0	0	0	0	2	0	0	0	0	1
EMP	2	2	0	1	0	0	0	0	0	0	0	0	0	4
WORMP	2	5*	0	0	8	0	3	0	0	0	2	6*	0	30*
GAUSS	6*	5*	2*	4*	6	0	4*	0	0	0	4*	6*	2*	14
SONIC	4	0	0	0	10*	0	0	0	0	0	0	4	0	24
CRYO	0	2	0	0	0	0	0	0	0	0	0	0	0	4
THERM	2	0	0	0	0	2*	0	0	0	0	0	0	0	2
TESLA	4	2	0	2	6	0	2	0	0	0	2	4	2*	10
PRISM	2	2	1	2	4	0	2	0	0	0	2	2	1	4
* = the most kills among the eight new weapons on that unit (ties starred)
columns each new weapon is best on: EMP 0, WORMP 3, GAUSS 8, SONIC 1, CRYO 0, THERM 1, TESLA 1, PRISM 0
```

## 2026-12-01 FX1 (page v67-1, levers `boss1Ruled` and `tagReads2`: each 1; both 0 = v66-1)
No new content id. Rule changes only (designer rulings B1, B2, B5):
- `boss1Ruled`: the AUTOCLAVE quarantine seals ANY wedge (yours too) in its fixed order; a sealed wedge of yours does nothing, cannot be targeted or hurt, holds its statuses; no "two corp wedges stay open", no "never the last corp wedge", no CORE rule; the win is owning every wedge. Dev scenarios only (lever `bossProto`); not in the campaign.
- `tagReads2`: raid chains read BLOCK and MEND as one GUARD group; SKEET (and the ANTIAIR mod) hits every FLYING enemy (EMP Drone in, Bike out); "disable" payoffs (ROOT ACCESS draw, SNARE weak) read the JAM family (SOFT SPOT, DEADLOCK, CORDON in). Side effects: `TAG_READS.md` SAME2 rows.

## 2026-12-01 G1 (page v68-1, master lever `wheel2`: 1; 0 = v67-2, the v54 wheel and every talent as it was) -- HANDOFF: steps 1 and 2 (raid form) built
Source: sheet `effects_by_class_2026-12-01.html` round 3 and the round 1 / 2 rulings. New file `data/talent_wheel2.json` (one row per sticker, `id_map` old -> new). New ids (`new_1201`): twelve CROSS-TRAINED stickers `CT_<signature id>` (major, one per signature, never offered to that signature's class). Retired (`retired_wheel2`): `CROSS` (becomes the twelve), `W_CHAIN` (no chain seam). Tier changes (id kept, name survives): EXTRA MAG `SHOT`, LONG ARM `REACH`, STAR POWER `STAR`, HOLLOW POINTS `DMG`, SIGNAL BOOST `SIGNAL`, SKEET, TANK BUSTER `TANK` major -> minor; TRACER `W_TRACER`, ACID `W_ACID`, SPIKE `W_SPIKE` minor -> minor that adds a tag to the signature; MENDER signature -> bench major; MINORs lose "touches" (adjacency).
| id | name | kind | netrun line | raid line | built |
|---|---|---|---|---|---|
| CQB, SHRAPNEL, W_WRECK, STATIC, SWARMTAC, W_GHOST, RANGEFINDER, VETHANDS, W_DEADSHOT, HAGGLE, OVERSEER, W_FOREMAN | the 12 signatures | SIGNATURE | in `talent_wheel2.json` `text_netrun` | `text_raid` + `sig_n` / `sig_reach` (raid) | raid: yes; netrun: no |
| 13 common majors, 3 bench majors, 12 CT_* | see the sheet | MAJOR | `text_netrun` | `text_raid` | CT_* raid (half strength): yes; EXECUTIONER threshold, LONG SHOT (+1 reach) raid: yes; the rest raid: as the old effect, unchanged; QUICK DRAW, CHAIN RUNNER, OVERRIDE, FORTIFIER, TRAINER, bench rules: NOT built |
| 18 minors | see the sheet | MINOR | `text_netrun` | `text_raid` | raid effects of the old W_* / flat minors pass through; EXTRA MAG / LONG ARM raid: yes (signature number / reach); EDGE, RELAY, STAR POWER, TRACER, ACID, SPIKE raid: NOT built; every netrun face: NOT built |
New mechanic: none yet beyond the wheel shape and the signature numbers. Readings to confirm are in the G1 report.

## 2026-12-01 G1c (page v68-3, lever `wheel2`; 0 = v68-2) -- the raid lines of the majors and minors, the raid active list, two pick moves
Source: sheet `effects_by_class_2026-12-01.html` round 3. Built (raid form): QUICK DRAW (acts on tick 0 before the corp enters or moves; the old tick-1 extra action is gone), CHAIN RUNNER (a killing shot buys one more shot, the extra buys none), OVERRIDE (a jam that wears off a unit: that unit takes 3), FORTIFIER (a barricade next to it stops at 1 integrity in round 1), TRAINER (+1 option on a Resupply roll, the setup weapon shop and a level-up offer while a stationed operative holds it), EDGE (first hit each round +1, per operative), RELAY (devices it stands next to reach +1: SENTRY, DRONE, LURE, BEACON, MAST), STAR POWER / TRACER / ACID / SPIKE (the core signature's hits: EXPOSED / MARKED / loses 1 armor / slowed, on the existing unit states EXPOSED, SHRED and SLOW plus a new MARKED). Also: SKEET and TANK BUSTER stack; a wheel2 TILL no longer loses to a weapon's own pay. Raid active list per stationed operative; the raid operative page shows the raid line first. Moves `holster:OPID:KEY` (SECOND HOLSTER pick) and `mend:W` (MENDER "of your choice"). BANKER / FAST LEARNER / MENDER pay after a netrun and after a raid; FAST LEARNER: each operative that took part. Texts: AP ROUNDS (netrun), GHOST (netrun) as resolved; the twelve CROSS-TRAINED rows have one line each in both modes.
| id | raid line as built | reading to confirm |
|---|---|---|
| QUICK | one action per weapon on tick 0 | tick 0 sees only the first entry batch (the units at the gate) |
| COMBO | a killing shot of the base action adds one shot | "acts once more" = one more shot of that weapon, once per killing shot |
| OVERRIDE | 3 raw damage when a jam wears off | flat, no armor; once per wear-off |
| FORT | wall within 1 of the operative stops at 1 in round 1 | "next to it" = within 1 cell; every barricade and weapon wall |
| TRAINER | +1 option: Resupply, setup shop, level-up sheets | the post-raid draft and round-1 armory do not count |
| EDGE | +1 on the operative's first hit of the round | per operative; stacks |
| RELAY | +1 reach on devices within 1 | SENTRY, DRONE, LURE, BEACON, MAST count |
| STAR / TRACER / ACID / SPIKE | EXPOSED / next hit +1 / armor -1 (SHRED) / slowed (SLOW mod's value) | the signature's hit is listed per signature in ENGINE_ORDER AE; FIXER signatures and CROSS-TRAINED ones carry no tag |

## 2026-12-01 G2 (page v69-1, master lever `scope2`: 1; 0 = v68-3; second lever `implPrice2`: 1; 0 = the old implant prices) -- doctrines are campaign rules, implants are netrun-only and dearer
Source: sheet `effects_by_class_2026-12-01.html` round 3 ("Who affects what", "Doctrines", "Implants"); rulings round 1 (scope per power source), round 2 (5A, 6A, SCORCHED EARTH), A3 (an implant belongs to one operative), A4 (implants above every other shop item, about 32 to 45). Every new row carries `new_1201: true`. Detail: ENGINE_ORDER.md section AF. The C1 + C3 faces (opening bonuses and raid levers of the doctrines), the LEAK combo, the old SCORCHED EARTH bank and the C4 raid halves are OFF at scope2 1 (their code stays behind scope2 0).
| id | doctrine (sheet text) | page rule it reads | status | reading to confirm |
|---|---|---|---|---|
| b_cell_doctrine_open_source | OPEN SOURCE: one extra payload choice on every reward page | `3 + cellFx(reward_cards)` cards on every street reward page and the SUPPLY LINES page | built (unchanged rule) | "reward page" = the fight / elite / rack reward page and the new start page, not the Mainframe shop |
| b_cell_doctrine_leak | LEAK: you see where the next raid comes from one step earlier | `cellLeak`: the route of the raid at the next unfired Heat threshold on the netrun-complete page (the queued raid's route as before) | built (no combo now) | "one step earlier" = before the raid is queued; the combo code path stays and finds no `combo_of` |
| b_cell_doctrine_early_warning (new) | EARLY WARNING: the wave preview shows one round further ahead | `incomingHtml` / `incomingText` depth `+ wavePre` (raid lever set by `wsLv`, read by the preview only) | built | "wave preview" = the INCOMING list of the raid screen and API text; the waves are not changed |
| b_cell_doctrine_discipline | CELL DISCIPLINE: after a raid each benched operative gains half the XP of the best active one | `cellAfterRaid` (unchanged) | built | none |
| b_cell_doctrine_scorched | SCORCHED EARTH: a netrun can still start from a disabled site, as if you owned it | `reachInfo`, `stnFallback`: a site the corp took keeps its station and its tap (no remote Heat) | built | "disabled site" = a site in state taken (a claimed site the corp retook); the operative stationed there still sits out raids (it is not on a road we own) |
| b_cell_doctrine_supply_lines (new) | SUPPLY LINES: every runner picks a payload reward at the start of a netrun | `startStreet`: a reward page (card:K / skip / reroll) before the first node | built | "netrun" = each street run (each runner start), "payload" = a card of the runner's class pool (3 + reward_cards offered) |
| b_cell_doctrine_deep_bench (new) | DEEP BENCH: the bench holds one more operative | `rosterCap` + 1 (bench = roster cap - active max) | built | a doctrine turned off (cracked wedge) with the roster over the cap forces no sale |
| b_cell_doctrine_safehouse (new) | SAFEHOUSE: one more operative can be active | `activeMax` + 1 (operatives that fight in a raid) | built, no raid slot added | the raid slots (emplacement slots) are `siteSlots` / `slotCfg`, not read; the extra operative is one more fighter; the roster cap is unchanged, so without DEEP BENCH the bench shrinks by one; raid bots (`botCount`) fill `activeMax - active` places as before |
| b_cell_doctrine_black_budget (new) | BLACK BUDGET: every HQ action costs 2 credits less (at least 1) | `hqPay`: the workshop buys (slot, inv, dev star, depot, vault, repair, order) | built | "HQ action" = the workshop (`ws:*`); the safehouse shop (Heat, net, HQ repair, cards) and the raid shop are not; with HARDLINE the 2 is taken first, then the half |
| b_cell_doctrine_hardline | HARDLINE: /root repairs cost half | `hqPay`: `ws:repair` and `shop:hq`, `ceil(price / 2)` | built | "/root repair" = the repair of HQ integrity (aimed or not) in the workshop and the safehouse shop |
| b_cell_doctrine_entrench | ENTRENCH: stationing or moving an operative between sites is free | `moveFree` (stations): the `:free` move only, no Heat or credits | built | pins (`pinOf`) still apply; remote-run Heat at launch is a launch cost, unchanged |
| b_cell_doctrine_ghost | GHOST PROTOCOL: the first netrun after a raid adds no Heat | `ghostStart` / `ghostOn`: `clearHeat` (netrun, T3 hack), `eliteHeat`, `deathHeat`, remote-launch Heat are 0 in the first netrun launched after a raid | built | no raid yet = no free netrun; restoring the safety net and restation Heat are not netrun Heat; a raid mid-street still adds its Heat |
Bots: the pick order is the old six (OPEN SOURCE, GHOST PROTOCOL, HARDLINE, ENTRENCH, CELL DISCIPLINE, SCORCHED EARTH) and then LEAK, EARLY WARNING, SUPPLY LINES, DEEP BENCH, SAFEHOUSE, BLACK BUDGET.
Implants (scope2 1): `scope` NETRUN for all 54 (the 18 `raid_half` rows are gone, the raid card chips and the " Raid: ..." text with them). The carrier rule (A3) stays and now acts: an implant belongs to the operative that earned it and is active in a street when that operative is the runner (`runImps`); a lost carrier's implants go to the lowest-id operative (as C4 built it); the carrier is shown on the implant chips and in the state text. Prices (`implPrice2`): the 54 implants in the old value order (old price, then id) take 32 .. 45 in equal steps (rounded); old price in `price_credits_old`. Reading to confirm: "above every other shop item" holds for the base prices (cards 8 to 18, safety net 30, HQ repair 22, Heat deflect 18 and up) but not for the rising ones: a removal (10 + 5 per use), an upgrade (14 + 5 per use) and a workshop weapon slot (30 + 15 per slot bought) pass 32 after a few uses. The designer asked to re-measure, not to tune: the counts are in the export README (G2).

## 2026-12-01 G3 (page v70-1, master lever `assist2`: 1; 0 = v69-1) -- the class bench assists
Source: sheet `effects_by_class_2026-12-01.html` round 3 ("Bench assists: one per class", "Bench majors", the TRAINER row); rulings round 1 (bench majors modify the bench helper; TRAINER netrun "benched units can be used twice instead of once") and round 2 (2B: one fixed assist per class, the same for all its operatives), round 2 call 3B (TRAINER raid = the extra upgrade option, unchanged). Every new row carries `new_1201: true`. Detail: ENGINE_ORDER.md section AG.
| id | sheet text (netrun / raid) | page code path reused | status | reading to confirm |
|---|---|---|---|---|
| b_assist_sapper | Put a TIME BOMB on one corp wedge, free / Drop a mine on any node | netrun: `chargeSet` (the TIME BOMB card's own record and numbers); raid: `addDev` entry + `placeDev` (the bought MINE's `whyDev` checks and burst) | built | netrun: the runner's SAPPER synergy / FUSEWIRE cut applies as for the card; raid: "any node" = any road cell that passes the bought mine's own placement rules, it is a normal device (not counted against the device inventory) |
| b_assist_hacker | Disable one corp wedge for a turn / Jam every unit on one node for 2 ticks | netrun: the scrambled list (SCRAMBLE card); raid: `u.jam` (the JAMMER's state) | built | netrun: "for a turn" = this END TURN's protocol; raid: the order is carried out in ticks 1 and 2 of the next round on the units standing on the node then (survivors and the first entries stand on the lane-front nodes, the only legal nodes), so units that enter later are not jammed |
| b_assist_gunner | Deal 4 to one corp wedge / One shot of 4 at any unit in sight | netrun: `hit()` single target (card damage class: the shield rule and ADAPT apply, no runner talent, implant or first-hit bonus adds); raid: one KINETIC hit (`dtAdj`, armor, shield) at tick 0 of the next round | built | raid: "in sight" = within the reach and shape of a fielded operative (`reachOfOp`, `reachShape`, its sockets with the dock rule) when ordered, so only units already on the road (survivors) can be shot, not units that have not entered; a hidden STEALTH unit is not in sight; the type is KINETIC (the turret and mine type) |
| b_assist_fixer | Put 4 GUARD on one of your wedges / Fully mend one barricade | netrun: `s.guard` (the GUARD card's list, +4 hits blocked); raid: a BARRICADE device to `devHp0` | built | netrun: 4 = hits blocked (the GUARD card's unit), added to any GUARD already there; raid: only a barricade DEVICE below full hp is a target (a BUILD weapon's wall is rebuilt every round, nothing to mend) |
| MENDER rider | its bench assist also mends 2 on your weakest wedge / weakest barricade | netrun: lowest integrity wedge of yours, ties lowest index; raid: lowest hp barricade device, ties lowest id | built | "weakest" among wedges / barricades that are not sealed / at full hp (a full barricade is skipped) |
| BANKER rider | makes your next payload free / your next Resupply buy cost 2 less | netrun: `s.asFree` read by the payload cost; raid: `s.asOff` read by `costOf`, `devCostS`, `modCostS` | built | netrun: used up by the next payload that is not X-cost; raid: any weapon, device or mod buy counts as "Resupply buy", price floor 1, one buy |
| FAST LEARNER rider | draws 1 payload / gives one operative one more action this round | netrun: `drawN` (the draw ceiling and THROTTLE still apply); raid: `t1extra` + 1 | built | raid: the operative is the first fielded one by spot with a shooting weapon (the rule picks it, you do not choose); "one more action" = one more action on tick 1 (the TRIGGER's form) |
| TRAINER (netrun) | each bench assist can be used twice instead of once | `cfg.as.uses` (the runner's wheel) | built | the RUNNER must hold it (it acts as a netrun major of the runner); a benched TRAINER does nothing; the raid side stays the extra upgrade option |
Rule (all four): every BENCHED operative (netrun: every crew member but the runner, stationed and pinned ones included; raid: the crew not in the raid roster and not away) offers its assist once per fight / once per raid stop (a route's stops each have their own use), a free move (no energy, no credits, no turn end), in a raid only while planning a round (before START ROUND, any round). One button per target on the fight and raid screens, name, class and line shown, spent ones dimmed with the reason; the move list shows the exact forecast (fight: the assist, then END TURN; raid: the round forecast).
Bots: fight, before each play decision the first bench operative with a legal target uses its assist on the wedge with the best `TKB.evalS` after it (ties lowest wedge), so on turn 1; raid, just before START ROUND each assist goes on the target with the best round forecast (ties lowest id). Implants and doctrines do not touch assists (no "bench implants" yet).

## 2026-12-01 G4 (page v71-1, levers `assistRaid` 0 and `implFree2` 1; `assistRaid` 1 + `implFree2` 0 = v70-1) -- bench assists netrun-only, free implants two per netrun
Source: DECISIONS "Designer rulings on the wheel / doctrine / implant / assist readings (after G1c, G2, G3)", item 8 ("I dont think I want active bench actions for raids, only in netrun combats") and item 10 ("Only free implants should be two per netrun, one potential event or stash and the final boss. But we replace the boss reward implant for some tier levels with doctrines or talent sheets").
Every place the page hands out an implant without payment, and what each does now:
| source (code path) | v70-1 | v71-1 (`implFree2` 1) | status | reading to confirm |
|---|---|---|---|---|
| elite fight reward (`isEliteNode`, the reward built on a street win; move `imp:K`) | pick 1 of 2 | none: the card offer only (rich: rarer cards, power pick / unique roll as before) | built | falls back to the card pick, no credits added |
| mid-street server rack (rack, layer < depth) | pick 1 of 2 | none: cards only (rack bank and health still pay) | built | same fall-back |
| final server rack = the street's boss (layer = depth) | pick 1 of 2 | pick 1 of 2, once per netrun, unless its clear pays a doctrine pick | built | see "boss tiers" |
| event / stash node in a street (`enterNode`, move `implant`) | one implant + heal + 2 upgrades | the first such offer of the netrun keeps its implant; a later one offers heal and the upgrades (and `leave` when nothing is left) | built | event and stash are ONE node type on this page (the same screen), so "one event or stash" = one per netrun; a street with none gives none |
| event node in the Corp HQ rooms (`enterRoom`) | one implant | same ledger, kept on the district | built | the HQ is a netrun for the cap; its boss ends the campaign (no reward) |
| shop / safehouse sale (`buyimp`), netrun-complete reward pool entry `imp` | paid | paid (untouched) | unchanged | |
| recruit pair at campaign start (`candImp`) | an operative with an implant | untouched | unchanged | not a netrun reward; recruits later carry none |
| raid, raid aftermath, safety net, level-ups | no implant (relic pick, credits, XP, talent sheets) | none | unchanged | the page never gave a raid implant after G2; `g4_fixture.js` pins it |
**Boss tiers (reading).** "Where that boss already pays a doctrine pick or a talent sheet at its tier, that replaces the implant": on this page the cell doctrine picks come from milestones (`cellMilestones`: tier:1, held:1, hack:1, netruns:5, tier:2, netruns:10), and `tier:N` fires when the first site of tier N is claimed, i.e. when the street's final boss falls. So the boss of the FIRST claimed tier 1 site and of the FIRST claimed tier 2 site pays a doctrine pick and no implant (`bossPaysDoctrine`, read from the live cell state); a tier 3 boss, and any later tier 1 / 2 boss, pays the implant pair. No boss pays a talent sheet (sheets come from XP levels in raids), so none is replaced by one. A designer tier table, if wanted, replaces `bossPaysDoctrine` only.
**Readings to confirm.** (1) The cap is counted when the offer APPEARS (a pick of two that is skipped still uses the slot). (2) Elites and mid racks fall back to their card offer, with no compensation (credits / extra card): say if a fall-back reward is wanted. (3) The HQ rooms count as a netrun with the same cap. (4) The recruit pair stays. (5) `assistRaid` 0 keeps the raid half of the three bench majors' own after-raid payments (BANKER credits, FAST LEARNER XP, MENDER repair after a raid) as they were: only the assist riders are netrun-only.
**Counts (bot campaigns, seeds 1-7, the same seeds with `implFree2` 0 then 1; `g4_counts.js`; counts only, the bot loses most campaigns early so these are small).** Free implants per street (netrun): 2.2 -> 0.55 (185 -> 36 in 84 -> 65 streets; the bot lost earlier with the lever on); most free implants in one netrun: 5 -> 2 (the limit is 2); bought per campaign: 0 -> 0 (the bot never buys an implant at 32-45c); implants per operative lifetime: mean 6.53 -> 1.57, max 25 -> 8 (the carrier rule A3 puts an implant on the operative that earned it). No errors.


## 2026-12-01 C8 (page v72-1, levers `rarity5Rule` 1, `eventData` 1, `eventNew` 1, `epicRetag` 0; `rarity5Rule` 0 + `eventData` 0 = v71-2) -- one rarity offer table, events as data, pool sizes counted
Source: DECISIONS K2, K6, K7 A (designer, relayed 2026-11-30). Rules: ENGINE_ORDER.md section AI. Data: `offer_table.json`, `events.json`, `pool_census.json`. New ids carry `new_1201`.
| new object | what it is | status | reading to confirm |
|---|---|---|---|
| `OFFER_TABLE` (20 rows) | fight type x tier -> % common / uncommon / rare / epic / unique | built | starting numbers = what the old per-card weights handed out, rounded (measured: normal 69.9 / 27.3 / 2.8; rich tier 1-2 48.4 / 43.0 / 8.6; rich tier 3 and HQ 37.6 / 46.5 / 15.9); the old tier 3 unique roll (33 / 66 / 100 % by site, one pick of 3) became UNIQUE 15 % per card at the tier 3 final rack (only the 2 class slots can show one: about 27 % of a final-rack offer, measured 820 in 3000, so about 61 % that one has shown by the third tier 3 site; the old rule: 33 % at the first site and certain by the third) |
| `EV_BLACK_MARKET` | buy a card offer for 8 credits, sell a card for 5 | built, `new_1201` | prices are placeholders from the page's own scale (recruit 10, removal 10, shop heat -5 for a few credits) |
| `EV_CRATE` | pay 3 credits, an unknown reward: 9 credits / a card upgraded / Heat down / an implant (weights 5 / 3 / 2 / 1) | built, `new_1201` | the implant outcome obeys the two-free-implants ledger (the fallback is the 9 credits) |
| `EV_FIXER_FAVOR` | 5 credits for Heat down, or a dirty job: Heat +5 for 8 credits | built, `new_1201` | Heat is the only loss any event has: a chosen option's price, never forced |
| `EPIC_RETAG` (lever `epicRetag`, 0) | 9 existing RARE cards proposed as EPIC | data only | FUSION, CONVERGENCE, SUPPRESSION, KILLLIST, DEATHWARRANT, PANDEMIC, FIRESTORM, DISCHARGE, IRONCURTAIN: build-defining finishers / engines; the EPIC column is 0 until ruled |
**Readings to confirm.** (1) A "run" for the K2 pool rule = one netrun and an "offer" = one card reward page of 3 cards (so 6 pages want 30 options); the card-based ratio is in `pool_census.json` too. (2) Shops, the safehouse and the netrun-complete reward page keep the old draw and flat prices (the shop is a purchase, not a reward); weapons, implants and doctrines are off the table as ruled. (3) Today's page has ONE event screen (dead drop / stash, street and HQ room): it is the only "today" row; the safehouse and the Mainframe shop are service nodes, not events, and are not in `events.json`. (4) The tier floor of 4 eligible events is met by 3 new rows in every tier (1, 2, 3, HQ); event weights are 10 for EV_STASH and 4 for each new row (EV_STASH shows about 45 percent). (5) An event node now draws its row on the campaign stream (the lever-0 stream is untouched). (6) With `rarity5Rule` 1 the tier 3 unique roll is gone (`uniqueRoll` is skipped); the UNIQUE column replaces it, class-gated to the runner's class and only in a class slot of a rich offer. (7) A reward offer may hold fewer RARE than the row says where the neutral slot has no card of the rarity (the fallback goes down a rarity). (8) The first tier 3 final rack pays the boss-preparation POWER pick (not on the table), so a UNIQUE card can only show from the second tier 3 final rack on; the old roll also ran at the first one. Say if the POWER pick page should also carry the unique roll. (9) The Corp HQ rooms (the old district layout) are not in the street layout: the HQ table rows are reachable only if rooms return.

## 2026-12-02 C6b (page v73-1, master lever `weaponC6b`: 1; 0 = v72-1, neither weapon is offered and no new state exists)
Raid side. The two weapons of the template's 20 ideas that C6 left out (rows 7 and 20 of the mapping above). Machines and devices only, no people; each has ONE unique effect; numbers are levers (`levers.json` raid rows `podMissiles`, `beaconDelay`, `beaconRadius`, `rWeapon6b`); none is tuned (B3, B6: no win-rate bench, correctness checks only). Rows are `new_1201: true`, `n6b: true` on the page; merge and star rules are exactly the C6 weapons' (a star multiplies the damage; the stat table stays one row). Rules: ENGINE_ORDER.md section AJ; checks: `c6b_fixture.js`.

| id | name | one-line look | axes | its ONE unique effect | readings to confirm |
|---|---|---|---|---|---|
| POD | Micro-Missile Pod | a squat rack of small tubes on a swivel base, a rack of pencil-thin missiles | BOMBARD role (family BLAST), EXPLOSIVE type tag, KINETIC damage + EXPLOSIVE + SPLIT tags, DIRECT; cost 3, 1 salvo a tick of `podMissiles` 3 missiles for 1 damage each (x star), reach 3; strong vs FLYING and FAST (the existing +2 of the SKEET bonus); rarity uncommon | SPLIT: each missile of the salvo seeks a DIFFERENT visible unit in reach, nearest to the weapon first (ties by unit id); with fewer targets than missiles the spare missiles are LOST, never stacked on one unit | (1) the sibling is the Grenade Launcher (BOMBARD, cost 3, uncommon, 2 damage on one cell): 3 x 1 spread over three units beside 2 on a cell; (2) a missile on an armored unit may do 0 after armor (armor cuts every hit, as for the SMG): the pod is the anti-swarm, anti-flyer weapon, a poor one against a Heavy; (3) FLYING: see below |
| ORBIT | Strike Marker | a thin mast with a blinking beacon head and a dish aimed at the sky; its marked cell shows an amber STRIKE ring with the ticks left | BOMBARD role (family BLAST), EXPLOSIVE type tag, KINETIC damage + EXPLOSIVE + DELAYED tags; cost 4, reach 5 on a DIAMOND (the Mortar Tube's), 3 damage (x star) to every unit in the marked cell and the `beaconRadius` 1 cells around it; rarity uncommon | DELAYED: it marks one cell (the cell in reach where the forecast says the most corp hp will stand when the strike lands; ties by lowest cell id); the cell shows a charge for `beaconDelay` 3 ticks, then the strike hits the cell and its neighbors, whoever stands there then; it never retargets; one charge at a time per Strike Marker | (1) the sibling is the Mortar Tube (BOMBARD, cost 4, reach 5 diamond, 2 damage a tick on a cell): 3 damage once every 3 ticks on up to nine cells; (2) the mark is made by the scouted forecast, which ignores the marks of other Strike Markers of the same round (a second marker may pick the same cell); (3) a charge lands even when its carrier is gone, in the next round if the round ends first |

The two names: the device BEACON (reveals STEALTH, +reach) keeps its name; the weapon is "Strike Marker", id ORBIT, abbreviation ORB, so the two cannot be confused.

FLYING (what the page had): the page has flying corp units (`UNITS[k].air`: the Drone D and the EMP Drone E; the Bike B is FAST) and one rule that pays against them, the `skeet` bonus (+2 a hit on a flying or fast unit; the SKEET talent and the ANTIAIR mod set it; `tagReads2` 1 reads it from the enemy tag FLYING / FAST). So a FLYING rule EXISTS: the pod carries `skeet` on its action, which is its "strong_vs FLYING" through the existing mechanism (exported: `strong_vs` FAST, FLYING). Nothing new was invented: no unit, no movement rule, no number.

The rules as built:
- SPLIT (`runActs`, the pod's action `split`): one salvo a tick (1 shot, so a t1extra / OVERCLOCK tick fires two); the visible units in reach, sorted by Chebyshev distance from the weapon's cell then by unit id, the first `podMissiles` of them each take ONE missile (`dmgOf` + `hit`, so armor, the damage-type step and the SKEET bonus apply per missile); a unit never takes two missiles of one salvo; with fewer units than missiles the spare ones are lost; a corp ranged unit's suppression loses the whole salvo (one shot).
- DELAYED (`runActs` mark, `orbStrikes` strike): one charge at a time per Strike Marker. A mark is made when it acts with no charge pending. The target is read from the SCOUT: before the round the page runs the same round once on a clone with every new mark off (`noOrb`) and keeps its frames; the mark is the cell, among the cells in the marker's reach holding a corp unit in the frame of tick min(mark tick + `beaconDelay` - 1, last tick), with the most corp hp in total (ties: the lowest cell id); with no unit in reach it marks nothing and tries again the next tick. The charge (`s.orb`: weapon id, cell, ticks left, radius, damage, label, carrier id, damage type and tags: plain data) counts down once a tick at the START of every tick after the mark's tick and lands when it reaches 0: exactly `beaconDelay` ticks after the mark, before that tick's actions and moves. A round that ends first carries the charge into the next round (the ticks left stay; the round change counts nothing); a saved game keeps it. The strike hits every unit standing in the cell and within `beaconRadius` cells (any path) at that moment, one `hit` each (armor and type step apply; EXPLOSIVE-KINETIC: +50% on unarmored infantry). The carrier dying (benched, removed, undocked) does not stop it: the strike still lands, the credit for a kill goes to nobody. Preview = result: the forecast and the real round scout from the same state, so a charge pending across ticks, across a round end, across a save / load and without its carrier is the same in both (`c6b_fixture.js`).
- View: a pending charge draws an amber dashed ring and "STRIKE n" (n = ticks left) on its cell in the planning map; the playback frames carry `orb`.
- Offers: both enter the same rarity-weighted shop, Resupply, armory, order list and reward pool with their rarity (uncommon), through the `n6b` filter in `wpool` and in the order and reward pools; never a starter. The draft bot values them by `WV` (POD 2.6, ORBIT 2.8) plus the synergy bonus; the placement bot reads the exact forecast.
- Goldens: NO raid or fight golden moved; the seven main campaigns, `campaigns_layout` and `campaigns_gap0` are PINNED `weaponC6b: 0` in `golden_sources/` and the generated headers.
- Census (`TAG_CENSUS.md`, regenerated, build v73-1): damage tag SPLIT now has a carrier (POD) and a reader (the enemy value FLYING lists it as an answer); DELAYED has a carrier (ORBIT) and NO reader, so it joins the ORPHAN list: ORPHAN tag values 20 -> 21 (SPLIT and DELAYED leave "no object carries it"; DELAYED enters the orphans next to INDIRECT; KNOCKBACK stays the one empty cell); FLYING is answered by POD (through the skeet bonus) beside ANTIAIR, FAST likewise; BLAST family 17 makers; UNANSWERED stays 0. Not done to fix the orphan: no unit or rule reads DELAYED (the only candidate is a counter that punishes a marked cell, which would be a new unit, outside this drop).

## 2026-12-02 BOSS1b (page v74-1, master lever `boss1Camp`: 1; 0 = v73-1, the HQ fight is the stub and a lost boss fight ends the campaign)
AUTOCLAVE is the campaign's HQ fight; a lost boss fight is not the end: it starts a Heat 100 retry raid on the HQ. Rules in `ENGINE_ORDER.md` section AK, design in `HQ_BOSSES.md` section 1 "Campaign". Levers `retryWaveAdd` 1, `retryWavePct` 125, `retryStack` 0. Nothing in the fight itself, no tuning, no art, no new content; no win-rate bench (B6).
- Held sites -> abilities off (as read): A3 SECOND BARRIER, B3 LONG SEALS, C3 REGROWTH, D3 FAST MENDING, E3 DEFUSING BARRIER; a held tier 3 site = its ability OFF. "Held" = `site.state === "claimed"` for A3 to E3 when the boss fight starts, read again at the start of every attempt; a site the corp retook is `taken` and does not count. The HQ site brief and the boss node say "AUTOCLAVE: n of 5 abilities OFF: ...".
- Bench assists in the boss fight (the G3 / G4 rule unchanged, no boss-only assist): every class refuses a quarantined (sealed) wedge; SAPPER's bomb survives a barrier crossing only while E3 is held (DEFUSING BARRIER off), otherwise it is defused; FIXER's guard on a wedge that crosses a barrier is stripped; HACKER's scramble is spent this END TURN (not stripped by the barrier); GUNNER's hit on a crossing corp wedge is healed back by REGROWTH while C3 is not held; the CORE is an ordinary wedge. The forecast is the exact clone, preview = result.
- The loss and the retry raid: the runner is lost for good, the boss is restored (a fresh fight on the next attempt), the loss screen says "AUTOCLAVE HOLDS. SOLACE STRIKES BACK: defend the HQ.", the retry raid is the Heat 100 raid on our HQ with one more wave and every wave at 125 % (rounded up). Example seed 4: plain waves 15 16 18 19 22 -> 19 20 23 24 28, a sixth wave of 28; rounds 5 -> 6. Held (HQ above 0) -> another attempt with another operative; lost (HQ 0) or no operative left -> campaign lost. A further boss loss repeats it, the raid does not grow again.
Readings to confirm (mine unless marked):
1. The safety net still saves the runner once on a boss loss (the fight is lost, the retry raid still starts). Alternative: the net does not work against a boss.
2. The retry raid is a raid on OUR HQ (it is the only kind that can take the HQ to 0, as "raid lost = HQ integrity 0" needs), with Heat set to 100 for its length and put back after it (so the boss's Heat-based integrity bonus and later raids are not changed by it). Alternative: Heat stays 100.
3. "Raid lost" = HQ integrity 0 after the raid. A raid that reaches the HQ hits it by the usual flat amount, capped at `hqRaidCapPct` (20 %), so the campaign is lost on the retry raid only when the HQ was already low or several raids have worn it down; a raid the crew loses without reaching the HQ is "held". Alternative: a lost retry raid (core fell) ends the campaign.
4. Waves: "one more wave" = one more round, the builder's own next wave (the last pattern repeated); "125 %" is of the live units of each wave, rounded up; the extra units copy the wave's live units in unit-letter order, cycling (ties: position). Alternative: add the strongest unit type.
5. The retry raid comes after any raid already queued, never during a run; it is the next thing after the loss screen.
6. A retaken site does not count as held, and the sites are read at each attempt, so a retry raid that retakes a tier 3 site (or a reclaim in between) changes attempt 2.
7. The runner loss is permanent (the standing ruling), as in every lost netrun; "no operative left" = `endKind "cell"`.
8. Boss pool: `BOSS_POOL` = ["boss1"], no draw; with 2+ entries the pick would be one draw on the stream `boss` (`imul(seed,0x9E3779B1) ^ imul(7,0x85EBCA6B) ^ 0x0B055B05`) at campaign start, after the start moves. Not built.
9. The end screen of the win says "AUTOCLAVE is yours"; a scenario campaign is untouched (the dev scenarios keep the stub unless they carry a boss1 spec).

## 2026-12-02 BOSS2 (page v75-1, master lever `boss2Proto`: 1; 0 = v74-1, no Bloom scenario and no new state; campaign lever `bossPick`: "boss1" default, "boss2" = THE BLOOM is the campaign's HQ fight)
THE BLOOM (`HQ_BOSSES.md` section 2) as a playable fight on the real engine and the reference decks, and as the campaign's HQ boss through the BOSS1b wiring (held sites read at every attempt, bench assists, loss -> Heat 100 retry raid, win). No change to Autoclave, no other boss, no art, no new cards, no tuning (B6): the table in the README "BOSS2" is a report. Rules: `ENGINE_ORDER.md` section AL; data `boss_bloom.json`.
- The model: the mass = every corp wedge that is not a bud (an ordinary corp wedge, its own integrity, protocol and counterattack; the panel prints the pool as a sum); you start with wedge 0; win = own every wedge. Cycle divide -> consume -> rest, shown three steps ahead. Divide: 1 bud (phase 2+: 2; ONE MORE BUD +1), a bud = a mass wedge set to 5 integrity, +1 a turn; kill it and it is yours. Consume: 1 reach (phase 2+: 2), the number 6 / 9 / 12 by phase + 2 per live bud; integrity + guard at least the number holds, less = back to the mass (a wedge, no run health). Rest: +50 % damage to every corp wedge. Phase 3: a bud counts down 3 END TURNs and hits the wedge of yours beside it for 10 (more than guard + integrity takes it).
- The five abilities (held = OFF): A3 ONE MORE BUD, B3 FULL HEAL, C3 SHORT REST (rest every 2nd cycle only), D3 SHIELDED BUDS, E3 DEEP REACH.
- Bench assists: GUNNER hits a bud (kills it: yours) or a mass wedge; SAPPER's delayed charge works on a bud; HACKER's scramble stops a mass wedge being a source of the consume and freezes a bud's countdown that END TURN; FIXER's guard counts in integrity + guard; a shielded (sealed) bud refuses every class.
Readings to confirm (most consequential first; every one is mine):
1. **The mass is a set of ordinary corp wedges, not one shared pool.** "One pool shown once" is a printed sum; damage goes to the wedge you hit. Alternative: a real pool (damage to any mass wedge reduces the pool, wedges fall when the pool is spent) needs a damage-routing rule the engine does not have.
2. **Why a bud is a threat in phases 1 and 2**: each live bud adds 2 to the consume number and grows 1 a turn (so extra buds, A3, hurt); in phase 3 it is a time bomb. Without that a bud is a free cheap wedge and "divide makes one more bud" would help you.
3. **Your last wedge is never taken** (left at 1 integrity): the wheel's own wipe rule would cost run health, and the ruling says a consume costs territory, never forced health loss. Alternative (`boss2KeepLast` 0): it is taken and the wipe rule applies.
4. **The consume number counts the buds alive when it runs**; the panel shows it a turn ahead assuming the buds stay (a bud you kill lowers it; a forecast is the real END TURN, so the END TURN preview is exact). Alternative: a fixed number per cycle.
5. **Phase 3 bud**: its own countdown (not the engine's CHARGED state, which hits neighbors of its own wedge); hits the wedge of yours beside it, clockwise first; a wedge it does not take loses (10 - guard) integrity, never below 1; the bud is spent; with none of yours beside it, it waits at 0. The seed on the far side (the last bud of each phase 3 divide) is the mass wedge furthest from any wedge of yours.
6. **Where buds appear**: the mass wedges nearest to a wedge of yours (beside it first), ties in wedge-id order from a cursor; a bud keeps the wedge's type, so its protocol still runs.
7. **Which wedges a consume reaches**: your wedges beside a mass wedge (not a bud, not scrambled, not sealed), in wedge-id order from a cursor.
8. **Rest** = every corp wedge (buds too) takes 50 % more damage during that player turn, virus and charges included; the mass does nothing at that END TURN, but live buds still count down.
9. **Abilities**: FULL HEAL heals every mass wedge to its start integrity on any absorbed wedge (any phase; the plain heal is phase 2 and 3 only, the neighbor mass wedge by the absorbed integrity); SHORT REST = no rest in the odd cycles; SHIELDED BUDS = SEALED for the player turn they appear in; DEEP REACH = the neighbor of yours behind an absorbed wedge is reached with the same number.
10. **The boss on the BLOCK SERVER's plan**: the same spins, enrage (turn 16) and corp steps as AUTOCLAVE; the stub's phase effects are off. Phase thresholds 4 and 8 owned (placeholders beside AUTOCLAVE's).
11. **Campaign**: `bossPick` "boss2" needs `boss1Camp` 1; the pool stays `["boss1"]`, no draw; the loss line is "THE BLOOM HOLDS. SOLACE STRIKES BACK: defend the HQ."
12. **Numbers are placeholders** (nothing tuned, B6): the fight search wins 100 % at 3 and 5 sites held with every OK and STRONG reference deck (20 seeds x 12 builds), and 67.9 % (OK) / 83.8 % (STRONG) at 0 held; VIRUS and DRAW are the weakest builds at 0 held (10 %). The longest of 1440 fights was 55 turns. The bench is a report, see the export README "BOSS2".

## 2026-12-02 BOSS3 (page v76-1, master lever `boss3Proto`: 1; 0 = v75-1, no Triage scenario, no triage card and no new state; campaign lever `bossPick`: "boss1" default, "boss3" = THE WARD is the campaign's HQ fight)
THE WARD: TRIAGE (`HQ_BOSSES.md` section 3) as a playable fight on the real engine and the reference decks, and as the campaign's HQ boss through the BOSS1b wiring (held sites read at every attempt, bench assists, loss -> Heat 100 retry raid, win). No change to Autoclave or the Bloom, no other boss, no art (the patient is a marker on the rim, no people), no tuning (B6), no new permanent card (TRIAGE exists only inside this fight, tagged `new_1201`). Rules: `ENGINE_ORDER.md` section AM; data `boss_triage.json`.
- The model: you own every wedge but two patients; the HQ has 60 health, win = 0 (the second "school", ruling B2), only triage cards damage it. Patients arrive at END TURN, each at a wedge of yours named on the rim (fixed order, a turn ahead); a landed patient is a corp wedge until you discharge it. A TRIAGE card (6 in the deck for this fight only) on a wedge a patient is heading for turns it away and the HQ takes 5 at END TURN, x2 when every arriving patient was blocked. Phase 1: one patient a turn. Phase 2 (HQ at 66 %): quiet turns, a rush of 3 every third turn shown a turn earlier, a patient on the wheel puts virus on the wedges beside it. Phase 3 (33 %): 3 patients every turn.
- The five abilities (held = OFF): A3 ONE MORE PATIENT, B3 WIDE SPREAD, C3 FEWER TRIAGE (confirmed by the designer), D3 SHIELDED PATIENTS, E3 READMISSION.
- Bench assists: nothing can touch an incoming patient (its wedge is yours); on the wheel GUNNER hits it (a kill discharges it), SAPPER's delayed charge works, HACKER's scramble stops the virus it would spread that END TURN, FIXER's guard on a wedge beside it blunts the counterattack; no class damages the HQ; a shielded patient refuses every class.
Readings to confirm (most consequential first; every one is mine):
1. **Loss and the last wedge.** Loss is run health 0 as in any fight; a patient never lands on your last wedge, so a full wheel of patients is NOT a loss (the wheel's wipe rule would cost run health: "no forced health loss"). Alternative (`boss3KeepLast` 0): it lands and the wipe rule applies.
2. **A discharge does not damage the HQ.** The only HQ damage is a triage card (the designer's "way to cause HQ HP damage like with triage"); killing a patient on the wheel just returns the wedge. Alternative: `boss3Discharge` N. The cost of this reading: a deck that never draws triage cannot win; the 6 cards cycle (nothing exhausts them).
3. **Triage damage is dealt at END TURN, not at the play,** so the doubling ("every incoming patient blocked") is exact and the panel can show "x2". All blocked = every patient arriving that END TURN, readmitted ones included; a turn with no patient never doubles.
4. **What a landed patient is.** A corp wedge keeping the wedge's type (its protocol and counterattack run under the existing rules), 8 integrity, no statuses; landing costs territory, never run health. It lands AFTER the counterattack, so it first counterattacks at the next END TURN. A wedge sealed by your own card is not taken.
5. **The fixed order** is a cursor stepping 5 wedges around the ring from wedge 0, skipping wedges that are not yours or already named; it reads only the board (which wedges are yours), never a card or a build; discharging or losing wedges changes the later names (as AUTOCLAVE's quarantine does).
6. **"A turn ahead" and "two turns ahead".** This END TURN's patients are on the rim for the whole player turn; a phase 2 rush is shown one turn earlier (`boss3Ahead` 1); a readmitted patient is on the plan the moment it is discharged.
7. **Phases follow the HQ health** (66 % / 33 %, checked at END TURN after the triage damage), not the wedges owned.
8. **Virus spread** (phase 2 and 3): 1 virus on each of your wedges beside a patient that was on the wheel when the END TURN started; WIDE SPREAD (B3 off) reaches two wedges each side; a scrambled or sealed patient does not spread, a wedge sealed by your own card takes none.
9. **Abilities.** ONE MORE PATIENT adds 1 to every rush and every phase 3 turn (the phase 1 trickle is not a wave); SHIELDED PATIENTS = SEALED for the player turn they land in; READMISSION = once per wedge, back on the plan for the next END TURN; FEWER TRIAGE = 5 cards instead of 6 (joins the deck at the fight start; the panel toggle only matters before it).
10. **The boss on the BLOCK SERVER's wheel:** the same spins and enrage (turn 16) as AUTOCLAVE; the corp plan steps (walls, seals) and the stub's phase effects are off (they would act on a wheel you own). Escalation still raises patient integrity and counterattack, which is what ends a long fight.
11. **Triage cards enter the deck before the fight's one shuffle** (no new stream, the fight's own deck copy; the campaign deck is untouched). They are neither exhausted nor junk (the answers SWEEP / DEFRAG / RECYCLE do not eat them).
12. **Campaign**: `bossPick` "boss3" needs `boss1Camp` 1; the pool stays `["boss1"]`, no draw; the loss line is "THE WARD HOLDS. SOLACE STRIKES BACK: defend the HQ."
13. **Numbers are placeholders** (nothing tuned, B6): the fight search wins 100 % in every cell (12 builds x OK / STRONG x 0 / 3 / 5 sites held, 20 seeds, 1440 fights, longest 25 turns); random play wins 129 of 150 (longest 54 turns). So today the Ward is easy for the search at every held count; the bench is a report, see the export README "BOSS3".

## 2026-12-02 PGA2 (page v77-1, master lever `implTrig2`: 1; 0 = v76-1, the six implants grant their old start-of-fight bonus) -- audit v2 answers Q7, Q5, Q3
Designer 2026-12-02: "3 A" (six opening-bonus implants become one trigger each), "5 A" (the nine name reads become tag reads), "7 A" (remove the rejected scaffolding). Q1 and Q2 (the majors, W_RIG / W_TRIGGER / W_RELAY) are NOT touched: the designer reviews first.
- **Part A (Q7):** the C1 + C3 doctrine faces, the C2 talent faces and the C4 implant raid halves are deleted: levers, branches, data, export fields, fixtures, env lines. No rule moved (every golden replays; 60 fights and 2 bot campaigns equal the base page). The eight objects that got a family from the C1 pass (DEFRAG, SWEEP, U_DEAD, PILOTLIGHT, W_CHAIN, W_EDGE, W_TRIGGER, W_WRECK) have none again (the family table was part of the scaffold): READING TO CONFIRM, say so if you want them kept as plain tag data.
- **Part B (Q5):** TWIN, U_KEY, BACKDOOR, GYROSTAB, LONGNUDGE, SNAPNUDGE, ROOTACCESS, SNARE, SHAPED and CLUSTERPACK read card tags (breach, splice, backdoor_ok, nudge, spin, disabler, aoe = keyword AREA). Each tag selects exactly the cards the old read selected, so nothing moves. READING TO CONFIRM: the audit's wider sets ("every MOMENTUM payload" for TWIN, SPLICE + HUNTER + HIJACK for U_KEY, every spin-moving payload) are NOT built; they would change goldens and the card's behavior. A card that gets the tag joins its combo by itself (one table, `TK.CARDTAGS`).
- **Part C (Q3), six rows** (id | old | new trigger | reading to confirm):

| id | old (opening bonus) | new trigger (one, no start status) | reading to confirm |
|---|---|---|---|
| CORTEX | FOCUS 1 at fight start | the first time in a fight one of your segments fires twice in one turn: FOCUS 1 | as the audit; "fires twice" = the same wedge fires twice in one turn (U_FIRE, GHOST POINTER, a second pointer, a card that fires it) |
| PLATED | PLATING 1 at fight start | each time a bench assist is used: PLATING 1 | as ruled (ON_ASSIST_USED is a NETRUN hook word now); every use adds 1, no cap |
| EMITTER | SHROUD 2 at fight start | each time the corp takes one of your segments: SHROUD 1 | as the audit; the SHROUD is there for the same END TURN's health loss |
| THORNCOAT | THORNS 1 at fight start | each time a GUARD blocks a hit: THORNS 1, at most 3 a fight | MINE: the audit says "that segment gets THORNS 1", but THORNS is a runner status in the page, so the runner gets it; the cap 3 (`trigThornsMax`) is mine |
| DEEPWELL | +1 energy on turn 1 | skip a payload reward: the next fight of the street starts with +2 energy | as ruled (a street trigger, ON_REWARD); once per skip, not stacked, only the next fight of that street; a taken reward gives nothing |
| DOSSIERCHIP | the 2 weakest corp segments start MARKED | the first corp segment a pointer lands on in each fight is MARKED | as the audit (STEER x HUNT bridge); one segment, not two |

  All six fire only while their carrier is the runner (cfg.imp = the runner's implants, the G2 rule). Numbers are levers: `trigPlating` 1, `trigFocus` 1, `trigShroud` 1, `trigThorns` 1, `trigThornsMax` 3, `trigSkipEn` 2 (the old bonuses stay as `implStartPlating` 1, `implStartFocus` 1, `implStartShroud` 2, `implStartThorns` 1, `dossierMarks` 2, `deepWell` 1). IRONHIDE and HAIRTRIGGER stay as they are. Scenario fights (the fight and raid goldens, the bench) do not carry `cfg.trig2`, so they still use the old bonuses: only the campaign's street fights run the triggers.
- No win-rate bench was run (B6). Replay: main 118 files / 23396 steps, `golden_port` 107 / 14811, `campaigns_layout` 7 / 29110, `campaigns_gap0` 7 / 23375, all 0 mismatches.

## 2026-12-02 CORPACT (page v78-1, master lever `corpAllAct` (campaign): 1; 0 = v77-1, a pointer arms its type) -- corp wedges act like yours
Designer 2026-12-02: "Option B. I thought that was clear before. It will be clear and obvious every turn this way." Every END TURN every corp wedge runs its protocol once, in ascending segment id, and a corp wedge under a pointer (or of a type escalation names) runs it twice, two full activations in a row, no doubled number: the corp side of the 2026-11-26 Option B (`allAct` / `pointedActs`). Prototype only, behind the lever; no tuning, no win-rate target (the balance pass re-checks fights).
- **Built.** The arm-by-type loop is replaced (lever 1) by `corpActs`; JAM, a DISARMed type, a SEALED / SCRAMBLED / STUNNED wedge and a wedge taken this END TURN do not act; escalation = "those types act twice"; counterattacks, BROOD and the plan steps are unchanged. Previews follow: the END TURN forecast line, a red arc on every acting wedge with "xN" for N > 1, the wedge tooltip, the JAM / DISARM / SNAP NUDGE texts, the POINTER / PROTOCOL / ARMED / ESCALATION keywords. Preview == result on 200 fights (12 of them boss scenarios), markers == activations, 0 violations over 2146 END TURNs.
- **Bosses, one line each.** BLOCK SERVER: the stub's PURGE / 4th pointer / FINAL PROTOCOL stay, the CORE acts every turn like any wedge. AUTOCLAVE: quarantined (SEALED) wedges still do not act, every other wedge acts every turn. BLOOM: the whole mass (buds are corp wedges) acts every turn, the cycle runs after, unchanged. WARD: the patients act every turn through their type, the patient plan / triage / spread run after, unchanged.
- **Readings to confirm (mine, the brief's defaults):**

| # | reading | default taken |
|---|---|---|
| 1 | order | ascending segment id over the corp wedges (the player-side order), not "types in arming order"; a pointed wedge's second activation follows its first directly |
| 2 | STUN | a STUNNED wedge does not act at all this END TURN: the first activation is spent on the stun, the second is skipped too (the literal "next protocol does not run" would let the second run) |
| 3 | pointed + escalated type | a wedge both pointed and of an escalated type acts twice, not four times (arming was a set) |
| 4 | escalation | "k extra types act twice" (every wedge of the type), the same step schedule and caps as before |
| 5 | elite soft opening | the cap stays: turns 1-3 of an elite wheel, one corp type acts (the pointer-armed one, else the lowest-id type), then every wedge; the designed ramp is kept, so an elite's first 3 turns are not "every wedge acts" |
| 6 | plan steps | the fixed opening / loop / enrage / SIGNATURE steps are not wedge protocols and still run once on top of an all-acting wheel; they now add to a wheel that never idles, which is the part the balance pass should look at |
| 7 | GYRO second pass | a type no pass has run acts as in pass 1; a pointed wedge of a type that already acted gets only its extra activation, unless a pass-1 pointer marked it (the player-side rule) |
| 8 | boss CORE stub | the BLOCK SERVER's "CORE also runs in the last phase" finds CORE already acting: no extra run |
| 9 | SNAP NUDGE / DISARM | SNAP NUDGE snaps to a stop that DOUBLES a type no pointer doubles now (text says "arms (corpAllAct: doubles)"); DISARM targets every acting type, not only the pointed ones |

- **Standing rulings, reported not tuned.** Opening rule (`sequence_check`, nothing played on turn 1): lever 0 = 0 violations, lever 1 = 98 of 337 rows over 4 (max loss 9-12; the start segment breaks in 94 rows of 48 of 48 cases). This is the number to bring to the designer: with every wedge acting the authored opening plans no longer hold the "first turn costs at most 4" rule. "No forced health loss" (the fight search's best line, tier 1 street fight, first 3 END TURNs, 12 builds x OK / STRONG, 3 seeds): turn 1 loses nothing at either value; turns 2 and 3 lose 2-4 run health on 6 decks at lever 0 and 9 at lever 1.
- **Table (20 seeds per cell, run health lost, lever 0 -> 1):** OK normal tier 1 / 2 / 3: 0.1 -> 0.7, 1.1 -> 1.9, 10.5 -> 19 (win 90 -> 70 % at tier 3); every other cell moves 0-1 health and no win %. Full table in `tools/proto_web/export/README.md` "CORPACT".
- **Goldens:** every older fight / boss / campaign golden is pinned `corpAllAct: 0` and replays unchanged; six new fight goldens run the lever ON.

## 2026-12-02 BOSS4 (page v79-1, master lever `boss4Proto`: 1; 0 = v78-1, no Consent scenario, no FORM card, no `offer:` move and no new state; campaign lever `bossPick`: "boss1" default, "boss4" = INFORMED CONSENT is the campaign's HQ fight)
INFORMED CONSENT (`HQ_BOSSES.md` section 4) as a playable fight on the real engine and the reference decks, and as the campaign's HQ boss through the BOSS1b wiring. No change to the other three bosses, no other boss, no art (one-line look note: a consent form clipped to a clipboard on each tag, a ledger line for the bill, no people), no tuning (B6), no new permanent card (FORM exists only inside this fight, `new_1201`). Rules: `ENGINE_ORDER.md` section AQ; data `boss_consent.json`. Built and checked under the page default `corpAllAct` 1 (every corp wedge acts, a pointed one twice).
- The model: six conditions are applied when the fight opens, all shown: SHORT HAND (hand 1 lower), COPAY (first card each turn +1 energy), SEDATION (one wedge of yours sleeps each turn, fixed order), RINSE (your statuses wiped every END TURN), RESTRAINT (spin cards move 1 step less), PAPERWORK (a FORM joins the hand before each draw). Each tier 3 site held removes one (A3 .. E3 in that order; PAPERWORK has no site). The boss makes up to 3 offers (one per condition, drawn at the fight start from the live ones, shown only when offered): phase 1 ends with offer 1, offers 2 and 3 at fixed turns of phase 2. ACCEPT lifts it now, DECLINE changes nothing; free, no health, no turn end. Phase 3 (The bill): each accepted help takes one of your wedges (a corp wedge with 8 integrity that must die last) and the enrage comes 1 turn sooner. Win = own every wedge.
- Bench assists: GUNNER, SAPPER and HACKER cannot target a protected billed wedge; FIXER cannot guard a sleeping wedge; no card condition (COPAY, SHORT HAND, PAPERWORK, RESTRAINT) touches an assist.
Readings to confirm (most consequential first; every one is mine):
1. **"Must die last"** = a billed wedge cannot be damaged or targeted while any other corp wedge stands (the existing SEALED-style protection, `b4Prot`), and "adds one wedge" = it takes one of YOUR wedges (the least integrity, never your last) at END TURN in phase 3, free of run health. Alternatives: mark an existing corp wedge instead (no territory lost), or add integrity instead of a wedge.
2. **Offers are free moves, and END TURN declines.** Any time on the turn it opens; no forced answer. Alternative: the offer blocks every other move until answered.
3. **Timing.** Offer 1 at the first player turn of phase 2; offers 2 and 3 at 3 and 6 turns after phase 2 began, or at phase 3 if sooner; one offer a turn. Phases follow the wedges owned (4 and 8), as in AUTOCLAVE.
4. **The draw** is one partial Fisher-Yates on the fight stream right after the deck shuffle, over the live conditions sorted by id; the forecast and a save reproduce it (it lives in `s.b4.off`).
5. **SEDATION** = the wedge does not fire and no card or assist can target it, but the corp can still hurt it; never your last wedge. **RINSE** = runner and wedge statuses, after the corp acts. **RESTRAINT** = the spin cards only (NUDGE, CALIBRATE, SHOVE, the LONG / SNAP NUDGE implants): no card moves a pointer on this wheel. **PAPERWORK** = the FORM takes a hand slot (joins before the draw) and the junk answers clear it; **COPAY** = first card of the turn, not junk, answers or X cards.
6. **Win = own every wedge**, no HQ health (the Autoclave school): the design did not need the other school.
7. **Wheel and corp:** the BLOCK SERVER's spins and enrage (turn 21 at base); the plan steps and the stub's phase effects off; every corp wedge acts under `corpAllAct`.
8. **Numbers are placeholders** (nothing tuned, B6): see the README "BOSS4" table. BLOCK decks have no winning line at 3 held under `corpAllAct` 1 (they win under `corpAllAct` 0): that is the CORPACT rule, not a Consent rule.
