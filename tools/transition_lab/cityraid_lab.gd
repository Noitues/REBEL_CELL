extends Control
## Prototype for the boards F1, F2, F6 and F7 (docs/storyboards/transitions): from the city into a raid and back. A frame depends only on the edge and
## the time, so a film and a still of the same moment are the same picture. The campaign is that of raid_works / raid_found: CHROME GARAGE is raided.
##   bash tools/cloud/render.sh <out.avi> 6 res://tools/transition_lab/cityraid_lab.tscn -- --edge=F1|F2|F6|F6b|F7|today      (F6 found, F6b all burned)
##   ... cityraid_lab.tscn -- --out=<dir> --stills=F1:0.0,F2:0.6,F6:3.0      (single frames)
##   ... cityraid_lab.tscn -- --count        (the hand-over from masses to houses in numbers)

const FIX := "res://tools/raid_board_lab/fixtures/"
const SITE := 7
const START := Vector2(1818, 2121)
const OURS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const FREE := {11: 1, 15: 2}
const LONG := {"F1": 3.0, "F2": 1.5, "F6": 3.4, "F6b": 3.0, "F7": 3.6}
const WON := 10  # the site the run took, in F7
const HOLD := 0.7  # the last picture stands
const TILT := 1.1  # seconds of the camera's move, both ways
const PIECES := 48
const FULL := 8999.0  # metres of the light front: it has passed everything the raid shows
const SLOTS := ["DRIFT", "HEX", "ROOK", "FLINT"]
const POSTS := {"DRIFT": 7, "HEX": 2, "ROOK": 3, "FLINT": 4}
const CLASSES := {"DRIFT": "GUNNER", "HEX": "HACKER", "ROOK": "SAPPER", "FLINT": "FIXER"}

var city := CityRaidCity.new()
var raid: RaidBoardStage
var world: CityRaidWorld
var model: RaidBoardModel
var marks: CityViewMarks
var hud := CityViewHud.new()
var pencil: PencilSet
var paper: RaidPaper
var verb := RaidSticker.new("TO THE POSTS", UiTheme.DISPLAY)
var over := Control.new()
var things := Control.new()  # paper, photos and the verb, which keep their place on the screen
var photos := {}
var line_city: PackedVector2Array
var line_raid: PackedVector2Array
var rest: Array  # REST of the ground before the raid, and after it
var rest_after: Array
var home := CityIsoCamera.new()  # the raid's own pose
var home_px := Vector2.ZERO
var _edge := ""
var _t := 0.0
var _aim := 0.0  # how far the crosshair is on the site, for `_draw_over`
var _dead := 0.0
var _cross := 0.0
var _bang := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	model = RaidBoardModel.read(FIX + "raid_works.json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	if arg.get("edge", "") == "today":
		await _today()
		return
	raid = RaidBoardStage.new(RaidBoardView.LOOK)
	for c: Control in [raid, city]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	city.self_modulate.a = 0.0  # it only holds the camera and the districts' light
	city.prepare(model, "works")
	city.open(size)
	city.set_look(1)
	raid.show_raid(model, size)
	raid.set_light(model.frames[0])
	(raid._meshes["building"] as MeshInstance3D).mesh = city.near
	(raid._meshes["shadow"] as MeshInstance3D).mesh = city.shades
	(raid._meshes["ground"] as MeshInstance3D).mesh = city.land
	(raid._meshes["street"] as MeshInstance3D).mesh = city.roads
	home = raid.camera.copy()
	world = CityRaidWorld.new(city, raid)
	marks = CityViewMarks.new(city)
	for c: Control in [marks, over, hud, things]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.draw.connect(_draw_over)
	pencil = PencilSet.under(marks)
	paper = RaidPaper.new(raid.look.corporation, "CHROME GARAGE")
	paper.custom_minimum_size = Vector2(170, 0)
	paper.add_row("FROM", model.data["start"])
	var column := RaidBoardColumn.new(raid.look)
	paper.body.add_child(column)
	things.add_child(paper)
	things.add_child(verb)
	column.show_units(model.frames[0]["units"], 0)
	for s: String in SLOTS:
		var p := CityPhoto.new({"sign": s, "cls": CLASSES[s]}, 1.0, 0.0)
		photos[s] = p
		things.add_child(p)
	_lines()
	rest = _rest(OURS + FREE.keys())
	rest_after = rest
	rest = _rest(OURS + FREE.keys(), true)
	print("REST ", rest_after, " with their start ", rest, " raid pose at ", raid.city_point(size * 0.5), " wide ", home.ortho / raid.look.metre)
	if arg.has("count"):
		_count()
	elif arg.has("stills"):
		for s: String in (arg["stills"] as String).split(","):
			var q := s.split(":")
			await _still(q[0], float(q[1]), (arg["out"] as String).path_join("%s_%s.png" % [q[0], q[1]]))
	else:
		_edge = arg.get("edge", "F2")
		show_at(_edge, 0.0)
		return  # `_process` plays it
	get_tree().quit()


func _process(delta: float) -> void:
	if _edge == "":
		return
	show_at(_edge, minf(_t, LONG[_edge]))
	_t += delta
	if _t > float(LONG[_edge]) + HOLD:
		print("DONE")
		get_tree().quit()


func _still(edge: String, t: float, to: String) -> void:
	show_at(edge, t)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to)
	print("STILL ", to, "  site on ", city.pixel(city.at(SITE)))


## Today's way in, for comparison.
func _today() -> void:
	var view := RaidBoardView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.open(model, 0, true)
	await get_tree().create_timer(2.4).timeout
	get_tree().quit()


## REST for the sites `ids`; `coming`: while a raid is at hand their start and the raided site's name must be in the picture too.
func _rest(ids: Array, coming: bool = false) -> Array:
	city.camera.yaw_deg = CityViewStage.SLANT.x
	city.camera.pitch_deg = CityViewStage.SLANT.y
	var pose := city.fit(ids + [CityViewMarks.THEIRS], CityViewShots.ROOM, CityViewShots.LEAST)
	if not coming:
		return pose
	var room := CityViewShots.ROOM
	for i in 3:  # the names keep their px when the picture grows
		city.aim(pose[0], pose[1], pose[2])
		var pts := PackedVector2Array([city.pixel(START) + Vector2(0, 24), city.pixel(city.at(SITE)) + Vector2(0, 60), city.pixel(city.at(CityViewMarks.THEIRS)) - Vector2(0, CityViewMarks.TOWER)])
		for id: int in ids:
			pts.append(city.pixel(city.at(id)))
		var box := PencilShapes.bounds(pts)
		var mid := city.camera.unproject(box.get_center()) / city.look.metre
		pose = [Vector2(mid.x, mid.z), float(pose[1]) * maxf(box.size.x / room.size.x, box.size.y / room.size.y), room.get_center()]
	return pose


## Their way, as the city view draws it (one stroke) and as the streets have it, point for point.
func _lines() -> void:
	var to := city.at(SITE)
	line_raid = _even(model.path(model.frames[0]["routes"][0]))
	var bow := (to - START).orthogonal() * 0.12
	line_city = _even(PencilShapes.bezier(START, (START + to) * 0.5 + bow, to))


static func _even(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var long := PencilShapes.length_of(line)
	var k := 0
	var gone := 0.0
	for i in PIECES + 1:
		var want := long * i / PIECES
		while k < line.size() - 2 and gone + line[k].distance_to(line[k + 1]) < want:
			gone += line[k].distance_to(line[k + 1])
			k += 1
		out.append(line[k].move_toward(line[k + 1], want - gone))
	return out


## The camera `s` of the way from REST `from` to the raid's pose. The raided site goes straight across the screen from where it was to where it will be;
## the width changes by ratio, so nothing seems to stop or rush.
func _pose(from: Array, s: float) -> void:
	var cam := home.copy()
	var at := city.at(SITE)
	home_px = home.project(Vector3(at.x, 0, at.y) * city.look.metre)
	var there := cam.copy()
	there.yaw_deg = CityViewStage.SLANT.x
	there.pitch_deg = CityViewStage.SLANT.y
	there.ortho = float(from[1]) * city.look.metre
	_put(there, from[0], from[2])
	var rest_px := there.project(Vector3(at.x, 0, at.y) * city.look.metre)
	cam.yaw_deg = lerpf(there.yaw_deg, home.yaw_deg, s)
	cam.pitch_deg = lerpf(there.pitch_deg, home.pitch_deg, s)
	cam.ortho = there.ortho * pow(home.ortho / there.ortho, s)
	_put(cam, at, rest_px.lerp(home_px, s))
	city.look_with(cam)
	raid.camera.yaw_deg = cam.yaw_deg
	raid.camera.pitch_deg = cam.pitch_deg
	raid.camera.ortho = cam.ortho
	raid.camera.target = cam.target
	raid._aim()


## Puts city point `at` on px `on` of `cam`.
func _put(cam: CityIsoCamera, at: Vector2, on: Vector2) -> void:
	cam.target = Vector3(at.x, 0, at.y) * city.look.metre
	cam.target += cam.target - cam.unproject(on)


## How far the raid's light has come from the site (metres), and with it the change from masses to houses.
func _front(metres: float) -> void:
	world.front(city.at(SITE), metres)
	for c: Node3D in [raid.props, raid.works, raid.effects, raid.figures]:
		c.visible = metres > FULL
	var env := raid._eye.environment
	var k := clampf(metres / FULL, 0.0, 1.0)
	env.glow_intensity = lerpf(0.8, raid.look.bloom, k)
	env.glow_hdr_threshold = lerpf(0.95, 1.0, k)


## The light front in F2 at time `t` (metres).
static func _reach(t: float) -> float:
	return ease(_part(t, 0.1, 0.95), 2.2) * 9000.0


static func _part(t: float, from: float, to: float) -> float:
	return clampf((t - from) / (to - from), 0.0, 1.0)


## A move that answers a press: under way in its first frame, a long settle.
static func _answer(x: float) -> float:
	return lerpf(smoothstep(0.0, 1.0, x), 1.0 - pow(1.0 - x, 2.2), 0.6)


static func _slap(t: float, from: float) -> float:
	return 0.0 if t < from else lerpf(1.35, 1.0, ease(_part(t, from, from + 0.18), 0.35))


func _ground(ours: Array, free: Array, dead: float = 0.0, won: float = 1.0) -> void:
	var ground := {}
	var spots := []
	for id in range(1, city.sites.size() + 1):
		ground[id] = Vector4(0, 0, 0 if id in CityViewShots.NEAR else 1, 0)
	for id: int in ours:
		ground[id] = Vector4(1, 0, 0, 0)
	ground[WON] = Vector4(won, 0, 0, 0)
	for id: int in free:
		ground[id] = Vector4(0, 1, 0, 0)
		spots.append(Vector4(city.at(id).x, city.at(id).y, 330.0, 1.0))
	if dead > 0.0:
		ground[SITE] = Vector4(1.0 - dead, 1 if SITE in free else 0, 0, 0)
	city.set_ground(ground)
	city.set_spots(spots)


func show_at(edge: String, t: float) -> void:
	_edge_marks(edge, t)
	over.queue_redraw()


func _edge_marks(edge: String, t: float) -> void:
	var q := {"ours": OURS, "free": FREE, "crew": [], "heat": 44, "hq": 10}
	var won := 1.0
	if edge == "F7":  # the site they come from first, then as F1
		won = _part(t, 0.15, 0.55)
		t = maxf(0.0, t - 0.6)
		edge = "F1"
	var burned := edge == "F6b"
	if burned:
		edge = "F6"
	_aim = 0.0
	_cross = 0.0
	_dead = 0.0
	_bang = 0.0
	marks.start = Vector2.INF
	var s := 0.0
	var line := 0.0  # how much of their line is solid
	var drop := 0.0  # how far it has fallen into the streets
	paper.visible = false
	verb.visible = false
	match edge:
		"F1":
			q["heat"] = roundi(lerpf(44, 52, _part(t, 0.0, 0.3)))
			_bang = 1.0 - _part(t, 0.3, 0.55) if t >= 0.3 else 0.0
			city.set_hush(0.28 * _part(t, 0.3, 0.5))
			line = _part(t, 0.75, 1.35)
			_aim = _part(t, 1.35, 1.55)
			paper.visible = t >= 1.7
			paper.scale = Vector2.ONE * maxf(_slap(t, 1.7), 0.01)
			paper.stamp_word = RaidPaper.STAMP_INTERCEPTED if t >= 2.0 else ""
			verb.visible = t >= 2.5
			verb.scale = Vector2.ONE * maxf(_slap(t, 2.5), 0.01)
			_front(0.0)
		"F2":
			q["heat"] = 52
			s = _answer(_part(t, 0.0, TILT))
			city.set_hush(0.28)
			line = 1.0
			drop = _part(t, 0.1, 0.9)
			_aim = 1.0
			paper.visible = true
			paper.scale = Vector2.ONE
		"F6":
			q["heat"] = 52
			q["hq"] = 10 if burned else 10 - roundi(3.0 * _part(t, 1.75, 2.05))
			s = 1.0 - ease(_part(t, 0.0, TILT), -1.8)
			city.set_hush(0.28 * (1.0 - _part(t, 2.0, 2.4)))
			_cross = 1.0
			_dead = _part(t, 1.2, 1.7)
	(raid._meshes["plan"] as MeshInstance3D).visible = edge != "F6"
	var from := rest if edge != "F6" else rest_after
	if edge == "F1":  # makes room for their start
		var k := smoothstep(0.0, 1.0, _part(t, 0.0, 0.6))
		from = [(rest_after[0] as Vector2).lerp(rest[0], k), lerpf(rest_after[1], rest[1], k), rest[2]]
	_pose(from, s)
	if edge == "F2":
		_front(_reach(t))
	elif edge == "F6":
		_front(_reach(1.05 - t))
	var free := FREE.duplicate()
	if edge == "F2" or (edge == "F6" and t < 2.7):
		free.clear()
	elif edge == "F1" and t > 0.3:
		free.clear()
	q["free"] = free
	if edge == "F6" and _dead >= 1.0:
		q["ours"] = OURS.filter(func(id: int) -> bool: return id != SITE)
		if t < 2.7:
			q["gone"] = [SITE]
		else:  # it can be tried again
			free[SITE] = 1
	if won < 1.0:
		q["ours"] = OURS.filter(func(id: int) -> bool: return id != WON)
	_ground(OURS, free.keys(), _dead if edge == "F6" else 0.0, won)
	city.set_fires([Vector4(city.at(SITE).x, city.at(SITE).y, 420.0, 1.1)] if burned else [])
	marks.show_state(q)
	hud.show_state(q)
	hud.queue_redraw()
	paper.position = Vector2(12, 12)
	paper.pivot_offset = paper.size * 0.5
	verb.pivot_offset = verb.size * 0.5
	verb.position = Vector2(1245 - verb.size.x, 616)
	pencil.begin()
	if edge != "F6":
		_their_line(line, drop, edge)
	if burned:
		pencil.circle("loop", city.pixel(city.at(SITE)), Vector2(44, 34), GreasePencilMark.Ink.PLAN, 3, 1.0)
	elif _cross > 0.0 and _dead < 1.0:
		var c := city.pixel(city.at(SITE))
		pencil.cross("cross", Rect2(c - Vector2.ONE * 24.0, Vector2.ONE * 48.0), GreasePencilMark.Ink.THREAT, 0.0, 3, 1.0)
	pencil.end()
	_people(edge, t if not burned or t < 1.7 else t + 0.35, burned)
	# the Heat line makes room for the raid's own bar, and comes back
	var gone := _part(t, 0.0, 0.25) if edge == "F2" else (1.0 - _part(t, 1.0, 1.25) if edge == "F6" else 0.0)
	hud.position.y = -80.0 * gone
	hud.visible = gone < 1.0


func _their_line(solid: float, drop: float, edge: String) -> void:
	var px := PackedVector2Array()
	for i in PIECES + 1:
		var u := float(i) / PIECES
		px.append(city.pixel(line_city[i].lerp(line_raid[i], smoothstep(0.0, 1.0, clampf(drop * 1.6 - u * 0.6, 0.0, 1.0)))))
	marks.start = px[0]
	var long := PencilShapes.length_of(px)
	px = PencilShapes.trim(px, 20.0, long - 34.0)
	long = PencilShapes.length_of(px)
	if solid < 1.0:  # known since the run was picked, not begun yet
		var run := solid * long
		var n := 0
		while run + 8.0 < long:
			pencil.stroke("dash%d" % n, [PencilShapes.trim(px, run, minf(run + 24.0, long))], GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 5, true)
			run += 40.0
			n += 1
	if solid > 0.02:
		var done := PencilShapes.trim(px, 0.0, long * solid)
		var drawn: Array[PackedVector2Array] = [done]
		if solid >= 1.0:
			drawn = PencilShapes.arrow(done, 22.0, 5)
		pencil.stroke("come", drawn, GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 5, true)


## Everybody: locked at a site, on the way, or in the hand.
func _people(edge: String, t: float, burned: bool) -> void:
	for i in SLOTS.size():
		var s: String = SLOTS[i]
		var p: CityPhoto = photos[s]
		var at := city.pixel(city.at(POSTS[s])) + Vector2(14, -58)
		var into := CityViewHud.HAND + Vector2(i * CityViewHud.HAND_STEP, 0)
		var share := 0.0
		var shrink := 0.0  # into the coin they stand by
		if edge == "F2":
			shrink = _part(t, 0.0, 0.14)
		elif edge == "F6":
			share = ease(_part(t, 2.1 + 0.1 * i, 2.5 + 0.1 * i), -1.8)
		p.visible = not (edge == "F6" and t < 1.1)
		p.posted = share <= 0.0
		p.lost = edge == "F6" and s == "DRIFT" and not burned
		p.empty = false
		p.scale = Vector2.ONE * lerpf(0.52, 1.0, share) * maxf(1.0 - shrink, 0.01)
		p.pivot_offset = Vector2.ZERO
		if p.lost:  # goes out with the site; an empty place in the hand is left
			share = 0.0 if t < 2.1 else 1.0
			p.empty = share > 0.0
			p.visible = p.visible and (_dead < 0.6 or p.empty)
			p.scale = Vector2.ONE * (1.0 if p.empty else 0.52)
			p.posted = false
		p.position = at.lerp(into, share) - Vector2(0, sin(share * PI) * 40.0) + Vector2(-14, 58) * shrink
		if edge == "F2":
			p.visible = shrink < 1.0  # the crew's rows open once the camera stands (raid_open)
		p.queue_redraw()


func _draw_over() -> void:
	var at := city.pixel(city.at(SITE))
	if _aim > 0.0:
		var r := lerpf(60.0, 27.0, ease(_aim, 0.4))
		for pass_color: Array in [[Palette.VINYL_EXTRUDE, 8.0], [Palette.PENCIL_THREAT, 4.0]]:
			for i in 4:
				var a := TAU * i / 4.0
				over.draw_arc(at, r, a + 0.22, a + TAU / 4.0 - 0.22, 14, pass_color[0], pass_color[1], true)
				var d := Vector2.RIGHT.rotated(a)
				over.draw_line(at + d * r * 0.8, at + d * r * 1.3, pass_color[0], pass_color[1], true)
		over.draw_string_outline(Palette.display(), at + Vector2(-60, 54), "CHROME GARAGE", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, 7, Palette.VINYL_EXTRUDE)
		over.draw_string(Palette.display(), at + Vector2(-60, 54), "CHROME GARAGE", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, Palette.TEXT_HI)
	if _bang > 0.0:
		var c := Vector2(CityViewHud.BAR.position.x + CityViewHud.BAR.size.x * 0.5, 32)
		over.draw_arc(c, 18.0 + 50.0 * (1.0 - _bang), 0, TAU, 32, Color(Palette.PENCIL_THREAT, _bang), 5.0, true)


## The hand-over in numbers: blocks of the quarter, how long each takes to change, how many change at once, and how high both builds are.
func _count() -> void:
	var metre := city.look.metre
	var b: Array = model.data["box"]
	var box := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(city.look.detail_far)
	var ways: Array[float] = []
	for block in model.city.blocks:
		var mid := PencilShapes.bounds(block).get_center()
		if box.has_point(mid):
			ways.append(mid.distance_to(city.at(SITE)) + 350.0)  # half of the torn edge
	ways.sort()
	var frames := 0
	var most := 0
	var fastest := 99
	var first := -1
	var last := 0
	var busy := {}
	for f in 91:
		var front := _reach(f / 60.0)
		var now := 0
		for i in ways.size():
			var k := (front - ways[i]) / CityRaidWorld.TURN
			if k > 0.0 and k < 1.0:
				now += 1
				busy[i] = int(busy.get(i, 0)) + 1
		most = maxi(most, now)
		if now > 0:
			frames += 1
			first = f if first < 0 else first
			last = f
	for i: int in busy:
		fastest = mini(fastest, busy[i])
	print("COUNT %d of %d blocks in the quarter; they change from %.2f to %.2f s, each in %d frames of 1/60 s or more, at most %d at once" % [ways.size(), model.city.blocks.size(), first / 60.0, last / 60.0, fastest, most])
	for q: Array in [["masses", (raid._view.get_node("FarMass") as MeshInstance3D).mesh, 1.0], ["houses", city.near, 1.0 / metre]]:
		var a := (q[1] as ArrayMesh).surface_get_arrays(0)
		var who: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
		var ups := {}
		for i in range(0, who.size(), 4):
			if box.has_point(Vector2(who[i], who[i + 1]) / metre) and who[i + 3] > 0.0:
				ups[Vector2(who[i], who[i + 1])] = who[i + 3] * float(q[2])
		var list := ups.values()
		list.sort()
		print("COUNT %s in the quarter: %d, height half under %.0f m, nine in ten under %.0f m, highest %.0f m; whole mesh %d vertices" % [q[0], list.size(), list[list.size() / 2], list[int(list.size() * 0.9)], list[-1], (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
