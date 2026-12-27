# Build brief: joined campaign J2.10 (two rulings, then one balance pass)

**One sentence:** no free shields at the start of a fight, and every bit of evidence burned saves HQ health.

Works on `tools/proto_web/joined2/` (J2.9). Edit the sources, then `make_net.js`. Every number is a lever in `growth.js`; levers at rest keep the golden fights and equal Slow Burn 13.

## 1. No free shields
- Ruling: "Remove the shields." A fight begins with 0 shields (▮) instead of 2, so every lost wedge costs its 2 health from the first one on.
- Cards, implants and talents that give a shield (LIFELINE, BALLAST, RECLAIM, others) stay as they are: earned, not free. Check each still does something sensible from 0, LAST LINE too (it acts when the last shield goes); say what you find, change none.
- Texts about shields are shown only when somebody has one. The forecast stays exact.

## 2. Every bit of evidence counts
- Ruling: "every bit of evidence counts." The health the HQ loses runs in a straight line between the points it has today, with no jumps. Share of the raid's full cost by evidence burned: 0% burned 100, 66% burned 75, 75% burned 50, 83% burned 25, 92% burned 10, all burned 0. Rounded to whole percent, at least 1 while any evidence is left.
- So the Heat 75 raid costs 60 with nothing burned, about 53 at 33% burned, 45 at 66%, 0 at all. Full costs stay 10/30/60/100. (Call: this keeps raids as harsh as they are and only fills in the steps.)
- What else a result brings (upgrades, best plays kept, what happens to the site) stays at the marks it has today.
- The EVIDENCE bar: the zones for those rewards stay, but the cost shown is the exact one for the evidence left now, and it moves as evidence burns. Pointing at the bar gives the cost there. No word about what a trap or line will burn or catch beforehand.
- Everything that names a cost says the same number: raid screen, result, the stop at the HQ, the line after a lost corp HQ try, node API, bots.

## Not in this step
Wedge cost 2, REST 2, one help a fight, Heat, full raid costs, what opens tiers and the HQ, PULL_OUT, player cards, implants, stickers, raid upgrades, boss rules and boss damage. Boss health only downward.

## Bots
The street bot values shields as earned; the raid bot works for every bit of evidence to the end of a raid, also in a bad one.

## Balance
- Target as before: best of crew and mixed 20 to 30%, star clearly below, 8 to 15 netruns, classes alike within reason, nobody runs more than half.
- Levers: street enemies (health, damage, first turn), raid evidence and troopers, help strengths, boss health downward. The corp never scales off the player's build.
- Early netruns must not turn into a coin flip: report netruns lost by tier and by step of the street, before and after.
- Compare on the same seeds, report on fresh ones (100 campaigns for the final crew number). Also report: share of won fights that cost health, health left at the boss, how fights are lost, HQ health lost by kind of raid before and after, share of raids that end below 66% burned.
- Run the final setting once with the careful raid bot (`--tries 3`) too, at least 30 campaigns.

## Done when
- `check.js` passes, with tests for: a fight begins without shields and each source of one still works; cost never rises when more evidence burns, meets the old points, and every screen and the API give the same number.
- README: rules, tables, calls. Old saves refused with a reason. Screens fit 1400x860. Texts short, US English.
- If the target cannot be met with these levers: stop and report the best numbers.
