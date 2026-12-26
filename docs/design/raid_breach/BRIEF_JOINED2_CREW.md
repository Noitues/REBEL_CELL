# Build brief: joined campaign J2.6, the crew counts

**One sentence:** whoever takes a site stays there until the next raid is over, so everybody runs, and everybody at your back makes the runner stronger.

Works on `tools/proto_web/joined2/` (J2.5). Ruled by the designer on 2026-12-26: "build all three together (site lock, heat removal, and helper growth)". Why: a single runner did every netrun and kept all the loot (critics J2.4, problem 1). Read `CRITICS_J2.md` and the README first.

## A. The site lock
1. Who wins a netrun stays at that site until the next raid is over. Then everybody is free again. The same for a site taken back.
2. Somebody locked cannot run a netrun and cannot try the corp HQ.
3. In the raid they stand at their site: the post is filled and cannot be changed. If that site is raided, they hold it, with every risk of a holder. Everybody free is posted as today.
4. The runner whose netrun draws the raid is locked for that raid too, then free.
5. Past Heat 100 every netrun draws a raid, so a lock lasts one raid there as well. No special rule.
6. What locks nobody: a lost netrun, a failed try at the corp HQ (the runner is gone).

## B. Pulling out early
1. At the map, any locked person can be pulled out for extra Heat (`PULL_OUT` in `growth.js`, start with 5). They are free at once. The site stays yours, with nobody there.
2. If that Heat crosses a line, that raid comes now, before the next netrun, with the hardness that the tier of the site they left would give it. The button says so beforehand ("Heat +5, RAID").
3. A player is never stuck: with everybody locked, pulling out is always possible.
4. No other price and no limit.

## C. Helpers that grow
1. Everybody in the crew who does not run helps once a fight, locked or free (they do it from where they are).
2. The strength of the help grows with the level of the person, 1 to 5. Start with these, level 1 = today:
   GUNNER damage 4 / 6 / 9 / 12 / 16; SAPPER charge 6 / 9 / 13 / 17 / 22; HACKER JAM 2 / 2 / 3 / 3 / 4; FIXER block 4 / 7 / 10 / 14 / 18.
   At level 4 and 5 they help twice a fight. HACKER: if JAM 3 or 4 is worth less than the others' help, widen it to the neighbor wedges instead; say so.
3. Two people of one class are two helps, each with its own number. The button names the person, the class and what it does ("KITE, GUNNER: 9 damage"). The choice of a runner shows who will help and how.
4. The numbers sit in `growth.js`. With every lever at rest a fight stays what it was (old goldens unchanged).

## D. What the player sees
- The map shows who is locked where (sign at the site, "until raid 2 is over" at the person's card with the PULL OUT button and its price).
- "Who goes?" lists free people first; locked ones stand there with the site and the PULL OUT button.
- After a raid: one line says who is free again. The log knows locks and pull-outs. The first lock is explained in one sentence.

## E. The bots
1. The campaign bot learns to plan with locks: who runs now and who later, whom to keep free for the raid, when to pull out, how to spend levels when helpers grow.
2. It needs at least three plans to compare, on the same seeds: **star** (one runner, pulled out every time), **crew** (levels and netruns spread), **mixed** (free choice, the best plan you find).

## F. Rough balance only
Runners are weaker now (three or four netruns each, not ten) and helpers stronger. Bring the enemy levers of J2.4 (tier 3, boss health, HQ street) down so that the mixed plan wins between 15 and 40% on 60 fresh seeds. A fine balance comes after the next step (talents), so no more than that. **Always compare settings on the same seeds**: in J2.5 new seeds each time hid every effect.

## What has to be true at the end
1. **The crew plan beats the star plan clearly** on the same seeds. If it does not, first try PULL_OUT between 3 and 8, then helper numbers. If it still does not, stop and report: that is a question for the designer, not for more rules.
2. Netruns spread: in won campaigns no person runs more than half of them.
3. A lost person does not decide the campaign: show the win rate after losing the strongest person before Heat 50 and after, old build against new.
4. How often pulling out was used, and how often everybody was locked with a raid still far away.
5. Bosses need much less health than now (today 860 to 1350% extra).

## Not in this step
Levels a netrun, Heat 7/8/10/12, raids at 25/50/75/100, what opens tiers and the corp HQ, abilities off per tier 3 win, what raids and losses cost, cards, implants, talents, stickers, raid upgrades. No implants or card removal for credits at the HQ (ruled). The corp HQ stays a job for one runner (ruled). Talents that count as much in raids as on the street: next step.

## Done when
`check.js` passes with tests for A1 to A6, B1 to B3, C1 to C4 (forecast equals result with helps of every level; replays equal; old saves load or say why not); a picture of the map with two people locked, the runner choice, a raid with a locked post, a fight with grown helpers; README with rules, tables and design calls; the results asked for above.
