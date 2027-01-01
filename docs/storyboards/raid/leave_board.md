# LEAVING THE BOARD
Panels: `leave_board.jpg`. The shot into the city view is boarded by others; it starts from beat 3.

## 1. Idea
The game is taken off the table and only what is true stays: a city, what we built in it, and one mark. The player lets go of the raid.

## 2. From and to
**From:** map, after the last choice; or the door shot, when the raid left nothing to choose. **To:** map at 4400 m, no panels, no blueprint, camera still. Nothing can be pressed; the city view takes over on the next frame. **Carries across:** the site's red cross or yellow loop, at the same pixel.

## 3. Today
Nothing: NEXT, and the board is replaced. The lab has no scene after it.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 0 | -0.75-0.0 | Only from the door: back to the map | 160 (240) to 4400 m | The mark, shrinking | Map light returns | none | Report leaves downward | City |
| 1 | 0.0-0.35 | Panels go the way they came: bar up, cards right, crew left, order down | Still | To the mark, the one bright thing that does not move | Panels out | none | NEXT or KEEP NONE has peeled | Map |
| 2 | 0.3-0.7 | The cyan streets go dark from the edge towards the site | Still | Inward, to the mark | Windows and neon rise from map light to full night | none | Blueprint, roadblocks of the plan, crew signs out | City |
| 3 | 0.7-0.9 | City, works, mark | Still | The mark | City's own light | none | One mark; nothing else | All |

**Handed over:** camera width, centre and angle; the pixel and kind of the mark; the list of works; the site's new owner.

## 5. Repeats and skips
Every raid, about four times a campaign: 0.9 s, 1.65 s from the door. It must not grow. A press jumps into the city view, not to beat 3. Reduce motion: cut to beat 3, one frame.
Not played when the HQ fell: end_hq 6b hands over to the campaign's end.

## 6. Build list
**MUST**
1. Data: a hand-over record (as listed) that the city view reads.
2. Light: the blueprint's strength by distance from the site, as one front (the reach foam and fire already use).
3. UI: `_make_way` for all panels, the bar too, without coming back.

**NICE:** the wax mark is still there in the city view until the player's next move.

**Reused:** `_make_way`, `heeds`, the pencil marks.

## 7. Open rule questions
- Do unused roadblocks stay for the next raid? The rules keep those on ground we still hold. Default: they dim with the plan; the next raid shows them again.
- When does the city's ownership change colour: here or in the city view? Default: in the city view; two changes at once would hide each other.
- The raid's map looks straight down, the city view from the side. Default: the turn belongs to the hand-over shot, not to this one.

## 8. Checks for a stranger
1. At 0.8 s: "What is left of the raid?" They point at the mark (and at what they built).
2. No cyan, no panel, no unit in the last frame.
3. The mark does not move by a pixel into the first frame of the city view.

## 9. Test entry
`raid_stay.json`, frame 8 (from the map); `raid_found.json`, frame 6 without its `keep` (from the door). Frame 8 of `raid_burned.json` for the yellow loop.
