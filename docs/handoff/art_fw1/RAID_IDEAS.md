# RAID_IDEAS: raid (Breach) look, idea rounds

## R1 (raid_r1, 2026-12-12)

Sheet: `D:/rc_tmp/critic/raid_r1/sheet.png` (4 plates + 4 resolve frames). Plates: `D:/rc_tmp/critic/raid_r1/{A,B,C,D}_{plan,resolve}.png`.
Generator (fw1): `tools/art_pipeline/raid/raid_r1_*.py` (`python tools/art_pipeline/raid/raid_r1_plates.py --out <dir>`).

Honest limits: the block is a PIL box stand-in for the real 3D city (no Blender, no Godot window per the brief), so building
looks are placeholder; judge layout, marks, info and stakes, not the architecture. Spec v4 data used: 3x3 blocks, L-shaped site, 3 intel spots,
11 perches, 4 defenders with 8 stacks, wave 2 re-place with wave 1 done (1 intel pulled, HQ 86), alley in the NW block, wave 3 as a rough count.

Shared answers to the critic's weak points (all four concepts):
- Stakes: HQ integrity as a 20-segment bar whose loss flashes red and cracks; five intel folders, pulled ones torn and red, the fifth one
  hazard-printed (the site falls); the pulled spot on the block is a dead red cabinet with a torn page. The resolve frame shows the pull itself:
  red spray burst on the spot, red 0/1 bits streaming off toward the corp, red edge vignette, bar dropping 86 to 78.
- Less text: per-road numbers are a threat bar (red) against a cover bar (cyan) on a gate tab (C paints them on the asphalt); "nothing covers this
  road" is hazard hatching on exactly the stretch no stack reaches (computed from stack reach); roads are threat-tinted red; units are
  pictos (drone, bulwark, tank, jammer, medic; colour = type, split colour = blend); the three waves are a bottom strip of icon lists with
  wave 3 as `? ? ? ~8`; the alley rule is a picture (lane, small drone passes, blend tank crossed out).
- Pinned recap after each wave: four icons with numbers (stopped, intel lost, HQ change, stacks broken), shown in plan and resolve.
- Perches and reach as choices: every perch is a bracketed roof square; a placed defender is a hex pad with a numbered flag (a marker, never a
  person) and its reach is its road cells lit in its tag colour; the one free perch with road to the uncovered stretch is ringed.
  Idle stacks on the wave-1 road are visible as the drama (they cover a road nobody uses now).

### A  Grease-pen war room
Core idea: the cell's hand over the corp's printout. Perches: white brackets, taken ones ringed in pen in the defender's colour; reach: tinted road
cells; our stacks: stickers over a spray blob, pen arrows from pylon to its stacks; corp routes: clean cyan arrows with chevrons and a route gate
tab (letter, threat vs cover bars, unit pictos); alleys: dashed thin route plus the legend card; uncovered: hazard stripes plus a pen arrow from
the idle side to the free perch; intel: lime dashed site outline (turf), cabinets with floating pages, pulled one crossed in pen; waves: bottom
strip; boss: heat ticks with the skull at 100. Godot needs: ground decal pass on the road mesh (tint, hazard, arrows), a pen-stroke shader or
pre-made stroke sprites with jitter, billboard stickers, spray blob sprites, a UI strip built from the existing wheel icons.

### B  Stolen blueprint
Core idea: the corp's own plan, printed, with redactions; our marks are the only coloured thing on it. The block is drawn as a plan (white volumes,
cyan lines, dimension ticks), corp routes in navy print with chevrons, wave 3 and the next entries are black redaction bars (only the count shows),
CONFIDENTIAL stamp, resolve adds a LEAKED stamp over the pulled spot. Stacks/pylons/pen as in A. Best reading of "set and shown" (it is literally
the corp's plan) and the cleanest corp-print / cell-zine split. Godot needs: a plan-mode material for the city (unlit white + outline pass,
swappable at raid entry), a stamp sprite set, redaction bar nodes, the same ground decal pass.

### C  Street art in-world
Core idea: everything painted onto the real city. Our stacks are stencil-sprayed discs lying flat on the road cells (wedge per type, stencilled
icons, white HP ring, cracked when broken); perches are sprayed hex pads on the roofs; the per-road numbers are painted on the asphalt over the
uncovered stretch; corp routes are crisp white road-paint arrows; threat is a red wash on the road. Fewest overlays: the HUD is the same stakes
panel and wave strip. Weakest at small stack sizes and at occlusion by tall buildings (decals sit under the geometry), so it needs the cinematic
camera high or a see-through-roof option. Godot needs: projected decals (Decal nodes) with a grainy stencil mask shader, flat text decals,
roof decals, the existing sticker/billboard system for units; hazard and arrow decals as tiled textures.

### D  Zine collage panel + block
Core idea: planning as a pin-up. Left: four torn cut-outs of the perches' roofs (live crops of the block at their perch, taped, numbered in the
defender colour), each with its stack stickers under it, linked to the real perch by coloured pen lines; HQ, folders, recap and the alley card as a
paper card below. Right: the block with the corp's routes. Best for "perches are choices" (each defender is a card) and weakest for the
block's size (the 3D block shrinks to about 60 % of the screen) and for pen-line clutter. Godot needs: SubViewport crops per perch (live
camera crop, torn-edge mask shader), a pen-line renderer in screen space between UI and world anchors, paper-card UI theme.

### Observations for the critic
- The red threat tint and the hazard hatch compete when a road is both; in C and A the hatch wins, in B the pen circle does.
- All four show wave 2 re-place (the moment with the most choices). The first placement (wave 1) is the same minus the pulled folder and the idle stacks.
- Boss breach (Heat 100) is only the skull tick here; a boss unit and a closed road are not drawn yet (R2).
