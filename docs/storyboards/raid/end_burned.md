# END: ALL BURNED
Panels: `end_burned.jpg`.

## 1. Idea
Ours, and a joke on them: they run, and arrive in time to watch. The player gives the house up on purpose and knows they are coming back for its ground.

## 2. From and to
**From:** map, START or STEP just pressed; the rest of the bar will burn before they can arrive (`late`), or has just burned. **To:** report with ALL BURNED on it, fire beside it. **Carries across:** the flame: bar, one window, roof.

## 3. Today
`r27/films/burned.avi`: run 1.0-3.4 s, push, fire at 3.7, paper 5.2, sticker 5.9.
- The yellow loop is on the map before anything burns, and round the sign during the push: it promises the end.
- The units are already standing at the fire when the camera lands. "Too late" is not seen.
- Bar and runners finish together; it reads as a tie.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-2.2 | They run. The bar burns out on the same clock; last sheet at 1.9, first unit at the corner before the site at 2.2 | Map, still; leaves at 1.9 | Runners, then the bar's end, up right of them | Bar and symbols brightest | Pages fall | Routes gone at 0.0 | Traps, cards |
| 2 | 1.9-2.7 | Down to the house | 4400 to 160 m, ease in-out | One orange window in a dark house | House darkest, window brightest | none | Blueprint gone | Street empty |
| 3 | 2.7-3.0 | Breath | Dead still | The window | same | none | none | All |
| 4 | 3.0-3.4 | Windows blow out, then the roof | Still, knock 5 px | The fire | Whole street orange in one hard step | White 2 frames, flames 1.7 house heights | none | Units off screen |
| 5 | 3.3-4.0 | The first three come round the corner and stop dead in its light, 0.2 s apart | Still | From the fire to the first one who stops | Shells orange on the fire side | Fire falls to 60 % | none | The rest stay out of the picture |
| 6 | 4.0-4.4 | We come back for this | Still | Loop, on the dark round the fire | same | Smoke | Yellow loop 0.4 s; report at 4.4 | Units |

**Burned while they are far off** (`late` false): 0.0-0.4 last sheet, then beats 2, 3, 4, 6 without anybody: 2.5 s.
**Burned by STAY:** end_taken A1-A3, then 4 and 6.
**Nobody left on the map:** beat 1 is the bar alone, 0.8 s; the street stays empty. That emptiness is the reward the rules allow.

## 5. Repeats and skips
The good ending of an ordinary raid: once or twice a campaign. 4.4 s; later raids run beat 1 in 1.6 s and beat 5 with one unit (3.4 s). A press jumps to the finished report beside the burning house. Reduce motion: that same picture.

## 6. Build list
**MUST**
1. Camera and timing: bar first, push with its last sheet, fire after a breath, units after the fire, loop last.
2. Acting: arrivals held out of the picture until the fire is up, then run in and stop. The rules let them arrive; only when we see it is ours.
3. Effects: fire in two steps, windows then roof; no low fire before.
4. Marks: `_lay_end` draws the loop on its cue, not from the first frame.
5. World: the house stands dark first, one window lit.

**NICE:** mast falls while the player reads the report; nearest trooper raises its shield against the heat.

**Reused:** `bonfire`, `RaidBoardHideout`, `rush_seconds`, `way_in`, firelight.

## 7. Open rule questions
- The site is lost though nobody found anything. Default: as the rules say; the loop means "contested, ours to retake".
- When the place is the HQ it must not burn down. Default: end_held instead, always.

## 8. Checks for a stranger
1. At 2.0 s: "Who wins the race?" The fire, by a little.
2. At 2.9 s: nobody but us is in the picture.
3. After one viewing: "They came too late."
4. The loop appears after the last unit has stopped.

## 9. Test entry
`raid_burned.json`, frames 5 to 6; mock `--turn=burned`. `raid_first.json` 46 to 47 is a second one. `late` false needs an export.
