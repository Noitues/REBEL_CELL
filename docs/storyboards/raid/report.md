# THE RAID REPORT
Panels: `report.jpg`.

## 1. Idea
Their paper about our night, and it must be read in one glance: what they got, what it costs, who is gone. After ten campaigns the player reads the third line without looking for it.

## 2. From and to
**From:** the last beat of any ending, camera still at the door. **To:** NEXT ready; eye on the verdict, then NEXT. **Carries across:** the sheets from the bar (found) or the fire beside the paper (burned).

## 3. Today
`raid_board_report.gd`: 330 px wide, rises 0.4 s with everything printed, sticker 0.5 s later, NEXT there from the start.
- Labels are about 10 px high at 1280x720, values 16; the paper is a quarter of the width and hard to read.
- All rows at once: the eye goes to the stamp, and the person's row is missed.
- An upgrade lost by the rules (`drop`) and health won back are not told as such; +5 % only shows inside the HQ row.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.35 | The paper comes up on the dark half | Still | Its head | City to 50 %, house stays | none | Empty rows; bar still there | City |
| 2 | 0.35-0.75 | EVIDENCE FOUND: the number runs to what the bar showed | Still | Right end of row 1 | Paper brightest | Sheets land (only if any are left) | Bar goes when empty | Rest |
| 3 | 0.75-1.15 | CELL HQ, then the person, each in one blow, 0.2 s apart | Still | Down the right edge | same | none | Loss red, gain green, always with a word or sign | Rest |
| 4a | 1.3-1.5 | Found: their stamp TAKEN | Knock 3 px | Stamp | same | none | Stamp | Rows |
| 4b | 1.3-1.5 | Burned or held: our sticker, same place | Knock 3 px | Sticker | same | none | ALL BURNED or CELL HOLDS | Rows |
| 4c | 1.5-1.8 | Rare: the upgrade we lose flies in and is clipped to the paper | Still | The sticker, lower left | same | none | Its sticker, struck in red | Rows |
| 5 | 1.8 | NEXT slaps on | Still | NEXT | same | none | NEXT | All |

**Fixed order, always:** evidence, HQ, people, places. Ordinary raid: three rows. Last raid: one row per person lost, then one per place (TAKEN or HELD OUT), all in one blow at 1.15.

## 5. Repeats and skips
Every raid, about four times a campaign: 1.8 s, later raids 1.2 s (rows 0.1 s apart). A press at any time shows all of it with NEXT; **the next press** leaves. Reduce motion: complete at once.

## 6. Build list
**MUST**
1. UI: 460 px wide, rows 48 px, values 31 px, labels 19 px (at 1280x720).
2. Timing: rows are cues, not one block; NEXT last.
3. Data: `drop` with the lost upgrade's id, places with their fate, every person lost. The rules have them; the frames do not.
4. UI: 4c, reusing the carried sticker.

**NICE:** the stamp's ink is uneven each time (seeded by the raid).

**Reused:** `RaidPaper`, `CorpPaperPanel`, `RaidSticker`, page sprites.

## 7. Open rule questions
- Upgrades won and works to keep are not on the paper. Default: right; they are ours, not theirs, and follow by themselves.
- HELD OUT comes from the browser's words ("held out"). Default: use it, places only.
- Nobody held the site: no person row. Default: as today.

## 8. Checks for a stranger
1. Shown for one second: they say what was found and who was lost.
2. Read at arm's length on a 13 inch screen.
3. Fire or house is in sight beside the paper, never under it.
4. A second press is never needed to see something that was there to see.

## 9. Test entry
`raid_found.json` 5 to 6; `raid_burned.json` 5 to 6; `raid_stay.json` 5 to 6. 4c and the last raid's rows need an export.
