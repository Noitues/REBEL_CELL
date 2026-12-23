# Build brief: Slow Burn (Mock S) version 13: what you did there stays there

**One sentence:** the best play of a raid stays in your streets for the raids to come, and in the last raid every place that falls asks who stays behind.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn12/` (README, then the code), `CRITICS_S12.md`, `BRIEF_S12.md`, `BRIEF_S11.md`, and the last entries of `docs/DECISIONS.md`.
Work in a NEW folder `tools/proto_web/raid_mock_slowburn13/` (start from a copy). Leave version 12 untouched.
**The designer plays this version himself and decides on it whether the design is locked. No critics come before that.** So it must be clean: every screen looked at, no line that is wrong, nothing half done.

## Designer rulings (do not break)
Everything in the earlier briefs still holds unless changed here. New, 2026-12-23:
- Units do not wait for each other. One loose unit may decide a raid.
- When a place falls in the last raid, its operative's traps that were not placed yet are lost. (Version 12 let them go around the HQ.) Traps already in the streets stay and work.
- The menu of lasting works goes. After a raid you keep one of that raid's best plays and place it on ground you still hold or near the HQ.
- In the last raid, every time a place falls, the game asks whether its operative stays behind: more evidence burns, they are lost for good.
- The first upgrade is still picked before raid 1.
- No new upgrades, sites, cards, units or combos. No new kinds of lasting change either: section 1 uses those that exist.

## 1. The best play stays
- After raids 1 to 3, in place of the menu: up to three of the raid's own best plays, best first, each with what it did in the words of its report ("Round 2: FOAM and a container, 4 units out, 61 steps between them") and what it leaves. The player keeps as many as he may leave works today (`c.builds`), or nothing.
- What each leaves, by the piece that made the play:

| Play | Stays as |
|---|---|
| container (alone, CRUSH, ROADBLOCK FOR GOOD), BACKFIRE, CAR FIRE | DEAD END |
| FALSE ORDERS and its combos, JAM as a REVOLVING DOOR | ONE WAY |
| FOAM, JAM | RUBBLE |
| BLACKOUT | GRIDLOCK |
| a roadblock thrown up or moved while they walk, a gate, a bridge | STEEL GATE |

  BURN ROOM goes. Never the same kind twice in one offer: the better play stands for it. A play counts when it cost the crowd 3 steps or more, or took a unit out. A raid without one offers nothing and says so in one line.
- Rank plays by steps the whole crowd lost, plus about 10 for each unit out. A chain of two pieces is one play, made by the piece that finished it.
- Placing: click any allowed street or corner on ground that stays yours. GRIDLOCK may now be put on a corner of your choice within your ground (it and the corners beside it, as many as today). The ground just lost cannot hold it, as now. The streets round the HQ are marked as "the last raid comes here"; the ways of the next raids are shown as today. If the play happened on ground you keep, that spot is the first suggestion.
- On the map and in the chips it carries its story: "RUBBLE, from raid 2: ONYX's FOAM".
- The bots place them too; report how often a kept play lies on their way in the next raid and in the last one, next to version 12's works.

## 2. Who stays behind
- Last raid only: when a site falls and somebody is posted there, the raid stops and asks: "FREIGHT YARD falls. ROOK: get out, or stay?" with both prices in plain numbers: staying burns N more at once and loses ROOK for good (whatever ROOK's class does at the HQ too); getting out brings ROOK to the HQ, where the class ability works from then on. In both cases the unused traps are named as lost before the choice.
- At the HQ the question comes as before, but always when evidence is left, also when it does not save the campaign; it says whether it does.
- An empty site asks nothing. Raids 1 to 3 as they are.
- N is a lever, the same for each place. It should tempt a desperate player and never be routine: for the careful bot (staying only when it changes the step on the bar) 10 to 35% of last raids have somebody stay. If staying at every place is as good as getting out, the price is too low: say so with numbers.
- The end screen names who got out and who did not, and counts the crew left for the last netrun.

## 3. The crew is there
- Reports, trap marks and the list of traps say whose they are ("ONYX: FOAM. BIKE out"). On the map only when the mouse is over a trap or in its report, no new permanent labels.
- The post panel says on the card of somebody at a quiet site in the last raid, before you confirm: "brings no traps: 1 FOAM, 2 CAR FIRE stay home". It must be visible without scrolling at 1400 x 860 with 4 people and 5 sites; shorten the cards for that.

## 4. RUN and warnings
1. RUN always stops one step before a scout cuts a trap, also when only the scout is in reach, and the cut is reported ("The scout cut ONYX's FALSE ORDERS").
2. A ready piece is told again when different units stand in it than the last time, and on the last step a truck or a commander is in reach. Critic 2 measured 23 silent steps in 120 on his games; measure the same (a piece of yours ready and would hit, RUN silent) before and after, wanted: a third of version 12 or less.
3. To pay for it: when nothing of yours can change anything any more, one RUN plays to the end. Fewer stops for "at its best now" where the piece is no better than at the last stop. Stops a raid at most 10% above version 12.
4. Before a roadblock goes down or is moved, planning and live, pointing at the street shows: whose way gets SHORTER (red, "TROOPER 9: 11 shorter"), and which of your set traps no unit would pass any more (those traps greyed). No forecast of time gained beyond what is there today.
5. FREIGHT YARD: its reach is drawn while the container is in hand. Containers are ringed as ready only while one is left. A container that would hit nobody says so before the click.
6. A STAMPEDE, CRUSH, BACKFIRE or BLIND PANIC that is one condition short says which one, in the report of the piece.
7. Fix: DOUBLE UP III refuses with "One trap a round" although it allows three; LAST MINUTE's "even right at them" must say what it covers; "Move a roadblock x1" must not be offered where it is then refused; three sites of one kind in the post panel must be told apart (light the one the mouse is over on the map); a trap given back by rank III of a family goes to the hand, not to its dead corner.
8. Check: a group walked past one block from the HQ on its way to the first site (seed 360, `jump: 'last'`). If their way crosses the HQ's own corner they must not ignore it; if it only passes near, leave it.

## 5. The last raid's screen
- Pointing at a place, its name in the panel, or its evidence dims every unit, way and trap that has nothing to do with it. Clicking keeps it so until the next click.
- The yellow line at the top starts with the place it is about.
- Tints for the three places' streets only while a trap is in hand.
- Count texts, words and kinds of line at 8+ units as in version 12's README. Wanted: 11 texts in full light or fewer (12.9 in version 12).

## 6. Balance
- HEAVY LIFT: one more container at rank I instead of two; CRUSH takes out at most four units. The best family's rank III may gain at most twice the evidence of the median family's (careful bot, 40 seeds, table).
- Waves are the lever. Seeds 1-60, checked once on 121-180, met or missed, no tuning to hide a miss: nothing placed dead by raid 3 in 95% or more; careful bot survives the last raid in 45 to 65%; plain bot as high as that allows (0 to 2% in version 12: say what it dies of); careful bot's health before raid 4 at 70 to 85%; a HARD raid takes an operative in 5 to 20%; named combos a campaign 8 to 16.

## Done when
1. `node check.js` passes in about two minutes, parts side by side. New tests: plays ranked by crowd totals against the real change, each play leaves the right kind, a play on lost ground, no play at all, the unused traps gone after a fall, staying and getting out at each place (numbers, class ability, who is lost), nobody posted: no question, RUN before a cut for every seed tried, warnings against the real change of ways, each fix in 4.7. Seeded replays match; the game log has BUILD 13.0 with its replay test.
2. The bots' tables above in a short README whose numbers match the levers.
3. `node_api.js` plays a whole campaign and the last raid alone (`jump: 'last'`); `?last=1` works.
4. Screenshots (Edge headless, one process at a time, `D:/rc_tmp/s13/`, 1000 x 768 and 1400 x 860), every one looked at: the best plays after raid 2, placing one near the HQ, the post panel with 4 people and 5 sites, a roadblock's warning before the click, the question when a site falls, walking in the last raid with one place in focus, the end screen.

Measuring scripts finish in about a minute where they can: at most 4 processes at once, never two batches side by side. Build order: RUN and warnings (4), the best play stays (1), who stays behind (2), the crew and the screen (3, 5), balance (6). Commit after each. Stop and hand off what you have after about 5 hours, or 45 minutes without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
