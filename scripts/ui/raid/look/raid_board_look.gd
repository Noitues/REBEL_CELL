class_name RaidBoardLook
extends Control
## The raid board in the raid look (set 7, Layers table): the R3 class beacon standing on each operative's post
## (RaidBeaconLayer's baked strips; faded while a piece is held so the slots read first), and in playback the corp
## units as the bible's v4 icons (designer ruling 2; RaidVehicle: shape = type, fill = health, the dashed ring with
## its status, an extra pip for a status with no baked ring, a small offset per unit in a shared cell), the tracers
## of the tick's shots, and the chain callouts as pink pills of glyphs and x n (no words where a glyph exists). Kill
## crosses and damage numbers are pencil (the skin's pencil layer). A child of the `RaidBoard` seam, drawing from
## what the board was handed; the slots and sockets stay the board's. View only.

const NODE_NAME := "BoardLook"
## The pip sits at this angle on the ring (rad, clockwise from the top right) and steps this far per pip.
const PIP_ANGLE := -PI * 0.25
const PIP_STEP := PI * 0.22
## A unit's tracer from the shooter's cell (px: RaidLook tracer_px / tracer_ink_px).
const TRACER_ALPHA := 0.8

var look: RaidLook = RaidLook.shared()
## The raid's corp (S8e seam: BRaidView.raid_corp, set by the skin; "" = the look's default unit_corp).
var corp: String = ""
var deface: DefaceLook = DefaceLook.shared()
var board: BRaidBoard = null
var _t: float = 0.0


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_t += delta
	if Motion.live(RaidBeaconLayer.IDLE) and is_visible_in_tree():
		queue_redraw()


## The board's cell size (px): the mean half diagonal of a cell, as the board measures it.
func cell_px() -> float:
	if board == null or board.polys.is_empty():
		return 0.0
	var p: PackedVector2Array = board.polys[0]
	return maxf(1.0, (p[0].distance_to(p[2]) + p[1].distance_to(p[3])) * 0.25)


## The beacons shown: [{oid, cls, cell}] (the posts with a cell).
func beacons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null or board.model == null:
		return out
	for po in board.model.posts():
		if int(po["cell"]) >= 0 and int(po["cell"]) < board.centers.size():
			out.append({"oid": int(po["oid"]), "cls": String(po["cls"]), "cell": int(po["cell"]), "cs": String(po.get("cs", ""))})
	return out


## The units drawn this frame: [{id, k, type, cell, hp, ring, pips}].
func units() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null or board.frame.is_empty():
		return out
	var k: RaidContent = board.gs.RK if board.gs != null else null
	for u in RaidLookMarks.pack_leads(board.frame.get("units", [])):
		var c: int = int(u.get("cell", -1))
		if c < 0 or c >= board.centers.size():
			continue
		var stt: Dictionary = RaidLookMarks.unit_statuses(look, String(u.get("st", "")))
		out.append({"id": int(u["id"]), "k": String(u["k"]), "type": RaidLookMarks.unit_icon_type(look, u), "cell": c,
			"hp": RaidLookMarks.unit_hp(k, board.rs.lv if board.rs != null else null, String(u["k"]), int(u.get("hp", 0))),
			"ring": stt["ring"], "pips": stt["pips"]})
	return out


## RV1: the beam colour of pop `p` (its shooter's weapon: RaidLook.beam_colors, else the white-hot tracer).
func beam_of(p: Dictionary) -> Color:
	var key: String = RaidLookMarks.weapon_key_at(board.model if board != null else null, int(p.get("from", -1)))
	return RaidLookMarks.beam_color(look, key, Palette.WHITE_HOT)


## The pixel offset of unit `id` in a shared cell (the board's own stagger).
func unit_offset(id: int) -> Vector2:
	return Vector2(float(id % 3 - 1), float(id / 3 % 3 - 1)) * maxf(cell_px() * look.unit_stack_share, unit_r() * look.unit_stack_r)


## A unit's drawn radius (px): its share of a cell, never under the look's floor (critic r1 raid 1: plate scale).
func unit_r() -> float:
	return maxf(cell_px() * look.unit_r_share, look.unit_min_r_px)


func _draw() -> void:
	if board == null or board.centers.is_empty():
		return
	var a: float = look.beacon_held_alpha if board.held != "" else 1.0
	# A-196 integration: no post beacons on the noir stage (its planning layer only)
	for b in (beacons() if not board.noir else []):
		_beacon(b, a)
	if board.frame.is_empty():
		return
	# A-203: on the holoboard and its city view the execution overlay (RaidFeedLayer) draws the units, shots and events
	if board.noir and board.holo:
		return
	for p in board.frame.get("pops", []):
		if p.get("from") == null:
			continue
		var fa: Vector2 = board.cell_center(int(p["from"]))
		var fz: Vector2 = board.cell_center(int(p["cell"]))
		# RV1: the beam colour of the weapon that fired (RaidLook.beam_colors; only PRISM is not white-hot)
		var beam: Color = beam_of(p)
		if board.noir:
			# A-196 story: on the noir stage a shot is light, a warm core over a glow in the corp leg's ink
			var nl: RaidNoirStageLook = board.noir_look
			draw_line(fa, fz, Color(beam if beam != Palette.WHITE_HOT else nl.unit_glow_ink, nl.tracer_glow_alpha), nl.tracer_glow_px, true)
			draw_line(fa, fz, Color(beam if beam != Palette.WHITE_HOT else Palette.NOIR_STRAND_CORE, TRACER_ALPHA), look.tracer_px, true)
			continue
		draw_line(fa, fz, Color(Palette.INK, TRACER_ALPHA), look.tracer_ink_px, true)
		draw_line(fa, fz, Color(beam, TRACER_ALPHA), look.tracer_px, true)
	var r: float = unit_r()
	for u in units():
		var c: Vector2 = board.cell_center(int(u["cell"])) + unit_offset(int(u["id"]))
		if board.noir:
			# A-196 story: a dark disc in a soft glow of the leg the corp walks, so the icon reads on the night city
			var nl2: RaidNoirStageLook = board.noir_look
			draw_circle(c, r * nl2.unit_glow_k, Color(nl2.unit_glow_ink, nl2.unit_glow_alpha))
			draw_circle(c, r * nl2.unit_back_k, Color(Palette.NOIR_SKY, nl2.unit_back_alpha))
			# the noir unit marker: a faint full ring, the health as a lit arc, the unit type's letter in warm light
			draw_arc(c, r * nl2.unit_ring_k, 0.0, TAU, 32, Color(nl2.unit_glow_ink, nl2.unit_ring_alpha), nl2.unit_ring_px, true)
			draw_arc(c, r * nl2.unit_ring_k, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(u["hp"]), 0.0, 1.0), 32,
				nl2.unit_glow_ink, nl2.unit_ring_px * nl2.unit_hp_k, true)
			var font: Font = get_theme_default_font()
			var fs: int = maxi(8, int(r * nl2.unit_letter_k))
			var letter: String = String(u["k"]).left(1).to_upper()
			var tw: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-tw * 0.5, fs * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.NOIR_WIN_WARM_HI)
			continue
		RaidVehicle.draw(self, c, r, String(u["type"]), StringName(corp_id()), float(u["hp"]), u["ring"])
		var pips: Array = u["pips"]
		for i in pips.size():
			_pip(c + Vector2.from_angle(PIP_ANGLE + PIP_STEP * (i + 1)) * r * RaidVehicle.RING, String(pips[i]))
	# Critic r1 (raid 2): pills sharing a cell stack upward, one row each, never on top of each other.
	var stacked: Dictionary = {}
	var h: float = look.glyph_px + 6.0
	for cl in board.frame.get("calls", []):
		if cl.get("cell") == null:
			continue
		var cell: int = int(cl["cell"])
		var n: int = int(stacked.get(cell, 0))
		stacked[cell] = n + 1
		_pill(board.cell_center(cell) + Vector2(0, -maxf(cell_px() * look.pill_lift_share, r * RaidVehicle.RING) - n * (h + look.pill_stack_gap)),
			RaidLookMarks.chain_pill(look, String(cl["nm"]), int(cl.get("n", 1))))


func _beacon(b: Dictionary, alpha: float) -> void:
	var foot: Vector2 = board.cell_center(int(b["cell"]))
	var tex: Texture2D = RaidBeaconLayer.strip(StringName(String(look.class_beacons.get(String(b["cls"]), ""))))
	if tex == null:
		draw_circle(foot, cell_px() * 0.4, Color(look.class_color(String(b["cls"])), alpha))
		return
	var poly: PackedVector2Array = board.polys[int(b["cell"])]
	var w: float = PencilShapes.bounds(poly).size.x * look.beacon_cell_share
	var kk: float = w / RaidBeaconLayer.SOCKET_ART_PX
	var f: int = RaidBeaconLayer.frame_at(_t)
	var box := Rect2(foot - RaidBeaconLayer.PAD_PX * kk, RaidBeaconLayer.FRAME_PX * kk)
	draw_texture_rect_region(tex, box, Rect2(Vector2(RaidBeaconLayer.FRAME_PX.x * f, 0), RaidBeaconLayer.FRAME_PX), Color(Palette.NO_TINT, alpha))
	# RS1b pass 12 (judge raid_ig15: the drag card clipped "URSA PO..T"): no plate while a piece is held
	if board.held == "":
		_beacon_label(b, foot + Vector2(look.beacon_label_dx, 0.0) - Vector2(0.0, float(look.beacon_label_rise_cls.get(String(b["cls"]), look.beacon_label_rise)) * kk), alpha)


## RS1b pass 11 (judge raid_ig14: "label the orange cone, or drop it"): the cone is the operative's class beacon on
## their post; it carries "<CALLSIGN> POST" in a small ink plate over its top, rimmed in the class colour.
func _beacon_label(b: Dictionary, top: Vector2, alpha: float) -> void:
	var cs: String = String(b.get("cs", ""))
	if cs == "" or look.beacon_label_px <= 0:
		return
	var f: Font = Palette.display()
	var t: String = tr("%s POST") % cs.to_upper()
	var px: int = look.beacon_label_px
	var w: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var r := Rect2(top + Vector2(-w * 0.5 - 6.0, -f.get_height(px) - 2.0), Vector2(w + 12.0, f.get_height(px)))
	draw_rect(r.grow(1.5), Color(Palette.INK, alpha))
	draw_rect(r, Color(Palette.NIGHT_SKY, 0.9 * alpha))
	draw_rect(r, Color(look.class_color(String(b["cls"])), alpha), false, 2.0)
	draw_string(f, Vector2(r.position.x + 6.0, r.position.y + f.get_ascent(px)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		Color(Palette.TEXT_HI, alpha))


func _pip(c: Vector2, letter: String) -> void:
	var f: Font = Palette.display()
	var r: float = look.number_px * 0.62
	draw_circle(c, r, look.pip_color)
	draw_arc(c, r, 0.0, TAU, 20, look.glyph_ink, 1.5, true)
	var w: float = f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x
	draw_string(f, c + Vector2(-w * 0.5, f.get_ascent(look.number_px) * 0.4), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, look.glyph_fill)


## The width of a chain pill's contents.
func _pill_w(pill: Dictionary) -> float:
	var f: Font = Palette.display()
	var w: float = 0.0
	for t in pill["tokens"]:
		w += (look.glyph_px if RaidGlyphs.has(look, String(t["glyph"])) else f.get_string_size(String(t["word"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x) + 4.0
	return w + f.get_string_size("x%d" % int(pill["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x


func _pill(at: Vector2, pill: Dictionary) -> void:
	var f: Font = Palette.display()
	var w: float = _pill_w(pill)
	var h: float = look.glyph_px + 6.0
	draw_set_transform(at, 0.0, Vector2.ONE)
	DefaceDraw.die_cut(self, DefaceDraw.rect_poly(Rect2(Vector2(-w * 0.5 - 8.0, -h * 0.5), Vector2(w + 16.0, h)), h * 0.5), look.chain_pill,
		deface, deface.die_cut_for(look.number_px))
	var x: float = -w * 0.5
	var base: float = f.get_ascent(look.number_px) * 0.4
	for t in pill["tokens"]:
		if RaidGlyphs.draw(self, look, String(t["glyph"]), Vector2(x + look.glyph_px * 0.5, 0.0), look.glyph_px * 0.9, look.glyph_fill):
			x += look.glyph_px + 4.0
		else:
			var word: String = String(t["word"])
			draw_string_outline(f, Vector2(x, base), word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, int(deface.keyline_px * 2.0), deface.keyline)
			draw_string(f, Vector2(x, base), word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, deface.die_cut)
			x += f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x + 4.0
	var n: String = "x%d" % int(pill["n"])
	draw_string_outline(f, Vector2(x, base), n, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, int(deface.keyline_px * 2.0), deface.keyline)
	draw_string(f, Vector2(x, base), n, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, deface.die_cut)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The corp this look draws: the raid's (`corp`), else the look's default.
func corp_id() -> String:
	return corp if corp != "" else look.unit_corp
