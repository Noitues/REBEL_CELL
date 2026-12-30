# C1: room choice to fight, elite, server rack
> **Superseded in part** (2026-12-30, evening): no door opens or shuts onto another picture. See "One room, no cut" in `group_rooms.md`.

Drawn: `c1_door_in.jpg`. Lengths: fight 0.95 s, elite 1.2 s, rack 1.2 s (ceiling 1.2).

## 1. Idea
**Fight:** I picked that window, so I go in through it, and the fight is what stands behind its back door. **Elite:** the door makes me wait one heartbeat: this one is different. **Rack:** the whole building notices me (some racks stand in mid-run; only the last one is the TARGET).

## 2. From and to
- **From:** the street, DECISION, one room selected (the rest without power, 0.20), press on Enter or CONFIRM.
- **To:** the fight as today. Eye on the enemy wheel, then the hand. C2 (wheel slides in, cards deal) starts when the door is open.
- **Carries across:** the doorway. The lit back wall of the room is the hole in which the fight appears.

## 3. Today (film `rooms_today`, kind router)
The fight fades up in 0.25 s. In the film the place behind the wheels stays bare night blue for the 1.5 s we look: every fight builds its Site close-up after it opens; how long on a player's machine is not measured (`backdrop_city_wait_s`: up to 2.0 s, then a still). Wrong: no way in, the place comes after the fight, an elite differs only by the collar on its wheel.

## 4. Shots
**Fight**
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks, UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | Press. The room answers in the same frame | Starts at once | The picked room: only lit thing | Room 1.35 to 1.8 for 2 frames | none | Orange ring turns lime; ROUTE, file, legend and pencil gone by 0.10 | Street stays dark |
| 2 | 0.10-0.60 | Down the street and in at the window | DECISION to the back wall, yaw turns square to it; one ease, fastest at 0.4 | The bright wall, growing | Room fills the frame, walls mid | Rain ends at the window | none | Props slide out at the sides |
| 3 | 0.60-0.80 | The back wall is a door: two leaves part | Keeps going, slows | The crack of light, then what is in it | Leaves dark, 2 px ink, fight behind at full value | none | Both wheels already stand there | No shake |
| 4 | 0.80-0.95 | Through | Stops as the leaves leave the frame | Enemy wheel arriving (C2) | The fight's own | C2 | Hand deals (C2) | All else |

**Elite** (replaces 2 to 4)
| # | Time | What happens | Camera | Eye, led by | Light and value | Marks, UI |
|---|---|---|---|---|---|---|
| E1 | 0.10-0.45 | Same way in, a little faster | Stops dead in the room, door at 60 % of the height | The door | As above | none |
| E2 | 0.45-0.68 | **The light goes out.** The door stays shut; its crown shape stands black in a red slit | Still | The slit: only light in the frame | Frame falls to a third, red `HARM` | none |
| E3 | 0.68-0.85 | Leaves are thrown open, twice as fast; the enemy wheel stands in the door, 1.25 times its size | One knock, 6 px | The enemy wheel, alone | Red rim on it, the rest dark | Our wheel is not there yet |
| E4 | 0.85-1.20 | It settles; ours lights up; the sticker lands | Still | Wheel, then sticker | Up to the fight's own by 1.2 | ELITE FIGHT sticker slaps on by its name (1.0), stays; then the hand (C2) |

**Rack** (replaces 1 and 3)
| # | Time | What happens | Camera | Eye, led by | Light | Marks, UI |
|---|---|---|---|---|---|---|
| R1 | 0.00-0.30 | Every window of the building goes on, floor by floor, upward | Starts at once, 3 degrees up | The building | Three hard steps, amber | At the last rack the red TARGET ring wipes off: we are here |
| R3 | 0.80-1.05 | A shutter goes UP, not two leaves aside | Slows | The rising edge | Amber under the edge | Then as 4 |

## 5. Repeats and skips
A campaign of 24 runs: fight about 67, elite 33, rack 33 (300 random walks, tier 1 maps, 30 seeds). Same length every time. A press ends it at once and does nothing else (it must not play a card unseen). PAUSE, HQ or CREW (sticker or key): the edge ends at once, then the panel opens. Reduce motion, headless: the fight stands there. **Loading:** the fight is built behind the shut door; if not ready at 0.60 the door stays shut, still, up to 0.4 s more.

## 6. Build list
- **MUST 1, camera.** `RoomDoor` (`group_rooms.md`): path in, door, hole.
- **MUST 2, data.** The Site close-up is built once a run, ahead, and kept.
- **MUST 3, timing.** C2 waits for the open door.
- **MUST 4, light and UI.** Elite: light out, slit with crown, big wheel first, sticker.
- **MUST 5, acting.** The room answers in the frame of the press.
- NICE: rack windows and shutter; one low hit of sound for the elite.
- **Reused:** `StreetRouteView`, `NetrunPose.mix`, `ELITE_CROWN`, elite collar, `enemy_enter`, `ELITE_WORD`.

## 7. Open rule questions
The fight's place stays the target Site (locked, bible 3.14), so the door leads from the street to the Site. Default: keep it.

## 8. Checks for a stranger
1. Stopped at 0.5 s: can they point at the room that was picked?
2. Hand covered: which of three films is the elite?
4. No frame between press and hand is empty or plain blue.

## 9. Test entry
`tools/transition_lab/rooms_today.tscn -- --kind=router|elite|server_rack`. In stage 2: `rooms_lab.tscn -- --edge=C1|C1e|C1r`.
