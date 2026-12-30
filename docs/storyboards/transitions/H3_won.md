# H3: WON, 15 s, once
Sheet: `H3_won.jpg`.

## 1. Idea
What we did to one house twenty times now happens to the tower, and then to the city. At the end the player sees the whole city in our light, who did it, and who is not here any more: where a face is gone, the lit city shines through the frame.

## 2. From and to
- **From:** the boss fight, their HP 0, the last hit has landed. The campaign is saved as won **before** the first frame.
- **To:** the city from far and low (the title's height), all ours; the crew in a row; OVERTHROWN; one verb, THEIR FILE. It stays as long as the player likes.
- **Carries across:** the winner's photo; then the tower.

## 3. Today
Filmed (`--demo-campaign-end=won`): about 4 s of a grid with one pink sign, then the file opens. The city is only there for the photo in the file. DISPATCH says one line. Nothing happens to anybody.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.70 | Last hit; their wheel stops dead. Winner's photo comes out of our hub (as D3) | one knock 8 px | their wheel | their half to 40 % | none | HP 0 | hand |
| 2 | 0.70-1.50 | Both wheels and the cards run down as bits. Behind them the street and the tower, as in H1 | cut hidden by the bits; H1's pose 3 | bits, then tower | street dark, boards red | bits, downwards | none | photo |
| 3 | 1.70-3.30 | Boards still on go out from the top, 0.3 s apart, windows with them; the gate last. With it every red lamp in the city | still | down the wall | red to black | none | none | photo |
| 4 | 3.30-4.30 | **Nothing** | still | the black shape | the darkest picture of the game | rain | none | all |
| 5 | 4.30-6.30 | Gate lights up warm, then storey by storey; each board and band in another of our colours; it runs down the wet street to us. Roof edge lime last | creep 2 % | up the wall | dark to the brightest | hard light on road and walls | none | photo |
| 6 | 6.30-7.10 | Photo slaps on the wall by the gate, TAKEN under its name | knock 5 px each | photo, word | holds | none | TAKEN, yellow | lights |
| 7 | 7.10-9.10 | Back and up the way we came in | H1's path reversed, `travel` | tower, held in the picture | their dark comes in from both sides | none | word peels first | tower |
| 8 | 9.30-11.70 | One front of light from the tower, street by street, round our own ground and out to the shore | still; drift under 2 % | outward with the front | theirs black to ours | front, hard torn edge (E2's) | none | tower |
| 9 | 11.90-13.70 | Everybody who was ever with us, in the order they came, 0.12 s apart at most. Alive: whole. Lost: a frame without a middle. The winner last, a third larger | still | along the row, into the holes | the city through the frames | none | names | city |
| 10 | 13.90-14.30 | OVERTHROWN slaps on | knock 4 px | word | word lightest | none | yellow sticker | all |
| 11 | 14.80-15.00 | THEIR FILE | still | verb | holds | traffic, smoke, water live on | verb | all |

Rhythm: blow, fall, out, **nothing**, up, stay, far, everywhere, us, word.
Sound: silence from 3.3 until the gate at 4.3.
Not shown: numbers, Heat, sites, days. No voice over it; DISPATCH's line waits until 14.8.

## 5. Repeats and skips
Once per campaign won. 15 s because it is the only payment for hours; the longest beats are 4 and 8. **A press goes to the end picture and does nothing else**; the verb takes presses only 0.3 s after it stands. Nothing leaves by itself. Reduce motion, headless: end picture at once.
**Panels:** they open; it stands and goes on.
**Crew:** up to 10 in one row; more: two rows, none left out.
**Game closed in the middle:** on loading, the end picture.

## 6. Build list
**LIGHT AND WORLD**
- MUST 1. Tower with two heights: how far down their light is out, how far up ours has come (tried in the stills; two numbers in one shader).
- MUST 2. The front over the whole city from the tower (E2's front, with one centre).

**CAMERA AND TIMING**
- MUST 3. H1's path backwards, then on to the far pose, with the tower held. The far pose goes into `poses.md`; H6, H7 and the title use it.

**ACTING**
- MUST 4. The row: photos of D3 / D4's class; a lost one is drawn without its middle.

**DATA**
- MUST 5. Who was ever in the crew, in order, alive or not; who won.

NICE: rain stops in shot 8.

## 7. Open rule questions
1. OVERTHROWN: the title's OVERTHROW is the button that began it. *Default: this word; the designer may have a better one.*
2. May the city be wholly ours, although we hold only some sites? *Default: yes. The corporation is gone, nobody holds the rest.*

## 8. Checks for a stranger
1. At 4.0 s: who holds that tower? Nobody.
2. At 6.0 s: and now? We do.
3. At 10.5 s: what is spreading?
4. At rest: who did it? Who did not live to see it?

## 9. Test entry
`--edge=H3` (six in the crew, two lost, two boards out before), `--edge=H3_last` (the winner is the last alive).
