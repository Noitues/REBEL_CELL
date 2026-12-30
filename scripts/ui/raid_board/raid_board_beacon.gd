class_name RaidBoardBeacon
extends RefCounted
## The light of whoever holds a site, as it goes up: the strip of RaidBeaconLayer in its three pieces, the sign on top, the cone, the pad. Drawing
## only, in px; RaidBoardPosting says how far it is.

## Where the pieces of a frame part (its rows).
const SIGN_TOP := 28.0
const CONE_TOP := 97.0
const PAD_TOP := 200.0
## The plate a person's sign is on while nobody has a light yet: its size (share of the light's width), its rim (px).
const PLATE := 0.3
const RIM := 2.0


## The light of class `cls` over `at`, `scale` px for a pixel of its strip, `rise` (0 to 1) of it up; `more` how much it flares, `alpha` how much of
## it is there. Where its sign's middle is.
static func light(ci: CanvasItem, tex: Texture2D, at: Vector2, scale: float, frame: int, rise: float, more: float, alpha: float) -> Vector2:
	var wide := RaidBeaconLayer.FRAME_PX.x
	var left := at.x - RaidBeaconLayer.PAD_PX.x * scale
	var foot := at.y - (RaidBeaconLayer.PAD_PX.y - PAD_TOP) * scale
	var high := (PAD_TOP - CONE_TOP) * scale * rise
	var sign := (CONE_TOP - SIGN_TOP) * scale
	var from := wide * frame
	for i in 2 if more > 0.0 else 1:
		var c := Color(Palette.NO_TINT, alpha) if i == 0 else Color(Palette.TEXT_HI, alpha * more)
		ci.draw_texture_rect_region(tex, Rect2(left, foot, wide * scale, (RaidBeaconLayer.FRAME_PX.y - PAD_TOP) * scale), Rect2(from, PAD_TOP, wide, RaidBeaconLayer.FRAME_PX.y - PAD_TOP), c)
		if high > 0.5:
			ci.draw_texture_rect_region(tex, Rect2(left, foot - high, wide * scale, high), Rect2(from, CONE_TOP, wide, PAD_TOP - CONE_TOP), c)
		ci.draw_texture_rect_region(tex, Rect2(left, foot - high - sign, wide * scale, sign), Rect2(from, SIGN_TOP, wide, CONE_TOP - SIGN_TOP), c)
	return Vector2(at.x, foot - high - sign * 0.5)


## Somebody of class `cls` on the way to a post, unlit: the sign on a dark plate `r` big.
static func plate(ci: CanvasItem, cls: String, at: Vector2, r: float, k: float) -> void:
	ci.draw_circle(at + Vector2(0, r * 0.25), r, Color(Palette.VINYL_EXTRUDE, 0.6), true, -1.0, true)
	ci.draw_circle(at, r, Palette.NET_BG_OUTER, true, -1.0, true)
	RaidBoardGlyphs.solid(ci, cls, at, r * 0.72, Palette.TEXT_HI)
	ci.draw_arc(at, r, 0, TAU, 28, Palette.TEXT_MID, RIM * k, true)
