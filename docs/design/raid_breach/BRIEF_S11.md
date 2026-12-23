# Build brief: Slow Burn (Mock S) version 11: the clean-up

**One sentence:** the same raid as version 10, but you can see at a glance who is where, what you can do now, and why something did not work.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn10/` (README, then the code), `CRITICS_S10.md`, `BRIEF_S10.md`, `BRIEF_S9.md`, `BRIEF_S8.md`, and the last entries of `docs/DECISIONS.md`.
Work in a NEW folder `tools/proto_web/raid_mock_slowburn11/` (start from a copy). Leave version 10 untouched.

## Designer rulings (do not break)
Everything in the earlier briefs still holds unless changed here. New, 2026-12-22:
- About 12 named combos stay. The other 18 still work, without a name or a pop-up.
- Every class gets an answer to trucks.
- Units taken out burn NO extra evidence.
- NO "your own trick" (naming and keeping a chain of your own pieces).
- This version is a clean-up; several operatives / a multi-site last raid come in version 12. Nothing of it here.
- STEEL GATE opens once and shuts once a ROUND.
- No new content otherwise: no new upgrades, sites, cards, works or units.

## What changes

### 1. Twelve named combos
- Named: CRUSH, ROADBLOCK FOR GOOD, BACKFIRE, WIPEOUT, STAMPEDE, BOOMERANG, BLIND PANIC, MARKET DAY, SPILL, WILDFIRE, BUSY HANDS, MUTINY. Only these are in the book, the count ("5 of 12"), the pop-up, partner marks, end sheets.
- The other 18 keep their effect as plain behavior of the piece. The report says what happened to the units in ordinary words, no name, no RUN stop of their own.
- The book says the order when it matters: "first BLACKOUT, then FALSE ORDERS". After a near miss (right pieces, wrong order or state) the report says what was missing, in one short line, for the 12 only.
- A partner mark or book line switched off by an upgrade the player holds (REVOLVING DOOR ends the stuck state of JAM) is not shown.
- Family upgrades still strengthen all combos of their piece, named or not; their texts name the ones in the 12.

### 2. Trucks: an answer for every class
- FALSE ORDERS: a truck turns, drives back the way it came and rams the nearest roadblock behind it (it breaks as a normal ram does). No roadblock behind it: it turns back as far as others do at half distance. State the rule in one line.
- BLACKOUT: a truck in it misses its next turn and drives straight on or, where it cannot, loses its next turn. Pick the simpler form that costs it real time in tests; say which.
- REVOLVING DOOR still does not turn trucks, and says so (section 4).
- The netrun card shows how many trucks the coming raid has, if any are known to the player already by the rules on showing new enemies; do not reveal more than that rule allows.

### 3. The walking screen
Measure the current one first (drawn labels, line styles, chips, words, at raids 3 and 4, 6+ units) and give the before / after table.
- While units walk, draw at full strength only: units, their route, traps and tools that can be used now, roadblocks, the site. Everything else drops to a faint level and returns on hover, and in planning.
- Who is first: the front unit of each group is marked, once. One number per crowd. Marks such as BACK 12 / HELD 3 never overlap: one mark per crowd, the most important; the rest on hover.
- One route line style for the column and one for trucks; no third style at the same time. Every sign on the map is in the legend, including the trap letters. A trap shows a small picture or its short name, not a bare letter, wherever room allows.
- Evidence bar: one clock. "-23% in 25" must say what the 25 is ("if they get in within 25 steps") or go.
- Site, upgrade, work and crew chips fold behind one button during the walk. A chip shows only while it can be clicked now.
- The report is one line: what happened to units first ("CRUSH: 4 out"), then the steps gained if any. Nothing said twice. Drop "You gain 0 steps" and large numbers such as "+116 steps" ("nobody gets there now" is enough).
- A unit taken out leaves a mark on the street for the rest of the raid.
- Fewer words on screen than version 10 in every mode; count and report.

### 4. Nothing fails silently
- Every trap in hand or on the map says which units it does not affect ("not trucks"), with your upgrades counted in. After a spring, the report starts with whoever stood in reach and was NOT caught, and why.
- Commander: his reach is drawn as a ring whenever a hold is on the map; RUN stops when he is one step from freeing somebody; the report says who he freed.
- A placement the game refuses says why at the spot. A lasting work that would leave a stretch where nothing can be placed says so before it is chosen, and shows its change in walking length.
- DOUBLE UP says what it doubles for the trap pointed at.
- An upgrade about a trap the player has not met yet explains that trap in one short line.
- Start of a raid: one line on what still stands from earlier raids ("3 roadblocks and 1 trap still stand").

### 5. RUN
- Stop once more for a held piece when it has become clearly better than when it was last named (about +5 steps or a better evidence band) and would be worth less next step. Words: "JAM at its best now". No number, no forecast of a catch.
- REVOLVING DOOR: stop only when somebody stands on the corner or walks in next step, and once when waiting would catch fewer.
- The near-site warning comes again while a usable piece is left and the front unit was not slowed.
- The check must not reuse RUN's own rule: compare against the true worth of each ready piece at each step. Report how often RUN passes 4 or more steps of worth for two units or more.
- No more stops a raid than version 10 (19.5).

### 6. Beginning and end
- STAY BEHIND is always offered in the last raid when it would save the campaign, also if the holder is lost anyway, and says so.
- When nobody can arrive any more, the rest of the evidence burns down in about two seconds while the map shows what stays for next time (roadblocks, wrecks, unsprung traps) and names the best moment. Skippable.
- Round 1 is not empty: a round's line comes only when at least one piece could have been used, or on the countdown.
- A unit turned back on the site's own corner has not arrived.

## Done when
1. `node check.js` passes in about a minute (parts side by side). New tests: both truck answers, commander stop and ring, near-miss lines for the 12, "not trucks" texts against the real effect for every trap with and without each upgrade, STAY BEHIND at Heat 100, the RUN comparison, the site corner. Seeded replays match; the game log has BUILD 11.0 with its replay test.
2. Bots over seeds 1-60, checked again on 121-180 (never used for tuning), in a table, met or missed, no tuning to hide a miss:
   - Placing nothing: dead by raid 3 in 95% or more. Plain bot survives Heat 100 in 5 to 25%, careful bot in 45 to 65%, 70 to 85% health on average before raid 4. Waves are the lever.
   - HARD raids take an operative in 5 to 20% for the careful bot. HARD clean 0.4 to 0.7 as often as NORMAL.
   - Crews without a SAPPER burn clean at least 0.6 as often as crews with one, in raids with trucks. Who is first in, by type: trucks in no more than half of the raids not burned clean.
   - Named combos a campaign for the careful bot: 8 to 15. RUN stops a raid by Heat next to version 10.
3. `node_api.js` plays a whole campaign. A short README whose tables match the levers. Screenshots (Edge headless, one process at a time, `D:/rc_tmp/s11/`, 1000 x 768 and 1400 x 860), each beside the same seed and moment in version 10: planning and walking in raids 3 and 4 with 8+ units, a commander near a hold, a trap that skips a truck, the book open, the ending, STAY BEHIND at Heat 100.

Measuring scripts finish in about a minute where they can: at most 4 processes at once, never two batches side by side. Build order: rules and tests (2, 4, 5, 6), then the screen (1, 3), then balance. Commit after each. Stop and hand off what you have after about 4 hours, or 45 minutes without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
