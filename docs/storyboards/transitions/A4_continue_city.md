# A4 Continue to the city: DOWN TO OUR LIGHT
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

Sheet: `A4_continue_city.jpg`. The mould for every way in; A5, P2 and P3 are cut from it.

## 1. Idea
We fall out of the far view towards the one light that is ours, lose the city in the haze, and come out above our own streets. The player feels "back at it" and knows before any panel is there: this is my place.

## 2. From and to
- **From:** title, BREACH focused; our HQ's block glows pink far down.
- **To:** city view on the slant (135, 40), everything can be pressed, eye on the HQ and from there to what is new or due.
- **Carries across:** the block. It never goes out, not even in full haze.

## 3. Today
The title freezes, one plain grey frame of the empty engine, then the HQ page over violet fog with loose site coins; the camera jumps, the city appears piece by piece under finished panels (about 0.5 s of film; much longer in real time on the filming machine). `LOADING` exists but `load_slot` never shows it.

## 4. Shots (1.4 s and the load)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | BREACH is pressed flat; everything but the city leaves to the left | already falling, by a hair | BREACH, then right, to the light | sign out first | none | panels off in 0.1 | city |
| 2 | 0.10-0.50 | The city comes up at us, haze rises out of its streets | title pose to half way (tilt 9 to 27, lens 50 to 0, `fall`) | the block; all lines run to it | windows drown, block stays | haze closes in three steps | none | traffic |
| 3 | load | Haze, and one pink block. Nothing moves | none | the block | haze luma about 45, block 190 | none | after 1.2 s: `> campaign 1` in terminal type under it | everything |
| 4 | 0.00-0.60 | The haze sinks away downwards; roofs, then walls, then streets | from 32 degrees and 1.25 times wide to the city pose (`land`) | the block, now with its house round it | our ground lit first | haze opens in three steps | the block becomes the HQ, same pixels | panels |
| 5 | 0.60-0.90 | Heat line first, crew's photos, JACK IN last | still | Heat, crew, then what is due | city settles | none | in reading order, 0.08 apart | city |

## 5. Repeats and skips
Every session, about 1 to 3 times. A press in beats 1 to 3: the finished city as soon as it is loaded. In 4 and 5: ends it, and acts if it is on a button. JACK IN can be pressed from the first frame of beat 5. Reduce motion: the short fade. Headless: at once.

## 6. Build list
- **Camera:** MUST 1: one path in two halves, equal speed at the join (`fall`, `land`).
- **Effects:** MUST 2: the haze cover (three steps, cut edges, out of the streets).
- **Light, world:** MUST 3: our block as a `place` carry, on both sides from the same city point. MUST 4: `arrival_ready` on the city page, true only when the city is drawn. No half-built city is ever seen.
- **Data:** MUST 5: `RunManager.warm` for the city scene while the title is open. The save is read **before** beat 1; if it cannot be read, the title says so and nothing moves.
- NICE: panels in reading order.

## 7. Open questions
1. A raid or an order is due at this moment: the city shows it after beat 5, as it does after a run (E2, F1). **Default yes; not part of this edge.**
2. Slots page LOAD: the same move, starting from the case file. **Default yes, same code.**

## 8. Checks
1. No frame shows grey, bare fog with coins, or a city with holes.
2. Finger on the pink light at 0.0: it never has to leave it by more than a hand's width.
3. Stopped at the full haze: "we are going down".
4. Second time: a press at once, and JACK IN works without waiting.

## 9. Test entry
`doors_lab.tscn -- --edge=A4`: slot `gut_doors`, seed 7, new campaign, no run.
