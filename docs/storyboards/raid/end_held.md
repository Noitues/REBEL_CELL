# END: THE HQ HOLDS
Panels: `end_held.jpg`.

## 1. Idea
Nothing happens, and that is the prize: our house, all its lamps on, an empty street in the rain. The largest win of a campaign is shown as the calmest picture in it.

**Do the rules know it?** Only here. In an ordinary raid the site is lost even when nobody gets through. When the last place is the HQ and all is burned, the HQ loses nothing and stays; in the last raid sites that did not fall stay ours as well.

## 2. From and to
**From:** map, a step, last sheet still on the bar. **To:** report with CELL HOLDS; then leave_board. **Carries across:** the HQ sign.

## 3. Today
Plays as ALL BURNED: units rush on, and a fire is lit beside the **HQ**, with our loop round it. It looks as if we burned down our own headquarters. (From code: `_end` with `late`.)

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | The last sheet burns in the middle of their step; they stop where they stand | Map, still | Bar's end | Units drop to 60 % | One page falls | STEP gone | Units, from 0.4 |
| 2 | 0.6-1.4 | Their plan is wiped off the map, from them towards us | Map; leaves at 1.3 | The cloth, along the route to the HQ | Pink sign brightest | none | Red routes and crosshairs wiped; small yellow loops on sites that still stand | Cards |
| 3 | 1.4-2.4 | Down to the HQ, then a breath | 4400 to 240 m in 0.75, then still | The house | Every window warm, sign lit; street dark | Rain | none | Everything |
| 4 | 2.4-2.8 | Ours | Still | The loop closes at the sign | same | none | One yellow loop, 0.4 s | House |
| 5 | 2.9-4.7 | Their paper, our word on it | Still | Paper to sticker | City 60 %, house stays bright | none | report; CELL HOLDS | House |

Units do not run on here and do not turn round: the rules end the raid at that moment and say nothing about either.

## 5. Repeats and skips
At most once a campaign, many campaigns never. 2.9 s to the paper; never shortened. A press jumps to the finished report. Reduce motion: warm house, loop, report.

## 6. Build list
**MUST**
1. Data: the same HQ field as end_hq. The branch is **HQ and clean**; it replaces the bonfire.
2. Marks: a wipe of all red pencil that runs along the route.
3. UI: the report's sticker takes its word from the ending.
4. World: HQ house (shared with end_hq), all floors lit except those lost earlier.

**NICE:** one window goes out: somebody goes to bed. Cut it if anybody asks what it means.

**Reused:** door move, loop, report.

## 7. Open rule questions
- CELL HOLDS is the word in the art bible (4.8); the newer report has ALL BURNED for every clean raid. Default: CELL HOLDS for the HQ, ALL BURNED for a site we gave up.
- Should an ordinary site be kept when nobody is left to reach it? The rules say no. Default: no; end_burned with an empty street.
- One of the two sites fell but the HQ was clean: win or not? Default: this ending; the fallen one keeps its red cross.

## 8. Checks for a stranger
1. "Did they get in?" No. "Did anything burn?" Only paper.
2. At 2.3 s nothing in the picture is red.
3. They can tell this ending from ALL BURNED in a grey still.
4. After it they know which sites they still have.

## 9. Test entry
None recorded: needs a last raid that ends `clean`. Until then `raid_last.json`, frame 40, with a hand-made last frame (`clean` true, `left` 0, `share` 0).
