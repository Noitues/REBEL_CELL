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
| `check.js` | the tests |
| `bal.js` | the strength of the netrun bots, whole campaigns |

A save is the seed and the moves, played again when loaded.

**One netrun between raids** is written in `joined.js` only: `street(i)` (tier = raids played), `noGround`, `again`, and `phase`, which follow the order of Slow Burn's `run` and `closeRaid`. `street.js`, the fights and the bots know nothing of the order.

## Room left in the state

An operative has `level` (1) and `wheel: {core, majors: 3, minors: 6}`; the cell has `ups` and `jobs`, both empty. A talent id put on the wheel acts in that person's fights (`check.js perks`). Nothing gives a level, a talent, an upgrade or a job yet.

@@TABLES@@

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
12. **The map names the enemy of every step.** The bot does not look at it except for the kind of node.
13. **The test button "Win this netrun"** gives what the strong bot brings home on average.
14. **The guided first fight is off.**
