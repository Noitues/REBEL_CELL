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
