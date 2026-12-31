# MARKET DAY: storyboard
Drawn: `market_day.jpg`. t = 0 is the player's press. "Trap" here = JAM or FOAM.

## 1. Idea
The city's moment: the market helps. One stall thrown in the road, and the whole quarter spills out behind it. The player feels the street is on their side. Understood: **with a stall there, the trap holds one block further on every side.**

## 2. From and to
- **Before:** map; the MARKET's stall roadblock stands at a corner a ready JAM or FOAM reaches; units round about, some out of its reach.
- **After:** map; the trap's stuff and strings of light one block further than usual; everyone there has beads. The eye rests on the lit star of streets.
- **Carries across:** the stall's lamp.

## 3. Today
Filmed (`work/f3.avi`): a plain JAM with more beads. The stall is an ordinary barrier under the STEP button, the extra reach has no visible reason, the scout is cut off at the edge.

## 4. Shots (first time 5.4 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down to the stall: awning, crates, one string of bulbs, thrown across the street; the trap sticker at the corner beside it | Map to 200 m, both in frame | The bulbs, then the sticker | Bulbs warm, brightest | none | Blueprint fades | Street |
| 2 | 0.55-0.75 | One breath | Still | Sticker | Same | none | Sticker glints | All |
| 3 | 0.75-1.15 | **The trap goes** as it always does, to its normal reach. Those inside are caught | Knock 9 px | The trap | As in its own board | Cars or foam | Sticker peels; beads | Stall |
| 4 | 1.15-1.9 | From the stall the bulbs run on: along every street, house to house, one block more. Awnings drop open as they pass. Behind the bulbs comes the same stuff, cars or foam | 200 to 560 m, 0.75 s, rides the fronts outwards | The light front that goes to the nearest unit outside | Bulb strings amber, hard dots, not a glow; streets behind them warm | String fronts, 4 at most; trap front 15 m behind | none | Centre |
| 5 | 1.9-2.1 | The fronts reach those further out: caught, one after another by distance | Still | Each new set of beads | none | Trap stuff closes round them | Beads at contact | Centre |
| 6 | 2.1-4.1 | MARKET DAY slaps over the stall (2.3); one wide loop round all of it (2.55-3.0) | Still | Name, round the loop | City -32 %, bulbs stay | At rest | Name, loop | All |
| 7 | 4.1-5.4 | Out. The lit star of streets stands on the map | To map 0.55 | Star of streets, held symbols, STEP | Bulbs go out with the hold | none | STEP full | Rest |

**Not FLASHOVER because:** it grows from a stall along strings of light, in four directions at once, warm and dotted; nothing burns. **Not a plain JAM because:** seen from further off, with bulbs overhead.

## 5. Repeats and skips
Needs the MARKET in the raid: about one raid in four, then once or twice, because the stall comes back every round. Later ones 3.8 s (no shot 2, fronts 0.55, name 1.0). A press ends it. Reduce motion: full reach at once, beads, name, bulbs on.

## 6. Build list
- **MUST 1 (data).** `thrown`: which roadblocks are stalls. One list in the frame; the test entry has it already.
- **MUST 2 (world).** Stall model: roadblock size, striped awning, crates, a pole with bulbs. The yard stall in `raid_board_mesher.gd` is the start. Used by `site_powers` too.
- **MUST 3 (effects).** Bulb string: a sagging line between facades along a street course, dots every 6 m, grows as a front. Instanced quads, no lights.
- **MUST 4 (effects).** The trap's area in two waves: normal reach first, the rest behind the bulbs. The frame must say which corners are extra, or they are taken as those further than the trap's own reach (JAM 0, FOAM 1).
- NICE: awnings on fronts dropping open. Reused: JAM cars, foam, beads, camera keys, loop, name.

## 7. Open rule questions
- The further ring holds units but does not shut its corners (only the trap's own reach does). Should cars and foam lie there? Default: yes for the hold's length, thinner, with a gap a unit wide.
- One block can be 100 to 300 m. Over 600 m the models are symbols. Default: cap the picture at 600 m; what lies beyond is told on the map.

## 8. Checks
1. Where did the lights start? At the stall.
2. "How far does the trap normally reach, and how far now?" They can show both.
3. At 3.0 s every unit inside the loop has beads, none outside.
4. In a small still it is the only warm dotted picture of the twelve.

## 9. Test entry
`fixtures/raid_marketday.json`, frame 4, then 5 (three held one block off).

## 10. The second version (31 December): what the stall does to the machine
The blind critics (6.3 / 6.8): "floating light balls look like bokeh; nothing says what the stall does to the trooper". Shots 1 to 6 are now:

1. The trooper marches up to the crossing; the stall beside it is dark, its cloth down. Both are in the picture from here to the end.
2. The stall springs open. Bulbs on wires, warm and pink, shoot across the road.
3. Carts roll out of it, stands with a lit sign fold out and stacks of crates come down round the machine, one after another, each from the other side. Each bumps it on to the next.
4. The strings snap tight round it and pull it towards the stall: a white and pink light. 0.3 s later the name comes, over the machine. The loop leans round both.
5. All its lamps go out one by one, then what is dark folds away. The machine stays, held. The star of lights down the streets stays on the map as before.

**No crowd.** The order asked for people of light. The designer ruled "no people in the netrun or city views" (A-213, pillar 6), so the market itself is what it cannot get through.
**No digits.** A JAM and a FOAM hold; whoever is held does not go to pieces.
No car of the jam comes through the stall or the stands: those whose way in crosses them are left out.
Gone: the last car with its wreck. In the code: `RaidBoardBazaar`, called by `RaidBoardMarket`.
