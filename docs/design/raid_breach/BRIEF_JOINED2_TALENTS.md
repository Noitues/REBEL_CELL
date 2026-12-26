# Build brief: joined campaign J2.7, talents count on the street and in raids, then the balance

**One sentence:** a level given to somebody helps the raid they are posted at as much as the netruns they run.

Works on `tools/proto_web/joined2/` (J2.6). Designer, 2026-12-26: "Talents should affect both equally." Earlier ruling, still true: "They work in the area that operative is posted only, unless its a global cell-wide buff." Why: critics on J2.4 played five raids and no decision came from a talent; levels were worth far less than loot. Read `CRITICS_J2.md`, `BRIEF_JOINED2_CREW.md` and the README first.

# Part one: talents

## A. Measure first
1. **All together:** the campaign bot on the same seeds with (a) everything, (b) every raid line switched off, (c) every street effect of talents switched off. "Equal" means (b) and (c) cost about the same.
2. **One by one:** each signature and major alone, on the street (the same fights with and without: won, health lost) and in raids (the same raids with and without, its owner posted at the raided site: HQ health lost, evidence burned).
3. Write both tables into the README, before and after.

## B. Change
1. **Every signature and major works in both places.** TRAINER, MENDER and BANKER get a street effect. Start with: TRAINER, whoever helps you helps as if one level higher; MENDER, a little health after every fight won; BANKER, credits for every fight won.
2. **Every minor gets a small raid effect.** Not 25 new rules: about six small effects that already exist as numbers (a roadblock moves further, JAM or FOAM holds longer, CAR FIRE burns longer, BLACKOUT lasts longer, a truck needs longer, one more piece in the DMZ). Each minor gets the one that fits what it does on the street. Several of a kind add up.
3. **Raise the raid lines that measure weak.** First choice is a line that gives the player something to do: a piece to place, a move more, a roadblock back in hand. Passive "one step longer" is the last choice. Lines that only pay credits must pay enough to notice.
4. No raid line may be a must: none more than about twice the middle one, none under half of it.
5. Raid lines stay 'area' or 'cell' as they are. If somebody stands away from the way the corp comes, their area lines do nothing: that is the ruling. Say so on their card when posts are chosen.
6. With levers at rest, raids without talents stay equal to Slow Burn 13 and old golden fights stay unchanged.
7. No announcing beforehand what a trap or a line will catch (ruled). Saying what a line does is fine.

## C. What the player sees
- The level choice shows both effects with the same weight, two short lines each.
- When posts are chosen, each person shows what they bring at the raided site.
- While a raid runs, a line that does something says so where it happens, short, as combos do.

## D. The bots
The raid bot uses the new lines; the campaign bot values a talent by both halves, and posts free people by what their lines do.

# Part two: the balance

J2.6 wins 87 to 90% for a strong bot. Target: **the best plan of crew and mixed wins about 25% (20 to 30%)** with the strong netrun bot and the careful raid bot.

1. **The pull-out gets dearer each time.** PULL OUT costs `PULL_OUT` the first time between two raids and more for each further one (start: 8, then 14, then 20; after a raid it starts again). A star needs it 5.6 times a campaign, a crew 0.7, so this holds the star back without hurting a crew. The button shows the price as today.
2. Then make enemies stronger: tier 2 and 3 streets, corp HQ street, bosses, evidence and troopers of raids. Losses should be spread: tier 3 clearly harder than tier 2, no cliff, and campaigns lost by raids as well as by netruns.
3. Bosses stay clear of walls of health: a won boss fight lasts about 10 to 18 turns.
4. The five bosses are roughly equal: win rates of the last try within about 20 points of one another.
5. **HACKER and FIXER help must grow from level 3 to 5** (today it hardly does). Widen or change the numbers; HACKER may JAM the neighbor wedges too.
6. **Compare settings on the same seeds,** tune on one set of seeds, report on fresh ones (at least 100, best 200 for the final setting).

## What has to be true at the end
1. Switching off raid lines and switching off street effects cost about the same (within a third of one another), and both cost clearly more than nothing.
2. Best crew plan 20 to 30%; the star plan on the same seeds clearly below it.
3. No person runs more than half of the netruns in won campaigns.
4. A campaign has 8 to 15 netruns.
5. Every class wins as often as another within reason; show the table by class of the runner.

If 2 cannot be reached with 1 and 2 of part two, stop and report the best you have with the numbers: that is a question for the designer, not for more rules.

## Not in this step
Levels a netrun, Heat 7/8/10/12, raids at 25/50/75/100, what opens tiers and the corp HQ, abilities off per tier 3 win, what raids and losses cost the HQ, cards, implants, stickers, raid upgrades, the site lock. No implants or card removal for credits at the HQ. The corp HQ stays a job for one runner. No new cards for bosses other than TRIAGE. Street effects of existing majors and signatures stay, unless one is far off; then say so.

## Done when
`check.js` passes with tests for every new effect (forecast equals result, replays equal, area lines only in their area, old saves refused with a reason); pictures of a level choice, a raid at posts, a raid in which a line works; README with rules, tables and design calls; the results asked for above.
