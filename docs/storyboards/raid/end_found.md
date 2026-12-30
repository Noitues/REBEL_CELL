# END: THEY FIND IT
Panels: `end_found.jpg`.

## 1. Idea
Their moment. What we failed to burn is still in the house, and we watch them walk in and file it. At the end the player knows that the number on their paper is what was left on our bar.

## 2. From and to
**From:** door shot, still (at_the_door 3 when nothing is asked, or its answer GET OUT). **To:** report, on the same shot. **Carries across:** the unburned sheets, from the bar to the paper.

## 3. Today
"found" turn, filmed for this board: push at 1.8 s, sign bursts into digits 0.6 s after landing, cross, paper 1.7 s later.
- The **red cross hangs at the top edge of the picture over nothing**; the sign jumps there from the street.
- Yellow digits fly out of a parked truck: it looks as if the truck was destroyed.
- The bar keeps its sheets, the paper has a number; nothing links them.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.2 | They stand at the door | 160 m, still | House, between them and us | Windows amber | none | none | All |
| 2 | 0.2-0.8 | They go in: windows turn cold white, from the door on, five steps | Still | Along the windows | House falls out of the city's warm light; city -40 % | none | none | Units outside |
| 3 | 0.9-1.3 | Crossed out | Still | The cross, on the house | House cold, red on it | none | Red pencil, two strokes of 0.2 s | House |
| 4 | 1.3-2.0 | The sheets left on the bar slide on to the rising paper | Still | From the bar down to the paper | City to 50 % | Up to 15 sheets, one arc | Bar empties; report starts at 1.3 | House, cross |

No digits here: they stay with units that go out in play, a person lost, and a fallen HQ.

## 5. Repeats and skips
The usual ending of a raid that was not won: about twice a campaign. Unasked, from the last step: 1.1 (push) + 0.4 (breath) + 2.0 = 3.5 s; the paper is already up by then, NEXT stands at 4.6. Beat 2 is 0.4 s after the first time. A press jumps to the finished report. Reduce motion: door shot, cold windows, cross, full report.

## 6. Build list
**MUST**
1. World: window light of the house as one uniform: amber, cold white or orange, and what share of the windows has changed.
2. Marks: the cross is laid on the **house**, sized to it (about 0.9 of its height), not on the lifted sign.
3. UI: sheets leave the bar and land on the paper's first row (`RaidBoardFuse` pages with a target).
4. Effects: remove the site's burst into digits (needs a yes, group.md).

**NICE:** nearest trooper turns to the door in beat 2.

**Reused:** door shot, `hush`, pencil cross, falling pages.

## 7. Open rule questions
- The site is lost in every ending; the cross marks only the endings where its blocks go to them. Default: cross = found, yellow loop = burned.
- The one who held the site is lost when most was found in a HARD raid (`gone`), even without having stayed. Default: end_taken A2-A3 between beats 2 and 3.

## 8. Checks for a stranger
1. At 0.8 s: "Who is in the house?" Them.
2. "What did they get, and how much?" The papers; the number.
3. No light, digit or mark sits on a truck.
4. The cross covers the house and nothing else.

## 9. Test entry
`raid_found.json`, frames 3 to 6; mock `raid_traps_mock.tscn -- --turn=found`. It ends with `gone`: it plays end_taken A2-A3 too. A plain one, nobody lost: `raid_middle.json`, 77 to 78 (after GET OUT).
