# The joined campaign (J1.0)

Slow Burn 13 leads the campaign. The street and the wheel fights of Campaign B decide its netruns. You play the netrun you choose, and what it wins you, and who you lose in it, is what you have in the next raid. Whole and error free, not balanced.

Open `index.html` (no server needed). `?seed=3` starts campaign 3, `?seed=3&jump=raid4` or `&jump=last` jumps ahead.

## How it runs

1. An upgrade, then raid 1.
2. The map: one of three netruns, then who runs it, then eight steps of street. Tier 1 before raid 2, tier 2 before raid 3, tier 3 before raid 4.
3. **Won:** the ground, the site, the upgrade or the recruit the map promised. Cards stay in the runner's deck; implants and credits belong to the cell.
4. **Lost:** the runner is gone for good, with the deck. No ground, no upgrade. The raid comes all the same.
5. After raid 4, if the HQ stands: the corp HQ, ten steps with a boss at the end. Whoever loses is gone and the next one starts the street again. Every person missing makes the boss harder (`bossShortHp`).
6. Won: the boss is beaten. Lost: the HQ is gone, or nobody is left.

One crew in both halves: whoever is lost in a raid is gone from the netruns, and the other way around. A recruit comes with a starter deck.

## Files

| file | what |
| --- | --- |
| `make_netrun.js` | writes `netrun.js`, `raid.js` and `raid_ui.js` from the two prototypes, which stay untouched; `--check` compares |
| `net_glue.js`, `net_ui.js` | what is put in place of Campaign B's campaign: street start and end, screens |
| `joined.js` | the rules that join the two halves, the moves, the save |
| `joined_page.js`, `index.html` | the page: top bar, runner, handover, start and end screens |
| `node_api.js` | the whole campaign without a page |
| `log.js` | the game log, as in Slow Burn 13, with the netrun moves |
| `check.js` | the tests, 75 to 100 seconds on four processes |
| `bal.js` | whole campaigns by the bots |

A save is the seed and the moves, played again when loaded. In `check.js` the longest load took 0.9 to 2.4 seconds; the longest bot campaign took 3.1 seconds with three others running beside it. A person makes far fewer moves than the raid bot, which tries and takes back.

## Switched off from Campaign B

Its raids, city map, Heat, stations, weapons, armory, devices, talents, operative levels, cell documents, workshop and safety net. Their rewards are gone from every offer; the crate that lowered Heat gives 9 credits; the fixer's favor event is out. `check.js words` reads every screen, offer, event and fight text of 40 streets for their words.

## What the bots do (nothing tuned)

Careful raid bot of Slow Burn 13, `CMA_BOT` for the streets.

| what | 12 campaigns, seeds 1-12 |
| --- | --- |
| netrun 1 (tier 1) won | 11 of 12 (92%); lost ones end on step 7 |
| netrun 2 (tier 2) won | 0 of 12 (0%); lost ones end on step 5, 3, 7, 4, 7, 5, 4, 4, 5, 7, 4, 6 |
| netrun 3 (tier 3) won | 0 of 11 (0%); lost ones end on step 1, 1, 1, 1, 1, 1, 1, 1, 4, 1, 2 |
| came to the last netrun | 0 of 12 (0%) campaigns, with - people |
| last netrun won | 0 of 0 campaigns, 0 of 0 tries; lost tries end on step - of 10 |
| how campaigns end | nobody left (before raid 4): 6; the HQ is gone (raid 4): 6 |
| people lost | netrun 1: 1; netrun 2: 12; netrun 3: 11; raid 2: 3; raid 3: 4; raid 4: 5; 3.0 a campaign |
| raid 1 | 12 played, HQ -0.3% on average, HQ after it 99.8% |
| raid 2 | 12 played, HQ -12.8% on average, HQ after it 86.9% |
| raid 3 | 12 played, HQ -43.0% on average, HQ after it 43.9% |
| raid 4 | 6 played, HQ -100.0% on average, HQ after it 0.0% |
| fights a campaign | 13.0 (4.5 a netrun, 17.4 turns a fight) |
| netrun moves a campaign | 902.7 (310.5 a netrun) |
| cards in a deck at the end | 10.0 (from 10 to 10) |
| cards lost with a runner | 15.1 |
| a won street of tier 1 brings | 7.1 cards, 0.0 upgrades, 1.2 implants, 0.5 credits |
| netruns won by class | GUNNER 4 of 10, SAPPER 3 of 8, HACKER 4 of 15, FIXER 0 of 2 |
| crashes, dead ends | 0; replay the same in 12 of 12, at most 2788 ms |

No bot campaign reaches the last netrun, so it was also played from the "Last netrun" jump (HQ 65%, three won streets of average haul):

| what | 12 campaigns, seeds 1-12 |
| --- | --- |
| came to the last netrun | 12 of 12 (100%) campaigns, with 4, 3, 4, 3, 4, 4, 4, 3, 4, 4, 4, 4 people |
| last netrun won | 0 of 12 (0%) campaigns, 0 of 45 (0%) tries; lost tries end on step 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 4, 2, 2, 1, 1, 2, 1, 9, 1, 1, 1, 3, 1, 1, 1, 1, 1, 1, 2, 1, 1, 2 of 10 |
| how campaigns end | nobody left at the last netrun: 12 |
| people lost | last netrun: 45; 3.8 a campaign |
| fights a campaign | 5.4 (1.4 a netrun, 25.0 turns a fight) |
| netrun moves a campaign | 745.2 (199.7 a netrun) |
| cards lost with a runner | 16.0 |
| netruns won by class | GUNNER 0 of 12, HACKER 0 of 16, SAPPER 0 of 12, FIXER 0 of 5 |
| crashes, dead ends | 0; replay the same in 12 of 12, at most 3123 ms |

**What looks broken**

- **Tier 2 is a wall.** The bot wins 11 of 12 streets of tier 1 and none of tier 2 or 3. Campaign B gave a cell more streets, with talents and levels, before the harder ones. Here it plays one street of each tier.
- **The last netrun cannot be won by this bot**: 45 tries, 0 won, most over on the first step. Its first fights are strength 5; the decks have about 16 cards and hardly an upgrade.
- **It spirals.** A lost street costs a person, the ground and the upgrade, and the raid keeps its strength: raid 4 took the whole HQ in all 6 campaigns that reached it. Slow Burn alone, where every netrun is won, survives raid 4 in a little over half.
- **Tier 3 was always run with a starter deck** (11 of 11), because the grown deck was lost in tier 2. Most of those streets end on the first step.
- These are bot numbers. A person may well play the fights better; whether tier 2 is a wall for people is the first thing to try.
- Fights are long: about 17 turns each, 13 a campaign.

## Design calls

1. Nothing of the chosen netrun counts until its street is won. Credits found on the way are safe only after a SERVER RACK.
2. After a lost netrun the raid keeps the HARD or NORMAL of the netrun you chose, on the streets Slow Burn draws when no ground is added.
3. The street depends on the campaign's seed, the district and the raid, not on who runs. The corp HQ is the same street for every try.
4. Cards belong to the runner; implants and credits to the whole cell. Credits start at 0.
5. No safety net: the first lost netrun loses the runner. Giving up counts as lost.
6. Operatives stay at level 1, without talents. Classes keep their one rule.
7. The rest of the crew still helps in a fight (one free move each), as in Campaign B.
8. The boss is BLOCK SERVER, without its ties to the old campaign. No reward after it.
9. If a raid takes the last person, the campaign is lost, even with the HQ standing.
10. "Win this netrun" sends the first of the crew if nobody was chosen, and gives the bot's average haul: 7 cards, 1 implant, 1 credit. The bot never won tier 2 or 3, so all tiers use the tier 1 average.
11. "Raid 4" and "Last netrun" settle what came before by the seed, with won streets of that haul.
12. The question who stays behind counts both answers ("Stay: 3 people left for the last netrun. Get out: 4 people left for the last netrun."), and says "no last netrun" when the HQ would fall.
13. The raid files are copied, so the folder works on its own. One save slot.
