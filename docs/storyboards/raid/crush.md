# CRUSH: storyboard
Drawn: `crush.jpg`. t = 0 is the player's press. "Today" = `r27/films/drop.avi`.

## 1. Idea
Our moment, and the heaviest in the raid: they are stuck, and something is above them. The player feels the wait before the weight. At the end they have understood: **held first, then the container; everyone stuck there is gone.**

## 2. From and to
- **Before:** walk phase, map, 2 to 4 units with hold beads on one street, the container card or an overpass armed.
- **After:** map, that street barred by a container, those symbols gone, STEP pressable; the eye rests on the barred street.
- **Carries across:** the container itself, seen close and then as the bar on the map.

## 3. Today
`drop.avi` 1.0-4.6 s. Impact and digits are our best (look sheet F). Wrong as a sequence:
- The camera arrives at an **empty street** (1.2 s). The victims are held at the corner, up to 120 m away, and **slide** 0.7 s to get under the container.
- No warning: the container is not seen in the air, so weight comes from nowhere.
- The name covers the impact 0.3 s after it, while digits still fly.

## 4. Shots (first time 4.9 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down to the held ones. They pull at the foam, no step | Map to 116 m, smoothstep; framed on the END of the street where most of them stand | Red symbols, where they were on the map | Units lightest | Old foam or cars, still | Beads stay on; blueprint fades | Traffic, STEP at 35 % |
| 2 | 0.55-1.1 | A hard-edged shadow opens on them and grows. The nearest one tips its head up | Still | The shadow: the only thing moving | Shadow luma 30, one hard edge, no blur | none | none | They stop pulling |
| 3 | 1.1-1.35 | The container drops through the top of the frame | Still | Down with it | Its underside dark, one lit edge | none | none | All |
| 4 | 1.35-1.5 | **Contact.** Flat under it. Stop 0.09 s | Knock 16 px, down | Container | Two frames of pale street, then cut dust | Dust ring, plates up, cracks | Beads vanish with their owners | All else |
| 5 | 1.5-1.85 | 0s and 1s shoot from under all four sides, fall, lie, go. The container rocks once | Still | Digits outward, back to the container | Digits red and bone, dust below them in value | Digits, stones | none | Container after 1.7 |
| 6 | 1.85-3.75 | CRUSH slaps above it (1.85); the loop writes round container AND the place they stood (2.1-2.5); all still | Still | Name, loop | City -32 % | Dust gone by 2.6 | Name, loop | All |
| 7 | 3.75-4.9 | Name peels, loop wipes, camera out. With an upgrade: held units 1 or 2 blocks off break on the way, nearest first, 0.1 s apart | 116 m to map, 0.55 | Barred street, then STEP | Back to calm | Symbol-size digits | Bar on the street; STEP full | Rest |

Victims at both ends: the camera takes the end with more of them (tie: the unit hit first); the other end is told in shot 7.

## 5. Repeats and skips
19 in 48 test raids of a plain player; one or two a raid for a planner: 2 to 6 a campaign. Later ones 3.7 s: shot 2 is 0.3, the name reads 1.0. A press jumps to the end of 7. Reduce motion: map, barred street, symbols gone, name on the street for 1.4 s.

## 6. Build list
- **MUST 1 (data, camera).** Drop point = the victims' end of the street, not its middle. `_event_area` uses the victims, `empty_street` goes, and nobody slides (`_fated`).
- **MUST 2 (effects).** Shadow with a hard edge, growing 0.55 s before contact, on road and units.
- **MUST 3 (timing).** Cue list: contact 1.35, name +0.5, loop +0.75. `drop_seconds` counts from the end of the push.
- **MUST 4 (effects).** Dust with cut edges (look sheet 4).
- NICE: head tip in the poses. NICE: second-ring digits in shot 7.
- Reused: container, cracks, plates, stones, digits, knock, loop, name.

## 7. Open rule questions
- When a truck is among them, ROADBLOCK FOR GOOD happens in the same drop. Default: the close look says CRUSH; the second name lands on the map (see `road_for_good.md`, shot 5).
- May the container lie at one end of the street? The rule only shuts the street. Default: yes.

## 8. Checks
1. Stopped at 1.0 s: "something will fall on them", and they can say on how many.
2. Nobody who is held changes place.
3. Stopped at 2.6 s: how many are left? None.
4. In grey at 320 px the container is found at once at 1.4 s.

## 9. Test entry
`fixtures/raid_crush.json`, frame 7, then 8 (four held: scout, commander, two troopers). Repo: `raid_drop.json`, frame 3 then 4.
