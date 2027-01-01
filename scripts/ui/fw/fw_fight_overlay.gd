class_name FwFightOverlay
extends Control
## FWB7: the fight screen's drawn pieces over the wheel, in the 1920x1080 frame: the dashed outline on every wedge the picked card may
## go on, the wedge under the mouse, the energy pips, the operative's heart and free-loss shields,.
## A painter only: it is handed numbers and positions, and never reads or changes the fight.

const DASH_PX := 14.0
const OUTLINE_PX := 4.0
const HOVER_ALPHA := 0.16
## While a card is held, the wedges it cannot go on stand in the dark: what is lit is where it goes.
const BARRED_ALPHA := 0.55
const IDLE_ALPHA := 0.38
const ARC_STEPS := 10
const HALF_DEG := 15.0
## FWB37 (engine v26): the boss marks. A barrier is a rule (and its tag) on the boundary between two wedge positions; an outlined wedge
## (sealed when the turn ends) wears a heavy dashed outline, a sealed one a dark hatched veil with its turns left, a SAPPER charge a tag.
## NF44P (art NF44, corp side: crisp print): the barrier rule and tag, the hatch veil, the SEALED tag with its padlock come from the kit's boss_marks.
const OUTLINE_BOSS_PX := 6.0
const VEIL_ALPHA := 0.62
const TAG_PX := 15
const TAG_PAD := Vector2(6.0, 3.0)
const MARKS := "boss_marks"
## A tag of theirs that shows only under the mouse, on the rim: how far outside it, and how far apart (degrees). The kit's place (FwWheelSvg).
const RIM_TAG := 19.0
const RIM_TAG_STEP := 9.6
## The pips shake: so long (s), so far (px), so many times.
const SHAKE_S := 0.36
## How far a barrier's word turns away from a needle's (degrees): at the wheel's sides, and at its top, where the words lie beside one another. It ends before
## the boss's sheet.
const BAR_TAG_OFF := Vector2(5.5, 8.0)
const BAR_TAG_TO := 1404.0
const SHAKE_PX := 9.0
const SHAKES := 4.0
const OUT_ALPHA := 0.86
const TEXT_GAP_PAD: float = 8.0   ## kit px kept right of a SEALED word inside its tag's body

var centre := Vector2(960, 468)
var r0: float = 146.0
var r1: float = 372.0
## Wheel positions (0 = top needle, clockwise) to outline, and the one under the mouse (-1 = none).
var legal_pos: Array[int] = []
## Those of them where the picked card would change nothing.
var idle_pos: Array[int] = []
var hover_pos: int = -1
var energy: int = 0
## The fight is over: only who fought stays.
var resting := false
## The tags of their wedges that are not under a needle, by position: there while the mouse is on that wedge.
var tags: Dictionary = {}
## The wedges of ours that went out when the fight was lost.
var out: Array[int] = []
var _shaking := 0.0
var energy_max: int = 0
var shields: int = 0
## FWB47: the plate's heart and first free-loss shield (frame px; set from the kit), and the shield step.
var shields_at := Vector2(236, 960)
var heart_at := Vector2(102, 952)
var shield_step: float = 52.0
## FWB37: the boss marks (FwBossModel.marks): barrier boundaries (needle positions: boundary b sits between wedge positions b - 1 and b), the
## wheel positions outlined for the next seal, {position: turns left} of the sealed wedges, {position: damage} of the SAPPER charges.
var bars: Array[int] = []
var outlined: Array[int] = []
var sealed: Dictionary = {}
var charge: Dictionary = {}


func _ready() -> void:
	set_process(false)


## The energy pips shake once.
func shake() -> void:
	if Motion.animating():
		_shaking = SHAKE_S
		set_process(true)


func _process(delta: float) -> void:
	_shaking = maxf(0.0, _shaking - delta)
	set_process(_shaking > 0.0)
	queue_redraw()


## The wedge at `pos` goes out.
func put_out(pos: int) -> void:
	out.append(pos)
	queue_redraw()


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


## The kit's boss_marks json.
static func marks_data() -> Dictionary:
	return FwNf44.data(MARKS)


## A kit tag's text font: Share Tech Mono at the marks' tracking, drawn at SS times its size by `_mark_text`.
static func _mark_font(track: float) -> Font:
	return FwNf44.font("ShareTechMono-Regular", track * FwNf44Text.SS)


## The size (kit px) of the SEALED tag for `word`: the kit's 94 x 32 tag, grown (the 9-slice stretches) when the word is wider than its body.
static func seal_tag_size(word: String) -> Vector2:
	var d: Dictionary = marks_data()["sealed"]["tag"]
	var t: Dictionary = d["text"]
	var base := Vector2(float(d["size"][0]), float(d["size"][1]))
	var w: float = _mark_font(0.0).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(t["px"]) * FwNf44Text.SS).x / FwNf44Text.SS
	var need: float = float(d["pad"]) * 2.0 + float(t["x_from_body_left"]) + w + TEXT_GAP_PAD
	return Vector2(maxf(base.x, need), base.y)


## FWB37 / NF44P: the barriers, the outlined and sealed wedges and the charges.
func _draw_boss_marks(wv: Dictionary) -> void:
	var corp := Color(String(wv["corp"]))
	var ink := Color(String(wv["ink"]))
	var font: Font = FwKit.font_for("IBM Plex Mono", 700)
	var md: Dictionary = marks_data()
	var hatch: Texture2D = FwNf44.tex(MARKS, "veil_hatch")
	var hk: float = FwNf44.K
	for p: int in sealed.keys():
		var pts: PackedVector2Array = sector(p)
		draw_colored_polygon(pts, Color(ink, VEIL_ALPHA))
		if hatch != null:
			var cen: Vector2 = _mid(p, 0.5)
			var uv := PackedVector2Array()
			var tile: float = float(md["sealed"]["veil"]["hatch"]["size"][0]) * hk
			for q: Vector2 in pts:
				uv.append((q - cen) / tile)
			draw_colored_polygon(pts, FwKit.WHITE, uv, hatch)
	for p: int in outlined:
		var pts: PackedVector2Array = sector(p)
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], corp, OUTLINE_BOSS_PX, DASH_PX)
	for p: int in charge.keys():
		_tag(font, _mid(p, 0.88), "CHARGE %d" % int(charge[p]), ink, you_colour(wv))
	for b: int in bars:
		_draw_barrier(b, md["barrier"], ink)
	for p: int in sealed.keys():
		_draw_seal_tag(_mid(p, 0.5), "SEALED %d" % int(sealed[p]), md["sealed"]["tag"])


## Where barrier `b`'s word stands beyond the rim: at the end of its line, and where a needle's wedge lies on one side of it, turned off to the other: what
## the needle will do is written there.
func bar_tag_at(b: int) -> Vector2:
	var needles := FwContent.shared().cfg.needles
	var off := float(needles.has(posmod(b - 1, 12))) - float(needles.has(posmod(b, 12)))
	var deg := -105.0 + 30.0 * b
	var tg: Dictionary = marks_data()["barrier"]["tag"]
	var at := _at(float(tg["centre_r"]) * FwNf44.K, deg + off * lerpf(BAR_TAG_OFF.x, BAR_TAG_OFF.y, absf(sin(deg_to_rad(deg)))))
	return Vector2(minf(at.x, BAR_TAG_TO - (float(tg["size"][0]) * 0.5 - float(tg["pad"])) * FwNf44.K), at.y)


## One barrier: a dark underlay (so the wheel's art under it does not show), the cyan rule tiled along the boundary, and the tag kept upright beyond the rim.
func _draw_barrier(b: int, d: Dictionary, ink: Color) -> void:
	var deg: float = -105.0 + 30.0 * b
	var dir := Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))
	var k: float = FwNf44.K
	var rule: Dictionary = d["rule"]
	var a: Vector2 = centre + dir * float(rule["from_r"]) * k
	var z: Vector2 = centre + dir * float(rule["to_r"]) * k
	var rt: Texture2D = FwNf44.tex(MARKS, "barrier_rule")
	draw_line(a, z, Color(ink, 0.59), 13.0 * k, true)
	if rt != null:
		var len_px: float = (z - a).length() / (k * 0.5)
		draw_set_transform(a, deg_to_rad(deg), Vector2(k * 0.5, k * 0.5))
		draw_texture_rect(rt, Rect2(0.0, -rt.get_height() * 0.5, len_px, rt.get_height()), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tg: Dictionary = d["tag"]
	var at := bar_tag_at(b)
	var size: Vector2 = Vector2(float(tg["size"][0]), float(tg["size"][1]))
	var tt: Texture2D = FwNf44.tex(MARKS, "barrier_tag")
	_draw_tag_art(tt, tg["nine_slice_margin"], at, size)
	var t: Dictionary = tg["text"]
	_mark_text(at, size, float(tg["pad"]) + float(t["x_from_body_left"]), "BARRIER", t, FwNf44.colour(t["colour"]))


func _draw_seal_tag(at: Vector2, word: String, tg: Dictionary) -> void:
	var size: Vector2 = seal_tag_size(word)
	_draw_tag_art(FwNf44.tex(MARKS, "seal_tag"), tg["nine_slice_margin"], at, size)
	var pl: Dictionary = tg["padlock"]
	var pt: Texture2D = FwNf44.tex(MARKS, String(pl["file"]))
	var k: float = FwNf44.K
	if pt != null:
		var p0: Vector2 = at - size * 0.5 * k + (Vector2(float(tg["pad"]), float(tg["pad"])) + Vector2(float(pl["at_body"][0]), float(pl["at_body"][1]))) * k
		draw_texture_rect(pt, Rect2(p0, pt.get_size() * 0.5 * k), false)
	var t: Dictionary = tg["text"]
	_mark_text(at, size, float(tg["pad"]) + float(t["x_from_body_left"]), word, t, FwNf44.colour(t["colour"]))


## A tag's png (kit px size, centred on `at` in frame px), stretched as a 9-slice (margins [l, t, r, b] kit px).
func _draw_tag_art(t: Texture2D, m: Array, at: Vector2, size_kit: Vector2) -> void:
	if t == null:
		return
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = float(m[0]) * 2.0
	sb.texture_margin_top = float(m[1]) * 2.0
	sb.texture_margin_right = float(m[2]) * 2.0
	sb.texture_margin_bottom = float(m[3]) * 2.0
	var k: float = FwNf44.K * 0.5
	draw_set_transform(at - size_kit * 0.5 * FwNf44.K, 0.0, Vector2(k, k))
	draw_style_box(sb, Rect2(Vector2.ZERO, size_kit * 2.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A tag's word, left edge `x_kit` from the tag's left, centred vertically on the tag's body, in frame px under a supersampled transform.
func _mark_text(at: Vector2, size_kit: Vector2, x_kit: float, word: String, t: Dictionary, col: Color) -> void:
	var ss: float = float(FwNf44Text.SS)
	var px: int = int(t["px"])
	var f: Font = _mark_font(float(t.get("tracking_px", 0.0)))
	var k: float = FwNf44.K
	var h: float = f.get_height(px * int(ss))
	var base: float = f.get_ascent(px * int(ss))
	var top_left: Vector2 = at - size_kit * 0.5 * k
	var origin := Vector2(top_left.x + x_kit * k, at.y - (h * 0.5 / ss) * k)
	draw_set_transform(origin, 0.0, Vector2(k / ss, k / ss))
	draw_string(f, Vector2(0.0, base), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px * int(ss), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A wedge the card may go on but would change nothing is dark too and has no outline, yet less dark than those it cannot go on: ours stay ours.
func _draw_idle(wv: Dictionary) -> void:
	for p in idle_pos:
		draw_colored_polygon(sector(p), Color(Color(String(wv["ink"])), IDLE_ALPHA))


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
		var here: Array = tags.get(hover_pos, [])
		for i in here.size():
			_tag(FwKit.font_for("IBM Plex Mono", 700), _at(r1 + RIM_TAG, -90.0 + hover_pos * 30.0 + (i - (here.size() - 1) * 0.5) * RIM_TAG_STEP), String(here[i]),
				Color(String(wv["corp"])), Color(String(wv["plate"])))
	for p in out:
		draw_colored_polygon(sector(p), Color(String(wv["ink"]), OUT_ALPHA))
	_draw_boss_marks(wv)
	_draw_idle(wv)
	for p in 12 if not legal_pos.is_empty() else 0:
		if p not in legal_pos:
			draw_colored_polygon(sector(p), Color(Color(String(wv["ink"])), BARRED_ALPHA))
	for p: int in legal_pos:
		if p in idle_pos:
			continue
		var pts: PackedVector2Array = sector(p)
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], you, OUTLINE_PX, DASH_PX)
	if not resting:
		draw_set_transform(Vector2(sin(_shaking / SHAKE_S * TAU * SHAKES) * SHAKE_PX * _shaking / SHAKE_S, 0.0))
		FwFightUi.draw_pips(self, energy, energy_max)
		draw_set_transform(Vector2.ZERO)
	FwFightUi.draw_heart(self, heart_at)
	for i in shields:
		FwFightUi.draw_shield(self, shields_at + Vector2(float(i) * shield_step, 0.0))
