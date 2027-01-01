# A2 Title to new campaign: THE LIGHTS GO DOWN
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

Sheet: `A2_new_campaign.jpg`.

## 1. Idea
We pull a sheet of glass over the city and plan. We have **not** gone in: the camera stays where it is, because going down is what A3 does with the campaign that is chosen here.

## 2. From and to
- **From:** title, OVERTHROW focused.
- **To:** the page of choices (target, home, crew) on terminal glass, START can be pressed, eye on the first choice.
- **Carries across:** the OVERTHROW sticker. It flies to the top left and is the page's title.

## 3. Today
LOADING on a black dim for 0.3 s of film (the real load comes on top), then the old wireframe tiles on black, then the page behind a wipe. The city vanishes for an empty ground. Two dark screens for one click.

## 4. Shots (1.3 s and the load)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | OVERTHROW is pressed flat, comes off its row | title pose, still | the sticker | unchanged | none | sticker squash 6 % | the rest |
| 2 | 0.10-0.45 | It flies to the top left; chips and panels slide off left; the sign goes dark | still | follows the sticker | city sinks to 45 % behind haze | haze to its first step only | sticker lands at 0.42 | city |
| 3 | load | Held: dark city, one sticker. Nothing moves | still | the sticker | still picture | none | after 1.2 s: `> opening the file` | everything |
| 4 | 0.00-0.55 | The glass types open from the top edge, row by row | still | down from the sticker to TARGET | glass is the lightest area | one wipe line | rows 0.06 apart | city |
| 5 | 0.55-0.85 | START slaps on, last | still | back to the first choice, which has the focus | START not brighter than the focus | none | START | all else |

**Back (Esc):** the same backwards in 0.5 s, without a load if the title is still in memory.

## 5. Repeats and skips
About once per campaign. The page works from its first frame; a click on a row that has typed on acts. Reduce motion: cross-fade 0.2 s. Headless: at once.

## 6. Build list
- **Camera, timing:** none moves. NICE: the way back.
- **Effects:** MUST 1: the edge layer's cover as a *still picture of the city under haze*, not full haze, and the same picture behind the arriving page.
- **UI:** MUST 2: OVERTHROW as a carry with its landing on `show_start`. MUST 3: `LoadingOverlay` and the wireframe tiles are gone from this edge. NICE: rows one after another.
- **Data:** none. Nothing is saved before START, as today.

## 7. Open questions
1. The page's title sticker is a yellow NEW CAMPAIGN today (house rule: page titles are yellow). **Default: OVERTHROW, blue, takes its place on this page only**; the words NEW CAMPAIGN stay in the terminal's header line.
2. All three slots full leads to the slots page: no edge, it is a page of the title. **Default: as today.**

## 8. Checks
1. At no moment is the city gone.
2. "Where did the sticker you pressed go?" It is the title.
3. Stopped during the load: nobody can say whether it stands still or hangs before 1.2 s.
4. The first thing named on the page is TARGET, not START.

## 9. Test entry
`doors_lab.tscn -- --edge=A2`: title, no campaign saved, OVERTHROW focused.
