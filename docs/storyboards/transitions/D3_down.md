# D3 DOWN: a fight is lost, and somebody with it
Drawn: `D3_down.jpg`. Length 3.6 s as built, plus the player's own wait. Text of 2026-12-30, evening: one ring, crossed photo (the drawing still shows two wheels and an empty photo).

## 1. Idea
The moment belongs to the person, not to the score. The photo comes out of the dead ring, and in front of the place that did it the face goes dim and is crossed out. At the end: *HEX is gone, the place is still theirs.*

## 2. From and to
- **From:** fight, HP 0, the replay has landed the last hit. One ring in the middle, on the room's door (`fight_start_won_lost.md`, Lost).
- **To:** the street, camera pose DECISION on the room of the fight, all its lights out. In the middle the photo as the city has it: dim, a red cross, the name by hand, DOWN. Above it the city's Heat line, on the city's place. One verb: TO THE CITY. The eye rests on the cross.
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
| 1 | 0.0-0.5 | Last hit; what is still ours drains from the top and is theirs; the ring stands. This is the fight's L1 | still, one knock 6 px | the ring's hub | room goes dark, to a third of its rest | drain (exists) | HP 0 | hand |
| 2 | 0.5-1.1 | The photo comes up out of the ring's hub, 0.3 s: it is in the middle already and only grows. DOWN slaps on under the name at 0.85 | still | hub, photo, word | photo is the lightest thing | none | DOWN, red | everything |
| - | wait | The player reads the last turn. Verb: CONTINUE, small, paper colour | still | photo | | | | all |
| 3 | 1.1-1.5 | Press. Ring, collar and hand fall as bits; behind them the same place goes on: out of this room's window the street. Photo and word stay | the room's way out, no cut; to DECISION | photo, unmoved | room's power goes in 2 frames; street 45 % | bits, downwards | | traffic |
| 4 | 1.5-2.1 | The face goes dim; one red stroke, then the other | drift under 2 % | the cross | the red is the brightest | none | word stays | street |
| 5 | 2.5-3.3 | The lamps go out. The corp's name on the street comes back on, and its reflection on the wet road | still | cross, then sign | darkest frame of the game | none | none | all |
| 6 | 3.3-3.9 | Heat line comes in with what this added; verb slaps on at 3.7 | still | line, verb | | none | Heat, verb | photo |

Rhythm: blow, breath, word, (you), fall, two strokes, dark, number.
Between word and strokes, and between strokes and Heat, at least 0.15 s nothing starts.

**Not in a fight** (caught by the front, an event, giving up): starts at shot 3, no wait. The room's page falls as bits instead of the ring. 2.5 s as built.

## 5. Repeats and skips
About 3 to 5 times a campaign, never routine: no shorter version. A press in 1 or 2 shows the word at once; a press in 3 to 6 shows the end state and does nothing else. The next press goes. Reduce motion and headless: end state, no bits, no knock. Cycles and Schematics: on hover over the photo.
A panel (pause, HQ, crew) opened meanwhile: end state at once, then the panel. So DOWN is seen before the crew panel says it.

## 6. Build list
- **MUST 1 (camera):** the street view of this run stands ready behind the fight and is not thrown away. Same view, same pose as the start of E1.
- **MUST 2 (acting):** photo out of the hub; it becomes the carry `person` of the shared layer.
- **MUST 3 (acting):** the cross, drawn in front of us: `CityHandPhoto.written`.
- **MUST 4 (light):** power of one room off, street to 45 %, sign back on. The street's power cut on hover exists.
- **MUST 5 (UI):** end state without the report page; Heat line in the city view's place and size.
- Reused: drain, sticker slap, `combat_enter` backwards.

## 7. Settled (2026-12-30)
1. The word is DOWN, in red, on a photo crossed out in red.
2. The wait after the last hit stays.

## 8. Checks
1. Stopped at 1.0 s: who was lost? (a face, a name)
2. Stopped at 2.0 s, sound off: is this person coming back? (no)
3. Stopped at 3.9 s: whose building is it? (still theirs)
4. Flick between 1.1 s and 1.5 s: the photo does not move.
5. Small and grey beside D4 WON and D4 OUT: the darkest of the three.

## 9. Test entry
`--edge=D3`: demo run, first fight, own HP 1, forecast lethal, SEND IT on frame 25 (`DemoSetup.one_hit_from_end`). `--edge=D3_map`: same run, no fight, `_die`.

## 10. In the World (2026-12-30, night; this version counts where it differs)
One camera, one city, no cut (`../WORLD.md`). Row `down_room` in `content/config/run_end_look.tres`, place `EndWorld`; `--edge=R3`, `R3_map`; in the game `runend_game.tscn -- --edge=LOST`. TO THE CITY: the city that is the campaign's map takes camera, photo and Heat line from there (`city_campaign.md`).
| Time | What happens | Camera |
|---|---|---|
| 0.0-1.1 | Shots 1 and 2 as above, on the ring before the shut door of the fight's room | still, in the room |
| 1.1-2.1 | Ring and page fall as bits; the same room is behind them. Our light in it goes out (1.2-1.6); the face goes dim and is crossed out (1.5-2.1) | still, in the room |
| 2.2-3.2 | Straight back out of the window, then to the front of that house. The door gets small in its dark window. The photo does not move | the room's `out_path` |
| 2.4-2.8 | The lamps of **this** house go out: windows, shop, wall, its light on the road. The city's night stays lit | |
| 3.2-3.7 | The corporation's name on that house comes on, two tries, then it holds; its light falls down the dark front in hard steps | still |
| 3.8-4.2 | Heat line, then the verb | still |
| press | Verb and word fall off; the city view has photo and Heat line from this frame on, where they hang (`RunEndStage.hand_over`). The camera rises from where it stands to the campaign's city, our ground lit, the coin at home; the photo comes down into the hand, crossed | E1 (`AnswerView.come_from(world.shown())`), then E2 |

Outside a room (given up on the street) the camera is there already: row `down_street`.

**As one flight, on the real pieces:** `runend_flight.tscn -- --fight=lost`: the last SEND IT of a recorded fight on the ring on the door, this page, E1, E2. The room starts at the light the fight left it (`WorldRoom.light`), and the dimming a fight has over the street's picture lifts on the way out (`EndWorld.lift`). In the game the city view does not stand on the World yet: there `RunWorld.up` flies and the HQ page follows it.
