# Build brief: joined campaign J2.8 (one fix round)

**One sentence:** nothing new, but what the screen says is right, complete and in its place.

Works on `tools/proto_web/joined2/` (J2.7). Approved by the designer for tonight: bugs, confusing text, layout. **No new rule, card, number or balance change.** A point that needs one is written into the report, not built. A fight, street and raid must end exactly as before with the same moves (goldens unchanged).

Never say beforehand what a trap or a line will catch in a raid (ruling). Texts are short, plain US English. Edit the sources, then `make_net.js` (fw.js, fight_ui.js, raid.js are made from them).

## Fight
1. Helper button: says that the charge lands after your own wedges act; shows the real number when a rule of the enemy changes it (IRON LUNG's double turn: 42, not 21).
2. Refusals that say why: a helper who already helped that wedge; JAM on a wedge where it cannot go, and the card's own text says which wedges it is for; "That card cannot be played there." wherever a better reason is known.
3. A play that does nothing: a second FOLLOW-UP on one wedge, and AIM with no corp wedge under a needle. Do not change the rule: say it before it is played (on the card or wedge while choosing).
4. AUTOCLAVE's rule: check in the code what a wedge loses at a barrier and whether a corp wedge regains health there; say exactly that.
5. THE BLOOM: say what each bud costs the mass and what happens at mass 0. Check in the code first.
6. HELIX: say what breaks a pair, if MODE cards or others do. Check first.
7. A wedge's printed action number and the hits in the forecast: where implants or cards add to every hit, the number on the wedge includes it, or the legend says what adds to it.
8. JAM on corp wedges: the legend or the pointing text says when the wedge acts again.
9. Corp DRAIN ignores block, and what is left over after a wedge falls inside one chain: say what is true, in the enemy's text or the legend.
10. IMPLANTS, TALENTS in the fight panel lists all talents, also MENDER and SWARM TACTICS; for those that do nothing in a fight, grouped as "in raids" or "at the HQ".
11. Helper buttons and FAST keep one row at 1400x860 with four helpers of level 5.

## Names
12. One name each and no brackets where a player reads them: TRIAGE (CARD) / (BOSS), BLOOD BANK (ENEMY) / (IMPLANT), CAPACITOR (IMPLANT), SPIKE (TALENT), OVERCLOCK (RAID), and any other pair. Boss names and class signature cards keep theirs; the other one gets a new short name that fits the theme (list them in the report). Only shown names change, never ids or saves. The talent FUSE and the person FUSE: rename the talent.

## Map, HQ, levels
13. "Heat 95, 10 more." reads "Heat 95 (+10). Raid at 100.", in every place that says it.
14. A signature that takes the place of a card says so in the choice and once more after it, with both names.
15. The offers at level 4 and 5: each line on its own row, no line runs into the next.
16. UPGRADES in the header is never cut in the middle of a name: a count and the list on pointing, or a second row.
17. After a lost corp HQ try: the line about trying again also says at which HQ health the coming raid ends the campaign.
18. After a lost netrun the page says what decided the fight in one or two lines (wedges by turn, health), from the log.
19. "Game log: off here" is not shown to a player when there is no log (keep it when the log works or fails).
20. The street header shows credits once: what is safe and what is not yet.

## Raid
21. The trap list says "LONG SHOT of KITE (+4)" once, not four times; the same for every line that gives several.
22. "To place: ROADBLOCK" and any piece that cannot be placed any more this round is gray and says why on pointing.
23. FREIGHT YARD: "Nobody stands at your FREIGHT YARD." when that is the reason. The street under an overpass that is shut has a name of its own, not CONTAINER.
24. FALSE ORDERS next to a commander: the marker says that they do not listen while a commander is near, when that is already true now.
25. JAM and FOAM that hold longer in one raid than in another: the trap's text says from what (talent, upgrade, kind of raid).
26. "One card a raid" is said on the cards before one is burned (two with PACK RAT).
27. Roadblocks: one number for this round and one for those bound to somebody's ground, worded so that they cannot be read as two totals. With LAST MINUTE the button shows how many may go up while planning.
28. A truck's distance: say that the time to break a roadblock is not in it, or add it.
29. Empty sites in the list of posts: one line "9 sites with nobody".
30. **The box with somebody's raid lines on the map covers markers** (seed 11, raid 1: ROOK's box lies over group 2 beside the start). It goes where nothing is, or shows only the name and the rest on pointing.
31. The raid page does not scroll as a whole at 1400x860 in planning with everything open that is open by default.

## Done when
- `check.js` passes, with a test for 3, 12 (no bracket suffix in any shown name), 13, 21, 22, 26 and 30 or the closest thing that can be tested without a page; goldens unchanged.
- A picture of every changed screen from the last state of the code, looked at.
- README: build J2.8, a short table "point, what was done" for 1 to 31; what turned out to be no fault says so with the reason.
