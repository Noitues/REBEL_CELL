extends Control
## Lab for the city view and the netrun choice (docs/storyboards/CITY_VIEW_BRIEF.md): stills of its directions and states.
##   python tools/run_windowed.py --log <f> -- --resolution 1280x720 res://tools/city_view_lab/city_view_lab.tscn -- --out=<dir> [--shots=a,b,c]
## The campaign is the recorded one of raid_turn / raid_works, between those two raids; who is where and the Heat are set here.

const SETTLE := 4
const ROOM := Rect2(0, 0, 1280, 720)

var stage := CityViewStage.new()
var marks: CityViewMarks
var hud := CityViewHud.new()
var pencil: PencilSet
var _over := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var out := "user://city_view"
	var shots := CityViewShots.ALL.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			shots = Array(a.trim_prefix("--shots=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	stage.open(size)
	print("CITY ", Time.get_ticks_msec() - t, " ms")
	marks = CityViewMarks.new(stage)
	for c: Control in [marks, hud, _over]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key: String in shots:
		_show(CityViewShots.ALL[key])
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(key + ".png"))
		print("SHOT ", key, " ", Time.get_ticks_msec() - t, " ms")
	get_tree().quit()


func _show(q: Dictionary) -> void:
	for n in _over.get_children():
		n.free()
	pencil = PencilSet.under(_over)
	var seen: Array = (q["ours"] as Array) + (q["free"] as Dictionary).keys() + (q.get("gone", []) as Array) + [CityViewMarks.THEIRS]
	var pose := stage.fit(seen, CityViewShots.ROOM, CityViewShots.LEAST)
	if q.get("lean", false):
		pose = stage.lean(pose, int(q["picked"]), pow(CityViewShots.LEAN, float(q.get("by", 1.0))), CityViewShots.PULL * float(q.get("by", 1.0)), CityViewShots.LEAN_TO)
	print("POSE ", pose)
	stage.aim(pose[0], pose[1], pose[2])
	var ground := {}
	for id in range(1, stage.sites.size() + 1):
		ground[id] = Vector4(0, 0, 0 if id in CityViewShots.NEAR else 1, 0)
	for id: int in q["ours"]:
		ground[id] = Vector4(1, 0, 0, 0)
	var spots := []
	for id: int in q["free"]:
		ground[id] = Vector4(0.0, 1, 0, 0)
		var p := stage.at(id)
		spots.append(Vector4(p.x, p.y, 330.0, 1.0 if not q.has("picked") or q["picked"] == id else 0.35))
	stage.set_ground(ground)
	stage.set_spots(spots)
	stage.set_fires((q.get("fires", []) as Array).map(func(id: int) -> Vector4: return Vector4(stage.at(id).x, stage.at(id).y, 420.0, 1.1)))
	stage.set_look(int(q.get("look", 1)))
	stage.set_hush(float(q.get("dark", 0.0)))
	stage.shoot()
	marks.start = Vector2.INF
	marks.show_state(q)
	hud.show_state(q)
	pencil.begin()
	_photos(q)
	_plan(q)
	pencil.end()


## The crew that stand at their sites, and the one held over a site.
func _photos(q: Dictionary) -> void:
	for p: Dictionary in q["crew"]:
		var site := int(p.get("site", 0))
		if site != 0 and q.get("at_site", false):
			var c := CityPhoto.new(p, 0.52, 3.0 if site % 2 == 0 else -3.0)
			c.posted = true
			_over.add_child(c)
			c.position = stage.pixel(stage.at(site)) + Vector2(14, -58)
			c.position.x = maxf(c.position.x, 12.0)  # who is locked where is never cut by the edge
		if p.get("held", false):
			var c := CityPhoto.new(p, float(q.get("held_size", 1.12)), 6.0)
			c.lit = true
			_over.add_child(c)
			c.position = (stage.pixel(stage.at(int(q["over"]))) if q.has("over") else Vector2.ZERO) + (q.get("held_at", Vector2(26, -40)) as Vector2)
	if q.has("sticker"):
		var s: Array = q["sticker"]
		var w := RaidSticker.new(s[0], UiTheme.HEADING, RaidSticker.YELLOW, -3.0).stamp_only()
		_over.add_child(w)
		w.position = stage.pixel(stage.at(int(s[1]))) + (s[2] as Vector2) - w.size * 0.5


## Pencil: yellow is where we go, red where they come, if this run brings them.
func _plan(q: Dictionary) -> void:
	if q.has("loop"):
		pencil.circle("loop", stage.pixel(stage.at(int(q["loop"]))), Vector2(58, 40), GreasePencilMark.Ink.PLAN, 3, 1.0, true)
	if q.has("go"):
		_arrow("go", q["go"], GreasePencilMark.Ink.PLAN, 5)
	if q.has("come"):
		_arrow("come", q["come"], GreasePencilMark.Ink.THREAT, 8, true)
		marks.start = stage.pixel(q["come"][0])
		pencil.circle("hit", stage.pixel(stage.at(int(q["come"][-1]))), Vector2(34, 27), GreasePencilMark.Ink.THREAT, 9, 1.0, true)


## An arrow through sites and city points, ending short of the last. `dashed`: it has not begun, it comes only if the run is made.
func _arrow(key: String, way: Array, ink: GreasePencilMark.Ink, seed: int, dashed: bool = false) -> void:
	var pts := PackedVector2Array()
	for w: Variant in way:
		pts.append(stage.pixel(w if w is Vector2 else stage.at(int(w))))
	pts[0] += (pts[1] - pts[0]).normalized() * 26.0
	var n := pts.size() - 1
	pts[n] += (pts[n - 1] - pts[n]).normalized() * 34.0
	if dashed:
		var line := PencilShapes.chaikin(pts)
		var run := 0.0
		var dash_no := 0
		var dash := PackedVector2Array([line[0]])
		for i in range(1, line.size()):
			var left := line[i - 1].distance_to(line[i])
			var from := line[i - 1]
			while left > 0.0:  # 26 px on, 16 px off
				var on := run < 26.0
				var go := minf(left, (26.0 if on else 42.0) - run)
				from = from.move_toward(line[i], go)
				left -= go
				run += go
				if on:
					dash.append(from)
				if on and run >= 26.0:
					pencil.stroke("%s%d" % [key, dash_no], [dash], ink, 1.0, 0.0, false, seed, true)
					dash_no += 1
				elif run >= 42.0:
					run = 0.0
					dash = PackedVector2Array([from])
		pts = PackedVector2Array([pts[n] + (pts[n - 1] - pts[n]).normalized() * 30.0, pts[n]])
	pencil.stroke(key, PencilShapes.arrow(PencilShapes.chaikin(pts), 24.0, seed), ink, 1.0, 0.0, false, seed, true)
