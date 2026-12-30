# H3: WON, 15 s, once
Sheet: `H3_won.jpg` (frames of the film). **As built, 2026-12-30:** in the one `World`, at the one `GenomeCore`, the four-wedge fight, no cut.

**The room of the last fight** (`HqLastRoom`): a fight's own hall with its lock on the door (`WorldRoom.alone`, `RoomLock.hang_in`), at the place and size of every fight, and with the night behind its leaves in place of a store. The room turns ours, the door parts, and we go out through it into the night, level with the head of the Core. The fight's own lock (`RoomLock` in a `WorldRoom`) takes its place: it needs a hall that stands at `HqPose.last()` and has no store behind its door.

## 1. Idea
What we did to one house twenty times now happens to the helix, and then to the city. At the end the player sees the whole city in our light, who did it, and who is not here any more: where a face is gone, the lit city shines through the frame.

## 2. From and to
- **From:** the boss fight, their HP 0, the last hit has landed. The campaign is saved as won **before** the first frame.
- **To:** the city from far and low (the title's height), all ours; the crew in a row; OVERTHROWN; one verb, THEIR FILE. It stays as long as the player likes.
- **Carries across:** the winner's photo; then the Core.

## 3. Today
Filmed (`--demo-campaign-end=won`): about 4 s of a grid with one pink sign, then the file opens. The city is only there for the photo in the file. DISPATCH says one line. Nothing happens to anybody.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.85 | The last wedge is ours. The winner's photo comes out of the ring's hub; papers, cards and hand run down as bits | one knock 8 px | hub, photo | ring as it is | bits, downwards | none | ring |
| 2 | 0.85-1.40 | The ring was a lock: it breaks along the door's middle, the two leaves run apart with their halves. Outside is the night and the top of the helix, level with us | none; `HqPose.crown()` stands there from the first frame | the gap | the helix burns | none | none | photo |
| 3 | 1.70-3.60 | Each length that still burns drains from the top down, 0.3 s each; then the gate, and the light of the whole street is drawn back into the foot | **down with the dark**, 600 m, into the street of H1 | down the helix | green to nothing | none | none | photo |
| 4 | 3.60-4.30 | **Nothing** | still | the grey helix | the darkest picture of the game | none | none | all |
| 5 | 4.30-6.30 | The gate lights up warm, then our light climbs both strands at once, each length in another colour of our streets; it runs down the street to us. The bridges last, and with them the beam is ours | still | up the helix | dark to the brightest | torn bright front | none | photo |
| 6 | 6.30-7.60 | Photo slaps on the wall by the gate, TAKEN under its name | knock 5 px each | photo, word | holds | none | TAKEN, yellow | lights |
| 7 | 7.60-9.60 | Back and up the way we came in | H1's path reversed, `travel` | Core, held in the picture | their dark comes in from both sides | none | word peels first | Core |
| 8 | 9.80-12.20 | One front of light from the Core, street by street, round our own ground and out to the shore | still; drift under 2 % | outward with the front | theirs black to ours | front, hard torn edge (E2's) | none | Core |
| 9 | 12.40-14.20 | Everybody who was ever with us, in the order they came, 0.12 s apart at most. Alive: whole. Lost: a frame without a middle. The winner last, a third larger | still | along the row, into the holes | the city through the frames | none | names | city |
| 10 | 14.40-14.80 | OVERTHROWN slaps on | knock 4 px | word | word lightest | none | yellow sticker | all |
| 11 | 15.30-15.50 | THEIR FILE | still | verb | holds | traffic, smoke, water live on | verb | all |

Rhythm: blow, fall, out, **nothing**, up, stay, far, everywhere, us, word.
Sound: silence from 3.3 until the gate at 4.3.
Not shown: numbers, Heat, sites, days. No voice over it; DISPATCH's line waits until 15.3.

## 5. Repeats and skips
Once per campaign won. 15 s because it is the only payment for hours; the longest beats are 4 and 8. **A press goes to the end picture and does nothing else**; the verb takes presses only 0.3 s after it stands. Nothing leaves by itself. Reduce motion, headless: end picture at once.
**Panels:** they open; it stands and goes on.
**Crew:** up to 10 in one row; more: two rows, none left out.
**Game closed in the middle:** on loading, the end picture.

## 6. Build list
**LIGHT AND WORLD**
- MUST 1. `GenomeCore.set_ours(strands, bridges)`; `World.set_street_power(metres)`: how far round the Core the street has light.
- MUST 2. One front over all districts that are not ours, from the Core (`set_wide_front`).

**CAMERA AND TIMING**
- MUST 3. H1's path backwards, then on to the far pose, with the Core held. The far pose goes into `poses.md`; H6, H7 and the title use it.

**ACTING**
- MUST 4. The row: photos of D3 / D4's class; a lost one is drawn without its middle.

**DATA**
- MUST 5. Who was ever in the crew, in order, alive or not; who won.


## 7. Open rule questions
1. OVERTHROWN: the title's OVERTHROW is the button that began it. *Default: this word; the designer may have a better one.*
2. May the city be wholly ours, although we hold only some sites? *Default: yes. The corporation is gone, nobody holds the rest.*

## 8. Checks for a stranger
1. At 4.0 s: who holds that Core? Nobody.
2. At 6.0 s: and now? We do.
3. At 10.5 s: what is spreading?
4. At rest: who did it? Who did not live to see it?

## 9. Test entry
`--edge=H3` (six in the crew, two lost, two powers out before), `--edge=H3_last` (the winner is the last alive).
