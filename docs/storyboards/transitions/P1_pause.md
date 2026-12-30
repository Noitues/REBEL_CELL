# P1 Pause, options, codex: ONE STEP BACK
Sheet: `P1_pause.jpg`.

## 1. Idea
We take one step back from the glass; the city goes on without us but cannot touch us. Nothing here is an event: it must feel like a light switch.

## 2. From and to
- **From:** any mode, any moment, also in the middle of another sequence.
- **To:** menu open, RESUME focused, the frozen screen recognisable behind it.
- **Carries across:** the whole picture, in its place. No camera move, ever.

## 3. Today
First a frame with the blurred, dark page and **no menu**, then the menu comes in behind a wipe with its pencil notes writing on; about 0.35 s. Options: menu gone, an empty dark frame, then the panel. Two empty beats. Closing is instant, which is right. The page behind is blurred so far that the state cannot be read.

## 4. Shots (0.18 s open, 0.10 s close)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00 | On the press: page to 45 % light, menu's glass stands, RESUME there and focused | none | RESUME | glass is lightest | none | the first frame already works | all behind stops |
| 2 | 0.00-0.18 | Page sinks to 30 %, soft; the other stickers settle by 6 px | none | down the list | behind: big shapes stay readable | blur 0 to 6 px | stickers settle; pencil notes are simply there | |
| 3 | options or codex, 0.12 | The panel grows out of the row that was pressed; the menu stays under it, dimmed | none | the panel's first row | | none | no empty frame | |
| 4 | close, 0.00-0.10 | Menu is gone in one frame; light comes back | none | where it was before | up to full | none | focus returns to what had it | |

## 5. Repeats and skips
The most used door of all. The game takes input from the first frame after Esc: closing never delays. Esc, Esc in 0.1 s works. A running sequence stops where it is and goes on after; it does not end. Reduce motion: same, without settling. Pencil notes write on the first time in a session only.

## 6. Build list
- **Timing:** MUST 1: menu and dim in the same frame. MUST 2: no wipe on this page (`PageTransition` look GLASS) and none between menu and options.
- **Light:** MUST 3: dim to 30 %, blur at most 6 px, so that wheels, cards and the Heat line can still be recognised.
- **Data:** MUST 4: sequences of this group stand still under the menu. Today `get_tree().paused` stays false and `MotionSkip` ignores presses, but motion plays on.
- NICE: panel grows from its row.
- Reused: `PauseMenu`, `GlassScrim`, all stickers. The order of the rows is not touched.

## 7. Open questions
1. Should a fight's or raid's playing sequence also stand still? It touches other groups' screens. **Default: yes by rule, built by each owner; I supply one call that says "a menu is open".**

## 8. Checks
1. No frame shows a dim page without a menu.
2. Behind the menu a stranger says which mode it is.
3. Esc twice, fast: nothing changed, focus where it was.
4. "What does it do first?" Resume.

## 9. Test entry
`doors_lab.tscn -- --edge=P1` (city), `--edge=P1 --from=fight`.
