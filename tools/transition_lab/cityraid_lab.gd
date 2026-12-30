extends Control
## Prototype for the board F2 (docs/storyboards/transitions/F2_city_to_posts.md): the city tips over and is the raid's table. F1, F6 and F7 run on the real
## screens in `cityraid_joined`; F2 follows when the board can take over from it. A frame depends only on the time.
##   bash tools/cloud/render.sh <out.avi> 24 res://tools/transition_lab/cityraid_lab.tscn -- --edge=F2|today
##   ... cityraid_lab.tscn -- --out=<dir> --stills=F2:0.0,F2:0.6      (single frames)
##   ... cityraid_lab.tscn -- --count        (the hand-over from masses to houses in numbers)

const FIX := "res://tools/raid_board_lab/fixtures/"
const SITE := 6
const START := Vector2(1818, 2121)
const OURS := [0, 2, 3, 4, 5, 6, 7, 8, 11, 12]
const FREE := {1: 2, 9: 2}
const LONG := {"F2": 1.5}
const HOLD := 0.7  # the last picture stands
const TILT := 1.1  # seconds of the camera's move
const FULL := 8999.0  # metres of the light front: it has passed everything the raid shows
const SLOTS := ["DRIFT", "HEX", "ROOK", "FLINT"]
const POSTS := {"DRIFT": 6, "HEX": 8, "ROOK": 12, "FLINT": 11}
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
var hand := RaidAtHandView.new()  # F1's end: its line and order go through F2
var things := Control.new()  # paper, photos and the verb, which keep their place on the screen
var photos := {}
var rest: Vector3  # REST with their start in the picture (a pose of CityViewGround)
var home := CityIsoCamera.new()  # the raid's own pose
var _edge := ""
var _t := 0.0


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
	world = CityRaidWorld.new(city, city.near, raid)
	marks = CityViewSigns.new(city, moves)
	hud = CityHeatLine.new(city.look)
	hud.lines = LINES
	hud.next = 50
	for c: Control in [marks, hud, things]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := RaidPaper.new(raid.look.corporation, "CHROME GARAGE")
	paper.custom_minimum_size = Vector2(RaidBoardView.PAPER_W, 0)
	paper.add_row("FROM", model.data["start"])
	var column := RaidBoardColumn.new(raid.look)
	paper.body.add_child(column)
	hand.pixel = city.pixel
	things.add_child(hand)
	hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.show_units(model.frames[0]["units"], 0)
	for s: String in SLOTS:
		var p := CityHandPhoto.new({"sign": s, "cls": CLASSES[s]}, city.look)
		photos[s] = p
		things.add_child(p)
	_facts(OURS, FREE)
	city.set_places(marks.model)
	var targets: Array[Dictionary] = [{"at": city.at(SITE), "name": campaign.sites[SITE]["name"], "way": model.path(model.frames[0]["routes"][0])}]
	hand.set_raid(START, targets, paper)
	hand.set_plan(true)
	rest = _rest()
	print("REST with their start ", rest, " raid pose at ", raid.city_point(size * 0.5), " wide ", home.ortho / raid.look.metre)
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


## What the city view is told: `ours`, `free` (id -> tier).
func _facts(ours: Array, free: Dictionary) -> void:
	var m := CityViewModel.new()
	m.sites = campaign.sites
	m.ours.assign(ours)
	m.near.assign(CityLabCampaign.NEAR)
	for id: int in free:
		m.free[id] = {"tier": free[id], "heat": 0, "gives": [], "raid": {}}
	marks.model = m
	city._sites = m.sites


## REST as the city view has it, but their start and the raided site's name are in the picture too.
func _rest() -> Vector3:
	var pose := city.rest(marks.model)
	var room := city.look.room
	for i in 3:  # the names keep their px when the picture grows
		city.stand(pose)
		var pts := PackedVector2Array([city.pixel(START) + Vector2(0, 24), city.pixel(city.at(SITE)) + Vector2(0, 60), city.pixel(city.at(CityViewModel.THEIRS)) - Vector2(0, city.look.tower_room)])
		for id in marks.model.in_sight():
			pts.append(city.pixel(city.at(id)))
		var box := PencilShapes.bounds(pts)
		pose = city._on(box.get_center(), pose.z * maxf(box.size.x / room.size.x, box.size.y / room.size.y), room.get_center())
	return pose


## The camera `t` seconds into its way from REST to the raid's pose, on the shared path. The raided site goes straight across the screen from
## where it was to where it will be; the width changes by ratio, so nothing seems to stop or rush.
func _pose(t: float) -> void:
	var at := city.at(SITE)
	var held := Vector3(at.x, 0, at.y) * city.look.metre
	city.camera.yaw_deg = city.look.yaw_deg
	city.camera.pitch_deg = city.look.pitch_deg
	city.stand(rest)
	var there := HeldPose.of(city.camera, held)
	var here := HeldPose.of(home, held)
	var path := CameraPath.new(there).to(here, TILT, &"answer")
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


## All that is ours is lit; no lamps while a raid is at hand.
func _light() -> void:
	var ground := {}
	for id: int in campaign.sites:
		var ours := id in OURS
		ground[id] = Vector4(1.0 if ours else 0.0, 0, 0 if id in CityLabCampaign.NEAR else 1, 0)
		city.set_front(id, city.at(id), 1.0 if ours else 0.0)
	city.set_ground(ground)
	city.set_spots([])


## F2, `t` seconds in.
func show_at(_name: String, t: float) -> void:
	city.set_hush(city.look.raid_dark)
	city.keep(SITE)
	hand.show_at(hand.seconds())
	hand.laid = _part(t, 0.1, 0.9)
	world.plan(1.0)
	_pose(t)
	_front(_reach(t))
	_things(_part(t, 0.8, 1.05))
	_light()
	_facts(OURS, {})
	marks.queue_redraw()
	hud.heat = 52
	hud.next = 50
	hud.due = true
	hud.queue_redraw()
	hand.redraw()
	hand.verb.hide()
	_people(t)
	# the Heat line makes room for the raid's own bar
	var gone := _part(t, 0.0, 0.25)
	hud.position.y = -80.0 * gone
	hud.visible = gone < 1.0


## Everybody at the site they hold; their photos drop into the coins, the crew's rows open once the camera stands.
func _people(t: float) -> void:
	var look := city.look
	for s: String in SLOTS:
		var p: CityHandPhoto = photos[s]
		var at := city.pixel(city.at(POSTS[s])) + look.posted_at
		at.x = maxf(at.x, look.card_size.x * look.posted_scale * 0.5 + 12.0)
		var shrink := _part(t, 0.0, 0.14)
		p.visible = shrink < 1.0
		p.posted = true
		p.stand(at - look.posted_at * shrink, look.posted_scale * maxf(1.0 - shrink, 0.01), 3.0 if int(POSTS[s]) % 2 == 0 else -3.0)
		p.queue_redraw()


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
