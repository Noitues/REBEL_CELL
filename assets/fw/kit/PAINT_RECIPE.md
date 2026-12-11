# PAINT_RECIPE: how the port composites paint, torn edges, grain and splats (PK3, 2026-12-06)
Assets, not baked stills: the port draws any wheel state with its own seeds. Every number below is read from the generators (wv1 @ 89aca5f49 `wv1_lib.js` filtersWV / sprayWV / splatWV, `wv2.js` wedgeWV2,
`wv3.js` contact beats; fw1 @ eaae46e47 `fw14_lib.js` filters14) by `export_textures.py`, `export_paint.py`, `export_paint_sprites.py` (rerun: see README). All coordinates are 1x frame px (1920x1080), wheel centre (960, 468), R0 146, R1 372.
Textures: `refs/textures/<name>.png` (1x) and `<name>@2x.png` (2x, same pattern at twice the pixels), all **stitched tiles** (repeat seamlessly), parameters in `refs/textures/textures.json`.
One tile = `size_1x` px of world at 1x (so a 512 tile covers 512 px of the frame; sample with `uv = (world_px + offset) / size_1x`, repeat; at 2x import use the same UV). Pick a random `offset` per wedge from your seed.

## 1. Texture list
| file | size | channels | filter it replaces (generator values) | use |
|---|---|---|---|---|
| torn_disp_0..3 | 512 | RG = displacement, B 128 | wvTorn k: feTurbulence fractalNoise freq .075, 3 octaves, seed 5 + 13k (5, 18, 31, 44), feDisplacementMap scale 11 | torn paper edge of an ours wedge; k = wedge index mod 4 |
| tornp_disp_0..3 | 512 | RG | wvTornP k: freq .11, 3 oct, seed 9 + 7k (9, 16, 23, 30), scale 8 | torn edge of the paint, splat blobs and stamps (`wvTornP` filter) |
| grain | 256 | grey = alpha of the grain layer | wvGrain: freq .8, 2 oct, seed 4, alpha = clamp(-2.2 A + 1.25) | multiply into the paint: colour #3f3859 (the generator's (.05, .04, .1) is linearRGB), alpha = tex x .42 (`o.grain`, default .42), normal blend |
| blot | 512 | grey = alpha | wvBlot: freq .018, 3 oct, seed 12, alpha = clamp(3.2 A - 1.55) | white blotches: colour #fff, alpha = tex x .28, normal blend |
| spray_patch_0..2 | 512 | grey | f14_sp i: freq .045, 2 oct, seed 3 + 7i, alpha factor = clamp(R + .56) | stencil patchy opacity: stencil alpha x tex (multiply), i = hash(key) mod 3 |
| spray_rough_0..2 | 128 | RG | f14_sp i: freq .7, 1 oct, seed 11 + i, displacement scale 1.8 | stencil edge roughness (then blur sigma .45) |
| spray_speck_0..2 | 256 | grey | f14_sp i: freq .5, 1 oct, seed 21 + i, alpha = clamp(13 A - 8.3) | overspray specks: tex x halo x .42, white; halo = stencil alpha dilated 2 px then blurred sigma 3.5 (bake the halo per glyph) |
| blob_lut | 176 x 73 | grey | wvBlur sigma 16 on the paint blobs | texel (x = distance px, y = radius - 8) = alpha of a blurred disc; see 3.2 |
| mist_ATTACK / DEFEND / HEAL / STATUS / NULL | about 200 (NULL 184) | grey alpha | wvMist sigma 9 on the big ink category icon | ink #0b0a10, alpha = tex x .42; centred on the icon slot; clip to the paint sector |
Displacement rule (the SVG feDisplacementMap, exact): `src(p) = source(p + scale * (RG(p) - 0.5))`, RG in 0..1; sample the texture at the OUTPUT pixel p, then read the source (the polygon mask) at the offset position.
Not in the generator: the SVG filter region (-10 % .. 120 % of the bbox) clips the displaced shape; ignore it (nothing is cut in the stills).

## 2. Wedge paint stack (ours wedges), bottom to top
Wedge i: angle a = -90 + 30 x (i + rot) deg (state.json `angle_deg`), k = i mod 4. Per-wedge numbers (colours, blobs, specks, base rect) are in `refs/wheel/<still>_paint.json` (parsed from the generator's SVG); the port generates its own with the rules in 3.
1. **under splats** (`wedge_under`, z below the paper): 24 discs per ours wedge, see 3.1. Normal blend.
2. **paper**: sector a +- 15.4 deg, r from R0 - 3 (143) to R1 + 6 (378), fill #f4efe2, edge displaced by torn_disp_k (scale 11). Shader: `cov = sector(p + 11 * (tex_k(uv) - .5))`, analytic sector test with 1 px smoothstep (polar r and angle from the wheel centre), alpha = cov.
3. **paint group G** (everything 3 to 7 is one group displaced by tornp_disp_k, scale 8, and clipped to the sector a +- 14.2 deg, r R0 + 3 (149) to R1 - 2 (370)); evaluate the stack at `q = p + 8 * (tornp_k(uv) - .5)`, alpha = clip_sector(q):
   1. base: flat type colour hues[0] (ATTACK #ff2a5f, DEFEND #1fe0ff, HEAL #34f5a0, STATUS #b052ff, NULL #8f86ad).
   2. blobs: 10 discs (`SA.blobs` 10), each alpha = blob_lut(distance to centre, r) x opacity, `over` in list order (the generator blurs the composite of unblurred discs; per-blob LUT is the same to the eye: see proof).
   3. blot: white, alpha = blot(uv) x .28.
   4. grain: colour #3f3859, alpha = grain(uv) x .42.
   5. specks: 46 (`SA.speck` 46), unblurred, see 3.3.
4. **mist icon**: the ink category icon, alpha .42, blurred sigma 9 (mist_<TYPE>), clipped to the clip sector, NOT displaced; the icon slot is `P(RA.icon 306, a - 3.4)`, drawn at 1.18 x the ink icon size (118 ATTACK, 104 others).
5. drips, ink icon (spray14 stencil, see 4), value / hp numbers, status stickers: other layers.
Corp wedges are flat vector (no torn edge, no paint): refs/vector/wheel/<still>/wedge_paper_NN.svg, nothing to texture.

## 3. Placement rules (what spawns which splat; counts and spread are the generator's, positions are the port's own seeds)
`rng` below = the port's seeded stream; all `R()` are uniform 0..1; hues = WHUE[type] (ATTACK #ff2a5f #ff7a1a #ff3fc0 #ffd21f; DEFEND #1fe0ff #3a6bff #5af0c8 #a64dff; HEAL #34f5a0 #c6ff2e #1fc8ff #ffe23a; STATUS #b052ff #ff3fc0 #4d5bff #1fe0ff; NULL #8f86ad #a59db9 #7f7c92 #9890b2, see the NULL note below).
### 3.1 splat cluster = `splatWV(x, y, rad, hues, n)`
n discs: angle t = R() x 2pi, distance d = rad x (.3 + R() x R() x 1.4), radius r = .8 + R() x R() x 5, colour hues[floor(R() x 4)], alpha .6 + R() x .4. Sprite `disc` (refs/atlas), tinted.
Static per ours wedge (always drawn, under the paper): outer cluster at `P(R1 + 18, a + (R() - .5) x 20)`, rad 30, n 14; inner cluster at `P(R0 - 14, a + (R() - .5) x 20)`, rad 22, n 10 (P(r, deg) = centre + r x (cos, sin)). Placement lists: `placements` in each `<still>_state.json` (role `wedge_under`).
### 3.2 paint blobs (`sprayWV`, wvBlur sigma 16), per ours wedge, centres uniform in the wedge bbox (+-4 px)
nb = 10 blobs; the first round(nb x .62) = 6 are main: colour by q = R(): q < .4 mix(hue0, white, .38), q < .7 mix(hue0, black, .22), else hue0; radius 30 + R() x 44; alpha .8 + R() x .2. The other 4 are accents: colour hues[1 + floor(R() x 3)], radius 16 + R() x 26, alpha .55 + R() x .3.
### 3.3 specks (46 per ours wedge, uniform in the bbox, inside group G so they get the torn displacement), q = R()
q < .42: ring speck r = 2 + R() x 5.5, fill hues[floor(R() x 4)], white stroke alpha .75, width .8 + r x .22, element alpha .9. q < .72: ink speck r = .8 + R() x 2.4, #0b0a10 alpha .85. else white speck r = .7 + R() x 1.8, alpha .9. Sprite `disc` / `disc_ring`.
### 3.4 event splats (SEND IT, `wv3.js`; fade = 1 - ramp(t, e1 + .2, e1 + T3.persist .9); eo = ease-out)
- ours ATTACK contact on a wedge (t >= contact c): blob = irregular closed polygon (`blobD`, 30 points, radius r = 22 x (.95 to 1.03, 12 % of points 1.18 to 1.43), colour = type hue, filter wvTornP3) + splat cluster rad 58, n 24 at the hit point, both scaled `.4 + .6 x eo(u / .06)` (u = t - c) and faded; plus a drip: line from (px + 6, py + 14) downward length 46 x eo(ramp(t, c + .04, c + .5)), width 5, round cap, end disc r 4.4.
- ours STATUS applied: blob r 30, alpha .85, wvTornP3, + cluster rad 52, n 18 at the status slot (`P(RA.st 228, ja)`), same pop-in and fade.
- corp hit on an ours wedge (damage > 0): one paint flake, `shape_` path M-11,-7 L9,-10 L12,5 L-2,11 L-12,4 Z fill = wedge hue0, stroke paper #f4efe2 1.6, flung from the hit point: v = ((R() - .5) x 60, -40 - R() x 30) px/s, gravity 140 px/s^2, spin (R() - .5) x 360 deg x fu, alpha 1 - fu, fu = ramp(t, c, c + .55); at u < .1 four white sparks (`line`, 1.4 px) at angles q x 1.57 + .6 rad from r 8 out to 14 + u x 120.
- corp stamp / THREAT: `stamp3` (ring + glyph, filter wvTornP, red #ff2a4a) at the status chip; corp scan / flash / hit arcs and rings are lighting (state.json `sendit_lighting`), not sprites.
- spin (wv5): per ours wedge `F5.flecks` 7 flecks flung past the rim (width 2.2 + R() x 2.8, hue random of 4, fly .085 x speed, cap 150 px, then fade); 3 smears and the wet streaks are the drip pass (port_params.json `drips`). Not present in the five stills (spin end shows none).
Placement lists carry id, sprite, x, y, scale (radius / length px, `scale_xy` for rects), rot_deg, colour, outline, blend (normal | add), alpha (effective), z (role order x 100000 + document order), role, wedge, class (splat_disc, ring, spark_line, stamp, blob, rect, text, shape, glow, polyline_or_sector). `polyline_or_sector` rows have no sprite: long outlines (beams, sector flashes) are in the layer SVGs and in `sendit_lighting`.

### NULL wedge (fifth type, NF24; designer 2026-12-10 "A, muted spray")
A NULL wedge uses the same stack as 2 to 4 with these numbers (hues in 3 above; `whue_NULL.json` in fw1 nf23_kit/A has them as data): **8 blobs** (not 10), **20 specks** (not 46), **drips x0.5**, **under-splat x0.6** (3.1 cluster scale), base = hues[0] #8f86ad, grain .42 and blot .28 unchanged. Icon: `refs/icons/{svg,png1x,png2x}/wedge_NULL_{ink,type,outlined,white}` (ring r 38 / 27 + 45 degree bar, ink **#2e2a42**; outlined / white stroke 9; type = #8f86ad); mist `refs/textures/mist_NULL(@2x).png` (184 px, icon 122.7 px, ink #0b0a10 x .42, listed in mist.json). **No value number and no zz are drawn** on a NULL wedge. The hp ring and the status stickers are kept (default; designer to confirm). Regenerate: fw1 `tools/art_pipeline/fourwedge/nf24_kit.py`.

## 4. f14 spray stencil (numbers and icons on the wedges and the cards)
Per glyph, key hash h = fold of `h x 31 + char` (start 7), i = h mod 3: (1) a = glyph alpha x spray_patch_i(uv); (2) displace a by spray_rough_i, scale 1.8; blur sigma .45 (soft); (3) specks = spray_speck_i x halo, white, alpha x .42 (halo = glyph alpha dilated 2 px then blurred sigma 3.5); (4) draw specks under the soft glyph.

## 5. Proof (item 2): idle_clean, rebuilt with only sample / multiply / mask / offset / analytic sector test
`tools/art_pipeline/port_export/proof_paint.py` (numpy; the 6 ours wedges' paper + paint are rebuilt from `idle_clean_paint.json` + the textures; corp plates, ink, drips, hub, needles, tags, backdrop, under splats and the mist icon are the generator's vector layers rendered in Edge, i.e. what Godot's SVG import draws).
Metric: parity_v2.py vs refs/wheel/idle_clean.png, bands = refs/bands.json v2. Region numbers (blur mean / p99 / edge SSIM; band in brackets):
| region | world noise (exact seeds) | shipped tiles, own offsets | band |
|---|---|---|---|
| wedge_04 (ours DEFEND) | 1.87 / 11.4 / .968 in band | 6.97 / 40.6 / .856 in band | 22.5 / 61.3 / .693 |
| wedge_01 (ours ATTACK, with drips) | 1.12 / 5.9 / .976 in band | 6.95 / 22.6 / .864 in band | 25.8 / 74.4 / .634 |
| drips (pooled drip region) | 1.57 / 7.0 / .982 in band | 3.64 / 15.3 / .903 in band | 37.5 / 94.5 / .103 |
| wedge_02 (corp ATTACK, vector only) | 2.03 / 40.9 / .951 out | 2.29 / 42.4 / .942 out | 1.44 / 41.4 / .961 |
All 6 ours wedges are in band in both variants. Totals vs the PK1 PNG: 11 of 17 (world), 10 of 17 (tiles); the generator's own layers rendered in this Edge (`real`) also score 11 of 17: the 6 misses (7 for tiles: wedge_06 also, a corp plate next to torn ours edges) are corp / needle regions with tight bands, which fail by the Edge-render vs PK1-PNG raster difference (README PK2: 1.3 to 1.9 mean abs), not by the textures. Against the Edge render of the generator's own layers (same renderer, same bands) both variants are 17 of 17 in band; ours wedges: world 1.3 to 1.9 mean, SSIM .97; tiles 4.6 to 7.0 mean, SSIM .85 to .88 (the tiles' edge shape differs by seed, as the bands allow).
Outputs: refs/proof/proof_idle_clean.json (all regions, both comparisons), refs/proof/idle_clean_sheet_ref_real_world_tile.png (wheel box: reference | Edge layers | world | tiles, half size), refs/proof/idle_clean_<variant>_wheelbox.png.
Differences from a Godot shader: blobs by LUT per blob (not group blur: Godot would render the blob layer to a SubViewport and blur it once, closer still); the displacement is sampled bilinear (Chrome samples nearest); the mist icon here is the Edge raster, in Godot the mist_<TYPE> texture.
