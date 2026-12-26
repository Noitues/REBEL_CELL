# Build brief: joined campaign J2.5 (one fix round)

**One sentence:** nothing new, but everything the screen shows is right, readable and explained.

Works on `tools/proto_web/joined2/` (J2.4). Approved by the designer on 2026-12-25 for bugs, unclear text and confusing screens only. A point that needs a rule or new content is written down, not built.

## Part A: seen while playing by hand
1. **A failed corp HQ try always draws a raid.** Today none comes when every district is held, because the raid finds no way. Ruled: the boss can be tried again if the cell survives the raid after the failed try. With nothing else left the raid starts at the corp HQ (its own district is never yours) and comes for a site or for your HQ. "They find no way" must not happen any more, for any raid, over at least 200 cities and every number of districts held.
2. **Health is one number.** The street says 30 of 30, the fight 15 of 15. The player sees the same scale in both (also in rewards, shops and the boss), without changing any fight result.
3. **Who waits on the street map:** pointing at a step shows the enemy's rule in one line, for elites, racks and bosses too, and what TERMINAL and MAINFRAME do.
4. **Card texts stay in their card** (FIELD MEDIC runs out of it), and the fight never makes the page scroll at 1400x860. Check every card in the game.
5. **Every word on the wheel is in the legend** or explained on pointing: QUIET at a needle is in neither.
6. **The list of posts before a raid** fits the window with 12 sites: the same kind of site once, with how many of them; the text on pointing or for the one chosen.
7. **HEAT 0 + 7** on the bar is hard to read on the stripes.
8. **The end of a campaign says what decided it** in one or two lines, from the log: whom you lost when, which raid cost most, who fell at the boss.
9. **Two names** read alike: the enemy BLOOD BANK and the implant BLOOD BANK. Keep both; on the wheel and in the lists it must be clear which is meant.
10. **TRIAGE takes about 37 turns** against a strong runner, the other bosses 5 to 9. Bring it to at most 20 with the numbers in `growth.js` (its health, what TURN AWAY takes) and keep its win rate where it is. Say if it cannot be done with numbers.

## Part B
What the critics find: bugs and unclear texts. Sent when their reports are in.

## Then
Recheck the balance: 60 campaigns, strong pair, fresh seeds 6001-6060. If item 1 or 10 moves the wins out of 20 to 30%, bring them back with the enemy levers of J2.4, checked on other seeds. No other tuning.

## Done when
`check.js` passes with a test for items 1, 2, 4 and 6; old goldens unchanged unless named; a picture of each changed screen, looked at after the last change; README and its design calls up to date; the recheck table.
