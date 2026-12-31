# D4 TAKEN and OUT: a run is won, or given up
**OUT is not built** (ruling 2026-12-30: giving up costs the runner). Shots 6-9 stay on file; giving up plays D3 from shot 3.
Drawn: `D4_taken_out.jpg`, top TAKEN, then OUT, last the three ends side by side. 2.4 s each. "Back" is always away from the TARGET.

## 1. Idea
**TAKEN** belongs to the place: its lights change hands and our photo stays on its wall. "This is ours now, and HEX stands here."
**OUT** belongs to the way back: the photo is pulled out along the street we came by, and the doors shut behind it. "We have nothing, but we have HEX."

## 2. From and to
| | TAKEN | OUT |
|---|---|---|
| From | last reward taken or left (sheet over the street) | pause menu, GET OUT held |
| To | pose DECISION, room and house lit ours, photo on the wall, TAKEN under its name | pose OVERVIEW, all rooms shut, photo at the street's start, OUT on it |
| Carries across | the photo; the house | the photo; the route |
| Eye rests on | the lit house | the photo, then the dark street |
| Can be pressed | TO THE CITY | TO THE CITY |

## 3. Today
Film: `--demo-end=completed`. A city map, a terminal page, a photo with JACKED OUT. The place we won is not in the picture and not named. Giving up shows D3's page, as the rule in Godot is death (GDD 4.5).

## 4. Shots
**TAKEN**
| # | Time | What happens | Camera | Eye | Light | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.3 | Press. The loot sheet drops off the lower edge; the house stands there | DECISION, still | follows the sheet down to the door | street as played | none | | street |
| 2 | 0.3-0.5 | Corp sign and windows go out, floor by floor from the top | still | roof to door | house black: the breath | none | | all else |
| 3 | 0.5-1.1 | Lights come on from the door up: warm windows of a few tones and three neon signs in different colours over their dead boards; lime only on the roof edge (no wireframe); it spills on road and next houses | creep in 2 % | door to roof | dark to brightest in 0.6 s | light spill, no bits | | traffic |
| 4 | 1.1-1.5 | Photo slaps on the wall beside the door (1.1), TAKEN under its name (1.35) | knock 4 px on each | roof, down to photo | photo and word lightest | none | TAKEN, yellow | lights |
| 5 | 1.5-2.4 | Heat line comes in and grows by this run; verb at 2.1 | still | Heat, verb | holds | none | Heat, verb | house |

**OUT**
| # | Time | What happens | Camera | Eye | Light | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 6 | 0.0-0.2 | Menu snaps shut; photo at the door of the room, a tug back | DECISION, still | photo | as played | none | our pencil route whole | street |
| 7 | 0.2-1.0 | Photo runs back along the route to its first room; the pencil is wiped behind it; each room it passes shuts its wall | DECISION to OVERVIEW, 0.8 s, `answer` | with the photo, away from the TARGET | rooms go dark one by one | pencil wipe | route goes | far city |
| 8 | 1.0-1.4 | It stops at the edge of the street, swings twice, hangs straight. OUT slaps on | still | photo | photo whole, in full colour | none | OUT, paper white | rooms |
| 9 | 1.4-2.4 | Heat line, if it moved; verb at 2.1 | still | Heat, verb | corp signs burn on as before | none | Heat, verb | all |

**Told apart in half a second** (all three at 0.5 s and at rest)
| | TAKEN | OUT | DOWN |
|---|---|---|---|
| Light | brightest | as played | darkest |
| Movement | up | sideways, back | down |
| Photo | stays on the house | leaves, whole | stays in the air, loses its face |
| Word | yellow | white | red |

## 5. Repeats and skips
TAKEN about 18 times a campaign, OUT perhaps 3. Any press goes to the end state; one more goes to the city: two presses. Reduce motion and headless: end state. Numbers: on hover over the photo.
A panel opened meanwhile: end state at once, then the panel; closed, the end state is there.

## 6. Build list
- **MUST 1 (camera):** street view alive behind the reward page (as D3).
- **MUST 2 (light):** a room and its house change owner: windows and trim by floor, one value 0 to 1. The city view needs the same thing seen from above: same colours, agreed with "city".
- **MUST 3 (acting):** photo with three behaviours: slap on, run along the route, fall apart (D3). One class.
- **MUST 4 (marks):** pencil route wiped from its end; the route overlay draws it already.
- **MUST 5 (UI):** the shared end state (see `group_runend.md`).

## 7. Open rule questions
1. Giving up: settled, the runner dies (GDD 4.5).
2. A winner is locked at the site: so the photo stays on the house and is there in the city view. Old rules send them home; the picture is then wrong. Default: browser rule.
3. Raid mark TAKEN means *they* took it. Default: ours is a yellow sticker, theirs a violet mark.

## 8. Checks
1. Stopped at 0.9 s: which house just changed hands?
2. TAKEN at rest: where is HEX now? (there)
3. OUT at 0.7 s: which way is it going? (back)
4. OUT at rest: what did we win? (nothing) Who is alive? (HEX)
5. The three end pictures at 320 px in grey: named right by a stranger.

## 9. Test entry
`--edge=D4_taken`: demo run on its final Rack, last offer open.

## In the World (2026-12-30, night; this version counts where it differs)
OUT is not built (the orchestrator, 2026-12-30). TAKEN starts in the last room: row `taken_room`, `--edge=R4`; in the game `runend_game.tscn -- --edge=WON`. TO THE CITY: the city that is the campaign's map takes camera, photo and Heat line from there (`city_campaign.md`); an event our HQ owes opens after its news (`--edge=OWED`).
| Time | What happens | Camera |
|---|---|---|
| 0.0-0.6 | The loot sheet drops; the room behind it turns to our lime, their door stands open | still, in the room |
| 0.6-1.6 | Straight back out of the window to the front of the house; its own lamps go out on the way (0.9-1.2), our room stays lit | the room's `out_path` |
| 1.5-2.1 | Our light climbs the front from the door up, our signs and our mark with it | creeps closer to 3.0 |
| 2.15-3.0 | Photo beside the house, TAKEN, Heat line, verb | |
| press | As D3: up to the campaign's city, the photo comes down on the site just taken, whose ground then lights | E1, then E2 |

**As one flight, on the real pieces:** `runend_flight.tscn -- --fight=server_rack`: the last SEND IT, the ring breaks, the loot, TAKEN, E1, E2.
