# H1b: THE CLIMB, the run at their HQ (group "rooms", with "end")
Sheet: `H1b_the_climb.jpg` (the World's own picture, drawn over). Bar: `plates/solace_hq_decision.jpg`, `solace_hq_overview.jpg`. **Approved 2026-12-30, agreed with "end"; being built.**

## 1. Idea
Every other run goes along a street. This one goes UP. The city sinks under us, and the building says how far it is: five lengths, five powers of the boss. We climb through what we have put out, dark and struck in yellow, and through what still burns red.

## 2. From and to
- **From:** the gate in the plinth, where H1 ends.
- **To:** the boss's room at the crown, where H3 begins.
- **Carries across:** the helix.

## 3. Today
The climb of the rules (`SolaceHqGraph`) is shown as an ordinary street; the breach with one room shows the compound in a second city, the gate's panel over it. Neither is this place.

## 4. What lies where
The rules have the Clinic Gate, 9 rungs with two rooms each, and the crown. From a room: UP the same strand, or ACROSS to the other. The model has 8 bridges, the rules have 8 steps from rung to rung: **one bridge each, nothing has to be bent.**

| Length (from the foot) | Rooms in it |
|---|---|
| plinth | Clinic Gate |
| 1, 2, 3, 4 | two rungs each |
| 5 | rung 9, and the crown over it: the boss |

## 5. Shots
| # | Time | What happens | Camera | Light |
|---|---|---|---|---|
| 1 | 0.8 s | In at the gate: the first fight is in the hall behind it | straight on from H1's last picture | white gate, wet ground |
| 2 | 1.2 s, once | Out and up to the first choice; the roofs go under | rises before the front, both strands left and right | the city's light from below |
| 3 | choice | Two rooms to be known as rooms: kind sign and light in the oval window, orange round it. UP on our strand, ACROSS over the bridge. Keys, hover, Z as in the street | still | hover: only the way to that room keeps its light |
| 4 | 0.8 s | In at the oval window, as at every other room | through the window | the room's own colour |
| 5 | 0.8 s | Out, and on to the next choice: 24 m a floor higher | up, and round with the helix (40 degrees a rung), so the next two rooms face us and every length shows another side of the city | what we walked is lime |
| 6 | +0.5 s, five times | The first choice in a new length: its name stands beside it once. Burning: it stutters and goes to alarm red. Out: our strike, who did it | the same way, a short halt | red is only alarm |
| 7 | Z | OVERVIEW: the whole helix, five names, strikes, our way in lime | back and level with its middle | |
| 8 | 0.6 s | Rung 9 is won: the crown is the only choice. Picked, the **boss warning** lies over it: a stolen Solace memo with black bars, five rows, each beside its length, red or struck. BREACH or back | the crown over us, still | all light goes to the crown |
| 9 | 1.0 s | BREACH: the boss's room hangs before the crown (end's `HqLastRoom`); its lock shuts between us and the Core. H3 opens the same lock | from the crown straight back into the room | the Core's light goes with the door |

- **Gate:** the panel that says how many powers must be out belongs to H1's gate, before the first room.
- **THE BLOOM** climbs both strands from the foot. CAUGHT: the pink stands at our own rung.
- **Down, taken out, event, reward, shop, rest:** as in the street.

## 6. Repeats and skips
A campaign sees it once, twice at most. A room costs what it costs in the street: 0.8 s in, 0.8 s out. A press ends every way; reduce motion and headless are there at once.

## 7. Build list
- MUST 1. `HelixRoute`: rooms, ways and stands of the climb; the rules' graph is read, not changed. (rooms)
- MUST 2. The stands: `HqPose` before a floor, before a window, before the crown; (rooms, on end's class)
- MUST 3. Halls behind oval windows: `WorldRoom` with an oval mouth, larger, for a window here is 16 m high. (rooms)
- MUST 4. Lime, orange and the power cut on the helix: light per floor and strand in `genome_core.gdshader`. (rooms, with end)
- MUST 5. The boss warning with five rows, beside the lengths. (rooms)
- NICE: people on the bridges; other corporations' buildings (today's page until then).

## 8. Decided
1. A power that is out changes only what we see.
2. Solace always climbs; the breach with one room goes.
3. Places come from the map's own number of rungs, not from a 9.
4. The run goes up the Core; the street is only the way in.

## 9. Checks for a stranger
1. At the first choice: where does it go? Up.
2. In the overview: how many of the boss's powers are out? Three.
3. Before the crown: what will the boss still have?

## 10. Test entry
`tools/transition_lab/helix_board.tscn` makes the stills. Build: `rooms_lab --edge=H1b`, three powers out, at rung 4.
