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

# NF18 - names on painted thin rings, coloured by combat family (2026-12-10)

Sheet `D:/rc_tmp/critic/nf18/sheet.png` (A | B: full and half-empty wheel at 1x, 2x crops of a lobe and a thin ring per family, family table); grids `nf18/grid_A.png`, `grid_B.png`
(all 15 names at 1x on the tightest thin slot r1_2 and on the steep lower-right slot r1_0); `nf18/fit.txt` (180 rows, all 100 % inside the slot, none under 14 px line height at 1x).
Generator fw1 `tools/art_pipeline/fourwedge/nf18_lib.py`, `nf18_run.py`, `nf18_sheet.py` (`python nf18_run.py -j 5`, about 8 min).

- Every slot is a DV8 spray fill in its family colour (mottle of hue0 +38 % white / hue0 / hue0 -10 % black, second family hue as overspray, bubbles, speckle, drips past the ink line). Violet and per-talent multicolour are gone.
- Family table (proposed; printed on the sheet): ATTACK AFTER CHAINB FAR REDLINE SHORTF; DEFEND FRESH (no talent is pure block; closest fit, extra health); HEAL TRANSF (borderline ATTACK) DEEP; STATUS BADW WARM REFIT STEADY RETOOL NECRO HANDOFF. DEFEND and HEAL have few talents.
- Contrast: dark #0b0a10 vs paint tones is 4.5 / 10.2 / 11.3 / 4.4 (ATTACK / DEFEND / HEAL / STATUS, worst tone); white would be 2.4 / 1.4 / 1.3 / 2.2. So dark ink on all four. Look B: pale family-tinted fill, dark outline + shadow.
- Fixes: stencil slits (A: slit through the left end of the crossbar, apex whole; R P B D: horizontal slit through the right of the bowl; O Q bridge above and below), so A and R no longer read as N / H.
  Orientation: flip follows the word's centre angle; text is bent on a flatter virtual arc (radius raised) so no letter ends steeper than 80 degrees from upright.
- Limit, not solved: the lower-right (mid 120) and upper-left (mid 300) thin slots still read upward at about 60 degrees (-60 centre, ends up to -80). Reading top-down there would be upside down (120 degrees),
  and flatter text does not fit the 44 px band at a legible size. Flag for the designer; one option is a larger LIM trade (smaller names) or names only on the top / bottom / right-upper slots.
- Godot: same bake as NF17 (per-talent strip through a polar shader); the family hue comes from the talent's family, one palette per family.


# NF20 - hue variation in the talent wheel spray (2026-12-10)

Sheet `D:/rc_tmp/critic/nf20/sheet.png` (NF19 | A | B | C; per column all-filled and half-empty wheel at 0.5x of native, then 2x-game crops of a lobe and a thin ring per family: ATTACK, DEFEND, HEAL, STATUS lobe; ATTACK, DEFEND, HEAL, STATUS ring).
Generator fw1 `tools/art_pipeline/fourwedge/nf20_lib.py`, `nf20_run.py`, `nf20_sheet.py` (`python nf20_run.py -j 6`, about 4 min). Baseline column = same renderer with the NF18 paint (NF18 per-talent seeds), so only the paint differs. All hues are the family's own WHUE hues; C flecks / clash drip use other families' hues. Seeded per slot + talent.

- A two-tone drift: hue 1 mottle fading to hue 2 along a seeded direction across the slot (noise-wobbled), overspray halo in hue 2. Cleanest, family still reads at 1x.
- B layered blotches: hue 1 coat + 1-2 ragged splotches (hues 2, 3) + speckle (hues 3 / 4, 1-3 px) + drips picking hue 1..4 per drip. Busiest at close range; ATTACK lobes with two splotches get close to 50 % non-red at 1x (hue 1 is still the largest area but weakest of the three).
- C loud: B + 4-6 neon splats / streaks per slot from other families' hues on the slot edge (cross the ink line, under names / pictos) + one drip per wheel in the opposite family's hue 1 (ATTACK-HEAL, DEFEND-STATUS). Flecks are small at 1x; the wheel reads as B with confetti.
- Legibility: all 15-name checks done on the four crop rings (CHAIN BLAST, FRESH RECRUIT, TRANSFUSION, BAD WIRING) and the 4 wheel-level rings: names read on every family in every variant (pale fill + dark outline is unaffected). Pictos read in all; the pink / magenta cut lines on the shield lose a little where a magenta splotch sits under them (B, C ATTACK lobe). Not checked: all 15 talents on every slot (only the NF18 layouts 1-3).
- Kit cost for Godot: A: still 4 x 10 baked fills (the drift is baked into each fill, direction seeded by slot + family); drips tint from the fill as now, no change. B: still 4 x 10 baked fills (splotches + speckle baked in, a little larger png alpha); drips need a per-drip hue in the json (one new field `tint`, hue 1..4 of the family), otherwise unchanged. C: B + a fleck overlay per filled slot (10 slot decals shared by all families, tinted at runtime from the WHUE list, or one random splat atlas stamped by seed, drawn between fills and names) + the clash drip (one `tint` override on one drip). Per-talent variation inside a family would need per-talent fills (15 x slots) in A / B; not needed since seeds are by slot + family.


# NF21 - spray C blended like the combat wedges (2026-12-10)

Sheet `D:/rc_tmp/critic/nf21/sheet.png` (NF20 C | NF21 C-blended, both layouts at 400 px; row of three combat wedges from refs/wheel/idle_clean.png next to NF20 / NF21 lobes at game scale; 1.5x-game crops of a lobe and a thin ring per family). Generator fw1 `tools/art_pipeline/fourwedge/nf21_lib.py`, `nf21_run.py` (`-j 3`, about 1 min), `nf21_sheet.py`.
- Method = PAINT_RECIPE 3.1-3.3 scaled by sqrt(slot area) / 140 (wedge bbox): 6 main blobs in hue 1 shades (white 38 % / black 22 % / plain), 4 accent blobs in hues 2..4 (radius 16-42 x scale, alpha .55-.85), each group composited then blurred (sigma 16 x scale, min 3.5), accents modulated by fbm so the lobes are ragged; clipped by the sprayed slot edge, no disc edge anywhere. Plus 3 splat clusters (12 discs, recipe distribution) on the slot edge and specks (recipe mix, count 46 x area / wedge area x 0.5). NF20 C flecks over the ink line and the one clash drip are unchanged.
- Hue 1 stays dominant (6 main blobs + base coat); ATTACK lobes still read red-pink with orange / magenta melting in. Soft clouds now overlap and mix (orange to pink, cyan to blue) instead of sitting on top.
- Legibility: names (pale fill + dark outline) unaffected on all four crop rings. Pictos read; the thin pink / cyan cut lines on the shield and bust lose a little where a same-hue cloud sits under them (ATTACK lobe, DEFEND lobe). White-ringed specks are a bit busy on thin rings at 2x; reduce count if needed.
- Kit cost vs NF20 C: unchanged in structure, still 4 x 10 baked fills (clouds baked in) + the fleck layer + clash `tint` on one drip; fills are smoother (less alpha detail than B/C discs) so png size drops slightly. The specks and the 3 splat clusters per slot are baked into the fill (no runtime layer needed); only the flecks crossing the ink line stay a separate overlay.


# NF23 - NULL wedge look for the netrun combat wheel (2026-12-10)

Sheet `D:/rc_tmp/critic/nf23/sheet.png` (A | B: idle_clean wheel box at 1x with ours wedge 0, an ATTACK, turned NULL and the other wedges unchanged; native 2x crops of the NULL wedge beside ours ATTACK wedge 6; hues). Designer words (relayed): disabled, does nothing, lavender and gray, circle-slash icon, not cleansable.
Generator fw1 `tools/art_pipeline/fourwedge/nf23.js` (page override: NULL swaps hues / icon / spray knobs for one wedge, no value, no zz), `nf23_lib.py`, `nf23_run.py` (about 10 s), `nf23_kit.py`, `nf23_sheet.py`, `nf23_cdp_frames.mjs` (copy of wv1's frame driver with a clip scale). Kit candidates: fw1 `tools/art_pipeline/fourwedge/nf23_kit/<A|B>/` (`whue_NULL.json`, `refs/icons/svg/wedge_NULL_ink.svg`, `png1x/` 128, `png2x/` 256, `refs/textures/mist_NULL.png`, `@2x`, `mist_NULL.json`). Not in art-pass refs.
- Icon: circle-slash, ring r 38 / 27 plus a 45 degree bar 11 wide, one solid stencil piece (two holes), centred like the shield / plus, drawn at 104 (as the non-ATTACK icons), sprayed through spray14 like them. No bridges needed.
- A muted spray: PAINT_RECIPE stack as is. WHUE NULL #8f86ad #a59db9 #7f7c92 #9890b2 (lavender base, lighter lavender, gray, dim lavender); 8 blobs (main share .75), 20 specks, half the drips, 60 % under-splat. Icon ink #2e2a42 (a little soft, reads as dimmed), mist as the others. Still looks like paint, quiet.
- B primer coat: WHUE NULL #8b8899 #948fa3 #84828f #8f8aa0 (all within a few percent of one gray-lavender); 2 blobs, 6 specks, grain alpha .70, no drips, 25 % under-splat, icon full ink #0b0a10. Flat and dry; the most dead. Icon contrast is stronger than A.
- Both: no red anywhere, no neon, no sticker or chip; the four real types and all other wedges are byte-identical to the baseline (per-wedge seeds). The wedge reads as a gray hole in the colour ring next to the bright types; buff tags (AMP, x2, LATE) stay as the engine draws them (not part of this item).
- Godot: NULL is a fifth entry of WHUE with its own mist and category icon; the paint knobs (blob count, speck count, grain alpha, splat and drip scale) are per type in a config, not new code paths. The value number is not drawn, as for a jammed wedge (`jam` path), but the icon fill stays ink (jam's #3a3a44 would read as a different state). Not decided: whether a NULL wedge keeps its hp loop and status stickers (kept here).
- Limit: only wedge 0 of one layout was drawn; ours HEAL / DEFEND / STATUS wedges turned NULL use the same hues and icon (type-independent), not rendered.


# NF27 - fight header + SEND IT forecast legend (audit S6, 2026-12-11)

Sheet `D:/rc_tmp/critic/nf27/sheet.png` (today | A | B | C; per column the 1280x720 composite, a 2x crop of the header, a 2x crop of the legend; also `frame_A|B|C.png` 1280x720 and `frame_B_rest.png`). Generator fw1 `tools/art_pipeline/fourwedge/nf27_lib.py`, `nf27_run.py` (PIL only, seconds). Capture = `D:/rc_tmp/fwb40/null_wedge.png`; today's text boxes are painted out first. Fields kept: rack name, turn, corp wedge count, signature; legend keeps the four samples. Colours: orange = yours, cyan = corp, white = hits; red only on the CORRODE tag (same red tag the wheel uses).
- A stickers: rack name = big Anton die-cut sticker, tilted; TURN = clock picto + number, CORP WEDGES = 6-arc ring picto + number (two dark number chips with white die-cut edge); signature = the wheel's red status tag with a drip picto. Legend: permanent small dark card, four grease-pen arrow samples (the wheel's arrow, same colour) + ONE Marker word each (YOU / CORP / HITS / HELPS); HITS gets a burst, HELPS a shield + plus. Words 17 px at 1x, read at a glance.
- B taped label: torn paper strip with two tape pieces, rack name in Permanent Marker, TURN / CORP words small with grease-pen numbers circled; CORRODE as a crooked red rubber stamp under it. Legend: HOVER ONLY (shown while the mouse is on SEND IT, where PTF1 already draws the whole forecast); a taped index card, four arrow samples with the word under and a picto; arrow for HITS is dark ink on the paper (white vanishes). At rest the corner is empty (`frame_B_rest.png`). Marker at 25 px is the least legible name; digits in circles read well.
- C no plate, no words: rack name straight on the wall as big pale Anton (cyan glow), TURN = tear-off calendar tab with clock + number, CORP = ring with the number inside, CORRODE on a hazard-tape strip. Legend wordless: tail picto (whose: orange / cyan wedge slice, corp tower) - arrow - head picto (what lands: plus, burst, shield + plus). Always on, quietest; needs the player to learn four pictos (no label anywhere).
- Needs (Godot): fonts only Anton, PermanentMarker, ShareTechMono / IBMPlexSansCondensed from assets/fonts. A: die-cut sticker stylebox (white border + shadow) shared with the other stickers, 3 pictos (clock, 6-arc ring, drip), arrow sample = the wheel's arrow stroke drawn by the PencilSet, burst + shield + plus pictos. B: paper strip + 2 tape png (or drawn), stamp frame, hover toggle on the SEND IT mouse-over, circle scribble drawn by PencilSet. C: calendar tab and hazard strip pngs, ring picto, tower picto, wedge-slice picto, plus / burst / shield pictos. Pictos are flat one-colour shapes, drawn here in PIL; SVG / png icons to be made per direction when one is chosen.
- Not checked: other rack names (longer than STERILE FIELD may overflow A / C widths; B shrinks), signatures other than CORRODE (colour per status), real Godot render.
