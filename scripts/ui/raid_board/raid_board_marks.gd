class_name RaidBoardMarks
extends Control
## Everything the raid writes on its city, placed with the stage's camera: the effects on the ground, the column's way in
## red grease pencil, roadblocks, traps, street features, sites with the crew's beacons, and the units on top. View only:
## it draws the frame it is given and walks the units there from the one before.

## The groups that have not come yet are numbered from 1 for the player.
const GROUP_STEP := UiTheme.HEADING
const WORD_STEP := UiTheme.DISPLAY
const MAX_WAY := 60
const SLOT_ALPHA := 0.55
## A corner's units stand side by side this many radii apart.
const STACK_STEP := 2.3
const HELD_ALPHA := 0.4
const PULSE := 2.4
const ROW_OF := 3
const HELD_STEP := 1.6
const COMBO_R := 78.0

var look: RaidBoardLookData
var stage: RaidBoardStage
var model: RaidBoardModel
## The trap in hand ("" = none): the slots it may go to light up.
var keep_clear: Array[Rect2] = []
## Lab: a combo's word stays on, for stills.
var hold_words := false
var held: String = ""
## The slot under the pointer (-1 = none).
var hot: int = -1
var _now: Dictionary = {}
var _before: Dictionary = {}
var _walks: Dictionary = {}  # unit id -> its way in screen px
var _walked := 1.0
var _word_left := 0.0
var _t := 0.0
var _under := Control.new()
var _pencil: PencilSet
var _over := Control.new()
## A combo's circle and word: over the units it caught.
var _call: PencilSet


func _init(p_look: RaidBoardLookData, p_stage: RaidBoardStage) -> void:
	look = p_look
	stage = p_stage
	name = "Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [_under, _over]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.name = "Ground"
	_over.name = "Pieces"
	add_child(_under)
	_pencil = PencilSet.under(self)
	add_child(_over)
	_call = PencilSet.under(self)
	_under.draw.connect(_draw_under)
	_over.draw.connect(_draw_over)


## The scale of a px measure drawn for 1080p.
func k() -> float:
	return size.y / 1080.0


func _at(corner: int) -> Vector2:
	return stage.pixel(model.corners[corner])


## Shows frame `f`; `jump` puts the units in place at once.
func show_frame(p_model: RaidBoardModel, f: Dictionary, jump: bool = false) -> void:
	model = p_model
	_before = _now
	_now = f
	_walks.clear()
	_walked = 1.0
	if not jump and not _before.is_empty() and not Settings.reduce_motion:
		var was := {}
		for u: Dictionary in _before["units"]:
			was[int(u["id"])] = u
		for u: Dictionary in f["units"]:
			var way := model.walked(was.get(int(u["id"]), {}), u)
			if way.size() > 1:
				var px := PackedVector2Array()
				for p in way:
					px.append(stage.pixel(p))
				_walks[int(u["id"])] = px
				_walked = 0.0
	if not (f["combos"] as Array).is_empty():
		_word_left = look.word_seconds
	elif jump:
		_word_left = 0.0
	stage.set_light(f)
	_lay_pencil()
	_under.queue_redraw()
	_over.queue_redraw()


## True while units still walk.
func walking() -> bool:
	return _walked < 1.0


func _process(delta: float) -> void:
	if _now.is_empty():
		return
	if not Settings.reduce_effects:
		_t += delta
	_walked = minf(1.0, _walked + delta / look.step_seconds)
	if _word_left > 0.0 and not hold_words:
		_word_left -= delta
		if _word_left <= 0.0:
			_lay_pencil()
	if not Settings.reduce_motion:
		_under.queue_redraw()
		_over.queue_redraw()


## The slot nearest to screen pixel `p` within reach, or -1.
func slot_at(p: Vector2) -> int:
	var best := -1
	var reach := look.trap_px * 1.6 * k()
	for n: float in _now.get("slots", []):
		var d := _at(int(n)).distance_to(p)
		if d < reach:
			reach = d
			best = int(n)
	return best


func _lay_pencil() -> void:
	_pencil.begin()
	_call.begin()
	if _now["phase"] != "done":
		for i in (_now["routes"] as Array).size():
			_route(i, _now["routes"][i])
	var groups := {}
	for u: Dictionary in _now["units"]:
		if int(u["group"]) > int(_now["round"]) and not u["out"]:
			groups[int(u["group"])] = true
	for g: int in groups:
		var at := _at(int(model.data["joins"][g - 1]))
		_pencil.circle("join%d" % g, at, Vector2.ONE * 30.0 * k(), GreasePencilMark.Ink.THREAT, g)
		_pencil.word("joinword%d" % g, str(g + 1), at, GROUP_STEP, GreasePencilMark.Ink.THREAT)
	if _word_left > 0.0:
		for c: Dictionary in _now["combos"]:
			var at := _event_pixel(c)
			_call.circle("combo", at, Vector2.ONE * COMBO_R * k(), GreasePencilMark.Ink.PLAN, 3, PencilSet.AUTO, true)
			if String(c["word"]) != "":
				_call.word("comboword", tr(String(c["word"])), at - Vector2(0, COMBO_R + 34.0) * k(), WORD_STEP, GreasePencilMark.Ink.PLAN)
	if hot >= 0:
		_call.circle("hot", _at(hot), Vector2.ONE * look.trap_px * 1.7 * k(), GreasePencilMark.Ink.PLAN, 5)
	_pencil.end()
	_call.end()


## The pointer moved to slot `n` (-1 = off every slot).
func point_at(n: int) -> void:
	if n != hot:
		hot = n
		_lay_pencil()


func _event_pixel(c: Dictionary) -> Vector2:
	return _at(int(c["corner"])) if int(c["corner"]) >= 0 else stage.pixel(model.middle(int(c["street"]))[0])


func _route(i: int, way: Array) -> void:
	if way.size() < 2:
		return
	var px := PackedVector2Array()
	for p in model.path(way.slice(0, MAX_WAY)):
		px.append(stage.pixel(p))
	var stop := look.site_px * 2.4 * k()
	var total := PencilShapes.length_of(px)
	if total <= stop * 2.0:
		return
	px = PencilShapes.trim(px, 0.0, total - stop)
	_pencil.stroke("route%d" % i, PencilShapes.arrow(px, 20.0 * k(), i + 1), GreasePencilMark.Ink.THREAT, PencilSet.AUTO, 0.0, false, i + 1, i == 0)


# --- on the ground -----------------------------------------------------------------------

func _draw_under() -> void:
	if _now.is_empty():
		return
	var tilt := sin(deg_to_rad(look.pitch_deg))
	for z: Dictionary in _now["foams"]:
		for n: float in z["area"]:
			_foam(_at(int(n)), int(n), tilt)
	for z: Dictionary in _now["dark"]:
		_dark(z, tilt)
	for z: Dictionary in _now["fires"]:
		for n: float in z["area"]:
			_flames(_at(int(n)), int(n))
	for z: Dictionary in _now["jams"]:
		for n: float in z["area"]:
			_shut(_at(int(n)), look.jam)
	for q: Array in _now["closed_corners"]:
		if not _burns(int(q[0])):
			_shut(_at(int(q[0])), look.jam)
	for q: Array in _now["closed_streets"]:
		var m := model.middle(int(q[0]))
		_shut(stage.pixel(m[0]), look.jam)
	if _now["phase"] == "plan":
		for n: float in _now["slots"]:
			_slot(_at(int(n)))


func _burns(corner: int) -> bool:
	for z: Dictionary in _now["fires"]:
		if (z["area"] as Array).has(float(corner)):
			return true
	return false


func _foam(at: Vector2, id: int, tilt: float) -> void:
	_under.draw_set_transform(at, 0.0, Vector2(1.0, tilt))
	var r := stage.px(look.effect_radius)
	for i in 9:
		var a := TAU * i / 9.0 + id
		var d := r * (0.35 + 0.3 * absf(sin(id * 1.7 + i * 2.3)))
		var b := r * (0.3 + 0.12 * sin(_t * 1.3 + i))
		_under.draw_circle(Vector2(cos(a), sin(a)) * d, b, Color(look.foam, 0.3), true, -1.0, true)
		_under.draw_arc(Vector2(cos(a), sin(a)) * d, b, 0, TAU, 20, Color(look.foam, 0.75), 1.5 * k(), true)
	_under.draw_set_transform(Vector2.ZERO)


## The edge of a BLACKOUT: a dashed ring of moon blue where the windows go out.
func _dark(z: Dictionary, tilt: float) -> void:
	var at := model.corners[int(z["at"])]
	var r := stage.px(stage.reach_of(z))
	_under.draw_set_transform(stage.pixel(at), 0.0, Vector2(1.0, tilt))
	for i in 40:
		_under.draw_arc(Vector2.ZERO, r, TAU * i / 40.0, TAU * (i + 0.55) / 40.0, 5, Color(look.dark, 0.8), 2.5 * k(), true)
	_under.draw_set_transform(Vector2.ZERO)


## A burning car: flames that stand over the light they throw on the walls.
func _flames(at: Vector2, id: int) -> void:
	for i in 7:
		var x := (i - 3) * 9.0 * k()
		var h := (26.0 + 16.0 * sin(id + i * 2.4) + 7.0 * sin(_t * 7.0 + i * 1.7)) * k()
		var base := at + Vector2(x, 9.0 * k() - absf(x) * 0.1)
		for q: Array in [[1.0, look.fire], [0.55, Palette.RESIST_GOLD]]:
			var s: float = q[0]
			_under.draw_colored_polygon(PackedVector2Array([base + Vector2(-9, 0) * k() * s, base + Vector2(-5 * k() * s, -h * 0.5 * s), base + Vector2(sin(_t * 5.0 + i) * 3.0 * k(), -h * s), base + Vector2(6 * k() * s, -h * 0.45 * s), base + Vector2(9, 0) * k() * s]), q[1])


## A corner or street nobody enters: a cross of hazard tape.
func _shut(at: Vector2, color: Color) -> void:
	var r := 26.0 * k()
	for d: Vector2 in [Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]:
		_under.draw_line(at - d * r, at + d * r, Palette.VINYL_EXTRUDE, 11.0 * k(), true)
		_under.draw_line(at - d * r, at + d * r, color, 7.0 * k(), true)
		for i in 5:
			var p := at - d * r + d * r * 2.0 * (i + 0.5) / 5.0
			_under.draw_line(p, p + d * r * 0.14, Palette.VINYL_INK, 7.0 * k())


## A corner a trap may go to: a faint dashed ring; bright while a trap is in hand (A-129).
func _slot(at: Vector2) -> void:
	var r := look.slot_px * k() * (1.4 if held != "" else 1.0)
	var c := Color(look.plan_line, 1.0 if held != "" else SLOT_ALPHA)
	for i in 6:
		_under.draw_arc(at, r, TAU * i / 6.0, TAU * (i + 0.6) / 6.0, 5, c, 2.0 * k(), true)


# --- pieces and units ----------------------------------------------------------------------

func _draw_over() -> void:
	if _now.is_empty():
		return
	var s := k()
	var used: Array = _now["used"]
	for i in (model.data["features"] as Array).size():
		var f: Dictionary = model.data["features"][i]
		var m := model.middle(int(f["street"]))
		RaidBoardGlyphs.feature(_over, f["type"], stage.pixel(m[0]), 11.0 * s, look.plan_line, used.has(float(i)))
	for e: float in _now["roadblocks"]:
		_barrier(int(e), look.border)
	for e: float in _now["containers"]:
		_barrier(int(e), look.plan_line)
	_sites()
	for t: Dictionary in _now["traps"]:
		var at := _at(int(t["corner"]))
		RaidBoardGlyphs.trap(_over, t["kind"], at, look.trap_px * s, look.trap_color(t["kind"]), int(t["cool"]) == 0)
	_units()


func _barrier(street: int, color: Color) -> void:
	var m := model.middle(street)
	var at := stage.pixel(m[0])
	RaidBoardGlyphs.barrier(_over, at, (stage.pixel(m[0] + m[1] * 10.0) - at).normalized(), look.barrier_px * k(), color)


func _sites() -> void:
	var r := look.site_px * k()
	var targets := {}
	var fell: Array = _now["fell"]
	for i in (model.data["targets"] as Array).size():
		var g: Dictionary = model.data["targets"][i]
		targets[model.corners[int(g["corner"])]] = i < fell.size() and int(fell[i]) > 0
	for q: Dictionary in model.data["sites"]:
		var city_at := Vector2(q["x"], q["y"])
		var at := stage.pixel(city_at)
		if not Rect2(Vector2.ZERO, size).grow(-r).has_point(at):
			continue
		var aimed := targets.has(city_at)
		if not aimed and keep_clear.any(func(r2: Rect2) -> bool: return r2.grow(r).has_point(at)):
			continue
		var lost: bool = targets.get(city_at, false)
		if not (q["who"] as Array).is_empty():
			_beacon(at - Vector2(0, r * 0.6), q["who"][0])
		_over.draw_circle(at + Vector2(0, 4) * k(), r, Palette.VINYL_EXTRUDE, true, -1.0, true)
		_over.draw_circle(at, r, Palette.STICKER_DIE_CUT, true, -1.0, true)
		_over.draw_circle(at, r * 0.86, Palette.DISABLED if lost else (Palette.CELL_PINK if q["kind"] == "HQ" else look.border), true, -1.0, true)
		RaidBoardGlyphs.site(_over, q["kind"], at, r * 0.56, Palette.VINYL_INK)
		if aimed and not lost:
			_crosshair(at, r * 1.55)
			_name(at + Vector2(0, r * 2.05), q["name"], Palette.TEXT_HI)


## The TARGET mark (A-161): a red crosshair.
func _crosshair(at: Vector2, r: float) -> void:
	var w := 4.0 * k()
	var beat := 0.0 if Settings.reduce_motion else sin(_t * PULSE) * 2.0 * k()
	for pass_color: Array in [[Palette.VINYL_EXTRUDE, w * 2.0], [Palette.PENCIL_THREAT, w]]:
		for i in 4:
			var a := TAU * i / 4.0
			_over.draw_arc(at, r + beat, a + 0.22, a + TAU / 4.0 - 0.22, 14, pass_color[0], pass_color[1], true)
			var d := Vector2.RIGHT.rotated(a)
			_over.draw_line(at + d * (r * 0.8 + beat), at + d * (r * 1.3 + beat), pass_color[0], pass_color[1], true)


func _name(at: Vector2, text: String, color: Color) -> void:
	var font := Palette.display()
	var px := roundi(UiTheme.font_px(UiTheme.LABEL) * k())
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := at + Vector2(-w.x * 0.5, w.y * 0.3)
	_over.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(7 * k()), Palette.VINYL_EXTRUDE)
	_over.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## The class beacon of the operative `sign` who holds a site (the R3 art).
func _beacon(at: Vector2, sign: String) -> void:
	for q: Dictionary in model.data["crew"]:
		if q["sign"] != sign:
			continue
		var tex := RaidBeaconLayer.strip(look.beacon_of.get(StringName(q["cls"]), &""))
		if tex == null:
			return
		var scale := look.beacon_px * k() / 100.0
		var f := RaidBeaconLayer.frame_at(_t)
		_over.draw_texture_rect_region(tex, Rect2(at - RaidBeaconLayer.PAD_PX * scale, RaidBeaconLayer.FRAME_PX * scale),
			Rect2(Vector2(RaidBeaconLayer.FRAME_PX.x * f, 0), RaidBeaconLayer.FRAME_PX))
		_name(at + Vector2(look.site_px * 1.35 * k() + 22 * k(), -RaidBeaconLayer.FRAME_PX.y * scale * 0.45), sign, look.border)


## The units on the map: one mark per kind and state on a corner, with how many it stands for.
func _units() -> void:
	var stacks := {}  # corner -> {look key: [units]}
	for u: Dictionary in _now["units"]:
		if u["out"] or int(u["corner"]) < 0:
			continue
		if _walks.has(int(u["id"])) and _walked < 1.0:
			_walker(u)
			continue
		var c := int(u["corner"])
		if not stacks.has(c):
			stacks[c] = {}
		var key := "%s/%d/%s/%s" % [u["kind"], int(u["hold"]), int(u["back"]) > 0, u["dark"]]
		if not (stacks[c] as Dictionary).has(key):
			stacks[c][key] = []
		(stacks[c][key] as Array).append(u)
	for c: int in stacks:
		var l: Array = (stacks[c] as Dictionary).values()
		var wide := l.any(func(q: Array) -> bool: return int(q[0]["hold"]) > 0)
		var step := look.unit_px * STACK_STEP * k() * (HELD_STEP if wide else 1.0)
		var rows := ceili(l.size() / float(ROW_OF))
		for i in l.size():
			var row := i / ROW_OF
			var here := mini(ROW_OF, l.size() - row * ROW_OF)
			_unit(l[i][0], _at(c) + Vector2((i % ROW_OF - (here - 1) * 0.5) * step, (row - (rows - 1) * 0.5) * step), (l[i] as Array).size())


func _walker(u: Dictionary) -> void:
	var way: PackedVector2Array = _walks[int(u["id"])]
	var d := PencilShapes.length_of(way) * smoothstep(0.0, 1.0, _walked)
	for i in range(1, way.size()):
		var l := way[i - 1].distance_to(way[i])
		if d <= l or i == way.size() - 1:
			_unit(u, way[i - 1].lerp(way[i], clampf(d / maxf(l, 0.001), 0.0, 1.0)), 1)
			return
		d -= l


func _unit(u: Dictionary, at: Vector2, count: int) -> void:
	var r := look.unit_px * k()
	var lost: bool = u["dark"]
	var fill := look.enemy
	if lost:
		fill = look.enemy.lerp(look.dark, 0.75).darkened(0.25)
	elif int(u["back"]) > 0:
		fill = look.orders
	RaidBoardGlyphs.unit(_over, u["kind"], at, r, fill)
	if int(u["hold"]) > 0:
		# held: a ring in the piece's colour with one bead per step it still holds
		var c := look.trap_color(String(u["by"])) if String(u["by"]) != "" else look.jam
		_over.draw_arc(at, r * 1.75, 0, TAU, 28, Color(c, HELD_ALPHA), 5.0 * k(), true)
		_over.draw_arc(at, r * 1.75, 0, TAU, 28, c, 2.0 * k(), true)
		for i in mini(6, int(u["hold"])):
			var p := at + Vector2.UP.rotated(TAU * i / 6.0) * r * 1.75
			_over.draw_circle(p, 5.0 * k(), Palette.VINYL_EXTRUDE, true, -1.0, true)
			_over.draw_circle(p, 3.5 * k(), c, true, -1.0, true)
	elif int(u["next"]) >= 0 and _now["phase"] == "run" and _walked >= 1.0:
		var way := model.path([int(u["corner"]), int(u["next"])])
		var d := (stage.pixel(way[1]) - _at(int(u["corner"]))).normalized() * (-1.0 if int(u["back"]) > 0 else 1.0)
		var tip := at + d * r * 2.1
		_over.draw_colored_polygon(PackedVector2Array([tip, tip - d * r * 0.6 + d.orthogonal() * r * 0.45, tip - d * r * 0.6 - d.orthogonal() * r * 0.45]), Palette.STICKER_DIE_CUT)
	if count > 1:
		var font := Palette.display()
		var px := roundi(UiTheme.font_px(UiTheme.LABEL) * k())
		var p := at + Vector2(r * 0.55, r * 1.35)
		_over.draw_string_outline(font, p, str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(7 * k()), Palette.VINYL_EXTRUDE)
		_over.draw_string(font, p, str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.TEXT_HI)
