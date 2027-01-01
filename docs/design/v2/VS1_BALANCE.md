# VS1 balance: tables, gap inventory, first tuning (page build v56-1, 2026-11-30)

Made by VS1 step V56 on the browser prototype (`tools/proto_web/campaign_auto.html`). Solace only. Designer targets used
(rulings 2026-11-10 / 2026-11-12): the corp never scales off the player; a reference (OK) deck loses 10-20 %, an
overpowered (STRONG) deck wins about always; every build winnable and every build countered; no forced health loss; raid
slots never added; support must not guarantee a hold. All numbers below are bot play on the page (no Godot). Tools:
`balance/bench.js fights|site|spread|role|route`, `balance/bots.js`, and the new `balance/cover.js` (40 campaigns,
coverage). Raw tables of the v55-2 raid benches are in `tools/proto_web/balance/BASELINE.md` (inputs unchanged, not run
again; see "What was not re-run").

## 1. What was tuned

All three are OVERNIGHT defaults, designer to confirm.

| lever | old | new | what it does | rows that moved |
|---|---|---|---|---|
| `bossHpBase` (campaign lever; Solace HQ boss) | 3 | 10 | extra integrity on every wedge of the HQ boss server | boss row of the fight table: OK deck 100 % won / 11.1 health lost -> 95 % / 15.1; STRONG 100 % / 6.3 -> 100 % / 8.0; WEAK 68 % / 17.8 -> 63 % / 21.7 |
| `botLevelStar` (new, campaign lever) | absent (bot level changed nothing) | 1 | a raid bot's level now adds (level - 1) weapon stars to its weapon (cap 3). With the default level 1 nothing changes | bots table below: level 2 and 3 now help a 1-operative crew |
| `botCount` / `botLevel` / `botWeapons` | 2 / 1 / PISTOL | unchanged | kept (see below: already clearly below a 3-operative crew) | - |

Bot decision (GAP_QUEUE item 4): the knob is kept and made real, not dropped. Evidence (raid scenarios, 1 fighting
operative, 30 raids per cell, held %; v56-1 page with the lever on, city grids):

| crew | bots | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|---|
| 3 operatives (reference) | none | 100 | 100 | 87 | 67 |
| 1 operative | none | 93 | 73 | 77 | 63 |
| 1 operative | 1 bot, level 1 | 93 | 63 | 73 | 57 |
| 1 operative | 1 bot, level 2 | 97 | 83 | 77 | 57 |
| 1 operative | 1 bot, level 3 | 100 | 87 | 73 | 70 |
| 1 operative | 2 bots, level 1 (the default) | 97 | 77 | 70 | 53 |
| 1 operative | 2 bots, level 2 | 97 | 77 | 73 | 50 |
| 1 operative | 2 bots, level 3 | 100 | 93 | 73 | 53 |

Reading: the default bots (2 x level 1) do not guarantee a hold: a 1-operative crew with them holds 3 / 23 / 17 / 14 points
below the 3-operative crew at Heat 25 / 50 / 75 / 100 (Heat 25 is at the ceiling for both). Level 3 bots lift a short crew to
100 / 87-93 at Heat 25 / 50 but not at Heat 75 / 100 (73 / 53-70 vs 87 / 67). So the level knob is a real lever for a later
"hired bots" rule, and the defaults stay. Before the lever the level 1, 2 and 3 rows were identical (v52 table).

City grids and the campaign (the task asked for at most three number changes): none was made, because the reference
crews are not what fell. On the scenario table (crew OK, grid of site B2) the page already holds 90 / 80 / 82 / 60 % alone
at Heat 25 / 50 / 75 / 100 (target 85 / 65 / 40 / -; see BASELINE.md), i.e. at or above target. The campaign bot holds
about 40 % at every Heat because its crews are small (1.8 fighting operatives against the 3 of the reference crew),
and how often a grid is lost depends on the grid family, not on the free-cell count (table in section 2). The two grid
families that always fall are listed in the gap inventory (item 1). No grid number was moved.

Goldens: default `bossHpBase` changed, so every golden with a boss fight was re-recorded; see section 5.

## 2. Tables (page v56-1 unless labelled v55-2)

### 2a. Combat: reference decks against the corp (v55-2 run, 20 seeds per wheel and build; the boss row at v56-1 is in section 1)

Win % / run health lost / turns, 3 reference builds (BLOCK, CHAIN, VIRUS) x 3 bands. Flag: reference OK target 80-90 %,
STRONG about 100 %.

| cell | WEAK | OK | STRONG | flag |
|---|---|---|---|---|
| t1 (tier 1 site) | 100 % / 0.1 / 5.1 | 100 % / 0.1 / 4.5 | 100 % / 0.1 / 3.4 | OK above target (cannot lose) |
| t2 | 100 % / 0.9 / 8.3 | 100 % / 0.3 / 5.6 | 100 % / 0.1 / 4.3 | OK above target |
| t3a | 73 % / 14.9 / 19.8 | 95 % / 7.8 / 8.1 | 99 % / 4.7 / 6.4 | OK above target (95) |
| t3b | 45 % / 23.2 / 25.2 | 94 % / 9.2 / 9.7 | 96 % / 6.8 / 8.5 | OK above target (94) |
| boss (v55-2) | 68 % / 17.8 / 26.3 | 100 % / 11.1 / 12.6 | 100 % / 6.3 / 10.8 | OK above target; tuned (section 1) |
| boss (v56-1) | 63 % / 21.7 / 33.3 | 95 % / 15.1 / 16.0 | 100 % / 8.0 / 12.6 | OK 95 %, closer; still above 90 |

Per wheel, OK band (60 fights each): every cell is 100 % except t3a piledriver 77 %, t3a tsunami 92 %, t3b piledriver 73 %,
t3b tsunami 93 %, t3b bunker 98 %. Piledriver and tsunami carry all the losses; the other wheels cannot beat the OK deck.
In the WEAK band the wheels bunker (53 % / 27 %), firewall (67 % / 52 %), gyro (68 % / 57 %) and piledriver (57 % / 30 %)
are the losses (t3a / t3b). Health lost in OK t3 fights is 8-9 per fight; none of that is forced (the player chooses the
fight).

Reading: tier 1 and 2 are unlosable for an OK deck (by design, easy first fights, ruling 2026-11-03); tier 3 and the boss are
5-10 points above the 80-90 % target; the gap sits in four wheels (firewall, gyro, bunker, noise) that never beat an OK deck.
No further change made (budget; each would be a plan-row hp number in `fight_plans.json`, see gap 2).

### 2b. Combat: the other nine builds, OK band, 20 seeds (v56-1; boss integrity 10)

Win % / run health lost, 120 fights per tier cell (6 wheels x 20 seeds), boss 20. BLOCK, CHAIN and VIRUS are in 2a. Flag: under 80 % or over 95 %.

| build | t1 | t2 | t3a | t3b | boss |
|---|---|---|---|---|---|
| DELAY | 100 % / 0.2 | 100 % / 0.1 | 99 % / 8.7 | 91 % / 10.7 | 100 % / 9.8 |
| DISABLE | 100 % / 0.4 | 100 % / 0.3 | 100 % / 0.6 | 100 % / 0.3 | 100 % / 2.8 |
| DRAW | 100 % / 0.5 | 100 % / 0.1 | 97 % / 10.5 | 100 % / 9 | 100 % / 8.1 |
| ENERGY | 100 % / 0.2 | 100 % / 0.1 | 100 % / 4.5 | 98 % / 8.6 | 100 % / 6.7 |
| FIRE | 100 % / 0.6 | 100 % / 1.4 | 43 % / 26.2 | 56 % / 23.2 | 100 % / 12.6 |
| MARK | 100 % / 0.4 | 100 % / 0.3 | 99 % / 8 | 92 % / 12.1 | 100 % / 18.3 |
| POINTER | 100 % / 0.3 | 100 % / 0.6 | 100 % / 7.2 | 95 % / 10.9 | 100 % / 7.4 |
| POWER | 100 % / 0.1 | 100 % / 0 | 100 % / 0.3 | 100 % / 4.2 | 100 % / 0.3 |
| SPLASH | 100 % / 0.2 | 100 % / 0.1 | 100 % / 7.2 | 100 % / 6.2 | 100 % / 12.7 |

Flags: FIRE is the only build that loses in tier 3 (43 % t3a, 56 % t3b with 23-26 health lost) while its boss is 100 %: the build is weakest in the middle, a candidate for a card / implant fix, not a corp number. POWER and DISABLE are near-trivial (POWER loses 0.3 health to the boss, DISABLE 2.8, 100 % everywhere): too strong against the OK target. MARK and DELAY t3b (92 / 91 %) are on target; every other cell is above 95 %. No build is below 40 % in total.

### 2c. Raids (v55-2 run, BASELINE.md; 10 seeds x 5 role lines per cell, city grids)

Held %, crew OK (target alone 85 / 65 / 40 / -, +1 95 / 85 / 65, +2 100 / 92 / 80):

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 | flag |
|---|---|---|---|---|---|
| alone | 90 | 80 | 82 | 60 | Heat 50 / 75 above target (65 / 40) |
| +1 | 98 | 80 | 82 | 64 | +1 adds nothing at Heat 50 / 75 / 100 |
| +2 | 100 | 92 | 88 | 66 | Heat 100 low; ok |
| dormant (target site has no defender) | 80 | 38 | 26 | 18 | target <= 50 / 10 / 0: far above (dormant too strong) |

Spread (alone, held % at Heat 25 / 50 / 75 / 100): WEAK crew 66 / 56 / 50 / 52, OK 90 / 80 / 82 / 60, STRONG 92 / 80 / 96 / 58.
A STRONG crew holds no better than OK at Heat 50 and 100: no spread at Heat 100 (flag).

Per role line, alone, Heat 25 / 50 / 75 (10 seeds): BOMBARD 5 / 5 / 8, SNIPE 10 / 7 / 9, SHRED 10 / 9 / 5, REDIRECT 10 / 9 / 9,
SUPPORT 10 / 10 / 10. Flags: SUPPORT alone holds every raid (10 / 10 / 10 at every Heat): support guarantees a hold when
alone, which breaks "support must not guarantee a hold" (no change made: the bench's SUPPORT line brings the full
reference weapons; see gap 19). No role never holds (floor target 2 of 10 at Heat 50 met by all).

Free cells at stop 1 (scenario raids): min 1, median 7, mean 6.7, max 13 (v54 generated layouts: 15-18). Held by free
cells: 1-2 cells 93 / 80 / 77 / 53 %, 5+ cells 97 / 85 / 86 / 66 %: the fewest-cell grids hold 5-10 points less.

Route table (B2 then HQ; one OK operative at HQ), reached HQ per raid, target alone 5 / 15 / 25 / 40 %: 6 / 16 / 6 / 0 %
(Heat 25 / 50 / 75 / 100). Heat 75 and 100 never reach HQ with an operative at HQ (target 25 / 40, never 0 at Heat 75 / 100:
flag, Heat 100 = 0 %).

### 2d. Campaign (40 seeds, v55-2 defaults except where stated; `balance/cover.js`)

- Campaigns: 40; won 40 (100%); end kinds {"won":40}
- netruns per campaign (all) min/median/max: 10/14/18; (won only) 10/14/18
- operatives lost mean 0.93; HQ damage mean 1.07, campaigns with any HQ damage 11; /root wedges cracked mean 1.18, campaigns with a crack 11; credits at end mean 5.72 median 6
- Raids by tier (Heat bucket at the raid: <50 -> 25, <75 -> 50, <100 -> 75, 100): n, held % (grade not overrun), sites taken %, HQ reached %, HQ dmg per raid
- T25: n 40, held 33%, taken 68%, reached HQ 3%, HQ dmg/raid 0.1
- T50: n 40, held 43%, taken 58%, reached HQ 0%, HQ dmg/raid 0
- T75: n 40, held 40%, taken 60%, reached HQ 18%, HQ dmg/raid 0.57
- T100: n 38, held 37%, taken 63%, reached HQ 16%, HQ dmg/raid 0.53
- first Heat at which a site falls (campaigns with a fall 35 of 40): min 25, median 36, max 82
- crew size at raid (fighting operatives) mean 1.77

Held % by free cells at the plan of stop 1 (campaign raids; free cells = free spot cells beside the road for the first operative):

- free 1-2: 17 raids, held 41%, HQ dmg/raid 0.35, sites taken 59%
- free 3-4: 19 raids, held 32%, HQ dmg/raid 0.21, sites taken 68%
- free 5-6: 33 raids, held 45%, HQ dmg/raid 0.12, sites taken 55%
- free 7-9: 27 raids, held 44%, HQ dmg/raid 0.3, sites taken 56%
- free 10-99: 36 raids, held 36%, HQ dmg/raid 0.39, sites taken 64%
- free cells min/median/mean/max 0/6/5.97/20

Compared with the v55 20-seed table (HQ damage 33 over 20 = 1.65 per campaign; held 7 / 8 / 6 of 20 at tiers 25 / 50 / 75):
the 40-seed run gives HQ damage 1.07 per campaign and held 33 / 43 / 40 % at tiers 25 / 50 / 75 (same bot, more seeds).
The per-campaign HQ damage is still above the 13 per 20 of v54 (0.65); the move came with the city grids and the
branching street, as the BASELINE.md before / after shows, not from one number.

Held % by grid (campaign raids with 5 or more on the same grid; the grid id is the port's `[family, row, column, stop]`):

- [7,0,2,0] free 10: 6 raids, held 0%, HQ dmg 0
- [12,0,1,0] free 7: 5 raids, held 0%, HQ dmg 0
- [7,0,1,0] free 2: 8 raids, held 13%, HQ dmg 3
- [2,0,1,0] free 5: 7 raids, held 14%, HQ dmg 0
- [11,0,2,0] free 4: 5 raids, held 20%, HQ dmg 0
- [6,0,1,0] free 3: 5 raids, held 40%, HQ dmg 8
- [9,0,1,0] free 9: 5 raids, held 40%, HQ dmg 0
- [10,0,1,0] free 6: 5 raids, held 40%, HQ dmg 0
- [2,0,2,0] free 9: 7 raids, held 43%, HQ dmg 4
- [11,0,1,0] free 2: 6 raids, held 50%, HQ dmg 4
- distinct grids seen 59

## 3. Coverage (40 bot campaigns, plus reference decks for cards)

"Seen" = appeared in an operative's deck, talents, weapons, implants or relics at any time in a campaign, or fought
(enemy wheels). "Never" = zero of 40 campaigns.

- Shop upgrades bought (sum over campaigns): {"slot":0,"inv":5,"dev":17,"repair":4,"order":2,"depot":0,"vault":0}
- Cards (non junk, in a campaign deck at any time): 174 in data; seen in bot play 162; never seen 12: ANCHOR ARCHIVE BROADCAST COUNTERMEASURE DATASPIKE MINDMELD MOMENTUM RECYCLE SCATTER SHOVE TWIN WARPATH; seen in 1-2 campaigns: BARBED:2 BARRAGE:2 DEADLOCK:2 EXPOSE:1 FALLOUT:2 SLEDGE:2 SLIPSTREAM:2 STALL:2 U_CHAIN:1 U_DEAD:2 U_KEY:1 U_PTR:2 U_TWICE:2
- of the never-seen cards, in a reference deck: ANCHOR ARCHIVE BROADCAST COUNTERMEASURE DATASPIKE MINDMELD MOMENTUM RECYCLE SCATTER SHOVE WARPATH
- cards seen per campaign mean 66.88
- Talents (flat): 32 in data; seen in bot play 22; never seen 10: CQB CROSS HAGGLE OVERSEER RANGEFINDER SIGNAL STATIC SWARMTAC TANK VETHANDS; seen in 1-2 campaigns: AP:2 BANK:2 LEARN:2 MENDER:2 PACK:1 PIERCE:1 REACH:2 RESON:2 SCOPE:1 SHRAPNEL:1 STAR:2 TRAINER:1
- Wheel talents: 13 in data; ids seen among operatives' talents: 12; seen keys sample W_FOREMAN W_GHOST W_RELAY W_SANDBAG W_EDGE W_TRACER W_WRECK W_TRIGGER W_DEADSHOT W_FUSE W_ACID W_SPIKE
- Traits: 18 in data; seen in bot play 18; never seen 0: ; seen in 1-2 campaigns: CROSSFIRE:2
- Weapons (held in a raid or as a starter): 25 in data; seen in bot play 25; never seen 0: ; seen in 1-2 campaigns: LONG:1
- Weapon mods (fitted): 11 in data; seen in bot play 4; never seen 7: ANTIARM CHOKE OPENER SHRED SLOW SOLO SPLASH; seen in 1-2 campaigns: ANTIAIR:1 REACH:1
- Implants: 53 in data; seen in bot play 47; never seen 6: DEADMAN LIVEWIRE LONGNUDGE OVERCHARGE PRIMED SNAPNUDGE; seen in 1-2 campaigns: 
- Relics: 5 in data; seen in bot play 4; never seen 1: longrifle; seen in 1-2 campaigns: 
- Cell doctrine stickers (placed): 6 in data; seen in bot play 5; never seen 1: leak; seen in 1-2 campaigns: 
- Wheel talent procs fired in bot raids (campaigns that saw each): COVERING 25% 22, SHORT RANGE 20, DUG IN 26, HELD + BOMBARD 23, PIN + SNIPE 17, SUPPORT + REACH 12, LONG RANGE 9, BLACKOUT 9, OVERLOAD 6, ECON + COMBO 6, DEMOLITION 7, OVERRIDE 5, MORTAR 5, BEACON 5, COVER FIRE 5, SHRED + ANY 4, CHAIN RUNNER 4, KILL BOX 3, BOUNTY 3, LONG SHOT 2, DEADEYE 2, SECOND WIND 2, BREACHER 2, BULLET HOSE 2, PHANTOM 1, SCRAPPER 1, FOCUS FIRE 1.
- Fight wheels: all 29 wheels were fought (failover in 14 of 40, quar 19, firebreak 21, defuse 21, the rest 23-40).
- Raid corp assets placed per raid: TURRET, RELAY, NODE, SPAWNER, CACHE, FIREWALL in all 40 campaigns; player deployables: BARRICADE only (19 campaigns).

Reward pools: all five pools (operative, implant, implant upgrade, weapon, upgrade) are offered on every netrun-complete
page in all 40 campaigns. The bot's take order is implant, implant upgrade, upgrade, weapon, operative (operative first
while the active crew is short), so implants are taken whenever affordable: the bot ends with about 47 of 53 implants.
Pool pick counts were not logged (see "What was not measured").

Dead items (never picked or never fires), by area: cards 12; flat talents 10; weapon mods 7 of 11 never fitted; raid
deployables 10 of 11 never placed (only BARRICADE); implants 6; relic `longrifle`; doctrine sticker LEAK; wheel talent
W_CHAIN is a seam effect and not a pick. Every enemy wheel (29) was fought; every weapon (25) and trait (18) was used.

## 4. Gap inventory

Size: S = a data number or a bot policy; M = a few rows or a rule; L = new content or a design decision.

| # | area | what is missing or placeholder | where the slot is | size | proposed fill |
|---|---|---|---|---|---|
| 1 | Raid defense play | Bot raid crews are weak: campaign raids hold about 40 % at every Heat (reference crews 80-90 % at Heat 25-75); only BARRICADE is ever placed in raids (10 other deployables never used), 7 of 11 weapon mods never fitted | `export/data/devices.json`, `mods.json`; page `botDev`, `botSlots`, `AM.BOT.*` | M | Give the bot a policy for GATE / MINE / SENTRY / DECOY / TAR / SHOCK and the 7 unused mods (policy only, no new content) |
| 2 | Combat tier 3 / boss | Reference OK deck wins 94-95 % of tier-3 fights and 100 % of boss fights at v55 (target 80-90 %); two wheels (piledriver, tsunami) carry all the losses | `fight_plans.json` (rows per wheel), `strength_table.json`, lever `bossHpBase` | S | Boss integrity raised (done, section 1); tier-3 rows: raise hp of the 4 wheels that never lose (firewall, gyro, bunker, noise) |
| 3 | Cards | 12 of 174 non-junk cards never appear in 40 bot campaigns: ANCHOR ARCHIVE BROADCAST COUNTERMEASURE DATASPIKE MINDMELD MOMENTUM RECYCLE SCATTER SHOVE TWIN WARPATH (11 are in a reference deck, so a reference deck plays them); 13 more appear in only 1-2 campaigns | `cards.json` (`rarity`, `in_pool`, `price_credits`) | M | Check each is offered (pool weight, class pool) and that the bot's card score does not bury it; no new cards |
| 4 | Cards per tier / class | 28 class cards per class, 61 neutral; 14 uniques (one per build, Tier 3 only); 6 junk. Tier 1 and 2 reward pages draw from the same pool as tier 3 (no tier-gated content) | `cards.json` (`rarity`, `classes`), the reward page code | L | Tier gating of rares and a second unique per build; needs designer ruling (new content) |
| 5 | Talents (flat) | 10 of 32 never taken in 40 campaigns: CQB CROSS HAGGLE OVERSEER RANGEFINDER SIGNAL STATIC SWARMTAC TANK VETHANDS; 12 more in only 1-2 campaigns | `talents.json`, `talent_wheel_config.json` `pool` | M | Bot placement policy on the wheel for these tags; check each fires |
| 6 | Wheel talents | 13 sticker talents, 4 class signatures (one per class); only MINOR rows exist for SHRED, DAMAGE, BOMBARD, BLOCK, SLOW, SNIPE, SUPPORT: no ECON / MEND / KIT minors although the wheel has those tags (majors only) | `talent_wheel.json` (`tier`, `tag`), `talent_wheel_config.json` `tags` | M | Three minors (one each ECON / MEND / KIT) from the port's list; new content, needs designer ruling |
| 7 | Weapons | 25 weapons; DRONES, LANEG, PISTOL, SMG carry no role tag (PISTOL is the starter / bot gun); no weapon has the MEND or ECON role besides BOUNTYG | `weapons.json` (`roles`) | S | Tag the four, or mark them starters-only |
| 8 | Implants | 53; 6 never held in 40 campaigns: DEADMAN LIVEWIRE LONGNUDGE OVERCHARGE PRIMED SNAPNUDGE; the bot ends with about 47 implants (it takes every one, price is no limit) | `implants.json`, bot `botNr` order | S | Price check; give the bot a spend limit so implants compete with weapons |
| 9 | Relics | 5; `longrifle` never taken (bot preference list `RPREF`) | `campaign.json` `relics`, page `RPREF` | S | Vary the preference list |
| 10 | Corp raid doctrines / units | 8 doctrines, 10 raid units; doctrine pick in campaigns not measured in this table (raid log has the id; add to `cover.js`) | `doctrines.json`, `units.json` | S | Add doctrine to the cover log; check each doctrine appears across Heat |
| 11 | Corp fight plans | 29 wheels x 12 plan rows; all 29 wheels appear in bot campaigns (failover in 14 of 40, quar 19); the reference fight bench uses only 12 | `fight_plans.json`, `wheels.json` | S | Add the 17 other wheels to the reference bench |
| 12 | Solace HQ boss | One boss wheel, one plan row (`boss`), 6 boss variants (sig a-f); the HQ fight is a stub of the corp-specific design | `plans.json` `boss_variants`, `fight_plans.json` `boss:1`, corp file `corporations/solace.tres` | L | Designer item: Solace HQ design (all corp HQ fights are stubbed by ruling 2026-11-18) |
| 13 | Events | Street events have three outcomes only (heal, take an implant, upgrade a stash card) and no raid-side event | `campaign.json`, page `sc==="event"` | M | New event content, designer ruling |
| 14 | `crew_death` | The port's raid resolver records no crew death; its effect hook exists only as a lab stand-in. In the page a lost operative is recorded in the raid result (`opsLost`) | port `world_kill_burst.tres` (`crew_death`), `RaidRoundResolver` | S | Port item: emit the hook from the resolver |
| 15 | Bench passives | Benched operatives gain XP only through CELL DISCIPLINE; there is no bench passive or sticker that gives a benched operative an effect | `cell_doctrine.json`, `campaign.json` roster | M | Designer item |
| 16 | Doctrine stickers | 6 milestones but 5 offerable stickers (LEAK is a combo of two), so the 6th milestone offers nothing; SCORCHED EARTH banks 0 integrity in every bot run; LEAK never occurs | `cell_doctrine.json`, GAP_QUEUE 1-2 | S | Sixth sticker (new content); bot policy that loses a site / benches to reach SCORCHED EARTH and LEAK |
| 17 | Aimed repair | Aimed `/root` repair rarely matters (unaimed mends the lowest index first, stickers sit low) | page `botRepair`, `cellMove` | S | Table the aimed vs unaimed outcome, then drop the aim or make stickers sit high |
| 18 | Builds with no win / no counter | Measured in 2b: FIRE wins only 43 / 56 % of tier 3 (OK band); POWER and DISABLE cannot lose (100 %, 0.3 / 2.8 health lost at the boss). Counters (a counter enemy per build) are not measured | `ref_decks.json`, `builds.json`, `fight_plans.json` (counter wheel per build) | M | Tune FIRE up (cards / implants) and POWER / DISABLE down; add a counter-per-build table |
| 19 | Raid economy | Bots, weapons and credits: crews of 1 fighting operative are common (mean 1.8 at raid) while the table assumes 3 | `campaign.json` `raid_side`, page `botBring` | S | Bot brings more operatives / weapons |


Port content marked placeholder / stub / TODO: none found in `content/` of the port worktree (the only matches are the
word "stub" in a layout note and `proto_id` field names); the placeholders are the ones named above (Solace HQ boss,
`crew_death` hook, bot knobs).

Builds with no counter: not measured (needs a fight bench per counter enemy; gap 18). Builds with no win: see 2b.

## 5. OVERNIGHT defaults list (designer to confirm each)

1. `bossHpBase` 3 -> 10 (HQ boss integrity per wedge). Old value kept as the lever; replay with `bossHpBase 3` reproduces v55.
2. `botLevelStar` 0 -> 1 (new): bot level adds weapon stars. No effect at the default bot level 1.
3. Bot count (2), level (1), class (GUNNER), weapon (PISTOL, 1 star): kept; the table above shows a 1-operative crew
   with them holds 14-23 points below a 3-operative crew.
4. No grid number changed (reason in section 1).
5. Aimed `/root` repair (GAP_QUEUE 3): not tabled this round; the default stays aimed.
6. Lever-old fingerprints (5-seed campaign, `lever_fingerprint.js`) with `gridSource 0, streetBranch 0, wheelRule 0,
   cellRule 0, bossHpBase 3`: 934a3a19 (default roster) and f4075135 (`rosterRule 0`), equal to v55-2.

7. Goldens re-recorded for item 1: the 7 campaign goldens (`data/golden/campaigns`) and the boss fight goldens (11 files in `data/golden/fights`); raid goldens unchanged. New: `data/golden/campaigns_layout/` = the 7 campaigns at `gridSource 0`. `replay_golden.js`: 0 mismatches; `golden_port` at old lever values (plus `bossHpBase 3`): 107 files, 0 mismatches.

## What was not re-run or not measured

- Raid tables (site, spread, role, route, free cells) are the v55-2 numbers; the only default that changed is the HQ
  boss integrity, which a raid does not read.
- The 40-seed campaign table is v55-2 defaults; a v56-1 campaign table was not produced in time unless noted in the
  commit log.
- Pool pick counts per reward page, corp raid doctrine coverage, and builds-with-no-counter are not measured.
- GAP_QUEUE items 1-3 (6th doctrine sticker, SCORCHED EARTH / LEAK reach, aimed repair) are new content or bot policy and are
  listed as gaps 16 and 17; none was built.

# V57: gap content and second tuning (page build v57-1, 2026-11-30)

All of it is an OVERNIGHT default, designer to confirm. Master lever `gap1129` (campaign, 1; 0 = v56: nothing new offered,
every number below back to its v56 value). Every new id is `new_1129: true` in its export row and listed in
`docs/design/v2/VS1_NEW_TONIGHT.md`. Rules as built: `tools/proto_web/export/ENGINE_ORDER.md` section P. Samples are small
(a bot campaign takes about 3 minutes of CPU here): read the campaign lines as "does it break", not as a table.

## V57.1 Doctrine (GAP_QUEUE 1-2)

- 6th sticker ENTRENCH (`raid_lever` `dugDmg` +10, the same kind as HARDLINE). With it the 6th milestone has an offer: in
  4 default-policy campaigns every one placed 5 or 6 stickers (v56: 5 offerable, the 6th milestone empty).
- Bot policy variants for the bench (levers default 0, page rules unchanged): `botBenchOne` (bench the operative that holds
  a BENCH talent; the lowest operative takes a BENCH-talent MAJOR when a sheet offers one) and `botLoseFirst` N (the first
  N site raids at Heat 50 or more are not defended). Forced-first runs, 4 seeds each (`balance/doc_runs.js`):

| run | campaigns | won | HQ left (mean) | operatives lost | raids held | stickers |
|---|---|---|---|---|---|---|
| default order (raid numbers still v56) | 4 | 4 | 18.0 | 1.5 | 44 % | GHOST, OPEN SOURCE, HARDLINE, ENTRENCH, DISCIPLINE, SCORCHED (3 of 4) |
| LEAK first (GHOST + OPEN SOURCE touching) | 4 | 4 | 17.0 | 1.25 | 44 % | LEAK on in 3 of 4 (also on in 3 of 4 in the default order) |
| SCORCHED EARTH first + 2 undefended raids (final raid numbers) | 4 | 4 | 19.0 | 2.5 | 31 % | SCORCHED placed 4 of 4 |
| bench policy (final raid numbers) | 4 | 4 | 18.0 | 2.5 | 25 % | 6 stickers |

  Every forced-first run wins 4 of 4, so they are within 1 win of each other and no sticker amount was retuned. LEAK is
  reachable by the default order (the v56 "never" was a coverage-log gap: `combos` is now in the run record).
  **Not reached:** SCORCHED EARTH still banks 0 (the rule banks only when the LAST stop of a routed raid is a claimed
  site and falls; an undefended later stop still held in the runs, because the units that fall through from stop 1
  arrive thinned), and no bot campaign took a BENCH talent (BANK, LEARN, MENDER) in 4 seeds, so BENCH effects did not
  fire (`benchN` 0). Both need a rule-side change or a longer bench (not done).

## V57.2 Aimed /root repair (GAP_QUEUE 3)

Table: in 24 bot campaigns the bot aimed a repair once (it did not differ from lowest-first), and no result moved.
Decision: drop the choice. `aimRepair` 0 (at `gap1129` 0 the aim stays on as in v53 to v56): `shop:hq:W` and `ws:repair:W`
are not offered, a repair mends the lowest cracked wedge first. If the designer wants aiming to matter, stickers would
have to sit on the high wedges (a new rule).

## V57.3 Wheel talents

Three MINORs from existing raid fields: TILL (ECON, +1 credit per kill per touched ECON talent, field `pay`), PATCH KIT
(MEND, +1 barricade mend per tick, field `wall_mend`), RIG (KIT, +1 armor against suppression, field `armor_sup`). Every
class already has a signature (4 classes, 4 SIGNATUREs, 3 offered per class), so none was added. `wheel_fixture.js`
(200 random placements against the GDScript transcription) holds with 11 MINORs.

## V57.4 Tier 3 fights (OK band, 20 seeds per wheel and build, pooled BLOCK / CHAIN / VIRUS)

6 number changes, each a fight lever (`levers.json`), old value kept and read at `gap1129` 0:

| lever | old | new |
|---|---|---|
| `t3aHp` (hp on every segment of a row 5 fight) | 0 | 5 |
| `t3bHp` (row 6) | 0 | 6 |
| `fireHardHp` (HARDPOINT) | 6 | 12 |
| `fireSuppressN` (SUPPRESSION) | 6 | 10 |
| `b18Focus` (FOCUSED FIRE) | 3 | 6 |
| `b18Line` (GUN LINE) | 6 | 10 |

| cell | v56 OK deck (win % / health lost) | v57 OK deck | target |
|---|---|---|---|
| t3a | 95 % / 7.8 | 91 % / 11.6 | 80-90: 1 point over |
| t3b | 94 % / 9.2 | 89 % / 13 | in band |

Other builds at tier 3 (v57; 8 seeds per wheel for the nine, 20 for FIRE; win % / health lost):

| build | t3a | t3b | v56 t3a / t3b |
|---|---|---|---|
| nine builds pooled (DELAY DISABLE DRAW ENERGY FIRE MARK POINTER POWER SPLASH) | 91 % / 10.2 | 89 % / 11.1 | - |
| FIRE | 43 % / 25.9 | 55 % / 22.4 | 43 % / 56 % |
| POWER + DISABLE | 100 % / 0.7 | 100 % / 2.1 | 100 % |

Tuning notes: raising hp alone puts FIRE at 10 % / 7 % (it is the most hp-sensitive build); the four FIRE card numbers
bring it back to 43 % / 55 %, the same as v56, while the OK deck moves into band. Experiments (FIRE, t3a / t3b, 10 seeds):
hp 4 / 6 with the four card numbers 60 % / 53 % (OK deck 92 % / 89 %); hp 6 / 8 with the card numbers 35 % / 43 %; hp
9 / 12 with the old cards 10 % / 7 %. **Cells still off target:** FIRE (target >= 65 %: 43 / 55), POWER and DISABLE (cannot
lose; the boss row is untouched, it needs a boss number and the budget of 6 is used). The four wheels firewall, gyro,
bunker and noise now lose a few fights (97-100 %). Boss row: unchanged from V56.

## V57.5 Raids (site table, crew OK, 10 seeds x 5 role lines, held %)

4 corp-side numbers, campaign levers (read through `lvg`; the v56 value at `gap1129` 0):

| lever | old | new |
|---|---|---|
| `siteRaidHp25` | 140 | 170 |
| `siteRaidHp50` | 90 | 110 |
| `siteRaidHp75` | 80 | 120 |
| `siteRaidWavePct75` | 60 | 80 |

| config | v57 Heat 25 / 50 / 75 / 100 | v56 (v55-2 table) | target |
|---|---|---|---|
| alone | 90 / 70 / 72 / 60 | 90 / 80 / 82 / 60 | 85 / 65 / 40 |
| +1 | 96 / 72 / 70 / 64 | 98 / 80 / 82 / 64 | 95 / 85 / 65 |
| +2 | 98 / 84 / 70 / 66 | 100 / 92 / 88 / 66 | 100 / 92 / 80 |
| dormant | 54 / 42 / 24 / 18 | 80 / 38 / 26 / 18 | <= 50 / 10 / 0 |

Heat 50 alone is now near target (70 vs 65). Heat 75 alone is still far above (72 vs 40) and does not respond to hp or
wave size (alone, +1 and +2 all sit at 70-72: a limit of the 3-round small fight, not of unit strength), so +1 / +2 at
Heat 75 are now under their targets. Dormant: Heat 25 54 (target 50), Heat 50 42 (target 10), Heat 75 24 (target 0):
still high. The SUPPORT-alone, spread and role tables were NOT re-run (support alone held 100 % at v55-2; the lever moves
apply to every line, so it holds less now, but no number was measured). Heat 100 and the route table are unchanged.

## V57.6 Not done

- Item 6 (a raid bot policy that places more than BARRICADE, a v57 40-seed campaign table): no time. The campaign bot
  still places only BARRICADE.
- BASELINE.md: header line only (tables not re-run are labelled as before).
- Campaign goldens were NOT re-recorded under the new defaults (about 3 minutes each, 14 recordings): they keep their
  moves and carry `gap1129 0` in their header levers, which also shows `gap1129` 0 = v56: `replay_golden.js` 109 files /
  27509 steps, `campaigns_layout` 7 files / 22074 steps and `golden_port` 107 files / 14811 steps (old levers incl.
  `gap1129:0`, `bossHpBase:3`) all replay with 0 mismatches. The 5-seed lever fingerprint was not repeated for the same
  reason. Fight and raid goldens are replayed by the export under the new defaults.
- Fixtures: `cell_fixture.js` sets `aimRepair` 1 (it tests the v53 aimed rule); `wheel_fixture.js` counts 8 v54 + 3 new
  MINORs. Fuzz `cell_fuzz.js` 10 x 300: 0 throws, 0 no-legal-move, 0 wedge mismatches.

## V58b Sites are a shield; raid and campaign targets (designer targets 2026-11-30)

Page v58-1, lever `siteShield` (1; 0 = v57 exactly). Designer R1, R4, R5, R6, K1 (docs/DECISIONS.md, last section). Bench: `node tools/proto_web/balance/bench.js shield` (new table; 30 seeds per cell, the role line cycles through the five lines) and `bench.js campaign`.

**The rule as built.** The route code of v47 (ENGINE_ORDER section I) already routes every raid at every Heat, not only Heat 100, so no second path was written. `siteShield` 1 changes one thing in it: when a site falls, EVERY corp unit that reached its core goes on to the next stop (v57: 30 % of them, `routeLeakCarry`). A held site costs the HQ nothing; the HQ stop is fought by whoever is stationed at HQ; each unit that reaches it costs HQ integrity as before (cap `hqRaidCapPct` 20 = 4 of 20 per raid, not touched). The raid screen shows "If this site falls: up to N units go on to <next stop or our HQ>."

**Levers old -> new** (corp-side numbers, read through `lvg`; with `siteShield` 0 the v57 value is read):

| lever | old (v57) | new |
|---|---|---|
| `siteShield` (campaign) | - | 1 (0 = v57) |
| `siteRaidHp50` | 110 | 130 |
| `siteRaidWavePct50` | 74 | 90 |
| `siteRaidHp75` | 120 | 200 |
| `siteRaidWavePct75` | 80 | 100 |
| `siteRaidHp100` | 180 | 320 |
| `siteRaidRounds100` | 0 (= 3 rounds) | 5 |

Six corp-side numbers (limit 8). A first try with `siteRaidWavePct100` 140 and `siteRaidWavePct75` 110 did nothing (`smallTrim` only thins a wave; above 100 is inert) and was dropped. `siteRaidHp100` 320 alone moved Heat 100 holds little (3-round fight, as V57.5 found for Heat 75); `siteRaidRounds100` 5 is what moved Heat 100.

**Table 1: site hold % (stop 1: the site was not lost), 30 seeds per cell, crew OK.** Heat 0 is NOT measured: the game has no raid below Heat 25 (the scenario builder reads heat 0 as 50). Rows are my reading of R4 to confirm ("reading to confirm": the designer listed "asset only, single operative, 2-3 bots" against one target line). "Assets only" = nobody at the site (the one operative waits at HQ, so the HQ stop is defended). "Bots" = the defender + 2 bots (even seeds) or 3 bots (odd). Reference crew of 3 = OVERNIGHT default, not from the designer.

| defense (v57 `siteShield` 0 -> v58 default) | Heat 25 | Heat 50 | Heat 75 | Heat 100 | target 25 / 50 / 75 / 100 |
|---|---|---|---|---|---|
| assets only | 50 -> 50 | 27 -> 23 | 20 -> 13 | 17 -> 0 | 50 / 25 / 0 / 0 |
| one operative alone | 87 -> 87 | 80 -> 57 | 63 -> 50 | 63 -> 17 | <= 30 / <= 30 / 0 / 0 |
| operative + 2-3 bots | 83 -> 83 | 67 -> 57 | 50 -> 47 | 47 -> 20 | 90 / 60 / 30 / 0 |
| reference crew of 3 | 100 -> 100 | 87 -> 83 | 67 -> 50 | 77 -> 37 | 95 / 85 / 50 / 15 |

On target: assets Heat 25 / 50 / 75 (13 vs 0) / 100; bots Heat 50 (57 vs 60) and 25 (83 vs 90, near); crew Heat 25 / 50 / 75. Off target: alone at every Heat (87 / 57 / 50 / 17 vs <= 30 / <= 30 / 0 / 0), bots at Heat 75 / 100 (47, 20 vs 30, 0), crew at Heat 100 (37 vs 15). Cause (not corp-side): at Heat 25 and 50 the lone operative holds about as well as the whole crew (87 vs 100 and 57 vs 83), and the 2-3 bots add nothing over the operative alone (83 vs 87): the operative's own weapons and the site's emplacement decide the stop, so the "alone <= 30" row cannot be reached with corp numbers without also breaking the crew rows. The rule that blocks it is the dock slot rule (one operative fills the site's sockets; supporters and bots add few new slots). Not changed.

**Table 2: HQ integrity lost per raid** (mean / median / share of raids with 0 lost = a clean defense / share of raids where a unit reached the HQ stop), 30 seeds per cell, v58 defaults. Heat 100 target: clean under 5 % for the reference crew.

| defense | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| assets only | 0.2 / 0 / 93 / 7 | 0.3 / 0 / 90 / 10 | 1.4 / 0 / 63 / 37 | 1.4 / 0 / 57 / 43 |
| one operative alone | 0 / 0 / 100 / 0 | 0.7 / 0 / 83 / 17 | 0.9 / 0 / 77 / 23 | 1.9 / 0 / 53 / 47 |
| operative + 2-3 bots | 0 / 0 / 100 / 0 | 0.9 / 0 / 73 / 27 | 1.2 / 0 / 70 / 30 | 0.3 / 0 / 93 / 7 |
| reference crew of 3 | 0 / 0 / 100 / 0 | 0.1 / 0 / 97 / 3 | 0.7 / 0 / 83 / 17 | 1.5 / 0 / 63 / 37 |

(v57 values at Heat 100, mean / clean %: assets 0.7 / 77, alone 0.5 / 87, bots 0.3 / 93, crew 0.2 / 93.) Heat 100 clean share is 63 % for the crew, target < 5 %: OFF TARGET by far. The median is 0 in every cell. Blockers: (a) every scenario here leaves one operative at HQ, which kills most of what arrives (Heat 100 crew: 37 % reach the HQ stop); (b) the cap `hqRaidCapPct` 20 (4 of 20 per raid) and one integrity per unit (`routeHqDmg` 1); neither is a corp-side number, so they were not touched. A raid that reaches the HQ stop costs 4 at most.

**Table 3: campaign (K1), bot campaigns, `siteShield` 1.** 27 campaigns (seeds 1-27, not the 40 asked: time), default bot:

| | v58-1 (27 seeds) |
|---|---|
| won | 26 of 27 (96 %); seed 20 lost (end kind not recorded by the table) |
| site raids held by tier 25 / 50 / 75 / 100 | 6/27, 4/27, 4/27, 4/27 (about 15 %) |
| HQ integrity lost per campaign (of 20) | 97 over 27 = 3.6 |
| raids that reached HQ | 25 of 108 |
| sites lost on a route (all stops) | 120, 4.4 per campaign |
| median netruns per campaign | 17 (launches per campaign 15-22) |
| operatives lost per campaign | 50 over 27 = 1.9 |

Where campaigns end: 26 won, 1 lost (seed 20 after 9 launches; HQ integrity 0 / no operatives / boss not split out by the bench). v57 reference (v55-2 numbers, 40 seeds, 100 % won, HQ damage 1.07 per campaign, 40 % of raids held): the shield raised HQ damage to 3.6 per campaign and lost sites to 4.4 per campaign, but the bots still win 96 %. Target 10-20 %: OFF TARGET, no tuning rounds run (the 3 rounds are not done: one 18-seed campaign pass is about 8 minutes at 3 jobs, and the hour went into the rule, the table and the goldens). Candidate levers for the next round: raid cadence (`heatRaid1..3`, how often Heat reaches a raid), `hqRaidCapPct`, `routeHqDmg`, `routeMaxStops`, and the raid numbers above; fights not touched.

**Checks.** `replay_golden.js` main set 0 mismatches (109 files, 32567 steps), `campaigns_layout` 0 (7, 29110), `campaigns_gap0` 0 (7, 23375), `golden_port` 0 (107, 14811) at old values with `siteShield:0` added to the env line; `cell_fuzz.js 10 300` clean (10 campaigns, 2696 moves, 0 throws, 0 no-legal-move, 0 wedge mismatches); `lever_fingerprint.js`: the v57-1 page gives f30973ea (seeds 1-5 all won, 4178 / 3977 / 4428 / 5264 / 3620 moves); the v58-1 run at `{"siteShield":0}` was still running at hand-back and is NOT verified (the replays of the gap0, layout and golden_port sets at `siteShield` 0 are). Goldens changed: the six raid goldens 34-39 (armory, route hold / second / hq, heat 100, dock override) re-recorded under the new defaults; campaign goldens (main, layout, gap0 and their sources) carry `siteShield: 0` in their header levers instead of being re-recorded. Not done: a campaign golden recorded at `siteShield` 1.

## V58c (2026-11-30, page v58-2): fixed stickers, aimed repair, GLITCH removed
Bench only, no tuning. Fights that used GLITCH: the NOISE wheel (plan stat, gl, stt) and the BLOCK SERVER phase 1 (wl, tcs, gl); LANDFILL (bn, gl, pg) has no bench cell (its golden `32_syn_landfill_5` is re-recorded). Steps: NOISE and boss phase 1 lose the dump (NO DUMP); LANDFILL dumps 2 more BURN.

OK-deck reference fights (BLOCK / CHAIN / VIRUS, 30 seeds each = 90 per cell, fight search), `bench.js fights` with `FC=t3a,t3b,boss FW=noise,boss`, junkGlitch 1 (before) / 0 (after):

| cell | wheel | won before | won after | health lost before | after | turns before | after |
|---|---|---|---|---|---|---|---|
| t3a | NOISE | 98 % | 100 % | 10.6 | 8.8 | 10.4 | 9.9 |
| t3b | NOISE | 96 % | 98 % | 13.2 | 13.0 | 10.9 | 11.0 |
| boss | BLOCK SERVER | 97 % | 100 % | 15.2 | 14.5 | 15.9 | 15.1 |

Reading: removing GLITCH makes these fights slightly easier (+2 to +3 points won, up to 1.8 less health lost); the OK deck already won 96 to 98 % of them. No other table is affected: stickers and repair do not change the bench decks (the campaign bot never moved a sticker; its aimed repair differs from lowest-first only when a cracked wedge holds a sticker, as in V57 where it never changed a campaign). Not re-run: site / spread / role / route / campaign tables (inputs unchanged; the campaign bot's move lists changed only through the re-recorded goldens).

**Checks.** See the hand-back report; recorded in ENGINE_ORDER section R: `replay_golden.js` main set, `campaigns_layout`, `campaigns_gap0`, `golden_port` at old values, `cell_fuzz.js 10 300`, `sticker_fixture.js`.

## V58d (2026-11-30, page v58-3): what gets through hits the HQ, unit mix by Heat
Designer R1, R3-R6, K1. Coordinator defaults, designer to confirm. UNFINISHED at hand-back (90 min): see "Not done".

**Levers old -> new.** `hqRaidCapPct` 20 -> 100 (no per-raid cap); `routeHqDmg` 1 (measured 1; kept, Heat 100 reference-crew mean loss 7.4 of 20 at 30 seeds, 2 would overshoot the 4-8 band); NEW `mixRule` 1 (0 = v58-2 doctrine waves; the raid seed no longer rolls a doctrine for site raids); NEW `soloSplit` 0 (second lane from Heat 50; measured, no clear gain, left off); `siteRaidHp50` 130 -> 100, `siteRaidHp75` 200 -> 170, `siteRaidHp100` 320 -> 460 (read through `lvg`; `siteShield` 0 still returns the v57 values). `siteRaidRounds100` 5 kept (7 tried with `soloSplit`: Heat 100 crew 30 -> 30, no change).

**Unit mix by Heat (`RAID_MIX`, page constant; unit i of a wave takes type i mod set size; wave sizes and rounds unchanged).** Heat 25 one type: T, B or H. Heat 50 two: H+B, R+D, B+S, H+W. Heat 75 three: H+B+S, R+D+W, H+D+M, R+B+F. Heat 100 four: H+B+S+D, R+D+W+M, R+B+S+F, H+D+W+E. The seed picks the set.

**Unit -> countering role (`RAID_COUNTER`, first draft of the rock-paper-scissors chart).**
| unit | counter role | why (page text) |
|---|---|---|
| T Trooper | any | no resistance |
| B Bike | SLOW (then BOMBARD) | 2 cells a tick: tar / jams / block stop it mid-step |
| H Heavy, R Riot | SHRED | armor 1 / 2, resists SNIPE until exposed |
| D Drone | BOMBARD | swarm, flies over BLOCK / TAR / MINE |
| S Sniper | SUPPORT (DECOY) | pins the nearest operator |
| W Wrecker | BLOCK (+ MEND) | smashes devices |
| M Mortar | SNIPE | kill early; punishes clumping |
| F Flanker | SUPPORT (reach) | walks in from behind |
| E EMP Drone | SNIPE (plain damage) | suppresses TECH first |

**Measured (30 seeds per cell; assets / alone / bots / mixed crew rows; levers as above).**
| defense | Heat 25 | 50 | 75 | 100 | target |
|---|---|---|---|---|---|
| assets only | 47 | 7 | 7 | 0 | 50 / 25 / 0 / 0 |
| one operative alone | 77 | 37 | 23 | 10 | <=30 / <=30 / 0 / 0 |
| operative + 2-3 bots | 67 | 40 | 17 | 10 | 90 / 60 / 30 / 0 |
| crew of 3, mixed (3 role lines) | 97 | 73 | 40 | 30 | 95 / 85 / 50 / 15 |
| crew of 3, two role lines | 100 | 60 | 33 | 33 | below mixed |
| crew of 3, one role line | 97 | 63 | 33 | 33 | below mixed |
HQ integrity lost per raid (mean / clean share), mixed crew: 0.5 / 97 %, 2.6 / 83 %, 5.9 / 63 %, 7.4 / 47 % (target at Heat 100: clean < 5 %, mean loss 4-8).

**Cells still off, and the rule that blocks each.** (1) Alone <= 30 at Heat 25 / 50 contradicts assets-only 50 / 25 at the same Heat: one operative on top of the site assets cannot hold LESS than the assets alone; the targets cannot all hold (designer to resolve). (2) Bots do not beat alone (67 vs 77 at Heat 25): the bot is a level-1 GUNNER with a star-1 PISTOL (`botWeapons`, `botLevel`, port placeholders); `botWeapons=SMG` moved Heat 25 to 80 only. The raid bot places like every raid bot (forecast-driven); the "place more than BARRICADE" policy was not reached. (3) Heat 100 reference crew 30 vs 15 and clean share 47 vs < 5: raising the hp (320 -> 460) and rounds (5 -> 7) barely moves it; the front rule (a stop falls only when its core falls) and the HQ stop defended by the crew's own operative are the blockers. (4) Role-line gaps (mixed vs two vs one) are within noise at 30 seeds (+- 9 points): no clear gap measured.

**Not done.** Campaign table (40 seeds, K1 10-20 %): a 12-seed run was started, see the hand-back report for its numbers if it finished; no campaign tuning rounds. Goldens are NOT re-recorded: `replay_golden.js` pins every golden recorded before v58-3 (no `mixRule` in its levers) to the v58-2 values of the six moved levers (`PIN58D`), 109 files / 32621 steps, 0 mismatches. `golden_port`, fuzz 10 x 300 and `lever_fingerprint.js` not re-run. Export (`raid_mix.json`), BASELINE.md replacement and the site / spread / role re-run not done. Bench: `bench.js shield` rows are now assets / alone / bots / mix3 / two3 / one3 (env `ROWS=a,b` limits them).

**Campaign (K1), 40 seeds, v58-3 defaults, default bot (V58e run):** won 20 of 40 (50 %; v58-1 96 %, the 12-seed V58d run 58 %); 20 lost (per-seed line in `balance/BASELINE.md`). Site raids held at tiers 25 / 50 / 75 / 100: 10/40, 14/38, 8/37, 0/24. HQ integrity lost 511 over 40 campaigns (12.8 each); 37 of 139 raids reached HQ; 144 sites lost on routes (3.6 each); 57 operatives lost (median 1 per campaign); 500 launches; 0 no-legal-move states. Still OFF target (50 vs 10-20 %).

**Shield table (v58-3, 30 seeds per cell, 5 role lines pooled)**, hold % at Heat 25 / 50 / 75 / 100: assets only 47 / 7 / 7 / 0; one operative alone 77 / 37 / 23 / 10; operative + 2-3 bots 67 / 40 / 17 / 10; crew of 3 mixed 97 / 73 / 40 / 30; two role lines 100 / 60 / 33 / 33; one role line 97 / 63 / 33 / 33. HQ integrity lost per raid, mixed crew: 0.5 / 2.6 / 5.9 / 7.4. Same numbers as the V58d measurement table above (reproduced exactly at V58e).

**V58e (finish).** Export `raid_mix.json`, `raid_counter.json`, `old_value` on six lever rows, ENGINE_ORDER.md section S; main set (7 campaigns: seeds 3, 5 and both seed-3 variants now end lost) and raid goldens re-recorded under the v58-3 defaults; `PIN58D` shim removed; `campaigns_layout` / `campaigns_gap0` pinned in their headers. Spread, role and route tables not re-run.

## V59a (2026-11-30, page v59-1): netrun fight targets C1-C6 (master lever `gap1130`: 1; 0 = v58-3)

Levers (old -> new; 13 number changes, plus the new implant's own `pilotN` 3): `t2Hp` 0 -> 11, `t2Pro` 0 -> 2, `t2Ctr` 0 -> 1 (row 4 = tier 2), `bossHpAdd` 0 -> 8, `fwHp` 0 -> 7, `gyHp` 0 -> 9, `bkHp` 0 -> 3, `nzHp` 0 -> 6 (the four tier 3 wheels, rows 5 and 6), `t3bHp` 6 -> 5, `cnt3Pct` 0 -> 20 (share of tier 3 street fights that are NULL FIELD / FAILOVER), `powerConvMax` 3 -> 1, `disWindowPer` 4 -> 3, `disWindowMax` 4 -> 3. New id: implant PILOTLIGHT (`new_1130`; FIRE; every TURRET and NODE fires `pilotN` 3 times at END TURN). No new wheel: NULL FIELD and FAILOVER are the existing counter wheels of POWER and DISABLE. FIRE card numbers (`fireHardHp` 16, `fireSuppressN` 14) were tried and moved nothing (33 / 48 -> 31 / 48), so they stay 12 / 10.

Target status (OK deck, 30 seeds per wheel and build, BLOCK / CHAIN / VIRUS pooled):

| target | before | after | status |
|---|---|---|---|
| C6 tier 1 / tier 2 | 100 / 100 (health lost 0.1 / 0.2) | 100 / 94 (0.1 / 9.1) | tier 2 in 93-97, real health loss |
| C1 t3a / t3b | 91 / 89 | 86 / 86 | in 83-88 |
| C2 boss (OK / STRONG) | 100 / 100 | 88 / 100 | in 85-90, STRONG holds |
| C5 per wheel, t3a / t3b | firewall 100/100, gyro 100/100, bunker 100/92, noise 100/98 | firewall 91/96, gyro 92/98, bunker 98/86, noise 87/92 | each loses 5 % or more over t3a + t3b (bunker t3a only 2 %); none above 25 % |
| C3 FIRE t3a / t3b (OK, 8 seeds x 6 wheels) | 42 / 50 | 65 / 63 | t3b 2 points short of 65 |
| C4 POWER, DISABLE at tier 3 | POWER 100 / 100, DISABLE 100 / 100 (t3a / t3b) | POWER 100 / 100, DISABLE 96 / 85 on the six regular wheels; with the counter wheels at 10 % each: POWER t3b about 90 (NULL FIELD t3b 0 %), DISABLE FAILOVER t3b 70 %, t3a 100 | DISABLE loses 5-15 %; POWER about 5 %; POWER at the boss still loses only 0.1 health (NOT met), DISABLE 5 |

Cells still off: FIRE t3b 63 (target 65); POWER at the boss (0.1 health lost; `powerConvMax` 3 -> 1 moved nothing there; needs a boss-side or POWER card change, the budget of 16 numbers is nearly used); bunker t3a only 2 %. The counter wheels were measured on POWER, DISABLE and FIRE only (20 seeds, `FX=null,failover`), not on the other six builds: the check "no other build drops more than 3 points because of the counter wheels" is NOT done.

### Tables 2a and 2b before -> after (page v58-3 -> v59-1)
| cell | WEAK before | WEAK after | OK before | OK after | STRONG before | STRONG after |
|---|---|---|---|---|---|---|
| t1 | 100 % / 0.1 | 100 % / 0.1 | 100 % / 0.1 | 100 % / 0.1 | 100 % / 0.1 | 100 % / 0.1 |
| t2 | 100 % / 0.9 | 36 % / 21.2 | 100 % / 0.2 | 94 % / 9.1 | 100 % / 0.1 | 100 % / 4.2 |
| t3a | 46 % / 21.8 | 32 % / 26.1 | 91 % / 11.3 | 86 % / 13.7 | 97 % / 6.6 | 97 % / 8 |
| t3b | 26 % / 27.7 | 19 % / 29.9 | 89 % / 13.1 | 86 % / 15 | 94 % / 8.5 | 94 % / 9.4 |
| boss | 63 % / 21 | 53 % / 28.1 | 100 % / 14.5 | 88 % / 20.3 | 100 % / 8.1 | 100 % / 10.3 |

### 2b before / after (OK band, 8 seeds per wheel, boss 8; win % / run health lost; before -> after)

| build | t1 | t2 | t3a | t3b | boss |
|---|---|---|---|---|---|
| DELAY | 100 % / 0.1 -> 100 % / 0.1 | 100 % / 0.1 -> 100 % / 5.6 | 94 % / 10.9 -> 94 % / 12.3 | 88 % / 11.4 -> 88 % / 11.9 | 100 % / 10.9 -> 100 % / 10.3 |
| DISABLE | 100 % / 0.4 -> 100 % / 0.4 | 100 % / 0.3 -> 100 % / 8.6 | 100 % / 1.4 -> 96 % / 2.6 | 100 % / 0.4 -> 85 % / 4.9 | 100 % / 1.1 -> 100 % / 5 |
| DRAW | 100 % / 0.6 -> 100 % / 0.6 | 100 % / 0.1 -> 100 % / 6.3 | 94 % / 11.9 -> 88 % / 14.3 | 96 % / 13.3 -> 94 % / 13.3 | 100 % / 8.5 -> 100 % / 15.1 |
| ENERGY | 100 % / 0.3 -> 100 % / 0.3 | 100 % / 0.2 -> 100 % / 2 | 100 % / 6.4 -> 100 % / 7.5 | 96 % / 8.6 -> 96 % / 10.3 | 100 % / 6.5 -> 100 % / 5.8 |
| FIRE | 100 % / 0.4 -> 100 % / 0.1 | 100 % / 1.3 -> 63 % / 15 | 42 % / 25.7 -> 65 % / 18.4 | 50 % / 22.4 -> 63 % / 20.2 | 100 % / 9.6 -> 100 % / 6.5 |
| MARK | 100 % / 0.6 -> 100 % / 0.6 | 100 % / 0.3 -> 100 % / 4.6 | 94 % / 10.2 -> 92 % / 14.5 | 85 % / 15.3 -> 88 % / 17.1 | 100 % / 18.8 -> 100 % / 21.4 |
| POINTER | 100 % / 0.3 -> 100 % / 0.3 | 100 % / 0.6 -> 92 % / 7.9 | 100 % / 9.4 -> 96 % / 13.5 | 92 % / 12.3 -> 79 % / 16.8 | 100 % / 7.8 -> 100 % / 6.8 |
| POWER | - -> 100 % / 0.1 | - -> 100 % / 0.5 | - -> 100 % / 0 | - -> 100 % / 3 | - -> 100 % / 0.3 |
| SPLASH | - -> 100 % / 0.1 | - -> 90 % / 12.5 | - -> 88 % / 18 | - -> 98 % / 13.2 | - -> 100 % / 15.9 |

POWER and SPLASH "before" cells are not measured on v58-3 in this run (the before run was stopped at the time limit): use section 2b above (v56-1) and V57.4. The 2a OK column is 30 seeds per wheel and build (540 fights per tier cell, 90 at the boss); WEAK / STRONG are 10 seeds and 2b is 8 seeds, so one fight = 1.7-2 points of noise.

Per wheel after (OK, 30 seeds x 3 builds): t3a piledriver 71, tsunami 77 (unchanged), t3b piledriver 68, tsunami 78.

Builds that moved more than 3 points (OK, 8 seeds): DISABLE t3b 100 -> 85, POINTER t3b 92 -> 79 and t2 100 -> 92, DRAW t3a 94 -> 88, SPLASH t2 90, FIRE t2 100 -> 63 (tier 2 hit FIRE hardest: below the C6 intent for that build), FIRE t3a / t3b 42 -> 65 and 50 -> 63. The tier 2 and the four-wheel changes cause these, not the counter wheels.

Goldens: the fight and raid goldens were re-recorded by the export; the seven main campaign goldens (golden_sources) and `campaigns_layout` are PINNED at `gap1130: 0` (not re-recorded). `replay_golden.js` on the new goldens: 109 files, 22801 steps, 0 mismatches. The OLD (HEAD) goldens at `gap1130:0` replay with 2 mismatching FIRE fight files (`fights/02_ref_fire_strong_boss` step 0, `fights/44_ref_fire_ok_boss` step 8): NOT RESOLVED, cause not found; `gap1130` 0 is therefore not proven exact for FIRE decks. Not run in this round: `campaigns_gap0` header pin, `golden_port` replay (README env line gains `gap1130:0`), fuzz 10 x 300, `lever_fingerprint` f30973ea.

## V59b (2026-11-30, page v59-2): GLITCH back, sticker sheets offered on a full wheel, tier 2 opening rule

Levers (old -> new): `junkGlitch` 0 -> 1, `sheetFull` 0 -> 1 (new). No number retuned. Item 3: the tier 2 extras `t2Ctr` / `t2Pro` (gap1130) do not apply on turn 1 (cfg `t2Open`, read in `resolve`); `sequence_check.json` violations 28 -> 0 (V59a left row 4 breaking the start segment, 9-10 health lost on the first empty END TURN).

OK deck (BLOCK / CHAIN / VIRUS, 30 seeds per wheel and build, fight search; won % / health lost). Before = `junkGlitch` 0 (v59-1 rules), after = v59-2 defaults:

| cell | before | after (GLITCH back) |
|---|---|---|
| t2 | 94 % / 9.1 | 94 % / 9.1 (before the opening fix; with it: 94 % / 7.6, still in 93-97, `t2Hp` unchanged at 11) |
| t3a | 86 % / 13.7 | 86 % / 13.8 |
| t3b | 86 % / 15.0 | 86 % / 14.8 |
| boss | 88 % / 20.3 | 90 % / 19.6 |

Reading: GLITCH moves nothing beyond noise on the OK deck (only the NOISE wheel and boss phase 1 plan use it; 30 seeds per wheel and build is 90 fights per wheel). Not retuned. The t2 per-wheel after the opening fix: firewall 98, swarm 89, gyro 82, tracer 98, berserk 97, shatter 100.

## C1 + C3 (2026-12-01, page v62-1): every object a build, the cell doctrines act in both modes (master lever `gapC1`: 1; 0 = v61-1)
No retuning. Each doctrine now has one family and two faces (table in `VS1_NEW_TONIGHT.md`, "2026-12-01 C1 + C3"); the netrun faces reuse the opening bonuses an upgraded implant of that build already gives, the raid faces reuse existing raid levers. A doctrine that moves a table by more than 5 points is listed with a halved number as the suggested fix; nothing was iterated.

Method. Fights: OK reference decks (BLOCK / CHAIN / VIRUS), 8 seeds per wheel and build at t2 / t3a / t3b (144 fights per cell), 20 seeds per build at the boss (60 fights), the page's fight search, one sticker on /root through `CELLFX=<id>` (the bench's scenario cell layer). "gapC1 0" for a doctrine = the same sticker at lever 0 (its old effect: GHOST's wedge, SCORCHED EARTH's 2 banked sites at the boss; every other sticker has no fight effect at 0, so its lever 0 row is the no-sticker row). Shield: `bench.js shield` (6 rows x 4 Heats, 10 seeds), the sticker put on /root with `CELLFX` (new in the bench; a raid scenario has no cell layer). Campaign: `bench.js campaign` 20 seeds, the bot takes stickers in its fixed order (no valuation: it takes OPEN SOURCE, GHOST, HARDLINE, ENTRENCH, CELL DISCIPLINE, SCORCHED EARTH in that order from what is offered, so the new faces are valued only by being on the wedge, as the old effects always were).

### Fights (OK deck, won % / health lost; delta = gapC1 1 minus gapC1 0 for the same sticker)
| doctrine | cell | won % gapC1 0 | won % gapC1 1 | delta | health lost 0 | health lost 1 |
|---|---|---|---|---|---|---|
| hardline | t2 | 95 | 96 | +1 | 7.2 | 6.4 |
| hardline | t3a | 84 | 84 | 0 | 14.1 | 13.1 |
| hardline | t3b | 90 | 91 | +1 | 14.1 | 13.1 |
| hardline | boss | 88 | 87 | -1 | 19.7 | 18.6 |
| entrench | t2 | 95 | 96 | +1 | 7.2 | 7.3 |
| entrench | t3a | 84 | 89 | +5 | 14.1 | 13.5 |
| entrench | t3b | 90 | 91 | +1 | 14.1 | 14 |
| entrench | boss | 88 | 88 | 0 | 19.7 | 19.3 |
| ghost | t2 | 99 | 99 | 0 | 6.6 | 6.6 |
| ghost | t3a | 90 | 90 | 0 | 13.5 | 13.5 |
| ghost | t3b | 91 | 91 | 0 | 13.8 | 13.8 |
| ghost | boss | 100 | 100 | 0 | 18 | 18 |
| open_source | t2 | 95 | 95 | 0 | 7.2 | 7.2 |
| open_source | t3a | 84 | 84 | 0 | 14.1 | 14.1 |
| open_source | t3b | 90 | 90 | 0 | 14.1 | 14.1 |
| open_source | boss | 88 | 88 | 0 | 19.7 | 19.7 |
| discipline | t2 | 95 | 95 | 0 | 7.2 | 6.6 |
| discipline | t3a | 84 | 85 | +1 | 14.1 | 13.6 |
| discipline | t3b | 90 | 92 | +2 | 14.1 | 13.5 |
| discipline | boss | 88 | 90 | +2 | 19.7 | 19.5 |
| scorched | t2 | 95 | 100 | +5 | 7.2 | 3.5 |
| scorched | t3a | 84 | 94 | +10 | 14.1 | 11.4 |
| scorched | t3b | 90 | 94 | +4 | 14.1 | 12.3 |
| scorched | boss | 88 | 98 | +10 | 19.8 | 16.3 |
| leak | t2 | 99 | 99 | 0 | 6.6 | 6.6 |
| leak | t3a | 90 | 90 | 0 | 13.5 | 13.5 |
| leak | t3b | 91 | 91 | 0 | 13.8 | 13.8 |
| leak | boss | 100 | 100 | 0 | 18 | 18 |
| none | t2 / t3a / t3b / boss | 95 / 84 / 90 / 88 | (same at gapC1 1: no sticker, no face) | | 7.2 / 14.1 / 14.1 / 19.7 | |

### Shield (site hold %, mean of the 24 cells; the base no-sticker mean is 40.4 at both levers)
| doctrine | held % over the 24 cells (6 rows x Heat 25 / 50 / 75 / 100), gapC1 0 | gapC1 1 | largest cell change |
|---|---|---|---|
| hardline | mean 41.7 | mean 41.7 | 0 () |
| entrench | mean 40.8 | mean 40.8 | 0 () |
| ghost | not run | | |
| open_source | mean 40.4 | mean 42.5 | +20 (alone Heat 50) |
| scorched | mean 40.4 | mean 40.4 | +10 (bots Heat 50) |
| leak | not run | | |

No sticker: gapC1 0 and gapC1 1 give identical hold tables (24 cells).

### Campaign (20 seeds; the two right columns are the face-group ablations)
| metric | gapC1 0 | gapC1 1 | 1, raid faces off (c1Raid 0) | 1, netrun faces off (c1Net 0) |
|---|---|---|---|---|
| won | 11 | 9 | 9 | 9 |
| held25 | 45 | 40 | 45 | 40 |
| held50 | 21 | 21 | 21 | 21 |
| held75 | 21 | 17 | 11 | 17 |
| held100 | 23 | 14 | 23 | 21 |
| hqDamage | 195 | 276 | 243 | 254 |
| taken | 69 | 73 | 74 | 72 |
| opsLost | 30 | 21 | 26 | 28 |
| launches | 247 | 230 | 237 | 230 |
| noLegal | 0 | 0 | 0 | 0 |
| cell.cracks | 174 | 252 | 217 | 232 |
| cell.held | 20 | 17 | 18 | 18 |

Over 5 points: fights: scorched t3a +10; fights: scorched boss +10; campaign: won 11 -> 9 of 20 (-10 points).

Reading.
- Fights: the fights table moves only where a doctrine has a netrun face that touches the fight. HARDLINE (PLATING 1) +0 to +1, CELL DISCIPLINE (SHROUD 1) +0 to +2, ENTRENCH (a TIME BOMB set at the start) +5 at t3a and 0 to +1 elsewhere (health lost down 0.1 to 0.6), GHOST / OPEN SOURCE / LEAK: 0 (their netrun effect is unchanged; the sticker's first wedge is already in the lever 0 column). One doctrine is over the 5-point line: **SCORCHED EARTH (proposal)**, 1 virus on every corp wedge: t2 +5, t3a +10, t3b +4, boss +10 (health lost 3.5 / 11.4 / 12.3 / 16.3 against 7.2 / 14.1 / 14.1 / 19.8). Suggested halved number, not tried: the virus on every second corp wedge (6 of 11), or on the first fight of each netrun only (as GHOST PROTOCOL's wedge). ENTRENCH t3a +5 sits on the line (8 seeds per wheel: one more fight is 0.7 points): the suggested halved number is the bomb at 4 (`bombDmg` 8 is the card's number; the doctrine would need its own).
- Raid (shield, 10 seeds per cell): HARDLINE 41.7 and ENTRENCH 40.8 are identical at both levers (the raid face is the sticker's old effect, kept), against 40.4 with no sticker. OPEN SOURCE (a third Resupply offer) 40.4 -> 42.5, the largest cell +20 (alone, Heat 50: one to two raids of ten). SCORCHED EARTH (exposed units take 10 % more; needs a SHRED + ANY chain) 40.4 -> 40.4, largest cell +10. No doctrine moves the shield mean by more than 5 points. GHOST (Flankers one round later) and LEAK (the Resupply can be rerolled) were not run in the shield rows: both act from raid 2 / round 2 on and only the campaign table can show them.
- Campaign (20 seeds, the bot): won 11 -> 9, HQ damage 195 -> 276 at `gapC1` 1. Not a doctrine effect we can name: with only the netrun faces on (`c1Raid` 0) it is also 9 of 20, and with only the raid faces on (`c1Net` 0) also 9 of 20. A change of two wins in 20 seeds is inside the noise of the table (one standard deviation is about 2.2 wins), and any change that alters a random stream reshuffles which seeds the bot loses; the table cannot say which doctrine moves it. Listed as over the line (more than 5 points) with every doctrine's number halved as the suggested fix; not iterated, as told. To attribute it, run the campaign bench 3 more times at lever 0 with a no-op change (a noise band) before any retune.
- Stickers the bot placed over the 20 seeds (lever 0 / 1): CELL DISCIPLINE 14 / 14, ENTRENCH 16 / 17, GHOST 19 / 20, HARDLINE 18 / 18, OPEN SOURCE 20 / 20, SCORCHED EARTH 8 / 9 (it banked 0 at lever 0, so its lever 0 effect was never live in bot play; at lever 1 it is live in every fight).
- Known limits: the fight cells have 144 fights (60 at the boss), so a cell moves 0.7 points (1.7 at the boss) per fight; the shield bench puts the sticker on /root by hand (no milestone), one raid per row.


Checks (page v62-1). Census (`TAG_CENSUS.md`, regenerated): objects with no build 15 -> 0; cell doctrines in both modes 0 of 7 -> 7 of 7; ORPHAN tag values 23 and UNANSWERED enemy values 6 unchanged (not part of C1 / C3). `replay_golden.js`: 112 files, 23028 steps, 0 mismatches (main, `campaigns_layout`, `campaigns_gap0`, designer logs, scripted fights, the fight and raid goldens: none re-recorded, only the campaign headers gain `gapC1: 0`); the base commit's goldens replay clean with `RC_LEVERS_CL='{gapC1:0}'` (112 files, 0 mismatches). `golden_port` has 5 files with mismatches under its V58e env line, identical on the base page (a stale snapshot, not from this change). Fixtures: `c1_fixture.js` (new), `cell_fixture.js` (pinned `gapC1` 0, the v53 rules), cell and wheel fuzzers 10 x 300 (0 throws, 0 no-legal-move), `tag_check.js`, `tag_reads_check.js`, `sequence_check.json` violations 0, the campaign / armory / roster / sticker / sheetfull / street fixtures green; `route_fixture.js` fails at the same move on the base page (pre-existing).

## C2 (2026-12-01, page v63-1): talents act in both modes (master lever `talentBoth`: 1; 0 = v62-1)
Nothing is retuned: the new numbers are the faces themselves (1 stack of the family opening bonus per talent, SIGNATURE 2; bench 10 percent of the active value). Lever 0 is the v62-1 build exactly (5-seed campaign fingerprint b23dd036 = the base page's).

### Noise band (campaign, lever 0, two different seed sets of 20)
| metric | seeds 1..20 | seeds 21..40 |
|---|---|---|
| won | 9 | 10 |
| held25 / held50 / held75 / held100 | 8 / 4 / 3 / 2 | 8 / 7 / 5 / 4 |
| HQ damage | 276 | 240 |
| sites taken back | 73 | 69 |
| operatives lost | 21 | 16 |
| launches | 230 | 227 |
So a campaign table moves by about +-1 won, +-3 held at one tier and +-40 HQ damage between seed sets with nothing changed.

### Campaign (seeds 1..20; the two right columns are the face-group ablations)
| metric | talentBoth 0 | talentBoth 1 | 1, netrun faces off (c2Net 0) | 1, raid bench face off (c2Raid 0) |
|---|---|---|---|---|
| won | 9 | 9 | 9 | 9 |
| held25 / 50 / 75 / 100 | 8 / 4 / 3 / 2 | 8 / 5 / 4 / 2 | 8 / 4 / 3 / 2 | 8 / 5 / 4 / 2 |
| HQ damage | 276 | 239 | 276 | 239 |
| sites taken back | 73 | 71 | 73 | 71 |
| operatives lost | 21 | 19 | 21 | 19 |
| launches | 230 | 226 | 230 | 226 |
| no-legal | 0 | 0 | 0 | 0 |
Reading: every change is inside the noise band. `c2Net 0` equals lever 0 to the digit and `c2Raid 0` equals lever 1 to the digit: the whole campaign effect is the netrun face of the runner's talents; the raid bench face does not change a bot campaign (`botBenchOne` is 0, so an operative sits out only when the roster is over `activeMax`), so it is covered by `c2_fixture.js` only. Only seeds 1 and 18 differ in their per-seed line (15 -> 14 and 16 -> 13 in the second figure); no seed changed won / lost.

### Fights (OK decks, BLOCK / CHAIN / VIRUS, 20 seeds per wheel; the runner carries no talent in a reference deck)
| cell | talentBoth 0 | talentBoth 1 | 1, runner holds FORT + AP + DMG | FORT | AP | DMG |
|---|---|---|---|---|---|---|
| t2 | 93 % / 8.1 lost | 93 % / 8.1 | 100 % / 2.9 | 94 % / 6.7 | 100 % / 4.1 | 99 % / 6.5 |
| t3a | 86 % / 13.9 | 86 % / 13.9 | 97 % / 9.2 | 87 % / 12.7 | 96 % / 11.1 | 89 % / 13.3 |
| t3b | 88 % / 14.6 | 88 % / 14.6 | 96 % / 10.6 | 89 % / 13.5 | 95 % / 11.9 | 88 % / 14.2 |
| boss | 88 % / 19.7 | 88 % / 19.7 | 100 % / 12.5 | 87 % / 18.6 | 98 % / 16.3 | 88 % / 19.7 |
(t1 is 100 % everywhere.) Lever 1 with no talent on the runner is identical to lever 0 (a reference deck has no talents). The three-talent row is the bench's `TALS=` switch (new: env `TALS=FORT,AP,DMG`, the runner's talents in every fight).
Talents over 5 points: AP (CORRODE MAJOR, a virus on every corp wedge: t2 +7, t3a +10, t3b +7, boss +10) and DMG (SURGE MAJOR, THORNS: t2 +6, t3b 0). Suggested fix (number halved): AP's virus on every second corp wedge (half of 11), and DMG's THORNS 1 stack worth half (one stack for every two DMG / SHOT / QUICK talents). FORT (PLATING) moves 1 to 2 points. Not applied: no retuning in this drop.

### Shield (site hold %, 24 cells)
Identical at lever 0 and lever 1 (every cell): no operative on the bench, no benched talent, and a scenario raid reads no campaign lever. The raid bench face is exercised by `c2_fixture.js` (tenths of a percent = 10 x percent x value / base, and the carry pays whole points).

Checks (page v63-1). Census (`TAG_CENSUS.md`, regenerated): talents in both modes 1 of 48 -> 48 of 48; colorless objects 36 -> 28 (8 talents took a family); ORPHAN and UNANSWERED unchanged. `replay_golden.js`: main 112 files 23028 steps, campaigns_layout 7, campaigns_gap0 7, golden_port 107 files 14811 steps (env line with `talentBoth:0,bossProto:0,gapC1:0`), 0 mismatches each; the v62-1 goldens replay clean with `RC_LEVERS_CL='{talentBoth:0}'`. Fixtures: c2_fixture, c1_fixture, boss1_fixture, charge_fixture, tag_check, tag_reads_check exit 0; cell_fuzz 10 x 300 clean, wheel_fuzz 10 x 300 clean; `sequence_check.json` violations 0. No fight or raid golden changed (the campaign sets are pinned `talentBoth: 0`).

## C4 (2026-12-01, page v64-1): implants with a raid half (master lever `implantRaid`: 1; 0 = v63-1)
Bench files: D:/rc_tmp/c4/bench (`shield_ir0/1`, `fights_ir0/1`, `campaign_ir0/1/1p0`). No retuning; numbers as built (imxPct 15, c4PriceAdd 4, c4Val 1).

**T4 (bot campaigns, seeds 2-8, then 1; implants gained):** at lever 0, 26.9 implants per campaign (seed 1: 43), 2.5 per netrun (seeds ran 2.3 to 3.3), 6.3 per operative lifetime mean (lost campaigns about 5, won ones 7 to 10.7): inside 6-10 for the campaigns that matter and at the top of 1-3 per netrun, so offer counts are NOT changed. Price rank: implants cost 9-30 (mean 16); the dearest other buys are a rare card 18, a depot / vault 18, a slot 30 (+15 a step), an upgrade 14: the implant is the dearest item class by its top end but not on average. Proposal applied behind `c4Price`: +4 credits on an implant with a raid half (14-30 after), by value. After: see the T4 line below the tables.

**shield** (20 seeds x 5 lines per cell, `SHIMP=line` carries one raid-half implant per operative by role line; REDIRECT has none), site hold % lever 0 -> 1, Heat 25 / 50 / 75 / 100: assets 55/10/10/0 -> same; alone 80/35/20/10 -> 85/35/20/10; bots 70/40/15/15 -> 75/40/15/15; mix3 95/70/30/35 -> 95/65/35/35; two3 100/55/40/35 -> 100/60/40/40; one3 95/65/40/35 -> 95/60/40/35. Largest move 5 points (one raid of 20): inside the noise; no implant is listed for halving.
**fights** (OK deck, t2 / t3a / t3b / boss, 10 seeds per wheel): lever 0 and lever 1 tables identical (the netrun effect of every implant is untouched; nothing in a fight reads `implantRaid`).
**campaign** (20 seeds): lever 0: won 9, HQ damage 239, sites taken back 71, operatives lost 19, no-legal-move 0. Lever 1: won 10, HQ damage 231, sites taken back 63, operatives lost 20, no-legal-move 0. `c4Price` 0: identical to lever 1 (the bot's buys do not change at +4). Inside the noise band (+-1 won, +-40 HQ damage): no change.
T4 after (lever 1, seeds 2-8): 25.4 implants per campaign, 2.6 per netrun, 5.7 per operative lifetime mean (before 26.9 / 2.5 / 6.3): the bot's +1 valuation of a raid-half implant does not move the counts. Implant valuation path: `TKB.IVAL` did not see the raid half; it now adds `c4Val` (1) for an implant that has one, in the reward pick. In the raid the bots read the half through the effect list their power estimate already reads.

## C5 (2026-12-01, page v65-1): damage types, shields and the four behavior units (master levers `dmgTypeRule`, `shieldRule`, `behaviorRule`: 1; all three 0 = v64-1)
Bench files: D:/rc_tmp/c5/bench (`shield_000 / 111 / 100 / 010 / 001 / 111h`, `shield_aloneA / Z / K / N`, `campaign_000 / 111 / 100 / 001 / 111h`, `fights_111`, `fights_base`). No retuning: numbers as built (dtStrongPct 150, dtWeakPct 50, shEnergyMul 2, stealthR 3, shA 5, HPA 10, ...). The levers are written as three digits, `dmgTypeRule shieldRule behaviorRule`. 20 seeds per shield cell is 5 points a raid: a move of 10 is two raids.

**shield** (20 seeds x 5 lines per cell, site hold %, Heat 25 / 50 / 75 / 100):

| defense | 000 (= v64-1) | 100 types only | 010 shield only | 001 units only | 111 all | 111, dtStrongPct 125 |
|---|---|---|---|---|---|---|
| assets | 55 / 10 / 10 / 0 | 55 / 10 / 10 / 0 | 55 / 10 / 10 / 0 | 55 / 15 / 10 / 0 | 55 / 15 / 10 / 0 | 55 / 15 / 10 / 0 |
| alone | 80 / 35 / 20 / 10 | 80 / 40 / 20 / 10 | 80 / 35 / 20 / 10 | 80 / 50 / 20 / 15 | 80 / 55 / 20 / 15 | 80 / 50 / 20 / 15 |
| bots | 70 / 40 / 15 / 15 | 70 / 50 / 15 / 10 | 70 / 40 / 15 / 15 | 70 / 35 / 20 / 15 | 70 / 45 / 20 / 15 | 70 / 40 / 20 / 15 |
| mix3 | 95 / 70 / 30 / 35 | 95 / 75 / 30 / 35 | 95 / 70 / 30 / 35 | 95 / 75 / 35 / 40 | 95 / 80 / 35 / 40 | 95 / 75 / 35 / 40 |
| two3 | 100 / 55 / 40 / 35 | 100 / 55 / 40 / 40 | 100 / 55 / 40 / 35 | 100 / 60 / 40 / 40 | 100 / 60 / 40 / 40 | 100 / 60 / 40 / 40 |
| one3 | 95 / 65 / 40 / 35 | 95 / 70 / 40 / 35 | 95 / 65 / 40 / 35 | 95 / 80 / 40 / 45 | 95 / 80 / 40 / 45 | 95 / 75 / 40 / 45 |

Reading it: `shieldRule` alone moves nothing (no shield unit enters a wave without `behaviorRule`, and no existing unit has a pool): identical to the digit. `dmgTypeRule` alone moves Heat 50 by 5 to 10 (bots +10, the rest 5): the one real effect on today's weapons is KINETIC strong vs unarmored INFANTRY (Troopers, Flankers, Snipers) at +50 percent, rounded down (a 1-damage hit stays 1; a 2 becomes 3; a 4 becomes 6) and ENERGY / AP unchanged (they already ignored armor). `behaviorRule` alone moves Heat 50 most (alone 35 -> 50, one3 65 -> 80), by 5 to 10 at Heat 75 / 100 (one3 Heat 100 35 -> 45) and nothing at Heat 25 (no new unit in the Heat 25 sets).
**Cells that move by more than 10 points at 1 / 1 / 1** (lever 0 -> 1): alone Heat 50 35 -> 55, one3 Heat 50 65 -> 80. Cause by lever: the Heat 50 site sets 0 and 1 (A in place of H: shield 5 + hp 10 = 15 against hp 18 and armor 1; N in place of D: a pack of 3 x 3 hp = 9 against hp 5, but on the ground, so a barricade and a mine take it). The Aegis Walker is SOFTER than the Heavy it replaces (one for one by count, not by hp), and the Scrap Swarm is on the ground where a barricade, a mine or a splash takes a whole pack: the fix for these two cells is to raise the units, not to halve them (suggested: HPA 10 -> 18; HPN 3 -> 5; not applied). The halved TYPE number (dtStrongPct 125) is the 111h column: it takes the two cells to 50 and 75 (5 points each) and the campaign back part of the way (below).
**Units alone** (`ALONE=<id>`, 10 seeds x 5 lines per cell, share of the unit's bodies killed, Heat 25 / 50 / 75 / 100; in brackets raids in which at least one body was killed, of 10; N counts bodies against wave entries, divide by 3):
A: assets 10 (10) / 3 (4) / 1 (5) / 0 (3); alone 45 / 25 / 5 / 3 (10, 10, 6, 5 raids); bots 62 / 37 / 4 / 2; mix3 72 / 47 / 14 / 10; two3 70 / 51 / 10 / 8; one3 71 / 54 / 7 / 8.
Z: assets 3 (4) / 0 (0) / 0 (0) / 0 (0); alone 75 / 57 / 12 / 7 (10, 10, 8, 7); bots 84 / 61 / 11 / 6; mix3 94 / 70 / 29 / 17; two3 93 / 76 / 28 / 19; one3 91 / 75 / 18 / 14.
K: assets 1 (1) / 0 (1) / 0 (0) / 0 (0); alone 16 (8) / 9 (4) / 2 (4) / 3 (4); bots 33 / 13 / 1 / 1; mix3 36 / 25 / 6 / 8; two3 43 / 27 / 9 / 9; one3 45 / 23 / 7 / 8.
N (bodies divided by 3): every row kills bodies at every Heat (7 to 10 raids of 10 with a kill); alone 63 / 55 / 17 / 13, mix3 87 / 76 / 31 / 21, one3 90 / 75 / 26 / 18.
**Defense rows that cannot kill a new unit at all (0 raids of 10 with a kill):** the assets-only row (no operative at the site: a turret emplacement fires, it does not reveal) against Z at Heat 50, 75 and 100 and against K at Heat 75 and 100. Every row with an operative kills every unit at every Heat in at least 3 of 10 raids (the five role lines are pooled inside a row, so a single line is not isolated). Suggested fix, not applied: a TURRET emplacement reveals a STEALTH unit within `stealthR` (it is an "observer" the way an operative is).
**fights** (OK decks, 20 seeds per wheel): `fights_111` equals `fights_base` (the v64-1 page, same seeds) on all 65 metrics. The pipeline of a netrun never reads a raid lever.
**campaign** (20 seeds, bot, noise band about +-1 won, +-40 HQ damage):

| levers | won | HQ damage | sites taken back | operatives lost | held 25 / 50 / 75 / 100 (routed) | raids that reached HQ |
|---|---|---|---|---|---|---|
| 000 (= v64-1: 10 / 231, the same as the C4 table) | 10 | 231 | 63 | 20 | 9/20, 6/19, 5/18, 5/13 | 14 of 70 |
| 100 types only | 13 | 171 | 60 | 18 | 11/20, 5/19, 5/18, 6/14 | 12 of 71 |
| 001 units only | 11 | 193 | 60 | 20 | 9/20, 8/19, 3/17, 5/13 | 14 of 69 |
| 111 all | 14 | 120 | 51 | 19 | 11/20, 7/19, 4/17, 8/13 | 10 of 69 |
| 111, dtStrongPct 125 | 13 | 158 | 56 | 22 | 9/20, 8/19, 3/17, 6/13 | 13 of 69 |

0 no-legal-move states in every run. The three levers together are outside the noise band (+4 won, -111 HQ damage): the type step (+3 won, -60 HQ damage alone) is the main mover, the units alone are inside it. With the halved number (dtStrongPct 125) the campaign is +3 won / -73 HQ damage: still outside the band on HQ damage. Reported, not tuned. If the designer wants the old balance back with the types on, the suggested numbers are `dtStrongPct` 125 (halved) and the unit numbers above.

**Bots:** the raid placement bot scores every placement with the exact forecast (`score(ev)` of `AM.forecast`), so it reads strong / weak types through the same estimate it always used: the type step, the shield pool, hidden units and packs are inside the forecast and nothing in the bot changed. The campaign bot and the shop value nothing new.
