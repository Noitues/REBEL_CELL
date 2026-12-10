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
