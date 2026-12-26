# The joined campaign (J2.3)

A campaign map you choose netruns on freely, Heat that draws raids, and the corp HQ at the end. A netrun is a street of Campaign B with the four-wedge fight on every fighting step; a raid is Slow Burn 13. Whole and error free, **not balanced**: nothing here is tuned, every new lever is neutral.

Open `index.html` (no server needed). `?seed=3` starts campaign 3, `&jump=raid2` starts after two raids, `&jump=last` with the corp HQ open.

## How it runs

1. An upgrade for the raids, then your HQ.
2. **The map:** every district beside your ground is a netrun. Tier 1 is open from the start, tier 2 after 2 won of tier 1, tier 3 and the corp HQ after 3 won of tier 2. The map names what each one pays, its Heat, and the raid it draws, with their way.
3. **Won:** the ground, a level to give, cards and implants for who ran, credits for the cell. Tier 2 and 3 also pay a raid upgrade (one of three), tier 3 also takes one ability from the boss of the corp HQ for good. **Lost:** who ran is gone with level, deck and implants.
4. **Heat** rises by 7, 8 or 10 a netrun, won or lost, 12 for a site you had and lost. The netrun that takes it over 25, 50, 75 or 100 draws that raid; past 100 every netrun draws one.
5. **A level** is a choice of three. Level 2: a signature. Levels 3 to 5: a major and two minors. A signature or a major counts on the street and has a **raid line**: it works on the ground its owner is posted at, and in the DMZ beside it, or for the whole cell.
6. **/root** has five wedges. Five firsts bring a sticker each (one of three). Every fifth of its health the HQ loses cracks a wedge; its sticker does nothing until the HQ is healed.
7. **Between raids** credits repair the HQ (+5%) and hire people, dearer each time.
8. **The corp HQ** holds one of five bosses. The seed draws it, the map names it and its five abilities from the first day. Win it and the campaign is won. Lost: who ran is lost, and a raid comes at the present Heat. No limit on tries.
9. Lost: the HQ is gone, or nobody is left.

## Enemies

20 new ones in J2.2, 37 in all but the four new bosses (next chapter): six normal enemies a tier, nine elites, nine racks and AUTOCLAVE (and a training wheel). Each new one has one rule. Its line is on the fight screen, on the street map when you point at a step, and large in the middle of the wheel the first time it is met. What it does next is drawn at the rim, and the forecast has the rule in it.

**Who is met where** (`foesOf` in `street.js`, settled when the street is entered). No way through a street has the same enemy twice. The ones fought least in this campaign come first, equal ones by the seed. On one street in four an enemy of a lower tier turns up too, with the levers of the street's tier. No rack comes again before every other was fought. The rack at the end of the street that can open the corp HQ (the third tier 2 win) is the one that teaches the boss (`TEACH`): ISOLATION UNIT for AUTOCLAVE, CULTURE TANK for THE BLOOM, OVERFLOW WARD for TRIAGE, CONSENT DESK for INFORMED CONSENT, GENE VAULT for HELIX. Over 200 campaigns of 12 netruns (5, 4, 3 of tier 1, 2, 3; random ways) nobody is fought more than 3.6 times on average, 5 at most (`node bal.js meet --deals 200`).

**Every enemy alone** (`node bal.js enemies --deals 30`): 120 fights a bot, 30 a class, against the reference deck of its tier; elites and racks with that of tier 2; full health, two of the crew at home. "tier" is a number for normal enemies.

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
- The strong bot loses hardly any health to anybody but AUTOCLAVE: these enemies differ in how they are played, not in how dangerous they are. That is for the tuning to come.

## The five bosses

`bossOf` in `joined.js`: the seed of the city modulo five. All five share one frame: three phases by what is left of the corp, five abilities (each tier 3 site won switches one off for good), a fixed script, a forecast that has every rule in it, your last wedge never taken by a rule, a wedge taken by a rule costs 1 health like any other. The side of the fight lists the abilities: ON, OFF (site held), LIFTED (INFORMED CONSENT). `BOSS` in `growth.js` has one lever for the health of all bosses and one for their damage, both 0.

- **AUTOCLAVE** (seals your wedges): unchanged but for turn 40.
- **THE BLOOM**: its wedges are one mass with one health. It divides (buds in your ground, small and weak), consumes (takes a wedge you do not hold with enough health and block, and heals), rests (does nothing, takes double damage). In phase 3 buds blow up if left.
- **TRIAGE**: the wheel is nearly all yours. Patients land on your wedges, shown up to two turns ahead. TURN AWAY, a card for this fight only, stops one and hurts the corp HQ; if nobody lands at all, twice as much. The corp HQ has a health of its own: at 0 you have won. From phase 2 patients spread virus.
- **INFORMED CONSENT**: six conditions lie on you from turn 1. Three times it offers to lift one; every one you accept is a wedge billed at the end, which dies last.
- **HELIX**: wedges straight across are a pair, ATTACK fits STATUS, HEAL fits DEFEND. A fitting pair of one side acts stronger, yours too. More needles from phase 2, MUTATE cards change a letter for the rest of the fight, from phase 3 it rewrites letters, shown a turn ahead. While it has no fitting pair it takes double damage.

**Every boss fight ends.** Some AUTOCLAVE fights did not, because enrage only makes attacks and statuses stronger: when the corp was down to DEFEND and HEAL wedges, or its attackers mostly sealed, nobody could finish the other. The fix (`LATE`), for all five: from turn 40 on every turn costs 1 health, past shields. The fight says so from turn 1. No recorded old fight changed.

**Strength** (`node bal.js bosses`): each boss alone against the reference decks, 30 fights a class and bot, another choice of abilities off for every seed.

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

**Whole campaigns**, seeds 1 to 40, 8 with each boss, quick raid bot:

| boss | strong netrun bot: campaigns won | tries at the corp HQ won | simple bot: campaigns won | tries at the corp HQ won |
| --- | --- | --- | --- | --- |
| AUTOCLAVE | 8 of 8 | 8 of 8 | 5 of 8 | 5 of 5 |
| THE BLOOM | 8 of 8 | 8 of 8 | 3 of 8 | 3 of 3 |
| TRIAGE | 8 of 8 | 8 of 11 | 3 of 8 | 3 of 15 |
| INFORMED CONSENT | 8 of 8 | 8 of 8 | 3 of 8 | 3 of 9 |
| HELIX | 8 of 8 | 8 of 8 | 4 of 8 | 4 of 4 |

No crash, no dead end, all 80 replayed the same from the save. A try is the whole street before the boss. What people find on the way flattens four of the five; TRIAGE stands out, because its health falls only by TURN AWAY and a strong deck does not shorten it.

## Files

| file | what |
| --- | --- |
| `growth.js` | every number and every line of tiers, Heat, levels, raid lines, stickers and HQ prices, and the balance levers |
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
| `check.js` | the tests, about two minutes on four processes; `node check.js shape` plays one part |
| `bal.js` | `campaigns`, `raids` (raids alone), `streets` (streets alone), `enemies` (every enemy alone), `bosses` (the bosses with abilities off; `--offers never` or `always` for INFORMED CONSENT), `meet` (how often each is met), `runner`, `table file.json` |

A save is the seed and the moves, played again when loaded. A save of another build is not loaded.

## Streets when you hold a lot (measured first)

A city has 10 to 17 districts besides the HQ. Over 40 seeds, raids of every kind found streets with up to 11 districts held. From 12 on some did not: 4 of 36 tries at 12, 4 of 27 at 13, 3 of 19 at 14, 1 of 11 at 15, 1 of 2 at 16. The smallest fix keeps the raid rules and only looks further: another of your sites, then your HQ, then a second draw, then without the plays you kept on the streets (they are gone then), then the DMZ as if it was theirs. If all of that fails they find no way: no raid comes, and the map says so beforehand.

## Speed

One process: four long campaigns took 56, 62, 70 and 32 s before and 38, 42, 44 and 29 s after, move for move the same. The table below is measured with four side by side on a busy PC.

## Raids alone (nothing tuned)

Raids of every kind with the upgrades and raid lines somebody has by then. careful: the bot of Slow Burn 13. quick: the same with one try. plain: no planning ahead.

| raid | careful bot: left of the evidence, cost | quick bot | plain bot | seconds: careful / quick / plain |
| --- | --- | --- | --- | --- |
| Heat 25 (12) | 0.3 of 39.8, -0.3% | 0.3 of 39.8, -0.2% | 2.9 of 39.8, -1.5% | 2.6 / 1.1 / 0.2 |
| Heat 50 (12) | 12.6 of 59.2, -13.5% | 12.4 of 59.2, -13.5% | 20.8 of 59.2, -21.0% | 4.7 / 2.2 / 0.4 |
| Heat 75 (12) | 24.0 of 78.3, -40.0% | 26.7 of 78.3, -45.5% | 35.2 of 78.3, -52.5% | 5.6 / 2.2 / 0.4 |
| Heat 100 (12) | 33.2 of 95.8, -77.1% | 35.9 of 95.8, -83.3% | 52.3 of 95.8, -95.8% | 4.7 / 2.8 / 0.3 |

## Whole campaigns (nothing tuned)

With the enemies of J2.2, seeds 1-12:

| what | strong netrun bot, careful raid bot | simple netrun bot, quick raid bot |
| --- | --- | --- |
| campaigns won | 12 of 12 | 7 of 12 |
| netruns won, tier 1 | 24 of 24 | 22 of 46 (48%) |
| netruns won, tier 2 | 36 of 36 | 24 of 53 (45%) |
| netruns won, tier 3 | 24 of 24 | 13 of 21 (62%) |
| corp HQ, tries won | 12 of 12 | 7 of 9 |
| netruns a campaign, with the corp HQ | 8.0 | 10.8 |
| fights a campaign, turns a fight | 54.4, 2.2 | 54.8, 5.4 |
| people lost a campaign | 0.1 | 5.7 |
| lost to, most first (tiers 1 to 3) | nobody | PILL DISPENSER 8, TRANSFUSION LINE 8, FIREBREAK 7, GRAFT LAB 5, IRON LUNG 5 |
| crashes, dead ends; replayed the same | 0; 12 of 12 | 0; 12 of 12 |

For the strong bot nothing changed. The simple one no longer wins every tier 3 netrun (14 of 14 before), so difficulty runs backwards less than it did.

This table is from before the four new bosses; for those see The five bosses. The tables below are those of J2.1, with the 16 enemies of then.

The bot between raids, the careful raid bot, the strong netrun bot.

| what | 40 campaigns, seeds 1-40 |
| --- | --- |
| campaigns won | 40 of 40 (100%) |
| tier 1 netruns | 2.1 a campaign, won 86 of 86 (100%); lost to - |
| tier 2 netruns | 3.0 a campaign, won 120 of 120 (100%); lost to - |
| tier 3 netruns | 2.0 a campaign, won 80 of 80 (100%); lost to - |
| lost sites taken back | 0.0 a campaign, won 0 of 0 |
| netruns a campaign | 8.2 with the corp HQ (8 to 9); between two raids 2.7 |
| came to the corp HQ | 40 of 40 (100%) |
| won there | 40 of 40 (100%) campaigns, 40 of 40 (100%) tries; lost to - |
| at the first try there | Heat 56.6 (50 to 65), tier 3 won: 2 in 40 campaigns, level of who went 4.5 |
| won at try | try 1 40 |
| how campaigns end | won 40 |
| people lost | raid 1; 0.0 a campaign |
| raids a campaign | 2.0; somebody stayed behind in 0 |
| raids of the kind of Heat 25 | 40 played, all burned in 40, 0.0 of 38.0 left, HQ -0.0%, HQ after it 100.0%, raid lines there 3.5 |
| raids of the kind of Heat 50 | 40 played, all burned in 32, 2.0 of 56.6 left, HQ -2.6%, HQ after it 97.4%, raid lines there 7.3 |
| levels | 7.2 won a campaign, 7.2 spent; people (also lost ones) ended at level 2: 112, 3: 39, 4: 21, 5: 21, 1: 1 |
| stickers | 5.0 a campaign: clean 40, first 40, five 40, tier2 40, tier3 40 |
| stickers cracked after a raid | 0.0 on average, some in 1 of 80 (1%) raids |
| credits | 345.1 earned, 23.1 spent at the HQ (0.6 repairs, 1.4 recruits), 319.9 never spent |
| fights a campaign | 55.3 (6.8 a netrun, 2.1 turns a fight) |
| netrun moves a campaign | 807.0 |
| a won street of tier 1 brings | 6.8 cards, 3.3 implants, 46.3 credits |
| a won street of tier 2 brings | 7.3 cards, 3.2 implants, 40.5 credits |
| a won street of tier 3 brings | 7.7 cards, 3.0 implants, 42.3 credits |
| netruns won by level of who ran | level 1: 40/40, level 2: 148/148, level 3: 64/64, level 4: 44/44, level 5: 30/30 |
| netruns won by family | block 1/1, chain 2/2, delay 4/4, disable 4/4, drain 1/1, fire 74/74, haywire 7/7, mark 120/120, pointer 4/4, rewire 14/14, splash 4/4, virus 91/91 |
| crashes, dead ends | 0; replay the same in 40 of 40, at most 844 ms |
| time | 35.5 s a campaign, 11.4 s of it the streets, 23.8 s the raids, at most 70 s |

The same with the simple netrun bot and the quick raid bot, which stand for a weaker player:

| what | 12 campaigns, seeds 1-12 |
| --- | --- |
| campaigns won | 7 of 12 (58%) |
| tier 1 netruns | 2.9 a campaign, won 16 of 35 (46%); lost to sepsis 5, firebreak 4, dialysis 3, lifesup 2, contra 1, defib 1, scar 1, sterile 1, surgical 1 |
| tier 2 netruns | 3.1 a campaign, won 24 of 37 (65%); lost to sepsis 3, contra 2, warden 2, defib 1, dialysis 1, firebreak 1, lifesup 1, purge 1, surgical 1 |
| tier 3 netruns | 1.2 a campaign, won 14 of 14 (100%); lost to - |
| lost sites taken back | 0.0 a campaign, won 0 of 0 |
| netruns a campaign | 7.8 with the corp HQ (3 to 13); between two raids 3.0 |
| came to the corp HQ | 8 of 12 (67%) |
| won there | 7 of 8 (88%) campaigns, 7 of 8 (88%) tries; lost to crash on step 5 1 |
| at the first try there | Heat 72.1 (55 to 97), tier 3 won: 2 in 7, 0 in 1 campaigns, level of who went 3.6 |
| won at try | try 1 7 |
| how campaigns end | won 7, nobody left after netrun 4, nobody left after corp HQ 1 |
| people lost | netrun 32, raid 3, corp HQ 1; 3.0 a campaign |
| raids a campaign | 1.6; somebody stayed behind in 0 |
| raids of the kind of Heat 25 | 8 played, all burned in 8, 0.0 of 39.0 left, HQ -0.0%, HQ after it 100.0%, raid lines there 1.9 |
| raids of the kind of Heat 50 | 8 played, all burned in 3, 13.3 of 59.8 left, HQ -15.3%, HQ after it 84.8%, raid lines there 4.6 |
| raids of the kind of Heat 75 | 3 played, all burned in 1, 20.3 of 74.0 left, HQ -40.0%, HQ after it 57.3%, raid lines there 1.0 |
| levels | 4.5 won a campaign, 4.5 spent; people (also lost ones) ended at level 2: 31, 1: 26, 3: 9, 4: 3, 5: 2 |
| stickers | 3.3 a campaign: clean 8, first 8, five 8, tier2 8, tier3 7 |
| stickers cracked after a raid | 0.2 on average, some in 4 of 19 (21%) raids |
| credits | 253.1 earned, 92.3 spent at the HQ (2.3 repairs, 2.3 recruits), 160.8 never spent |
| fights a campaign | 46.0 (5.9 a netrun, 5.0 turns a fight) |
| netrun moves a campaign | 978.9 |
| a won street of tier 1 brings | 6.8 cards, 2.7 implants, 49.0 credits |
| a won street of tier 2 brings | 7.0 cards, 2.6 implants, 47.9 credits |
| a won street of tier 3 brings | 6.8 cards, 2.1 implants, 47.6 credits |
| netruns won by level of who ran | level 1: 14/36, level 2: 28/39, level 3: 11/11, level 4: 5/5, level 5: 3/3 |
| netruns won by family | block 1/1, chain 1/3, delay 0/2, disable 3/5, drain 0/1, fire 17/22, haywire 2/9, mark 27/31, pointer 1/3, rewire 7/9, splash 1/4, virus 1/4 |
| crashes, dead ends | 0; replay the same in 12 of 12, at most 1104 ms |
| time | 15.1 s a campaign, 6.7 s of it the streets, 8.0 s the raids, at most 30 s |

What stands out, for the tuning that comes next:

- **A strong player wins every time** and goes to the corp HQ as soon as it opens, at Heat 57, after two raids and two of five tier 3 netruns. The raids of Heat 75 and 100 are hardly ever seen. Nothing pays for staying longer.
- **Difficulty runs backwards on the streets.** The simple bot wins 46% of tier 1, 65% of tier 2 and all of tier 3: enemies are the same at every tier, while the runner grows. A weaker player loses the whole crew in the first netruns, or wins.
- **Credits have nothing to buy.** A strong player earns 345 and never spends 320. Repairs are cheap enough to undo a whole lost raid: in a click-through with the netruns won by the test button and no trap ever set, 12 repairs carried the cell to a win with all three raids lost in full.
- **Raids are easier inside a campaign than alone** (Heat 50: -3% against -14%), because by then there are more upgrades and raid lines than in the raids alone. A loss at Heat 75 or 100 is still heavy.
- **Levels pile up on one person.** Who goes to the corp HQ has level 4.5, out of 7 levels in a campaign; most others stay at level 2.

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
17. **Enemy damage has a lever** by tier (`damage` in `STREET`, 0 everywhere): so much more for every hit of a corp ATTACK. Wheel, forecast and bots use the changed number. The others are health, energy, an earlier speed-up, starting health, healing, and the chance of an elite.
18. **Kept from J2.0:** streets have no upgraded cards; offers are not limited to a class; credits are safe only from a SERVER RACK on; an implant without a price costs 16; a rack on the way holds an elite; the corp HQ is the same street at every try and never gets stronger; health carries over a street (27 to 33 by class); undo stops at any draw or die; "Win this netrun" (a test button) gives 7 cards, 3 implants and 50 credits.

J2.2, the new enemies:

19. **Every corp wedge is jammed in turn 1** (an old rule), so rules that act begin in turn 2: WAITING ROOM's first sleeper wakes in turn 3, RAPID RESPONSE claims from turn 2 on.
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
