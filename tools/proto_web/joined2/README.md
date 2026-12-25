# The joined campaign (J2.1)

A campaign map you choose netruns on freely, Heat that draws raids, and the corp HQ at the end. A netrun is a street of Campaign B with the four-wedge fight on every fighting step; a raid is Slow Burn 13. Whole and error free, **not balanced**: nothing here is tuned, every new lever is neutral.

Open `index.html` (no server needed). `?seed=3` starts campaign 3, `&jump=raid2` starts after two raids, `&jump=last` with the corp HQ open.

## How it runs

1. An upgrade for the raids, then your HQ.
2. **The map:** every district beside your ground is a netrun. Tier 1 is open from the start, tier 2 after 2 won of tier 1, tier 3 and the corp HQ after 3 won of tier 2. The map names what each one pays, its Heat, and the raid it draws, with their way.
3. **Won:** the ground, a level to give, cards and implants for who ran, credits for the cell. Tier 2 and 3 also pay a raid upgrade (one of three), tier 3 also takes one ability from AUTOCLAVE for good. **Lost:** who ran is gone with level, deck and implants.
4. **Heat** rises by 7, 8 or 10 a netrun, won or lost, 12 for a site you had and lost. The netrun that takes it over 25, 50, 75 or 100 draws that raid; past 100 every netrun draws one.
5. **A level** is a choice of three. Level 2: a signature. Levels 3 to 5: a major and two minors. A signature or a major counts on the street and has a **raid line**: it works on the ground its owner is posted at, and in the DMZ beside it, or for the whole cell.
6. **/root** has five wedges. Five firsts bring a sticker each (one of three). Every fifth of its health the HQ loses cracks a wedge; its sticker does nothing until the HQ is healed.
7. **Between raids** credits repair the HQ (+5%) and hire people, dearer each time.
8. **The corp HQ:** win it and the campaign is won. Lost: who ran is lost, and a raid comes at the present Heat. No limit on tries.
9. Lost: the HQ is gone, or nobody is left.

## Files

| file | what |
| --- | --- |
| `growth.js` | every number and every line of tiers, Heat, levels, raid lines, stickers and HQ prices, and the balance levers |
| `joined.js` | the shape of the campaign, the moves, the save |
| `raid_rules.js` | the raid rules, begun as those of Slow Burn 13, with the raid lines in them; without talents and stickers every raid is equal to version 13 (`check.js raids`). `raid_bot.js`: its bot, the same moves in about 60% of the time |
| `street.js` | the netrun: crew, levels, street, the seam to a fight, rewards, MAINFRAME, finds. Its own numbers are in `RULES` |
| `hq_ui.js` | the HQ: map, Heat, wheels, /root, repair, recruit; the sticker screen |
| `net_ui.js`, `joined_page.js`, `index.html` | the other screens |
| `make_net.js` | writes the made files; `--check` compares. `fw.js`: the engine block of `four_wedge.html` (v28, commit `1b797efda`), word for word. `goldens.gz`: its golden fights. `fight_ui.js`: its drawing, with `fight_glue.js` around it. `streetgen.js`: the streets of Campaign B. `raid.js`: `raid_rules.js` for the page. `raid_ui.js`: the page of Slow Burn 13 with the changes listed in `RAID_EDITS` |
| `node_api.js`, `log.js` | the whole campaign without a page; the game log |
| `bot.js`, `worth.json`, `camp_bot.js` | the netrun bots; the bot between raids: levels, stickers, repairs, which netrun, who runs |
| `check.js` | the tests, about two minutes on four processes; `node check.js shape` plays one part |
| `bal.js` | `campaigns`, `raids` (raids alone), `streets` (streets alone), `runner`, `table file.json` |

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
17. **There is no lever for the damage an enemy does.** The fight has no opening for it; the levers are more health for its wedges, energy, an earlier speed-up, starting health, healing, and the chance of an elite.
18. **Kept from J2.0:** streets have no upgraded cards; offers are not limited to a class; credits are safe only from a SERVER RACK on; an implant without a price costs 16; a rack on the way holds an elite; the corp HQ is the same street at every try and never gets stronger; health carries over a street (27 to 33 by class); undo stops at any draw or die; "Win this netrun" (a test button) gives 7 cards, 3 implants and 50 credits.
