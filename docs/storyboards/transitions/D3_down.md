# D3 DOWN: a fight is lost, and somebody with it
Drawn: `D3_down.jpg`. Length 3.9 s, plus the player's own wait.

## 1. Idea
The moment belongs to the person, not to the score. The photo comes out of the dead wheel, and in front of the place that did it the face falls into 0s and 1s. At the end: *HEX is gone, the place is still theirs.*

## 2. From and to
- **From:** fight, HP 0, the replay has landed the last hit. Our wheel left, theirs right.
- **To:** the street, camera pose DECISION on the room of the fight, all its lights out. In the middle an empty photo: name, DOWN, no face. Above it the Heat line. One verb: TO THE CITY. The eye rests on the hole.
- **Carries across:** the photo. It does not move by a pixel while fight becomes street.

## 3. Today
Films: `--demo-combat --demo-end=lose`, `--demo-end=died` (6 fps).
- The person is not in the fight at all: a wheel goes grey, a small FLATLINED sits on it.
- The verb is JACK OUT, in the largest letters on the screen, for somebody who cannot.
- Then a cut to a map of the city and a page with five numbers, four of them 0, the photo 13 % of the picture wide. It is the page of a won run in red.
- The city behind it arrives about 3 s late.

## 4. Shots
| # | Time | What happens | Camera | Eye | Light | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.5 | Last hit; our wheel stops dead, colour drains out of it from the top | still, one knock 6 px | our hub | our half to 40 %, theirs stays | drain (exists) | HP 0 | hand, their wheel |
| 2 | 0.5-1.1 | The photo comes up out of the hub to the middle, 0.3 s. DOWN slaps on under the name at 0.85 | still | hub, photo, word | photo is the lightest thing | none | DOWN, red | everything |
| - | wait | The player reads the last turn. Verb: CONTINUE, small, paper colour | still | photo | | | | all |
| 3 | 1.1-1.5 | Press. Wheels and cards fall as bits and are gone; the street stands behind. Photo and word stay | cut hidden by the bits; DECISION | photo, unmoved | room's power goes in 2 frames; street 45 % | bits, downwards | | traffic |
| 4 | 1.5-2.5 | The face breaks: white edge 0.08 s, then from the top it runs out of the frame as bits in its own colours | drift under 2 % | down with the bits | bits brightest, die on the road | bits (exist) | word stays | street |
| 5 | 2.5-3.3 | The last bits go out on the wet road. The corp's sign on the building comes back on | still | hole in the photo, then sign | darkest frame of the game | none | none | all |
| 6 | 3.3-3.9 | Heat line comes in with what this added; verb slaps on at 3.7 | still | line, verb | | none | Heat, verb | photo |

Rhythm: blow, breath, word, (you), fall, dark, number.
Between word and bits, and between bits and Heat, at least 0.15 s nothing starts.

**Not in a fight** (caught by the front, an event, giving up while the rule is death): starts at shot 3, no wait. The room's page falls as bits instead of the wheels. 2.8 s.

## 5. Repeats and skips
About 3 to 5 times a campaign, never routine: no shorter version. A press in 1 or 2 shows the word at once; a press in 3 to 6 shows the end state and does nothing else. The next press goes. Reduce motion and headless: end state, no bits, no knock. Cycles and Schematics: on hover over the photo.
A panel (pause, HQ, crew) opened meanwhile: end state at once, then the panel. So DOWN is seen before the crew panel says it.

## 6. Build list
- **MUST 1 (camera):** the street view of this run stands ready behind the fight and is not thrown away. Same view, same pose as the start of E1.
- **MUST 2 (acting):** photo out of the hub; it becomes the carry `person` of the shared layer.
- **MUST 3 (effects):** face to bits: `RaidBoardBits` and `BinaryBits` exist; new is the eaten edge of the print.
- **MUST 4 (light):** power of one room off, street to 45 %, sign back on. The street's power cut on hover exists.
- **MUST 5 (UI):** end state without the report page; Heat line in the city view's place and size.
- NICE: the enemy's wheel turns one more tick in shot 1.
- Reused: drain, sticker slap, `combat_enter` backwards.

## 7. Open rule questions
1. The word. Brief: DOWN. In the raid DOWN is a site that can be repaired; here nobody comes back. Default: DOWN in red on a photo without a face; the hole says the rest.
2. Keep the wait after the last hit? Default yes: a player wants to see what killed them.

## 8. Checks
1. Stopped at 1.0 s: who was lost? (a face, a name)
2. Stopped at 2.0 s, sound off: is this person coming back? (no)
3. Stopped at 3.9 s: whose building is it? (still theirs)
4. Flick between 1.1 s and 1.5 s: the photo does not move.
5. Small and grey beside D4 WON and D4 OUT: the darkest of the three.

## 9. Test entry
`--edge=D3`: demo run, first fight, own HP 1, forecast lethal, SEND IT on frame 25 (`DemoSetup.one_hit_from_end`). `--edge=D3_map`: same run, no fight, `_die`.
