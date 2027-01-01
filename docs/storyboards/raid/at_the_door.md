# AT THE DOOR
Panels: `at_the_door.jpg`. "House" = our shed prop (`RaidBoardHideout`), see group.md.

## 1. Idea
It is the operative's moment: they are outside, alone, and something is still unburned. The player feels one short breath, then makes a trade they can see: sheets on the bar against a person.

## 2. From and to
**From:** map, 4400 m, STEP just pressed, frame before phase `stay`. **To:** door shot, 160 m, two stickers waiting; then end_found (GET OUT) or end_taken (STAY). **Carries across:** the operative's beacon, seen on the map and on the roof.

## 3. Today
`raid_board_view.gd` `_go_to_the_door`, `_ask`; `raid_board_choice.gd`. Push 0.55 s, stickers at once. (Read from code and from an older film; no current film of this turn was finished in time.)
- There is no site in the picture, only a round sign on the asphalt, over the trucks (r27 look, "found" turn). Nobody can see what is being held.
- Beacon, crosshair, name plate, sign and two stickers arrive together.
- Whoever gets out simply vanishes with the board's next state.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.4 | The first unit takes the last street | Map, leaves at 0.35, with the step | That unit, by its motion | Raid brightest | none | STEP drops | All other units |
| 2 | 0.4-1.1 | It drives up to the house | 4400 to 160 m, ease in-out, lands before the wheels stop; house at 0.66 of the width | Symbol becomes model, on one path to the house | House windows amber, the warmest thing | none | Route, crosshair, blueprint gone by 0.9 | Traffic |
| 3 | 1.1-1.5 | It stands. The operative is on the roof | Dead still | Up from the door to the beacon | Dark street round the house | none | Beacon and call sign only | All |
| 4 | 1.5-2.0 | GET OUT slaps, 0.2 s later STAY | Still | Left, to the last thing that moved | City -30 % | none | Two stickers on the side away from the units | Units |
| 5 | pointing | At STAY: the sheets it burns glow on the bar, red slash through the person. At GET OUT: both clear | Still | Bar and person | Sheets orange | none | Other sticker 60 % | All |
| 6 | +0.0-0.6 | GET OUT: beacon comes off the roof, runs off left, away from them. STAY: that sticker presses flat, the other peels | Still | The running light | House lamps stay on | none | Stickers gone by 0.3 | Units until 0.5 |

## 5. Repeats and skips
Asked in at most one ending in two; in the last raid up to three times. First time 2.0 s; after that beat 3 is 0.2 s (1.7 s). A press before 1.5 lands on beat 4: **it never answers the question**. A press after the answer jumps to the next sequence's end. Reduce motion: door shot, both stickers, waiting.

## 6. Build list
**MUST**
1. Camera and timing: the push starts with the last step; cues on facts (step begun, unit stopped, answer given).
2. World: the house stands at the site from the start of the door shot, whatever the ending.
3. UI: stickers 0.2 s apart, placed on the unit-free side of the house.
4. Marks: sign, crosshair and name plate are off in the door shot.

**NICE:** beacon runs off (a slide along the street, cone folded); first unit brakes with a dip.

**Reused:** `RaidBoardChoice`, `_weigh` (glow and slash), `area_with`, beacon strips.

## 7. Open rule questions
- When the person is lost either way (`lost_anyway`, last raid), the slash stands under both answers. Default: keep; it is a fact, not a forecast.
- The rules skip the question when nothing would change. Default: no beat for that, straight to end_found.
- In the last raid several places can fall in one step. Default: one question after the other, without leaving the door shot in between.

## 8. Checks for a stranger
1. At 1.3 s: "Who is in trouble, and where?" They point at the roof.
2. At beat 5 without being told: "What does STAY cost, what does it buy?"
3. At beat 4 no sticker covers a unit, the person or the house.
4. After GET OUT: "Did they get away?" Yes, and which way.

## 9. Test entry
`raid_stay.json`, open at frame 4, show frame 5 (asked), then 6 (STAY). Last raid: `raid_last.json`, 53 to 54. **Never open directly on 5, 54 or 77:** `RaidBoardView.open` fails there today (group.md). GET OUT: `raid_middle.json`, 76 to 77 (asked) to 78.
