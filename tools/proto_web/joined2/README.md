# The joined campaign (J2.0)

Slow Burn 13 leads the campaign. Its netruns are streets of Campaign B with the four-wedge fight on every fighting step. Whole and error free, **not balanced**: nothing here is tuned.

Open `index.html` (no server needed). `?seed=3` starts campaign 3, `?seed=3&jump=raid4` or `&jump=last` jumps ahead.

## How it runs

1. An upgrade, then raid 1.
2. The map: one of three netruns, then who runs it, then eight steps of street. Tier 1 before raid 2, tier 2 before raid 3, tier 3 before raid 4.
3. **Won:** the ground, the site, the upgrade or the recruit the map promised. Cards and implants stay with the runner, credits with the cell.
4. **Lost:** the runner is gone for good, with deck, implants and wheel. No ground, no upgrade. The raid comes all the same.
5. After raid 4, if the HQ stands: the corp HQ, ten steps, AUTOCLAVE at the end.
6. **A try at the corp HQ is lost:** the runner is lost and a raid follows, by the rules of the last raid. It goes for two places still held (one if there is one), then the HQ; with none left, for the HQ alone. If the HQ stands and somebody is left, somebody may try again. No limit on tries; the boss never gets stronger.
7. Won: the boss is beaten. Lost: the HQ is gone, or nobody is left.

Staying behind burns 10% of the evidence a raid began with, in every raid.

## Files

| file | what |
| --- | --- |
| `make_net.js` | writes the made files; `--check` compares. `fw.js`: the engine block of `four_wedge.html` (v28, commit `1b797efda`), word for word. `goldens.gz`: its golden fights. `fight_ui.js`: its drawing, with `fight_glue.js` around it. `streetgen.js`: the streets of Campaign B. `raid.js`, `raid_ui.js`: Slow Burn 13 |
| `street.js` | the netrun: cell, street, the seam to a fight, rewards, MAINFRAME, finds. All its numbers are in `RULES` |
| `joined.js` | what joins the two halves, the moves, the save |
| `net_ui.js`, `joined_page.js`, `index.html` | the screens |
| `node_api.js`, `log.js` | the whole campaign without a page; the game log |
| `bot.js`, `worth.json` | the netrun bots; what the strong one thinks a card or implant is worth, measured |
| `check.js` | the tests, about 100 seconds on four processes |
| `bal.js` | the strength of the netrun bots, whole campaigns |

A save is the seed and the moves, played again when loaded.

**One netrun between raids** is written in `joined.js` only: `street(i)` (tier = raids played), `noGround`, `again`, and `phase`, which follow the order of Slow Burn's `run` and `closeRaid`. `street.js`, the fights and the bots know nothing of the order.

## Room left in the state

An operative has `level` (1) and `wheel: {core, majors: 3, minors: 6}`; the cell has `ups` and `jobs`, both empty. A talent id put on the wheel acts in that person's fights (`check.js perks`). Nothing gives a level, a talent, an upgrade or a job yet.

## The netrun bots

`simple` is the bot of the four-wedge checks: it plays each position out three turns without further cards, with the real turns of the wheel; on the street it takes the first way and cards of its own family. `strong` searches the cards of a turn together (6 lines side by side, 10 against the boss), counts all five turns of the wheel the next step may make, holds powers and helpers for their worth, and picks its way, cards, implants and purchases by measured worth. It knows only what a player sees: not the next turn of the wheel, not the draw pile, not what a node will offer (`check.js bot`).

Single streets, both bots on the same seeds (101-136, every family three times). Reference decks: the family's own cards and up to three plain implants, chosen by hand (`REF` in `bal.js`), not what a strong player would have found.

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

## Whole campaigns (nothing tuned)

Careful raid bot of Slow Burn 13, strong netrun bot, 12 campaigns.

| what | 12 campaigns, seeds 1-12 |
| --- | --- |
| campaigns won | 6 of 12 (50%) |
| netrun 1 (tier 1) won | 12 of 12 (100%); lost to - |
| netrun 2 (tier 2) won | 12 of 12 (100%); lost to - |
| netrun 3 (tier 3) won | 12 of 12 (100%); lost to - |
| came to the corp HQ | 6 of 12 (50%) |
| won there | 6 of 6 (100%) campaigns, 6 of 6 (100%) tries; lost to - |
| won at try | try 1 6 |
| how campaigns end | the HQ is gone in raid 4 6, won 6 |
| people lost | raid 4 14, raid 3 5, raid 2 3; 1.8 a campaign |
| stayed behind | raid 4 8, raid 3 2 |
| raid 1 | 12 played, HQ -0.3% on average, HQ after it 99.8% |
| raid 2 | 12 played, HQ -12.8% on average, HQ after it 86.9% |
| raid 3 | 12 played, HQ -31.3% on average, HQ after it 55.7% |
| raid 4 | 12 played, HQ -63.3% on average, HQ after it 28.7%; places besides the HQ: 2 in 12 |
| fights a campaign | 24.0 (6.9 a netrun, 2.8 turns a fight) |
| netrun moves a campaign | 400.7 |
| a won street of tier 1 brings | 6.4 cards, 3.5 implants, 48.0 credits |
| a won street of tier 2 brings | 7.6 cards, 3.8 implants, 34.3 credits |
| a won street of tier 3 brings | 7.9 cards, 2.8 implants, 37.7 credits |
| credits never spent | 144.8 |
| netruns won by family | delay 7/7, disable 3/3, fire 5/5, haywire 9/9, mark 7/7, pointer 8/8, splash 3/3 |
| crashes, dead ends | 0; replay the same in 12 of 12, at most 3520 ms |
| time | 111.4 s a campaign, 31.0 s of it the streets |

Every netrun is won, so only the raids decide. No bot lost a try at the corp HQ there, so the end was also played from the "Last netrun" jump with the simple bot:

| what | 12 campaigns, seeds 1-12 |
| --- | --- |
| campaigns won | 0 of 12 (0%) |
| came to the corp HQ | 12 of 12 (100%) |
| won there | 0 of 12 (0%) campaigns, 0 of 13 (0%) tries; lost to autoclave on step 10 7, contra on step 3 1, lifesup on step 4 1, lifesup on step 5 1, lifesup on step 6 1, purge on step 1 1, sepsis on step 8 1 |
| won at try | - |
| how campaigns end | the HQ is gone in raid 5 11, nobody left after a netrun 1 |
| people lost | HQ netrun 13, raid 5 12; 2.1 a campaign |
| stayed behind | raid 5 2 |
| raid 5 (after a lost try) | 12 played, HQ -91.7% on average, HQ after it 5.8%; places besides the HQ: 2 in 12 |
| fights a campaign | 6.6 (6.1 a netrun, 6.4 turns a fight) |
| netrun moves a campaign | 157.4 |
| credits never spent | 158.5 |
| netruns won by family | delay 0/2, drain 0/1, fire 0/1, haywire 0/3, mark 0/2, pointer 0/3, splash 0/1 |
| crashes, dead ends | 0; replay the same in 12 of 12, at most 4182 ms |
| time | 28.5 s a campaign, 3.8 s of it the streets |

Seconds are those of four processes side by side; the raid bot takes most of them.

## Design calls

1. **Streets have no upgraded cards.** The four-wedge fight has none. A dead drop gives one of three cards instead of an upgrade, and so does the crate.
2. **Card offers are not limited to a class**, as in the port: 72 cards, by rarity.
3. **The core of a wheel is a signature drafted by campaign and call sign** (one of three for the class). It decides the starter deck and the family.
4. **Credits are not safe until a SERVER RACK is won.** Lost with the runner before that, the cell's after it. A won street makes all of them safe.
5. **Implants** come from elites and racks (one each, take it or leave it), from the MAINFRAME, and at most one free one a netrun from finds. Prices are those of J1; an implant without one costs 16.
6. **MAINFRAME:** three cards, one implant, remove, swap for a card of the same rarity, patch up.
7. **A rack on the way holds an elite.** The five racks stand at the end of streets, one after another by campaign. AUTOCLAVE has all its abilities.
8. **Tier hardly makes a street harder.** A tier decides which kinds of node may come, but the four-wedge enemies have the same strength at every tier. There is no lever for it yet.
9. **The corp HQ is the same street with the same fights at every try**, so a player learns it.
10. **The raid after a lost try** is drawn anew with its own seed, HARD, Heat 100, and is counted on: raid 5, 6. Places that fell in a last raid are not held in the next one. With none left it brings the evidence of a raid on the HQ alone.
11. **Health carries over a street** as in Campaign B (27 to 33 by class); a fight counts it as 0 to 15.
12. **The map names the enemy of every step.** The strong bot looks only at the kind of step.
13. **The test button "Win this netrun"** gives what the strong bot brings home on average: 7 cards, 3 implants, 50 credits.
14. **The guided first fight is off.**
15. **A drawn card cannot be taken back.** Undo stops at any draw or die, not only at BOOTSTRAP.
