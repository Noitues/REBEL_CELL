# Build brief: joined campaign J2.2 (20 new enemies)

**One sentence:** every tier gets its own enemies, and each enemy asks one question a player can name after one fight.

Builds on J2.1 in `tools/proto_web/joined2/`. The list and the one-sentence rules are `NETRUN_CONTENT_PLAN.md` section 3, approved whole by the designer on 2026-12-25 ("All 20"). Build those rules; do not add or swap enemies.

## Build
1. **Engine.** `fw.js` is a word-for-word copy of the four-wedge engine v28. Keep the copy recognizable: new rules go in through few, named hooks, each doing nothing for the old enemies. The 97 golden fights stay equal. New golden fights for each new enemy.
2. **13 normal enemies, 3 elites, 4 racks**, each with layout, spins, opening and loop script, health, and its one rule. Prefer existing cards, statuses and wedge states; a new rule only where the sentence needs one.
3. **Who is met where.** Six normal enemies per tier as in the plan; an enemy of a lower tier may turn up later at that tier's strength, seldom. Within a street no normal enemy twice; within a campaign the ones met least come first, drawn by the seed. Racks: none twice before every other came once. Leave the seam for J2.3: the last rack before the corp HQ is the one that teaches the boss of this campaign (ISOLATION UNIT for AUTOCLAVE today).
4. **What the player sees.** The rule in one short line on the fight screen and on the street map's hover; what it will do next is drawn on the wheel, as far ahead as the plan says. The forecast shows the exact result with the rule in it. The first time an enemy is met its line is shown larger, once.
5. **Bots.** Both netrun bots and the forecast understand every new rule. The strong bot uses only what a player sees.

6. **A lever for enemy damage**, by tier, neutral today, beside the others in `growth.js`. The engine has no opening for it; add one named hook. The wheel, the forecast and the bots show and use the changed number. The balance pass needs it: today the simple bot wins 46% of tier 1, 65% of tier 2 and 100% of tier 3, so difficulty runs backwards.

## Rules that must hold
- Forecast equals result. Nothing random in a fight but the draw, and nothing that reads the deck. CLINICAL TRIAL and BILLING ENGINE react to cards played this turn, which the player sees before sending.
- No damage a player cannot avoid. The core operative is never put to sleep or taken by a rule.
- Pills are gone after the fight. A pill can always be thrown out for its price or kept at its price.
- No fight goes on forever: enrage still ends it; the bots' longest fight is reported.
- Undo, save and replay equal.

## Done when
1. `check.js` passes in about two minutes with, for each new enemy: its rule does what its sentence says, a case where the player beats it by answering the rule, golden fights.
2. A table for all enemies: both bots, reference decks of every class, at the strength of its tier: wins, turns, health lost. At least 30 fights a cell for the strong bot, or say how many. Mark every enemy that one class cannot beat, and every enemy no different from INTAKE DAEMON in turns, health lost and cards played.
3. Repeats measured over 200 campaigns of 12 netruns: nobody more than 4 times on average.
4. Screenshots, each looked at: one of each new enemy in a turn that shows its rule.
5. README up to date, design calls listed. Health and damage may be set so that each enemy sits near its neighbors of the same tier; nothing else is tuned.

Out of scope: bosses, new cards, talents, raids, Godot.
