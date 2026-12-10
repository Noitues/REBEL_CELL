class_name FwFightOverlay
extends Control
## FWB7: the fight screen's drawn pieces over the wheel, in the 1920x1080 frame: the dashed outline on every wedge the picked card may
## go on, the wedge under the mouse, the energy pips, the operative's heart and free-loss shields, and the legend's pen swatches.
## A painter only: it is handed numbers and positions, and never reads or changes the fight.

const DASH_PX := 14.0
const OUTLINE_PX := 4.0
const HOVER_ALPHA := 0.16
const ARC_STEPS := 10
const HALF_DEG := 15.0
const PIP_R := 15.0
const PIP_GAP := 36.0
const PIP_RING_PX := 3.0
const SHIELD_PX := 34.0
const HEART_R := 15.0
## FWB37 (engine v26): the boss marks. A barrier is a heavy radial line (and its tag) on the boundary between two wedge positions; an outlined wedge
## (sealed when the turn ends) wears a heavy dashed outline, a sealed one a dark veil with its turns left, a SAPPER charge a tag.
const BAR_PX := 7.0
const BAR_OUT := 26.0
const OUTLINE_BOSS_PX := 6.0
const VEIL_ALPHA := 0.62
const TAG_PX := 15
const TAG_PAD := Vector2(6.0, 3.0)

var centre := Vector2(960, 468)
var r0: float = 146.0
var r1: float = 372.0
## Wheel positions (0 = top needle, clockwise) to outline, and the one under the mouse (-1 = none).
var legal_pos: Array[int] = []
var hover_pos: int = -1
var energy: int = 0
var energy_max: int = 0
var pips_at := Vector2(574, 962)
var shields: int = 0
var shields_at := Vector2(236, 960)
var heart_at := Vector2(102, 956)
## Legend swatches: [{from: Vector2, to: Vector2, colour: Color, arrow: bool}].
var swatches: Array[Dictionary] = []
## FWB37: the boss marks (FwBossModel.marks): barrier boundaries (needle positions: boundary b sits between wedge positions b - 1 and b), the
## wheel positions outlined for the next seal, {position: turns left} of the sealed wedges, {position: damage} of the SAPPER charges.
var bars: Array[int] = []
var outlined: Array[int] = []
var sealed: Dictionary = {}
var charge: Dictionary = {}


## The wedge at wheel position `pos` as a closed polygon (frame px).
func sector(pos: int) -> PackedVector2Array:
	var mid: float = -90.0 + pos * 30.0
	var pts := PackedVector2Array()
	for k in ARC_STEPS + 1:
		pts.append(_at(r1, mid - HALF_DEG + 2.0 * HALF_DEG * k / ARC_STEPS))
	for k in ARC_STEPS + 1:
		pts.append(_at(r0, mid + HALF_DEG - 2.0 * HALF_DEG * k / ARC_STEPS))
	pts.append(pts[0])
	return pts


## The wheel position under frame point `p` (-1 = off the ring). `hub` = true also answers -2 for a point inside the hub.
func pos_at(p: Vector2, hub: bool = false) -> int:
	var d: Vector2 = p - centre
	var r: float = d.length()
	if r > r1:
		return -1
	if r < r0:
		return -2 if hub else -1
	var ang: float = rad_to_deg(atan2(d.y, d.x))
	return posmod(roundi((ang + 90.0) / 30.0), 12)


## FWB37: the barriers, the outlined and sealed wedges and the charges.
func _draw_boss_marks(wv: Dictionary) -> void:
	var corp := Color(String(wv["corp"]))
	var paper := Color(String(wv["paper"]))
	var ink := Color(String(wv["ink"]))
	var font: Font = FwKit.font_for("IBM Plex Mono", 700)
	for p: int in sealed.keys():
		draw_colored_polygon(sector(p), Color(ink, VEIL_ALPHA))
		_tag(font, _mid(p, 0.5), TextDb.mark("SEALED %d") % int(sealed[p]), paper, corp)
	for p: int in outlined:
		var pts: PackedVector2Array = sector(p)
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], corp, OUTLINE_BOSS_PX, DASH_PX)
	for p: int in charge.keys():
		_tag(font, _mid(p, 0.88), TextDb.mark("CHARGE %d") % int(charge[p]), ink, you_colour(wv))
	for b: int in bars:
		var deg: float = -105.0 + 30.0 * b
		draw_line(_at(r0 - 6.0, deg), _at(r1 + BAR_OUT, deg), corp, BAR_PX, true)
		_tag(font, _at(r1 + BAR_OUT + 22.0, deg), TextDb.mark("BARRIER"), ink, corp)


func you_colour(wv: Dictionary) -> Color:
	return Color(String(wv["you"]))


## The middle of the wedge at position `pos`, `f` of the way from the hub to the rim.
func _mid(pos: int, f: float) -> Vector2:
	return _at(lerpf(r0, r1, f), -90.0 + pos * 30.0)


## A label centred on `at`, on a plate of `plate` colour.
func _tag(font: Font, at: Vector2, text: String, ink: Color, plate: Color) -> void:
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_PX)
	var r := Rect2(at - sz * 0.5 - TAG_PAD, sz + TAG_PAD * 2.0)
	draw_rect(r, plate)
	draw_string(font, Vector2(r.position.x + TAG_PAD.x, r.position.y + TAG_PAD.y + font.get_ascent(TAG_PX)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_PX, ink)


func _at(r: float, deg: float) -> Vector2:
	return centre + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


func _draw() -> void:
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var you := Color(String(wv["you"]))
	if hover_pos >= 0:
		draw_colored_polygon(sector(hover_pos), Color(FwKit.WHITE, HOVER_ALPHA))
	_draw_boss_marks(wv)
	for p: int in legal_pos:
		var pts: PackedVector2Array = sector(p)
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], you, OUTLINE_PX, DASH_PX)
	for i in energy_max:
		var c: Vector2 = pips_at + Vector2(i * PIP_GAP, 0)
		if i < energy:
			draw_circle(c, PIP_R, you)
		else:
			draw_arc(c, PIP_R, 0.0, TAU, 32, you, PIP_RING_PX)
	var bad := Color(String(wv["bad"]))
	draw_circle(heart_at + Vector2(-HEART_R * 0.55, 0), HEART_R * 0.75, bad)
	draw_circle(heart_at + Vector2(HEART_R * 0.55, 0), HEART_R * 0.75, bad)
	draw_colored_polygon(PackedVector2Array([heart_at + Vector2(-HEART_R * 1.25, HEART_R * 0.25), heart_at + Vector2(HEART_R * 1.25,
			HEART_R * 0.25), heart_at + Vector2(0, HEART_R * 1.6)]), bad)
	var corp := Color(String(wv["corp"]))
	for i in shields:
		var o: Vector2 = shields_at + Vector2(i * (SHIELD_PX + 18.0), 0)
		draw_colored_polygon(PackedVector2Array([o, o + Vector2(SHIELD_PX, 0), o + Vector2(SHIELD_PX, SHIELD_PX * 0.6),
				o + Vector2(SHIELD_PX * 0.5, SHIELD_PX * 1.15), o + Vector2(0, SHIELD_PX * 0.6)]), corp)
	for s: Dictionary in swatches:
		var a: Vector2 = s["from"]
		var b: Vector2 = s["to"]
		draw_line(a, b, s["colour"] as Color, 5.0, true)
		if bool(s.get("arrow", false)):
			draw_line(b, b + Vector2(-10, -7), s["colour"] as Color, 3.0, true)
			draw_line(b, b + Vector2(-10, 7), s["colour"] as Color, 3.0, true)
