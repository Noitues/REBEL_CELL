# Build brief: Slow Burn (Mock S) version 12: posts, and the corp finds them

**One sentence:** a site helps you only while one of your people is there, and in the last raid the corp comes for two of those sites and then your HQ.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn11/` (README, then the code), `CRITICS_S11.md`, `BRIEF_S11.md`, `BRIEF_S10.md`, `BRIEF_S9.md`, `BRIEF_S8.md`, and the last entries of `docs/DECISIONS.md`.
Work in a NEW folder `tools/proto_web/raid_mock_slowburn12/` (start from a copy). Leave version 11 untouched.

## Designer rulings (do not break)
Everything in the earlier briefs still holds unless changed here. New, 2026-12-23:
- POSTS ONLY: a site's ability works only while an operative is posted there. Passive. No class bonus for a post, no "lie low", no button to burn a post. All of them work to keep the cell alive: words may say so, briefly.
- The last raid is on several sites: two of yours, then your HQ. Raids 1 to 3 stay raids on one site.
- When a site of the last raid falls, its attackers walk on to the HQ.
- In the last raid an operative's traps go only in the streets around their own place, and their class ability works only there. Whoever is at the HQ covers the HQ's streets.
- Everybody may move ONE standing roadblock a round while units walk. GARAGE, GUNNER and LOOSE BARRICADES add to it.
- Round 3 stays as it is: one trap held back, nothing given back.
- No new upgrades, sites, cards, works, units or combos.

## 1. Posts (every raid)
- Before a raid: choose who holds the site under attack (as now), then each of the others takes a post at another site you hold, one at each. One panel, one step, on the map: click a site, or drop the call sign there. Changeable until the first street is planned.
- An unstaffed site gives nothing. The site under attack is staffed by whoever holds it, so its ability works.
- Two sites of one kind, both staffed, add up as now.
- With enough people for every site, the rest is filled in by itself and shown, nothing to click. Raid 1 always is (two other sites, two free people): it shows the rule in one line.
- The panel says for each site what it does, in the words of its card. No hint which is best, no forecast.
- During the raid a call sign stands at each staffed site on the map, or at the edge pointing to it when it lies outside. Unstaffed sites are faint. The chips show staffed sites only.
- Losing an operative, and netrun cards that offer a recruit or a site, say what it means for posts in a few words ("4 sites, 3 people").
- Measured on version 11 (plain bot, seeds 1-45): more other sites than free people in 0 / 47 / 60 / 73% of raids 1 / 2 / 3 / 4. Wanted: 60% or more in raids 2 to 4 together for the careful bot. Lever if it falls short: one more site at the start. Never more people.

## 2. The last raid
- The two sites and the HQ are on one map. Which two is settled and shown when raid 3 is over, like the next site is now: before the last netrun. Prefer a pair whose ground lies on the way to the HQ and that fits the view; the pair is drawn from the seed among those that fit. In version 11, 36 of 45 campaigns had a pair whose box with the HQ is within 2300 x 2150 m; the view may grow to about 3400 x 3200 for this raid if everything stays readable. Fallbacks, in this order: a larger view, one site and the HQ, the HQ alone (nothing else held). A campaign may never fail to draw its last raid: test 300 seeds.
- One round, one place: the first group comes for the first site, the second for the second, the third straight for the HQ, each through its own gate and each shown one round ahead, as now. So only one front opens at a time, and what got past the earlier ones is still walking.
- ONE evidence bar. Every place that still stands burns 1 a step: three places burn three, two burn two, the HQ alone one. One unit at a site ends it: it falls, the burn slows, and everybody who was after it turns to the HQ. One unit at the HQ ends the raid. What is left then decides the loss, by the steps on the bar as now.
- The bar says the pace ("3 places burn"). A place that falls gets one clear line and a sign on the map. Everybody's way on the map leads to where they are going now.
- Before it, three places to fill: who holds each site, who stays at the HQ, all in one panel like section 1. A fourth operative takes another post you hold, for its ability, or stays at the HQ too: a real choice, say what each gives. Fewer people than places: the player chooses which place stands empty; it burns all the same, without traps or ability of its own.
- Streets around a place: every corner on your ground or in the DMZ belongs to the nearest of the places on the map, by blocks to walk. Show whose streets are whose lightly while planning, and which traps can go there; a refusal says whose streets these are. Traps are each operative's own pack. Somebody at a post off the map brings no traps.
- What the crew does not bring (upgrades, trap families, RADIO MAST, what stands from earlier raids) and all roadblocks go anywhere.
- When a site falls its operative gets out to the HQ: traps already set stay and still work, unplaced ones may now go around the HQ, the class ability works around the HQ from then on. The site's own ability ends.
- A FIXER's ready-again, a GUNNER's move, a SAPPER's roadblock and a HACKER's FALSE ORDERS: only in their own streets in this raid. In raids 1 to 3 everywhere, as now.
- A roadblock may never cut anybody off from where they are going, nor a site from the HQ. FALSE ORDERS, BLACKOUT, commanders, trucks, scouts and combos work as in any raid.
- The holder for the rules of the last raid (STAY BEHIND, who can be lost) is whoever is at the HQ.
- It must read as calm as version 11's walking screen: count texts, line kinds and words at 8+ units next to version 11's raid 4.

## 3. One roadblock moves
- Everybody, every raid: once a round while they walk, move one standing roadblock at most 4 blocks. GUNNER at the site: one more. GARAGE and LOOSE BARRICADES add to it as they do today. Update every text that says who may.
- RUN stops for a move when it is worth a lot (it turns a crowd that is deep in), by the rule for held pieces; not for small gains.
- It shifts the balance towards the player: waves are the lever.

## 4. Fixes
1. **Reports count the whole crowd.** After a spring or move: how many units, and what the crowd lost in all ("8 units turned: 61 steps between them"); the first arrival's gain as well when there is one. Never two lines saying the same. "Best moment" and the bots' tables use the whole crowd.
2. **RUN**: stops when a truck breaks a street open and more than one unit changes its way; names all units near the site that matter, not only the first; offers the container for "shut one street, take away another" when it is worth it; fewer stops for stragglers (one or two units that change nothing). No more stops a raid than version 11 (19.6), raids 1 to 3.
3. **REVOLVING DOOR**, open: units that appear on its corner (a gate) are turned too. Check, then fix.
4. **Trucks** do not go on smashing a roadblock that is open already. Check, then fix.
5. **First upgrade**: the panel shows who is in the crew and what each brings before the first pick.
6. **Netrun cards** say which lasting works lie on the way of the raid that would follow, or "none of your works".
7. **SMOOTH TALKER** at rank III: cap how far anybody is thrown (about 10 blocks, a bike 14). Rank I of SUPERGLUE and HEAVY LIFT: at least 3 evidence for the careful bot.
8. **Planning screen**: dots only on corners where the piece in hand may go; the commander's reach as one circle, not an outline round streets.
9. **Words**: STAMPEDE "stopped" says "their way ahead is shut"; "free traps of any kind" says "of a kind your crew brings"; BOOMERANG in the book gets a small drawing or a clearer line, and says which traps do not count (CAR FIRE).

## Done when
1. `node check.js` passes in about a minute, parts side by side. New tests: unstaffed sites give nothing (each kind), posts settle by themselves when there are enough people, the last raid draws for 300 seeds, all three goals reachable under any roadblocks allowed, a fallen site sends its attackers on and slows the burn, streets by place, each class ability in and out of its streets, traps after a fall, one move a round for everybody, crowd totals in reports against the real change for every trap, the two bug fixes, the throw cap. Seeded replays match; the game log has BUILD 12.0 with its replay test.
2. Bots over seeds 1-60, checked again on 121-180 (never used for tuning), in a table, met or missed, no tuning to hide a miss:
   - Placing nothing: dead by raid 3 in 95% or more. Plain bot survives the last raid in 5 to 25%, careful bot in 45 to 65%, 70 to 85% health on average before raid 4. Waves are the lever.
   - HARD raids take an operative in 5 to 20% for the careful bot. HARD clean 0.4 to 0.7 as often as NORMAL.
   - The posts chosen matter: best against worst choice of posts, at least 6 evidence apart on average in raids 2 and 3; no kind of site is in the best choice more than 40% of the time it could be, none less than 5%.
   - The last raid: each of the two sites falls in 40 to 90%; how many places still stand at the end; units at the HQ from each group; steps; stops.
   - A moved roadblock used at least once in half the raids by the careful bot. Named combos a campaign 8 to 15. RUN stops by Heat next to version 11.
3. `node_api.js` plays a whole campaign. A short README whose tables match the levers. Screenshots (Edge headless, one process at a time, `D:/rc_tmp/s12/`, 1000 x 768 and 1400 x 860): the posts panel in raids 1 and 3, raid 3 walking with posts on the map, the last raid's panel, its planning in rounds 1 and 3, walking with 8+ units after one site has fallen, the report of a turned crowd.
4. For testers and critics: a way to start right before the last raid (like `jump`), with a crew, sites, upgrades and works of a normal campaign, in the page (`?last=1` or a small link) and in `node_api.js`.

Measuring scripts finish in about a minute where they can: at most 4 processes at once, never two batches side by side. Build order: posts and the move with tests (1, 3), fixes (4), the last raid (2), then its screen, then balance. Commit after each. Stop and hand off what you have after about 5 hours, or 45 minutes without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
