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
## F6: down beside the site first (at NEAR_PX, so many metres across), still while its lights die, then up to REST: seconds of the three.
const BACK := Vector3(0.65, 0.6, 0.85)
const NEAR_PX := Vector2(660, 390)
const NEAR_WIDE := 5000.0
const FULL := 8999.0  # metres of the light front: it has passed everything the raid shows
const SLOTS := ["DRIFT", "HEX", "ROOK", "FLINT"]
const POSTS := {"DRIFT": 7, "HEX": 2, "ROOK": 3, "FLINT": 4}
const LINES: Array[int] = [25, 50, 75, 100]
const CLASSES := {"DRIFT": "GUNNER", "HEX": "HACKER", "ROOK": "SAPPER", "FLINT": "FIXER"}

var city := CityRaidCity.new(load(CityViewLookData.CONFIG_PATH))
var raid: RaidBoardStage
var world: CityRaidWorld
var model: RaidBoardModel
var marks: CityViewSigns
var moves := CityMoves.new()
var campaign := CityLabCampaign.new()
var hud: CityHeatLine
var pencil: PencilSet
var hand := RaidAtHandView.new()  # F1 and F7, and their line and order through F2
var over := Control.new()
var things := Control.new()  # paper, photos and the verb, which keep their place on the screen
var photos := {}
var rest: Vector3  # REST with their start in the picture, and without it (a pose of CityViewGround)
var rest_after: Vector3
var home := CityIsoCamera.new()  # the raid's own pose
var _edge := ""
var _t := 0.0
var _dead := 0.0
var _now: Dictionary = {}  # what `hand` asks of the city
var _cross := 0.0
var _lost := false  # the site is no longer ours and cannot be tried yet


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
	city.prepare(model, "works", FIX + "city.json")
	city.open(FIX + "city.json", CityLabCampaign.MAP, campaign.from, campaign.to, size)
	raid.show_raid(model, size)
	raid.set_light(model.frames[0])
	home = raid.camera.copy()
	world = CityRaidWorld.new(city, raid)
	marks = CityViewSigns.new(city, moves)
	hud = CityHeatLine.new(city.look)
	hud.lines = LINES
	hud.next = 50
	for c: Control in [marks, over, hud, things]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.draw.connect(_draw_over)
	pencil = PencilSet.under(marks)
	var paper := RaidPaper.new(raid.look.corporation, "CHROME GARAGE")
	paper.custom_minimum_size = Vector2(170, 0)
	paper.add_row("FROM", model.data["start"])
	var column := RaidBoardColumn.new(raid.look)
	paper.body.add_child(column)
	hand.pixel = city.pixel
	things.add_child(hand)
	hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.moved.connect(func(state: Dictionary) -> void: _now = state)
	column.show_units(model.frames[0]["units"], 0)
	for s: String in SLOTS:
		var p := CityHandPhoto.new({"sign": s, "cls": CLASSES[s]}, city.look)
		photos[s] = p
		things.add_child(p)
	_facts(OURS, FREE)
	rest_after = _rest(false)
	city.stand(rest_after)
	city.set_places(marks.model)
	var targets: Array[Dictionary] = [{"at": city.at(SITE), "name": campaign.sites[SITE]["name"], "way": model.path(model.frames[0]["routes"][0])}]
	hand.set_raid(START, targets, paper)
	rest = _rest(true)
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


## What the city view is told: `ours`, `free` (id -> tier), `gone`, `fires`.
func _facts(ours: Array, free: Dictionary, gone: Array = [], fires: Array = []) -> void:
	var m := CityViewModel.new()
	m.sites = campaign.sites
	m.ours.assign(ours)
	m.gone.assign(gone)
	m.fires.assign(fires)
	m.near.assign(CityLabCampaign.NEAR)
	for id: int in free:
		m.free[id] = {"tier": free[id], "heat": 0, "gives": [], "raid": {}}
	marks.model = m
	city._sites = m.sites


## REST as the city view has it; `coming`: while a raid is at hand their start and the raided site's name must be in the picture too.
func _rest(coming: bool) -> Vector3:
	var pose := city.rest(marks.model)
	if not coming:
		return pose
	var room := city.look.room
	for i in 3:  # the names keep their px when the picture grows
		city.stand(pose)
		var pts := PackedVector2Array([city.pixel(START) + Vector2(0, 24), city.pixel(city.at(SITE)) + Vector2(0, 60), city.pixel(city.at(CityViewModel.THEIRS)) - Vector2(0, city.look.tower_room)])
		for id in marks.model.in_sight():
			pts.append(city.pixel(city.at(id)))
		var box := PencilShapes.bounds(pts)
		pose = city._on(box.get_center(), pose.z * maxf(box.size.x / room.size.x, box.size.y / room.size.y), room.get_center())
	return pose


## The camera `t` seconds into its way between REST `from` and the raid's pose, on the shared path. The raided site goes straight across the screen from
## where it was to where it will be; the width changes by ratio, so nothing seems to stop or rush.
func _pose(from: Vector3, t: float, back: bool) -> void:
	var at := city.at(SITE)
	var held := Vector3(at.x, 0, at.y) * city.look.metre
	city.camera.yaw_deg = city.look.yaw_deg
	city.camera.pitch_deg = city.look.pitch_deg
	city.stand(from)
	var there := HeldPose.of(city.camera, held)
	var here := HeldPose.of(home, held)
	var path := CameraPath.new(there).to(here, TILT, &"answer")
	if back:
		var beside := HeldPose.new(held, NEAR_PX, city.look.yaw_deg, city.look.pitch_deg, NEAR_WIDE * city.look.metre)
		path = CameraPath.new(here).to(beside, BACK.x).rest(BACK.y).to(there, BACK.z)
	(path.at(t) as HeldPose).put(raid.camera)
	city.look_with(raid.camera)
	city.face_smoke()
	raid._aim()


## How far the raid's light has come from the site (metres), and with it the change from masses to houses.
func _front(metres: float) -> void:
	world.front(city.at(SITE), metres)
	var env := raid._eye.environment
	var k := clampf(metres / FULL, 0.0, 1.0)
	env.glow_intensity = lerpf(0.8, raid.look.bloom, k)
	env.glow_hdr_threshold = lerpf(0.95, 1.0, k)


## What stands in the streets of the raid (barricades, cars, foam) comes up out of the ground, `up` 0 to 1 of the way.
func _things(up: float) -> void:
	for c: Node3D in [raid.props, raid.works, raid.effects, raid.figures]:
		c.visible = up > 0.0
		c.scale.y = maxf(up, 0.01)


## The light front in F2 at time `t` (metres).
static func _reach(t: float) -> float:
	return ease(_part(t, 0.05, 0.85), 2.2) * 9000.0


static func _part(t: float, from: float, to: float) -> float:
	return clampf((t - from) / (to - from), 0.0, 1.0)


func _ground(ours: Array, free: Array, dead: float = 0.0, won: float = 1.0) -> void:
	var ground := {}
	var spots := []
	for id: int in campaign.sites:
		ground[id] = Vector4(0, 0, 0 if id in CityLabCampaign.NEAR else 1, 0)
		moves.put("lamp%d" % id, city.look.lamp_rest if id in free else 0.0)
	for id: int in ours:
		ground[id] = Vector4(1, 0, 0, 0)
	city.set_front(WON, city.at(WON), won)
	for id: int in free:
		ground[id] = Vector4(0, 1, 0, 0)
		spots.append(Vector4(city.at(id).x, city.at(id).y, city.look.lamp_reach, city.look.lamp_rest))
	if dead > 0.0:
		ground[SITE] = Vector4(1.0 if dead < 1.0 else 0.0, 1 if SITE in free else 0, 0, 0)
	city.set_front(SITE, city.at(SITE), 1.0 - dead)  # the outer streets first
	city.set_ground(ground)
	city.set_spots(spots)


func show_at(edge: String, t: float) -> void:
	_edge_marks(edge, t)
	over.queue_redraw()


func _edge_marks(edge: String, t: float) -> void:
	var q := {"ours": OURS, "gone": [], "heat": 44.0, "hq": 10}
	var won := 1.0
	hand.visible = edge != "F6" and edge != "F6b"
	if edge == "F1" or edge == "F7":
		hand.set_plan(true, edge == "F7")
		hand.show_at(t)
		won = _now["won"]
		edge = "F1"
	var burned := edge == "F6b"
	if burned:
		edge = "F6"
	_cross = 0.0
	_dead = 0.0
	_lost = false
	match edge:
		"F1":
			q["heat"] = roundf(lerpf(44, 52, _now["heat"]))
			city.set_hush(city.look.raid_dark * float(_now["dark"]))
			hand.laid = 0.0
			_front(0.0)
			_things(0.0)
		"F2":
			q["heat"] = 52
			city.set_hush(city.look.raid_dark)
			hand.set_plan(true)
			hand.show_at(hand.seconds())
			hand.verb.visible = false
			hand.laid = _part(t, 0.1, 0.9)
		"F6":
			q["heat"] = 52
			q["hq"] = 10 if burned else 10 - roundi(3.0 * _part(t, 1.9, 2.2))
			city.set_hush(city.look.raid_dark * (1.0 - _part(t, 2.0, 2.4)))
			_cross = 1.0
			_dead = _part(t, BACK.x + 0.05, BACK.x + BACK.y)
	world.plan(1.0 - _part(t, 0.0, 0.4) if edge == "F6" else 1.0)
	var from := rest if edge != "F6" else rest_after
	if edge == "F1":  # makes room for their start
		var k := smoothstep(0.0, 1.0, _now["room"])
		from = CityViewGround.between(rest_after, rest, k)
	_pose(from, t if edge != "F1" else 0.0, edge == "F6")
	if edge == "F2":
		_front(_reach(t))
		_things(_part(t, 0.8, 1.05))
	elif edge == "F6":
		_front(_reach(0.9 * (1.0 - t / BACK.x)))
		_things(1.0 - _part(t, 0.0, 0.3))
	var free := FREE.duplicate()
	if edge == "F2" or (edge == "F6" and t < 2.7):
		free.clear()
	elif edge == "F1" and float(_now["dark"]) > 0.0:
		free.clear()
	if edge == "F6" and _dead >= 1.0:
		q["ours"] = OURS.filter(func(id: int) -> bool: return id != SITE)
		if t < 2.7:
			_lost = true
		else:  # it can be tried again
			free[SITE] = 1
	if won < 1.0:
		q["ours"] = OURS.filter(func(id: int) -> bool: return id != WON)
	_ground(OURS, free.keys(), _dead if edge == "F6" else 0.0, won)
	city.set_fires([Vector4(city.at(SITE).x, city.at(SITE).y, city.look.fire.x, city.look.fire.y)] if burned else [])
	_facts(q["ours"], free, q["gone"], [SITE] if burned else [])
	marks.health = q["hq"]
	marks.queue_redraw()
	hud.heat = q["heat"]
	hud.next = 75 if edge == "F6" else 50  # the mark that brings a raid keeps its sign until the raid is over
	hud.queue_redraw()
	hand.mark_at = Vector2(hud.x_of(50.0), 32)
	hand.redraw()
	hand.verb.visible = hand.verb.visible and edge == "F1"
	pencil.begin()
	if burned:
		pencil.circle("loop", city.pixel(city.at(SITE)), Vector2(44, 34), GreasePencilMark.Ink.PLAN, 3, 1.0)
	elif _cross > 0.0 and _dead < 1.0:
		var c := city.pixel(city.at(SITE))
		pencil.cross("cross", Rect2(c - Vector2.ONE * 24.0, Vector2.ONE * 48.0), GreasePencilMark.Ink.THREAT, 0.0, 3, 1.0)
	pencil.end()
	_people(edge, t if not burned or t < 1.9 else t + 0.2, burned)
	# the Heat line makes room for the raid's own bar, and comes back
	var gone := _part(t, 0.0, 0.25) if edge == "F2" else (1.0 - _part(t, 1.75, 2.0) if edge == "F6" else 0.0)
	hud.position.y = -80.0 * gone
	hud.visible = gone < 1.0


## Everybody: locked at a site, on the way, or in the hand, where the city view has them.
func _people(edge: String, t: float, burned: bool) -> void:
	var look := city.look
	for i in SLOTS.size():
		var s: String = SLOTS[i]
		var p: CityHandPhoto = photos[s]
		var id: int = POSTS[s]
		var at := city.pixel(city.at(id)) + look.posted_at
		at.x = maxf(at.x, look.card_size.x * look.posted_scale * 0.5 + 12.0)
		var post := Vector4(at.x, at.y, look.posted_scale, 3.0 if id % 2 == 0 else -3.0)
		var into := look.hand_at + look.card_size * 0.5 + Vector2(i * look.hand_step, 0)
		var share := ease(_part(t, 2.1 + 0.1 * i, 2.5 + 0.1 * i), -1.8) if edge == "F6" else 0.0
		var shrink := _part(t, 0.0, 0.14) if edge == "F2" else 0.0  # into the coin they stand by; the crew's rows open once the camera stands
		var lost := edge == "F6" and s == "DRIFT" and not burned
		var now := post.lerp(Vector4(into.x, into.y, 1.0, [-2.5, 1.5, -1.0, 2.0][i % 4]), share)
		now.y -= sin(share * PI) * 40.0
		if edge == "F6":  # out of their coins again
			shrink = 1.0 - _part(t, BACK.x - 0.12, BACK.x)
		p.visible = shrink < 1.0
		p.posted = share <= 0.0 and not lost
		p.person["lost"] = lost and _dead >= 0.6
		p.stand(Vector2(now.x, now.y) - look.posted_at * shrink, now.z * maxf(1.0 - shrink, 0.01), now.w)
		p.queue_redraw()


func _draw_over() -> void:
	var at := city.pixel(city.at(SITE))
	if _lost:  # their dark, a red rim: never brighter than what is ours
		over.draw_circle(at, city.look.coin_ours + 3.0, Palette.PENCIL_THREAT, true, -1.0, true)
		over.draw_circle(at, city.look.coin_ours, Palette.VINYL_INK, true, -1.0, true)
		RaidBoardGlyphs.site(over, campaign.sites[SITE]["kind"], at, city.look.coin_ours * 0.62, Palette.PENCIL_THREAT)


## The hand-over in numbers: blocks of the quarter, how long each takes to change, how many change at once, and how high both builds are.
func _count() -> void:
	var metre := city.look.metre
	var ways: Array[float] = []
	var box := Rect2(city.far.blocks.middles[city.near.quarter[0]], Vector2.ZERO)
	for b in city.near.quarter:
		ways.append(city.far.blocks.middles[b].distance_to(city.at(SITE)) + 350.0)  # half of the torn edge
		box = box.merge(PencilShapes.bounds(model.city.blocks[b]))
	IdSort.sort_ids(ways)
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
	for q: Array in [["masses", (raid._view.get_node("FarMass") as MeshInstance3D).mesh, 1.0], ["houses", city.near.houses, 1.0 / metre]]:
		var a := (q[1] as ArrayMesh).surface_get_arrays(0)
		var who: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
		var ups := {}
		for i in range(0, who.size(), 4):
			if box.has_point(Vector2(who[i], who[i + 1]) / metre) and who[i + 3] > 0.0:
				ups[Vector2(who[i], who[i + 1])] = who[i + 3] * float(q[2])
		var list := ups.values()
		IdSort.sort_ids(list)
		print("COUNT %s in the quarter: %d, height half under %.0f m, nine in ten under %.0f m, highest %.0f m; whole mesh %d vertices" % [q[0], list.size(), list[list.size() / 2], list[int(list.size() * 0.9)], list[-1], (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
