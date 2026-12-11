# port/ — PK1 port kit data (four-wedge cards FW22 + wheel WV6), 2026-12-06
Contract items 2-5 of docs/process/PORT_CONTRACT.md. All values are read by scripts from the generators (never typed):
fw1 = D:/rc_art/fw1 (art/fw1 @ eaae46e47, FW22 chain), wv1 = D:/rc_art/wv1 (art/wv1 @ 89aca5f49, WV6, THREAT circle removed),
nb1 = D:/rc_art/notebook_nb1 (drip_pass.gd). Sources are read-only; Edge headless + network (Google fonts) + node needed.

## Rerun (from D:/rc_art/art-pass; ~3 min)
    python tools/art_pipeline/port_export/export_cards.py        # cards_layout.json, refs/cards, refs/pictos, work/pk_card_params.json
    python tools/art_pipeline/port_export/export_wheel.py        # refs/wheel (stills, _state.json, _id.png, bands.json), raw wheel dumps
    python tools/art_pipeline/port_export/export_params.py       # port_params.json, sendit_motion.json (needs the two above)
`--only json,cards,pictos,params` / `--only data,masks` pick steps. work/ is scratch (git-ignored). PK_FW1 / PK_WV1 env vars repoint sources.

## Files
- port_params.json    palette, type + family title colours, card size / slots / die-cut / fonts, wheel geometry, needles, SEND IT timings,
                      spin, drip knobs (units, root rule, stop line, pool). Every value has `src` = file:line. `proof_card` = FORTIFY.
- cards_layout.json   65 cards: id, family, title colour, cost, tokens, and per element (art / title / cost / number / picto / leaf / mark /
                      tokrow) slot, centre cx,cy, size, rot_deg, colour, bbox, parent. px at 1x (288 px cell, scale 0.62). Tolerances inside:
                      +-2 px position, +-4 % size, +-2 deg, exact hex fill. The card art itself is one `art` element (bbox only).
- sendit_motion.json  one sample turn (24 steps, 5 camera tracks): per action t0 / contact / end and tracks sampled at 1/60 s (windup, travel,
                      flash, chromatic shake, splat, stickers, number change, push-in, spin rotation, drip grow). Tolerances inside.
- refs/cards/<ID>.png 65 cards, final FW22 look, 288x288 transparent, 1x.   refs/pictos/<KEY>.png + pictos.json: 90 pictograms (all of
                      PIC10; `t`="option" = concept variants not on a card), 160x160 transparent.
- refs/wheel/         5 stills at 1920x1080 (idle, idle_clean = no forecast arches, mid_sendit_corp_attack = contact flash + chromatic
                      shake, mid_sendit_ours_attack, spin_end), each with <still>_state.json (12 wedges in order: type, side, THREAT, buffs,
                      statuses, hp, block, taken; needles; tags; drips; anim time; camera) and <still>_id.png (region ids).
                      bands.json: capture size, wheel box (530,40,860,860), region ids, PROPOSED per-region mean / p99 bands.
- UNREACHABLE.md      what the look uses that Godot 2D may not reach, with a technique each, for the designer to rule.

## Proof card for the Godot lab: FORTIFY (stencil 3, DEFEND leaf pictogram, NOW title colour, NOW mark). No card face has paint drips;
the drip proof is the wheel (drips list in each _state.json, knobs in port_params.json `drips`).

## New in PK2 (2026-12-06): vector layers, icons, SEND IT lighting numbers, seed-calibrated bands, fonts
Same rule: every file is written by a rerunnable script from the generators (fw1 / wv1, read-only), nothing hand-copied. Extra rerun (about 3 min, Edge + node + network):
    python tools/art_pipeline/port_export/export_vectors.py [--only cards,check,icons] [--ids FORTIFY,...]   # items 1, 3
    python tools/art_pipeline/port_export/export_wheel_layers.py [--only layers,check,reseed]                   # items 2, 4 (+ reseeded renders)
    python tools/art_pipeline/port_export/export_calibrate.py [--only masks,render,bands]                       # item 5 (needs the reseed renders)
    python tools/art_pipeline/port_export/parity_v2.py --ref R.png --test T.png --mask M.png --bands refs/bands.json --key wheel/idle
- refs/vector/cards/<ID>.svg (65, 288 px, transparent, = refs/cards PNG) and <ID>/<role>.svg + <ID>/layers.json. Roles in paint order: shadow, die_cut (paper rim),
  sticker_body (ink rim), halftone (dot-pattern fills), art_items, numbers, icons, marks, title; clover cards: zine (torn paper disc + halftone), emblems (four leaves).
  layers.json also has `items` (kind, args, 2D matrix in card px: the title transform, number / mark / icon placement), `die_cut_paths` (d + matrix) and `z_runs`
  (paint order; a role appearing twice is interleaved, then stacking whole role files is approximate). cards_layers.json = index (61 of 65 decomposed; 4 cards draw their art
  through a custom svg() and stay one art_items layer: see index `decomposed`). Layer SVGs keep `<text>` (Godot drops text: use `items`).
  FORTIFY recompose (recompose_check.json, rendered in Edge, over grey 128): role stack vs full SVG mean abs 0.066 / 255, p99 1.0, 121 of 82944 px differ > 8 (the cost number is drawn last, interleaved);
  full SVG vs refs/cards PNG mean 0.012. DRAIN (clover) 0.061; SOLDER 0.095; EXECUTE 1.72 (guillotine art, interleaved); PAYLOAD 0.027.
- refs/vector/wheel/<still>/: full.svg, one SVG per role in paint order (backdrop, wheel_base, wedge_under, wedge_paper, wedge_paint, drips, wedge_ink, wedge_inkPen, hub, drips_hub_clip,
  wedge_st (status stickers + buff tags), needles, sendit_dim, sendit_fx_under[_add], forecast_pen, sendit_fx_top[_add], ui), plus wedge_paper / wedge_paint / wedge_ink / wedge_st per wedge
  (`<role>_<ii>.svg`) and layers.json (roles, leaf counts, z_runs, role notes). `_add` layers were drawn with mix-blend-mode screen (use additive). Recompose (recompose_check_wheel.json, wheel box,
  role stack vs full SVG): idle 0.022 mean abs, ours attack 0.65, spin end 0.75, corp attack 2.57 (the SEND IT effect layers alternate normal / additive in z, so whole-layer stacking is approximate there).
  The full SVG rendered in headless Edge differs from the PK1 PNG (GPU frame driver) by 1.3-1.9 mean abs in the wheel box: raster difference, same SVG.
- refs/wheel/<still>_pen.json (pen layer as stroke data, frame px, camera transform applied): `polyline` strokes (subpaths sampled every 3 px, d_local, width, colour, opacity, dash, cap, matrix) and
  `caption` strokes (text, font family, size, rotation, anchor, fill, outline colour / width). `context`: arch (chalk arches, + help marks), arch_cross, forecast_pen (TAKE / LOSE / new numbers, wedge outline),
  forecast_strike (struck numbers), number_marks, wedge_inkPen (HP loops), hub_pen, needle_pen, ui. `filters` holds the wvKnock + wvWax definitions (the wobble / knock-out the pen shader replaces).
- refs/icons/: icons.json, svg/, png1x (128 px), png2x (256 px); 133 icons: all 90 pictos, the 4 wedge category icons in 4 looks each (ink = our stencil, type = corp print, outlined, white), the 5 tag glyphs
  (VIRUS, JAM, MARK, HASBLOCK, IMMUNE) in 6 looks each. Each entry says where the look is used.
- refs/wheel/<still>_state.json key `sendit_lighting`: `dim_alpha_per_wedge` (12), `glows` (colour, radius, blur std, intensity, blend), `flash_rings`, `scan_rings`, `white_outlines` (width, alpha), `overlays`
  (sector tints), `params` (F4), and `elements` (every effect shape: geometry, colours, effective alpha, blur filter, wedge). Idle / idle_clean / spin_end carry none (no effect running at those times).
  Corp attack still: dim .68 on 8 wedges, 32 glow elements (bloom std 4 and 12), THREAT rim white outline 4.8 px, flash rings r 39..72. No scan ring runs in any of the five stills (it sweeps only in the THREAT pre-roll).
- refs/bands.json (v2, supersedes refs/wheel/bands.json): per set (wheel/<still> 5, card/<ID> 65) per region: blur_mean, blur_p99, edge_ssim_min (+ worst_reseed). Metric: Gaussian sigma 4 px blur, mean / p99 of
  |difference|, plus SSIM of the Sobel edge maps. Bands = worst of 3 reseeds (rng8 streams + feTurbulence seeds shifted) x 1.25. Card masks refs/cards/<ID>_id.png (region ids: art 1, title 2, number 3, cost 4,
  icons 5, mark 6). Reseeded renders are in work/ (git-ignored; regenerate with the two scripts). Our painted wedges get wide bands on purpose (a different seed moves the blobs: blur mean up to 31, p99 86, edge
  SSIM down to .57; drips edge SSIM min down to .05); corp wedges, needles and card titles are tight (mean 0.5 floor).
- FONTS.md: families, weights, uses, licences, which are in assets/fonts/ (missing: Bungee, Big Shoulders Stencil Display, IBM Plex Mono).
- Hooks added in tools/art_pipeline/port_export/: pk2_layers.js (role split, def trimming, reseed), pk2_cards.js, pk2_wheel.js, pk2_icons.js (they only wrap generator functions in tagging groups; seed 0 renders are
  pixel-identical to the PK1 PNGs, checked: max region mean 0.0).

## New in PK3 (2026-12-06): paint textures, sprite atlas, placement lists, proof, outlines
Assets the port composites with its own seeds (ruling: not per-still composites). Recipe, rules and numbers: **PAINT_RECIPE.md**. Extra rerun (Edge + node + network, about 5 min):
    python tools/art_pipeline/port_export/export_textures.py        # refs/textures/*.png (1x + @2x) + textures.json (parameters read from wv1_lib.js / fw14_lib.js)
    python tools/art_pipeline/port_export/export_paint.py           # refs/wheel/<still>_paint.json, `placements` in each _state.json, refs/atlas/{atlas.json,svg}
    python tools/art_pipeline/port_export/export_paint_sprites.py   # refs/atlas/png + atlas.png, textures/blob_lut, textures/mist_<TYPE>
    python tools/art_pipeline/port_export/proof_paint.py            # refs/proof (idle_clean rebuild + parity_v2 numbers); --only layers,world,compose
    python tools/art_pipeline/port_export/export_outlines.py        # OUTLINES.md, refs/wheel/outlines_sendit.json
- refs/textures/: torn_disp_0..3 and tornp_disp_0..3 (RG displacement for wvTorn / wvTornP), grain, blot, spray_patch_0..2, spray_rough_0..2, spray_speck_0..2, blob_lut (blurred-disc alpha table), mist_<TYPE> (blurred category icon).
  All stitched tiles, greyscale masks or RG maps, 1x and @2x; filter parameters (frequency, octaves, seed, scale, matrices) in textures.json `params_read_from_generators`. Exact recipe per layer in PAINT_RECIPE.md.
- refs/atlas/: atlas.json (15 unique shapes: disc, disc_ring, line, rect, shape_01..11), svg/, png/ (white, tint at draw), atlas.png sheet. refs/wheel/<still>_paint.json: per wedge paper polygon, torn filter k, paint base / blobs / specks / mist.
  `placements` in each refs/wheel/<still>_state.json: every splat, speck, spark, stamp, flake, rect, text of the still (id, sprite, x, y, scale, rot_deg, colour, outline, blend, alpha, z, role, wedge, class).
- refs/proof/: the 3-wedge proof of item 2 (all 17 regions): ours wedges are in band with the shipped tiles and with exact-seed noise; details and the failing tight-band regions (Edge raster floor) in PAINT_RECIPE.md section 5.
- OUTLINES.md: white / yellow outline widths and alphas per SEND IT still. Not exported: see PAINT_RECIPE.md (corp scan / flash arcs are lighting, long polylines have no sprite; the spin flecks and wet streaks do not occur in the five stills).
- refs/bands.json is now v3 (PK3): band = max(v2, Edge render of the exported vector vs PK1 PNG x 1.25) per region, `render_floor` per region, v2 kept under `v2`; export_bands_v3.py.

## BIO1 (2026-12-07): the real biohazard symbol, one mask-free path
VIRUS is drawn from ONE compound path everywhere (cards bioPic13 in fw1/wv1 fw13_lib.js, wheel tag glyphs, stamp): white body + the body grown by the old outline width as ink, fill-rule evenodd, no masks / clip paths
(Godot's ThorVG ignores masks, so the fw_bio_glyph.gd rebuild is no longer needed: use the path directly). Built by `python tools/art_pipeline/port_export/bio_symbol.py [--js]` (needs shapely) ->
refs/icons/biohazard.svg, biohazard_outline.svg, biohazard.json (body_d, outline_d, viewBox, outline_width, design). Coordinates = old pictogram frame (translate(0,4) scale(.56) baked in, symbol radius ~53 x 49).
Construction (my reading of the 1966 Dow symbol, unit a = 10): arm disc r 4.3a at 4.2a, eye r 3.0a at 6.0a (breaks the disc edge -> pointed horns), centre dot 0.9a in a gap ring 1.5a, three 0.6a spoke gaps between arms.
Where fill == ink (red SEND IT stamp) glyphWV draws the body only (`P.raw({solid:true})`). Re-exported: cards, wheel, wheel layers, params, icons (via export_vectors --only icons), vector cards for CARRIER INCUBATE PAYLOAD VIRUS, paint place, bands v3.

## BIO2 (2026-12-07): crisp bold SEND IT stamp
The red stamp glyph is no longer under the torn filter (only the ring keeps wvTornP0). Glyph = BIO1 body buffered by 1.12 px (a same-colour stroke of 25% of outline_width), one path, centred on the symbol centre:
refs/icons/biohazard_stamp.svg and biohazard.json keys `stamp_d`, `stamp_grow` (1.12), `stamp_circum_radius` (46.56), `stamp_ring_ratio` (0.75 = circumscribed diameter / ring inner diameter), `stamp_scale` (0.5719 stamp_d units -> wheel px; ring r 38, stroke 5). Draw evenodd in the ring colour, no filter.
Built by bio_symbol.py (`--js` prints BIO_S / BIO_SK for the wv1 generator). Re-exported: wheel, layers, params, paint place, bands v3, atlas sprites.

## NF1 (2026-12-08): 20 new v21 card faces — nf1, OVERNIGHT default, designer to confirm
Cards 67-86 (KWALL ULINE DEADHAND DEADAIR DOUBLETAP ECHO FIRSTSTRIKE NEXUS MASTERKEY BRAND PLAGUEHEART TSUITE WILDFIRE TWINSOUL GLITCH WEAKENED TOXIN
EXPLOIT SIDEEFFECT SHORTCIRCUIT) from fw1 art/fw1 `build_nf1.py` (nf1_lib.js, nf1_cards.js, chained after FW22). `pk_common.fw_files` now reads the NF1 chain
(PK_NO_NF1=1 for FW22 only); the NF1 files only append cards, so the 65 locked entries are unchanged (cards_layout / cards_layers / bands entries checked equal).
Rerun: `export_cards.py --only json` then `export_nf1.py` (cards, pictos POWERS + TOXIN, masks, vectors with the cards_layers.json merge, bands v2 + v3 for the new ids).
Not re-exported for NF1: refs/icons (built from the wv1 pictograms; POWERS / TOXIN are only in refs/pictos), the 65 locked card PNGs / vectors.
Known: cards_layout.json PAYLOAD art bbox is still the BIO1 one (BIO3 changed it); kept as committed, a full export_cards run refreshes it.

## NF2 (2026-12-08): EXPOSED_V21 proposal + POWERS / TOXIN icons — nf2, OVERNIGHT default, designer to confirm
`EXPOSED_V21` (card 87) = the v21 EXPOSED status card (family MARK, kind BUFF, "A wedge takes +1 from everything. Fades by 1 each turn.") as a status clover in the
NF1 WEAKENED / TOXIN layout (N = MARK crosshair key icon, E cleanse, S immune, W x2; no new pictogram). It is a PROPOSAL: `cards_layout.json` carries
`"proposal_for": "EXPOSED"`; the locked EXPOSED entries (power face, CARD_LOCK #29) are untouched (all other entries byte-equal, only insertions). Generator: fw1 `build_nf2.py` /
`nf2_cards.js` (chained after NF1; `pk_common.fw_files` reads it, PK_NO_NF2=1 gives NF1). Export: `export_nf2.py` (cards, masks, vectors, bands v2 + v3, icons, sheet).
refs/icons now has `picto_POWERS` and `picto_TOXIN` (svg, png1x, png2x, icons.json; 135 icons, the other 133 byte-equal), drawn by the wheel icon page with the PIC10 defs of nf1_lib.js.
Note for WILDFIRE: its face still uses +SWORD for "EXPOSED"; if the designer takes the clover, MARK is the clover's own pictogram, WILDFIRE not redrawn.

## NF3 (2026-12-08): card texture tiles + recipe (B3d)
`export_nf3.py bake|check` -> refs/textures/card_zine_grain, card_newsprint, card_wax_skip, card_wax_disp, card_halftone_p6_r135/r15/r16/r17, card_halftone_p55_r16 (1x + @2x) + textures.json `card_*` entries; recipe and audit in CARD_TEXTURES.md
(no sticker-grain filter exists on the cards; spray stencil = the existing spray_* textures). Check: refs/textures/card_textures_check.json.

## NF4 (2026-12-09): EXPOSED = status clover, power rings 2B — nf4, designer rulings 1 and 2B (2C preview only)
- **EXPOSED** (kit id EXPOSED, card 29 slot) is now the status clover (v21: family MARK, kind BUFF; N = MARK crosshair key icon, E cleanse, S immune, W x2, as WEAKENED / TOXIN).
  The old power face (CARD_LOCK #29) is retired; the NF2 proposal id `EXPOSED_V21` is removed everywhere (refs/cards + _id, refs/vector, cards_layers, bands v2 + v3). Kit = 85 ids again.
- **Power rings 2B**: the 34 v21 KIND_POWER cards (EXPOSED no longer among them) keep ring, stem, title, cost and the missing NE mark; the token block inside the ring is measured in the page
  (box per token) and centred at ring centre +8, then scaled by the largest factor (cap 1.6) at which all token boxes stay inside the ring's inner circle (r 98 in ring units); two-row cards also stay clear
  of the stem end. Result: scale 1.0 to 1.54 per card (DEADLINE 1.0, KWALL 1.42, BULWARK 1.44, BREACH 1.54, CAPACITOR 1.48; most 3-token and two-row cards stay near 1.0-1.1 because the ring is already full).
  Number-only cards are unchanged. Generator: fw1 `nf4_cards.js` (power14 override, NF4.mode before / 2b / 2bc), `build_nf4.py`. `pk_common.fw_files` reads the NF4 chain (PK_NO_NF4=1 gives NF2).
- Re-exported (export_nf4.py): the 34 power cards + EXPOSED (png, _id, vector, layers, layout entries, bands v2 + v3). Every other card entry / file is unchanged (checked against HEAD). PAYLOAD's layout entry
  measures differently on a fresh run (older drift, not from NF4); it is deliberately left as committed.
- **Preview C (sheet only, not in the kit)**: ring tinted by v21 `family`. Colours taken from what exists (ICO14 colour or pictogram category colour): AIM, BLAST, DELAY, HAYWIRE, HOT, JAM, MARK, VIRUS.
  No colour of their own, fallback used: CLASS (lime), DRAIN (mint), FOLLOW-UP (cyan), POOL (yellow), REFLECT (cyan), REWIRE (white). Needs a designer pick before it could ship.
- **Item 5**: WILDFIRE with MARK instead of +SWORD for EXPOSED is on the sheet as an option only (kit unchanged).
- Sheet: D:/rc_tmp/critic/nf4/sheet.png (export_nf4.py --only sheet, after fw1 build_nf4.py --out D:/rc_tmp/critic/nf4).

## NF6 (2026-12-09): power rings tinted by family + icons overlapping the ring — nf6, designer rulings 1A and 2B
- **Tint (1A)**: the 34 power cards draw ring + stem in the colour of their v21 card family. Table: `port_params.json` -> `power_ring_tint` (`families` colour + source, `card_family` per card). AIM #ff2a5f, BLAST #ffd21f, DELAY #ffd21f, HAYWIRE #b052ff, HOT #ff5a1f,
  JAM #1fe0ff, MARK #ff2a5f, VIRUS #b052ff come from existing icon / pictogram colours; stand-ins (designer to confirm): CLASS #c6ff2e lime, DRAIN #34f5a0 mint, FOLLOW-UP #1fe0ff cyan, POOL #ffd21f yellow, REFLECT #1fe0ff cyan, REWIRE #e9f2ff white.
  Title colour, cost and icon colours are unchanged (titles stay power orange).
- **Overlap (2B)**: the token block is still measured per token, centred at ring centre +8 and scaled by the largest s (cap 2.2, step .02) at which every token box stays inside a circle of r 124 (NF4: 98) around the ring centre.
  That is past the ring's centre line (r 98) and its outer edge (~113), so the icons sit on top of the ring; they keep their own cream die-cut + ink keyline. Keep-outs: below y 96 (title), outside the cost corner box, and clear of the stem / ring gap at the top (|x| < 24, y < -48) on every card.
  Scale s (same base as NF4; NF4 range was 1.0-1.54, NF6 is 1.0-1.98): SIDEEFFECT 1.02, INCUBATE 1.12, CARRIER 1.2, DEADLINE 1.3, BULWARK 1.84, BREACH 1.98, SPOILS 1.4, AMPLIFIER 1.46, HARDWIRE 1.8, BELT 1.22, MOMENTUM 1.22, WIDEBAND 1.46, KILLLIST 1.24, SHORTCIRCUIT 1.56,
  FOCUS 1.28, RECYCLE 1.26, DEEPSCAN 1.7, CAPACITOR 1.88, FEEDBACK 1.36, LIFELINE 1.18, SOLDER 1.68, KWALL 1.8, ULINE 1.4, DEADHAND 1.08, DEADAIR 1.04, DOUBLETAP 1.32, ECHO 1.32, FIRSTSTRIKE 1.26, NEXUS 1.36, BRAND 1.38, PLAGUEHEART 1.1, TSUITE 1.04, WILDFIRE 1, TWINSOUL 1
  (two-row cards stay near 1: the stem and title keep-outs bind). Print them with `build_nf6.py --only scales`.
- Generator: fw1 `nf6_cards.js` (mode "nf6" is the default for the kit; "2b" / "2bc" / "before" stay as NF4), `build_nf6.py` (`NF6_KIT_FILES`); `pk_common.fw_files` reads the NF6 chain (PK_NO_NF6=1 gives NF4).
  Re-exported with `export_nf6.py` (layout, cards, masks, vectors, bands for the 34 power ids; `--only params` writes the tint table). Every other card file is unchanged.
- **EXPOSED pictogram candidates (sheet only, not in the kit; fw1 `nf6_exposed.js`)**: EXPOSED A (stripped shield: hollow, split by a crack), B (bare wedge with a plus), C (three arrows in onto a bare dot), D (wedge whose armour plate fell off).
  None reuses MARK (crosshair), AIM AT (needle target), TARGETS (bullseye) or HAYWIRE (reticle). Shown in the EXPOSED clover N slot and in WILDFIRE. The kit EXPOSED clover still carries the MARK crosshair until the designer picks.
- Sheet: D:/rc_tmp/critic/nf6/sheet.png (`export_nf6.py --only sheet` after fw1 `build_nf6.py --out D:/rc_tmp/critic/nf6`).

## NF7 (2026-12-09): EXPOSED glyph C in the kit — nf7, designer ruling "EXPOSED pictogram C"
- **EXPOSED clover**: the N slot glyph is now EXPOSED C (three arrows in onto a bare dot), replacing the MARK crosshair. Colour = the MARK treatment (white sticker glyph with ink outline, category ATTACK as MARK). The other three leaves (E IMMUNE, S CLEANSE, W x2) are unchanged.
- **WILDFIRE**: its second row shows the EXPOSED glyph instead of +SWORD (row "3 ALLFOES / EXPOSED DOWN"); NF6 family tint and ring overlap kept.
- **refs/icons**: new `picto_EXPOSED` (svg, png1x, png2x, icons.json; 136 icons, the other 135 byte-equal). Same look as the other pictos. `PIC10.EXPOSED` is defined in fw1 `nf7_cards.js`, status "ruled".
- Re-exported with `export_nf7.py` (layout, cards, masks, vectors, bands for EXPOSED + WILDFIRE; `--only icons` for the picto). Every other card file is unchanged. `pk_common.fw_files` reads the NF7 chain (PK_NO_NF7=1 gives NF6).
- Generator: fw1 `nf7_cards.js`, `build_nf7.py` (`NF7_KIT_FILES`). refs/pictos (the NF1 picto sheet) is not touched. Sheet: D:/rc_tmp/critic/nf7/sheet.png (`export_nf7.py --only sheet` after fw1 `build_nf7.py --out D:/rc_tmp/critic/nf7`).

## NF8 (2026-12-09): v22 CORRODE + THORNS cards, three pictograms, three wheel status stickers — nf8, designer "make them"
- **Kit is 87 cards**: `CORRODE` (86) and `THORNS` (87) appended; the other 85 entries in cards_layout.json, cards_layers.json, refs/cards, refs/vector/cards and bands are unchanged (only appended).
- **CORRODE**: status clover like WEAKENED / TOXIN / EXPOSED (N = the CORRODE glyph, E CLEANSE, S IMMUNE, W x2, the v22 lobes +1 / IMMUNE / CLEANSE / x2). Glyph in the VIRUS colour (category STATUS, as the biohazard).
- **THORNS**: the COUNTERMEASURE layout (clover, DEFEND lobe only, ENEMY mark because it fires during corp attacks). The DEFEND lobe is the THORNS glyph alone; the amount "1" is implied exactly as the JAM ATTACKER lobe of COUNTERMEASURE implies JAM 1 (no number drawn).
- **Pictograms** (refs/icons: svg, png1x, png2x, icons.json; 139 icons, the other 136 byte-equal; none looks like an existing picto):
  `CORRODE` = metal plate with two big acid bites in its top edge and a drop falling in (STATUS, VIRUS colour); `THORNS` = bramble stem with three thorns pointing out (DEFEND);
  `CHARGED` = full battery cell, three charge bars (STATUS; the TIME BOMB waiting wedge, both sides). CHARGED has no card of its own; it is the wheel state sticker glyph.
  `PIC10.*` is defined in fw1 `nf8_pictos.js`, status "ruled".
- **Wheel status stickers** (refs/vector/wheel/stickers/, layers.json = index, `<name>.svg` full, `<name>/<role>.svg` parts, `png/<name>.png` at 2x): the existing `statusWV` look from wv1 `wv1_lib.js`, nothing redefined.
  Filled = harms: CORRODE (black face, hot-red rim, white glyph, as VIRUS / JAM / MARK). Hollow = helps: THORNS and CHARGED (white face, cyan glyph; print style = cyan outline on dark plate, as the block / immune stickers).
  Names `<KIND>_<style>_<tag>`: style `slap` (ours) or `print` (corp), tag `n1` / `n2` (stack number) or `nocount`. CORRODE and THORNS are counts (stack number drawn); CHARGED is a wedge state, not a count: `CHARGED_*_nocount` is the one to use, `CHARGED_*_n1` exists only for a count if the designer wants one. VIRUS `n1` is included for comparison.
  Roles in paint order: slap = shadow (die-cut paper border + drop shadow), body, icon, count; print = body, icon, count. The count is `<text>` (Godot drops text: draw it from `parts[].attrs`: x, y, font size, family, fill, anchor).
  svgs are centred on the sticker centre (box_px, face sticker_size_px 70 x 42 with a count, 46 x 42 without); the slap tilt (+-6 deg, random per sticker) is `tilt_transform` and is already in the full svg, not in the part svgs.
- **How Godot places them** (same rule as the existing stickers, wv1 `wv1_pages.js`): they sit in the wedge_st layer. Per wedge, list its statuses in this order: harms (VIRUS, JAM, MARK, CORRODE), block, immune, then the helps (THORNS, CHARGED).
  Position = wheel centre + rSt along the wedge's angle (rSt about 228 px in the 1920 x 1080 stills, wv1_pages.js `rSt` is 226-250 by wheel style); with n stickers each is offset by (m - (n-1)/2) * 15.5 degrees along the rim and drawn at scale 1 (one sticker) or 0.8 (two or more). Ours use `slap`, corp use `print`.
  Layer order inside wedge_st is by that list (later on top). refs/wheel/idle stills are unchanged (no wedge there carries the new statuses): the sheet composites them for the look only.
- **Not drawn (no wheel sticker exists yet)**: WEAKENED, TOXIN and EXPOSED. The wheel draws only VIRUS, JAM, MARK (harms) and block / immune; `SGLY` in wv1_lib.js has no entry for them.
- Re-exported with `export_nf8.py` (layout, cards, masks, vectors, bands for CORRODE + THORNS; `--only icons` for the pictos; `--only stickers`). `pk_common.fw_files` reads the NF8 chain (PK_NO_NF8=1 gives NF7).
- Generators: fw1 `nf8_pictos.js`, `nf8_cards.js`, `build_nf8.py` (`NF8_KIT_FILES`); wv1 `nf8_stickers.js`, `build_nf8_wheel.py`. Sheet: D:/rc_tmp/critic/nf8/sheet.png (`export_nf8.py --only sheet`).

## NF9 (2026-12-09): wheel status stickers WEAKENED, TOXIN, EXPOSED — nf9, designer "NF8 review 3A"
- New in `refs/vector/wheel/stickers/` (same file set as NF8: svg, role parts `shadow`/`body`/`icon`/`count` (print: no shadow), png 2x, entries appended to `layers.json`; every NF8 / VIRUS file is unchanged): `WEAKENED_{slap,print}_n2`, `TOXIN_{slap,print}_n1`, `EXPOSED_{slap,print}_n1`. Slap = ours, print = corp.
- All three are harms, so filled (black face, hot-red rim, white stack number; print: dark-red face). The glyph is filled in the family colour from port_params.json: WEAKENED = JAM `#1fe0ff` (glyph = `picto_DOWN`, the N slot of the WEAKENED card), TOXIN = DRAIN `#34f5a0` (`picto_TOXIN`; **stand-in**: port_params marks DRAIN "orchestrator default, designer to confirm"), EXPOSED = MARK `#ff2a5f` (`picto_EXPOSED`). The colour is in `layers.json` (`glyph_colour`, `family`, `family_colour_source`).
- Placement is the NF8 rule: wedge_st layer, harms first in the order VIRUS, JAM, MARK, CORRODE, WEAKENED, TOXIN, EXPOSED. The wheel stills in refs/wheel/ are unchanged. "Not drawn" in the NF8 section is now outdated for these three.
- Generators: wv1 `nf9_stickers.js` (glyph colour applied by wrapping `glyphWV` for one `statusWV` call; `statusWV` untouched), `build_nf9_wheel.py`; art-pass `export_nf9.py` (`--only stickers,sheet`). Sheet: D:/rc_tmp/critic/nf9/sheet.png.

## NF10 (2026-12-09): harm sticker icons in their family colour — nf10, designer 1A
- Every filled (harm) sticker now draws its icon in its family colour (port_params.json): VIRUS `#b052ff`, JAM `#1fe0ff`, MARK, CORRODE = VIRUS family `#b052ff`, WEAKENED = JAM `#1fe0ff`, TOXIN = DRAIN `#34f5a0` (still a stand-in), EXPOSED = MARK family. **Tint:** MARK red `#ff2a5f` is the rim red (and sits on the dark-red print face), so MARK and EXPOSED use the lighter tint `#ff7f9f` (MARK red mixed 40 % with white). No other family needed one.
- Replaced in `refs/vector/wheel/stickers/` (slap and print, svg + `icon.svg` part + png 2x + `layers.json` entries; faces, rims, tilt, count unchanged, so only the `icon` part differs): `VIRUS_*_n1`, `CORRODE_*_n2`, `EXPOSED_*_n1`. WEAKENED and TOXIN were already in their family colour (files unchanged). JAM and MARK have no sticker files in this kit (Godot recolours the glyph; sheet shows them). Hollow (help) stickers untouched.
- Generators: wv1 `nf10_stickers.js` (same glyph wrap as nf9), `build_nf10_wheel.py`; art-pass `export_nf10.py` (`--only stickers,sheet`). Sheet: D:/rc_tmp/critic/nf10/sheet.png.

## NF11 (2026-12-09): inverted corp status stickers — nf11, designer "keep inverted"
- New style `corp` in `refs/vector/wheel/stickers/` (svg, role parts body / icon / count, png 2x, `layers.json` entries with `family_colour`, `dark_colour`): `VIRUS_corp_n1`, `CORRODE_corp_n2`, `WEAKENED_corp_n2`, `TOXIN_corp_n1`, `EXPOSED_corp_n1`, `THORNS_corp_n1`, `CHARGED_corp_nocount`, `CHARGED_corp_n1`. Existing files are untouched (slap and print stay).
- Rule = the port's `FwWheelKitSticker._invert_part` (port-campaign-b, FWB27, `CORP_CHIP_STYLE = inverted`): body fill = family colour, outline = the print body's dark fill; icon: family shapes -> dark, `#000` details -> family, `#fff` -> dark; count -> dark. Dark per sticker = print body fill (harm `#2a0b12`, hollow `#0a2430`). Family: VIRUS / CORRODE `#b052ff`, WEAKENED `#1fe0ff`, TOXIN `#34f5a0`, EXPOSED `#ff7f9f`, THORNS / CHARGED `#2fd6ff` (the print outline).
- JAM and MARK: no kit files and the port does not draw them, so no corp variant (colours stay JAM `#1fe0ff`, MARK tint `#ff7f9f` if one is ever needed).
- Known quirk (inherited from the print sticker, not new): the VIRUS icon is wider than the chip and overhangs its left edge; Godot's crop shows it fitting, so check the VIRUS icon scale if it matters.
- Generators: wv1 `nf11_stickers.js`, `build_nf11_wheel.py`; art-pass `export_nf11.py` (`--only stickers,sheet`). Sheet: D:/rc_tmp/critic/nf11/sheet.png.

## NF12 (2026-12-09): FIELD REFIT picto + wheel sticker — nf12, designer 1B
- **Picto** `refs/icons/picto_FIELD_REFIT` (svg, png1x, png2x, `icons.json`): an hourglass in the CARD_LOCK picto style (one white shape, ink outline, ink sand in the lower bulb, a thin stream through the neck and a little sand on top; category STATUS). Not a round clock (CLOCK / LATE), not CHARGED's battery cell, not the BOLT.
- **Stickers** in `refs/vector/wheel/stickers/` (svg, role parts, png 2x, `layers.json` entries + `note_nf12`): `FIELD_REFIT_{slap,print,corp}_{n1,n2}`; the count is the **turns left** (n1 = clears at the end of this turn, n2 = one more turn after this). Help = hollow like THORNS / CHARGED: slap white face + ink rim, print dark face + cyan rim, corp = the NF11 inversion (body = family colour, icon / outline / count dark `#0a2430`).
- **Colour (STAND-IN, designer to confirm):** amber `#ffb21f` (port_params LATE, the timing colour). It is not a status family colour (those are `#b052ff`, `#1fe0ff`, `#34f5a0`, `#ff7f9f`, `#2fd6ff`). On slap / print only the icon is amber; on corp the whole body is amber.
- **Where Godot shows it (my read of v24, verify against the port):** it only exists on corp wedges (a mode card on a corp wedge stays one more turn), so it is the **corp chip** `FIELD_REFIT_corp_n<turns left>` in the wedge_st layer of that wedge, after the helps (THORNS, CHARGED), i.e. beside a CHARGED chip; same slot rule as NF8 (15.5 deg steps, scale 0.8 with two or more). The slap / print variants are for parity only. The chip replaces the number when the count changes (n2 -> n1); at 0 the card clears and the chip goes.
- Generators: wv1 `nf12_picto.js`, `nf12_stickers.js` (reuse the NF10 glyph wrap and NF11 inversion unchanged), `build_nf12_wheel.py`; art-pass `export_nf12.py` (`--only icons,stickers,sheet`). Sheet: D:/rc_tmp/critic/nf12/sheet.png.

## NF19 talent wheel (2026-12-10): NF18 Look B as a kit — nf19, designer "NF18 review 1B 2A" (Look B, family table as proposed)
Files: `refs/perks/talent_wheel/` — `talent_wheel_look.json` (the one data file), `paper_page.png`, `ink_wheel.png`, `ink_slot/<slot>.png` (10), `fill/<FAMILY>_<slot>.png` (4 x 10), `drips_atlas.png`, `picto/<ID>.png` (15), `names/<ID>_<slot>.png` (15 x 6), `slots.svg` (slot polygons), `golden/` (see below). All png are straight-alpha RGBA at 2x; the json says where each goes.
- **Units.** `poly_ref` = ref units of `talent_wheel_geom.gd` / `talent_fill.json` (core r 46, wheel edge 250). Every other number in the json (`poly`, `centre`, layer `x`, `y`, drips) is **game px at 1x, origin = wheel centre, y down** = ref * 1.12. A layer png is 2 png px per game unit (png px = ref * 2.24): draw it with top-left (x, y) and size (w / 2, h / 2). Use `poly_ref` with the existing geom numbers and scale the pngs by 1/2.24 per png px if the port draws in ref units.
- **Data in the json.** `families` (WHUE hues + the 3 paint colours of PAINT_RECIPE section 3), `talents` (id, name, family, why, rule: the accepted 2A table), `slots` (id, ring, kind core / lobe / thin, polygon, centre, mid_deg, r0, r1, drip spawn points, per-slot ink outline; thin: `text` = font, arc baseline recipe, flip, rot_deg, arc span, steepness limit; lobes + core: `picto.centre`), `fills`, `pictos` (png, offset, **scale per inner slot**), `names` (png, offset, lines, font_size_game, Rv_game, flip, fit), `drips_rule`, `ink`, `layouts`, `layer_order`.
- **Layer order**, back to front. 1 `paper_page.png` (optional: the notebook page; skip it when the screen has its own backing). 2 per slot, in `slots[].order` (core, r0_0..2, r1_0..2, r2_0..2), for the slot's talent: (a) `fill/<family of the talent>_<slot>.png`, normal blend; (b) its drips; (c) lobes and core: `picto/<ID>.png`, thin rings: `names/<ID>_<slot>.png`, both normal blend. Later slots draw over earlier ones (the overspray halo and drips run a little past the slot line). 3 the ink, on top of everything.
- **Ink.** `ink_wheel.png` is the whole ballpoint wheel (all 10 outlines; colour = ink, alpha = stroke with grain baked); it is drawn for **every** slot, filled or not, so an empty slot is just its outline. Blend = multiply with alpha: `out = rgb * (1 - a * (1 - ink.rgb / 255))`, `a = ink.alpha * (1 - 0.45 * paint_alpha)`, where `paint_alpha` is the union alpha of everything under it (render slots into a SubViewport and read its alpha; the golden compositor does exactly that). `ink_slot/<slot>.png` is the same stroke set for one slot (identical to that slot's part of the wheel) for per-slot effects such as hover or a single empty slot; do not draw both.
- **Fill.** One baked layer per family x slot (spray edge, speckle halo, overspray in a second family hue, bubbles, all in the png alpha). A talent picks `fill/<its family>_<slot>.png`; no shader. **Choice: baked, not one tileable texture + mask + shader.** The look is the ragged spray edge, the speckle halo and the overspray, which are per slot shapes; a tile plus a mask gets the mottle but loses the edge unless the shader rebuilds the noise (4 fbm fields per slot), and 40 pngs cost 8.6 MB on disk and no GPU time. If size matters, tint-by-hue is not possible (the mottle runs through 3 hues per family), so keep 4 x 10.
- **Drips.** `slots[].drips` = up to 4 spawn points per slot ({x, y, variant, length, width}, game units). Per point draw `drips_atlas.png` cell `variant` (cells in `drips_rule.atlas_cells`, native px, anchor `drips_rule.anchor_px` in the cell), stretched in x by `width * 2 / nominal_width_px`, landing on (x, y - 1). Tint = mean fill-png colour (alpha-weighted) over x +- 2.5, y - 9 .. y - 4 game units times 0.93; the atlas R channel is a highlight (blend towards white by R / 255). Drips are the same for every family (same slot, same points). A new slot layout reruns `drip_spawns` (fw1 `nf19_lib.py`).
- **Pictos.** `picto/<ID>.png` = black spray stencil (bridges, fringe) at the lobe cap size, centred on the picto bbox centre. Place it at `slots[].picto.centre`, scale = `pictos.<ID>.scale.<slot>` (already includes the smaller core cap and the NF18 fit inside the slot); top-left = centre + scale * (png x, y), size = scale * (w, h) / 2.
- **Names.** **Choice: baked** (15 x 6 = 90 pngs, 2.7 MB), already bent, flipped and fitted: the graffiti tag (Permanent Marker, pale family-tinted fill, dark outline + shadow) is made per word with jittered glyphs and a bend on an arc of its own radius, which GDScript cannot do per glyph without a custom mesh, and a baked name is exactly what the designer reviewed. Place `names/<ID>_<slot>.png` at its x, y with size (w / 2, h / 2); nothing else. The json still carries the recipe (font, `Rv_game`, `font_size_game`, flip, rot, `lim_deg`, text box depth) for a future runtime path or a 7th thin ring.
- **What replaces FWB35's `talent_fill`.** `talent_fill/` (the NF14 `fit_b` key shape clipped to the slot) is not drawn in Look B; the talent's filled slot is fill + drips + picto / name from this kit. `talent_fill` stays in the repo untouched until the port drops it.
- **Add a talent** (fw1 `tools/art_pipeline/fourwedge`): add its family to `FAMILY` in `nf18_lib.py` (and the talent to the perks data), then `python nf19_run.py --talent NEWID --only pictos,names,json -j 6` (makes `picto/NEWID.png`, its 6 names and the scale table; the fills and ink are per family / slot, so nothing else changes), then from art-pass `python tools/art_pipeline/port_export/export_nf19.py export` and `check`. A new family adds 10 fills: `--only fills,json`. A rebuild of everything: `python nf19_run.py` (~2 min), then `export`.
- **Golden** (`golden/`): `composite_all_filled.png` and `composite_half_empty.png` are rebuilt by `export_nf19.py compose` from the kit files only (the compositor is `compose_wheel` in `export_nf19.py`, numpy + PIL, no fw1 imports); `nf18_render_*.png` are the NF18 renders (fw1 3840afc02, layouts 1 and 2); `diff_x4_*.png` the difference x4; `golden.json` the layouts, the numbers and the bands (measured x 1.25); `export_nf19.py check` fails outside them. Diff = per-pixel mean |RGB| difference inside the wheel disc: all filled **mean 3.75, p99 56.0** (blurred r4: 2.31 / 18.0); half empty **mean 6.27, p99 53.7** (blurred 3.68 / 26.0). What the diff is: spray speckle fringes and drip positions (drips come from an atlas and fixed spawn points, NF18 drew its own), the picto fringe re-sampled when scaled, and, in the half-empty wheel, the mottle of the three slots whose (slot, family) pair already has another talent in layout 1 (fills are keyed by slot and family, NF18 by slot and talent; the same generator with family-keyed seeds is 2.3 mean). With every fill seeded arbitrarily the mean was 15.0 / 8.0 (mottle only; the sheet's colours and shapes match). Layer sizes: fills 8.6 MB, names 2.7 MB, golden 9 MB.
- Generators: fw1 `nf19_lib.py`, `nf19_run.py` (kit), `nf19_sheet.py`; art-pass `export_nf19.py`. Sheet: D:/rc_tmp/critic/nf19/sheet.png.
