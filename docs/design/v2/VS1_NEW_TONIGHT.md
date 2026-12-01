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
