# UNREACHABLE — what the HTML/SVG look uses that Godot 2D may not reach at frame budget (PK1 draft, designer rules)
Budget assumption: 60 fps, wheel + 12 wedges + SEND IT effects on one screen. "Bake" = generate once per card / per wedge state into a
texture (SubViewport or Image) and draw the texture. Rule column is for the designer: drop / approximate / fake with the named technique.

| # | HTML/SVG feature (source) | Used for | Proposed Godot technique | Risk |
|---|---|---|---|---|
| 1 | feTurbulence + feDisplacementMap (spray14 stencil filter, f12_wax, wvTorn / wvTornP) | rough die-cut, torn paper edge, grease-pen wobble, stencil numbers | bake: displace the polygon with FastNoiseLite once per card / wedge, keep as mask texture; pen = Line2D + noise texture | medium, edge shape will not match pixel for pixel (bands cover it) |
| 2 | feGaussianBlur sigma 16 / 5 / 6 (wvBlur, wvMist, wvGlow, f9_sh shadows) | spray blobs, mist puffs, drop shadows, bloom | pre-blurred radial-gradient sprites for blobs and mist; shadow = offset darker copy or one shared shadow texture; glow = WorldEnvironment 2D glow or additive sprite | low |
| 3 | Halftone dot patterns (dotPat9 `<pattern>` 1.6 px dots at 45 deg, black zine, grain) | every sticker face | bake a tiling dot texture, shader samples it in sticker UV (not screen space), or bake into the card texture | low |
| 4 | mix-blend-mode: screen highlight strip on titles (tag11), additive light in CORP_FX wv4 (add4 / blm4: bloom, flash, beams, sparks, scan bars) | corp SEND IT gestures | CanvasItemMaterial blend_mode ADD on Polygon2D / Line2D / gradient sprites; bloom = 2D glow, not per-effect blur | low-medium |
| 5 | Chromatic shake: two offset sector outlines red / cyan, 7 px, 0.2 s | corp hit on our wedge | two Line2D with additive material, tweened offset by sendit_motion.json `chromatic_shake` | low |
| 6 | feTurbulence wvGrain / wvBlot (watercolour granulation over spray) | wedge paint | noise texture multiplied in the wedge shader (static, baked with the wedge) | low |
| 7 | Seeded rng8 randomness (spray blobs, specks, splats, drips picking, flakes) | all paint | NOT byte-reproducible. Godot picks its own seeds; parity is by bands, not pixels. Option: export blob / speck lists per wedge (not exported in PK1) | designer decision |
| 8 | Per-frame regenerated SVG (the whole wheel re-rendered every frame, ~1 s/frame offline) | animation | split in layers: baked wedge textures (rebuilt only when a wedge changes), tweened sprites for effects | high if not layered |
| 9 | Drips (pooled at the die-cut) | wheel | DripPass port: per-pixel rule needs the wedge paint mask as input (build once per wedge change, cache by seed + wedge state as DripPass does); stop line = die-cut mask | medium |
| 10 | Wet-paint spin: curved streaks, smears, flecks per drip | spin | Line2D per drip (about 40-80) + a few GPUParticles2D / pooled sprites for flecks; fades by tween | medium |
| 11 | Camera push-in 3 % toward the wedge | take / loss / THREAT | Camera2D zoom or scale a parent CanvasItem about the focus point | none |
| 12 | feDropShadow on slap stickers | status / buff stickers | shared soft shadow texture under each sticker | low |
| 13 | Google fonts (Anton, Oxanium, Big Shoulders Stencil Display, Bungee, Black Ops One, Permanent Marker, Rock Salt, IBM Plex Mono, Saira Stencil One, ...) | all text | import the same OFL TTFs as FontFile; stencil numbers are text + the spray filter (item 1), so bake them per number | low, licences to check |
| 14 | clipPath / stroke-offset die-cut silhouette (sticker12: stroke 2*(7+3.2) units under every item) | sticker outline | Geometry2D.offset_polygon on the union of the item polygons, once per card at load | low |
| 15 | SVG `filter` stacks on groups (spray + wax + shadow per element) at 90+ elements per card | cards | bake each card once to a texture; draw one sprite per card | none if baked |

## Could not export (listed, not hidden)
- The card art (illustrations) as separate layers: exported as one `art` element per card (bbox + pictures in refs/cards); the item lists in
  ICO14[...].items() are path data in the generator, not exported as JSON.
- Per-wedge spray blob / speck / splat placement (seeded); only drips are exported (state json `drips`).
- Tween samples for TAKEN / LOST beats, THREAT pre-roll, late rings, virus tick, spark positions: windows only (sendit_motion.json `not_sampled`).
- Bands are PROPOSED from the reference's own sigma-1.5 blur, no Godot render exists yet; tune after the first parity_sheet run.
- Die-cut: generator gives 7 sticker units = 5.9 px at 1x (the brief said 5 px); both in port_params.json.
- The wheel stills include the UI around the wheel (corp plate, hand, SEND IT); only the wheel box is in scope for bands.

## PK2 update
- "Card art as separate layers" is now exported (refs/vector/cards, 61 of 65 cards in roles; 4 custom-svg cards stay one art layer). Per-wedge spray blob / speck placement is still not exported as lists (seeded; the layers are
  exported as SVG per wedge, and the reseeded calibration says how far a different seed may drift: refs/bands.json).
- Godot's SVG importer drops filters, patterns, `<text>` and blend modes: the layer SVGs are for shapes / geometry (die-cut paths, paint blobs as circles, arches as paths) and for a browser-side check, not for direct import of the finished look.
- Bands are no longer the sigma-1.5 self-blur proposal: they are seed-calibrated (refs/bands.json v2).

## PK3 update
- Rows 1, 6 and the spray stencil (f14) now ship as tileable texture assets plus a recipe (refs/textures, PAINT_RECIPE.md); the proof shows ours wedges inside the v2 bands with the shipped tiles. Row 7 (seeded placement) is answered by the placement rules in PAINT_RECIPE.md section 3 and the per-still lists (`placements`, `_paint.json`).
- Still outside the shader proof: blobs are per-blob LUT (generator blurs the composite), displacement is bilinear (Chrome nearest), the blur / mist / glow steps use pre-blurred sprites.
