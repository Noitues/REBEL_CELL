# Build brief: joined campaign J2.9 (four rulings of the designer, then one balance pass)

**One sentence:** ground lost hurts the runner, helpers rest after they helped, a level just won counts in the raid it draws, and three bosses have less health.

Works on `tools/proto_web/joined2/` (J2.8). Edit the sources, then `make_net.js` (fw.js, fight_ui.js, raid.js are made from them). Every number is a lever in `growth.js`.

## 1. Every lost wedge does damage to the operative
- Ruling: "every lost wedge does damage to the operative, and yes losing the fight is the whole operative lost."
- Today a lost wedge costs 1 health and fights end by "no wedge left" at 11 to 15 of 15 health. New lever: health lost for each wedge of yours the corp takes. Start at 2, also measure 3. The aim: health and wedges run out at about the same time, so health, healing and what is carried to the next fight matter.
- Every way of losing a wedge counts, also by an enemy's rule. INFORMED CONSENT's bill costs no health today: it now does too. A wedge taken and won back in the same turn counts as today.
- A fight is lost at health 0 or with no wedge left. Lost = the operative is lost, as today.
- The forecast, the line under the wheel, SEND IT (HEALTH 0 / NO WEDGE LEFT), enemy texts, legend and refusals say the new number, taken from the lever and never written as 1.

## 2. Bosses: health only
- Ruling: each boss's rule is its identity; whoever plays it wrong or brings no deck for it should lose; there is a whole campaign to prepare. **Only their health may go down.** No new way out, no softer rule, no hint pieces on the way, no lower damage.
- Lower `FOE` health of INFORMED CONSENT, HELIX and AUTOCLAVE. THE BLOOM and TRIAGE stay unless the balance needs them lower. None goes up.
- Keep: a deck that fits wins, one that does not loses. Report wins against each boss by number of tier 3 sites and by strength of the deck.

## 3. Helpers rest after helping
- Ruling: "Helpers should be usable every fight, but should have a cooldown of number of netrun combats before it's usable again."
- Each helper can be used in any fight, once. After that they rest for a number of the runner's fights (lever `REST`, by level 1 to 5; start at 2 for all). REST 2 = used in fight 1, back in fight 4. `TIMES` goes to 1 at every level.
- Every fight on the street counts, elites too. The rest runs on through the street up to the boss. A new netrun starts with everybody rested (call).
- The button says "RESTS: 2 more fights" and cannot be pressed, with the reason on pointing. The street shows who is ready before the next step is chosen, because saving help for the boss is the decision. Help strengths may be retuned: with fewer uses they may be worth more. HACKER and FIXER from level 3 keep their three wedges.

## 4. One stop at your HQ before the raid
- When a netrun draws a raid (won or lost, also after a lost corp HQ try): first the reward and the HQ screen with everything it has between raids (give the level, upgrade, sticker, repair, recruit), then posts, then the raid. The raid at hand is named there: which site, which kind.
- No second full stop is taken away: after the raid the HQ screen comes as today. The Heat, the lock and prices do not change. No implants or card removal at the HQ.
- Talents taken there count in that raid.

## Not in this step
- Won fights that drag: the designer said leave it.
- What a raid costs the HQ (10/30/60/100% and its steps): question still open with the designer. Do not touch.
- One level a netrun, Heat, what opens tiers and the HQ, abilities off per tier 3 win, player cards, implants, stickers, raid upgrades, PULL_OUT.

## The bots
They know the new health price, plan whom to use and when (hold a helper for an elite or the boss), and use the HQ stop. A bot that wastes help measures the wrong game.

## Balance
- Target as before: best of crew and mixed wins 20 to 30%, star clearly below; 8 to 15 netruns; classes alike within reason; no one runs more than half.
- Levers: street enemies, raid evidence and troopers, help strengths, REST, the three bosses' health downward. The corp never scales off the player's build.
- Compare settings on the same seeds, report on fresh ones. Also report: how fights are lost (health 0 / no wedge left / both within a turn), health left after won fights, helps used by step of the street, level of whoever is posted at the raided site.

## Done when
- `check.js` passes, with tests for: health for each lost wedge in every way there is, forecast equals result; rest counted right over a street and through save and replay; the stop at the HQ in all three cases; a talent bought there works in that raid. With levers at rest the old golden fights stay unchanged.
- README: rules, tables, calls. Old saves are refused with a reason.
- Screens fit 1400x860. Texts short, US English, no trap's catch told beforehand.
- If the target cannot be met with these levers: stop and report the best numbers.
