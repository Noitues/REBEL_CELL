# Build brief: joined campaign J2.13, the corp acts from turn 1, credits buy power

**One sentence:** no free first turn in any fight, credits that buy raid pieces, and a HAGGLER who turns blocked damage into credits.

Works on `tools/proto_web/joined2/` (J2.12). Read first: the last two entries of `docs/DECISIONS.md` (the rulings; they hold over everything here), the README of joined2 ("What J2.12 changed"), `CRITICS_J211.md`, `RAID_RULES.md` sections 3 and 5. `fw.js`, `raid.js`, `raid_ui.js` and `fight_ui.js` parts are generated: edit `make_net.js` and the rule files, then run it.

## A. The corp acts from turn 1
- In every fight, all tiers and all bosses, corp wedges are not jammed when the fight begins. They act on turn 1 as on any other turn, and the forecast shows it before the first card is played.
- An enemy whose own rule keeps wedges asleep (WAITING ROOM) keeps it. For each enemy and boss rule that began in turn 2 only because of the old rule, decide whether it starts in turn 1, and list the decision with a reason.
- Look for everything that leaned on the old first turn: implants, cards, talents and helpers that speak of turn 1 or of a jammed corp, enrage, texts, the bot. Name each one that becomes dead or far stronger. Change texts; do not change player cards or implants without listing it.
- A lever `CORP_WAITS` (0 now, 1 = the old rule), so old goldens still run move for move with it and both can be measured.

## B. Extra pieces for the next raid
- At the stop at the HQ before a raid, credits buy roadblocks and traps for that raid. Any of the five base kinds. They are used up or gone when the raid ends.
- Every purchase makes the next one of its sort dearer for the rest of the campaign (as repair does). Levers in `growth.js`: first price and rise for each sort, and the most of each for one raid. Start near roadblock 12 +6, trap 25 +12, at most 3 roadblocks and 2 traps; settle by measuring.
- They follow the rules of any other piece (held back, talents of whoever is posted where they lie, planning limits, never seal the map). A purchase can be taken back until the raid starts.
- Must be a real choice against repair and recruiting: report what the bot buys, and evidence saved for each credit against HQ repaired for each credit. Neither may be right every time.
- Show it on the stop's page without the page scrolling at 1400 x 860. BLACK BUDGET counts here too.

## C. HAGGLER, the credits talent
- **In fights:** REFLECT returns nothing and heals nothing. What the wedge blocks is paid in credits: start with 1 credit for each 3 blocked, at most 6 a fight. Do it on all four wedge types the way REFLECT works there now. The wedge shows what it will pay in the forecast, exactly; the fight shows what has been paid of the limit. The credits go where the street's other credits go: not safe until a SERVER RACK, lost with the netrun.
- **In raids:** the FIXER no longer turns a ready trap into another kind and makes none ready. Instead every trap that springs in this person's area pays credits (start with 4). Show it at the trap when it springs and in the raid's summary.
- **It has to buy something.** Measure how much more somebody with HAGGLER earns in a netrun, what of it is spent on that street, and what deck they have after three netruns, against FOREMAN and OVERSEER. If most of it stays unspent because the MAINFRAME is empty, let a MAINFRAME offer more to a HAGGLER (more cards and one more implant), as part of the talent, and say so in its text.
- Wanted: weaker than the other two in a single fight, about level with them after three netruns.

## D. Texts and small bugs
Everything under "Texts and bugs" in `CRITICS_J211.md` that J2.12 has not fixed already. The first step of a tier 2 or 3 street never offers the same fight twice if another one exists. Do not touch boss rules.

## E. Bots, measurements, balance
1. The bots understand A, B and C. Measure card and implant values again (`worth.json`).
2. First measure A alone with the J2.12 numbers, and report it: that is what the designer wants to adjust from.
3. Then balance by enemies (street health and damage, bosses health only, raids). The numbers of talents may move too (HAGGLER, the FIXER's two others if the class is still behind, OVERPENETRATION, which gains 33 points of fights alone), as little as needed, each one listed. Never player cards, implants, stickers or raid upgrades.
4. Targets on fresh seeds (100 crew, 60 mixed, 40 star; strong netrun bot, quick raid bot): crew and mixed 20 to 30%, at most about 32%; tier 3 lost about half the time and a star near 17% are wanted; classes within about 12 points; the talents of a class within about 15.
5. **Fights are no longer over at once:** report for each tier, J2.12 against now, the median and the spread of turns, and the turn from which the winner no longer changes. Won fights that cost health, too. If tier 2 and 3 fights are still decided by turn 3, say what decides them; do not invent a new rule.
6. Commit after each part, so nothing is lost.

## Not in this step
Levels a netrun, Heat, what opens tiers, the lock, PULL OUT, raid cost to the HQ, implants, stickers, raid upgrades, boss rules, `TALENT_REACH` (closed: 'area'). No Godot, no browser.

## Machine
At most 4 node processes. Stop only your own, by id, and check that a stopped run is really gone. Temp in `D:/rc_tmp/j213`. Measuring in parts that run side by side; save rows as they come. Run long commands in the background.

## Done when
`check.js` passes in full after the last change, with tests for: every enemy and boss acting (or not, by its rule) in turn 1, the forecast of turn 1, `CORP_WAITS` 1 equal to the J2.12 goldens, buying and taking back, pieces gone after the raid, HAGGLER on all wedge types with its limit, its credits lost with a lost netrun, its pay in raids inside and outside its area, saves of J2.12 refused with a reason (BUILD J2.13). README: rules, tables, calls, every deviation, the results of E. Hand-over: what to look at in the browser, with seeds and moves that reach it.
