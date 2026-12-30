# P2 Pause to title: LEAVE THE LIGHT ON
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

Sheet: `P2_pause_title.jpg`. A4 backwards.

## 1. Idea
We rise out of our streets, and one light stays on: ours. The player leaves with the certainty that everything is kept, and has seen where to find it.

## 2. From and to
- **From:** pause menu over any mode, QUIT TO MAIN MENU pressed.
- **To:** title, BREACH focused, its chip with this campaign's line; our light in the city behind.
- **Carries across:** the block (city), or the photo that turns into the light (run).

## 3. Today
The menu shuts, a plain grey engine frame, a brown screen, then the title behind a wipe; the city comes later or not at all in the film. Whether anything was saved is a small word in a corner that sometimes falls on the switch.

## 4. Shots (1.3 s and the load)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 0 | before | The save is written and checked | | | | | the menu is still open | |
| 1 | 0.00-0.12 | Menu and HUD go; `> SAVED` types on under our block | still | from the button to the block | page back to full light for a moment | none | SAVED beside the light, not in the corner | |
| 2 | 0.12-0.50 | Up: the slant flattens, haze closes from the edges to the block | city pose to 27 degrees and wider, `fall` upwards | the block gets smaller, stays brightest | windows drown | haze in three steps | none | traffic |
| 3 | load | Haze, one light, SAVED | none | the light | as A4, beat 3 | none | SAVED stays readable | everything |
| 4 | 0.00-0.50 | The far city stands there | to the title pose, `land` | light, then up to the sign | sign is already on, no strike | haze opens | none | |
| 5 | 0.50-0.80 | BREACH slaps on first, then the rest together | still | BREACH | calm | none | chip has this campaign | |

**From a run:** in beat 1 the photo shrinks to the size of the light, at the place where the run is. In a room or a fight there is no city to rise from: the haze closes over the room in 0.25 s, the light stands in it, beats 3 to 5 follow.

## 5. Repeats and skips
Once per session. A press ends it on the title. Reduce motion: short fade, SAVED still shown for its reading time. Headless: at once.

## 6. Build list
- **Camera:** MUST 1: A4's path backwards (same code, two poses changed over).
- **Data:** MUST 2: if the save fails, the menu stays open and says so; no way out that loses a campaign in silence. Today the result of `autosave()` is thrown away.
- **UI:** MUST 3: SAVED stands at the light, inside the edge layer (`Fx.hold_saved` exists). NICE: photo turns into the light.
- **World:** MUST 4: title's city shows the light for the saved campaign at the same city point.

## 7. Open questions
1. What does the menu say when saving fails? Words: `> NOT SAVED. TRY AGAIN` # TR, and a second row QUIT ANYWAY. **Default: this.**

## 8. Checks
1. Asked at the end: "is your game saved, and how do you know?" Both answered.
2. The light at the start and at the end is called the same place.
3. Run after A4 the two look like one move, there and back.
4. No grey, no brown frame.

## 9. Test entry
`doors_lab.tscn -- --edge=P2`, `--edge=P2 --from=fight`, `--edge=P2 --save-fails`.
