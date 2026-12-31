class_name FwBioGlyph
extends RefCounted
## FW6 lab: the biohazard (VIRUS) glyph of the wheel / card kit. art-pass BIO1 (1218c3a4) draws the real symbol as two mask-free
## compound paths (kit/icons/biohazard.json: `body_d` = the white body, `outline_d` = the ink outline, both evenodd, outline stroke
## 8.96, pictogram units about 0,0). The kit SVGs already carry them as plain <path>s (tags, wedge markers, card pictos), so Godot's
## rasteriser draws those; this class serves the same two paths to the SEND IT stamp pass (FwPlacements), which rasterises them at
## the placed scale so the edge is crisp (a stamp is drawn at its final pixel size, never scaled up from a smaller raster).
## FW8 (art-pass BIO2 renumbered the atlas): shape_10 = outline_d, shape_11 = body_d, shape_01 = stamp_d (the red SEND IT stamp glyph, drawn through the generic path-sprite pass: one path, evenodd, no filter, scale = stamp_scale x ring radius / 38; kit/atlas/atlas.json). Pure reads, no state.

const OUTLINE_SPRITE := "shape_10"
const BODY_SPRITE := "shape_11"
const KIT_FILE := "icons/biohazard.json"


## True for the two atlas sprites that are the glyph's paths.
static func is_glyph_sprite(sprite: String) -> bool:
	return sprite == OUTLINE_SPRITE or sprite == BODY_SPRITE


## The compound path (SVG `d`) of one of the glyph's sprites, read from the kit's biohazard.json (empty for any other sprite).
static func path_d(sprite: String) -> String:
	var j: Dictionary = FwKit.json(KIT_FILE)
	if sprite == OUTLINE_SPRITE:
		return String(j.get("outline_d", ""))
	if sprite == BODY_SPRITE:
		return String(j.get("body_d", ""))
	return ""


## The ink outline stroke width in glyph units (biohazard.json outline_width).
static func outline_width() -> float:
	return float(FwKit.json(KIT_FILE).get("outline_width", 0.0))
