# A1 Launch to title: THE CITY COMES ON
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

Sheet: `A1_launch.jpg`. City poses are stand-ins until `poses.md`; the title's is yaw 135, tilt 9, lens 50, 2600 m wide at our HQ.

## 1. Idea
The city wakes in front of us, out of its own haze, and our sign is the last light to strike. The player understands: that is the place, this is us, and (if a campaign is saved) that one pink light down there is ours.

## 2. From and to
- **From:** the program starts; nothing on the screen.
- **To:** title page, BREACH has the focus (OVERTHROW without a saved campaign), eye on BREACH.
- **Carries across:** the dark violet of the haze. The window opens in it, so there is no first cut.

## 3. Today
Film of today (6 fps): one brown frame, then sign, stickers and panels all at once behind a wipe; the city was still missing after 3 s, so the page stands on an empty brown ground. In another film it came in about 2 s late. Nothing leads the eye, and the sign, the best thing we have, is simply there.

## 4. Shots (2.4 s; first launch ever 8 s)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.3 | Haze, nothing else | title pose, still | middle | one dark violet, luma about 25 | none | a terminal caret at the sign's place | all |
| 2 | 0.3-1.1 | Haze sinks in three steps: towers, windows, streets | drift, under 2 % | down the avenue to our block | windows first, walls after; our block's pink last | haze steps, cut edges | none | sign unlit |
| 3 | 1.1-1.5 | The sign strikes: CELL, a gap, then REBEL_ | still | the sign | brightest thing on the screen; pink spill on near roofs | two flickers, no flash | none | city |
| 4 | 1.5-2.1 | 1, 2, 3: the verbs slap on, 0.2 apart | still | down the list, back to BREACH | sign settles to 80 % | none | three stickers; pencil numbers write with them | city |
| 5 | 2.1-2.4 | Chips, MORE, profile and ticker type on together | still | BREACH, by its focus ring | calm | none | panels | all else |

**First launch ever:** beat 2 lasts 5.6 s more. The camera drifts along the avenue; traffic passes, one tower's sign goes out and on again. No pink light: nothing here is ours yet.

## 5. Repeats and skips
Once per session. A press from the first frame on shows the finished page; on a verb it also works (house rule). Reduce motion and headless: the finished page. If the city is not built in time, beats 3 to 5 run on time over the haze and the haze sinks when it is ready: **the menu never waits for the picture.**

## 6. Build list
- **Camera, timing:** MUST 1: the five cues in `ui_motion.tres`, driven by the title. NICE: the long first launch.
- **Light, world:** MUST 2: engine window and boot picture in the haze's colour, no logo, no grey. MUST 3: the title's city is the browser city at the title pose, kept once built (`group_doors.md`, 3).
- **UI:** MUST 4: sign strike in two parts (`NeonSign` already drops to CELL when idle; the strike is that, backwards). MUST 5: sticker slaps one by one (the slap exists).
- Reused: `NeonSign`, `VerbSticker`, type-on, ticker, `BlurredCityBackdrop` until the browser city is joined.

## 7. Open questions
1. "First launch ever" = no profile file yet. No new saved flag. **Default yes.**
2. Words on the long version belong to A3 ("first night"). **Default: none here.**

## 8. Checks
1. No frame is plain grey, brown or black.
2. Stopped at 1.0 s: a city, no menu. At 1.5 s: the name of the game. At 2.1 s: what to press.
3. With a saved campaign, asked "what is yours here?": the pink light.
4. A press at 0.5 s: finished page on the next frame.

## 9. Test entry
`doors_lab.tscn -- --edge=A1` (campaign saved), `--edge=A1 --empty` (first launch ever).
