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

## R2 (raid_r2, 2026-12-12): concept A + grafts, three variants
Script: fw1 `tools/art_pipeline/raid/raid_r2_plates.py` (imports raid_r1_*). Sheet: D:/rc_tmp/critic/raid_r2/sheet.png.
Base image: the R1 PIL stand-in block (dark city, same data). The real city captures (e.g. port_b city_now.png) are a different
projection and block, so a registered base was not possible without Godot; Godot would swap the stand-in for the real 3D block.

Grafts. B: corp side in blueprint ink (cyan route fill with navy edge/chevrons, cyan dimension ticks and grid on the ground,
ring-stamp threat numbers, CONFIDENTIAL stamp on the corp wave card, LEAKED stamp on a pull; no black bars). D: numbered
polaroids only for the perches in focus (hovered perch 2 always, the candidate perch while placing), one coloured string each.
C: uncovered road stretches get bright hazard hatch painted on the road surface (full road width, alpha 235).

Fixes.
1. Stakes: the HQ card carries 5 intel slabs as a torn meter (1st already torn, last = hazard "site falls"). On the pull
   (resolve): slab 2 rips, the torn half falls away, cracks run across the paper, the integrity bar loses 8 with the red
   segments, a large -8 and the HQ number go red, the world frame shakes (doubled, chroma-split) and a LEAKED stamp slams
   with an impact burst. Godot: shake = camera offset decay 0.25 s, stamp = scale 1.6 -> 1.0 ease-out + shockwave ring, slab =
   a polygon clip with a jagged edge and a falling shard sprite.
2. Contrast: routes 0.66 cells wide (was .46) with 4 px chevrons; bold perch reach fill (alpha 105 + 2 px edge); a road tag per
   road (letter, ring-stamp threat, cover shield); stack tokens 17-25 px, one shape per type (burst / shield / plus / hex, family
   colours, sticker with drop shadow, no outline), blends are 2-3 shapes side by side, hp as a short bar.
3. Clutter: wave strip and the unlabelled alley box removed; one pinned recap (W1 result in plan, W2 tally in resolve) and one
   corp wave card with the next wave's units at 28 px pictos per road; W3 stays "?" and "~8" only (no invented data).

Variants (one real choice each).
- A1: HQ + intel meter on the paper panel, blueprint layer medium (grid on roads, cyan routes).
- A2: HQ + intel meter as a card pinned on the map beside the block (arrow to the site), panel holds only recap + wave card.
- A3: A1 with the blueprint layer strong: grid over the whole ground, routes in white print with navy ink.

## R3 (raid_r3, 2026-12-12): A2 refined (R3a) and one bold variant (R3b)
Base A2 (critic R2: 7, stakes 8, unique 8; the pinned sheet ties cost to place). Generator fw1
`tools/art_pipeline/raid/raid_r3_plates.py`; sheet `D:/rc_tmp/critic/raid_r3/sheet.png`. Both variants share the scene and fixes.
1. Placement: the HQ / intel sheet sits on open dark ground lower right, no road, badge or perch under it. The meter reads
   right to left toward the hazard X (4 pulls left in plan, 3 after the pull, big number plus "5th pull: site falls"). A pen
   leader runs from the X cell to the intel spot (ring on the spot); on the block a ground crack at the pulled spot (small in
   plan, a 7-line burst in resolve). Godot: sheet = Control anchored bottom right, leader = Line2D from the X cell node to the
   intel spot's screen point; crack = ground decal.
2. Contrast: block palette lifted (walk / roof tones +40 %, desat .78 instead of .5), darker falloff outside the site so the
   block reads first. Routes cyan with a hazard (yellow / black) edge and navy chevrons. Uncovered road = red spray hatch on the
   road surface plus ONE red plate with the threat number (letter chip + big number); covered stretches carry no tag. Road red
   tint alpha 60 -> 125.
3. Load at 1x: stack tokens 23-33 px on a dark pill; corp units get a 21 px pictogram badge on a stalk over the 3D marker;
   recap cut to 3 icons (stopped, HQ delta, broken stacks; leaked count dropped as it equals the HQ delta); breach plan = two
   rows of 31 px unit icons, W3 as "? ? ? ~8", no grid; the cover shield and the second polaroid removed. LEAKED slam, shake and
   the torn slab stay (shake now only on the world, not the sheet text in R3b).
Variants.
- R3a: A2 + fixes, panel on the right, one polaroid for the focus perch.
- R3b (bold): the 3D block is seen through a torn hole in a taped kraft zine page; the page holds the recap, plan and HQ meter
  as pasted slips, a red pen line runs from the X cell over the page into the hole and ends on the intel spot; on resolve the
  shake and vignette hit only the block, the stamp slams across the hole edge and cracks run through the page. Godot: page = a
  TextureRect with a hole shader mask over the SubViewport that renders the city; hole rim + tape = sprites.

## R4 (raid_r4, base R3b; fw1 tools/art_pipeline/raid/raid_r4_plates.py; sheet D:/rc_tmp/critic/raid_r4/sheet.png)
Critic R3: R3b 8 (style 8, stakes 8, unique 8; read 6, clutter 6). R4 keeps the torn-page idea and fixes read and clutter.
1. Map size. Page margin gone on the top and left: the hole bleeds off those edges (page only frames the right and bottom), iso
   scale 40x28 -> 44x31, so the block, perches and routes are about 15 % bigger and fill the view. Godot: the city SubViewport
   fills the screen, the page is a right/bottom overlay with a torn-edge mask.
2. Legibility. Perch markers: solid hex pad with white corner brackets and a "+" disc (empty), pylons 1.35x. Intel spots: double
   ground ring, a big page flag on a stalk (red and crossed when pulled). Reach is a solid footprint (alpha 165, 3 px edge in the
   defender's tag colour). "No stack covers this road" = red/dark hatch printed on the road surface; the threat number is a
   separate white plate with a red rim at the road's ENTRY (letter chip + number), so hatch = no cover, plate = how hard.
3. Layers and stakes. Stack tokens hang from their cell on a stalk and are pushed sideways onto roofs (none sits on a road or its
   route). W3 line and CONFIDENTIAL dropped (plan card ends with "NEXT ? ? ?"). The pull cost sits on the block, bottom left on
   open ground, with a pen line to the intel spot and on to the sheet's X cell: "ONE PULL", HQ bar with a big jagged red chunk,
   "-8" at 64 px, five slots with the 5th cracked. Resolve: chroma split 3 px -> 2 px, ghost blend .3 -> .12, vignette .45 -> .12,
   no red spray blob (ring burst plus a short bit stream), so stacks, routes and the recap stay readable; LEAKED stamp kept, moved
   onto empty roofs right of the action.
Boss frame (Heat 100, plan only). HUD: three wave pips done/done/3, skull flame lit. Route A closed: full-width red hatch, two
white/red barrier bars, a big X disc and a CLOSED sign on a white plate. The boss unit comes down route B: a tall charcoal tower
on the road with a spiked crown disc and skull on a stalk; plate "B 30" at the entry. Plan card becomes BREACH BOSS (dark red
header): skull badge, NF41, "A CLOSED", ROAD SEALED stamp. Godot: closed road = a decal + prop pair on that road's cells; boss =
the unit rig scaled up with the same stalk badge.

## R5 (raid_r5; fw1 tools/art_pipeline/raid/raid_r5_plates.py; sheet D:/rc_tmp/critic/raid_r5/sheet.png)
Base R4. One layer pops per view: plan = routes + the corp's queued units (large discs at the road entry) + the threat
plate sitting on its road; perch reach footprints fade (grease-pen outline, only the candidate perch stays white).
Resolve = stacks and hit units pop, routes and plates fade. Stacks are the wheel's own type icons (kit refs/icons
wedge_<TYPE>_type.png) as white die-cut stickers, no outline; a blended stack = big sticker of its first type plus small
satellite stickers (open question: whether a blend should show only one). One fall meter: HQ bar and the 5 intel slots in
one frame, the 5th a big red SITE FALLS slot; red pen line from it to the intel spot kept. Cell markup: pen reach and
rings, spray on uncovered road, taped polaroid pads on perches, sprayed LEAKED over a dim printed stamp, sprayed X and
CLOSED on the boss road. Godot needs: sticker textures with a baked rim, a pen/spray decal shader for roads, layer alpha per phase.

## R6 (raid_r6; raid on the REAL city; fw1 tools/art_pipeline/raid/raid_r6_looks.py + raid_r6_lib.py + raid_r6_sheet.py; sheet D:/rc_tmp/critic/raid_r6/sheet.png)
Brief: designer 2026-12-12 (shrink icons, quieter route, xcom-like looks, action camera, overhead planning). Base = the port's shots in
D:/rc_tmp/raidcity (planning overhead, execution 3/4, action A / B). Overlays are built from the json (lot-grid homography fitted on the
open-lot polygons, per-lot roof quads for roof cells, block-prism silhouettes to hide ground overlays behind the site buildings) and, on the
action shots, a pinhole ground plus a depth-plane occlusion mask. Routes follow the VISIBLE streets (anchors picked on the frame, mapped
to ground through the homography), because the json roads are lot squares and the drawn streets differ. Limits: on the two wide shots only
the site block's own buildings occlude; neighbours do not (Godot decals get this for free).
Execution (each: wide + action close-up):
- X1 projected: thin dashed corp route lines at low alpha, only the next ~1.7 cells bright; 20-25 px sticker stacks with 4 px HP pips on
  the roofs; small corp plates (type chips + pips) on a stalk over a capsule pawn; cover as a faint pink ground tile decal; intel as thin
  double rings + small flags. Godot: ground decals along road cells, Label3D / billboard plates, one fall meter Control.
- X2 in-world light: no route lines at all; a soft cyan road-surface glow ahead of each unit; stacks as tilted die-cut stickers on roof edges;
  the hit is a red spray splat + sprayed LEAKED warped onto the building facade (perspective quad). Godot: additive glow decal that follows the
  unit, facade decal with a spray shader.
- X3 minimal HUD: one tiny diamond marker per unit and the single fall meter; the hit is carried by the action camera (impact lines, chroma
  split, red vignette). Quietest, but the player cannot read stack types or routes from the wide shot.
Action camera storyboard (SB1-SB4), notes: 1 WIDE idle (camera target bracket on the next intel spot). 2 PUSH IN: trigger = a unit starts
a pull at an intel spot; 0.7 s ease-in framed on unit + spot (action B style, perch height 28 deg); thin progress arc over the unit.
3 PULL BEAT: hold 1.3 s, intel slips fly, LEAKED sprays on the wall, fall meter ticks, 2 px chroma + small shake. 4 PULL BACK: 0.9 s ease out
to the wide shot; the pulled spot stays crossed, the route glow continues. Also triggers worth a push: a stack breaking, the boss entering.
Planning on the overhead: P1 tactics grid = clean white perch tiles with "+" on the roofs, the candidate perch bright with its reach as clean
ground tiles on the road, thick cyan arrow routes with chevrons, type stickers on occupied roofs, next-wave units + threat plates at the road
entries, a "?" W3 entry, a bottom-left stack tray. P2 = the cell's torn kraft zine page framing the right and bottom over the same overhead:
plan and HQ slips taped on, grease-pen ring on the candidate perch and intel spots, pen arrows, red hatch on the uncovered stretch, tray on
the bottom strip. Open: whether P2's page should stay in the planning phase only (execution wants the city bare).

## R7 - the corp's blueprint of the real city, a painted grid, big effects (raid_r7)
Designer: R6 too subtle; "the blueprint view works better than the real renders, blend the two". Frames D:/rc_tmp/critic/raid_r7
(sheet.png; BPx_plan, BPx_exec, BP1_action), code fw1 tools/art_pipeline/raid/raid_r7_{base,looks,sheet}.py.
- Base: the capture's depth is saturated (65535), so surrounding building edges are extracted from the render's ink lines and
  gradients (numpy); the site block is redrawn as vector boxes from json block_prisms (exact). Outside the board is dimmed.
- Grid (all looks): cell = half a lot. Roads (ground lots within 2 of the block, homography) get checker tint + bright cell
  lines, ring 1 full, ring 2 faint; roofs get a translucent deck on the json roof planes with perch corner ticks; A-L / 1-10
  edge coordinates, hazard corners. Roads are 2 cells wide here (spec says ~1 cell; flag for the designer).
- Effects: stacks = type stickers filling a cell; reach = lime grease-pen hatched cells (roads and roofs); corp routes =
  red cells with white chevrons per cell (grid lines on top); next wave = big unit plates at road entries; hit = big spray
  splat + number; intel pull = LEAKED sprayed word + blast rays on the spot cell + fall meter.
- BP1 dark-blue line (shipped planner palette). BP2 white print (R1 B palette). BP3 blend: night render ~36% under BP1 lines,
  the block at 62% real; uses BP1's palette (cyan on dark keeps the neon read).
- Limits: roads are not occluded by neighbouring towers in the 3/4 shot (no usable depth); the roof deck floats on the json
  roof plane above the vector prisms; action close-up grids the ground only (stack drawn on the roof edge by screen position).
- My read: BP1 is the crispest and clearest at 1x; BP3 is the 3D-plus-plan blend the designer asked for; BP2 reads cleanest in
  print but washes out the focus dim.

## R8 - blueprint x real city at ~50 % (raid_r8)
Designer: "BP1 with about half the real city colour and detail blended in. Same but with the white plan as well". Sheet
D:/rc_tmp/critic/raid_r8/sheet.png (BP1_50 / BP2_50 plan, exec, action; R7 BP1 reference; BP1 35/65 exec bracket); code fw1
tools/art_pipeline/raid/raid_r8_{looks,sheet}.py (imports raid_r7_looks: grid, focus, effects unchanged).
- BP1-50: R7 BP1 base (block vectors + focus dim) x 0.5 + the real night render (lifted x1.12 + 6) x 0.5, then the plan's
  edge lines re-laid at 55 % so the plan still reads. Roof deck alpha 212 -> 120 so real roofs show. Windows, signs, neon read.
- BP2-50: R7 BP2 paper x 0.5 + the real render under a light wash (colour kept 90 %, pulled 80 % toward white), navy plan
  lines re-laid at 60 %. Deck alpha 215 -> 130. Reads as a tinted plan; colour is subtle, the focus dim is weaker than BP1.
- Bracket (BP1 exec, real weight 35 / 50 / 65 %): 35 is still a plan with colour hints, 65 starts to lose the lines in busy
  blocks; 50 is the pick. 
- Roads stay 2 cells wide: a road is one lot wide and the cell is half a lot (roofs need that), so 1-cell roads would need a
  lot-sized cell on roads only, which breaks the roof/road cell alignment. Not done; designer call.
- My read: BP1-50 is the stronger frame (neon pops against the dark plan, the grid stays crisp); BP2-50 is calmer but the
  grid and real colour compete less clearly.

## R9 - building-colour blueprint and 75 % blends (designer 2026-12-12, NF49)

Code: fw1 `tools/art_pipeline/raid/raid_r9_looks.py`, `raid_r9_sheet.py` (on top of raid_r8 / r7). Sheet: `D:/rc_tmp/critic/raid_r9/sheet.png`; 9 frames `BPC_50 / BP1_75 / BP2_75` x `_plan / _exec / _action` in the same folder. Grid, focus and effects unchanged from R8.

- (a) BPC_50 = BP1 at 50 % real city, blueprint line colour from each building's real colour. Sampling: per pixel, a brightness x saturation weighted blur of the real render (sigma 5 px, 70 %) blended with a wide one (sigma 26, 30 %), so lit facades and neon define each building's hue; then normalised to full brightness, saturation x1.35, floor 70 per channel (lines stay bright). Kept blue: ground, roof fills, ground/roof grid, site block prisms, deck, labels. Result: purple/magenta/yellow/orange cityscape lines; reads as the real city's palette drawn as plan.
- (b) BP1_75 = BP1 with the real city at 75 %. Still blue-lined; buildings clearly the real render, plan only a light overlay.
- (c) BP2_75 = BP2 with the real city at 75 % under the light wash; grey-lilac, plan reads mostly through the grid and block.
- Note: at 75 % the BP2 city loses most of the paper feel; BP1_75 keeps more identity.
