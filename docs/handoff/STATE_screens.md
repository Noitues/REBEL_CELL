# STATE — screens (FW3 four-wedge look lab) — 2026-12-06

| | |
|---|---|
| Branch / commit | port-b/fw-lab, FW3 commit on top of c655524ff (pushed: no) |
| Reason | context threshold, HANDOFF with the top gaps |

## Done
Fonts (Bungee, Big Shoulders at wght 900, IBM Plex Mono) in assets/fonts and used by FwSvgText (FwKit.font_for); FwWedgePaint rebuilt per
PAINT_RECIPE (torn_disp/tornp_disp/grain/blot/blob LUT/specks/mist, own seeds; CPU bake with sample/multiply/mask/offset, the same ops as a
shader); own-seed under splats; SEND IT event splats/blobs/stamp bodies from `placements` (FwPlacements); outlines fixed (only the THREAT
rim is a wedge outline; pen opacity now applied); exact camera from the kit SVG; circled numbers read right (outline size = half the SVG
stroke); card die-cut 5 px; card baked once (FwCardView.baked_texture); kit refreshed to art-pass 9d594493; bands v3 (kit/bands_v3.json);
fw_parity.py scores on v3.

## Score (parity_v2, bands v3): 16/97 in band (FW2 re-scored on v3: 3/97)
card/FORTIFY 0/7, idle 1/18, idle_clean 7/18, corp attack 0/18, ours attack 2/18, spin_end 6/18.

## Open items (top gaps)
1. Card title: the rim texts (paper stroke 25, ink stroke 12.5, Bungee) show no paper rim (draw_string_outline at the SVG stroke * 0.5);
   the number "3" lacks its ink rim; halftone dots are dropped by ThorVG (mean-colour flatten only).
   Crop: D:/rc_tmp/captures/fw3/gaps/card_FORTIFY_ref_vs_godot.png
2. SEND IT top pass: stamp glyph cut-outs, rect/glyph shapes, hit arcs, corp attack tags / ring (tags mean 27 vs band 3).
   Crops: gap2 / gap3 in D:/rc_tmp/captures/fw3/gaps
3. Ours wedge paint: with own blob/speck seeds the wedge mean is 21-26 (bands 22-31) but edge SSIM .55-.65 and p99 80-90 sit under the
   bands (idle_clean wedge_01/04/10/11). Crop: gap1.
Next: `python tools/run_windowed.py --log <log> -- res://tools/fw_lab/fw_lab.tscn -- --capture-dir=D:/rc_tmp/captures/fw3/shots`, then
`python tools/fw_lab/fw_parity.py --shots D:/rc_tmp/captures/fw3/shots --out D:/rc_tmp/captures/fw3`.
