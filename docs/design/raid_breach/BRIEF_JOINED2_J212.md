# Build brief: joined campaign J2.12, talents that change how an operative plays, then the balance

**One sentence:** a level 2 talent changes the nature of the class's signature card and of its traps; a major changes the wedges, buffs and debuffs the class leans on; a minor is +1.

Works on `tools/proto_web/joined2/` (J2.11). Read first: `TALENT_STYLES_PLAN.md` (the talents, tables in full), the last entries of `docs/DECISIONS.md` ("What each kind of talent does", "One signature card for each class"), `RAID_RULES.md` sections 3, 5, 6, 8, 14, and the README of joined2. Where this brief and the plan differ, this brief holds.

## The rules (designer, 2026-12-27; do not bend them)
1. A level 2 talent changes the signature card or the raid pieces of the class at their root. It adds **no copy of a card, no trap, no new raid ability**.
2. Majors change the play style of the class: wedges, buffs, debuffs. **Never the signature card.** In a raid they change how the class's traps are placed or how they work.
3. Minors stay +1, as they are.
4. **One signature card for each class:** GUNNER FOLLOW-UP, SAPPER BLAST, HACKER JAM, FIXER REFLECT. The other eight stay in the game as cards to find.
5. Standing: only the FIXER makes a sprung trap ready again, once a raid. Nothing foretells what a trap will catch. Talents work in the area where their owner is posted, unless they are cell-wide. The corp never grows with the build. Enemies are the balance lever.

## A. Starting decks and rewards
- Every new operative starts with the starter deck of their class's card. No drafted signature any more. The operative's page names the card, not a family.
- Card rewards of a class draw from all three of its families, so the other two signature cards and their followers are found on the street. Say in the README how the pool is built and how many cards it has for each class.

## B. The twelve level 2 talents
As in the plan. For each one, write down first what the changed card does on **all four wedge types** (ATTACK, DEFEND, HEAL, STATUS) and under a needle, then build it. No type may be left doing nothing unless the card already does nothing there.
- The card shows its new text, on the card, in the deck list, in rewards and in the level choice. Its name stays; a small mark shows it is changed.
- Every copy of the card this person has is changed, also ones found later. A talent asks nothing of other people.
- The forecast stays exact. With no talent every fight is move for move what it is now (goldens).
- If one of them cannot work as written, or is a dead choice, take the nearest thing that still changes the nature of the card, and report it. Do not turn it into a bigger number.

## C. The raid half
- A talent changes the traps of its kind that stand in its owner's area (as the raid lines do now). Where two areas meet, the nearer post decides, then the name.
- **Lever `TALENT_REACH`:** `'area'` (default, the ruling) or `'own'`: the traps this person brought are changed wherever they stand. Build and test both; the default stays `'area'`. Measure both (E3): in 60% of raids nobody stands at the raided site, so the ruling may leave most talents unseen, and the designer will decide with your numbers.
- All combos go on working with changed traps. For each talent say in the README which combos it helps, breaks or changes. None may lose its combo altogether.
- RUN stops when a changed trap could affect a unit, as now. Changed traps look changed on the map (a mark, and the street or corners they cover once laid).
- The old raid lines of signatures and majors go. The small raid effects of minors stay.

## D. Majors
- Four for each class, as in the plan; an offer draws only from the class's list. Level 5 has two left to choose from: that is fine.
- HEADHUNTER, BANKER, MENDER, SECOND HOLSTER, PACK RAT, TRAINER, LONG SHOT, CHAIN RUNNER, CROSS-TRAINED are no longer offered (keep the code behind the list).
- Same tests: clear on every wedge type it touches, exact forecast, no plain "more" or "longer" in the raid half.
- HIRED people and people of a higher starting level get talents by the same rules.

## E. Bots, measurements, balance
1. The fight bot must understand each changed card through the forecast; its values for cards (`worth.json`) are measured again for the new starting decks and for each talent. The raid bot places changed traps for what they do now.
2. **Does it change play?** For each signature talent, the same 40 fights and 20 raids with and without it: share of turns with another move, on which wedge type the card is played, where traps are laid. A talent under 15% changed turns is not doing its job: rework it once, then report.
3. Each talent alone: health saved in fights, evidence saved in raids; `TALENT_REACH` area against own.
4. Balance by enemies only (street, bosses, raids). Target: best of the crew and mixed plans 20 to 30% with the strong netrun bot and the quick raid bot, both at most about 32%. A star winning less (about 17%) and tier 3 lost about half the time are wanted by the designer. Classes within about 12 points of one another; the three talents of a class within about 15. Bosses change health only. Report on fresh seeds: 100 crew, 60 mixed, 40 star.
5. Commit after each part (A, B, C, D, E), so nothing is lost.

## What the player sees
Level choice: name, the card before and after in one line each, the raid half in one line. No walls of text. The posts screen shows for each person how their traps behave there. Everything fits 1400 x 860 without the page scrolling.

## Not in this step
Levels a netrun, Heat, what opens tiers, the lock, PULL OUT, raid cost, implants, stickers, raid upgrades, number of traps a class brings, boss rules. No Godot. Implants or upgrades that name a retired talent or a family: adapt their text or effect as little as possible and list them.

## Machine
Three critics play on copies of the game at the same time, until about three hours after you start: until then at most 2 node processes, later at most 4. Stop only your own processes, and check that a stopped run is really gone. Temp in `D:/rc_tmp/j212`. Measuring scripts in parts that run side by side; save rows as they come. Run `check.js` in full before each hand-over and after the last change.

## Done when
`check.js` passes with tests for every changed card on all wedge types, every changed trap, both settings of `TALENT_REACH`, offers by class, saves of older builds refused with a reason (BUILD J2.12); README with rules, tables, calls and every deviation; the results of E2 to E4. You do not open a browser: say what I should look at, with seeds and moves that reach it.
