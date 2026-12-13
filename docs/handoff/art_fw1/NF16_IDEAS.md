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


# NF26 - workshop weapon cards, less text (2026-12-11)

Sheet `D:/rc_tmp/critic/nf26/sheet.png` (today | A | B | C; the five cards on the 0049 capture frame at 1x, below 2x crops of TESLA COIL and BARRICADE per column; full frames `frame_<today|A|B|C>.png` beside it). Generator fw1 `tools/art_pipeline/workshop/nf26_lib.py`, `nf26_dirs.py`, `nf26_run.py` (PIL only, about 15 s). Cards: TESLA COIL, BREACH SHOTGUN, LANE GUN (replaces the 2nd Tesla; shows the ROW shape), MINE, BARRICADE. Card chrome (band, header, bars, tags) is a redraw of the capture, not the Godot view; icons are placeholder pictograms.
Source of rules: port-campaign-b `content/b/weapon/*.tres` + `content/b/device/*.tres` (text, shots, damage, reach, shape, wall, family flags), bars from `b_weapons_screen.gd` (6 steps, 12x8 cells). All 5 cards use the real numbers.

## 1. Inventory (45 weapons / 11 devices; what a picture can carry)
- Plain stat weapons, text fully carried by numbers: SMG 3x1 r1, Suppressed Pistol, Drone Swarm, Rail Rifle, Monoblade ("point-blank"), Marksman (quiet, LONG band).  Picture: pips only; SILENT / AUTO = tag sticker.
- Splash (hits every unit on the cell): Grenade Launcher, Flamer, Flak, Slick Grenade (+ slows), Mortar (DIAMOND r5). Picture: blast cell shaded 1x1 or diamond; "slow" = snail / skip arrow.
- Shaped reach: Lane Gun (ROW r5, any path), Pulse Beam (ROW r6, ignores armor), Mortar and Strike Marker (DIAMOND r5). Picture: reach grid, the shape IS the info.
- Chain / pierce / ramp: Tesla (arc to nearest other within 2), Gauss (also hits unit behind, passes shields), Prism (+1 per hit up to +4), Micro-Missile Pod (one missile per different unit), Worm (corrupt passes on death), Cryo (slow, then freeze). Picture: arc line, line through two dots, stair of ticks, split arrows, hop arrow, snowflake x2.
- Condition bonuses: Overload Coil (x2 on JAMMED), Crossroads (+3 on CROSSING), Long Rifle (toughest unit), Bounty Carbine (+1 credit per kill). Picture: small target glyph with the condition (jam chip, cross cell, big unit, coin).
- Control / disrupt: Jammer (jams 2, skip move), Arc Disruptor (robot / vehicle disabled, shield emptied), Sonic (aura, stuns RANGED), Strike Marker (delayed, cell shows a charge). Picture: skip arrow, plug, wave rings, clock + cell.
- BUILD weapons (barricade with hp): Barrier 6, Bulwark 10, Razor Wire 2 (+2 to smashers), Nail Gun 3 + 2 shots, Shaped Charge 3 hp + blast 4, Thermite trap (burn). Picture: wall tile + hp number; spikes / blast = small extra glyph.
- Class change: BRAWLER + Breach Shotgun = BREACHER (also AUTO + TECH on Lane Gun: HACKER bonus). Picture: figure + gun = figure sticker; cannot be said by a grid, needs a class chip.
- Devices (no dmg / shots / reach): Mine (8 centre ignores armor, 3 within 1 cell any path, one use, 2x on Tar-slowed), Shock Fence (4 every crossing, all raid), Tar (skip 2 moves), Barricade (6 hp, blocks every path through the cell, +1 armor vs suppression, hp kept), Gate (sends units to longest path), Lure, Decoy, Sentry, Beacon / Mast (+1 dmg / reach within 2), Repair Drone (mends 1 / tick). Picture: placement (ROAD cell vs BESIDE the road) as the grid, numbers on the cells.
- Not carried by any picture here: placement rule "more than 0 cells past the front (other devices: 2)", "drones fly over", partner / build hints (WIDE, KILLZONE ...), rarity "auction or relic", star-3 / star-4 riders. These go to the hover.
- Hover: every card gets a small "?" disc (top right of the header); hover / focus shows today's full text unchanged, so nothing is lost. The 3 directions only change the face.

## 2. Directions (rule words per card, excluding names, stat labels, numbers)
- A diagram card: a 7x5 mini grid (road = grey cells, reach = band tint, gun = white box, enemies = red dots, yellow = shot / arc) left, three number chips right (DMG, SHOTS, REACH / ROW; devices: 8 / 3 / uses, or hp / paths / armor), one short caps line. Words: TESLA 5, SHOTGUN 3, LANE GUN 4, MINE 4, BARRICADE 5. Reach, shape, blast, arc and "any path" are drawn; Tesla square r2, shotgun 3x3, lane row, mine 3x3 on a crossing, barricade on a crossing with X on both paths.
- B stat stickers: round pips (filled = band colour + white ring) with a big number, then 2 paper stickers on one line (keyword + small glyph, slight tilt, drop shadow); devices swap the pips for two big number stickers. Words: TESLA 6 (ARCS +1 UNIT, WITHIN 2), SHOTGUN 3 (SHORT, BRAWLER > BREACHER), LANE GUN 3 (ROW, ANY PATH), MINE 6 (8 FIRST, 3 AROUND, ON ROAD, ONE USE), BARRICADE 6 (6 HP, 2 PATHS, ON ROAD, BLOCKS). Cleanest and cheapest; least "how it works".
- C grease-pen strip: 3 hand-drawn panels (where it stands / what it does / result) in off-white, red enemies, band colour accents, a marker caption and a one-line stat scrawl. Words: TESLA 5, SHOTGUN 3, LANE GUN 4, MINE 6, BARRICADE 5. Best story (e.g. BRAWLER + gun = BREACHER as two stick figures), busiest; at 1x the panels are small, the caption and numbers carry.
- Could not be pictured well: BRAWLER = BREACHER class change in A (text only "BRAWLER + IT = BREACHER", no class art); Barricade "+1 armor vs suppression" (a number chip only, no picture); the placement-distance rules for devices (hover).
- Assumptions: LANE GUN band colour (teal for AUTO) is my guess; the Godot view colours by family. Price tags are the capture's, pasted.

## 3. New icons / stickers per direction (all as sticker-style art, no holo)
- A: grid cell set (empty, road, reach tint, gun, enemy dot, wall tile, mine tile), arc zigzag, blast cone, shot tick, "?" hover disc; number-chip font style (Anton).
- B: round pip (filled, empty), paper sticker plate (3 fills: paper, yellow, orange), big-number sticker plate, glyphs: bolt, row, road tile, one-use pin, X block, brawler arrow; "?" disc.
- C: grease-pen panel frame, stick figure (+ hat variant for BREACHER), gun box, enemy blob, road stroke, arrow, X mark, bolt zigzag, dashed reach ring; Permanent Marker caption; "?" disc.
- Godot cost: A and B are drawn from a few data fields (reach shape, shots, dmg, keywords) by a view, no per-card art; C needs one hand-drawn strip per card (about 56 weapons + devices) or a generator like this one.

## NF25 (2026-12-11): the rest of the talent wheel + tray / ghost / lit target
Sheet: D:/rc_tmp/critic/nf25/sheet.png. Generator: fw1 tools/art_pipeline/fourwedge/nf25_* (data in nf25_data.py, rows from the port config w2_talents). Kit candidates (not in the kit refs): D:/rc_tmp/critic/nf25/kit/{picto,names,nf25_additions.json} (same format as talent_wheel_look.json pictos / names / talents).
- 58 talents of the wheel2 pool are not kit talents: 46 own pictos (12 signatures, 34 majors/minors) + 12 CROSS-TRAINED (CT_<sig>: signature picto + half-disc badge, kit name "XT <signature>", font ~22 px vs 28+ for the 15). Proposed families (2A rules): ATTACK 25, DEFEND 8, HEAL 15, STATUS 10.
- Unsure (energy / draw / cost / targeting = economy or trick?): COMBO, OVERSEER, HOLSTER, W_RELAY, W_TRIGGER, TRAINER, HEAD (HEAL vs STATUS / ATTACK); RANGEFINDER, SCOPE, REACH (STATUS vs ATTACK); SHOT, W_WRECK (ATTACK vs other); W_GHOST (DEFEND vs STATUS). Their CT copies follow.
- Weak pictos to redo if kept: W_TRIGGER, W_TRACER, W_EDGE, W_PATCH.
- Today (code read, port-campaign-b talent_wheel_view.gd): tray / ghost stay the old sticker kit (tag colour body, 0.5 / 0.8 of wheel, no name, ghost follows the mouse); lit = CELL_ACID polygon alpha 0.28 over the slot. The 58 have no kit art so they also draw as old stickers on the wheel.
- Looks: tray A die-cut sprayed sticker (paper rim, ballpoint cut line) | B loose spray tag with drips; ghost A translucent spray + dashed ballpoint + 50% picto | B ink hatch + ballpoint picto on paper knockout; lit A pen re-trace thicker | B acid highlighter wash.

# NF29 - workshop weapon cards as die-cut stickers (2026-12-11)

Sheet `D:/rc_tmp/critic/nf29/sheet.png`: combat reference | NF26 A | V1 | V2 (five cards on the 0049 frame at 1x, 2x crops of TESLA COIL + BARRICADE, row of all 7 family shapes below). Also `frame_V1.png`, `frame_V2.png`, `families.png`. Generator fw1 `tools/art_pipeline/workshop/nf29_lib.py`, `nf29_run.py` (PIL, imports nf26_lib). Pictograms, price tags and the slot backdrop are placeholders from NF26 / the capture.
- Reference finding: on the combat cards the die-cut silhouette follows the card KIND (NOW = shield, POWER = ring, clover = 4 leaves, SPIKE = burst, AMP = box), colour = family, big outlined number, tilted title with a paper rim. Weapons copy this: silhouette per weapon family.
- Families (from `type_tags` in port-campaign-b content/b/weapon, plus devices): TECH chip (chamfer + pin teeth), HEAVY riveted shield (long taper), AUTO film strip (rounded slab), SILENT lozenge (superellipse), EXPLOSIVE starburst (16 spikes), BUILD crenellated wall tile, DEVICE amp box (carry handle). RAMP is rare: use TECH. Two-tag weapons (HEAVY+TECH, AUTO+TECH) take the FIRST-listed (primary) shape; second tag = small chip. Colours: TECH b044ff, HEAVY ff8a1a, AUTO 2fb8a8 (NF26 values), SILENT e8579b, EXPLOSIVE ef3d2f, BUILD 3f86d6, DEVICE 5fa52a (last three mine, unruled).
- Card = halftone body + paper rim + ink keyline + shadow; picto in a white ring disc top left; family word + rarity top right (marker); tilted yellow title; diagram; 3 number badges (Anton white, ink stroke, paper rim, marker label); caption <= 5 words on the body (marker, rim); price tag untouched; "?" disc kept. No holo.
- V1 diagram as grease pen straight on the body: road = ink slab, reach = white wash, pen squares, red units. Reads busy: the grid fights the halftone and the label / badge column. V2 diagram on a taped paper inset (rot -1.6 deg, two tape strips): paper keeps the grid clean, family-tinted reach, same grammar. Recommend V2 (legibility on all 7 body colours incl. yellow-ish / pink; the paper+tape matches the combat paper rim and the existing sticker language). Cost: one more tape / paper layer.
- Honest weaknesses: caption text on the body is small (8.5 px) at 1x; TECH pin teeth and the burst are busy at 1x; silhouettes differ clearly at 1x only for HEAVY, SILENT, EXPLOSIVE, BUILD, DEVICE (TECH vs AUTO are both near-rectangles); BARRICADE and MINE share DEVICE. Content area is the same rectangle for all shapes (shape only changes the rim), so the layout stays one template.

## Port needs
1. Shape SVGs per family (7, 178x228 frame, polygon + rim path; or one `family -> die_cut path` table in port data: paths are in nf29_lib.shape()), plus halftone body fill texture (the existing card_halftone tiles) and the shadow / paper rim / ink keyline recipe of the combat sticker (same as kit die_cut + sticker_body roles).
2. Family colour table (7) in config; title colour yellow ffe14a as combat title colours.
3. Diagram grammar (all drawn from data, no per-card art): cell (empty / road / reach tint), unit (red dot, X for blocked), gun (white box + family dot), shot (yellow ticks along the row), arc (zigzag between two units, yellow), blast (cone triangle from gun, or whole-cell shade, number on cell for mine), path (road slabs: row = one line, crossing = cross; wall tile with brick lines + X on each path), chain / pierce later (line through two dots, stair of ticks, snowflake x2 per NF26 inventory). Data needed per weapon: reach shape (row / square / diamond / cells), shots, damage, a symbol key.
4. Number badge style (Anton 21 white, ink 1.6 stroke, paper rim, Permanent Marker 8 label tilted -4), picto ring disc, paper inset + tape strip (2 pieces), caption label style, "?" disc.
5. Cost: view code, one `Control` per sticker drawn from a family table; no new per-card art.

## NF31 (2026-12-11): talent wheel tray 4A, drag 5, highlight 6B
- Generator: fw1 tools/art_pipeline/fourwedge/nf31_sheet.py (imports nf25_sheet / nf25_lib). Sheet D:/rc_tmp/critic/nf31/sheet.png (frames major / minor, 2x crops).
- Tray: MAJOR = name sticker (die-cut, family spray, marker name, no picto) + a separate 84 px picto sticker (die-cut, ink stencil picto) tilted +7 deg, taped (masking tape on its top-left corner), overlapping the name sticker's left end by ~20 px. MINOR = NF25 A sticker unchanged.
- Drag: MAJOR holds the stencil cut = manila card 290x252 native with a chamfered corner, the picto cut through it (holes), shaded cut edge, ballpoint ticks + dashed guide; the family spray of the target shows through the holes. MINOR holds its tray sticker at 1.35x, tilted -4 deg, drop shadow. Both centred on the target slot, clamped to the frame.
- Highlight: acid #D4FF00 multiply scribble, 6-9 zig-zag strokes per slot along one slant (28-62 deg, sign random), stroke width 30-38 native, pitch 0.88 of the width (gaps stay), a stroke per few stops short, ends overshoot the slot by 0-24 px, wobble per stroke, 62-78% alpha with streaks; overlaps darker by multiply, so ink and names stay readable. Invalid slots plain. No red.
- Kit plan (candidates only): per-slot BAKED scribble is rejected (10 slots x 2-3 variants, pixel-fixed, fights the wheel's per-slot lit state); pick a STROKE RECIPE in the port: per slot polygon -> params {angle, width, pitch, overshoot, gap_every, seed} computed from a hash of the slot id (deterministic), drawn as polylines with a streak noise texture (one tileable 256 px `highlight_streak.png`), blend multiply. Files: talent_wheel/tray/major_name.png (9-patch, family tint at runtime), tray/picto_sticker.png (rim + shadow), tray/tape.png (1 strip, rotated -38), drag/stencil_card.png (card with mottle + edge shade, holes made at runtime from the picto stencil mask `st` via a shader or per-talent baked 'stencil_cut/<ID>.png', 15+58 files at 1x; runtime shader preferred), drag/ticks.png. Params: sticker 212x74 / 84 px, rim 7, tape 46x17, overlap 20, stencil card 290x252, drag scale 1.35 (minor).


## NF33 (2026-12-11): workshop weapon cards as silhouette stickers
Sheet `D:/rc_tmp/critic/nf33/sheet.png` (combat reference | NF29 V2 | NF33 frame A: TESLA COIL, BREACH SHOTGUN, LANE GUN, MINE, BARRICADE, SUPPRESSOR | NF33 frame B: GRENADE, BULWARK + hover / selected / can't-afford; 2x crops of TESLA, SHOTGUN, MINE and the three states). Also `frame_A.png`, `frame_B.png`. Generator fw1 `tools/art_pipeline/workshop/nf33_lib.py`, `nf33_run.py` (PIL, imports nf29_lib / nf26_lib). Same 178x228 slot as today, no slot change: the sticker floats in the slot, the dark slot panel stays behind it.
- Silhouette = the object: TESLA COIL tower with orb and two side electrode bulbs; BREACH SHOTGUN stocked double barrel (-11 deg); LANE GUN long gun with a drum magazine and lane chevrons at the muzzle (horizontal, so TECH tower vs AUTO strip differ at a glance); MINE spiked disc with a dome; BARRICADE hazard-topped brick slab on two legs; SUPPRESSOR tilted baffled tube (-34 deg); GRENADE pineapple with lever and pin ring; BULWARK battlemented rampart.
- Anatomy: big DMG number (devices: first number) outlined like combat, on the largest flat (orb, receiver, drum, dome, left of slab); SHOTS / REACH as two small round badges with a marker label under; yellow ffe14a name on a tilted rimmed banner (auto-shrinks to 158 px); grid diagram (NF26 A grammar, PAL2) on a taped paper tag stuck over the bottom-left corner; chip "FAMILY . RARITY" top-left; "?" disc top-right; price tag as today bottom-right. Thick paper rim 4.6 px + ink keyline + drop shadow + halftone, as combat.
- Colours: NF29's, except EXPLOSIVE = `ffd21f` (the SPIKE yellow of the combat palette, sampled from refs/cards/SPIKE.png), no red. Title yellow keeps its ink stroke and paper rim so it still reads on the yellow body.
- States: HOVER = lifted 7 px, bigger softer shadow. SELECTED = lift + acid `d4ff00` outline (the existing CELL_ACID). CAN'T AFFORD = body desaturated to grey-violet, and a yellow / ink hazard paper strip "NEED 4 CREDITS" across the upper body (same meaning as today's red text, no new red; the red `$4` price tag art is unchanged).
- Silhouette count (item 3): recommend per weapon KIND, not per weapon. 56 svgs = 56 hand-drawn outlines to keep readable, with only a few distinguishable at 1x. About 14 kind shapes: tower, shotgun, pistol, rifle / drum gun, SMG, tube (suppressor / launcher), grenade, bomb, mine disc, wall slab, rampart, box / crate device, trap / plate device, plus 1 generic fallback. Each weapon picks a kind + family colour, and a small glyph on the body (reuse the 5 picto kit shapes) tells siblings apart; reserve unique silhouettes for 6 to 8 hero weapons (TESLA COIL, MINE, ...). Port = `kind -> polygon parts + cuts + number / badge / banner anchors` table (see the `Sil` records in nf33_lib.py: all anchors are data), plus a `family -> colour` table, drawn by one Control with the halftone / rim / shadow recipe from the combat die-cut.
- Weak cards (honest): BREACH SHOTGUN still reads as a slab / pistol at 1x (barrel gap is a 3 px cut, stock hidden behind the banner); LANE GUN drum merges with the body colour and its muzzle touches the slot edge; BARRICADE legs are mostly hidden by banner + tag; TESLA COIL base plinth is covered by the tag; the 7.5 px badge labels (SHOTS / REACH) are small at 1x; SUPPRESSOR number sits on a tilted tube (legible, but the badge pair crowds it); at 1x all text on a body is busier than the combat cards (they have no labels).
- Port needs: the kind table above; tape + paper tag + diagram grammar from NF29; a lift / glow / grey variant of the die-cut shader; hazard strip texture (8 px stripe tile); badge disc. No new fonts.

## NF34 (2026-12-11): workshop weapon cards, refined silhouettes + kit
Sheet `D:/rc_tmp/critic/nf34/sheet.png` (NF33 | NF34 A states | NF34 B, the 14 kinds, all 44 cards at 1x from the kit). Kit `docs/handoff/art_fw1/port/refs/workshop/` (README section "NF34 workshop weapon cards"), compositor + check `tools/art_pipeline/port_export/export_nf34.py`; generator fw1 `tools/art_pipeline/workshop/nf34_*`.
- Refined: all silhouettes sit in y <= 142 and every text block (name banner, taped diagram tag, badges, price) is below it, so nothing covers a shape part (check: 0 overlap tag / badges / price, banner <= 2 %). Tesla = toroid + stacked coil rings + two electrodes; shotgun = stock + receiver + barrel + magazine tube + dark pump; drum gun = receiver + stock + dark drum; plus rifle, pistol (with can), cannon on bipod, emitter (ring lens), launcher tube, dagger, pineapple, C4 brick, mine, wall slab, device crate. Separate parts read by tone patches.
- No panel: sticker on the backdrop with its own shadow; states rest / hover (lift 7) / selected (acid outline on the rim) / can't afford (grey + hazard strip, no red).
- SHOTS / REACH: pictos instead of words (README says why); damage / hp / skip number is the big one with a small picto disc.
- 14 kinds, members: TOWER 3 (tesla, coil, mast), SHOTGUN 1, RIFLE 4, PISTOL 1, CANNON 3, EMITTER 8, TUBE 3, BLADE 2, GRENADE 1, BOMB 2, MINE 1, WALL 5, BOX 7, DRUMGUN 3. The content has 33 weapons + 11 devices = 44 (NF26's "45" was a miscount).
- Near fits only (glyph carries the difference): drones, flamer, nail, lance, razor wire, shock fence, decoy, repair drone, gate, lure, tar, sentry, beacon, mast. EMITTER and BOX are crowded; a tank-and-nozzle kind (flamer) and a bucket / drum kind (tar) would help if the designer wants more.
- Weak spots: guns fill only about 60 px of the 142 px zone (wide objects); price shown is the content cost except four prices read off the capture; the backdrop is a mock; glyphs lure and worm are weak.

## NF35 (2026-12-11): weapon stickers, gun poses + device identity
Sheet `D:/rc_tmp/critic/nf35/sheet.png` (silhouette rows before / after for guns and devices, 22 kinds, all 44 cards at 1x). README "NF35 changes". 22 kinds: guns SHOTGUN / PISTOL / RIFLE / SNIPER (new) / DRUMGUN / CANNON each in its own pose; devices BOMB (shaped charge), THERMITE, DUMMY, BEACON, QUAD, GATE, LURE, TURRET, BUCKET (new), WALL kept; BOX removed.
- Still close: DUMMY / BUCKET (both upright with a round top, shape IoU 0.65), PISTOL / DRUMGUN and SHOTGUN / PISTOL (about 0.47, different axes), DRUMGUN / CANNON (0.45, both heavy with a round part); BEACON vs the TOWER mast card share an antenna idea. Pistol is the weakest read (small blob at 1x).
- Ideas: pistol hand / gripped cue, a separate kind for flamer (tank) and the EMITTER crowd (8 members).

## NF36 (2026-12-11): bomb options, gate / lure as one piece
Sheet `D:/rc_tmp/critic/nf36/sheet.png`. README "NF36 changes". Gate (boom barrier on a rail) and lure (horn on a pole) are one connected sticker; connected rule added to the check for all 22 kinds (5 failed before, 0 now).
- Bomb options (shape IoU vs GRENADE / THERMITE / MINE): A breach charge 0.54 / 0.40 / 0.60, B dynamite + timer 0.59 / 0.41 / 0.58, C cone + spike 0.46 / 0.37 / 0.49, D satchel 0.60 / 0.45 / 0.60 (NF35 squat charge 0.56 / 0.44 / 0.60). C is the most distinct; B reads as the combat TIME BOMB; D is close to a basket / bag. Designer picks, then BOMB gets that option in the kit.
- Weak: filled silhouettes of blobby kinds always overlap about 0.5 to 0.6 on this measure (grenade vs mine is similar), so the numbers separate C from the rest only.

## NF39 boss phase panel (2026-12-11)
Source: port-campaign-b scripts/ui/fw/fw_boss_model.gd (boss_panel), fw_fight_view.gd (BossPlanTitle / BossAbilTitle), tag_vocab boss_ability_rows.
Panel lines: PHASE n OF 3 (changes at each phase turn); BARRIERS AT x . y O'CLOCK (second barrier on from turn 1 with SECOND, else from phase 3; third at phase 3 "late");
A SEAL LASTS n TURNS (1 base, +1 while LONG is on); from phase 2 also SEALED CORP WEDGES MEND n A TURN (n doubles with MEND on); WHERE THE SEALS FALL (rows
SEALING NOW / THEN / AFTER = clock positions, change every turn); ABILITIES x5 ON/OFF (a held tier-3 site switches one off, A3..E3 by row).
Bosses with abilities (5 each, one per held site): AUTOCLAVE (the only one the fw panel reads today), THE BLOOM, THE WARD, INFORMED CONSENT (+ PAPERWORK, no site, never switched off).
Sheet: D:/rc_tmp/critic/nf39/sheet.png (today | A | B | C, 2x panel on, 2x panel with LONG SEALS off); frames frame_X.png / frame_X_off.png. Code: fw1 tools/art_pipeline/fourwedge/nf39_lib.py, nf39_sheet.py.

- A: pips + tape tab (digit), clock-face picto with cyan barrier bars on the rim and seal marks 1/2/3 (solid / ring / dashed = now / then / after), seal-length chips (one calendar chip per turn),
  5 ability stickers. Off: sticker greyed, struck through, small orange flag, chip count drops. Moves off the panel: all sentences; barrier clock and schedule go into the clock picto (stay on the panel).
- B: schedule drawn ON the wheel (numbered grease marks at the clock positions, r 222 from the centre); panel keeps tab, pips, seal chips and stickers (about 1/3 of today's height).
  Moves: schedule -> wheel; barrier clock -> wheel's existing BARRIER tags (no new mark); seal length -> chips. Risk: marks sit on wedge art / jam labels; needs a z-order below the cards, above the labels.
- C: taped index card per phase, flipped like a calendar (stack peeks below; phase change = page flip): big digit, barrier clock, three mini clocks now -> then -> after, stickers, chips.
  Moves: nothing leaves the card; the schedule becomes three pictures. Biggest footprint, most "on-brand" sticker look, paper is the brightest object on the screen (check vs the wheel).
- Needs (all): ability sticker per ability, 2 states (on / off + flag). Drawn: SECOND BARRIER (ring with two bars), LONG SEALS (clock +1), REGROWTH (sprout), FAST MENDING (plaster + chevrons), DEFUSING BARRIER (bomb, bar across fuse).
  Still to draw: BLOOM: ONE MORE BUD (bud + plus), FULL HEAL (full mass bar), SHORT REST (zzz with 2), SHIELDED BUDS (bud in shield), DEEP REACH (arrow through two segments);
  WARD: ONE MORE PATIENT (person plus), WIDE SPREAD (virus with two arrows), FEWER TRIAGE (card minus), SHIELDED PATIENTS (person in shield), READMISSION (door with return arrow);
  CONSENT: SHORT HAND (hand minus one card), COPAY (coin on card), SEDATION (sleeping wedge), RINSE (drop over status), RESTRAINT (strap), PAPERWORK (clipboard, no off state).
  Shared: pip set (3), calendar chip, sealed-wedge picto, mend picto (phase 2+), barrier bar, 3 seal marks, held flag, strike stroke. Hover/tooltip keeps the ability name (text lives there, not on the panel).
- Not done: phases 2/3 frames (second/third barrier, mend line); other bosses' panels (only the AUTOCLAVE reads the panel today).

## NF40 boss phase panel as a stolen, redacted corporate document (2026-12-11)
Sheet `D:/rc_tmp/critic/nf40/sheet.png` (NF39 C | A | B, states, icon row). Code: fw1 `tools/art_pipeline/fourwedge/nf40_lib.py`, `nf40_icons.py`, `nf40_sheet.py`.
- Document: Solace letterhead (ring + cross, barcode), AUTOCLAVE rack spec RS-7A, FIG 1 phase boxes (dimension line), FIG 2 barrier clock with position callouts + SEAL length chips + MEND line, FIG 3 NOW / THEN / AFTER clocks (solid / ring / dashed marks), A1..A5 line items (thin-line printed icon, label, check box). Fonts: Plex + ShareTechMono only. No stickers, no red; cyan = barrier spot colour.
- Look A: crisp memo, two tapes, folded corner, paper shade. Look B: photocopy / fax (grey, grain, scan bands, drum streaks, copier edge, skew, bleeding black bars) under a binder clip; cyan turns grey, so barrier bars need their outline.
- Redaction rule: black bar = the fight has not shown you this yet. Phase n+1 box and the mend line are barred until the boss reaches that phase; an ability line is barred until its effect first shows on the board; a lifted bar stays lifted. Never barred: barrier clock, seal length, NOW / THEN / AFTER (the player needs them this turn).
- States (A): phase 1 (phases 2-3 barred, 3 abilities barred); phase 2 (box 2, mend line and REGROWTH lifted, rebels ring the new line); LONG SEALS off with the corp OFFLINE stamp; same with the rebel grease strike. Rebel marks: orange grease circles on the live phase box and the NOW clock only.
- Words on the panel: 16 real words (SOLACE, AUTOCLAVE, SEAL, MEND, NOW, THEN, AFTER, five ability names, OFFLINE) plus codes (RS-7A, FIG 1-3, A1-A5, clock numbers).
- Icons: 20 thin-line printed icons (all 4 bosses x 5, plus PAPERWORK) in nf40_icons.py; the 15 for BLOOM / WARD / CONSENT are on the sheet. Weak: BUD +1 and SHIELDED (buds) small at 1x; RINSE and SEDATION are the least clear.
- Kit would need: a Control "document" (paper, letterhead, FIG blocks) with a data model of per-line `revealed` flags (phase reached, ability first fired) and `off`; bar nodes that hide a line and animate lifting; 20 icon textures or a line-icon draw function; 4 clock draws (barrier, NOW / THEN / AFTER); stamp + grease-strike overlay; look A / B as a shader (toner, scan bands) on the same page; rotation and tape / clip props. Panel text from FwBossModel.boss_panel; reveal state needs a new per-fight set in the boss model.

## NF41 boss document panel as a kit (2026-12-11)
Sheet `D:/rc_tmp/critic/nf41/sheet.png`. Kit `docs/handoff/art_fw1/port/refs/boss_doc/`, README "NF41". Look A, 332 x 408 at (938,179), labels cap >= 10 px, off ability = black bar, no stamp / strike.
- Fit: 1.5x NF40 would be 357 x 519, taller than the free column (176..595); the doc is 1.4x wide, 1.18x tall by tightening the rows, so type grew instead.
- Weak spots: the mend bar is a big black slab in phase 1 (x 178..324); FIG 1 / 2 / 3 labels are small grey furniture; the NOW grease ring touches the NOW label; BLOOM / WARD / CONSENT ability ids are not in the model yet.

## NF42 ideas (implant stickers)
- Family tint: the 49 + 14 are all one green; the notebook could tint the chip body by `build` / `family` (BLOCK, VIRUS, DRAW ...) so a build reads from the page. Needs a colour rule from the designer.
- The 7 weak pictos (README NF42) are good candidates for a second pass once the chip is seen in the notebook at real size.
- The brief said 64 implants; content has 63 (`b_implant_data` is a script). If a 64th is planned, add a row to `nf42_perks.py` and rerun.

## NF43 ideas (sticker interaction)
- Composite card textures (a combat card is 5-8 separate die-cut pieces in one png) peel only the piece nearest the corner. If the whole card should lift its corner, peel the card plate (the largest component) instead: set `anchor` / `piece_min` from the biggest component; one-line change in the bake.
- Dissolve could tint a share of the shards with the sticker's family colour (hot additive flash on the first 80 ms) for the "executed" feel; kept out because the brief says the sticker's own pixels.
- A 3D-ish lift (perspective skew with the drag velocity) is a free upgrade in the peel shader's vertex stage; the 2D tilt shipped.

## NF44 art for the no-art fight / HQ pieces (2026-12-11)
Sheet `D:/rc_tmp/critic/nf44/sheet.png`. Kit refs `fight_guide`, `bench_assist`, `boss_marks` (README "NF44"); fight end and roster slots are proposals.
- Weak spots: barrier tag at cap >= 10 px is bigger than today's 10 px tag; the tape fibre streaks read strong at 2x; end button is Anton with bridges, not the real stencil face; roster sleeves keep today's tile image (LOCKER label clipped); locker strip, SAPPER CHARGE tag and dashed outline not redrawn.
- Ideas: assist plate hint under each plate (tooltip text) as a grease note; sealed wedge turns left as tally marks instead of a number; DEFEAT end = corp coats with a printed "FILED" stamp.

## NF45
- Shadow for the SEND IT sticker could be a baked soft + hard pair so the slam (NF43) can swap to a tighter contact shadow without a runtime blur.
- Energy pips as three stickers could peel one by one on spend, reusing sticker_fx.json peel; the ring png has no outline by design.

## NF46
- Pictos could carry a tiny rule glyph (a +1 or a lock) as a corner mark on the chip so two similar pictos (PARALLAX, GYRO STABILIZER) stay apart without the name; one shared mark set, baked as another layer.

## NF47
- Tier marks could also go on the selected-card loop and the deck list rows (same chevron / star set) so rarity reads without colour everywhere.
- A kind-shape band (shield, burst) needs the corner tab placed on the silhouette's top-most straight run; the burst / wriggle shapes may need the tab at a flat spot instead of the centre.

## NF51 (rarity without a rim ring, 2026-12-12)
Sheet `D:/rc_tmp/critic/nf51/sheet.png` (7 concepts, 1x ACID RAIN + AEGIS, 2x TIME BOMB, reward-screen and loot-page composites; per concept `cN_all.png` = 7 real stickers x 4 tiers). Code fw1 `tools/art_pipeline/stickers/nf51_concepts.py`, `nf51_sheet.py`.
- C1 corner pip sticker (dot / diamond / star / crown on an ink disc): reads by shape, rides peel/lift/slam, small (~10 px glyph at 1x). C5 tape (1 plain / 1 hazard / 2 printed / 3 gold flat) and C7 string tag (1-4 stars) also ride with the sticker and read by count + pattern; tape is the strongest at 1x, tag the smallest.
- C3 spray halo and C2 backing paper are page-bound (stay when the sticker lifts, a slot keeps its rarity) and read by size / texture; the halo overlaps neighbours at the 112 px reward spacing. C4 stacked die-cuts read by layer count (3 vs 4 close at 1x). C6 grease tally is the cheapest and most zine, but thin on busy art.
- Weak spots: loot-page composites use a paper-diff silhouette (small white speckle in C3); pip and tag glyphs not checked at the game's 1x on a real capture; no Godot port, no peel animation test.

## NF52 (rarity spray halo, refined)
C3 locked by the designer; one halo size and spray for all tiers, tier = colour (teal / indigo / maroon / ink black). Overlap: slot cap (A) chosen, no cap (B) shown. Kit `refs/rarity_halo/`, `export_nf52.py`. Open idea: a paper-white 1 px keyline round the halo on dark panels; per-card halo rotation for variety.
