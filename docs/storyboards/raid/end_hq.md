# END: THEY REACH THE HQ
Panels: `end_hq.jpg`.

## 1. Idea
The one place that must not go. Their cold light climbs our house floor by floor, and the player watches to see where it stops. At the end they know how much of the HQ is left without reading a number.

## 2. From and to
**From:** map, last step; or at_the_door when somebody holds the HQ. **To:** report (the HQ stands) or the first black frame of the lost campaign (boarded by others). **Carries across:** the pink HQ sign: map disc, neon on the roof, then the city view.

## 3. Today
The HQ is treated like any site: a pink disc, then a **red cross**, because `RaidBoardModel.lost` crosses the last target whenever something was found. An HQ that survives with 17 % looks as lost as one that fell. No current film exists; the lab stops with an error on this frame (group.md).

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-1.1 | Down to our own house | 4400 to 240 m, the door move, wider | The pink sign | Tallest house near it, every window warm | none | Blueprint and route gone | City |
| 2 | 1.1-1.5 | They stop at the door | Still | Unit at the foot of the house | same | none | The question comes here, if there is one | House |
| 3 | 1.5-2.5 | Cold light climbs from the door, floor after floor | Still; knock 3 px per floor | Upward | Warm gives way to white | none | none | Units, street |
| 4 | 2.5-2.8 | It stops | Dead still | The border of warm and cold | Upper floors warm, sign lit | none | **No cross** | All |
| 5 | 2.8-3.4 | Sheets slide from the bar on to the paper | Still | Bar to paper | City 50 % | Sheets | report; CELL HQ is its second row | House |
| 6b | 2.5-3.7 | Health 0: the last window goes cold, sign out, 0.4 s dark, then the house breaks into 0s and 1s from the ground up | Still | The whole house | Darkest frame of the game, then the digits | Digits, white and pink | none; no report | All |

Floors turned = `share` of the HQ's health, rounded to a floor but never to none or all unless it is so. Eight floors; at -83 %, seven.

## 5. Repeats and skips
The last raid of each campaign, and earlier only when the HQ is all that is held: once or twice a campaign, 3.4 s, never shortened. A press jumps to the finished report. Under 6b a press jumps to the campaign's end. Reduce motion: the final light of the house, full report.

## 6. Build list
**MUST**
1. Data: the frame says that this place is the HQ, its health before and after. Today only `share` and `back` exist.
2. World: an HQ house (taller, pink sign), with the same window uniform as the site house, counted by floor.
3. Marks: no cross on an HQ that stands.
4. Effects: a building-sized break-up for 6b.

**NICE:** the warm floors flicker once when the light stops under them.

**Reused:** door shot, breath, sheets, report.

## 7. Open rule questions
- The HQ loses health in **every** raid that finds something, not only when it is raided. Default: only the report's row says so there; this sequence is for raids that go to the HQ.
- Does what is shown measure the health lost, or the health left? Default: lost in **this** raid is what climbs; floors lost earlier are dark from the start.
- 6b: may the campaign's end follow without a report? Default: yes; one paper at a time, and the audit file is theirs.

## 8. Checks for a stranger
1. At 2.7 s: "Is the HQ lost?" No. "How much is gone?" Within one floor.
2. They name this house as ours before anything happens to it.
3. 6b and beat 4 are never confused, in grey at 320 px.
4. Nothing red is drawn on a house that still stands.

## 9. Test entry
`raid_last.json`, open at 53, then 54 (question) and 55 (`share` 83, `gone`). 6b needs a frame with HQ health at or under `share`.
