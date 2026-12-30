# C1: room choice to fight, elite, server rack
Drawn: `c1_door_in.jpg`. Lengths: fight 0.95 s, elite 1.2 s, rack 1.2 s (ceiling 1.2).

## 1. Idea
**Fight:** I picked that window, so I go in through it, and the fight is what stands behind its back door. **Elite:** the door makes me wait for a heartbeat, and I know this one is different before I hold a card. **Rack:** the whole building notices me.

## 2. From and to
- **From:** the street, DECISION, one room selected (the rest without power, 0.20), press on Enter or CONFIRM.
- **To:** the fight as today. Eye on the enemy wheel, then the hand. C2 (enemy wheel slides in, cards deal) starts when the door is open; it is not changed.
- **Carries across:** the doorway. The lit back wall of the room is the hole in which the fight appears.

## 3. Today (film `rooms_today`, kind router)
Cut; the fight fades up in 0.25 s. In the film the place behind the wheels is bare night blue for the whole 1.5 s we stay: every fight builds its own Site close-up after it opens (`backdrop_city_wait_s` waits up to 2.0 s, then falls back to a still). Wrong as a sequence: no way in, the place comes after the fight, and the opening of an elite differs only by a collar on its wheel.

## 4. Shots
**Fight**
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks, UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | Press. The room answers in the same frame | Starts at once | The picked room: only lit thing | Room 1.35 to 1.8 for 2 frames | none | Orange ring turns lime; ROUTE, file, legend and pencil gone by 0.10 | Street stays dark |
| 2 | 0.10-0.60 | Down the street and in at the window | DECISION to the back wall, yaw turns square to it; one ease, fastest at 0.4 | The bright wall, growing | Room fills the frame, walls mid | Rain ends at the window | none | Props slide out at the sides |
| 3 | 0.60-0.80 | The back wall is a door: two leaves part | Keeps going, slows | The crack of light, then what is in it | Leaves dark, 2 px ink, fight behind at full value | none; hard edges | Both wheels already stand there | No shake |
| 4 | 0.80-0.95 | Through | Stops as the leaves leave the frame | Enemy wheel arriving (C2) | The fight's own | C2 | Hand deals (C2) | All else |

**Elite** (replaces 2 to 4)
| # | Time | What happens | Camera | Eye, led by | Light and value | Marks, UI |
|---|---|---|---|---|---|---|
| E1 | 0.10-0.45 | Same way in, a little faster | Stops dead in the room, door at 60 % of the height | The door | As above | none |
| E2 | 0.45-0.68 | **The light goes out.** The door stays shut; its crown shape stands black in a red slit | Still | The slit: only light in the frame | Frame falls to a third, red `HARM` | none |
| E3 | 0.68-0.85 | Leaves are thrown open, twice as fast; the enemy wheel stands in the door, 1.25 times its size | One knock, 6 px | The enemy wheel, alone | Red rim on it, the rest dark | Our wheel is not there yet |
| E4 | 0.85-1.20 | It settles to its place; ours lights up; the sticker lands | Still | Wheel, then sticker | Up to the fight's own by 1.2 | ELITE FIGHT sticker slaps on by its name (1.0), stays; then the hand (C2) |

**Rack** (replaces 1 and 3)
| # | Time | What happens | Camera | Eye, led by | Light | Marks, UI |
|---|---|---|---|---|---|---|
| R1 | 0.00-0.30 | Every window of the building goes on, floor by floor, upward | Starts at once, 3 degrees up | The building | Three hard steps, amber | The red TARGET ring wipes off: we are here |
| R3 | 0.80-1.05 | A shutter goes UP, not two leaves aside | Slows | The rising edge | Amber under the edge | Then as 4 |

## 5. Repeats and skips
A campaign of 24 runs: fight about 67, elite 33, rack 33 (counted: 300 random walks on tier 1 maps, 30 seeds). Same length every time. A press ends it at once and does nothing else (it must not play a card unseen). Reduce motion, headless: the fight stands there. **Loading:** the fight is built behind the shut door; if it is not ready at 0.60 the door stays shut, a still picture, up to 0.4 s more, then opens anyway.

## 6. Build list
- **MUST 1 (camera, timing).** `RoomDoor` (shared, see `group_rooms.md`): camera path in, door, hole.
- **MUST 2 (data).** The Site close-up is built once a run, ahead, and kept: no fight opens on bare blue.
- **MUST 3 (timing).** C2 waits for the open door.
- **MUST 4 (light, UI).** Elite: light out, red slit with crown, big wheel first, sticker that stays.
- **MUST 5 (acting).** Room answers in the frame of the press.
- NICE: rack windows and shutter; one low hit of sound for the elite.
- **Reused:** `StreetRouteView`, `NetrunPose.mix`, the room kit's back wall, `ELITE_CROWN` shape, elite collar, `enemy_enter`, `ELITE_WORD`.

## 7. Open rule questions
None for the rules. For the designer: the fight's place stays the target Site (locked, bible 3.14), so the door leads from a room on the street to the Site. Default: keep it; the door is the join.

## 8. Checks for a stranger
1. Stopped at 0.5 s: can they point at the room that was picked?
2. Sound off, card hand covered: which of three films is the elite?
3. "What was behind the door?" The enemy, not "it loaded".
4. No frame between press and hand is empty or plain blue.
5. After ten in a row: does it feel in the way? Must be no.

## 9. Test entry
`tools/transition_lab/rooms_today.tscn -- --kind=router|elite|server_rack` (campaign seed 1; the tool stands the run one room before). In stage 2: `rooms_lab.tscn -- --edge=C1|C1e|C1r`.
