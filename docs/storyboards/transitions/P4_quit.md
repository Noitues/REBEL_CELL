# P4 Quit to desktop: LIGHTS OUT
Sheet: `P4_quit.jpg`.

## 1. Idea
We cut our own power, quickly and tidily. The sign goes, the city does not: it was there before us and it will be there tomorrow.

## 2. From and to
- **From:** the question "Quit REBEL_CELL?" on the title, or from the pause menu.
- **To:** the desktop. **Carries across:** nothing; the last thing seen is our light.

## 3. Today
The page blurs for a frame without a dialog, then the dialog enters; KEEP GOING yellow, QUIT small. On QUIT the window closes on whatever frame was up, before or after the save, without a sign that it was saved.

## 4. Shots (0.45 s)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | question, 0.15 | Dialog and dim in the same frame (as P1) | none | the question | dialog lightest | none | `Your campaign is autosaved.` | all |
| 2 | 0.00-0.10 | QUIT: the save is already written; dialog gone, `> SAVED` in its place | none | the middle | dark | none | SAVED | |
| 3 | 0.10-0.25 | REBEL_ goes out, CELL a moment later | none | the sign | the sign's spill leaves the roofs | none, no flicker | | city |
| 4 | 0.25-0.45 | Haze closes in three steps; our light last | none | the light | to the haze's dark violet | three steps | none | |
| 5 | 0.45 | The window closes on that colour | | | | | | |

From the pause menu in a fight or in the city: beats 2, 4, 5; there is no sign to put out, 0.3 s.

**Alt-F4, the window's cross, shutdown:** no sequence at all. Save, close.

**On the title since 2026-12-30 (no cut, no curtain):** no haze. The words go in 0.1 s, SAVED stands beside our light, the Core goes out from 0 to 0.14 s, then the dark runs from there to our feet; ours goes last, at 0.45 s the window closes
on the dark city (`TitleCity.go_dark`, `LightsOut`). From a pause menu the night still closes over the picture until those screens stand in the World.

## 5. Repeats and skips
Once per session. A press ends it: the window closes at once. Reduce motion and headless: closes at once. The window is never kept open by a picture: after 0.6 s it closes whatever happens.

## 6. Build list
- **Data:** MUST 1: save first, then the picture. If the save fails: the dialog stays and says so (P2, question 1). MUST 2: the 0.6 s limit.
- **UI:** MUST 3: dialog and dim in one frame. NICE: the sign in two parts (A1, MUST 4, backwards).
- **Effects:** NICE: haze cover, reused from A4. Without it: a plain cut to the haze colour.
- A cheap board: three things, all shared.

## 7. Open questions
None.

## 8. Checks
1. From the press to the desktop under 0.6 s, measured.
2. "Was it saved?" Yes, it said so.
3. Alt-F4 in a fight, start again, continue: the same fight (P3's test covers it).

## 9. Test entry
`doors_lab.tscn -- --edge=P4` (the lab stops instead of closing), `--from=fight`.
