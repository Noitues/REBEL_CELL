# NF16 - talent wheel ideas: ballpoint ink, then paint and stencil on it

Mockups only (PIL / numpy, not a kit). Sheet: `D:/rc_tmp/critic/nf16/sheet.png` (one row per idea: wheel at in-game size, 2x lobe crop,
2x thin-ring crop, Godot notes); 1x row of all seven: `D:/rc_tmp/critic/nf16/row_1x.png`. Generator in fw1
`tools/art_pipeline/fourwedge/nf16_run.py` (+ `nf16_lib.py`, `nf16_ideas.py`, `nf16_ideas2.py`, `nf16_sheet.py`); rerun needs Edge for the pictos only.

Shared base (drawn once, all ideas): the wheel in blue ballpoint, pressure that varies along each stroke, skips, a lighter second pass that drifts,
overshoot at corners, short hatching ticks in the gaps. Empty slots are outline only, the ruled page shows through. Paint sits on top and the ink
shows through it at about half strength. Seven talents filled (SHORT FUSE core; FRESH RECRUIT, STEADY, AFTERSHOCK lobes; BAD WIRING, CHAIN BLAST,
WARM BARREL thin rings), three slots empty. Talent colours are mine (no tag colours were in the data).

1. **Spray stencil.** Each segment is sprayed multicolour (DV8 look: mottled blend, light bubbles, dotted overspray, drips running past the ink
   line) and the whole picto sits centred as a black stencil with three paper-colour bridges. Thin rings get a tapered spray stroke along the arc, not
   a fill. Reads as the loudest, most "finished" option; the talent is the picto, colour is mood. New talent: one picto (already exists) plus a
   palette triple and a seed, so near zero; a baked texture per talent.
2. **Stencil name.** No fill. On thin rings the perk name is sprayed through stencil letters along the arc; lobes get the picto sprayed in the
   talent colour through the stencil (no black). Quiet and legible; the name does the telling. New talent: a string and a colour, nothing drawn.
3. **Splat.** One paint splat in the talent colour, pushed to one side so it spills over the ink outline and does not fill the segment, with
   streaks ending in drops, spatter and drips; white stencil picto on it. Thin rings get a long splat along the arc. Most energetic, least tidy; the
   outline reads as the slot and the splat as the "taken" mark. New talent: colour, rotation seed and flip, picked from a small splat atlas.
4. **Ink doodle.** No paint fill. The picto is drawn big in ballpoint (doubled outline, hatching and cross-hatching for shading, scribbled solid
   details) over a highlighter swipe in the talent colour. Stays closest to the empty-slot look, so a filled talent is a drawing, not a sticker. New
   talent: an automatic trace of the picto plus a hatch pass; no hand work, but it only looks good if the trace is seeded and checked per picto.
5. **Action scene.** Lobes only: a ballpoint sketch of what the talent does (hand lighting a short fuse, a new face joining a crowd, a hand holding
   the pointer still, a shield cracked by a bolt) under a loose watercolour wash with a darker rim, plus a small stencil picto tag on a paper-white spray
   patch. Thin rings fall back to idea 2. Most story per talent but the most work: each talent needs a hand-made stroke list (sketch quality here).
6. **Graffiti tag.** The name as a paint-marker tag (marker font, dark outline, two-tone fill with streaks, white shine line) with drips, sized to
   fill the segment, the small stencil picto as the dot next to it. On thin rings the tag is bent along the arc. Loud and legible, the name is the
   art. New talent: a string and a colour; long names split into two lines on lobes. Core and small lobes get small text.
7. **Margin note (my idea).** As if a player annotated the page: the picto sprayed through a stencil with a tight halo, the name handwritten in
   ballpoint and circled, an arrow from the name to the picto, and on thin rings the handwritten name along the arc with a scribble underline and a
   small sprayed picto before it. The only idea that shows the ballpoint and the spray as two separate acts; quietest at 1x. New talent: a string,
   a colour and a seed.

Honest notes from the 1x look: ideas 1, 3, 6 read best at game size; 4 and 7 are quiet and need a darker pen or bigger writing in Godot; 5's core
sketch is too dense at 92 ref px (use a simpler scene there); drips in 1 and 6 are the part most likely to look digital, they want a baked drip
atlas with real variation. The stencil font in the mockup is the Windows STENCIL face, and idea 7 uses Ink Free; Godot needs open-licence
equivalents (a stencil face and a handwriting face) before any of this ships.


# NF17 - looks 1+2 and 1+6 on the ballpoint wheel (2026-12-10)

Sheet `D:/rc_tmp/critic/nf17/sheet.png` (A | B; per look: all-filled and half-empty wheel at 1x in colour (a) | (b), then 2x crops of a lobe, the core and a thin
ring for (a) and (b)); grids `nf17/grid_A.png`, `grid_B.png` (all 15 talents, 1x: hardest thin ring = ring 1, shortest arc, and a lobe, colour (a) left, (b) right);
`nf17/fit.txt` (15 talents x 6 thin slots x stencil/marker: lines, scale, inside-fraction; all 180 rows 100 % inside the slot). Generator in fw1
`tools/art_pipeline/fourwedge/nf17_lib.py`, `nf17_run.py` (`python nf17_run.py -j 5`, about 3 min, Edge only for pictos, cached), `nf17_sheet.py`.

- Geometry: the game's w2 layout from nf14 (core r46; lobes r54-150, 3 x 114 deg; thin rings r156-200 and r206-250; 6 deg gaps; 5 % inset). Ink outlines only,
  the NF16 tick marks / extra divider lines are gone. Fonts: Anton (stencil letters), Permanent Marker (graffiti), IBM Plex Sans Condensed (sheet labels); all from assets/fonts.
- Colours: (a) violet family spray with cyan or pink overspray (alternates by talent id); (b) DV8 three-colour mottle per talent (`PAL_B`, 15 triples). Option (a) letters are darkened so they read on cream.
- Word fitting (rule, not by hand): the name block (one line; two lines if it has a space or is 8+ letters, two lines only if the scale gains 15 %) is bent along the slot's arc,
  upright on the lower half (flip when 90 < mid < 270), then shrunk 3 % at a time until every pixel sits inside the slot polygon eroded by 4 px (stencil) / 8 px (tag, room for the outline).
  Drips are cut where they would leave the slot grown by 14 px (so at most a little past the ink line, never into a neighbour). All 15 names fit on one line on every thin slot; none needed stacking
  (ring-1 text is 36-40 px tall native, 18-20 px at 1x). Pictos are shrunk to sit inside lobe / core with a 6 px margin (largest shrink 0.85 in the lobes).
- Stencil letters: Anton per glyph, bridges cut by the tool: every glyph with a counter gets a narrow vertical bridge above the counter; round letters (O, Q) also below. R / A / P / B / D keep the lower stroke solid
  because two bridges made R read as H at 1x. Letters are sharp-edged; only the speckle halo is soft.

How Godot builds each (cost per new talent):
- Inner slots (both looks): baked per-talent texture (spray fill + bubbles + drips + black stencil picto), same pipeline as the DV8 field art; the ink outline stays one shared layer on top. New talent: picto (exists), palette triple, seed. About zero art work.
  Spray texture = one tiling noise + speckle atlas shared by all; drip atlas = 12 baked drip strips (width, length, bead) picked by seed and clipped to the slot by a mask.
- Look A names: per-talent baked strip (stencil-cut Anton text, spray mask) bent by a polar shader (uv x -> angle, uv y -> radius, flip on the lower half), or text drawn to a SubViewport at build time. New talent: a string. Bridge cuts need the cut rule above (or a hand-cut stencil font, none in the repo).
- Look B names: baked per-talent strip (Permanent Marker, outline, shine, drips from the drip atlas) through the same polar shader; the outline / shine are a shader on the text alpha, so a new talent is a string, a palette and a seed. Cost is the baking step either way; the polar shader is shared.
- Open: option (a) cyan / pink overspray is a second spray pass, one extra draw per slot.
