# Build brief: Slow Burn (Mock S) version 7: Heat, corp sites as starting points, streets that remember

**One sentence:** corp squads leave their nearest site and push into your territory to reach one of yours, and you hold them in streets you have been rebuilding all campaign while the evidence burns.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn6/` (README, then the code), `CRITICS_S6.md`, `BRIEF_S6.md`, "Designer rulings" in `BRIEF_S5.md` and `BRIEF_S4.md`, and the last entry of `docs/DECISIONS.md` (version 7 rulings).

Work in a NEW folder `tools/proto_web/raid_mock_slowburn7/` (start from a copy). Leave version 6 untouched.

## Designer rulings (do not break)
Everything in `BRIEF_S6.md` still holds unless changed here. New, 2026-12-21:
- **Heat sets the price.** The four raids come at Heat 25, 50, 75 and 100. A failed raid costs 10%, 30%, 60% and 100% of the HQ's health. "So 3 perfect runs can still fail on the last one." "3 failed raids will kill you too."
- Whoever survives Heat 100 is "basically doomed to one final netrun to win or you don't survive the Heat 100 raid again".
- **Raids start at one of the enemy sites nearest to the border**, and the distance gets somewhat shorter.
- **Streets remember:** after each raid you leave one lasting change on ground you keep.
- **Site abilities stay, and get stronger.** "If we start being too strong, then adjust the enemy waves till we are rebalanced."

## What changes

### 1. Heat and the HQ
- The HQ is shown as health in percent, starting at 100%. The raid header says HEAT 25 / 50 / 75 / 100. Full loss 10 / 30 / 60 / 100, the same in a NORMAL and a HARD raid.
- The uneven steps stay, as shares of that full loss: under 66% burned all of it, from 66% three quarters, 75% half, 83% a quarter, 92% a tenth, all burned nothing. The bar prints the percent for this raid (round to whole numbers, never 0 for a band that costs something).
- HARD keeps its other terms: more or tougher units, the operative under 66%, the newest upgrade under 75%, and more pay. Its clean burn also restores some health (start with 5). The Heat 100 raid is always HARD; the netruns before it differ in ground, kind and upgrade.
- What a netrun costs in health: small, shown, and not enough to decide a campaign (0 to 5 in total before raid 4), or cut it.
- Show from raid 1 on what is coming: the four Heat marks with their full loss, in one small strip.
- Surviving Heat 100 is the goal of the mock. The end sheet says so in those terms: "One netrun left: win it, or Heat 100 comes again", with the health, crew, ground and works you would go in with. HQ at 0 at any time ends the campaign.
- STAY BEHIND stays; at Heat 75 and 100 it can now be worth it. Tune how much it burns so that it moves about one step.

### 2. Where they come from
- The first group starts at a real corp site: one of those nearest to your border, seen from the site they attack. It stands on the map, in red, on the raid screen and on the map between raids. No more starts out of nowhere.
- Shorter walk: about 12 to 18 blocks instead of 16 to 24, most of the cut on corp ground. Scale the evidence to it.
- Later groups come from the same or another corp site near the border, through another gate, shown one round ahead as now.
- **If you take the site they start from with your netrun, they have to start from the next one.** The map shows that for the netrun you point at. It must be a good reason to choose it, and not always the best.
- **A round starts at its line or after a set number of steps, whichever comes first**, so stalling the first group well does not keep the rest at home. Show the steps left to the next group as a small countdown at its gate. (This is not the number of blocks the first unit still has to walk; that stays hidden.)

### 3. Streets that remember
- After each raid, one choice: one lasting work, placed by the player on ground they keep. Three kinds are offered, the player picks one and clicks where. About 6 kinds in all, each a real change of the streets and one line long. Start with, and change what does not work:
  - DEAD END: a street is gone for good, for trucks too.
  - STEEL GATE: a gate in your border stays shut until a truck has spent 4 steps on it, every raid.
  - RIGGED CORNER: a trap of your choice stands there at the start of every raid, on top of your kit.
  - FOOTBRIDGE CUT: a bridge or underpass that opens only for bikes and people on foot.
  - ONE WAY: they can walk this street in one direction only.
  - BURN ROOM: a site you hold burns 1 more for each of the last 3 steps before they reach it.
- Never seals the map: the raid always has a way for every unit, and works never make a raid that cannot be drawn. The corp's start and way take them into account, and the way shown per netrun does too.
- Ground lost takes its works with it: the corp does not use them against you. Say on the map which works go with the site under attack.
- They are drawn as part of the city, unlike pieces you place in a raid. By raid 4 a player has three and should be able to point at the maze they made.
- Old roadblocks and traps still stand as now.

### 4. Site abilities that you feel
- Make every kind strong enough that a player wants it and minds losing it. It must do something in every raid, whatever the streets. Aim: in the raids of Heat 75 and 100 each kind is worth about one step on the bar by itself. For example: GARAGE one more roadblock every round; MARKET its streets can be shut without counting and hold a truck twice as long;
  HARBOR any bridge can be raised once a round, and with no bridge in reach something else; POWER STATION once a round; FREIGHT YARD a container each round; RADIO MAST traps in the DMZ never count.
- Then bring the waves up until the targets below are met: more or tougher units first, evidence second. At most about 10 units at once on the screen.
- Never offer an ability the map cannot use in this raid (in version 6, 27 of 79 raids offered a free MARKET roadblock with no market street).

### 5. Upgrades: fewer, louder, by class
- About 8, two for each class, offered only when that class is in the crew. The two of one class work together, and one of them alone already changes how you play. LOOSE BARRICADES is the measure: all three critics said it changed their play. Drop what nobody noticed (DOUBLE UP and long BLACKOUT stay: they are the designer's own).
- The first pick comes before raid 1. Carry 4.
- Moving roadblocks must not solve a raid alone: a moved one lands at most 4 blocks from where it stood.

### 6. Repairs
- The container can hit a bike on either block of its step, and RUN, the hit, the text and the test look both blocks ahead.
- **Reports lead with the good news:** "7 units lose 4 steps each. The BIKE is first now." Never only "the first one comes no later".
- A trap sprung by hand on 4 or more does something extra that a trap going off on the first arrival cannot get (start with: it stays set for one more use, once a raid each). By hand should earn more than BY THEMSELVES, by about one step on the bar a campaign.
- RUN stops when a long hold on a truck, bike or commander is about to end while you can still do something.
- A roadblock or container that would send them away from your own set traps greys those traps out while you point at it.
- The commander's reach is a ring on the map; units in it carry his mark.
- Gate marks: one look for "crosses your border", one for "they come through here". No third color.
- The side panel while they walk: at most five headings. Fold sites, works and upgrades into one row of marks with the text on pointing.

### 7. Keep
Raid 1's lesson, the blue changed way, the bar, too late = they run through, the held-back roadblock and trap, four classes, who holds the site, DMZ, cards, the 2-block rule, the switch by hand or by themselves, the map between raids, the game log (BUILD 7.0, replay test).
The designer finds the game a touch overwhelming: version 7 adds works, so cut words elsewhere.

## Done when
1. `node check.js` passes in about a minute (parts side by side), with a test for every rule above.
2. Bots over 60 seeds, checked again on 60 fresh ones, in a table, met or missed, no tuning to hide a miss:
   - Placing nothing: dead by raid 3 in 100%. The plain bot survives Heat 100 in 5 to 25%, the careful bot in 45 to 65%, and it reaches raid 4 with 60% health or more in at least 70% of campaigns.
   - A careful bot at full health still dies at Heat 100 in at least 25% of campaigns.
   - The careful bot without site abilities, without works, or without upgrades survives Heat 100 at least 12 points less often each; without all three at least 35 points less.
   - Every kind of site and of work is worth at least 2 evidence in a raid of Heat 75 or 100, none more than twice the average.
   - Taking the site they start from is the best netrun in 20 to 60% of the maps that offer it.
   - NORMAL clean 50 to 75%, HARD about half as often (0.4 to 0.7), for the careful bot. A HARD raid takes an operative in 5 to 20%.
   - Round 3 begins in at least 90% of raids that are not over early; things sprung in round 3 at least half of round 1. "Too late" in round 1 in under 5%.
   - No upgrade in more than 60% of the best builds, none below 10%.
   - 8 to 16 stops a raid, at most 20% empty; a truck, bike or commander passes a ready container unnamed in under 5% (bikes on both blocks). 0 false reports.
3. `node_api.js` plays a whole campaign; a short README; screenshots (Edge headless, one process at a time, `D:/rc_tmp/s7/`, 1000 x 768 and 1400 x 860) prove: the Heat strip, the map with corp starting sites and a netrun that takes one, placing a lasting work, raid 4 with three works in the streets, the commander's ring, the panel while they walk, the end sheet won and lost.

Stop and hand off what you have if about 3 hours pass, or 45 minutes pass without progress. Never open the browser pane. Bot runs: at most 4 processes at once, never two batches at the same time.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
