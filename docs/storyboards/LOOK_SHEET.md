# FLASHOVER look sheet
Luma = Rec. 709 weights on screen values, medians. Hex = as rendered, not shader input. [M] measured (`measured.txt`, `motion.txt`), [E] read by eye, [T] my target.

## 1. The standard (`frames/`)
| Frame | Sets the standard for |
|---|---|
| `A_units` (drop f04) | Units: scale, chipped shell, lit symbol, quiet road |
| `B_city` (dark f03) | City at night: windows, neon, trim; the scout's shape |
| `C_street` (wall f05) | Props, vehicles, ink, neon spill |
| `D_fire` (burned f09) | Fire as a light on walls and road; flame height |
| `E_foam` (turn 4.33 s) | Foam: burst with an edge, unit clear in a hollow |
| `F_crush` (drop f06) | One event, one loop, one name, calm street |

To beat, not copy: `now_*`. Ignore the blueprint lines in B and C (see 4).

## 2. Value plan
| Thing | Luma |
|---|---|
| Road, paving | 50-77; under a lamp 101 [M] |
| Walls unlit / roofs | 46-66 / 73 [M] |
| Windows | 117, up to 162 [M] |
| Neon | core 184-228, wash 93-130 [M] |
| Unit shell | shade 80, body 120-175, top 208-212 [M] |
| Symbol | red 85-115, white line 214 [M]. |
| Foam | burst 155-209; held 86-136 [M] |
| Fire | core 222-236, body 140-182, edge 97-109; at rest mostly 99-180 [M] |
| Firelit road / wall | 136 / 142 [M] |
| Smoke / dust | 42-68, underlit 107 / 86-140 [M] |
| Sticker | border 250, word 228 [M] |

Whole frame: 68-79 calm, 92-93 at an event [M]. **Brightest:** calm, neon cores; burst, foam crown and shell for 0.1 s; flashover, fire core. White borders may match it, never the city.

**Broken today:** foam frame averages 100 and covers 49 % of the picture (colour mask); the flashover averages 85 and covers 15 % [M]. The setup outshines the payoff. `D_fire` is right: held foam at most 80 average and 35 % cover; flashover at least 95 and 25 % [T].

## 3. Colour
- **Foam:** `#b7d8d1` lit, `#86a19e` body, `#445a64` shade, `#2c343d` crease.
- **Fire, core to char:** `#fce16a`, `#f1a842`, `#ef7a18`, `#cb4b0d`, `#3b261f`. White-hot `#f1f490` only at the front, under 0.2 s.
- **Smoke:** `#312928`, `#4d4241`, underlit `#946341`. **Dust:** `#5e5451`, `#807167`, `#a58873`.
- **Shell:** `#574c51`, `#827875`, `#aca09a`, `#dfd3c0`. **Symbol:** `#e03338`, line `#eecfc4`.
- **Neon:** pink `#f484c0`, cyan `#98ced8`, amber `#d3cc94`, lime `#d1e86c`, mint `#83f6d9`.
- **Cyan:** map streets `#4d98a5`, hold beads `#90edf9`. **Yellow:** pencil `#dbc817`, sticker `#f9eb50`.

Ownership: foam owns pale teal; fire owns orange; dust owns warm grey; red belongs to the enemy alone. 
Foam and fire meet only along the burning front. Pencil never lies on fire core (ring 191, core 182-222 [M]: it vanishes); keep a dark gap or char under it. Shell on lit foam needs shade between.

## 4. Shape and line (px at 1280x720)
- **Facets:** unit facets 5-12 % of its height. Foam facets 10-20 %; lumps up to 60 % [T]. Today's held lumps are about a scout high [E] and read as boulders; `E_foam` is right.
- **Flames:** pointed, straight-sided, up to 1.7 unit heights at peak, 0.3-0.5 at rest [E]. Never one even height.
- **Ink:** city 1-2; unit outline 2-3, inner seams 1; foam creases 0-4, tapering, dark teal; fire no black line, a 2-4 orange-red edge; loop 8-9 plus 3-4 dark under-edge; sticker 5 white, 4-5 black [M/E].
- **Tones:** three hard bands per material; fire four with its edge.
- **No soft gradients** on foam, fire, smoke, dust, units or walls. Allowed: neon bloom, lamp pools, the hit light.
- **Broken today:** dust has blurred, painted edges. The bible is right: cut them, as smoke does.
- **Broken today:** blueprint streaks cross close shots and fire. The bible's one job per medium is right: gone before the burst.

## 5. Motion
| Thing | Start, hold, settle |
|---|---|
| Camera | 0.55 s smoothstep, then still or a drift under 2 % [T] |
| Trap sticker | slap 0.22 s, peel 0.32 s; off the unit before the burst |
| Hit | 0.09 s hold, 0.38 s ring-down |
| Foam | out in 0.4 s, one overshoot, then nearly still |
| Fire | runs as a front, flares 0.3-0.5 s, falls over 0.9 s |
| Name | slap 0.45 s, overshoots; reads 1.4 s; peels 0.3 s |
| Loop | writes 0.4 s, wipes 0.4 s; never fades |

**Never together:** camera and burst; camera and name; fire front and name; name and loop starting; two stickers. Leave 0.15 s between.
**Broken today:** the name lands at 7.83 s and the loop starts at 7.92 s, while the fire still grows until 8.17 s [M]. Hold beads turn orange at 7.58 s, before fire reaches the scout. Right order: fire arrives, beads turn, peak, name, loop.

## 6. Ten checks (all yes)
1. In greyscale at 320 px, is the scout found in one second?
2. Is the brightest large area the event itself?
3. Is the flashover brighter than the foam before it?
4. Is red only on enemies?
5. Does every effect show hard bands and cut edges at 200 %?
6. Are lumps under 60 % of the unit's height?
7. Does the fire light the nearest walls and road?
8. Do neon and windows still read at the edges?
9. Does only one thing start moving at a time?
10. Are loop and name on dark ground, clear of symbol and fire core, with no blueprint in the shot?
