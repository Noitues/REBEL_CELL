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
## The light as it answers: half as wide at its foot and at its mouth, and half the band that runs up it (pixels of the strip).
const FOOT := 9.0
const MOUTH := 34.0
const BAND := 5.0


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


## The light over `at` answers: a bright band has run `up` (0 to 1) of it from its foot, what it has passed is lit; `alpha` how much of that is left.
static func answer(ci: CanvasItem, at: Vector2, scale: float, up: float, alpha: float, tone: Color) -> void:
	var high := (RaidBeaconLayer.PAD_PX.y - SIGN_TOP) * scale
	var top := at.y - high * up
	var wide := func(y: float) -> float:
		return lerpf(FOOT, MOUTH, clampf((at.y - y) / ((RaidBeaconLayer.PAD_PX.y - CONE_TOP) * scale), 0.0, 1.0)) * scale
	var a: float = wide.call(at.y)
	var b: float = wide.call(top)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(at.x - a, at.y), Vector2(at.x - b, top - 0.5), Vector2(at.x + b, top - 0.5), Vector2(at.x + a, at.y)]), Color(tone, 0.6 * alpha))
	ci.draw_rect(Rect2(at.x - b - BAND * scale, top - BAND * scale, (b + BAND * scale) * 2.0, BAND * 2.0 * scale), Color(Palette.TEXT_HI, alpha))


## Somebody of class `cls` on the way to a post, unlit: the sign on a dark plate `r` big.
static func plate(ci: CanvasItem, cls: String, at: Vector2, r: float, k: float) -> void:
	ci.draw_circle(at + Vector2(0, r * 0.25), r, Color(Palette.VINYL_EXTRUDE, 0.6), true, -1.0, true)
	ci.draw_circle(at, r, Palette.NET_BG_OUTER, true, -1.0, true)
	RaidBoardGlyphs.solid(ci, cls, at, r * 0.72, Palette.TEXT_HI)
	ci.draw_arc(at, r, 0, TAU, 28, Palette.TEXT_MID, RIM * k, true)
