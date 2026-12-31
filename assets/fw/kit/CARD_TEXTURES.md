# CARD_TEXTURES: the card face filters as reusable tiles for B3d (NF3, 2026-12-08)
Godot's ThorVG ignores feTurbulence / feDisplacementMap / masks, so the card-face filters reach Godot as tiles + this recipe (never per-card composites).
Regenerate: `python tools/art_pipeline/port_export/export_nf3.py bake` (tiles + textures.json `card_*` entries), `... check` (recompose + numbers + sheet).
Parameters are regex-read from fw1 @ bd457316d `tools/art_pipeline/fourwedge/` (fw11_lib.js, fw12_lib.js); existing wheel / spray textures are untouched (byte-equal).

## What filters the 86 cards really use (audit of refs/vector/cards/*.svg, all 86)
Only six filter ids appear: `f9_sh` (drop shadow: feGaussianBlur 3 + offset 2,5; no noise, draw it as a blurred offset copy), `f11tn5d6370025095` (zine toner = item 1),
`f12_wax` (item 4), `f14_sp0/1/2` (spray stencil: already baked as `spray_patch_k / spray_rough_k / spray_speck_k`, PAINT_RECIPE.md, same parameters, seeds 3+7k / 11+k / 21+k;
the card SVGs carry k = 0, 1, 2 exactly as the textures), plus dotPat9 patterns (item 5). **No sticker grain filter exists on the locked + NF1 cards** (see item 2).
Space: every filter runs in the filtered element's user space = card local units (the card root group is `translate(144,144) scale(0.62)` on the 288 card, further nested scales
apply). A tile's "1x" file is 1 texel per local unit, "@2x" is 2 texels per local unit (use @2x for anything shown at card 1x or larger; the grain is near Nyquist at 1x).
Tile phase is free: offset the UV per card from the card seed (same rule as the wheel textures). Tiles are stitched, so they repeat seamlessly.

| file | tile (local units) | channels | source | use |
|---|---|---|---|---|
| card_zine_grain(.png, @2x) | 512 | R = speckle alpha, G = streak alpha, B 0 | fw11_lib.js:26-31 filters11 `tn`: speckle fractalNoise f .95 oct 2 seed 7, alpha = clamp(12 R - 7.1); streak f .012 x .55 oct 2 seed 21, alpha = clamp(9 B - 5.1) | zine toner (item 1) |
| card_newsprint | 512 | RGB opaque | the same two masks composited over #0d0e12 in #5d6370 | dark zine ground (item 3) |
| card_wax_skip | 128 | grey = coverage | fw12_lib.js:10-13 f12_wax: fractalNoise f .55 x 1.4 oct 2 seed 17, alpha = clamp(-6 R + 4.25) | dry-drag skips (item 4) |
| card_wax_disp | 256 | RG displacement, B 128 | fw12_lib.js:14-15: f .09 oct 2 seed 5, feDisplacementMap scale 3.2 | wax edge wobble (item 4) |
| card_halftone_p6_r135 / p6_r15 / p6_r16 / p6_r17 / p55_r16 | one lattice cell (6 or 5.5 units), 4 / 8 texels per unit | grey, dot 255 on 0 | fw9_lib.js:66 dotPat9(id, base, dot, r, p, 45) | halftone (item 5) |

## 1. card_zine_grain: the clover zine grain (the full-size rect the port dropped)
It is not one rect of grain: `toner11(x,y,w,h,spk,str,f)` draws a `#fff` rect with filter f11tn over the zine disc (clipped by the disc `clipPath`). Result = feMerge(streak under, speckle over), both flat colour `spk` = **#5d6370**:
speckle alpha = `R_tile` (full opacity), streak alpha = `G_tile * 0.25` (flood-opacity `str` = .25). Composite over the zine body (ground + radial wash + halftone dots, below): normal blend,
colour #5d6370, per-pixel alpha as above, sampled at `uv = (local_xy + offset) / 512` (repeat). Only `f` = .95 / `str` .25 occurs in the locked + NF1 set (13 cards: ALL COUNTER DRAIN EXPOSED_V21 FOLLOWUP JAM MARK PROBE RAMPAGE REFLECT TOXIN VIRUS WEAKENED).
The generator also has toner variants (str .8 f .8; str .9 f .7 on `tape`) that no locked card uses; they are not baked (rebake with another f if a style returns).
Region: the rect covers the whole zine disc box (-r..r), so one full-disc quad with the clip is enough.
## 2. card_sticker_grain: not present, no tile shipped
The "sticker grain" in fw1_lib.js:23-27 (`stk` die-cut shadow + matte grain, `f_grain` in fw7_lib.js:43) belongs to the early FW1 / FW7 sheets; none of the 86 card SVGs references it
(`grep f_grain|f_stk refs/vector/cards/*.svg` = 0). Cost / mark stickers on the locked cards are: die-cut paper stroke (flat #f3f1ea), halftone body, `f9_sh` shadow, and the cost digits drawn by grease pen (f12_wax, item 4) or
spray stencil (f14_sp, spray_* textures). If the designer wants grain on stickers, that is a new look, not a port gap.
## 3. card_newsprint: the dark zine ground (VIRUS, DRAIN and the other 11 zine cards)
No separate newsprint filter exists. It is: flat `#0d0e12` rect, then the radial wash `zw11` (radialGradient cx .72 cy .25 r .8 over the rect -140..140, stop 0 #5a606c opacity .55, stop .55 opacity 0; light grounds use `zw11l`, #000 .22 at cx .25 cy .8 r .85 / .6), then the halftone dot circles (vector, #5d6370), then the toner of item 1.
`card_newsprint` is the ground + toner already composited (a reusable tile, not a per-card bake) for a single-sample ground; draw the radial wash as a gradient above it and the dot circles as vectors, skip the item-1 pass.
## 4. card_wax: f12_wax (grease pen: the cost digits and the NOW / grease marks)
Order (feComposite `in`, then displacement): `mask = card_wax_skip` sampled at local xy (aspect: tile is square, the noise inside is stretched .55 x 1.4); `c = source_rgba * mask` (multiply the stroke alpha, premultiplied); then displace `c` by
`card_wax_disp`: `out(p) = c(p + 3.2 * (RG(p) - 0.5))` in local units (x from R, y from G; B ignored). Same recipe as torn_disp (RG, B 128). Filter region -20% .. 140% of the stroke bbox (give the quad that margin).
The spray14 stencil roughness is NOT separate: use the existing spray_rough_k (scale 1.8, 128 tile), spray_patch_k and spray_speck_k exactly as PAINT_RECIPE.md section 1/3 (blur .45, halo = alpha dilated 2, blur 3.5, specks alpha .42).
## 5. card_halftone: dotPat9
Pattern: cell p x p local units, dot of radius r at the cell centre, **lattice rotated 45 deg** (`patternTransform rotate(45)`), user space of the sticker body (card local units, so it scales with the card; at the card scale 0.62 x item scale the dots are ~1 px).
Colour: `result = mix(base, dot, tile)` with tile = grey/255 (tile 0 = base colour, 255 = dot colour). Base / dot per card: body `base`, dot = darkened base (dk7 .42 for the body, lt7 for the light 'l12' highlights, 1.5 r); p 6 r 1.6 / 1.7 (body), p 5.5 r 1.6 (the activation chevron / NOW family), p 6 r 1.35 (black zine halftone `ZINE21`: #0d0e12 / #5d6370; used by the EXEC sticker, not on the 86 face SVGs) and r 1.5 (light highlights). A rotated lattice has no integer tile, so the tile is the unrotated cell and Godot rotates the UV by 45 deg (`uv = rot45(local_xy) / p`, `fract`). The base/dot colours of every pattern are readable from the card SVG `<pattern>` fills.
The "black zine halftone" differs only by r 1.35 + colours, so it uses card_halftone_p6_r135.
## 6. FORTIFY: chevron and gem dots
The NOW chevron (top right, `marks`) = die-cut paper stroke + dotPat9 5.5 / r 1.6 fill (**card_halftone_p55_r16**) + `f9_sh` shadow; no noise. The gem (cyan shield gem in the body) = vector polygon with halftone p 6 r 1.7 (**card_halftone_p6_r17**, colours #1fe0ff / #107080).
The shield body = halftone p6 r1.6 (#b8c4d4 / #6b727b) + highlight p6 r1.5. The rivet / gem "dots" (the row of circles along the shield top) are plain vector circles, no tile. The "3" and the "FORTIFY" title are spray stencil (spray_patch / rough / speck); the cost "1" is grease pen (card_wax_*).
So FORTIFY needs: halftone (5), spray (existing), wax (4); not zine grain / newsprint. No extra tile.
## 7. Check render (Edge)
Full card SVG (refs/vector/cards, the stacked role SVGs are approximate because z-runs interleave) rendered at 1x, over grey 128, with f11tn / f12_wax / f14_sp noise replaced by the @2x tiles through feImage (tiled, offsets fixed; f9_sh kept; halftone patterns kept as in the SVG).
Numbers (refs/textures/card_textures_check.json), mean abs / p99 per channel, 0..255:
| card | tiles vs full SVG (original filters) | full SVG vs refs/cards PNG |
|---|---|---|
| FORTIFY | 0.43 / 13 | 12.4 / 225 |
| VIRUS | 0.74 / 22 | 10.5 / 221 |
| DRAIN | 0.71 / 22 | 8.4 / 219 |
The right column is a font artefact, not the tiles: the card SVGs have no embedded fonts and the headless Edge page loads none, so titles and digits fall back (visible in the sheet), the ref PNGs were made with the generator fonts (FONTS.md). Use the left column. Noise is not phase-identical (stitched tiles), the p99 is the grain.
Sheet: D:/rc_tmp/critic/nf3/sheet.png (rows FORTIFY, VIRUS, DRAIN; columns ref PNG | full SVG original filters | tiles recomposed).
