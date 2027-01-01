# BLIND PANIC: storyboard
Drawn: `blind_panic.jpg`. t = 0 is the player's press.

## 1. Idea
Fear in the dark. We see hardly more than they do: torches, and signs that change colour. The player feels like the thing in the dark. Understood: **in a blackout an order frightens them further than in the light.**

## 2. From and to
- **Before:** map with a black hole (BLACKOUT) and units inside; FALSE ORDERS ready on their corner.
- **After:** map; in the hole the signs are violet and point back. The eye rests there.
- **Carries across:** the lit signs in the black.

## 3. Today
Filmed (`work/f3.avi`): FALSE ORDERS inside a blackout. Violet arrows on lit road are brighter than the units, everybody turns at once, no fear.

## 4. Shots (first time 4.7 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down into the hole. No lamp, no neon. Torch cones, all pointing the same way, creeping | Map to 130 m | Cones, then the red signs above them | City luma 25-35; cones 110; signs lit | Rain only inside the cones | Blueprint fades | Everything |
| 2 | 0.55-0.85 | One cone stops, swings to the side, back | Still | That cone | Same | none | Sticker glints | Others creep |
| 3 | 0.85-1.15 | The order: one sign turns violet, then its neighbour. The first cone whips round INTO another's face: a white visor, a rifle up | Still | The white visor | The visor is the brightest thing, 2 frames | none | Sticker peels. **No road arrows** in the dark | Rest |
| 4 | 1.15-1.9 | All cones whirl. Bodies flash up where a cone crosses them: a stumble, two that collide. Then the cones settle, all pointing back, and jerk along | Still | From cone to cone, ending on the shared new direction | Only cones move; no unit is ever wholly dark for over 0.3 s | none | Signs all violet by 1.5 | City |
| 5 | 1.9-3.5 | BLIND PANIC slaps in the black above them (1.9), the only bright thing; loop round them (2.15-2.55) | Still | Name, signs | City stays dark; no extra hush | none | Name, loop | Cones tremble |
| 6 | 3.5-4.7 | Out; the hole on the map, violet signs in it | To map 0.55 | Signs, STEP | Hole stays | none | STEP full | Rest |

With MUTINY in the same event (the commander is always in the dark there) this one does not play: MUTINY does.

## 5. Repeats and skips
2 in 48 test raids; a HACKER carries both pieces, so for them up to once a raid. Later ones 3.4 s (no shot 2, name 1.0). A press ends it. Reduce motion: dark, signs violet and turned, cones back, name.

## 6. Build list
- **MUST 1 (light).** Torch cones as lights: hard-edged, three bands, per unit, yaw free of the body; they light units and walls they cross. Today `torch_far` is a flat patch ahead of each.
- **MUST 2 (acting).** Panic: cone yaw plus and minus 140 degrees, 2.5 swings in 0.75 s, each unit out of step (`luck(id)`), then the turn; bodies follow 0.1 s late.
- **MUST 3 (marks, effects).** ORDERS in the dark: no arrows, no violet pools; sign colour only.
- **MUST 4 (light).** Signs keep luma above 85 in the dark, white line on.
- NICE: collision pose. NICE: rain lit in the cones.
- Reused: BLACKOUT, orders turn, name, loop.

## 7. Open rule questions
- None in the rules. For the designer: is 0.75 s of moving light safe? The visor flashes once, the cones sweep and never blink. Default: with "reduce effects" the cones swing once.

## 8. Checks
1. A still at 1.4 s is mostly black, and they say "panic" or "lost".
2. Where are they going at 3 s? Back.
3. How many are there? They can count the signs.
4. In a row with STAMPEDE and MUTINY, it is named by its darkness first.

## 9. Test entry
`fixtures/raid_panic.json`, frame 4, then 5 (three troopers and a truck; the blackout is up since an earlier frame).
