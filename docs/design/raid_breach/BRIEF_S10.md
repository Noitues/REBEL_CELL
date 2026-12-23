# Build brief: Slow Burn (Mock S) version 10: thirty combos in the streets

**One sentence:** build a meandering maze, lay a network of traps in it, trigger each one at the right moment, and find out which pieces set each other off.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn9/` (README, then the code), `CRITICS_S9.md` (it holds the combo list), `BRIEF_S9.md`, `BRIEF_S8.md`, and the last entries of `docs/DECISIONS.md`.
Work in a NEW folder `tools/proto_web/raid_mock_slowburn10/` (start from a copy). Leave version 9 untouched.

## Designer rulings (do not break)
Everything in `BRIEF_S8.md` and `BRIEF_S9.md` still holds unless changed here. New, 2026-12-22:
- Combos work from the start in a basic form; upgrades make the player's favorites much stronger. No upgrade is needed to see any combo.
- Build all 30 of the list in `CRITICS_S9.md`. Drop none; report which are weak.
- RUN stops as well when a combo or a wired trap goes off and when a truck starts on a roadblock. Fewer repeat stops in return.
- Not in this version: several operatives, several sites in one raid.

## What changes

### 1. The thirty combos
- One table (`COMBO`), as in version 9: pieces, state, effect, numbers, one line. Few general effects, many rows; special code only where a row cannot be said that way.
- Two words mean the same everywhere, in rules and texts. **Stuck**: held by anything. **Stopped**: waiting at something shut.
- The basic form is worth setting up but modest; numbers of version 9's rank I are the upper limit for CRUSH, STAMPEDE and WILDFIRE. PINNED changes to the form in the list.
- When several combos fit the same moment, a fixed order decides, written down in the README. They may chain (FALSE ORDERS into a ready trap into a crash), but no loop: a unit is caught by the same combo once per spring, and BOOMERANG lets each trap stay ready once a raid.
- Limits that stay: every trap by hand once a raid, one container a raid, the FIXER's one trap. Only what the list says bends them.
- ROADBLOCK FOR GOOD: the wreck is a lasting wall on that street and goes with its ground. Like a lasting work, it can never shut them out for good: if it would, it is gone after the raid, and the report says so.
- MARKET DAY, LOADING TIME, CROSSED LINES and GATE JAM need a site or a work the player holds: that is intended, and lifts MARKET, HARBOR, RADIO MAST and STEEL GATE.

### 2. Six family upgrades in place of the four combo upgrades
- One each for: container; FALSE ORDERS; FOAM and JAM; CAR FIRE; BLACKOUT; roadblocks and gates. Each strengthens every combo that its piece sets off. Every combo belongs to exactly one family.
- Ranks: I makes them clearly stronger (about twice the basic effect), II reaches or lasts further, III bends one rule (for instance: the family's first combo in a raid gives its trap back). One line per rank.
- A family is offered only when the crew can bring its piece. Give each a short street name of one or two words that is not a combo's name.
- The other nine upgrades stay. Where one now does the same as a combo (STICKY and FLYTRAP, PASS IT ON and STAMPEDE), change it so that it adds to the combo.

### 3. Finding them
- A folded COMBOS book: all 30 as pieces ("FOAM + bike"). Name and effect appear once it has happened, and stay for later campaigns in that browser (works without storage too). A count: "7 of 30".
- With a piece in hand, the map marks the partners it would combine with, as in version 9: at most the three nearest. This is a fact about the pieces, never a forecast of a catch.
- When it happens: its name at the spot, big enough to be seen at 1400 x 860, and first in the report with what it did ("CRUSH: 6 units out"). A first time says so.
- The end sheet of a raid and of the campaign names the combos that happened, the best one first.
- The designer finds the game "a touch overwhelming": screen words must not grow against version 9 outside the book. Count and report.

### 4. Bikes ride into traps
- Traps, shut corners and REVOLVING DOOR affect a unit that rides through their corner during a step, not only one that stops there. It stops at that corner. The same rule for every unit that moves more than one corner, also when sent back.

### 5. RUN
- New stops: a combo went off, a wired trap went off, a truck starts on a roadblock. Each stop says in one line why.
- Cut repeats: a piece already offered stops RUN again only when clearly more is in reach (two units more, or the first special one) or for the last time. At most one stop a step. Several reasons are one stop.
- Goal: no more stops a raid than version 9, new ones included.

### 6. Small repairs from the critics
- STEEL GATE must be worth something: GATE JAM, plus one more repair if that is not enough.
- A spring with a real effect never reports "no gain": say what it did to the crowd.
- Shutting the last street on a column that has walked deep gets a name and a line in the report (it is not one of the 30).
- "+1 upgrade" is clipped in the first evidence band at 1000 px width.

## Done when
1. `node check.js` passes in about a minute (parts side by side). Every combo has a test that sets it up by hand, sees its effect, and sees the same setup without the partner do less. Seeded replays match; the game log has BUILD 10.0 with its replay test.
2. Bots over seeds 1-60, checked again on 121-180 (never used for tuning), in a table, met or missed, no tuning to hide a miss:
   - Placing nothing: dead by raid 3 in 95% or more. Plain bot survives Heat 100 in 5 to 25%, careful bot in 45 to 65%, with 70 to 85% health on average before raid 4. Enemy waves are the lever, special units first; up to 16 units at once.
   - HARD clean 0.4 to 0.7 as often as NORMAL, Heat 50 and 75 together.
   - Combos: how often each happens a campaign for the careful bot, and for a bot that aims for it; evidence gained against the same bot blind to that combo. Every combo can be made to happen in 50% of the raids where its pieces are there. The careful bot sees 8 or more different ones a campaign.
   - No combo is in more than 40% of all combos that happen. Name the ones worth nothing.
   - Every family upgrade at rank I worth 1 evidence or more at Heat 100, rank III at least 1.5 times rank I; no upgrade in more than 60% of the best builds, none below 10%.
   - RUN stops a raid by Heat, next to version 9. Nothing that would newly do something is walked past.
3. `node_api.js` plays a whole campaign with all of it. A short README whose tables match the levers. Screenshots (Edge headless, one process at a time, `D:/rc_tmp/s10/`, 1000 x 768 and 1400 x 860): a combo happening with its name, the book folded and open, partners marked, a truck stop, a wreck still there in the next raid, the end sheet with combos.

Measuring scripts finish in about a minute where they can: at most 4 processes at once, never two batches side by side. Build order: rules and tests for all 30 first, then the page, then balance. Commit after each. Stop and hand off what you have after about 4 hours, or 45 minutes without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
