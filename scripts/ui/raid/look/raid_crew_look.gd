class_name RaidCrewLook
extends Control
## CREW in the raid look (designer ruling 4, option B; set 7): the full roster as vinyl stickers in their class
## colour and die-cut, two per row: callsign, class glyph and level pips (no role or level words); each held weapon
## as a dark slanted gear tag with its glyph (or its abbreviation where the set has no glyph) and its stars. An
## operative away from this raid is grey vinyl. The pencil under a sticker (a tick for a placed operative, the kill
## tally, an away one's site in red) is laid by the skin on the screen's one pencil layer at `foot_of`. Sits at the
## top of the `CrewPanel` seam; the placement controls under it stay build's. View only.

## A pressed gear tag (S8e hold seam, A-135 gap 3): the weapon's piece id ("w:ID"); the view holds it, as `Hold_`.
signal gear_pressed(pid: String)

const NODE_NAME := "CrewRoster"
## The star's points and inner radius (share of the outer).
const STAR_POINTS := 5
const STAR_INNER := 0.45
## The gear tag's slant (share of its height) and how far it overhangs the sticker's top right (share of its size).
const TAG_SLANT := 0.3
const TAG_OVERHANG := Vector2(0.25, 0.45)
## Up to this many gear tags per sticker (the rest are in the build's rows under it).
const MAX_TAGS := 2

var look: RaidLook = RaidLook.shared()
var deface: DefaceLook = DefaceLook.shared()
## RaidLookMarks.roster entries.
var roster: Array[Dictionary] = []


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_PASS  # the gear tags take a press (hold seam); the rest passes on


## Sets the roster and sizes the control (Call Down from the skin).
func show_roster(p_roster: Array[Dictionary]) -> void:
	roster = p_roster
	var cols: int = maxi(1, look.roster_columns)
	var rows_n: int = ceili(float(roster.size()) / float(cols))
	custom_minimum_size = Vector2(cols * (look.sticker_size.x + look.sticker_gap.x), rows_n * (look.sticker_size.y + look.sticker_gap.y)
		+ look.sticker_gap.y * 0.5)
	queue_redraw()


## The centre of roster sticker `i` (local px).
func centre_of(i: int) -> Vector2:
	var cols: int = maxi(1, look.roster_columns)
	var cell := look.sticker_size + look.sticker_gap
	return Vector2((i % cols) * cell.x + cell.x * 0.5, (i / cols) * cell.y + look.sticker_size.y * 0.5 + look.sticker_gap.y * 0.5)


## Where the pencil under sticker `i` goes (local px).
func foot_of(i: int) -> Vector2:
	return centre_of(i) + Vector2(0.0, look.sticker_size.y * 0.5 + look.sticker_gap.y * 0.35)


## The centre of gear tag `t` on sticker `i` (local px).
func tag_centre(i: int, t: int) -> Vector2:
	var body: Vector2 = look.sticker_size * 0.84
	return centre_of(i) + Vector2(body.x * 0.5 - look.gear_size.x * TAG_OVERHANG.x, -body.y * 0.5 + look.gear_size.y * TAG_OVERHANG.y
		+ t * (look.gear_size.y + 4.0))


## The weapon piece id under local point `p` ("" = no pressable tag there).
func tag_at(p: Vector2) -> String:
	for i in roster.size():
		var gear: Array = roster[i]["weapons"]
		for t in mini(MAX_TAGS, gear.size()):
			if Rect2(tag_centre(i, t) - look.gear_size * 0.5, look.gear_size).has_point(p):
				return String((gear[t] as Dictionary).get("pid", ""))
	return ""


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var pid: String = tag_at(mb.position)
	if pid != "":
		gear_pressed.emit(pid)
		accept_event()


func _draw() -> void:
	for i in roster.size():
		_sticker(i, roster[i])


func _sticker(i: int, e: Dictionary) -> void:
	var c: Vector2 = centre_of(i)
	var away: bool = String(e["state"]) == RaidLookMarks.AWAY
	var tilt: float = look.sticker_tilt_deg * (1.0 if i % 2 == 0 else -1.0)
	var body: Vector2 = look.sticker_size * 0.84
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.class_shape(String(e["cls"])), body)
	var alpha: float = look.away_alpha if away else 1.0
	draw_set_transform(c, deg_to_rad(tilt), Vector2.ONE)
	DefaceDraw.die_cut(self, shape, look.class_color(String(e["cls"])), deface, deface.die_cut_for(look.callsign_px), away)
	var g: String = String(look.class_glyphs.get(String(e["cls"]), ""))
	RaidGlyphs.draw(self, look, g, Vector2(0.0, -body.y * 0.24), look.class_glyph_px, look.glyph_fill, alpha)
	var f: Font = Palette.display()
	var cs: String = String(e["cs"])
	var w: float = f.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, look.callsign_px).x
	var base := Vector2(-w * 0.5, body.y * 0.1 + f.get_ascent(look.callsign_px) * 0.4)
	var key: Color = DefaceDraw.grey(deface.keyline, deface.disabled_alpha) if away else deface.keyline
	draw_string_outline(f, base, cs, HORIZONTAL_ALIGNMENT_LEFT, -1, look.callsign_px, int(deface.keyline_px * 2.0), key)
	draw_string(f, base, cs, HORIZONTAL_ALIGNMENT_LEFT, -1, look.callsign_px, Color(deface.die_cut, alpha))
	var lv: int = maxi(1, int(e["lv"]))
	var py: float = body.y * 0.34
	for p in lv:
		draw_circle(Vector2((p - (lv - 1) * 0.5) * look.pip_px * 3.0, py), look.pip_px, Color(look.pip_on, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var gear: Array = e["weapons"]
	for t in mini(MAX_TAGS, gear.size()):
		_tag(tag_centre(i, t), gear[t], alpha)


func _tag(c: Vector2, w: Dictionary, alpha: float) -> void:
	var h := look.gear_size * 0.5
	var sl: float = look.gear_size.y * TAG_SLANT
	var poly := PackedVector2Array([c + Vector2(-h.x + sl, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x - sl, h.y), c + Vector2(-h.x, h.y)])
	var cut: Array = Geometry2D.offset_polygon(poly, 2.0, Geometry2D.JOIN_ROUND)
	for p in cut:
		draw_colored_polygon(p, Color(deface.die_cut, alpha))
	draw_colored_polygon(poly, Color(look.gear_tag, alpha))
	var gx: float = c.x - h.x * 0.35
	if not RaidGlyphs.draw(self, look, String(w["glyph"]), Vector2(gx, c.y), look.gear_glyph_px, look.glyph_fill, alpha):
		var f: Font = Palette.display()
		var t: String = String(w["abbr"])
		var tw: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x
		draw_string(f, Vector2(gx - tw * 0.5, c.y + f.get_ascent(look.number_px) * 0.4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px,
			Color(look.glyph_fill, alpha))
	var st: int = int(w["st"])
	for s in st:
		_star(Vector2(c.x + h.x * 0.45, c.y + (s - (st - 1) * 0.5) * look.gear_star_px * 2.2), look.gear_star_px, Color(look.gear_star, alpha))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in STAR_POINTS * 2:
		var a: float = -PI * 0.5 + PI * k / STAR_POINTS
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * STAR_INNER))
	draw_colored_polygon(pts, col)
