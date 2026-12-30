# END: TAKEN
Panels: `end_taken.jpg`. A = a person. B = a place that falls while the last raid goes on.

## 1. Idea
The heaviest thing a raid can do: a person is gone for the campaign. It is the only quiet picture of the group, and it is held long enough to be felt, not explained.

## 2. From and to
**A from:** door shot, after STAY or after the windows turned cold. **A to:** end_found 3, end_burned 4 (when STAY burned the rest) or, inside the last raid, the map. **Carries across:** the roof, with and then without its light.
**B from and to:** map, last raid, STEP pressed; map, STEP ready.

## 3. Today
Digits burst over the sign while the site bursts too, the cross is laid and the camera has only just stopped; in the "found" turn all of it falls inside 0.5 s. Nobody can tell what was lost: a person, a site or a truck. A fallen place in the last raid gets its cross on the map; the order paper does not know it.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| A1 | 0.0-0.5 | Only after STAY: windows go orange, the promised sheets burn off the bar | 160 m, still | House, then up to the one who does not move | House the only warm light, city -45 % | Flames inside the windows, none on the roof | Stickers gone | Units |
| A2 | 0.5-1.0 | The beacon stands white 0.1 s, then breaks from the feet up into 0s and 1s | Still | The rising digits | Digits brightest | Digits in the class colour; the cone goes out | Call sign goes with it | Fire at half pace |
| A3 | 1.0-1.5 | An empty roof | Still | Where they stood | Dark | none | **none** | Everything |
| B1 | 0.0-0.4 | They reach one of the three places | Map, still | The unit entering the crosshair | as in play | none | Crosshair | Others walk on |
| B2 | 0.4-0.8 | It is crossed out, its beacon already gone | Still | The cross | Sign grey | none | Red cross, the same two strokes | Units |
| B3 | 0.8-1.6 | Its line on their work order is stamped TAKEN; then the red route draws on to the HQ | Still | Left to the paper, then back along the route | Order lit while stamped | none | Stamp, then route 0.4 s | Bar |

The word TAKEN is never in the city: it is what **they** write, so it stands on their paper.

## 5. Repeats and skips
A: perhaps once a campaign, some campaigns never. B: up to twice, in the last raid only. A is never shortened: 1.5 s. B is 1.6 s, the second time 1.0 s. A press jumps to the end of the whole ending. Reduce motion: no beacon, no digits; the report's row says TAKEN.

## 6. Build list
**MUST**
1. Timing: A2 starts only when A1 is over; 0.5 s with nothing moving after it.
2. Effects: the burst takes the beacon's own shape and class colour, from below upward; today it is a yellow disc.
3. Marks: B2 and B3 in turn, never together.
4. UI and data: the work order lists all places of a raid (today only the first name) and can stamp a line.

**NICE:** rain stays the only motion in A3.

**Reused:** `RaidBoardBits.burst`, house light, cross, stamp of `RaidPaper`.

## 7. Open rule questions
- **DOWN has no use in this raid's rules** (the rules book has no such state). Default: not shown anywhere in the raid.
- "Lost for good" may mean dead or caught. Default: the picture does not say; the word is TAKEN.
- B while somebody held the place: the question comes first, so the camera is at the door. Default: then the cross is laid there, the camera pulls back, B3 follows on the map.
- B when nobody held it: is that worth the door shot? Default: no, the map.

## 8. Checks for a stranger
1. "Who was lost?" They say the call sign, not "a truck" or "the garage".
2. At 1.2 s of A nothing moves but rain and fire.
3. B: "Is the raid over?" No. "Where do they go now?" To the HQ.
4. Sound off, once: STAY and being caught are told apart by the fire.

## 9. Test entry
A after STAY: `raid_stay.json` 4 to 6. A without STAY: `raid_found.json` 5 to 6. B: **no recording has a fallen place** (`fell` is 0 in every frame of `raid_last.json`); needs an export.
