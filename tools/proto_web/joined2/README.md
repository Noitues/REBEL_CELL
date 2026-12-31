# The joined campaign (J2.13)

A campaign map you choose netruns on freely, Heat that draws raids, and the corp HQ at the end. A netrun is a street of Campaign B with the four-wedge fight on every fighting step; a raid is Slow Burn 13. Whole, error free and **balanced by its bots** (J2.13, chapter Balance): the crew plan wins 24 of 100, the mixed plan wins 12 of 60, the star plan wins 3 of 40. No person has played these numbers yet.

Open `index.html` (no server needed). `?seed=3` starts campaign 3, `&jump=raid2` starts after two raids, `&jump=last` with the corp HQ open.

## How it runs

1. An upgrade for the raids, then your HQ.
2. **The map:** every district beside your ground is a netrun. Tier 1 is open from the start, tier 2 after 2 won of tier 1, tier 3 and the corp HQ after 3 won of tier 2. The map names what each one pays, its Heat, and the raid it draws, with their way.
3. **Won:** the ground, a level to give, cards and implants for who ran, credits for the cell. Tier 2 and 3 also pay a raid upgrade (one of three), tier 3 also takes one ability from the boss of the corp HQ for good. **Lost:** who ran is gone with level, deck and implants. The winner stays at the site until the next raid is over.
4. **Heat** rises by 7, 8 or 10 a netrun, won or lost, 12 for a site you had and lost. The netrun that takes it over 25, 50, 75 or 100 draws that raid; past 100 every netrun draws one. Before the raid you stop once at your HQ.
5. **A level** is a choice of three (two at level 5). Level 2: a talent that changes the signature card of the class and its traps. Levels 3 to 5: a major from the class's list of four and two minors. In a raid a talent or a major changes the traps of its kind on the ground its owner is posted at and in the DMZ beside it.
6. **/root** has five wedges. Five firsts bring a sticker each (one of three). Every fifth of its health the HQ loses cracks a wedge; its sticker does nothing until the HQ is healed.
7. **Between raids** credits repair the HQ (+5%) and hire people, dearer each time. At the stop before a raid they also buy roadblocks and traps for that raid.
8. **The corp HQ** holds one of five bosses. The seed draws it, the map names it and its five abilities from the first day. Win it and the campaign is won. Lost: who ran is lost, and a raid comes at the present Heat. No limit on tries, but a raid after each, whatever you hold.
9. Lost: the HQ is gone, or nobody is left.

## What J2.13 changed: the corp acts from turn 1, credits buy pieces for a raid, HAGGLER earns credits

The brief is `docs/design/raid_breach/BRIEF_JOINED2_J213.md`. Saves of older builds are refused with the reason.

### A. The corp acts from turn 1

Until now every corp wedge was jammed in turn 1. Now every corp wedge acts from the first SEND IT on, in every fight, and the forecast shows it before the first card. `CORP_WAITS` in `growth.js` is 0; 1 brings the old rule back, and the recorded fights of J2.12 then replay to the bit (part `first` of `check.js`).

| rule that began in turn 2 | now | why |
| --- | --- | --- |
| WAITING ROOM: its sleepers | unchanged, the first wakes in turn 3 | its own rule (ruling of 2026-12-30) |
| RAPID RESPONSE: its first claim | from turn 1, was turn 2 | it waited only because nothing of the corp acted before |
| NIGHT SHIFT rests in odd turns, IRON LUNG is at half strength in odd turns | unchanged, so turn 1 is their quiet one | their own rhythm |
| the empty first line of every script | unchanged: in turn 1 the corp acts plain, its buffs come from turn 2 on | it is a script, not a pause; filling it in would be a new rule for every enemy |
| AUTOCLAVE outlines in turn 1 and seals from turn 2; TRIAGE, THE BLOOM, INFORMED CONSENT, HELIX | unchanged; their plain wedges now act in turn 1 | boss rules are not in this step |
| ENRAGE and the price of long boss fights | the same turns as before | they count turns, not actions of the corp |

What leaned on the old quiet turn, all of it left as it is (no card and no implant of the player's was changed):

- **Far stronger:** IRON HIDE and RIG (block at the start was gone before anybody hit it), and in turn 1 every DEFEND, COUNTER, THORNS, REFLECT and every JAM, on cards and from a HACKER who helps.
- **Weaker in turn 1:** what hits a jammed wedge harder or makes use of JAM that is already there (SHORT CIRCUIT, DEAD AIR, OVERRIDE), because nobody starts jammed. OVERDRAW, POWER cards and cards that only pay later cost more now: whoever plays them in turn 1 has less block that turn.
- **Dead:** none.

### B. Extra pieces for the raid at hand

At the stop at your HQ before a raid credits buy roadblocks and traps for that raid, traps of any kind, whether or not somebody in the crew brings it. They come on top of what the crew brings, are laid by the same rules (held back, planning limits, never sealing the map, the talents of whoever is posted where they lie), are used after your own, and are gone when the raid ends, also those that never went up. Each purchase makes the next one of its sort dearer for the rest of the campaign. Until the raid starts a purchase can be taken back for what it cost. BLACK BUDGET counts. A raid that comes at once (PULL OUT over a line) has no stop, so nothing can be bought for it.

### C. HAGGLER

- **In a fight** REFLECT returns nothing and heals nothing. One credit for each damage that its block stops, at most 8 a fight: on ATTACK the wedge's own block (which still goes into the hit, as with the plain card), on DEFEND the block of the wedges it guards, on HEAL the block of the wedges it heals (health not needed becomes block, as with the plain card), on STATUS its own block, and each status thrown at it pays one too. The wedge shows `PAY 2◈` when this turn will pay, the panel says how much of the 8 has been paid and what this turn adds. The credits lie with the others of the street: safe at a SERVER RACK or the end, lost with the netrun.
- **In a raid** every trap that springs in this person's area pays 4 credits, shown at the trap and in the summary, paid when the raid is over. Their FIXER makes no trap ready, and no longer turns one into another kind.
- **A MAINFRAME** offers them two more cards and one more implant (`HAGGLE_SHOP`), said where the talent is chosen.

### D. Texts and small bugs

TRIAGE says that block keeps patients out. THE BLOOM says on how many wedges its health lies, NEEDS is gone from a wedge that is no longer yours, and its legend says that VIRUS and hits come off first. AUTOCLAVE says that wedges are sealed for as many turns as they show. EXECUTIONER speaks of a GUNNER, not of a family. A second BLAST says that it does nothing more (that was in since J2.12). The buttons under the wheel shrink instead of running over the panels, the offer of INFORMED CONSENT comes in two lines. A held trap: "only those you did not lay then can go up now". A JAM says that its corner opens when its own time is up, even if somebody is held longer. FALSE ORDERS says that a truck goes half as far. KILL SWITCH takes "the unit that would reach you first". A truck that smashes a gate or a roadblock shows its countdown whoever else stands there. Rank II of the family upgrades gives numbers. HARD explains itself under the cursor at your HQ. A group comes "in 10 steps or sooner". The first step of a tier 2 or 3 street offers no fight twice (240 streets in the test). Node API: an upgrade without a name is refused, raid cards are listed with name and id and taken by either, and whoever has helped in this fight is no longer "ready".

### E. A alone: the corp acts from turn 1, every number as in J2.12

| what | crew, 12501-12540 | mixed, 12601-12624 | star, 12701-12716 |
| --- | --- | --- | --- |
| **won** | **7 of 40 (18%)** | **7 of 24 (29%)** | **0 of 16 (0%)** |
| netruns won, tier 1 | 129 of 131 (98%) | 76 of 77 (99%) | 38 of 40 (95%) |
| netruns won, tier 2 | 117 of 169 (69%) | 71 of 111 (64%) | 43 of 43 (100%) |
| netruns won, tier 3 | 73 of 147 (50%) | 46 of 91 (51%) | 10 of 10 (100%) |
| came to the corp HQ | 9 of 40 (23%) | 13 of 24 (54%) | 2 of 16 (13%) |
| tries there won | 7 of 9 (78%) | 7 of 15 (47%) | 0 of 2 (0%) |
| how campaigns end | the HQ is gone in a raid 29, won 7, nobody left after raid 3, nobody left after netrun 1 | the HQ is gone in a raid 16, won 7, nobody left after netrun 1 | the HQ is gone in a raid 16 |
| a raid cost the HQ, by raid | 1% / 19% / 43% / 74% | 1% / 21% / 41% / 69% | 1% / 23% / 44% / 78% |
| credits | 498.8 earned, 305.3 spent at the HQ and 129.8 on the street (4.5 repairs, 2.9 recruits), 56.0 never spent | 529.8 earned, 331.8 spent at the HQ and 128.0 on the street (4.9 repairs, 3.1 recruits), 58.9 never spent | 331.8 earned, 234.2 spent at the HQ and 69.1 on the street (5.5 repairs, 1.7 recruits), 28.5 never spent |
| bought for a raid | - | - | - |
| fights | 68.1 (5.8 a netrun, 4.3 turns a fight) a campaign; 87% won without losing health | 72.3 (5.6 a netrun, 4.4 turns a fight) a campaign; 88% won without losing health | 40.0 (6.6 a netrun, 3.2 turns a fight) a campaign; 93% won without losing health |

Against J2.12 (31%, 25%, 13%): the crew plan loses the most, nearly all of it on the street (tier 2 from 73% to 69%, tier 3 from 55% to 50%, and fewer reach the corp HQ). The raids cost about the same, the third a little more. The classes moved together in campaigns: GUNNER (70%), SAPPER (72%), HACKER (74%), FIXER (61%).

### How long fights are

The strong bot on streets as campaigns had come to them. "Decided from turn" is the first turn from which three more plays with other draws and wheel turns all end as the fight did. J2.12 and A alone play the same streets; the third table is from campaigns with the final numbers.

J2.12:

| tier | fights | turns: median (middle half, longest) | decided from turn: median (middle half) | decided by turn 3 | won | won ones that cost health | health lost in a won one |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 64 | 3 (2 to 3, 6) | 1 (1 to 1) | 100% | 100% | 3% | 0.3 |
| 2 | 70 | 5 (4 to 6, 12) | 1 (1 to 1) | 100% | 100% | 11% | 0.7 |
| 3 | 70 | 4 (3 to 5, 7) | 1 (1 to 1) | 93% | 91% | 19% | 1.9 |
| corp HQ street | 53 | 4 (2 to 5, 9) | 1 (1 to 1) | 100% | 94% | 14% | 1.0 |
| boss | 7 | 7 (7 to 10, 14) | 1 (1 to 7) | 57% | 43% | 33% | 8.7 |

A alone:

| tier | fights | turns: median (middle half, longest) | decided from turn: median (middle half) | decided by turn 3 | won | won ones that cost health | health lost in a won one |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 64 | 3 (2 to 3, 7) | 1 (1 to 1) | 100% | 100% | 8% | 0.5 |
| 2 | 63 | 4 (4 to 6, 14) | 1 (1 to 1) | 98% | 100% | 14% | 0.9 |
| 3 | 62 | 4 (3 to 5, 10) | 1 (1 to 1) | 94% | 85% | 11% | 1.4 |
| corp HQ street | 62 | 4 (2 to 5, 9) | 1 (1 to 1) | 100% | 95% | 10% | 0.8 |
| boss | 9 | 7 (6 to 8, 12) | 1 (1 to 1) | 78% | 44% | 50% | 7.5 |

J2.13, final numbers:

| tier | fights | turns: median (middle half, longest) | decided from turn: median (middle half) | decided by turn 3 | won | won ones that cost health | health lost in a won one |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 60 | 4 (3 to 5, 8) | 1 (1 to 1) | 100% | 100% | 7% | 0.4 |
| 2 | 63 | 4 (3 to 6, 11) | 1 (1 to 1) | 92% | 94% | 10% | 1.2 |
| 3 | 63 | 3 (2 to 4, 9) | 1 (1 to 1) | 98% | 90% | 11% | 0.9 |
| corp HQ street | 58 | 3 (2 to 4, 5) | 1 (1 to 1) | 100% | 93% | 17% | 1.4 |
| boss | 8 | 7 (6 to 8, 35) | 6 (1 to 7) | 50% | 38% | 67% | 7.7 |

**Most fights are decided from turn 1 on, before and after.** What decides them is the deck and the health somebody comes with, not the turns: on the same board another order of the cards gives the same end. Acting from turn 1 made fights neither longer nor shorter and cost a little more health; with the final numbers (less health, more damage) a fight takes 3.5 turns instead of 4.3. Only bosses are open for longer.

### Balance (J2.13)

Strong netrun bot, quick raid bot (`--tries 1`), seeds used for nothing before.

| what | crew, 16001-16100 | mixed, 13201-13260 | star, 13401-13440 |
| --- | --- | --- | --- |
| **won** | **24 of 100 (24%)** | **12 of 60 (20%)** | **3 of 40 (8%)** |
| netruns won, tier 1 | 309 of 311 (99%) | 185 of 189 (98%) | 102 of 102 (100%) |
| netruns won, tier 2 | 305 of 378 (81%) | 180 of 223 (81%) | 96 of 96 (100%) |
| netruns won, tier 3 | 244 of 456 (54%) | 150 of 262 (57%) | 5 of 5 (100%) |
| came to the corp HQ | 30 of 100 (30%) | 22 of 60 (37%) | 5 of 40 (13%) |
| tries there won | 24 of 31 (77%) | 12 of 23 (52%) | 3 of 5 (60%) |
| how campaigns end | the HQ is gone in a raid 66, won 24, nobody left after netrun 6, nobody left after raid 4 | the HQ is gone in a raid 43, won 12, nobody left after raid 3, nobody left after corp HQ 1, nobody left after netrun 1 | the HQ is gone in a raid 36, won 3, nobody left after corp HQ 1 |
| a raid cost the HQ, by raid | 1% / 19% / 39% / 74% | 2% / 20% / 41% / 76% | 1% / 21% / 40% / 70% |
| credits | 547.7 earned, 307.4 spent at the HQ and 195.4 on the street (3.8 repairs, 2.3 recruits), 39.6 never spent | 540.6 earned, 309.0 spent at the HQ and 190.6 on the street (4.0 repairs, 2.2 recruits), 37.1 never spent | 309.7 earned, 172.4 spent at the HQ and 106.8 on the street (3.8 repairs, 1.4 recruits), 29.9 never spent |
| bought for a raid | 2.8 roadblocks and 2.2 traps a campaign (DARK 222); something in 169 of 390 raids | 2.9 roadblocks and 2.1 traps a campaign (DARK 128); something in 110 of 240 raids | 0.6 roadblocks and 0.4 traps a campaign (DARK 16); something in 15 of 169 raids |
| fights | 71.5 (5.8 a netrun, 3.5 turns a fight) a campaign; 89% won without losing health | 70.8 (5.9 a netrun, 3.5 turns a fight) a campaign; 89% won without losing health | 36.8 (6.7 a netrun, 2.6 turns a fight) a campaign; 95% won without losing health |

| who runs (crew and mixed) | tier 1 | tier 2 | tier 3 | corp HQ | all |
| --- | --- | --- | --- | --- | --- |
| **GUNNER** | 133 of 135 (99%) | 60 of 110 (55%) | 22 of 118 (19%) | 1 of 3 (33%) | 216 of 366 (59%) |
| **SAPPER** | 148 of 149 (99%) | 139 of 155 (90%) | 158 of 227 (70%) | 5 of 9 (56%) | 450 of 540 (83%) |
| **HACKER** | 217 of 219 (99%) | 238 of 261 (91%) | 207 of 318 (65%) | 30 of 41 (73%) | 692 of 839 (82%) |
| **FIXER** | 71 of 72 (99%) | 48 of 75 (64%) | 7 of 55 (13%) | 0 of 1 (0%) | 126 of 203 (62%) |
| GUNNER, DEADSHOT | 9 of 9 (100%) | 17 of 21 (81%) | 10 of 42 (24%) | 1 of 2 (50%) | 37 of 74 (50%) |
| GUNNER, RANGE FINDER | 5 of 5 (100%) | 18 of 21 (86%) | 4 of 36 (11%) | 0 of 0 | 27 of 62 (44%) |
| GUNNER, VETERAN HANDS | 8 of 8 (100%) | 20 of 24 (83%) | 8 of 38 (21%) | 0 of 1 (0%) | 36 of 71 (51%) |
| SAPPER, CLOSE QUARTERS | 6 of 6 (100%) | 33 of 33 (100%) | 49 of 66 (74%) | 3 of 3 (100%) | 91 of 108 (84%) |
| SAPPER, SHRAPNEL | 11 of 11 (100%) | 29 of 29 (100%) | 48 of 68 (71%) | 1 of 2 (50%) | 89 of 110 (81%) |
| SAPPER, WRECKER | 13 of 13 (100%) | 43 of 43 (100%) | 61 of 91 (67%) | 1 of 4 (25%) | 118 of 151 (78%) |
| HACKER, STATIC BURST | 7 of 7 (100%) | 78 of 79 (99%) | 84 of 117 (72%) | 18 of 20 (90%) | 187 of 223 (84%) |
| HACKER, SWARM TACTICS | 6 of 6 (100%) | 69 of 70 (99%) | 37 of 90 (41%) | 5 of 11 (45%) | 117 of 177 (66%) |
| HACKER, GHOST | 11 of 11 (100%) | 68 of 69 (99%) | 86 of 108 (80%) | 7 of 10 (70%) | 172 of 198 (87%) |
| FIXER, FOREMAN | 4 of 4 (100%) | 10 of 10 (100%) | 4 of 19 (21%) | 0 of 1 (0%) | 18 of 34 (53%) |
| FIXER, OVERSEER | 9 of 9 (100%) | 6 of 6 (100%) | 1 of 13 (8%) | 0 of 0 | 16 of 28 (57%) |
| FIXER, HAGGLER | 4 of 4 (100%) | 16 of 17 (94%) | 2 of 21 (10%) | 0 of 0 | 22 of 42 (52%) |

| by level (crew and mixed) | GUNNER | SAPPER | HACKER | FIXER |
| --- | --- | --- | --- | --- |
| tier 2, level 1 | 5 of 44 (11%) | 34 of 50 (68%) | 23 of 43 (53%) | 16 of 42 (38%) |
| tier 2, level 2 | 46 of 57 (81%) | 90 of 90 (100%) | 177 of 180 (98%) | 29 of 29 (100%) |
| tier 2, level 3 and more | 9 of 9 (100%) | 15 of 15 (100%) | 38 of 38 (100%) | 3 of 4 (75%) |
| tier 3, level 1 | 0 of 2 (0%) | 0 of 2 (0%) | 0 of 3 (0%) | 0 of 2 (0%) |
| tier 3, level 2 | 2 of 61 (3%) | 58 of 96 (60%) | 37 of 78 (47%) | 4 of 33 (12%) |
| tier 3, level 3 and more | 20 of 55 (36%) | 100 of 129 (78%) | 170 of 237 (72%) | 3 of 20 (15%) |

Bosses beaten, of the tries that reached them, all three plans: autoclave 8/15, bloom 6/6, helix 8/12, informed 9/12, triage 8/10.

**How these seeds came about.** Three sets of numbers were played on fresh seeds. The final one won 22 of the first 85 crew campaigns on 13001 on (26%), and was chosen on that result; the crew column above is therefore a new run on seeds 16001 on. The other two: tier 3 with 22 more health and 1 more damage won 31 of 100 (seeds 14001 on) but no FIXER won a tier 3 netrun (0 of 31); tier 3 with 8 and 3 won 17 of 50 (15001 on), too many.

**Against the targets.** Met: crew and mixed 20 to 30%, tier 3 lost about half the time or a little less. Missed: the star plan is under the 17% wanted; the classes are 24 points apart, not 12; the talents of GUNNER and of FIXER are close together, those of HACKER 21 points apart (SWARM TACTICS behind).

### What a HAGGLER has after three netruns

The same 23 or 24 people, streets and seeds with each talent (tiers 1, 2 and 2), then six tier 3 enemies one by one (`bal_haggle.js`).

| talent | three netruns won | earned a won netrun, of it from REFLECT | spent on the way | cards, implants after three | tier 3 fights won with the starter deck, health lost | the same after three netruns |
| --- | --- | --- | --- | --- | --- | --- |
| OVERSEER | 21 of 23 | 56.1, 0.0 | 14.0 | 19.8, 11.6 | 1%, 14.9 | 94%, 2.2 |
| FOREMAN | 21 of 24 | 55.8, 0.0 | 14.9 | 19.7, 11.5 | 20%, 13.0 | 98%, 1.8 |
| HAGGLER | 16 of 23 | 64.5, 8.6 | 15.3 | 20.4, 11.9 | 0%, 15.0 | 86%, 3.6 |

Cards, implants and the last column: the 14 seeds on which every one of them won all three.

In a single fight with the starter deck HAGGLER is the weakest or level with the weakest, and wins fewer first netruns of tier 2; whoever comes through three netruns has about the same deck and wins a little less often.

### What a bought piece is worth

31 raids taken from campaigns of A (10 or 11 of each kind from the second on), played again with the pieces added. "First price" and the last column are at the first prices tried (12 +6, 25 +12); the prices now are 8 +4 and 20 +10.

| bought | first price | raid 1 | raid 2 | raid 3 | raid 4 | all: evidence | all: HQ % saved | HQ % for 10 credits |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 roadblock | 8 | 0.0 | -1.2 | 4.5 | -0.2 | 1.5 | 1.0 (± 1.3) | 1.3 |
| 3 roadblocks | 36 | 0.0 | -2.5 | 6.5 | -0.6 | -0.8 | 1.1 (± 2.0) | 0.3 |
| JAM | 20 | 0.0 | -2.7 | 9.6 | -0.2 | 6.6 | 2.2 (± 2.2) | 1.1 |
| FOAM | 20 | 0.0 | -0.5 | 8.3 | -3.0 | 6.1 | 1.6 (± 2.7) | 0.8 |
| CAR FIRE | 20 | 0.0 | -2.1 | 6.7 | 4.3 | 5.8 | 3.0 (± 2.4) | 1.5 |
| BLACKOUT | 20 | 0.0 | -0.5 | 9.5 | 2.8 | 10.5 | 4.0 (± 2.6) | 2.0 |
| FALSE ORDERS | 20 | 0.0 | -1.9 | 2.1 | 2.5 | 4.2 | 0.9 (± 1.9) | 0.4 |
| 3 roadblocks, 2 traps | 86 | 0.0 | -0.1 | 8.2 | 1.5 | 7.4 | 3.2 (± 1.9) | 0.4 |

Raids: 0, 11, 11, 11; without anything they cost 0%, 17%, 51%, 75%. A repair gives 5% for 15 credits, 6 more each time: 3.3, 2.4, 1.9, 1.5, 1.3, 1.1% for 10 credits.

At the first raid nothing is worth buying; at the third a trap other than FALSE ORDERS saves about as much for a credit as the first repair and more than the later ones; at the last the map is mostly lost either way and the error is as large as the effect. So neither is right every time. The bot weighs both by these numbers: its purchases are in the table of campaigns.

### Numbers that changed

| lever | J2.12 | J2.13 | why |
| --- | --- | --- | --- |
| `CORP_WAITS` | (1) | 0 | part A |
| `STREET` 2: health | 8 | 5 | with the corp acting in turn 1 GUNNER and FIXER lost most tries there; SAPPER and HACKER of level 2 win nearly all of them either way |
| `STREET` 3: health, damage | 16, 1 | 8, 4 | more damage is what still costs SAPPER and HACKER something, more health is what costs FIXER most |
| `STREET` 4: health, damage | 19, 1 | 11, 4 | the same for the street at the corp HQ |
| `FOE`, bosses, health in % | autoclave 210, bloom 600, triage 18, informed 420, helix 330 | 240, 700, 22, 540, 330 | whoever reached a boss won 57 of 66 tries in the tuning runs; HELIX stays |
| `WAVE.EVIDENCE` | 16, 62, 68, 56 | 16, 62, 64, 50 | for the star plan |
| `BUY` | | wall 8 +4, at most 3; trap 20 +10, at most 2 | part B |
| `LINE.HAGGLE`, `PERKS.HAGGLE`, `HAGGLE_SHOP` | heals 4 (5) | 4 credits a trap; 1 credit a damage, at most 8 a fight; 2 cards, 1 implant | part C |
| `worth.json` | | measured again, half of the old number kept | part A changes what cards are worth |

### Design calls (J2.13)

1. **The class gap stays, and it is the open question.** SAPPER and HACKER win far more netruns than GUNNER and FIXER. With the corp acting from turn 1 it matters whether you can stop a wedge or break it at once, and those two can. Ten sets of street numbers were tried. More health for the corp costs FIXER most, more damage costs GUNNER most, and neither costs SAPPER or HACKER much. So it cannot be repaired with enemy numbers alone; it needs something on the cards or talents of GUNNER and FIXER, which this step was not to touch.
2. **FOREMAN and OVERSEER kept their numbers.** FOREMAN 4 for 3 and OVERSEER 3 for 2 were tried in 40 runs of four netruns: 7 of 60 came through all four before and after. A FIXER starts with one REFLECT among ten cards, so the number on it hardly matters.
3. **HAGGLER pays 1 credit for each damage, up to 8 a fight,** not 1 for 3 up to 6: with that REFLECT paid 1.5 credits a netrun, because one card stops two or three damage a turn. A limit of 12 paid hardly more than 8.
4. **The bigger MAINFRAME for a HAGGLER stays.** 24 people each: with it 14 won three netruns in a row, without it 12; they spend about 2 credits more a netrun and have one implant more. A small help. Most of what they earn goes home, since a street has one or two places to spend it.
5. **OVERPENETRATION kept its number.** It is still by far the best major (a third more fights won), but its number is 1, so less would be nothing, and it belongs to the weakest class.
6. **What the bot buys before a raid** is measured in raids that campaigns had come to: BLACKOUT first, now and then roadblocks. In those raids FALSE ORDERS and CAR FIRE did nearly as well or worse within the error; a person who sees the map can choose better. At first prices one BLACKOUT saves about as much HQ health for a credit as a repair, nothing at the first raid, more at the third.
7. **Prices for pieces are lower than the brief's start** (roadblock 12 +6 and trap 25 +12): at those a roadblock was never worth it against a repair.
8. **HELIX is the hardest boss from turn 1 on** when none of its abilities is off: it wins or loses within three or four turns. Its rule was left alone and its health was not raised with the others'.
9. **JAM "HELD 24"** is right when upgrades hold somebody longer than the corner stays shut; the trap's text says so now instead of changing a number.
10. **`bal.js bosses` measures the bare bosses** (without the health of `FOE`) against hand-made decks, as before. How bosses do in the game is in the table of campaigns.

### Where to see it

- **The corp acts in turn 1, and HAGGLER:** `index.html?seed=34&jump=raid2`, take the netrun at HERON HARBOR with LATCH, any first step. REFLECT is in the opening hand; put it on a wedge under attack: the wedge shows `PAY`, the panel what the fight has paid.
- **Buying pieces:** `index.html?seed=5&jump=last`, netrun RUBBER GARAGE with FLINT, *Win this netrun*, go on: the stop before the raid with 350 credits (BLACK BUDGET is on, so 6 and 18). Buy, take back, buy again, then plan: the pieces are used after your own.
- **The old rule for comparison:** `CORP_WAITS: 1` in `growth.js`.

## What J2.12 changed: talents change what you do, not how much

The brief is `docs/design/raid_breach/BRIEF_JOINED2_J212.md`, the talents are in `TALENT_STYLES_PLAN.md`. A talent of level 2 changes the one signature card of the class and the traps the class leans on; a major changes the wedges, buffs and debuffs the class leans on and how its traps lie or work; a minor is still +1. Nobody gets a copy of a card, a trap or an ability from a talent any more. Saves of older builds are refused with the reason.

**One signature card a class:** GUNNER FOLLOW-UP, SAPPER BLAST, HACKER JAM, FIXER REFLECT. The other eight are cards to find, each for its own class. The pool of a class: GUNNER 29 cards, SAPPER 27, HACKER 29, FIXER 29.

### The twelve talents of level 2 on the street

The card on each type of wedge. Under a needle a wedge acts once more, and each of its actions is changed; what differs is in the last column.

| talent | on ATTACK | on DEFEND | on HEAL | on STATUS | under a needle |
| --- | --- | --- | --- | --- | --- |
| DEADSHOT | the target is hurt: the repeat puts the number of every wedge it reaches into the weakest one | the ally has block: all of the repeat's block on the weakest | the ally is still hurt: all of it on the weakest | the target has the status: 1 more of it for each wedge given up, on the weakest | both actions can repeat |
| RANGE FINDER | the repeat hits the corp wedges under the needles, however far, 1 stronger | the repeat guards your wedges under the needles, 1 stronger | heals them, 1 stronger | puts its statuses on the corp wedges there | with none of the right side there, it repeats on its neighbors |
| VETERAN HANDS | goes on while the target is hurt: full, then 1 weaker each time, up to 6 times | while the ally has block | while the ally is hurt | while the target has the status | the chain begins once, after the last action |
| WRECKER | uses up the corp block in reach, and what your DEFEND wedges just put on yours in reach, and adds it to the hit | corp block in reach becomes block for yours | becomes health for yours | the block itself is the damage | the second action finds what is left |
| SHRAPNEL | hits, after the corp, every corp wedge that acted, 8 stronger, without the +1 for each wedge | guards, after the corp, every wedge of yours it touched; the block stays for the next turn | heals every wedge of yours it touched | puts its statuses on every corp wedge that acted | both actions are late |
| CLOSE QUARTERS | 1 stronger; its number is block for your wedges in reach too | also hits the corp wedges in reach | also gives them block | also gives block | twice |
| STATIC BURST | puts JAM; a JAM that made a wedge skip goes on once to the next corp wedge clockwise | takes JAM off your wedges and sends it on | the same | 1 more JAM, and it goes on | twice |
| SWARM TACTICS | puts JAM: no skip, but every hit on it does 7 more | as before | as before | 1 more JAM of that kind | twice |
| GHOST | puts JAM: no skip, but what it does next lands on its own side: an attack or a status harms the corp, a heal or a guard goes on as it was | as before | as before | 1 more of it | twice |
| FOREMAN | its own block goes into the hit as before; 3 times what its block stops is stored for its next action | what the guarded wedges stop is stored for theirs | health that was not needed is stored | statuses thrown at it are stored too | the first of the two actions uses the store |
| OVERSEER | the statuses on it go to its target | what is stopped goes back 2 harder, statuses too | statuses of the healed wedge go to the corp wedge beside it | both go back | twice |
| HAGGLER (since J2.13) | its own block goes into the hit as before; each damage its block stops pays 1 credit, up to 8 a fight | what the wedges it guards stop pays; nothing goes back | what the block of the healed wedges stops pays, and health not needed is block | each status thrown at it pays 1 credit | the limit is for the fight, not the card |

SWARM TACTICS and GHOST change nothing on DEFEND and HEAL: JAM only makes your own wedges immune there.

### The same talents and the majors in a raid

`TALENT_REACH` in `growth.js`: `'area'` (as shipped): a talent changes every trap of its kind that stands in the area where its owner is posted, whoever brought it. `'own'`: it changes the traps its owner brought, wherever they stand. Where two areas meet, the nearer post decides, then the name.

| talent | what the trap does now | combos it helps or breaks |
| --- | --- | --- |
| DEADSHOT (JAM) | holds the first who comes, 3 times as long; the corner stays open, the others walk on | those a combo reaches (PINNED, FLYTRAP) are held as before; breaks nothing, TAILBACK gets rarer: nobody waits behind |
| RANGE FINDER (JAM) | its corner and the next one on their way, half as long each | PINNED, TAILBACK easier: two corners |
| VETERAN HANDS (JAM) | sprung early it is a plain JAM; sprung as the last of the group stands there it holds everybody of the group who came through | SLAMMED, PINNED for the whole group |
| WRECKER (CAR FIRE) | shuts the next 3 streets of their way, its own corner stays free | HEAD-ON, BOXED easier; SPILL still at its corner |
| SHRAPNEL (CAR FIRE) | starts 3 steps after you spring it, burns twice as long | PINBALL and BOOMERANG can be prepared; WIPEOUT needs an earlier click |
| CLOSE QUARTERS (FOAM) | its corner and the next 3 down their way | SPILL and WIPEOUT along a street; less round a corner |
| STATIC BURST (BLACKOUT) | moves along with the first it catches | SILENCE, PANIC on the way; leaves its corner |
| SWARM TACTICS (FALSE ORDERS) | reaches 2 blocks round and sends every second one back | HEAD-ON and STAMPEDE within one group |
| GHOST (FALSE ORDERS) | sends them down the side street you choose | HEAD-ON, BOOMERANG only when you choose the way they came |
| FOREMAN | the trap made ready again comes to your hand, to lay anywhere, also after the one trap of the round | any combo a second time, elsewhere |
| OVERSEER | the copied trap turns into the kind that sprang last | the second half of whatever you just began |
| HAGGLER (since J2.13) | makes none ready; every trap that springs in this person's area pays 4 credits | money for the HQ, people and the next raid |
| AP ROUNDS (JAM) | the corner stays open, no commander frees those it holds | |
| EXECUTIONER (JAM) | may be laid right at them | |
| OVERPENETRATION (JAM) | whoever comes to the corner while it holds is held too | TAILBACK becomes a hold |
| QUICK DRAW (JAM) | all JAMs you held back may go up at once while they walk | |
| CHAIN BLAST (FOAM) | spreads on round any CAR FIRE it reaches, burning, on a fuse or only laid | WIPEOUT, SPILL |
| AFTERSHOCK (FOAM) | its hold comes on top of what holds them | JAM first, FOAM second |
| NECROSIS (FOAM) | half speed for 3 times as long instead of a hold; trucks are held | those held by nothing do not queue: fewer TAILBACKS |
| RESONANCE (FOAM, CAR FIRE) | side by side they spring together, each covering what both cover | WIPEOUT by one click |
| OVERRIDE (BLACKOUT) | may be laid right where one stands; not counted in the DMZ | |
| HANDOFF (FALSE ORDERS) | whoever is sent back sends back the next they meet, once each | HEAD-ON gives way to a chain |
| BAD WIRING (BLACKOUT) | a line of corners down their street | |
| EXPOSED LINES (FALSE ORDERS) | reaches everybody who is held in the area | JAM first, then ORDERS |
| FORTIFIER | no scout can cut a trap there; they stop for it all the same | |
| TRANSFUSION | a ready trap may be taken back into the hand in planning | |
| FIELD REFIT | once a round a ready trap moves to the next corner while they walk | |
| COUNTERWEIGHT | roadblocks go up right behind them on a street nobody's way uses, beside the one of the round | SLAMMED for those sent back |

None loses its combo altogether: `check.js traps` makes 114 pairs of talent and combo.

**Majors** are offered from the class's own list of four: levels 3 and 4 show three of them, level 5 the last two. HEADHUNTER, BANKER, MENDER, SECOND HOLSTER, PACK RAT, TRAINER, LONG SHOT, CHAIN RUNNER and CROSS-TRAINED are no longer offered; their code stays behind the list (`RETIRED`). Hired people get theirs by the same rules.

**Implants and upgrades.** None names a retired talent. FUSE WIRE (the late step before the corp's attacks) does nothing for SHRAPNEL, which waits for them. Nothing else was changed.


### Balance (J2.12)

Strong netrun bot, quick raid bot (`--tries 1`), seeds 12501 on, used for nothing else (tuned on 11401-11448, 11501-11548, 11601-11640, 11701-11740, 12001-12055 and 12201-12300). The bot takes its talent of level 2 by the seed, so that all are played.

| what | crew | mixed | star |
| --- | --- | --- | --- |
| **won** | **31 of 100 (31%)** | **15 of 60 (25%)** | **5 of 40 (13%)** |
| netruns, raids a campaign | 12.3, 4.0 | 12.3, 4.0 | 5.5, 4.2 |
| netruns won, tier 1 | 350 of 356 (98%) | 214 of 217 (99%) | 115 of 117 (98%) |
| netruns won, tier 2 | 300 of 410 (73%) | 181 of 249 (73%) | 92 of 93 (99%) |
| netruns won, tier 3 | 227 of 414 (55%) | 119 of 246 (48%) | 6 of 6 (100%) |
| tries at the corp HQ won | 31 of 47 (66%) | 15 of 27 (56%) | 5 of 5 (100%) |
| lost: HQ gone, nobody left | 56, 13 | 36, 9 | 35, 0 |
| a raid cost the HQ, by raid | 1% / 20% / 34% / 70% | 1% / 19% / 41% / 67% | 1% / 23% / 45% / 72% |

| who runs (crew and mixed) | tier 1 | tier 2 | tier 3 | corp HQ | all |
| --- | --- | --- | --- | --- | --- |
| **GUNNER** | 150 of 152 (99%) | 81 of 135 (60%) | 68 of 138 (49%) | 4 of 6 (67%) | 303 of 431 (70%) |
| **SAPPER** | 134 of 136 (99%) | 124 of 151 (82%) | 84 of 180 (47%) | 11 of 18 (61%) | 353 of 485 (73%) |
| **HACKER** | 218 of 221 (99%) | 248 of 299 (83%) | 181 of 291 (62%) | 30 of 47 (64%) | 677 of 858 (79%) |
| **FIXER** | 62 of 64 (97%) | 28 of 74 (38%) | 13 of 51 (25%) | 1 of 3 (33%) | 104 of 192 (54%) |
| GUNNER, DEADSHOT | 7 of 7 (100%) | 34 of 39 (87%) | 23 of 50 (46%) | 2 of 2 (100%) | 66 of 98 (67%) |
| GUNNER, RANGE FINDER | 5 of 5 (100%) | 27 of 35 (77%) | 20 of 39 (51%) | 0 of 2 (0%) | 52 of 81 (64%) |
| GUNNER, VETERAN HANDS | 12 of 12 (100%) | 20 of 24 (83%) | 25 of 45 (56%) | 2 of 2 (100%) | 59 of 83 (71%) |
| SAPPER, CLOSE QUARTERS | 6 of 6 (100%) | 60 of 60 (100%) | 44 of 83 (53%) | 7 of 10 (70%) | 117 of 159 (74%) |
| SAPPER, SHRAPNEL | 5 of 5 (100%) | 23 of 26 (88%) | 12 of 47 (26%) | 1 of 2 (50%) | 41 of 80 (51%) |
| SAPPER, WRECKER | 6 of 6 (100%) | 29 of 31 (94%) | 28 of 49 (57%) | 3 of 6 (50%) | 66 of 92 (72%) |
| HACKER, STATIC BURST | 1 of 1 (100%) | 71 of 72 (99%) | 48 of 80 (60%) | 3 of 8 (38%) | 123 of 161 (76%) |
| HACKER, SWARM TACTICS | 2 of 2 (100%) | 76 of 85 (89%) | 50 of 97 (52%) | 6 of 9 (67%) | 134 of 193 (69%) |
| HACKER, GHOST | 1 of 1 (100%) | 87 of 91 (96%) | 83 of 112 (74%) | 21 of 30 (70%) | 192 of 234 (82%) |
| FIXER, FOREMAN | 5 of 5 (100%) | 9 of 9 (100%) | 6 of 17 (35%) | 1 of 2 (50%) | 21 of 33 (64%) |
| FIXER, OVERSEER | 4 of 4 (100%) | 6 of 10 (60%) | 7 of 18 (39%) | 0 of 1 (0%) | 17 of 33 (52%) |
| FIXER, HAGGLER | 5 of 6 (83%) | 6 of 9 (67%) | 0 of 14 (0%) | 0 of 0 | 11 of 29 (38%) |

| netruns won by level (crew and mixed) | GUNNER | SAPPER | HACKER | FIXER |
| --- | --- | --- | --- | --- |
| tier 2, level 1 | 0 of 37 (0%) | 12 of 34 (35%) | 14 of 51 (27%) | 7 of 46 (15%) |
| tier 2, level 2 | 61 of 78 (78%) | 87 of 92 (95%) | 188 of 201 (94%) | 19 of 26 (73%) |
| tier 2, level 3 and more | 20 of 20 (100%) | 25 of 25 (100%) | 46 of 47 (98%) | 2 of 2 (100%) |
| tier 3, level 2 | 16 of 61 (26%) | 27 of 76 (36%) | 40 of 88 (45%) | 4 of 32 (13%) |
| tier 3, level 3 and more | 52 of 73 (71%) | 57 of 103 (55%) | 141 of 201 (70%) | 9 of 17 (53%) |

Tries at the corp HQ won, all three plans: autoclave 13/18, bloom 6/14, helix 9/16, informed 12/14, triage 11/17.

### Every talent alone

**Fights:** 42 each, tier 3 enemies, the class's starter deck and six more cards, seeds 12401 on; the same fights with and without it. Changed turns: turns in which the bot plays something else than it would without the talent, on the same board. **Raids:** 24 each on seeds 12401 on; other corners: corners at which traps sprang that are others than without it. The four last columns are an earlier measurement of 32 raids each (seeds 11301 on): evidence burned more, with the owner at the raided site or locked at a site off their way, `TALENT_REACH` area and own.

| talent | fights won more | health saved | changed turns | card on ATTACK / DEFEND / HEAL / STATUS, % (without) | evidence burned more | other corners | raided, area | raided, own | off, area | off, own |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **DEADSHOT** | +11.9% | +1.6 | 22% | 90 / 3 / 7 / 0 (85 / 10 / 5 / 0) | -4.8 | 32% | -1.7 | -1.8 | -0.5 | -3.7 |
| **RANGE FINDER** | -4.8% | -0.2 | 21% | 85 / 7 / 8 / 0 (85 / 10 / 5 / 0) | -0.7 | 22% | +0.4 | -0.4 | -0.3 | +0.4 |
| **VETERAN HANDS** | +11.9% | +1.7 | 14% | 92 / 5 / 4 / 0 (85 / 10 / 5 / 0) | +1.6 | 6% | +0.4 | +0.7 | -0.1 | +0.0 |
| **CLOSE QUARTERS** | +2.4% | +1.4 | 29% | 53 / 47 / 0 / 0 (92 / 6 / 2 / 0) | -0.3 | 26% | +0.1 | +1.3 | -0.1 | +0.6 |
| **SHRAPNEL** | +2.4% | +0.2 | 36% | 98 / 2 / 0 / 0 (92 / 6 / 2 / 0) | -0.5 | 43% | +4.1 | +1.9 | +1.1 | +1.5 |
| **WRECKER** | +2.4% | +1.5 | 34% | 90 / 7 / 3 / 0 (92 / 6 / 2 / 0) | +0.7 | 26% | +0.8 | +1.1 | +0.8 | +1.0 |
| **STATIC BURST** | +9.5% | +1.6 | 12% | 61 / 0 / 0 / 39 (60 / 0 / 0 / 40) | +0.3 | 25% | -0.1 | +0.7 | +0.7 | +0.7 |
| **SWARM TACTICS** | +4.8% | +1.0 | 39% | 45 / 0 / 0 / 55 (60 / 0 / 0 / 40) | +1.3 | 32% | +1.2 | +0.9 | +0.6 | +1.8 |
| **GHOST** | +9.5% | +2.0 | 25% | 73 / 0 / 0 / 27 (60 / 0 / 0 / 40) | -0.3 | 16% | -0.8 | -1.7 | +0.7 | +0.7 |
| **FOREMAN** | +2.4% | +0.9 | 17% | 88 / 0 / 11 / 1 (87 / 10 / 2 / 1) | +0.3 | 30% | +1.7 | +1.7 | +0.0 | +0.0 |
| **OVERSEER** | +4.8% | +0.9 | 12% | 71 / 28 / 0 / 1 (87 / 10 / 2 / 1) | +0.0 | 16% | +0.1 | +2.1 | +0.5 | +1.4 |
| **HAGGLER** | -4.8% | -0.1 | 10% | 78 / 16 / 5 / 2 (87 / 10 / 2 / 1) | -1.2 | 40% | -0.7 | -0.7 | +0.0 | +0.0 |
| AP ROUNDS | +2.4% | +0.0 | 5% | 84 / 11 / 5 / 0 (85 / 10 / 5 / 0) | -1.4 | 24% | +0.6 | +0.6 | -0.5 | -1.1 |
| EXECUTIONER | +11.9% | +1.8 | 26% | 88 / 6 / 6 / 0 (85 / 10 / 5 / 0) | +0.0 | 0% | -0.8 | -1.1 | +0.1 | -0.1 |
| OVERPENETRATION | +33.3% | +6.1 | 44% | 100 / 0 / 0 / 0 (85 / 10 / 5 / 0) | -1.1 | 25% | +0.8 | +2.4 | -0.4 | +0.8 |
| QUICK DRAW | +4.8% | +1.5 | 4% | 91 / 5 / 4 / 0 (85 / 10 / 5 / 0) | +0.0 | 0% | -4.8 | -2.0 | +0.1 | -3.1 |
| CHAIN BLAST | +2.4% | +0.6 | 19% | 91 / 4 / 4 / 0 (92 / 6 / 2 / 0) | +0.4 | 10% | -0.1 | -0.3 | +0.0 | -0.7 |
| AFTERSHOCK | +0.0% | +0.0 | 0% | 92 / 6 / 2 / 0 (92 / 6 / 2 / 0) | -0.5 | 9% | +1.5 | +0.1 | +0.3 | +1.5 |
| NECROSIS | +0.0% | +0.0 | 0% | 92 / 6 / 2 / 0 (92 / 6 / 2 / 0) | -1.2 | 16% | +1.3 | +0.2 | -0.4 | -1.5 |
| RESONANCE | +2.4% | +1.7 | 38% | 95 / 5 / 0 / 0 (92 / 6 / 2 / 0) | +0.7 | 6% | -0.5 | +0.1 | +0.1 | +0.3 |
| OVERRIDE | -4.8% | -1.1 | 33% | 74 / 0 / 0 / 26 (60 / 0 / 0 / 40) | -0.1 | 12% | -0.8 | -1.5 | +0.0 | -1.5 |
| HANDOFF | +0.0% | +0.0 | 0% | 60 / 0 / 0 / 40 (60 / 0 / 0 / 40) | -0.7 | 9% | -0.1 | +0.8 | +0.6 | +1.9 |
| BAD WIRING | +0.0% | +0.0 | 0% | 60 / 0 / 0 / 40 (60 / 0 / 0 / 40) | -1.4 | 34% | -0.8 | +1.1 | +0.2 | +1.4 |
| EXPOSED LINES | +2.4% | +0.6 | 10% | 63 / 0 / 0 / 37 (60 / 0 / 0 / 40) | +5.1 | 30% | +3.8 | +3.1 | +0.7 | +0.6 |
| FORTIFIER | -2.4% | -0.1 | 1% | 86 / 10 / 3 / 1 (87 / 10 / 2 / 1) | +1.3 | 8% | +1.2 | +0.7 | -0.5 | +0.1 |
| TRANSFUSION | +7.1% | +0.4 | 24% | 84 / 10 / 2 / 4 (87 / 10 / 2 / 1) | +0.1 | 3% | +1.7 | +0.7 | +0.3 | +0.7 |
| FIELD REFIT | +0.0% | +0.0 | 0% | 87 / 10 / 2 / 1 (87 / 10 / 2 / 1) | -0.3 | 4% | +1.7 | +0.6 | +0.1 | -1.4 |
| COUNTERWEIGHT | +0.0% | +0.0 | 3% | 86 / 11 / 2 / 1 (87 / 10 / 2 / 1) | -0.7 | 22% | +2.7 | +2.7 | +0.9 | +0.9 |

- **Area against own:** at the raided site a talent changes the result of 42% of the raids with `area` and 52% with `own` (on average +0.5 and +0.5 evidence). With the owner locked at a site off their way it is 8% and 45%: with `area` a talent of somebody locked elsewhere does next to nothing. It stays `area` as the brief asks; this is a call for the designer.
- **Under 15% changed turns, after one rework of the numbers and rules of each:** VETERAN HANDS 14%, STATIC BURST 12%, OVERSEER 12%, HAGGLER 10%. REFLECT is played mostly on ATTACK, where its own block goes into the hit with every talent; without that FOREMAN and HAGGLER changed 29% of the turns and lost a third more of the fights.
- **Five majors do nothing in these fights** because the deck has no card for them (AFTERSHOCK needs DELAY, NECROSIS VIRUS, HANDOFF MARK, BAD WIRING HAYWIRE, FIELD REFIT a type card). OVERPENETRATION is still by far the best major of a street.

### Numbers that changed

| lever | J2.11 | J2.12 | why |
| --- | --- | --- | --- |
| `STREET` 2, 3, 4: health | 5, 9, 14 | 8, 16, 19 | changed cards win more fights: with the old numbers a crew won 11 of 24 |
| `FOE`, bosses, health in % | autoclave 130, bloom 440, triage 10, informed 320, helix 210 | 210, 600, 18, 420, 330 | tries at the corp HQ were won in 17 of 21 |
| `WAVE.EVIDENCE` | 16, 62, 68, 56 | unchanged | 71 and 60 for the last two were tried on seeds 12201 on: crew 21 of 100, mixed 15 of 60, but a star only 2 of 40 |
| `worth.json` | twelve families | the four classes, each card and implant measured again (`bal_worth.js`), half of the old number kept | new pools |

### Design calls (J2.12)

1. **The numbers of the changed cards** (`fw_talents.js`, the line above `W_LINES`) were set so that a talent is about as good as the plain card or better: SHRAPNEL 8 and SWARM TACTICS 7 stronger look big, but the first gives up a whole corp turn and the second lets the wedge act. Two stay slightly behind it, by two fights of 42: RANGE FINDER (2 stronger was too much in campaigns) and **HAGGLER**, with 4 and with 5 times alike.
2. **WRECKER also uses up what your own DEFEND wedges put up,** on ATTACK only. With the corp's block alone 4% of the turns changed.
3. **STATIC BURST moves on once,** not for ever. **GHOST** is as the plan says: what the wedge does lands on its own side, so a jammed HEAL or DEFEND goes on as it was.
4. **FOREMAN, HAGGLER on ATTACK** keep the hit with their own block, as the plain card.
5. **CLOSE QUARTERS (raid)** covers its corner and three more: four, where FOAM otherwise covers its corner and all round it.
6. **WRECKER (raid)** shuts streets ahead of them, not the corner. **AP ROUNDS (raid)** leaves the corner open and shuts out commanders, because an open corner alone would only make JAM weaker.
7. **VETERAN HANDS (raid)** can still be sprung early as a plain JAM: a trap that refuses a click would read as broken.
8. **OVERSEER:** until something has sprung, the copy is the kind it was dealt.
9. **HAGGLER** no longer pays credits after a raid: that was an old line. **TRANSFUSION (raid)** takes a trap back when you want, not all of them by themselves.
10. **BAD WIRING:** a line of 2r+3 further corners down the street, r being the reach of BLACKOUT.
11. **A PIERCE JAM does not undo FLYTRAP:** the combo is settled first.
12. **The posts screen** shows every talent in full while there are six or fewer; with more only the chosen person's, the others by name with the text on hover, so the list stays on the page.
13. **MUTE** still switches one half off for a measurement.
14. **Open: the classes are further apart than wanted.** HACKER 79%, SAPPER 73%, GUNNER 70%, FIXER 54% of all netruns; the wish was about 12 points. Part of it is the bot, which sends level 1 people to tier 2, where they lose most tries. But the FIXER is also behind at level 2 (tier 3: 4 of 32) and HAGGLER won none of 14 at tier 3. No enemy stands out as the cause, and the brief wants balance by enemies only, so the class was left as it is. SHRAPNEL (51%) and HAGGLER (38%) are the weakest talents, GHOST (82%) the best; within a class the talents are up to 26 points apart, on few runs.
15. **The bot** kept playing after CONTRAINDICATION had ended a fight in the middle of a turn (seed 12555, one campaign of 160 stopped); repaired in `bot.js`. The page always offered the way on.
16. **Saves of J2.11 and older** are refused with the reason: cards and traps mean something else now.

### Where to see it

- **A changed card:** `index.html?seed=2&jump=raid2`: recruit, repair, take the second netrun, DRIFT runs, first step: JAM with STATIC BURST is in the opening hand.
- **A changed trap:** number 32, New: LOOSE, first netrun with HEX, *Win this netrun*, SAFEHOUSE on wedge 4, FUSE takes SHRAPNEL (second choice); ROOK, VOLT and WIRE win the next three the same way (HEX takes the levels between); then face the raid at PEPPER MARKET with FUSE on guard. A CAR FIRE laid there goes off three steps late and burns twice as much. With ROOK and GHOST (third choice) in place of FUSE, a JAM there sends whoever it catches down the street you chose.

## What J2.10 changed: no free shields, every bit of evidence counts

The brief is `docs/design/raid_breach/BRIEF_JOINED2_J210.md`. Saves of older builds are refused with the reason.

**A fight begins without shields** (`SHIELDS` 0; it was 2). So every wedge the corp takes costs its 2 health from the first one on. A ▮ is something you earn: from a card, an implant or a talent. The wheel, the legend and the log speak of ▮ only while you hold one. At rest the lever is 2, as in Campaign B.

| gives or uses a ▮ | from nothing | what we saw |
| --- | --- | --- |
| LIFELINE (card) | gives 1 | works; the bots are better off without the card in most decks (a card that does nothing else this turn) |
| ECHO CHAMBER after LIFELINE | gives 1 more | works |
| BALLAST (implant) | the fight begins with 1 | works, worth more than before: it is the only sure one |
| RECLAIM (implant) | 1 for taking a lost wedge back, once a fight | works; its text no longer says "back" |
| LAST LINE (implant) | the fight begins with 1 more (J2.11, designer 2026-12-27; `LAST_LINE`), and when the last ▮ is used up every wedge of yours gains 2 block | works alone |
| HAIR TRIGGER, TWINSOUL (first loss counts twice) | - | the first lost wedge costs 4 health at once; a ▮ takes half of it |

J2.11 changed LAST LINE and the text of RECLAIM. Saves of J2.10 are refused.

**Every bit of evidence burned saves HQ health** (`RAID_COST`). The full cost is as it was: 10, 30, 60 and 100% by raid. Between the marks of the EVIDENCE bar the cost now runs in a straight line, where it had steps. It is a whole percent, never less than 1 while any evidence is left, and on each mark what it was before.

| evidence burned | none | 33% | 66% | 75% | 83% | 92% | all |
| --- | --- | --- | --- | --- | --- | --- | --- |
| part of the full cost | 100% | about 88% | 75% | 50% | 25% | 10% | 0 |
| raid of Heat 50 | 30% | 26% | 23% | 15% | 8% | 3% | 0 |
| raid of Heat 75 | 60% | 53% | 45% | 30% | 15% | 6% | 0 |
| raid of Heat 100 | 100% | 88% | 75% | 50% | 25% | 10% | 0 |

What else a raid brings (an upgrade, plays kept, the site) stays at the marks. The bar shows what the evidence left now costs, and it moves as it burns; pointing at a place on the bar says the cost there. The question who stays behind, the result, the stop at the HQ, the line after a lost try, the node API and the bots all take the number from one function, `costOf` in `raid_rules.js`.

## Balance (J2.10)

Strong netrun bot, quick raid bot (`--tries 1`); "careful raids" is `--tries 3` on seeds 10401 to 10430. Crew 10401 to 10500, mixed and star 10401 to 10460, used for nothing else. Tuned on 9901-9948, 10101-10148 and 10201-10248; the harder settings below ran on 10601-10639, 10701-10748 and 10801-10846. The first columns compare on the same seeds: the game before, and the new rules with the old numbers.

| what | J2.9, crew, 9901-9948 | new rules, old numbers, same seeds | **crew** | crew, careful raids | mixed | star |
| --- | --- | --- | --- | --- | --- | --- |
| won | **10 of 48 (21%)** | **9 of 48 (19%)** | **29 of 100 (29%)** | **11 of 30 (37%)** | **22 of 60 (37%)** | **10 of 60 (17%)** |
| netruns a campaign (least, most), raids | 11.8 (10-14), 4.0 | 12.3 (10-16), 4.1 | 12.4 (8-16), 4.1 | 12.6 (9-16), 4.1 | 12.7 (9-16), 4.1 | 6.0 (5-10), 4.3 |
| netruns won, tier 1 | 160 of 165 (97%) | 165 of 182 (91%) | 356 of 367 (97%) | 113 of 117 (97%) | 224 of 231 (97%) | 169 of 173 (98%) |
| netruns won, tier 2 | 146 of 196 (74%) | 145 of 185 (78%) | 299 of 403 (74%) | 89 of 122 (73%) | 181 of 242 (75%) | 149 of 151 (99%) |
| netruns won, tier 3 | 94 of 190 (49%) | 93 of 199 (47%) | 209 of 422 (50%) | 66 of 119 (55%) | 127 of 254 (50%) | 25 of 29 (86%) |
| campaigns that came to the corp HQ; won of those | 14; 10 of 14 (71%) | 18; 9 of 18 (50%) | 45; 29 of 45 (64%) | 18; 11 of 18 (61%) | 32; 22 of 32 (69%) | 10; 10 of 10 (100%) |
| tries at the corp HQ won | 10 of 15 (67%) | 9 of 22 (41%) | 29 of 50 (58%) | 11 of 19 (58%) | 22 of 37 (59%) | 10 of 10 (100%) |
| lost: HQ gone, nobody left | 34, 4 | 32, 7 | 53, 18 | 16, 3 | 32, 6 | 48, 2 |
| netruns of whoever ran most; one ran more than half, in won campaigns | 33%; 0 | 34%; 0 | 33%; 0 | 35%; 0 | 32%; 0 | 82%; 9 |
| fights lost at health 0; with no wedge left | 46 of 156 (29%); 110 | 122 of 176 (69%); 54 | 222 of 349 (64%); 127 | 61 of 98 (62%); 37 | 132 of 210 (63%); 78 | 8 of 10 (80%); 2 |
| won fights that cost health | 175 of 3069 (6%) | 509 of 3181 (16%) | 981 of 6820 (14%) | 312 of 2120 (15%) | 626 of 4238 (15%) | 179 of 2419 (7%) |
| health when the boss fight begins, of 30 | 27.8 | 26.1 | 27.1 | 24.9 | 27.6 | 29.1 |
| a raid cost the HQ, by raid | 0.8% / 21.6% / 47.2% / 81.6% | 1.0% / 19.5% / 39.2% / 66.3% | 1.2% / 19.0% / 35.7% / 60.2% | 1.1% / 16.9% / 37.3% / 54.3% | 1.2% / 19.5% / 37.0% / 65.1% | 1.2% / 20.3% / 38.1% / 61.5% |
| raids with less than 66% burned, by raid | 2% / 65% / 76% / 72% | 4% / 69% / 73% / 71% | 5% / 65% / 67% / 67% | 3% / 48% / 66% / 60% | 5% / 67% / 68% / 68% | 5% / 73% / 73% / 66% |

- **A crew wins 29%, a star 17%, and the mixed plan 37%: that one is above the target of 20 to 30%.** 60 campaigns leave about six points either way. On the tuning seeds, with the same street and boss numbers, the crew won 13 of 48 and the star 8 of 48; a star run on 10801 and on, stopped early, had won 7 of 29. All star runs with these numbers together: 25 of 137 (18%), all crew runs 42 of 148 (28%).
- **A careful raid bot changes little:** 11 of 30, and the quick one won 11 of the same 30.
- **A harder setting was tried and is too hard.** Boss health up again by a seventh or less and more evidence (`WAVE.EVIDENCE` 16, 62, 74, 70): crew 8 of 44 (stopped early) and, with bosses nearly at the J2.9 health, crew 7 of 45 (stopped early) and mixed 8 of 48. A setting between the two gave mixed 16 of 38 (stopped early). The evidence of the last two raids is the lever to turn, and about half that step (16, 62, 71, 63) should land inside the target. That is not measured.
- **Won fights cost health more often:** one in seven, it was one in sixteen. Two of three lost fights now end at health 0; before it was fewer than one in three.
- **Raids cost the HQ less** in spite of equal full costs: a raid of Heat 75 about 36% instead of 47%, of Heat 100 about 60% instead of 82%. The old steps rounded nearly every raid up. As much evidence is left as before.
- **The first netruns stay safe:** 97% of tier 1 are won. With the old street numbers it was 91%.
- **Tier 3 is lost earlier in the street:** 21% of its netruns end on step 1 or 2, it was 14%.

Lost netruns by step, J2.9 on 48 campaigns and J2.10 on 100:

| netruns lost on step | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | boss |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tier 1, J2.9 (165 runs) | 0 | 1 | 2 | 1 | 0 | 0 | 0 | 1 | 0 | 0 |
| tier 1, J2.10 (367 runs) | 1 | 1 | 1 | 1 | 3 | 1 | 0 | 3 | 0 | 0 |
| tier 2, J2.9 (196 runs) | 0 | 8 | 16 | 11 | 3 | 5 | 0 | 7 | 0 | 0 |
| tier 2, J2.10 (403 runs) | 0 | 13 | 33 | 18 | 3 | 12 | 1 | 24 | 0 | 0 |
| tier 3, J2.9 (190 runs) | 7 | 20 | 34 | 18 | 3 | 6 | 6 | 2 | 0 | 0 |
| tier 3, J2.10 (422 runs) | 23 | 64 | 45 | 37 | 6 | 11 | 12 | 15 | 0 | 0 |
| corp HQ, J2.9 (15 runs) | 0 | 0 | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 3 |
| corp HQ, J2.10 (50 runs) | 0 | 2 | 2 | 2 | 2 | 1 | 3 | 0 | 0 | 9 |

| who runs | tier 1 | tier 2 | tier 3 | corp HQ | all |
| --- | --- | --- | --- | --- | --- |
| GUNNER | 144 of 151 (95%) | 93 of 145 (64%) | 69 of 149 (46%) | 8 of 16 (50%) | 314 of 461 (68%) |
| SAPPER | 151 of 151 (100%) | 115 of 152 (76%) | 97 of 189 (51%) | 25 of 28 (89%) | 388 of 520 (75%) |
| HACKER | 210 of 219 (96%) | 216 of 271 (80%) | 141 of 272 (52%) | 14 of 37 (38%) | 581 of 799 (73%) |
| FIXER | 75 of 77 (97%) | 56 of 77 (73%) | 29 of 66 (44%) | 4 of 6 (67%) | 164 of 226 (73%) |

(Crew and mixed together.) Tries at the corp HQ won in these campaigns, all three plans: autoclave 15/20, bloom 8/16, helix 10/16, informed 14/26, triage 14/19.

**The bosses,** tried from every point of these campaigns at which the corp HQ was open (at most two a campaign), by the strongest person there. Columns as in the J2.9 chapter.

| boss | 0 or 1 tier 3 site won | 2 | 3 | 4 or 5 | weak deck | middle | strong | all | reached the boss |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AUTOCLAVE | 13/38 (34%) | 6/7 (86%) | 3/4 (75%) | 0/0 (0%) | 1/14 (7%) | 4/16 (25%) | 17/19 (89%) | 22/49 (45%) | 22/36 (61%) |
| THE BLOOM | 9/42 (21%) | 2/6 (33%) | 0/3 (0%) | 0/0 (0%) | 0/15 (0%) | 6/18 (33%) | 5/18 (28%) | 11/51 (22%) | 11/31 (35%) |
| HELIX | 6/31 (19%) | 5/9 (56%) | 1/2 (50%) | 0/0 (0%) | 1/15 (7%) | 6/15 (40%) | 5/12 (42%) | 12/42 (29%) | 12/23 (52%) |
| INFORMED CONSENT | 3/38 (8%) | 5/10 (50%) | 0/2 (0%) | 0/0 (0%) | 0/17 (0%) | 2/18 (11%) | 6/15 (40%) | 8/50 (16%) | 8/26 (31%) |
| TRIAGE | 6/33 (18%) | 7/10 (70%) | 0/1 (0%) | 0/1 (0%) | 1/18 (6%) | 3/12 (25%) | 9/15 (60%) | 13/45 (29%) | 13/28 (46%) |
| **all** | 37/182 (20%) | 25/42 (60%) | 4/12 (33%) | 0/1 (0%) | 3/79 (4%) | 21/79 (27%) | 42/79 (53%) | 66/237 (28%) | 66/144 (46%) |

Still harder than in J2.9 (28% of tries, it was 38%), though every boss has less health: a strong deck wins half, a weak one hardly ever. INFORMED CONSENT is the hardest now, AUTOCLAVE the easiest.

| number in `growth.js` | J2.9 | J2.10 |
| --- | --- | --- |
| `SHIELDS` | 2 | 0 |
| `RAID_COST` | steps | 100, 75, 50, 25, 10, 0 with straight lines between |
| `STREET` tier 1, 2, 3, 4: health | 2, 5, 10, 15 | 1, 5, 9, 14 |
| `FOE` extra health in percent: autoclave, helix, informed | 155, 250, 380 | 130, 210, 320 |
| `FOE` bloom, triage | 560, 38 | 440, 10 |

Damage, first turns, help and the evidence and troopers of the raids are as in J2.9. The last setting was not run on the seeds of the first two columns.

## What J2.9 changed: lost ground, helpers, the stop before a raid

The brief is `docs/design/raid_breach/BRIEF_JOINED2_J29.md`. Saves of older builds are refused with the reason.

**Every wedge the corp takes costs 2 health** (`WEDGE_COST`), in whatever way: broken in a fight, by VIRUS, claimed (RAPID RESPONSE), revived (CODE BLUE), as a bud or a patient, billed (INFORMED CONSENT). A wedge taken and won back in the same turn costs the same. A ▮ takes one such loss for you (two of them were free at the start of a fight until J2.10). Rules of enemies took wedges for nothing before. At 0 the lever is at rest: 1 for a broken wedge, nothing for one turned over by a rule. The fight is lost at health 0 or with no wedge left, and whoever ran is lost.

**Helpers rest** (`HELP.REST`, by level: 2, 2, 2, 2, 2). Everybody who does not run can help in any fight, once (`TIMES` 1 at every level), and then rests for 2 of the runner's fights: used in fight 1, back in fight 4. Every fight of the street counts, elites, racks and the boss too; a new netrun starts with everybody rested. The button says "RESTS: 2 more fights"; the street says who is ready before you choose the next step.

| class | what | level 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- | --- |
| GUNNER | damage | 6 | 15 | 24 | 33 | 42 |
| SAPPER | a charge | 9 | 20 | 32 | 42 | 52 |
| HACKER | JAM | 3 | 5 | 6 on 3 wedges | 8 on 3 wedges | 9 on 3 wedges |
| FIXER | block | 6 | 16 | 28 on 3 wedges | 40 on 3 wedges | 52 on 3 wedges |

**One stop at your HQ before a raid.** A netrun that draws a raid, won or lost, or a lost try at the corp HQ: first the reward, then the HQ, then the posts and the raid. The HQ names the raid, its site and its way, and has all it has between raids: the level just won, upgrades, stickers, repair, recruits. A talent given there works in that raid. After the raid the HQ comes as before.

## Balance (J2.9, before the numbers above)

Strong netrun bot, quick raid bot (`--tries 1`), seeds 9701 to 9760 for all three plans, used for nothing else. Tuned on 8201-8236, 8301-8336 and 9601-9660. The first column is the game before, J2.8, on seeds of its own.

| what | J2.8, crew, 9501-9530 | crew | mixed | star |
| --- | --- | --- | --- | --- |
| won | **8 of 30 (27%)** | **15 of 60 (25%)** | **13 of 60 (22%)** | **9 of 60 (15%)** |
| netruns a campaign (least, most), raids | 10.4 (6-15), 3.8 | 12.2 (7-15), 3.9 | 12.4 (7-15), 4.0 | 5.9 (5-10), 4.2 |
| netruns won, tier 1 | 74 of 76 (97%) | 207 of 210 (99%) | 216 of 219 (99%) | 162 of 164 (99%) |
| netruns won, tier 2 | 79 of 110 (72%) | 185 of 242 (76%) | 185 of 243 (76%) | 147 of 149 (99%) |
| netruns won, tier 3 | 49 of 99 (49%) | 138 of 258 (53%) | 121 of 258 (47%) | 27 of 27 (100%) |
| campaigns that came to the corp HQ; won of those | 20; 8 of 20 (40%) | 21; 15 of 21 (71%) | 23; 13 of 23 (57%) | 15; 9 of 15 (60%) |
| tries at the corp HQ won | 8 of 26 (31%) | 15 of 23 (65%) | 13 of 24 (54%) | 9 of 16 (56%) |
| lost: HQ gone, nobody left | 14, 8 | 42, 3 | 44, 3 | 51, 0 |
| netruns of whoever ran most; one ran more than half, in won campaigns | 31%; 0 | 32%; 0 | 32%; 0 | 82%; 9 |
| fights lost at health 0; with no wedge left | 17 of 101 (17%); 84 | 73 of 188 (39%); 115 | 87 of 209 (42%); 122 | 6 of 11 (55%); 5 |
| the other one nearly gone too | 15 of 101 (15%) | 80 of 188 (43%) | 87 of 209 (42%) | 6 of 11 (55%) |
| health after a fight won: average, below 20 | 28.5, 28 of 1620 (2%) | 28.0, 204 of 4046 (5%) | 27.9, 207 of 4041 (5%) | 29.1, 31 of 2364 (1%) |
| helps a fight: step 1, 2-3, 4-5, 6-7, 8-9, boss | 4.35, 4.22, 4.04, 4.06, 4.13, 6.72 | 1.77, 0.43, 0.89, 0.60, 1.21, 1.68 | 1.74, 0.43, 0.87, 0.58, 1.18, 1.70 | 1.40, 0.33, 0.82, 0.50, 1.11, 1.14 |
| level of who stands at the raided site; nobody there | 2.1; 81 of 131 (62%) | 2.1; 174 of 289 (60%) | 2.1; 170 of 289 (59%) | 1.8; 171 of 327 (52%) |
| a raid cost the HQ, by raid | 1.9% / 18.3% / 41.4% / 66.9% | 1.9% / 21.0% / 40.8% / 79.3% | 1.9% / 20.1% / 40.0% / 85.8% | 1.2% / 22.6% / 44.5% / 73.4% |

- **A crew wins about a quarter, a star less often.** 60 campaigns a plan still leave about six points either way; on the tuning seeds, with numbers close to these, star won 17 to 20% and the crew 23 to 33%, the mixed plan once only 5 of 36.
- **Helpers had carried the netruns.** On the same 219 streets with the old enemies, 178 were won before and 95 with one help in three fights; what a lost wedge costs changed only 2 of them. So the street enemies have less health and each help is worth half as much again.
- **Health and wedges:** with the present numbers 40% of the lost fights end at health 0, 17% did before. How the lever moves it, on the same 505 streets out of the crew's campaigns:

| setting | streets won | lost fights that ended at health 0 |
| --- | --- | --- |
| a wedge costs 1 | 332 (66%) | 19 of 173 (11%) |
| **2** | 317 (63%) | 75 of 188 (40%) |
| 3 | 298 (59%) | 152 of 207 (73%) |
| 2, helpers rest for 1 fight | 335 (66%) | 70 of 170 (41%) |
| 2, helpers rest for 3 fights | 288 (57%) | 74 of 217 (34%) |

- **Most won fights still cost nothing** (95%): a fight goes well, or it is lost as a whole. Health decides fights now, it does not wear people down over a street.
- **The raids end most campaigns,** and in six of ten nobody stands at the raided site. Both are as before.

**The bosses.** Tries at the corp HQ from every point of the crew's and the star's campaigns at which it was open (at most four a campaign), by the strongest person there. Strength is 0.8 a level, 0.25 an implant, 0.07 a card more than the starter deck; the thirds part at 5.1 and 6.6. The last column leaves out who fell on the way.

| boss | 0 or 1 tier 3 site won | 2 | 3 | 4 or 5 | weak deck | middle | strong | all | reached the boss |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AUTOCLAVE | 12/38 (32%) | 8/9 (89%) | 2/2 (100%) | 1/1 (100%) | 6/20 (30%) | 5/17 (29%) | 12/13 (92%) | 23/50 (46%) | 23/33 (70%) |
| THE BLOOM | 7/34 (21%) | 5/11 (45%) | 3/4 (75%) | 2/2 (100%) | 0/11 (0%) | 8/22 (36%) | 9/18 (50%) | 17/51 (33%) | 17/39 (44%) |
| HELIX | 18/40 (45%) | 7/12 (58%) | 3/4 (75%) | 1/1 (100%) | 6/18 (33%) | 5/15 (33%) | 18/24 (75%) | 29/57 (51%) | 29/48 (60%) |
| INFORMED CONSENT | 7/30 (23%) | 9/15 (60%) | 1/2 (50%) | 0/2 (0%) | 0/10 (0%) | 10/23 (43%) | 7/16 (44%) | 17/49 (35%) | 17/32 (53%) |
| TRIAGE | 7/40 (18%) | 2/8 (25%) | 4/6 (67%) | 2/2 (100%) | 5/26 (19%) | 2/13 (15%) | 8/17 (47%) | 15/56 (27%) | 15/32 (47%) |
| **all** | 51/182 (28%) | 31/55 (56%) | 13/18 (72%) | 6/8 (75%) | 17/85 (20%) | 30/90 (33%) | 54/88 (61%) | 101/263 (38%) | 101/184 (55%) |

A strong deck wins three in five, a weak one one in five; every tier 3 site helps. TRIAGE is the hardest, AUTOCLAVE and HELIX the easiest. In the campaigns themselves a boss was reached after two or three such sites.

| who runs | tier 1 | tier 2 | tier 3 | corp HQ | all |
| --- | --- | --- | --- | --- | --- |
| GUNNER | 99 of 101 (98%) | 70 of 109 (64%) | 54 of 111 (49%) | 3 of 5 (60%) | 226 of 326 (69%) |
| SAPPER | 116 of 118 (98%) | 86 of 107 (80%) | 61 of 139 (44%) | 12 of 17 (71%) | 275 of 381 (72%) |
| HACKER | 160 of 160 (100%) | 186 of 221 (84%) | 124 of 216 (57%) | 12 of 23 (52%) | 482 of 620 (78%) |
| FIXER | 48 of 50 (96%) | 28 of 48 (58%) | 20 of 50 (40%) | 1 of 2 (50%) | 97 of 150 (65%) |

(Crew and mixed together.) FIXER and GUNNER lose more in tier 3 than the other two, as before.

| number in `growth.js` | J2.8 | J2.9 |
| --- | --- | --- |
| `WEDGE_COST` | 1, for broken wedges only | 2, for every one |
| `HELP` a fight; rest | once at level 1, then twice; none | once; 2 fights |
| `HELP` GUNNER | 4, 10, 16, 22, 28 | 6, 15, 24, 33, 42 |
| `HELP` SAPPER | 6, 13, 21, 28, 35 | 9, 20, 32, 42, 52 |
| `HELP` HACKER | 2, 4, 5, 6, 7 | 3, 5, 6, 8, 9 |
| `HELP` FIXER | 4, 11, 19, 27, 35; three wedges from level 4 | 6, 16, 28, 40, 52; from level 3 |
| `STREET` tier 1, 2, 3, 4: health | 3, 14, 22, 23 | 2, 5, 10, 15 |
| `FOE` extra health in percent: autoclave, helix, informed | 330, 510, 480 | 155, 250, 380 |
| `FOE` bloom, triage | 660, 82 | 560, 38 |
| `WAVE` evidence, by raid | 16, 62, 68, 4 | 16, 62, 68, 56 |

More evidence in the raid of Heat 100 is what keeps the star down: it reaches the corp HQ only after that raid, a crew often before it. `node bal.js campaigns` now also prints how fights are lost, health after won ones, helps by step, the level of whoever stands at the raided site, and each boss by tier 3 sites won.

## What J2.8 changed: texts, names and layout

The 31 points of `docs/design/raid_breach/BRIEF_JOINED2_FIXES2.md`. No rule, card or number changed: the same moves end every fight, street and raid as in J2.7, the goldens are the same, and saves of J2.7 go on.

| point | what was done |
|---|---|
| 1 helper button | says when it lands ("charge 21 at end") and the number the enemy's rule makes of it now (IRON LUNG: 11 or 42 instead of 21); pointing at a wedge gives the number for that wedge |
| 2 refusals | every refusal of a card or helper has its own reason (`whyPlay`, `whyHelp` in `fw_bosses.js`); the JAM card says it goes on your wedges |
| 3 a play that does nothing | the line under the wheel says so while you point, before the click (`idlePlay`) |
| 4 AUTOCLAVE | the barrier takes statuses and block; most cards stay. Which go is under PHASE |
| 5 THE BLOOM | a bud takes its health out of the mass, taking the bud costs the mass nothing more; at mass 0 every corp wedge is yours, buds too |
| 6 HELIX | taking or MUTATE breaks a pair, a MODE card does not |
| 7 number and hits | `×2` stands after the number; what adds only to some hits is named when you point ("more on some of its actions: SKEET") |
| 8 JAM on a corp wedge | pointing says in which turn it acts again |
| 9 DRAIN, damage left over | DRAIN of the corp says that block does not stop it; the legend says where left over damage goes |
| 10 implants, talents | all of them; those that do nothing in a fight under "After fights, in raids" |
| 11 one row | four helpers of level 5 and FAST in one row at 1400 x 860 |
| 12 names | one name each, no brackets (list below) |
| 13 Heat | "Heat 95 (+10). Raid at 100." on every screen |
| 14 signature | the offer and the line after it name both cards: "JAM takes the place of MARK" |
| 15 levels 4 and 5 | the major and each minor on rows of their own |
| 16 UPGRADES | how many, and the list when you point at it |
| 17 corp HQ lost | what the raid can cost, at which health it can end the campaign, and whether your HQ stands this time |
| 18 netrun lost | wedges and health turn by turn, and the turns that cost most |
| 19 game log | nothing is shown when there is none |
| 20 street | credits once, in the header: safe, and not yet |
| 21 gifts | equal ones once, with how many |
| 22 pieces | gray when they cannot be placed any more, with the reason |
| 23 FREIGHT YARD | "Nobody stands at your FREIGHT YARD."; the container of an overpass is the OVERPASS DROP |
| 24 FALSE ORDERS | the marker THEY DO NOT LISTEN: COMMANDER was there; it is now beside the trap, named, and lies on nobody |
| 25 JAM, FOAM | how long, and what makes it longer |
| 26 cards in a raid | "One card a raid", two with PACK RAT |
| 27 roadblocks | those for any street and those bound to somebody's ground apart; LAST MINUTE says how many while planning |
| 28 trucks | the distance says how many steps a roadblock on the way costs them |
| 29 sites with nobody | one line, unless somebody is still free to go there |
| 30 boxes of raid lines | never on a marker, a trap, a name or a gold ring; only the name where there is no room |
| 31 raid page | does not scroll at 1400 x 860; the panel does |

**New names.** Fight card TRIAGE: FIRST AID. BLACKOUT: BROWNOUT. Implants BLOOD BANK: RED RESERVE, CAPACITOR: STORAGE COIL, OVERSEER: CARETAKER, HOLLOW POINT: FINISHER. Minor talents SPIKE: BARBS, FUSE: SLOW MATCH, RELAY: HEAD START. Raid cards SPIKE: ROAD SPIKES, GHOST: FALSE ALARM, OVERCLOCK: ACCELERANT, REWIRE: REROUTE. Combo WILDFIRE: FLASHOVER. Older chapters and tables use the old names.

## Talents in both halves (J2.7; the lines of signatures and majors are replaced by J2.12, those of minors stand)

**A level given to somebody helps the raid they are posted at as much as the netruns they run.** Every signature, every major and every minor now does something in both places; the choice of a level shows the two effects side by side, "On the street" and "In a raid".

- **Where they work.** As before: on the ground the owner is posted at and in the DMZ beside it, or for the whole cell (HAGGLER, PACK RAT, TRAINER, MENDER, BANKER). When posts are chosen, each person's card says what they bring to this raid, and says "Their way does not pass here now" when their ground is off it. Somebody locked at a site that is not raided brings nothing to that raid.
- **Minors** have one of six small effects (`SMALL` and `MINOR_RAID` in `growth.js`), several of a kind add up: JAM, FOAM, CAR FIRE, BLACKOUT longer; a truck slower at a roadblock; more pieces in the DMZ.
- **Something to do** first, a longer hold second: WRECKER, QUICK DRAW, VETERAN HANDS, SHRAPNEL, LONG SHOT, SECOND HOLSTER and OVERSEER give pieces to place there; CHAIN RUNNER gives roadblocks back after the first named combo of a round; CLOSE QUARTERS and QUICK DRAW let one more roadblock go up in a round; PACK RAT burns a second card; TRAINER gives a roadblock in the first round.
- **New on the street:** TRAINER: whoever helps helps as if one level higher. MENDER: a little health after every fight won. BANKER: credits for every fight won. A signature chosen as a talent: one more copy of that card.
- **While a raid runs** a line that does something says so where it happens, two or three words, as combos do. Nothing says beforehand what a trap or a line will catch.
- **Levers at rest** (`G.NEUTRAL`, no talents): raids equal Slow Burn 13, fights equal the old golden ones.

### Measured

**The same campaigns with one half switched off** (crew plan, strong netrun bot, quick raid bot, fresh seeds from 9201 on, all numbers as in the game; `MUTE` in `growth.js`). **On the final numbers the difference is too small to see:** the table has the 40 seeds all three have. With every seed that was run: raid lines off 16 of 59 won against 18, street effects off 13 of 46 against 17. So the two halves are about equal, but neither is shown to be clearly more than nothing. What a raid costs does show it: without raid lines 24% instead of 19% of the HQ in raid 1 and 52% instead of 42% in raid 2 (59 seeds). With lower evidence in raids (`WAVE.EVIDENCE` 12, 42, 50, -22, tuning seeds, mixed plan) raid lines were worth 18 against 11 wins of 48, but the crew won 38% there.

| switched off | won with everything | won without | difference | HQ lost by raid, with | without | tier 3 lost, with | without | tries at the corp HQ lost, with | without |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| raid lines off | 14 of 40 (35%) | 14 of 40 (35%) | 0 points; only with everything 7, only without 7 | 1.0% / 17.6% / 36.2% / 80.6% | 1.3% / 23.9% / 48.6% / 84.6% | 53 of 110 (48%) | 62 of 114 (54%) |  29 of 43 (67%) | 18 of 32 (56%) |
| street effects off | 14 of 40 (35%) | 13 of 40 (32%) | 2 points; only with everything 5, only without 4 | 1.0% / 17.6% / 36.2% / 80.6% | 1.2% / 16.2% / 37.7% / 73.8% | 53 of 110 (48%) | 66 of 109 (61%) |  29 of 43 (67%) | 28 of 41 (68%) |

**Every line alone in a raid** (`node bal_talents.js raids`): the same raids with and without it, its owner at the raided site; evidence saved for you, so more is better. "Before" is J2.6. "Now": the last numbers, but only 12 raids a line (see +-): a rough order, not a ranking. The middle one is +1.7. **Six lines are above twice the middle and several under half of it,** so the spread asked for is not reached: DEADSHOT, VETERAN HANDS, CLOSE QUARTERS, FOREMAN, SECOND HOLSTER and FORTIFIER are the strong ones, GHOST, RESONANCE, OVERPENETRATION and SWARM TACTICS the weak ones. The last column is the same talent on the street (`node bal_talents.js fights`, 216 fights against tier 3 enemies, measured before; the street effects were not changed).

| line | before | now | street, health saved a fight |
| --- | --- | --- | --- |
| DEADSHOT | +0.7 | +8.0 (+-3.1) | one more of the card |
| VETERAN HANDS | +0.7 | +7.5 (+-3.4) | one more of the card |
| CLOSE QUARTERS | -0.3 | +6.4 (+-3.0) | one more of the card |
| FOREMAN | +2.0 | +6.0 (+-1.6) | one more of the card |
| SECOND HOLSTER | +2.7 | +5.9 (+-1.6) | -0.5 |
| FORTIFIER | +1.6 | +5.8 (+-1.7) | -0.1 |
| QUICK DRAW | +0.1 | +5.0 (+-3.2) | -0.2 |
| STATIC BURST | +1.1 | +4.5 (+-2.7) | one more of the card |
| LONG SHOT | -0.2 | +4.3 (+-2.2) | +4.0 |
| RANGE FINDER | -0.6 | +3.0 (+-3.0) | one more of the card |
| OVERSEER | +0.9 | +2.4 (+-3.6) | one more of the card |
| WRECKER | -0.4 | +2.0 (+-1.1) | one more of the card |
| SHRAPNEL | +0.2 | +1.8 (+-3.5) | one more of the card |
| OVERRIDE | +1.4 | +1.3 (+-1.9) | +0.6 |
| CHAIN RUNNER | +0.7 | +1.1 (+-0.5) | +0.4 |
| AP ROUNDS | +0.7 | +1.0 (+-0.6) | +1.4 |
| EXECUTIONER | +1.1 | +0.6 (+-2.1) | +1.7 |
| OVERPENETRATION | -0.3 | +0.6 (+-0.9) | +5.3 |
| RESONANCE | +1.5 | +0.4 (+-1.1) | +3.8 |
| GHOST | +1.1 | +0.1 (+-0.1) | one more of the card |
| HEADHUNTER | +0.0 | - | +0.0 |
| SWARM TACTICS | +1.0 | -2.3 (+-3.5) | one more of the card |

Minors, one alone: truck +5.2, CAR FIRE +1.7, FOAM +1.0, BLACKOUT +0.2, DMZ +0.0, JAM -0.3.

- **Why it had to be so much.** In J2.6 the middle line was worth 0.7 of 78 evidence and all of them together did not change how a campaign ended. Two reasons, both found by measuring: only the one or two people near the corp's way bring a line (the rest are locked at sites that are not raided), and **what a raid costs is capped** (30%, 60%, 100%): with the evidence of the first tries nearly every raid ended at its cap with or without the lines. So the lines are larger and the raids start lower, where each evidence saved counts.
- **Far off on the street:** OVERPENETRATION saves 5.3 health a fight, three times the middle major. It was left alone, as the brief asks. FORTIFIER, QUICK DRAW and SECOND HOLSTER are worth nothing measurable on the street; their raid half carries them.

## Balance (J2.7, before the numbers above)

Strong netrun bot, quick raid bot (`--tries 1`), fresh seeds used for nothing else: 9201 to 9260 for crew and mixed, 9201 to 9240 for star. Tuned on 7301-7348 and 7401-7440. **On the 40 seeds all three played: crew 14 (35%), mixed 10 (25%), star 8 (20%)**; 12 campaigns were won only by the crew and 6 only by the star, which could still be chance.

| what | crew | mixed | star |
| --- | --- | --- | --- |
| won | **18 of 60 (30%)** | **16 of 60 (27%)** | **8 of 40 (20%)** |
| netruns, raids a campaign | 10.4, 3.8 | 10.7, 3.8 | 6.5, 4.8 |
| netruns lost, tier 1 | 1 of 153 (1%) | 1 of 157 (1%) | 2 of 118 (2%) |
| tier 2 | 87 of 255 (34%) | 89 of 255 (35%) | 5 of 112 (4%) |
| tier 3 | 80 of 160 (50%) | 90 of 174 (52%) | 0 of 12 (0%) |
| tries at the corp HQ lost | 40 of 58 (69%) | 41 of 57 (72%) | 8 of 16 (50%) |
| lost: HQ gone, nobody left | 26, 16 | 28, 16 | 32, 0 |
| netruns of whoever ran most: all, won campaigns | 30%, 33% | 30%, 31% | 82%, 100% |
| won campaigns where one ran more than half | 0 of 18 (0%) | 0 of 16 (0%) | 8 of 8 (100%) |
| pulled out a campaign; drew a raid | 0.9; 53 of 56 (95%) | 0.8; 46 of 50 (92%) | 4.0; 106 of 160 (66%) |
| a raid cost the HQ, by raid | 1.4% / 18.9% / 42.2% / 76.7% | 1.4% / 18.9% / 49.0% / 77.0% | 1.1% / 23.7% / 39.7% / 50.5% |

- **Raids stop a star, netruns stop a crew.** Star loses hardly any netrun, but every PULL OUT costs Heat, so it meets 4.8 raids instead of 3.8. Tougher enemies alone had the opposite effect: on tuning seeds star won 50% and crew 23 to 38% with PULL OUT at 8, 14, 20. With 12, 20, 28 and easier enemies it was 44% to 83%.
- **Help grows with the level** for GUNNER and HACKER, only in part for SAPPER and FIXER (numbers of help in the next chapter). One helper behind the strong bot, the same fights against tier 3 enemies with 14 more health:

| helper | won of 144 | health lost |
| --- | --- | --- |
| none | 9 | 14.19 |
| GUNNER 1 | 10 | 14.18 |
| GUNNER 3 | 48 | 10.53 |
| GUNNER 5 | 101 | 4.99 |
| SAPPER 1 | 12 | 14.01 |
| SAPPER 3 | 84 | 7.08 |
| SAPPER 5 | 78 | 7.36 |
| HACKER 1 | 8 | 14.34 |
| HACKER 2 | 27 | 12.56 |
| HACKER 3 | 65 | 8.47 |
| HACKER 4 | 84 | 6.42 |
| HACKER 5 | 105 | 4.22 |
| FIXER 1 | 16 | 13.59 |
| FIXER 2 | 24 | 12.67 |
| FIXER 3 | 24 | 12.74 |
| FIXER 4 | 34 | 11.76 |
| FIXER 5 | 34 | 11.76 |

| boss | crew: fights won | mixed: fights won | star: fights won | turns of a won fight, middle (least, most) |
| --- | --- | --- | --- | --- |
| AUTOCLAVE | 3 of 13 (23%) | 5 of 11 (45%) | 2 of 2 (100%) | 12 (3-42) |
| BLOOM | 4 of 12 (33%) | 2 of 12 (17%) | 2 of 4 (50%) | 9 (8-12) |
| HELIX | 1 of 5 (20%) | 1 of 7 (14%) | 1 of 4 (25%) | 10 (6-10) |
| INFORMED | 6 of 11 (55%) | 6 of 11 (55%) | 2 of 3 (67%) | 13 (7-16) |
| TRIAGE | 4 of 13 (31%) | 2 of 14 (14%) | 1 of 2 (50%) | 11 (9-14) |

| who runs | tier 1 | tier 2 | tier 3 | corp HQ | all |
| --- | --- | --- | --- | --- | --- |
| GUNNER | 53 of 55 (96%) | 40 of 85 (47%) | 33 of 70 (47%) | 8 of 15 (53%) | 134 of 225 (60%) |
| SAPPER | 100 of 100 (100%) | 72 of 122 (59%) | 73 of 118 (62%) | 10 of 38 (26%) | 255 of 378 (67%) |
| HACKER | 111 of 111 (100%) | 166 of 221 (75%) | 45 of 101 (45%) | 14 of 54 (26%) | 336 of 487 (69%) |
| FIXER | 44 of 44 (100%) | 56 of 82 (68%) | 13 of 45 (29%) | 2 of 8 (25%) | 115 of 179 (64%) |

- HACKER now grows with every level. FIXER gains from level 3 to 4 and nothing from 4 to 5 (probably because 27 block is already more than an attack takes); SAPPER gains nothing from 3 to 5. Those two need something else than a bigger number.
- **What is left.** Tier 3 is lost half the time, by people of level 1 to 3; with it at a third (health 19) the crew won 53%. The boss fights differ more than asked: INFORMED CONSENT is the easiest for these bots, HELIX the hardest. HACKER runners win the corp HQ least often. The raid at Heat 100 is still mostly at its cap.
- The careful raid bot (`--tries 3`) and more than 60 campaigns a plan were not run on these numbers.

| number in `growth.js` | J2.6 | J2.7 |
| --- | --- | --- |
| `STREET` tier 2, 3, 4: health | 10, 14, 8 | 14, 22, 23 |
| `STREET` tier 3: damage | 0 | 1 |
| `BOSS` damage | 2 | 1 |
| `FOE` autoclave: extra health in percent, damage | 172, 1 | 330, 3 |
| `FOE` bloom | 180, 0 | 660, 0 |
| `FOE` triage | 21, -1 | 82, 1 |
| `FOE` informed | 270, 1 | 480, 0 |
| `FOE` helix | 176, 0 | 510, 0 |
| `WAVE` troopers, by raid | 0, 1, 2, 1 | 0, 2, 3, 2 |
| `WAVE` evidence, by raid | 4, 26, 42, 32 | 16, 62, 68, 4 |
| `PULL_OUT` | 8 | 16, 24, 32 |

## Site lock, pull out, helpers (J2.6)

Whoever takes a site stays there until the next raid is over, so everybody runs; and everybody at the runner's back makes the runner stronger. **How often they help and how much changed in J2.9, see there.**

- **Lock.** The winner of a netrun, also of one that takes a site back, stays at that site until the next raid is over; then everybody is free. Locked people cannot run a netrun or try the corp HQ. In the raid they stand at their site: that post is filled and cannot be changed, and if the raid comes for it they hold it with every risk of a holder. A lost netrun or a lost try at the corp HQ locks nobody. Past Heat 100 nothing is different: every netrun draws a raid, so a lock lasts one raid.
- **PULL OUT** (`PULL_OUT` in `growth.js`) frees somebody at once, for Heat: 16 the first time, 24 the second, 32 every later one, from the start again after each raid (J2.7). The site stays yours with nobody there. If the Heat crosses a line, that raid comes at once, as hard as the tier of the site they left makes it; the button says so ("Heat +8, RAID"). No other price, no limit, so nobody is ever stuck.
- **Help** (`HELP` in `growth.js`). Everybody who does not run helps in every fight, locked or free, once, from level 2 on twice:

| class | what | level 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- | --- |
| GUNNER | damage | 4 | 10, twice | 16, twice | 22, twice | 28, twice |
| SAPPER | a charge | 6 | 13, twice | 21, twice | 28, twice | 35, twice |
| HACKER | JAM | 2 | 4, twice | 5 on 3 wedges, twice | 6 on 3 wedges, twice | 7 on 3 wedges, twice |
| FIXER | block | 4 | 11, twice | 19, twice | 27 on 3 wedges, twice | 35 on 3 wedges, twice |

Two of one class are two helps, each with its own number. The brief began with 4/6/9/12/16, 6/9/13/17/22, 2/2/3/3/4, 4/7/10/14/18, twice from level 4 on, and PULL OUT at 5; both were raised so that a crew beats a star (below). Level 1 is the help of J2.5, so with every lever at rest a fight is what it was.

**HACKER keeps JAM (measured in J2.6, with the numbers of then).** One helper behind the strong bot, the same 144 fights against tier 3 enemies each time, once with the numbers the brief began with (enemy health 6 above plain, 30 won without help) and once with the present ones (health 14 above, 9 won without help):

| helper | first numbers, level 3: won, health lost | level 5 | present numbers, level 3 | level 5 |
| --- | --- | --- | --- | --- |
| GUNNER | 66, 8.8 | 139, 0.8 | 33, 12.2 | 52, 10.2 |
| SAPPER | 75, 7.9 | 110, 4.1 | 52, 10.1 | 74, 7.9 |
| HACKER | 42, 10.9 | 68, 8.1 | 25, 12.7 | 27, 12.6 |
| FIXER | 40, 11.2 | 47, 10.4 | 25, 12.7 | 24, 12.7 |

JAM is worth less than damage and as much as block or more, so it was not widened to the neighbor wedges. HACKER and FIXER gain next to nothing from level 3 to 5 against stronger enemies: the first thing to look at if help is tuned again.

**Where the player sees it:** the name of whoever is locked under their site on the map; "until raid 2 is over", the price and PULL OUT on their card; "Who goes?" lists free people first and says who stands behind each; the raid marks locked posts; a line after the raid says who is free again; the log has locks and pull-outs. The first lock is explained in one sentence.

## Balance with the crew (J2.6, before the numbers above)

Strong netrun bot, quick raid bot (`--tries 1`), seeds 8001-8060 for every column. They were used for nothing else; the numbers were set on 7001-7030. J2.5 is the old build with its best plan. **star:** the strongest runs everything, is pulled out every time and gets every level first. **crew:** nobody is pulled out while anybody is free, levels to whoever has the fewest. **mixed:** free choice, planned up to the next raid; everybody to level 2, then the strongest.

| what | star | crew | mixed | J2.5 |
| --- | --- | --- | --- | --- |
| won | **44 of 60 (73%)** | **51 of 60 (85%)** | **54 of 60 (90%)** | **17 of 60 (28%)** |
| netruns, raids a campaign | 8.4, 3.6 | 10.4, 2.9 | 10.2, 2.7 | 13.5, 4.6 |
| netruns lost, tier 1 | 1 of 145 (1%) | 1 of 144 (1%) | 1 of 145 (1%) | 1 of 279 (0%) |
| tier 2 | 3 of 182 (2%) | 34 of 215 (16%) | 35 of 216 (16%) | 22 of 206 (11%) |
| tier 3 | 0 of 131 (0%) | 22 of 203 (11%) | 19 of 190 (10%) | 69 of 266 (26%) |
| tries at the corp HQ lost | 2 of 46 (4%) | 11 of 62 (18%) | 5 of 59 (8%) | 44 of 61 (72%) |
| people lost a campaign | 2.1 | 2.0 | 1.8 | 4.3 |
| netruns of whoever ran most: all, won campaigns | 95%, 98% | 36%, 37% | 34%, 34% | 67%, 92% |
| won campaigns where one ran more than half | 44 of 44 (100%) | 0 of 51 (0%) | 0 of 54 (0%) | 17 of 17 (100%) |
| won after the strongest was lost before Heat 50 | 3 of 4 (75%) | 2 of 4 (50%) | 2 of 4 (50%) | 2 of 18 (11%) |
| from Heat 50 on | 1 of 10 (10%) | 10 of 15 (67%) | 7 of 11 (64%) | 0 of 40 (0%) |
| pulled out a campaign; drew a raid | 5.6; 97 of 335 (29%) | 0.7; 19 of 40 (48%) | 0.3; 13 of 20 (65%) | - |
| everybody locked with 10 Heat or more to the next raid, in all campaigns | 0 (locked at all: 0) | 1 (locked at all: 2) | 1 (locked at all: 3) | - |
| the same with the careful raid bot: won | 40 of 60 (67%) | 52 of 60 (87%) | 52 of 60 (87%) | not run |

- **A crew beats a star.** With the careful raid bot 15 campaigns were won only by the crew and 3 only by the star; with the quick one 12 and 5, which alone could be chance. Mixed against star: 15 to 3 and 13 to 3. Mixed plays like a crew: nobody runs more than 44%.
- **Losing the strongest is no longer the end:** see the two rows; in J2.5 hardly any such campaign was won. Part of that is the weaker enemy: with bosses in between (step 4 below) 7 of 20 such crew campaigns were won.
- **Too easy: 90% where 15 to 40% was asked for.** With the levers of this step both cannot be had. The corp HQ is a job for one runner, so every bit of boss health hits a crew harder than a star:

| step (tuning seeds, each on the same 21 or 30) | crew | star |
| --- | --- | --- |
| 1. J2.4 enemies, PULL OUT 5, first help numbers | 0 of 3 (stopped) | 8 of 21 |
| 2. bosses a quarter, tier 3 health 8; PULL OUT 5 | 16 of 21 | 19 of 21 |
| 2b. the same, PULL OUT 8 | - | 13 of 21 |
| 3. bosses 45%, tier 3 health 14, PULL OUT 8, first help numbers | 8 of 21 | 11 of 21 |
| 3b. the same, more help from level 2, twice from level 3 | 13 of 21 | 10 of 21 |
| 4. the same, twice from level 2 | 17 of 30 | 15 of 30 |
| 5. bosses 75%, tier 3 health 10, help as in 3b | 7 of 30 | 9 of 30 |
| 6. bosses 60%, tier 3 health 18, help stronger still | 9 of 30 | 14 of 30 |
| **7. bosses 20%, tier 3 health 14, help as in 4: kept** | **28 of 30** | **20 of 30** |
| 8. as 7 with half as much more evidence in raids, at Heat 100 nearly double the extra (a try outside the brief, not kept) | 26 of 30 | 18 of 30 |

  The bot between raids was improved after steps 2 and 3b, so compare inside a step, not down a column. Percent of bosses: of the extra health of J2.4.
- What would make the game harder without helping the star has to come from outside these levers: a boss fight in which the crew counts for more, or Heat (a star needs only 8.4 netruns, a crew 10).

| number in `growth.js` | J2.4, J2.5 | J2.6 |
| --- | --- | --- |
| `STREET` tier 3: health, damage | 24, 1 | 14, 0 |
| `STREET` tier 4 (the street before the boss) | 22, 2 | 8, 1 |
| `BOSS` damage | 4 | 2 |
| `FOE` autoclave: extra health in percent, damage | 860, 4 | 172, 1 |
| `FOE` bloom | 900, 1 | 180, 0 |
| `FOE` triage | 104, -1 | 21, -1 |
| `FOE` informed | 1350, 3 | 270, 1 |
| `FOE` helix | 880, 2 | 176, 0 |
| `PULL_OUT` | - | 8 |

## Enemies

20 new ones in J2.2, 37 in all but the four new bosses (next chapter): six normal enemies a tier, nine elites, nine racks and AUTOCLAVE (and a training wheel). Each new one has one rule. Its line is on the fight screen, on the street map when you point at a step, and large in the middle of the wheel the first time it is met. What it does next is drawn at the rim, and the forecast has the rule in it.

**Who is met where** (`foesOf` in `street.js`, settled when the street is entered). No way through a street has the same enemy twice. The ones fought least in this campaign come first, equal ones by the seed. On one street in four an enemy of a lower tier turns up too, with the levers of the street's tier. No rack comes again before every other was fought. The rack at the end of the street that can open the corp HQ (the third tier 2 win) is the one that teaches the boss (`TEACH`): ISOLATION UNIT for AUTOCLAVE, CULTURE TANK for THE BLOOM, OVERFLOW WARD for TRIAGE, CONSENT DESK for INFORMED CONSENT, GENE VAULT for HELIX. Over 200 campaigns of 12 netruns (5, 4, 3 of tier 1, 2, 3; random ways) nobody is fought more than 3.6 times on average, 5 at most (`node bal.js meet --deals 200`).

**Every enemy alone** (`node bal.js enemies --deals 30`; J2.2, with every balance lever at rest; for the numbers of the game see Balance): 120 fights a bot, 30 a class, against the reference deck of its tier; elites and racks with that of tier 2; full health, two of the crew at home. "tier" is a number for normal enemies.

| enemy | tier | strong: won | turns | health lost | cards played | simple: won | turns | health lost | strong, by class: GUNNER, SAPPER, HACKER, FIXER |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AUTOCLAVE | boss | 47 of 120 (39%) | 28.8 | 7.0 | 75.5 | 8 of 120 (7%) | 10.4 | 3.0 | 63 / 17 / 30 / 47 |
| INTAKE DAEMON | 1 | 120 of 120 (100%) | 2.8 | 0.0 | 7.0 | 119 of 120 (99%) | 4.9 | 0.4 | 100 / 100 / 100 / 100 |
| SEPSIS CLUSTER | 1 | 120 of 120 (100%) | 3.0 | 0.0 | 7.6 | 110 of 120 (92%) | 5.4 | 1.4 | 100 / 100 / 100 / 100 |
| QUARANTINE WARDEN | elite | 120 of 120 (100%) | 3.5 | 0.0 | 10.7 | 101 of 120 (84%) | 5.8 | 0.8 | 100 / 100 / 100 / 100 |
| PURGE WARD | 2 | 120 of 120 (100%) | 3.9 | 0.0 | 12.0 | 120 of 120 (100%) | 6.5 | 0.3 | 100 / 100 / 100 / 100 |
| PREVENTATIVE CARE | 2 | 120 of 120 (100%) | 2.6 | 0.0 | 7.5 | 120 of 120 (100%) | 4.0 | 0.0 | 100 / 100 / 100 / 100 |
| FIREBREAK | 1 | 120 of 120 (100%) | 5.6 | 1.0 | 15.2 | 98 of 120 (82%) | 7.8 | 3.5 | 100 / 100 / 100 / 100 |
| CONTRAINDICATION | elite | 120 of 120 (100%) | 3.3 | 0.0 | 9.8 | 99 of 120 (83%) | 5.7 | 1.2 | 100 / 100 / 100 / 100 |
| SCAR TISSUE | elite | 120 of 120 (100%) | 3.0 | 0.0 | 8.8 | 111 of 120 (93%) | 5.1 | 0.6 | 100 / 100 / 100 / 100 |
| CRASH CART | elite | 120 of 120 (100%) | 3.7 | 0.0 | 11.3 | 88 of 120 (73%) | 5.5 | 2.0 | 100 / 100 / 100 / 100 |
| SEDATION WARD | elite | 120 of 120 (100%) | 2.9 | 0.0 | 8.7 | 110 of 120 (92%) | 5.0 | 0.4 | 100 / 100 / 100 / 100 |
| LIFE SUPPORT | elite | 120 of 120 (100%) | 4.4 | 0.0 | 13.8 | 80 of 120 (67%) | 6.3 | 1.6 | 100 / 100 / 100 / 100 |
| ISOLATION UNIT | rack | 116 of 120 (97%) | 5.3 | 0.3 | 17.0 | 79 of 120 (66%) | 7.0 | 1.8 | 100 / 87 / 100 / 100 |
| SURGICAL SUITE | rack | 117 of 120 (98%) | 4.2 | 0.2 | 13.0 | 66 of 120 (55%) | 5.0 | 1.9 | 100 / 90 / 100 / 100 |
| DIALYSIS LOOP | rack | 119 of 120 (99%) | 4.0 | 0.1 | 12.4 | 81 of 120 (68%) | 6.3 | 1.9 | 100 / 97 / 100 / 100 |
| DEFIB BANK | rack | 120 of 120 (100%) | 4.1 | 0.0 | 12.7 | 63 of 120 (53%) | 5.5 | 2.2 | 100 / 100 / 100 / 100 |
| STERILE FIELD | rack | 108 of 120 (90%) | 5.5 | 0.8 | 17.6 | 69 of 120 (58%) | 7.0 | 2.3 | 97 / 87 / 90 / 87 |
| WAITING ROOM | 1 | 120 of 120 (100%) | 3.7 | 0.0 | 9.7 | 109 of 120 (91%) | 5.9 | 0.6 | 100 / 100 / 100 / 100 |
| SPECIMEN BELT | 1 | 120 of 120 (100%) | 3.9 | 0.0 | 10.1 | 108 of 120 (90%) | 6.0 | 1.2 | 100 / 100 / 100 / 100 |
| NIGHT SHIFT | 1 | 120 of 120 (100%) | 3.4 | 0.0 | 8.8 | 120 of 120 (100%) | 5.7 | 0.1 | 100 / 100 / 100 / 100 |
| TRANSFUSION LINE | 2 | 115 of 120 (96%) | 3.6 | 0.3 | 11.2 | 49 of 120 (41%) | 4.5 | 2.1 | 100 / 87 / 97 / 100 |
| PILL DISPENSER | 2 | 120 of 120 (100%) | 4.6 | 0.0 | 15.1 | 76 of 120 (63%) | 7.6 | 1.9 | 100 / 100 / 100 / 100 |
| ISOLATION DOOR | 2 | 120 of 120 (100%) | 4.3 | 0.0 | 13.1 | 120 of 120 (100%) | 5.8 | 0.0 | 100 / 100 / 100 / 100 |
| GRAFT LAB | 2 | 115 of 120 (96%) | 4.8 | 0.6 | 15.2 | 86 of 120 (72%) | 6.0 | 1.4 | 97 / 97 / 90 / 100 |
| CULTURE DISH | 3 | 112 of 120 (93%) | 4.3 | 0.7 | 13.9 | 50 of 120 (42%) | 4.8 | 2.4 | 97 / 87 / 100 / 90 |
| CLINICAL TRIAL | 3 | 120 of 120 (100%) | 3.9 | 0.0 | 12.5 | 119 of 120 (99%) | 6.1 | 0.2 | 100 / 100 / 100 / 100 |
| BLOOD BANK | 3 | 119 of 120 (99%) | 3.3 | 0.1 | 10.5 | 25 of 120 (21%) | 4.4 | 2.6 | 100 / 97 / 100 / 100 |
| CENTRIFUGE | 3 | 120 of 120 (100%) | 3.2 | 0.2 | 10.3 | 61 of 120 (51%) | 4.0 | 1.9 | 100 / 100 / 100 / 100 |
| CODE BLUE | 3 | 120 of 120 (100%) | 4.3 | 0.0 | 13.7 | 118 of 120 (98%) | 6.9 | 0.1 | 100 / 100 / 100 / 100 |
| BILLING ENGINE | 3 | 120 of 120 (100%) | 4.1 | 0.0 | 12.4 | 93 of 120 (78%) | 5.9 | 1.0 | 100 / 100 / 100 / 100 |
| IRON LUNG | elite | 120 of 120 (100%) | 4.0 | 0.0 | 12.2 | 84 of 120 (70%) | 5.2 | 1.3 | 100 / 100 / 100 / 100 |
| RAPID RESPONSE | elite | 120 of 120 (100%) | 4.5 | 0.0 | 14.3 | 110 of 120 (92%) | 6.5 | 1.4 | 100 / 100 / 100 / 100 |
| NERVE CENTER | elite | 119 of 120 (99%) | 3.6 | 0.1 | 11.2 | 60 of 120 (50%) | 4.7 | 2.0 | 97 / 100 / 100 / 100 |
| CULTURE TANK | rack | 119 of 120 (99%) | 4.2 | 0.2 | 13.4 | 64 of 120 (53%) | 5.9 | 3.0 | 100 / 100 / 100 / 97 |
| OVERFLOW WARD | rack | 120 of 120 (100%) | 4.3 | 0.0 | 13.2 | 113 of 120 (94%) | 5.8 | 0.4 | 100 / 100 / 100 / 100 |
| GENE VAULT | rack | 116 of 120 (97%) | 3.3 | 0.4 | 9.9 | 60 of 120 (50%) | 4.0 | 2.0 | 93 / 93 / 100 / 100 |
| CONSENT DESK | rack | 116 of 120 (97%) | 3.9 | 0.4 | 9.4 | 54 of 120 (45%) | 5.1 | 2.0 | 97 / 93 / 97 / 100 |

- Every class beats every enemy. Weakest: SAPPER against AUTOCLAVE (17%).
- Two old ones play like INTAKE DAEMON (within half a turn, half a health, one and a half cards): SEPSIS CLUSTER and PREVENTATIVE CARE. None of the new ones does.
- The longest fight with a new enemy took 12 turns (PILL DISPENSER, simple bot). This table is from J2.2; then 3 of 240 fights against AUTOCLAVE were not over after 60 turns, now all are (next chapter).
- With the levers at rest the strong bot loses hardly any health to anybody but AUTOCLAVE: these enemies differ in how they are played, not in how dangerous they are.

## The five bosses

`bossOf` in `joined.js`: the seed of the city modulo five. All five share one frame: three phases by what is left of the corp, five abilities (each tier 3 site won switches one off for good), a fixed script, a forecast that has every rule in it, your last wedge never taken by a rule, a wedge taken by a rule costs 1 health like any other. The side of the fight lists the abilities: ON, OFF (site held), LIFTED (INFORMED CONSENT). `BOSS` in `growth.js` has one lever for the health of all bosses and one for their damage, both 0.

- **AUTOCLAVE** (seals your wedges): unchanged but for turn 40.
- **THE BLOOM**: its wedges are one mass with one health. It divides (buds in your ground, small and weak), consumes (takes a wedge you do not hold with enough health and block, and heals), rests (does nothing, takes double damage). In phase 3 buds blow up if left.
- **TRIAGE**: the wheel is nearly all yours. Patients land on your wedges, shown up to two turns ahead. TURN AWAY, a card for this fight only, stops one and hurts the corp HQ; if nobody lands at all, twice as much. The corp HQ has a health of its own: at 0 you have won. From phase 2 patients spread virus.
- **INFORMED CONSENT**: six conditions lie on you from turn 1. Three times it offers to lift one; every one you accept is a wedge billed at the end, which dies last.
- **HELIX**: wedges straight across are a pair, ATTACK fits STATUS, HEAL fits DEFEND. A fitting pair of one side acts stronger, yours too. More needles from phase 2, MUTATE cards change a letter for the rest of the fight, from phase 3 it rewrites letters, shown a turn ahead. While it has no fitting pair it takes double damage.

**Every boss fight ends.** Some AUTOCLAVE fights did not, because enrage only makes attacks and statuses stronger: when the corp was down to DEFEND and HEAL wedges, or its attackers mostly sealed, nobody could finish the other. The fix (`LATE`), for all five: from turn 40 on every turn costs 1 health, past shields. The fight says so from turn 1. No recorded old fight changed.

**Strength** (`node bal.js bosses`; J2.3, levers at rest): each boss alone against the reference decks, 30 fights a class and bot, another choice of abilities off for every seed.

| boss | abilities off | strong: won | by class: GUNNER / SAPPER / HACKER / FIXER | turns | health lost | longest | simple: won | turns | health lost | longest |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AUTOCLAVE | 0 | 38% | 63 / 17 / 30 / 43 | 28.1 | 7.7 | 51 | 7% | 10.3 | 3.2 | 52 |
| AUTOCLAVE | 3 | 83% | 97 / 73 / 83 / 77 | 13.5 | 2.8 | 48 | 23% | 9.2 | 2.9 | 49 |
| AUTOCLAVE | 5 | 99% | 100 / 97 / 100 / 100 | 7.3 | 1.0 | 26 | 28% | 5.9 | 2.0 | 14 |
| THE BLOOM | 0 | 47% | 77 / 60 / 27 / 23 | 8.2 | 4.1 | 14 | 19% | 6.6 | 3.0 | 12 |
| THE BLOOM | 3 | 78% | 77 / 77 / 87 / 70 | 6.3 | 1.3 | 11 | 53% | 6.9 | 2.7 | 13 |
| THE BLOOM | 5 | 96% | 97 / 100 / 100 / 87 | 5.7 | 0.9 | 11 | 83% | 6.8 | 2.1 | 10 |
| TRIAGE | 0 | 37% | 23 / 40 / 30 / 53 | 13.3 | 11.4 | 18 | 11% | 12.6 | 11.5 | 18 |
| TRIAGE | 3 | 87% | 87 / 87 / 83 / 90 | 14.2 | 5.6 | 20 | 70% | 12.9 | 6.3 | 16 |
| TRIAGE | 5 | 100% | 100 / 100 / 100 / 100 | 13.1 | 0.6 | 16 | 100% | 13.3 | 0.7 | 16 |
| INFORMED CONSENT | 0 | 34% | 7 / 37 / 50 / 43 | 10.0 | 3.9 | 16 | 4% | 7.6 | 3.5 | 20 |
| INFORMED CONSENT | 3 | 93% | 87 / 100 / 97 / 87 | 7.9 | 0.7 | 17 | 67% | 9.1 | 2.1 | 16 |
| INFORMED CONSENT | 5 | 100% | 100 / 100 / 100 / 100 | 5.2 | 0.0 | 7 | 98% | 7.2 | 0.1 | 13 |
| HELIX | 0 | 43% | 50 / 60 / 47 / 17 | 4.4 | 3.4 | 10 | 5% | 2.3 | 1.4 | 8 |
| HELIX | 3 | 74% | 77 / 83 / 77 / 60 | 4.7 | 2.2 | 10 | 18% | 3.6 | 2.6 | 8 |
| HELIX | 5 | 93% | 90 / 100 / 93 / 87 | 4.8 | 1.6 | 8 | 24% | 4.7 | 4.0 | 8 |

- Each boss is within 10 points of AUTOCLAVE for the strong bot in each row. Every class beats every boss with 3 off, at least 60 in 100. Weakest with none off: GUNNER against INFORMED CONSENT (7%), SAPPER against AUTOCLAVE (17%), FIXER against HELIX (17%) and THE BLOOM (23%), GUNNER against TRIAGE (23%).
- AUTOCLAVE is the slow one (28 turns with none off), HELIX the fast one (4 to 5, and a weak player can be gone in 2 or 3). Three in four fights it wins, it wins in phase 1, before its first pair is broken; from phase 3 on it never won. With 3 off a MUTATE card was played in 34 of 60 fights.
- The simple bot does far better against THE BLOOM, TRIAGE and INFORMED CONSENT than against AUTOCLAVE once abilities are off (53 to 70% against 23% with 3 off); HELIX is as hard for it as AUTOCLAVE.
- **Taking an offer of INFORMED CONSENT** was the better line for 9 of 12 decks with none off (in 64 of 180 single fights better than refusing all) and for 8 of 12 with 3 off (42 of 180).
- **The size of the deck.** A strong bot comes to the corp HQ with about 60 cards, the reference decks have 16. With 40 plain cards more and 2 abilities off, 36 fights each: AUTOCLAVE 33 to 13 wins, THE BLOOM 22 to 13, TRIAGE 22 to 12, INFORMED CONSENT 27 to 17, HELIX 22 to 18. Before call 35 TRIAGE went from 23 to 0.

Whole campaigns with the bosses as strong as they are now: chapter Balance.

## Files

| file | what |
| --- | --- |
| `growth.js` | every number and every line of tiers, Heat, levels, raid lines, stickers and HQ prices, and the balance levers. `NEUTRAL` puts all levers to rest, `set` changes numbers for a measurement |
| `joined.js` | the shape of the campaign, the moves, the save |
| `raid_rules.js` | the raid rules, begun as those of Slow Burn 13, with the raid lines in them; without talents and stickers every raid is equal to version 13 (`check.js raids`). `raid_bot.js`: its bot, the same moves in about 60% of the time |
| `fw_rules.js` | the 20 new enemies and their rules, one entry a rule. `make_net.js` puts it into `fw.js` |
| `fw_bosses.js` | the four new bosses, numbers, words and rules, the same way; and `LATE` |
| `street.js` | the netrun: crew, levels, street, the seam to a fight, rewards, MAINFRAME, finds. Its own numbers are in `RULES` |
| `hq_ui.js` | the HQ: map, Heat, wheels, /root, repair, recruit; the sticker screen |
| `net_ui.js`, `joined_page.js`, `index.html` | the other screens |
| `make_net.js` | writes the made files; `--check` compares. `fw.js`: the engine block of `four_wedge.html` (v28, commit `1b797efda`), word for word but for the hooks listed in `FW_EDITS`; each does nothing in a fight without a new rule, and `check.js files` takes them out again and compares. `goldens.gz`: its golden fights. `fight_ui.js`: its drawing, with `fight_glue.js` around it. `streetgen.js`: the streets of Campaign B. `raid.js`: `raid_rules.js` for the page. `raid_ui.js`: the page of Slow Burn 13 with the changes listed in `RAID_EDITS` |
| `node_api.js`, `log.js` | the whole campaign without a page; the game log |
| `bot.js`, `worth.json`, `camp_bot.js` | the netrun bots; the bot between raids: levels, stickers, repairs, which netrun, who runs |
| `check_foes.js`, `goldens_new.json` | the tests of the new enemies and 80 recorded fights with them; `node check_foes.js record` writes them again after a wanted change |
| `check_bosses.js`, `goldens_boss.json` | the tests of the bosses: every phase, every ability on and off, forecast equal to result, the cases of the calls below, 32 recorded fights; `node check_bosses.js record` |
| `bal_talents.js` | every talent alone: `raids` (its owner at the raided site), `fights` (tier 3 enemies), the same ones with and without it (J2.7). `MUTE` in `growth.js` switches one half off for a measurement |
| `fw_talents.js` | the twelve talents of level 2 on the street and the majors of J2.12: their rules, and their numbers (`PERKS[...].n`). `make_net.js` puts it into `fw.js` |
| `check_talents.js`, `check_traps.js` | the tests of J2.12: every changed card on all four types of wedge, on yours and on the corp's, forecast equal to result; every changed trap in the area of its owner, outside it and with `TALENT_REACH` own |
| `bal_worth.js` | measures every card and implant for `worth.json`; `write rows.json --old 0.5` writes it |
| `check_first.js` | the tests of J2.13 A: every enemy and every boss in turn 1, forecast equal to result; with `CORP_WAITS` 1 the recorded fights of J2.12 |
| `check_buy.js` | the tests of J2.13 B: buying, taking back, limits, prices, pieces gone after the raid |
| `bal_buy.js` | what bought pieces save in raids taken from campaigns (`bal.js campaigns --snaps dir/`), against a repair |
| `bal_haggle.js` | what a FIXER of each talent earns, spends and has after three netruns |
| `bal_turns.js` | how long fights are and from which turn on the winner stays the same, on fights taken from campaigns |
| `check_crew.js` | the tests of J2.6: the lock (A1 to A6), the pull-out (B1 to B3), help by level (C1 to C4), old saves |
| `check_ground.js` | the tests of J2.9: what a lost wedge costs in every way there is (`ground`), who rests over a street, a replay and a save (`rest`), the stop at the HQ in all three cases, the raid named there and a talent given there (`halt`) |
| `check_bits.js` | the tests of J2.10: fights begin without shields and each source of one works from 0, forecast equal to result (`shields`); the cost never rises when more burns, meets the old marks, and the bar, the result, the stop at the HQ, the line after a lost try and the node API give the same number (`bits`) |
| `check_texts.js` | the tests of J2.8: refusals, plays that do nothing, helper numbers, Heat, pieces in hand, boxes, implants and talents |
| `check_fixes.js` | the tests of J2.5: a way for every raid, a raid after every failed try, one health, cards, wheel words, posts, what is told |
| `check.js` | the tests, about three minutes on four processes (`JOBS=2` for fewer); `node check.js shape` plays one part. All parts but those in `TUNED` run with the levers at rest, so rules and golden fights do not move with the balance; `numbers` checks that the balance numbers reach every fight and raid and that the map says beforehand what comes |
| `bal.js` | `campaigns` (`--set file.json` other numbers, `--plan hqAt=3,who=best` another plan of the bot, `--plan plan=star`, `crew` or `mixed`; `--tries 1` a quicker raid bot, `--snaps dir/` keeps every street and raid as it began), `raids` (raids alone), `streets` (streets alone), `enemies` (every enemy alone), `bosses` (the bosses with abilities off; `--offers never` or `always` for INFORMED CONSENT), `meet` (how often each is met), `runner`, `table file.json` |

A save is the seed and the moves, played again when loaded. A save of another build is not loaded; the page, the node API and the log say why.

## Streets when you hold a lot (measured first)

A city has 10 to 17 districts besides the HQ. Over 40 seeds, raids of every kind found streets with up to 11 districts held. From 12 on some did not: 4 of 36 tries at 12, 4 of 27 at 13, 3 of 19 at 14, 1 of 11 at 15, 1 of 2 at 16. The smallest fix keeps the raid rules and only looks further: another of your sites, then your HQ, then a second draw, then without the plays you kept on the streets (they are gone then), then the DMZ as if it was theirs. **When all of that fails they start at the corp HQ** (J2.5): it is a place on the map, its ground is never yours, and it stands within reach of several of your sites in every city. There is no city and no number of sites any more where they find no way (`node check.js ways1 ways2 ways3 ways4`: 200 cities, from the first three sites to every one there is, all four kinds of raid, with and without a DMZ). About three in ten raids with 12 and more sites held come from there; with fewer it hardly ever happens, and all other raids are what they were. The search can take 2 seconds when nearly everything is held; it is done once a raid.

## What the player is told (J2.5)

- **Health is one number, 0 to 15,** on the street, in the fight, in rewards, shops and finds (`health` in `street.js`). The street still keeps the finer number (27 to 33 by class) under it, so no fight and no price changed; a patch-up says what it adds to the number shown, and is closed when it would add nothing.
- **The street:** pointing at a step says who waits there with their rule, what a rack pays and heals, and what a TERMINAL and a MAINFRAME are for.
- **The wheel:** the legend has a part ON THE WHEEL NOW that lists every word on the wheel as it stands (`WORDS` and `MARKS` in `fight_glue.js`). `node check.js wheel` draws thousands of wheels of every enemy and fails on a word without a line.
- **The fight is as high as the window.** The wheel gets what the hand leaves. More than six cards go under the side panels too. Every card keeps its text inside at 1400 x 860 in hands of up to twelve (the marks go into one column from eleven on).
- **Posts before a raid:** the site under attack for itself, the others once a kind with how many. Each press on a kind takes its next free site; the map still takes any site.
- **Before SEND IT** the page plays the turn out: the line under the wheel names the wedges the corp takes, those that come back in the same turn too, and what they cost. When the runner is lost, SEND IT is red and says NO WEDGE LEFT or HEALTH 0, and the middle of the wheel says LOST (`doomOf`, `lostIn`, `planSay` in `fight_glue.js`). `node check.js sent` compares all of it with the real turn.
- **A loss** names the fight, the step, the cause and what went with the runner.
- **Every site has its own name** (`siteName` in `raid_rules.js`), read from the city; saves hold nothing of it.
- **Whatever has a dotted line or a title says what it does as soon as it is pointed at** (`hinting` in `joined_page.js`): talents, implants, named combos, abilities.
- **Every name is used once** (`NAMES` in `growth.js`, and the raid cards in `raid_rules.js`); no name carries brackets (J2.8).
- **COMBOS** counts the campaign and, during a raid, this raid.
- **The end** says in two lines what decided it (`verdict` in `joined.js`), from the netruns and raids that were.

## Speed

One process: four long campaigns took 56, 62, 70 and 32 s before and 38, 42, 44 and 29 s after, move for move the same. The table below is measured with four side by side on a busy PC.

## Balance (J2.4, before the site lock)

The numbers of tier 3, tier 4 and the bosses below are those of J2.4; J2.6 changed them (Balance with the crew).

Everything here is measured with bots. The rules stayed as they were; only numbers in `growth.js` changed.

### The targets

| what | target | before (J2.3 numbers, seeds 1001-1012) | now (seeds 5001-5100) | |
| --- | --- | --- | --- | --- |
| campaigns won, strong pair, best plan | 25%, 20 to 30 | 12 of 12 | 26 of 100 | met |
| netruns in a won campaign | 10 to 14, none under 8 | 11.3 | 12.3, 11 to 15 | met |
| best moment for the corp HQ | after 3 or more tier 3 wins | any | 1 never won (0 of 24, but 5 won only 2 of 24 there); 4 and 5 about the same; 3 not clearly less | likely, not proven |
| raids seen in a won campaign | 3 or 4 | 3.0 | 3.1 | met |
| netruns lost, tier 1, 2, 3 | rising: 2 to 5%, more, most; 1 to 2 people a campaign | 0, 0, 0% | 0.3, 8, 33%; 1.8 people | tier 1 too easy for this bot |
| the same, simple bot | rising, tier 1 the easiest | 54, 35, 0% (J2.1 enemies) | 50, 86, 60% (tier 3: only 10) | tier 1 the easiest; tier 2 a cliff |
| where campaigns end | no cause over half | - | HQ gone at Heat 100: 43 of 74 (58%) | missed |
| bosses | within 15 points | 100% each | from the same 24 starts 50 to 63%; in the campaigns 2 to 9 of 20 | met side by side, not shown in campaigns |
| classes | all win; none 15 points behind | - | all win; in tier 3 at strength 8 and more GUNNER 96%, SAPPER 97%, HACKER 92%, FIXER 77% (10 of 13) | FIXER open: too few to say |
| credits | two thirds spent | 14% | 81% | met |
| a whole lost raid | not repaired in one go | 360 credits for 60% | 576 credits, 636 earned in a whole campaign | met |
| health lost in most won tier 2 and 3 streets | most | hardly any | see the table | missed |
| no street enemy wins over a third of its fights | - | - | at most 17% in tier 3 | met |

### Measured again after J2.5: 36%, too easy, numbers left as they are

Strong pair, new seeds each time, no crash, every campaign replayed the same. "Kinds" are the four raid kinds in order of Heat.

| what | J2.4 numbers, 6001-6100 | tier 3 health 26, 6101-6200 | bosses up, whole step, 6201-6260 | bosses up, half step, 6301-6340 (39: one cut by the time limit) |
| --- | --- | --- | --- | --- |
| won | 36 of 100 (6001-6060: 21 of 60) | 36 of 100 | 8 of 60 (13%) | 18 of 39 (46%) |
| netruns: won ones, all | 12.3, 14.3 | 12.0, 13.9 | 12.0, 13.7 | 12.3, 13.6 |
| raids: won ones, all | 3.1, 4.8 | 3.1, 4.6 | 3.1, 4.6 | 3.2, 4.2 |
| lost, tier 1 | 0 of 329 | 1 of 321 | 2 of 201 | 0 of 132 |
| lost, tier 2 | 23 of 344 (7%) | 14 of 322 (4%) | 27 of 213 (13%) | 7 of 128 (5%) |
| lost, tier 3 | 87 of 448 (19%) | 96 of 461 (21%) | 73 of 244 (30%) | 35 of 181 (19%) |
| corp HQ tries lost | 107 of 143 | 97 of 133 | 44 of 52 | 27 of 45 |
| campaigns that came to the corp HQ | 69 | 67 | 34 | 28 |
| HQ lost a raid, by kind | 0.3, 10.9, 26.1, 60.4% | 0.2, 10.9, 29.8, 64.9% | 0.2, 12.9, 35.0, 65.4% | 0.1, 12.7, 33.4, 69.3% |
| lost by: HQ gone, nobody left | 57, 7 | 54, 10 | 41, 11 | 17, 4 |
| won: BLOOM, TRIAGE, INFORMED, HELIX, AUTOCLAVE | 7, 8, 4, 9, 8 of 20 each | 9, 7, 6, 8, 6 of 20 each | 3, 2, 2, 1, 0 of 12 each | 6 of 8, 3 of 8, 1 of 7, 5 of 8, 3 of 8 |

Boss health in percent: whole step autoclave 950, bloom 1120, triage 132, informed 1700, helix 980; half step 905, 1010, 118, 1520, 930.

- The win rate is above the target of 20 to 30%. J2.4 measured 26 of 100 with the same numbers before the corp HQ, so some of the difference may be chance; together that is 62 of 200 (31%), but the failed-try raids of J2.5 are only in the second hundred.
- No step tried is good enough to keep. Tier 3 health did nothing. The whole boss step went under the target. The half step came out above the unchanged numbers, which harder bosses cannot cause: blocks of 40 to 60 campaigns on different seeds differ by more than these steps do.
- The next measurement should therefore play the same seeds under both numbers (6001-6100 again with the half and the whole step), not new seeds each time.

### The same campaigns, a strong and a weak player

100 campaigns on seeds 5001-5100, which were not used for anything else and were played once. The simple bot stands for a weaker player.

| what | strong netrun bot, careful raid bot | simple netrun bot, quick raid bot |
| --- | --- | --- |
| campaigns | 100, seeds 5001-5100 | 40, seeds 5001-5040 |
| won | 26% (26 of 100) | 0% (0 of 40) |
| netruns a campaign: won ones, all | 12.3 (11 to 15), 14.1 | -, 7.7 |
| raids: won ones, all | 3.1, 3.8 | -, 1.6 |
| tier 1 netruns lost | 0% (1 of 333), 3.3 a campaign | 50% (87 of 175), 4.4 a campaign |
| tier 2 netruns lost | 8% (27 of 337), 3.4 a campaign | 86% (74 of 86), 2.1 a campaign |
| tier 3 netruns lost | 33% (146 of 449), 4.5 a campaign | 60% (6 of 10), 0.3 a campaign |
| sites taken back, lost | 1% (1 of 122) | 60% (21 of 35) |
| people lost a campaign: netruns, raids, corp HQ | 1.8, 1.7, 1.5 | 4.7, 0.5, 0.1 |
| came to the corp HQ; won at the first try | 60% (60 of 100); 42% (25 of 60) | 3% (1 of 40); 0% (0 of 1) |
| won streets on which health was lost, tiers 1, 2, 3, corp HQ; health lost a street, won or lost | 8%, 14%, 18%, 73%; 0.4, 3.1, 10.5, 26.6 | 69%, 58%, 25%, -; 17.8, 26.0, 20.1, 28.5 |
| credits a campaign: earned; at the HQ; on the street; left | 636.0; 359.9; 158.2; 112.2 (81% spent) | 156.4; 115.2; 3.8; 37.3 (76% spent) |
| repairs, people hired | 4.9, 2.9 | 1.0, 1.5 |
| crashes, dead ends; replayed the same | 0; 100 of 100 | 0; 40 of 40 |

| how campaigns end | strong | simple |
| --- | --- | --- |
| HQ gone in a raid of Heat 100, a try had failed before: no | 35 | 4 |
| won | 26 | 0 |
| crew gone at the corp HQ | 19 | 0 |
| HQ gone in a raid of Heat 100, a try had failed before: yes | 8 | 0 |
| crew gone | 6 | 35 |
| the raid right after a failed try at the corp HQ | 6 | 1 |

"A try had failed before" separates two ways to the same end: 35 campaigns never saw the corp HQ, 8 had tried. Taken together with the crew gone there and the raid right after, 33 of 74 lost campaigns were lost by a failed try, 41 before one.

### Every number that changed

| number in `growth.js` | from | to | why |
| --- | --- | --- | --- |
| `STREET` tier 1: health, damage, energy | 0, 0, 0 | 3, -1, 1 | the easiest tier for a weak player, who takes the hits, without being empty for a strong one |
| tier 2: health | 0 | 10 | health slows a strong player and does not kill a weak one; with 7 health and 1 damage the simple bot lost 86%, and it still does (74 of 86) |
| tier 3: health, damage | 0, 0 | 24, 1 | where a strong runner can be lost for the first time |
| tier 4 (the street before the boss): health, damage | 0, 0 | 22, 2 | who comes there has 60 to 80 cards; without it the street was free |
| `BOSS` damage | 0 | 4 | the same for all five |
| `FOE` autoclave: health in percent, damage | - | 860, 4 | each boss about as likely to be beaten by the same runners (see The bosses) |
| `FOE` bloom | - | 900, 1 | |
| `FOE` triage | - | 104, -1 | its one pool falls only by TURN AWAY: every percent counts far more than elsewhere |
| `FOE` triage: hit, rush, mass (J2.5; at rest in `TRIAGE`) | 5, 3, 2 | 11, 4, 4 | what one TURN AWAY takes, patients in a wave of phase 2, patients a turn in phase 3: the fight was twice as long as any other |
| `FOE` informed | - | 1350, 3 | |
| `FOE` helix | - | 880, 2 | |
| `FOE` nerve: health | - | -2 | NERVE CENTER won half of its first tier 1 fights with more health |
| `FOE` transfusion, graft: health, damage | - | -2, -1 | they stopped the simple bot in half of its tier 2 fights |
| `FOE` pill: health | - | -2 | the same |
| `WAVE.TROOPERS`, by kind of raid | 0, 0, 0, 0 | 0, 1, 2, 1 | with all upgrades and raid lines raids cost next to nothing (0, 3, 9, 0% of the HQ) |
| `WAVE.SPECIALS` | 0, 0, 0, 0 | 0, 2, 2, 2 | the same |
| `WAVE.EVIDENCE` | new | 4, 26, 42, 32 | the same; the finest of the three |
| `REPAIR`: first price, more each time | 8, 4 | 15, 6 | a whole lost raid of Heat 75 (60%) took 12 repairs, 360 credits; now 576, nearly all a campaign earns |
| `RECRUITING` | 12, 6 | 40, 25 | a crew can run out, and credits have something to buy |

Not changed: levels, Heat, the lines of the raids, what opens a tier or takes an ability off the boss, what a lost raid or netrun costs, staying behind, `PRICE`, starting health, healing, elites, every card, implant, talent, sticker and raid upgrade. No golden fight had to be recorded again: all 97, 80 and 32 are played with the levers at rest and are the same as before.

### Raids, classes, bosses, enemies

The raids in those campaigns:

| raid | strong: played, burned to the last | evidence left of | HQ lost | HQ after it | simple: played, burned | HQ lost |
| --- | --- | --- | --- | --- | --- | --- |
| Heat 25 | 100, 97% | 0.0 of 43.2 | 0.0% | 100.0% | 30, 83% | 1.0% |
| Heat 50 | 101, 35% | 14.4 of 82.2 | 11.8% | 88.2% | 19, 11% | 25.3% |
| Heat 75 | 116, 28% | 30.8 of 116.8 | 31.7% | 64.8% | 8, 0% | 49.5% |
| Heat 100 and later | 67, 6% | 79.6 of 213.4 | 74.5% | 20.9% | 8, 13% | 66.9% |

Raids alone (`node bal.js raids`), with the upgrades and raid lines somebody has by then. The troopers, trucks and bikes of the game are in, the evidence added by kind of raid is not (the campaign adds it):

| raid | careful bot: left of the evidence, cost | quick bot | plain bot | seconds: careful / quick / plain |
| --- | --- | --- | --- | --- |
| Heat 25 (12) | 0.3 of 39.8, -0.3% | 0.3 of 39.8, -0.2% | 2.9 of 39.8, -1.5% | 2.5 / 0.9 / 0.2 |
| Heat 50 (12) | 16.8 of 59.2, -18.3% | 15.3 of 59.2, -16.4% | 22.2 of 59.2, -22.6% | 4.7 / 1.9 / 0.5 |
| Heat 75 (12) | 21.7 of 78.3, -38.8% | 22.0 of 78.3, -35.0% | 34.9 of 78.3, -53.8% | 6.6 / 2.9 / 0.5 |
| Heat 100 (12) | 30.3 of 95.8, -65.4% | 41.6 of 95.8, -85.4% | 53.8 of 95.8, -97.9% | 5.6 / 2.9 / 0.4 |

Who ran (all campaigns; "with 3 levels or more" leaves out the starters sent when nobody else was left):

| class | tier 1 won | tier 2 | tier 3 | tier 3, with 3 levels or more | corp HQ | campaigns won by | simple: tier 1 | tier 2 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| GUNNER | 124 of 124 (100%) | 85 of 96 (89%) | 87 of 120 (73%) | 86 of 92 (93%) | 10 of 46 (22%) | 10 | 15 of 46 (33%) | 0 of 16 (0%) |
| SAPPER | 134 of 135 (99%) | 98 of 101 (97%) | 96 of 135 (71%) | 96 of 109 (88%) | 8 of 49 (16%) | 8 | 30 of 56 (54%) | 11 of 30 (37%) |
| HACKER | 151 of 152 (99%) | 110 of 122 (90%) | 110 of 157 (70%) | 107 of 125 (86%) | 6 of 55 (11%) | 6 | 47 of 79 (59%) | 1 of 31 (3%) |
| FIXER | 44 of 44 (100%) | 17 of 18 (94%) | 10 of 37 (27%) | 10 of 19 (53%) | 2 of 22 (9%) | 2 | 10 of 29 (34%) | 0 of 9 (0%) |

The bosses:

| boss | campaigns won, strong | fights at the boss won | turns | campaigns won, simple |
| --- | --- | --- | --- | --- |
| AUTOCLAVE | 10% (2 of 20) | 40% (2 of 5) | 8.8 | 0 of 8 |
| THE BLOOM | 20% (4 of 20) | 21% (4 of 19) | 6.5 | 0 of 8 |
| TRIAGE | 30% (6 of 20) | 46% (6 of 13) | 36.7 | 0 of 8 |
| INFORMED CONSENT | 25% (5 of 20) | 45% (5 of 11) | 8.2 | 0 of 8 |
| HELIX | 45% (9 of 20) | 50% (9 of 18) | 5.3 | 0 of 8 |

Which boss somebody gets decides less than this table looks like: 20 campaigns each, and only 7 to 15 of them came to the corp HQ. From the same 24 starts, each a runner of strength 8 and more with all five abilities off, with the street before the boss: AUTOCLAVE 12 won, THE BLOOM 14, TRIAGE 15, INFORMED CONSENT 13, HELIX 12 (50 to 63%). HACKER is strong against TRIAGE (7 of 7) and weak against THE BLOOM (1 of 7).

**TRIAGE is half as long since J2.5** (the tables above are from before). The same strong runners before and after, 214 starts with 3, 4 or 5 abilities off: 93 won before (43%), 86 after (40%); about 33 turns before, about 16 after. With all five off: 44 of 63 before, 34 of 63 after; with 3 or 4 off 49 of 151 before, 52 after. A TURN AWAY that takes more makes the fight short but nearly free (24 of 24 won), and more health for the corp HQ only makes it long again; so in phases 2 and 3 more patients come at once.

Every enemy on the street, "lost of fights, health lost a fight", most dangerous for the strong bot first:

| enemy | strong: fights lost, health lost a fight: tier 1 | tier 2 | tier 3 | simple: tier 1 | tier 2 |
| --- | --- | --- | --- | --- | --- |
| CULTURE DISH | - | - | 29 of 171, 5.3 | - | - |
| CENTRIFUGE | - | - | 26 of 169, 4.7 | - | - |
| CLINICAL TRIAL | - | - | 23 of 174, 4.0 | - | - |
| CODE BLUE | - | - | 22 of 171, 4.0 | - | - |
| BILLING ENGINE | - | - | 20 of 175, 3.5 | - | - |
| BLOOD BANK | - | - | 18 of 164, 3.6 | - | - |
| GENE VAULT | 0 of 53, 0.1 | 2 of 34, 1.9 | 1 of 32, 2.3 | 2 of 8, 7.5 | 2 of 3, 18.0 |
| NERVE CENTER | 0 of 148, 0.0 | 7 of 93, 2.2 | 1 of 86, 1.0 | 2 of 27, 1.6 | 0 of 2, 0.0 |
| SCAR TISSUE | 0 of 131, 0.0 | 6 of 104, 2.1 | 1 of 88, 0.5 | 3 of 20, 5.5 | 5 of 6, 22.5 |
| STERILE FIELD | 2 of 59, 1.0 | 0 of 22, 0.2 | 0 of 45, 0.0 | 2 of 15, 1.8 | 0 of 2, 3.0 |
| PURGE WARD | 0 of 8, 0.0 | 1 of 153, 0.5 | 1 of 5, 6.0 | 0 of 3, 0.0 | 13 of 29, 14.5 |
| PILL DISPENSER | 0 of 5, 0.0 | 2 of 161, 0.4 | 0 of 2, 0.0 | 0 of 1, 0.0 | 15 of 30, 14.2 |
| LIFE SUPPORT | 0 of 133, 0.0 | 2 of 101, 0.7 | 1 of 96, 0.5 | 6 of 29, 5.5 | 1 of 3, 10.7 |
| QUARANTINE WARDEN | 0 of 126, 0.0 | 1 of 103, 0.4 | 2 of 104, 0.5 | 0 of 26, 0.3 | 2 of 3, 18.7 |
| ISOLATION UNIT | 0 of 42, 0.0 | 1 of 43, 0.7 | 0 of 32, 0.0 | 2 of 11, 4.5 | 0 of 2, 0.0 |
| DEFIB BANK | 0 of 48, 0.1 | 1 of 25, 1.3 | 0 of 46, 0.3 | 4 of 17, 5.7 | 1 of 3, 11.3 |
| CONSENT DESK | 0 of 42, 0.0 | 1 of 49, 0.5 | 0 of 29, 0.1 | 2 of 16, 3.4 | 1 of 3, 9.0 |
| ISOLATION DOOR | 0 of 2, 0.0 | 1 of 149, 0.2 | 0 of 5, 0.0 | 0 of 3, 0.0 | 12 of 33, 11.0 |
| PREVENTATIVE CARE | 0 of 3, 0.0 | 1 of 155, 0.2 | 0 of 5, 0.0 | 0 of 3, 0.0 | 3 of 25, 3.5 |
| INTAKE DAEMON | 0 of 221, 0.0 | 0 of 4, 0.0 | 1 of 5, 6.0 | 14 of 114, 5.8 | - |
| CRASH CART | 0 of 134, 0.0 | 1 of 109, 1.0 | 0 of 95, 0.2 | 1 of 23, 2.7 | 0 of 4, 5.5 |
| RAPID RESPONSE | 0 of 149, 0.0 | 0 of 90, 0.0 | 0 of 103, 0.1 | 0 of 19, 0.0 | 0 of 3, 0.7 |
| SURGICAL SUITE | 0 of 58, 0.0 | 0 of 30, 0.2 | 0 of 33, 0.0 | 0 of 10, 0.0 | - |
| SEPSIS CLUSTER | 0 of 221, 0.1 | 0 of 3, 2.0 | 0 of 4, 0.0 | 26 of 114, 8.0 | - |
| NIGHT SHIFT | 0 of 229, 0.0 | 0 of 4, 0.0 | 0 of 2, 0.0 | 0 of 114, 0.0 | - |
| IRON LUNG | 0 of 141, 0.0 | 0 of 91, 0.0 | 0 of 97, 0.1 | 0 of 24, 0.0 | 0 of 5, 0.0 |
| WAITING ROOM | 0 of 221, 0.0 | 0 of 6, 0.0 | 0 of 3, 0.0 | 2 of 106, 1.1 | - |
| GRAFT LAB | 0 of 1, 0.0 | 0 of 157, 0.0 | 0 of 6, 0.0 | 0 of 1, 0.0 | 5 of 28, 6.0 |
| CONTRAINDICATION | 0 of 147, 0.0 | 0 of 84, 0.2 | 0 of 93, 0.1 | 0 of 22, 0.5 | 3 of 5, 15.8 |
| DIALYSIS LOOP | 0 of 56, 0.1 | 0 of 26, 0.2 | 0 of 33, 0.1 | 3 of 17, 5.2 | - |
| TRANSFUSION LINE | 0 of 4, 0.0 | 0 of 158, 0.0 | 0 of 3, 0.0 | 0 of 4, 0.0 | 11 of 29, 10.9 |
| SEDATION WARD | 0 of 132, 0.0 | 0 of 105, 0.0 | 0 of 94, 0.0 | 3 of 19, 4.1 | 0 of 3, 0.0 |
| CULTURE TANK | 0 of 44, 0.0 | 0 of 46, 0.2 | 0 of 27, 0.0 | 2 of 14, 2.9 | 0 of 2, 5.0 |
| OVERFLOW WARD | 0 of 53, 0.0 | 0 of 40, 0.0 | 0 of 27, 0.1 | 0 of 11, 0.0 | 0 of 1, 0.0 |
| SPECIMEN BELT | 0 of 226, 0.0 | 0 of 3, 0.7 | - | 0 of 112, 0.2 | - |
| FIREBREAK | 0 of 230, 0.4 | 0 of 8, 0.0 | 0 of 1, 0.0 | 34 of 121, 9.5 | - |

### When to go to the corp HQ, and other plans

None of these lines is from the final numbers: they come from tuning rounds, on tuning seeds. Added up, 3 won 17 of 60, 4 won 32 of 92, 5 won 28 of 92: no difference between them that chance would not make. After 2 was never tried, after 0 the bot cannot go in a way that says anything. The same seeds for each line; the numbers of the round stand beside it because they moved a little between rounds.

| plan | won | round |
| --- | --- | --- |
| corp HQ after 1 tier 3 win | 0 of 24 | w1 |
| after 5 | 2 of 24 | w1, the same seeds (a bad stretch) |
| after 3, 4, 5 | 7, 11, 11 of 32 | s1 |
| after 3, 4, 5 | 10, 13, 10 of 28 | j1, easier bosses |
| after 4, 5 | 8, 7 of 32 | q1 |
| one netrun more in tier 1 before tier 2 | 9 of 40, against 9 of 40 | t1 |
| one person brought on instead of two | 7 of 24, against 10 of 24 | f1 |

The test campaigns were played with 5 only, so "best plan" means the one the bot uses, not one shown to be best. The bot follows: corp HQ after 5, whoever gains most for the risk runs, everybody to level 2 and then the strongest, repair whenever there are credits. The other plans (`who=best`, `who=home`, `levels=spread`, `levels=stack`, `repair=late`) are built in and **were not compared** with the final numbers.

### What the win rate hangs on

Two numbers matter most: the health of the bosses, and how hard tier 3 is for whoever goes there first. Measured by playing recorded starts again (24 strong starts against every boss, 96 tier 3 streets), not whole campaigns:

| number | lower | now | higher |
| --- | --- | --- | --- |
| health of all bosses, 25% less / more: tries won | 73% (88 of 120) | 55% (66 of 120) | 28% (33 of 120) |
| tier 3 health 16 / 24 / 32: won by strength 6 to 11 | 42 of 43 | 40 of 43 | 33 of 43 |
| tier 3 damage 0 / 1 / 2: the same | 43 of 43 | 40 of 43 | 33 of 43 |

Strength is 0.8 a level, 0.25 an implant and 0.07 a card more than at the start. Below 4 nobody but one ever won tier 3, from 12 on nobody lost it, at any of these numbers. Three in five campaigns come to the corp HQ and nearly all wins are first tries, so 10% more or less boss health should move the campaigns won by roughly 4 to 5 points (worked out from these, not played). Whole campaigns of 40 on the same seeds went from 20% to 28% with tier 3 health 26 to 24, tier 1 and 2 one lower and the bosses 2 to 5% stronger: the first tier 3 netrun counts as much as the boss. Both come from few games; the chance error of 40 campaigns is about 14 points, of 100 about 9.

### Six campaigns

Six of the test campaigns, told by `node D:/rc_tmp/j24/story.js <seed>` from the bot's moves.

**Won**
- **5022, TRIAGE.** WIRE (SAPPER) runs everything: 2 netruns in tier 1, 3 in tier 2, 5 in tier 3, never a health point missing at the end of one. Two people hired at Heat 14 and 30 for later. Raids at Heat 30, 58 and 78 cost 0, 8 and 0% of the HQ. Corp HQ at Heat 88 with level 5, 69 cards and 31 implants, all five abilities off: won with 24 of 30 health.
- **5024, HELIX.** RELAY (FIXER), 2, 3 and 5 netruns, some of them without Heat. Two raids, both burned to the last. Corp HQ at Heat 70 with 92 cards and 29 implants: won without losing health. The spare people never ran.
- **5057, TRIAGE, at the second try.** MOTH (SAPPER) wins 9 netruns; the raid at Heat 75 takes 60% of the HQ and a person, and 7 repairs and a new SAPPER take 257 credits. At Heat 95 MOTH falls at TRIAGE. FLINT makes one more tier 1 netrun, then SALT (SAPPER, level 4, 17 cards, 4 implants) goes at Heat 107 and wins with 4 health left.

**Lost**
- **5021, HQ gone at Heat 100.** KITE (GUNNER) wins 8 netruns and never loses health. The raid at Heat 82 leaves 56 evidence: 60% of the HQ and KITE, who was in it. 8 repairs bring the HQ back to 80%, 285 credits are gone. SALT, level 2 with the starter deck, falls in tier 3 at the first fight; the raid at Heat 100 takes the rest.
- **5042, crew gone.** SALT (GUNNER) falls in tier 2 at GENE VAULT, the second netrun there. Two more people with starter decks fall at the same site; NULL wins it and the next one and is lost in the raid at Heat 54. Nobody else is strong: three fall at the first fight of tier 3, the last at Heat 74, with 90% of the HQ standing.
- **5020, crew gone at the corp HQ.** FLINT (SAPPER) wins 10 netruns, three raids cost nothing. At Heat 102, with all five off, FLINT falls at AUTOCLAVE. DRIFT (27 cards) falls on the way there, then seven more with starter decks, one after the other, without a raid in between because every district is held.

### What is left

- **HQ gone at Heat 100 is more than half of the losses** (43 of 74). It is where a campaign ends that was lost before: 35 of the 43 never came to the corp HQ, because the strongest runner was gone and nobody else is strong enough. Of the 40 campaigns that never came there the strongest fell in tier 3 in 23, in tier 2 in 3, and in 14 not in a netrun (mostly lost in a raid). The 33% lost in tier 3 is mostly what follows: 118 of the 146 were runners below strength 4, sent because nobody better was left; only 18 were of strength 8 or more. A starter deck never won tier 3 (0 of 92), and a city has only about seven netruns of tier 1 and 2 to bring somebody else on. That is a matter of the rules (one level a netrun, a lost runner is lost with everything), not of a number here.
- **Tier 1 cannot be right for both bots.** What costs the strong one 2 to 5% there loses the simple one more than half. The easier side was taken.
- **Tier 2 is a cliff for a weak player** (86% lost): the deck of one or two streets is not enough for it.
- **Health is hardly touched on a won street** by the strong bot: a fight is either won clean or lost. More damage does not change that, it only loses the weak ones sooner.
- **With every district held the corp HQ could be tried again and again without a raid** (18 of the campaigns above ended with three tries or more). Since J2.5 a raid follows every failed try, so those campaigns would go another way now; the numbers of this chapter are from before.

## The netrun bots

`simple` is the bot of the four-wedge checks: it plays each position out three turns without further cards, with the real turns of the wheel; on the street it takes the first way and cards of its own family. `strong` searches the cards of a turn together (6 lines side by side, 10 against the boss), counts all five turns of the wheel the next step may make, holds powers and helpers for their worth, and picks its way, cards, implants and purchases by measured worth. It knows only what a player sees: not the next turn of the wheel, not the draw pile, not what a node will offer (`check.js bot`).

These street tables are from J2.0; levels and the corp HQ without some of its abilities came later. Single streets, both bots on the same seeds (101-136, every family three times). Reference decks: the family's own cards and up to three plain implants, chosen by hand (`REF` in `bal.js`), not what a strong player would have found.

| tier | deck | simple bot | strong bot | fights won, simple | fights won, strong | strong: lost to | turns a fight, simple / strong |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | starter | 16 of 36 (44%) | 36 of 36 (100%) | 167 of 187 (89%) | 246 of 246 (100%) | - | 6.0 / 3.4 |
| 1 | reference | 15 of 36 (42%) | 36 of 36 (100%) | 167 of 188 (89%) | 246 of 246 (100%) | - | 5.9 / 3.7 |
| 2 | starter | 15 of 36 (42%) | 36 of 36 (100%) | 171 of 192 (89%) | 250 of 250 (100%) | - | 5.4 / 3.2 |
| 2 | reference | 20 of 36 (56%) | 35 of 36 (97%) | 184 of 200 (92%) | 247 of 248 (100%) | lifesup 1 | 5.3 / 3.4 |
| 3 | starter | 23 of 36 (64%) | 36 of 36 (100%) | 203 of 216 (94%) | 252 of 252 (100%) | - | 5.4 / 3.1 |
| 3 | reference | 19 of 36 (53%) | 36 of 36 (100%) | 191 of 208 (92%) | 252 of 252 (100%) | - | 5.1 / 3.2 |
| corp HQ | starter | 1 of 36 (3%) | 24 of 36 (67%) | 202 of 237 (85%) | 282 of 294 (96%) | autoclave 11, lifesup 1 | 5.2 / 5.5 |
| corp HQ | reference | 4 of 36 (11%) | 31 of 36 (86%) | 214 of 246 (87%) | 294 of 299 (98%) | autoclave 5 | 5.4 / 5.2 |

A street won by the strong bot with a starter deck brings 7.1 cards, 3.3 implants, 50.0 credits, in 6.9 fights; 6.1 s to play.

Health lost on a street (won or lost), tiers 1, 2, 3, corp HQ: simple 22.5, 17.8, 15.2, 30.2; strong 1.0, 0.7, 0.1, 7.8, of 27 to 33.

One runner through all of it, with what they found, seeds 101-124:

| one runner, street after street | simple bot | strong bot |
| --- | --- | --- |
| tier 1 | 12 of 24 (50%) | 24 of 24 (100%) |
| tier 2 | 9 of 12 (75%) | 24 of 24 (100%) |
| tier 3 | 9 of 9 (100%) | 24 of 24 (100%) |
| then the corp HQ | 2 of 9 (22%) | 24 of 24 (100%) |
| all four | 2 of 24 (8%) | 24 of 24 (100%) |
| what they bring to the corp HQ | 30.6 cards, 8.1 implants | 31.5 cards, 10.4 implants |

**The streets do not stop a strong player.** Fights end in three turns, almost no health is lost, and tier 3 is no harder than tier 1. The strong bot was tried in variants against the boss on seeds 1-3; the tables use other seeds.

## Design calls

What the plan left open or could not be done as written.

1. **Raid lines reach the DMZ beside their district.** Without that, nobody's line ever worked in the DMZ, where most of a raid is planned.
2. **CQB:** in its area a roadblock may go up right at them. **WRECKER:** its extra roadblock can be used at any time, from the start. **SECOND HOLSTER:** the kind of trap is chosen when it is placed. **GHOST:** raises the limit in the DMZ only for its area.
3. **17 majors are offered.** FAST LEARNER is not: levels are given, not earned by running.
4. **The signature chosen at level 2** replaces the signature card of the starter deck if it is another one. Its raid line starts then; a person of level 1 has none. The second signature of CROSS-TRAINED is drawn, not chosen.
5. **BANKER, MENDER:** "somebody else ran" means the netrun just before the raid.
6. **HARD** is a raid drawn by a netrun of tier 2 or 3, and every raid at Heat 100. Each raid after the first at Heat 100 begins with 12 more evidence.
7. **GHOST PROTOCOL** does nothing past Heat 100.
8. **Sites taken back** pay ground, a level, cards and credits, no raid upgrade, and never count towards opening a tier.
9. **DMZ districts** come back with any netrun beside them and are on offer themselves only when nothing else is.
10. **Every tier 3 district is tied to one ability of the boss,** shown on the map from the start. Every city has exactly five; a city that does not offer enough of every tier is drawn again.
11. **You choose who holds the site in raid 1 too.** The lesson streets of Slow Burn's first raid are gone, its hints stay.
12. **With no site left, a raid comes for your HQ.**
13. **The wedge at 80% cracks first,** and the wheel shows the line of each. A new sticker can go on any empty wedge, also a cracked one.
14. **A netrun on offer may bring a recruit:** one chance in two with a free place. It is the same person you could hire at the HQ.
15. **CELL DISCIPLINE and DEEP BENCH** give a level bound to that person.
16. **Repair and recruit** have no limit but credits. Each use makes the next one dearer for the rest of the campaign.
17. **Enemy damage has a lever** by tier (`damage` in `STREET`): so much more for every hit of a corp ATTACK. Wheel, forecast and bots use the changed number. The others are health, energy, an earlier speed-up, starting health, healing, and the chance of an elite.
18. **Kept from J2.0:** streets have no upgraded cards; offers are not limited to a class; credits are safe only from a SERVER RACK on; an implant without a price costs 16; a rack on the way holds an elite; the corp HQ is the same street at every try and never gets stronger; health carries over a street (27 to 33 by class); undo stops at any draw or die; "Win this netrun" (a test button) gives 7 cards, 3 implants and 50 credits.

J2.2, the new enemies:

19. **The corp acts from turn 1** (J2.13; before, every corp wedge was jammed in turn 1). RAPID RESPONSE claims from turn 1 on; WAITING ROOM's first sleeper wakes in turn 3, as its own rule says.
20. **"Defended" is block:** RAPID RESPONSE and OVERFLOW WARD are turned away by any block the marked wedge holds once your side has acted. A wedge they take costs 1 health like any other lost wedge; the last wedge is never taken by a rule.
21. **ISOLATION DOOR:** the wedge behind the door still acts. The corp's last wedge has no door, so the fight can always be won.
22. **CLINICAL TRIAL** copies only cards that sit on a wedge. A first card that plays at once is copied nowhere.
23. **CULTURE DISH** stops growing 8 above a wedge's full health, or a neglected fight would never end. Wedges taken this turn do not grow.
24. **BLOOD BANK:** six hits that hurt fill the bag; it heals 3 on every corp wedge at the end of that turn.
25. **CODE BLUE** revives a wedge at the end of the next turn with 5 health, so you have one whole turn to take one beside it.
26. **GRAFT LAB:** the 3 health go to every corp neighbor of a taken wedge. The sum is the same in any order; the order decides who gets it.
27. **CULTURE TANK** puts its bud on a wedge of yours beside one of its own (costs 1 health). Taken back in time the wedge has its old health again. It stops at your last two wedges.
28. **CONSENT DESK** always has the same handicap, COPAY: the first card each turn costs 1 more. Its offer is a button that stays until you take it.
29. **PILL DISPENSER:** the pill weakens your strongest ATTACK wedge by 2; the wheel marks it. The pill does not count against your hand.
30. **IRON LUNG** halves rounded up, per hit, after block.
31. **A tier 1 street can hold seven normal fights** on one way, and tier 1 has six normal enemies: the seventh is then one of tier 2.
32. **Two names are close to old ones:** the enemy BLOOD BANK and the implant BLOOD BANK, TRANSFUSION LINE and the talent TRANSFUSION.

J2.3, the bosses. Where a rule is not the one of `HQ_BOSSES.md`, the reason is given.

33. **All:** the turn 40 rule is new. The phases of THE BLOOM and TRIAGE come at two thirds and one third of their health; INFORMED CONSENT's at 6 and 3 corp wedges left, HELIX's at 7 and 5. The names of the abilities are mine.
34. **THE BLOOM:** one health for the whole mass (the first prototype had one for each wedge). It also reaches from its buds, else its own buds walled it in and it hardly ever consumed. Holding takes 8, 10, 12 health and block by phase, without more for each bud, so the number can be read off the rim. A consumed wedge costs 1 health, like every other lost wedge. Resting doubles the damage (old: half as much again) and it does nothing, or nobody waited for it. When the mass is dead its buds are too. What takes a wedge outright (EXECUTE, MASTER KEY) takes that wedge only and leaves the health of the mass alone.
35. **TRIAGE:** the cards are shuffled into the deck as decided, but **a new hand without a TURN AWAY gets the next one out of the deck on top**. Six cards in the 60 a runner brings were hardly ever drawn, and the boss was lost to in 10 of 18 tries: the better the street went, the worse the odds. The card is called TURN AWAY because a card TRIAGE exists.
36. **TRIAGE, landing:** costs 1 health. Block on the wedge comes off the patient's health; enough block and nobody lands (no damage to the corp HQ for that, but the turn can count as nobody landed). One landing on a corp wedge adds its health to it. SEALED IN is 8 block, not a seal, so it can be played against. One sent back comes again two turns later (old: one), to be seen in time. In phase 3 only one turn ahead is shown.
37. **INFORMED CONSENT:** RESTRAINT makes your wedges under a needle act once less; the design's hold on moving the wheel has nothing to hold here, this deck hardly moves it. An offer comes every second turn from phase 2 on and is declined by SEND IT. The bill takes your weakest wedges, 6 health each, without a cost in health, and nothing of yours reaches them while others stand. RINSE washes every turn. Each accepted offer also brings enrage a turn sooner.
38. **HELIX, the start:** all six pairs fit, but two of them are yours (ATTACK with STATUS): with all six the corp's you would have no ground to begin on.
39. **HELIX, the bond:** ATTACK +1, HEAL and DEFEND +2, for both sides; STRONG BONDS and THIRD BOND add 5 each on its side only, 10 in phase 2 and 20 in phase 3. The bonus grows because a boss of pairs gets weaker with each one broken; with the same bonus all the way nobody ever lost to it after the first. Enrage from turn 6 is there for the same reason. A STATUS wedge in a pair carries VIRUS by itself, yours too.
40. **HELIX, the cards:** three MUTATE cards at each new phase, a different set. One comes to hand with the next turn and the others go to the discard pile (design: all of them there): fights are over before the pile is shuffled again, and nobody ever saw one. A card is used up. A mode card (TURRET MODE and the like) changes what a wedge does this turn, not its letter.
41. **HELIX, rewriting:** its own misfits first; with none to mend, a letter of one of your fitting pairs. It fails if one end has changed hands by then. Double damage is settled at each hit, so breaking its last pair counts at once.
42. **HELIX, needles:** one more at phase 2 and then every second turn (every turn with FAST SPLICING), three at most.
43. **Boss cards** are in the deck for that fight only; they are never offered or kept.

J2.4, the balance:

44. **The boss has numbers of its own** (`BOSS` and its entry in `FOE`). The tier 4 numbers are for the street before it only: added to TRIAGE's one pool they made it unbeatable.
45. **Single enemies have their own numbers** (`FOE`), on top of those of the tier: four a little easier (NERVE CENTER, TRANSFUSION LINE, GRAFT LAB, PILL DISPENSER), the five bosses each as hard as the others.
46. **Evidence by kind of raid** (`WAVE.EVIDENCE`) is new beside troopers and trucks. The map's forecast has it in.
47. **Tier 1 hits 1 less and gives 1 more energy in the first turn of a fight,** but its wedges have 3 more health: a weak player takes the hits, a strong one blocks them. So the first netruns are the easiest for the one and still not free for the other.
48. **Nothing about the player changes any of it.** All numbers go by tier, kind of raid, or name of the enemy.
49. **The corp HQ stands first in the list of netruns** as soon as it is open. The list scrolls by itself; the button under it stays free.
50. **A raid may start at the corp HQ** when no other start works (J2.5). It is on the map with its own red mark, and the map says THEY START HERE, CORP HQ.
51. **Health is what the fight counts:** 15 at the start, everywhere, never percent. The street keeps its finer count inside, so no fight changed; a patch says the health it gives, rounded as the fight would.
52. **BLOOD BANK (ENEMY) and BLOOD BANK (IMPLANT)** instead of a new name for one of them. The card and the boss TRIAGE are told apart the same way.
53. **Posts are listed by kind of site,** the raided one always alone on top. Pressing a kind takes its next free site; a certain one is taken on the map.
54. **TRIAGE: more patients in phases 2 and 3,** beside the bigger TURN AWAY. The two numbers asked for could not do it alone. Its ability FULL WARDS adds one on top as before.
55. **Who waits is shown at every step of the street,** also far ahead, since the fights were settled when the street was entered.
56. **Staying behind pays nothing** but the HQ: no upgrade, no health back, one play kept (`STAYED` in `raid_rules.js`, with that reason beside it). The bar and the button now say so; the result was right.
57. **5% health at a whole HQ** is worth nothing; the bar says so. The rule is as before.
58. **The fight card OVERCLOCK keeps its bare name:** it is in every starter deck and on every list. Only the raid card got (RAID), which is enough to tell them apart.
59. **A kept play that makes no way longer** may still be placed; the page says why it can help (another way is as short, they do not come through there, or GRIDLOCK slows them on it).
60. **Site names** are two words, the second always the kind. The lists have eight first words a kind; a ninth of a kind would get a number (never seen in 400 cities).
61. **An ability of a boss that is switched off** shows its name only; what it did is there on pointing. So the health and the rest stay in view.

J2.6, the crew:

62. **PULL OUT is also offered on "Who goes?".** A raid it draws comes at once and the netrun chosen there is not begun.
63. **GHOST PROTOCOL does not make a pull-out free,** and a pull-out does not use it up.
64. **Past Heat 100 a pull-out draws no raid** (no line is left to cross); the next netrun does.
65. **The site they come for next was fixed before the lock,** when the raid before was over, and that rule was kept. So a site just taken is raided only by the raid of Heat 100, which comes for several sites at once, or when they cannot reach the one they wanted. In most raids the locked are elsewhere, and somebody free has to hold the raided site.
66. **Nobody free and nobody at the raided site:** the raid is played with nobody there, and nobody is lost for it.
67. **The raid of Heat 100 asks for somebody at each place** only as far as people are free.
68. **Locked people get levels and help** like everybody else.
69. **The test buttons "After raid 2" and "Corp HQ"** start with nobody locked.
70. **HACKER keeps JAM** (see above).

J2.7, talents in both halves:

71. **PULL OUT starts at 16, not 8** (16, 24, 32): with 8, 14, 20 a star won more often than a crew.
72. **BANKER and MENDER work after every raid,** no longer only when somebody else ran the netrun before it (replaces 5).
73. **A signature taken as a talent** is one more copy of that card on the street; a person's own signature did nothing there before.
74. **HACKER from level 3 and FIXER from level 4** also reach the next wedge of the same side left and right: wedges mostly alternate sides, so "the wedge beside it" would often have been the other side's.
75. **RANGE FINDER** is now a longer reach of JAM, **COMBO** gives roadblocks back, **CLOSE QUARTERS** lets one more roadblock go up a round: their old lines did nothing measurable.
76. **No small effect "a roadblock moves further":** tried, and no raid changed for it.
77. **The raids of `WAVE` start lower than they could,** see Talents: above that they end at their cap whatever is done.

J2.9, lost ground, helpers, the stop:

78. **A ▮ still takes one whole lost wedge,** whatever the lever says.
79. **HAIR TRIGGER counts the first lost wedge twice,** so at the present number it costs 4; its text takes the number from the lever.
80. **The one health of a turn from turn 40 of a boss fight** (`LATE`) stays 1: no wedge is lost there.
81. **Health stops at 0,** and the turn is still played out; who won and lost health and wedges in one turn has lost.
82. **A raid drawn by PULL OUT comes at once,** as before: you are at your HQ already when you press it.
83. **At the stop there is no netrun, no try at the corp HQ and no PULL OUT.** Whoever is locked stays where they are for that raid.
84. **A level need not be given at the stop;** the button to the posts is always there.
85. **A recruit hired at the stop** is there for the raid.
86. **How long somebody rests goes by the level they help with,** TRAINER included.
87. **Whoever helped in the fight before the last SERVER RACK or the boss still rests there.** Nothing wakes them but fights.
88. **FIXER reaches three wedges from level 3,** like HACKER, as the brief has it; it was level 4.
89. **"RESTS: 1 more fight" counts the fight at hand:** they are back in the next.
90. **The bots** hold a helper back when an elite, a rack or the boss comes within the fights they would rest for, more so the stronger the help.
91. **THE BLOOM and TRIAGE have less health too,** though the brief would rather have left them: with helpers resting, TRIAGE was beaten in 1 of 74 tries. No boss lost anything but health.
92. **The raid of Heat 100 brings more evidence** (4 to 56 more), so that a star does not gain from the easier streets.

J2.10, no free shields, every bit counts:

93. **The straight line runs between the marks of the bar as they are for that raid,** in whole pieces of evidence, so on a mark the cost is exactly the old one.
94. **The bar no longer writes a cost on every zone,** only the one that counts now, or the one pointed at. The zones keep what they bring.
95. **Who stays behind is asked also when it only lowers the cost,** not just when it reaches the next mark: it saves health now.
96. **The node API gives each zone's cost as a range,** and `wouldCost` for the evidence left now.
97. **LAST LINE** (J2.11) gives a shield in every fight and keeps its block; the bots count it as 5, one more than BALLAST (set by hand, not measured).
98. **The bots value a ▮** as half a lost wedge while the fight goes on, and the four shield items were measured again from 0 (`worth.json`). The raid bot already burned what it could to the end of every raid; now each bit pays.
99. **Bosses lost health only.** TRIAGE has hardly any extra health left (10%): its attacks are what makes it hard, and they were not to be touched.
