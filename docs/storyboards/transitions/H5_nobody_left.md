# H5 NOBODY LEFT, and WE STOP
Drawn: `H5_nobody_left.jpg`, top NOBODY LEFT, below WE STOP. 6.0 s and 5.0 s, once a campaign each at most.

## 1. Idea
**NOBODY LEFT:** the last face falls, and we see that every frame is empty. The corp has not beaten the wall; there is nobody behind it.
**WE STOP:** our own hand on the switch. Nobody dies; our faces stay until the last light, are turned down, and we put it out.

## 2. From and to
| | NOBODY LEFT | WE STOP |
|---|---|---|
| From | D3, end of shot 4 | city view, pause menu, BURN IT held |
| To | first frame of the lock, H4 (city, our ground dark) | the case file, H6 (paper from below) |
| Carries across | the row of photos | our ground |

## 3. Today
- Last runner lost: D3's page, then the city as always. In Godot the campaign goes on: an emergency recruit costs 0.
- Abandoned: menu closes, the scene is loaded again, a still picture of the city, then the file. No picture says that we did it ourselves.
- The lock is good and starts by itself (`--demo-campaign-end=lost`). Not touched.

## 4. Shots
**NOBODY LEFT**
| # | Time | What happens | Camera | Eye | Light | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | D3's last bits go out on the road. No Heat line, no verb | street, still | hole in the photo | darkest | last bits | DOWN | all |
| 2 | 0.6-1.6 | The others lost come in from both sides, one every 0.15 s, into one row: all empty, all named | still | along the row | photos only | none | names | street |
| 3 | 1.6-2.4 | Nothing. The one long hold | still | row | | rain | | all |
| 4 | 2.4-4.0 | The dive's own way up, slow: street sinks, city stands below. The row stays | up to the city pose, 1.6 s, `travel` | row to our ground | our ground still lit | none | | row |
| 5 | 4.0-5.4 | Our ground goes dark block by block, outside in; the HQ last | still | runs inwards to the HQ | lit to black | none | | theirs unchanged |
| 6 | 5.4-6.0 | HQ window out; 0.3 s black ground; the photos drop off the lower edge | still | HQ | darkest city | none | | all; H4 begins |

**WE STOP** (new since 31 Dec: the living used to walk out before the lights went, and what was left was a dark map; no file comes, another campaign follows at once)
| # | Time | What happens | Camera | Eye | Light | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 7 | 0.0-0.4 | Menu snaps shut, city as it was | city pose, still | HQ | our ground lit | none | verb and marks go | city |
| 8 | 0.1-0.9 | The living rise out of the city's hand from where they lie (from a street: from below), whole, in colour, one after another, and stay | still | along the row | | none | names | ground |
| 9 | 1.1-3.0 | Our ground goes dark as in 5, slower | still | inwards to the HQ | lit to black | none | | rest |
| 10 | 3.0-5.1 | Only the HQ window burns. By its light the photos are turned face down one after another; then it goes out; then they are taken off | still | row, then HQ | darkest | none | | all |

Whole and in colour = alive, as in D4 OUT. No red, no bits, no lock: nobody beat us. The file keeps its own words.

## 5. Repeats and skips
Once. A press goes to the first frame of H4 or H6, not past them. Reduce motion, headless: straight there, as today. NOBODY LEFT is 6 s because one hold (3) is its whole point; WE STOP stays under it because the player already knows.
More than eight lost: the last seven and the new one.
A panel opened meanwhile: the edge ends on the first frame of H4 or H6, which waits there until the panel is closed.

## 6. Build list
- **MUST 1 (data):** who was lost in this campaign, in order; from the roster (`alive == false`), no new save field.
- **MUST 2 (light):** our ground out, by distance from the HQ, one value 0 to 1. Same mesh colours as the city view; built on the browser city only.
- **MUST 3 (acting):** row of photos, from the class of D3 and D4.
- **MUST 4 (camera):** street up to city by the shared path. If E1 has its own way up by then, use that one.
- **MUST 5 (words):** the lock's notice must not say the home server fell when it did not. A reason is passed in; the default text stays.
- NICE: one of the empty frames slips a little in shot 3.

Until the city view stands: built and filmed in the lab on `fixtures/city.json`; the game keeps today's way.

## 7. Open rule questions
1. **Does losing the last runner end the campaign?** Flow map: yes, by the browser. Godot: no (free recruit). Default: played only when the rules end the campaign; else D3 as usual, and the city view shows an empty hand.
2. Is it "lost" for the case file? Default: lost.
3. Abandoned from inside a run: not possible today. Default: stays so.

## 8. Checks
1. Stopped at 2.0 s: how many of us are left? (none)
2. At 5.0 s: whose lights are going out? (ours)
3. WE STOP at 2.0 s: are these people dead? (no)
4. After WE STOP: who ended it? (we did)

## 9. Test entry
`--edge=H5_last`: demo campaign, four lost, the fifth in the fight of `--edge=D3`. `--edge=H5_stop`: demo campaign, three alive, four sites ours, pause menu open.
