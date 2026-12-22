# Build brief: Slow Burn (Mock S) version 9: combos you build toward

**One sentence:** build a meandering maze, lay a network of traps in it, trigger each one at the right moment, and grow upgrades that make those traps work together.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn8/` (README, then the code), `CRITICS_S8.md`, `BRIEF_S8.md`, and the last entry of `docs/DECISIONS.md` (version 9 rulings).
Work in a NEW folder `tools/proto_web/raid_mock_slowburn9/` (start from a copy). Leave version 8 untouched.

## Designer rulings (do not break)
Everything in `BRIEF_S8.md` still holds unless changed here. New, 2026-12-22:
- TRIPWIRES: "a buff you apply to a singular trap spot. like the double buff we did. that way we only automate a single spot".
- RUN stops: "Leave the RUN stops as is for now." Do not add, remove or merge stops.
- Combos: "I think we make them part of the upgrade system so we upgrade toward those combos and synergies. Jam works twice as well on a slowed target (blackout or traffic jam areas), etc." No combo works without its upgrade.
- "I think we should have several ranks of each upgrade as well to incrementally improve it."

## What changes

### 1. Ranks
- Every upgrade has three ranks (I, II, III). You still carry four upgrades. Picking one you hold raises its rank and takes no slot.
- Rank I already changes a rule; II and III are plain improvements of it, one number each where possible. The card shows what this rank adds, not the whole text again ("II: holds 1 step longer").
- An offer always shows three choices: new upgrades and ranks of those you hold mixed, at least one of each when both exist. With four slots full, an offered new one still asks which to give up (with its ranks). Only when everything held is at III and nothing new fits may it show fewer.
- What a HARD raid takes under 75% is the newest rank gained; at rank I the upgrade itself.
- Netruns may offer a rank as well.

### 2. Combo upgrades (four new, each needs two traps the crew can bring; the card names both)
- PINNED: JAM holds twice as long whoever is slowed: in BLACKOUT, on a GRIDLOCK corner or in RUBBLE.
- STAMPEDE: FALSE ORDERS send whoever is stopped by CAR FIRE back twice as far, and they take along whoever they meet.
- CRUSH: a container removes everybody held by FOAM or JAM on the street or corner it hits, not only one.
- WILDFIRE: CAR FIRE beside sprung FOAM shuts every corner the FOAM covers, and holds those in it as long as it burns.
- Change what does not work, but keep the form: one line, two named things, something a player sees happen. Ranks make the combo reach further or last longer.
- On the map: when a combo happens, its name shows on the spot and in the report ("STAMPEDE: 5 units back 8"). While planning, a trap in hand marks the pieces it would combine with (that is a fact about the pieces, not a forecast of what it catches).
- The old upgrades that already combine (PASS IT ON, STICKY) stay.

### 3. TRIPWIRES
- Once a raid you wire ONE trap you placed, with a click like DOUBLE UP. That trap springs by itself on the first unit it would affect, sets itself again after a cooldown, and can no longer be sprung by hand. All others stay by hand. The map marks it and shows the steps until it is ready.
- Ranks: a shorter cooldown (start with 10 / 8 / 6 and tune). It never becomes a second spot.
- A wired trap may also be doubled.

### 4. Balance of the rest
- REVOLVING DOOR with PASS IT ON is too strong together (one critic: DOOR in 75% of best builds, 10 deals). Measure first on 40 deals or more; tone down only if it holds.
- LOOSE BARRICADES, LAST MINUTE, LONG NIGHT and STICKY are weak or uneven for the bots: use ranks to lift them. Teach the careful bot to swing doors (open one street, shut another when that lengthens the first unit's way by 6 blocks or more), so that these can be measured at all.
- The first three raids do not hurt a careful player (91% health at raid 4). With ranks the player gets stronger: raise waves in raids 2 to 4, special units before troopers, troopers before evidence. Up to 16 units at once is fine.
- HARD must be harder: at Heat 50 and 75 a careful bot burns everything clearly less often than in a NORMAL raid there.
- The same site is not raided twice in one campaign unless nothing else is left to hit.

### 5. Texts and reports
- Reports lead with the crowd: "8 units lose 7 steps each", then who is first now.
- "Last chance" only when no later step would catch them in it; otherwise "Fewer next step". (Same stops, better words.)
- BURN ROOM burns its three when they stand at the last corners before the door, as its text says.
- A trap that would do nothing because a commander is near is crossed out on the map with the commander mark, and RUN's line or the hint says why.
- When a campaign is started at raid 3, the end page names the right Heat.
- With two works to leave, the second choice shows the rest of the same offer.
- One small key for the marks (trap letters, R2 / R3, gates), folded away by default.
- Screen words must not grow against version 8 although there are more upgrades: count and report.

### 6. Keep
Everything the critics praised (CRITICS_S8, "What works"), above all: every trap by hand once a raid, FREIGHT YARD's drop with "choose a roadblock to remove", number marks, IN THE COLUMN, staying behind. Game log BUILD 9.0 with its replay test. TRIPWIRES may be offered before raid 1 now.

## Done when
1. `node check.js` passes in about a minute (parts side by side), with a test for every rule above.
2. Bots over 60 seeds, checked again on 60 fresh ones, in a table, met or missed, no tuning to hide a miss:
   - Placing nothing: dead by raid 3 in 95% or more. Plain bot survives Heat 100 in 5 to 25%, careful bot in 45 to 65%. Careful bot reaches raid 4 with 70 to 85% health on average.
   - HARD clean 0.4 to 0.7 as often as NORMAL, at Heat 50 and at Heat 75 each.
   - Every upgrade at rank I worth 1 evidence or more at Heat 100, worse than none in at most 25% of raids; rank III at least 1.5 times rank I.
   - Every combo upgrade: happens at least once in 70% of raids by a bot that aims for it, and with it that bot does better than with the same traps without it.
   - No upgrade in more than 60% of the best builds, none below 10%; TRIPWIRES within 2 evidence of the average upgrade.
   - Every site and work worth 2 evidence or more, none over twice the average.
   - After raid 2 and 3, offers of three choices in 95% or more.
   - RUN stops as in version 8 (same tests).
3. `node_api.js` plays a whole campaign with ranks, combos and the wired spot; a short README whose tables match the levers; screenshots (Edge headless, one process at a time, `D:/rc_tmp/s9/`, 1000 x 768 and 1400 x 860) prove: an offer with ranks, a combo happening with its name, a trap in hand marking its partner, the wired spot counting down, a crossed-out trap near a commander, the end sheet.

Measuring scripts finish in about a minute where they can: at most 4 processes at once, never two batches side by side. Stop and hand off what you have after about 3 hours, or 45 minutes without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
