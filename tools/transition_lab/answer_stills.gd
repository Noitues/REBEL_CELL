extends "res://tools/city_view_lab/city_view_lab.gd"
## Lab: the stills under the boards of group "answer" (docs/storyboards/transitions, E1, E2, G1, G3): the city view of
## tools/city_view_lab in the states between two news. Nothing moves here; `make_answer_sheets.py` draws the boards over them.
##   bash tools/cloud/render.sh <f.avi> 6 res://tools/transition_lab/answer_stills.tscn -- --out=<dir> [--shots=a,b]

var signs: AnswerNews


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var out := "user://answer"
	var shots := AnswerShots.ALL.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			shots = Array(a.trim_prefix("--shots=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	stage.open(size)
	marks = CityViewMarks.new(stage)
	signs = AnswerNews.new(stage)
	for c: Control in [marks, hud, _over, signs]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key: String in shots:
		_show(AnswerShots.ALL[key])
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(key + ".png"))
		print("SHOT ", key)
	get_tree().quit()


## As the city view shows `q`, with what only these boards need: a camera of its own (`wide`, metres, round site `about`), a
## district's power (`power`), ground that is theirs but no longer shut (`awake`), lamps half open (`lamp`), the news marks.
func _show(q: Dictionary) -> void:
	for n in _over.get_children():
		n.free()
	pencil = PencilSet.under(_over)
	var seen: Array = q.get("fit", (q["ours"] as Array) + (q["free"] as Dictionary).keys() + [CityViewMarks.THEIRS])
	var pose := stage.fit(seen, CityViewShots.ROOM, CityViewShots.LEAST)
	stage.aim(pose[0], pose[1], pose[2])
	if q.has("fit_to"):  # on the way to a new REST: [sites, how far 0 to 1]
		var to := stage.fit(q["fit_to"][0], CityViewShots.ROOM, CityViewShots.LEAST)
		pose = [(pose[0] as Vector2).lerp(to[0], q["fit_to"][1]), lerpf(pose[1], to[1], q["fit_to"][1]), to[2]]
	if q.has("wide"):
		var id := int(q["about"])
		pose = [stage.at(id), float(q["wide"]), stage.pixel(stage.at(id)).lerp(q.get("to", Vector2(640, 340)), float(q.get("pull", 0.0)))]
	stage.aim(pose[0], pose[1], pose[2])
	var ground := {}
	for id in range(1, stage.sites.size() + 1):
		ground[id] = Vector4(0, 0, 0 if id in (q.get("awake", CityViewShots.NEAR) as Array) else 1, 0)
	for id: int in q["ours"]:
		ground[id] = Vector4(1, 0, 0, 0)
	for id: int in q.get("power", {}):
		ground[id] = Vector4(q["power"][id], 0, 0, 0)
	var spots := []
	for id: int in q["free"]:
		ground[id] = Vector4(0, 1, 0, 0)
		spots.append(_spot(id, 330.0, float((q.get("lamp", {}) as Dictionary).get(id, 1.0))))
	for id: int in q.get("spots", []):
		spots.append(_spot(id, float(q.get("spot_reach", 330.0)), 1.0))
	stage.set_look(1)  # light from below, as chosen
	stage.set_ground(ground)
	stage.set_spots(spots)
	stage.set_fires([])
	stage.set_hush(float(q.get("dark", 0.0)))
	stage.shoot()
	marks.start = Vector2.INF
	marks.show_state(q)
	marks.visible = not q.get("bare", false)
	hud.clip_contents = true  # on the way back only the Heat line is there, no hand
	hud.offset_bottom = -650.0 if q.get("bare", false) else 0.0
	hud.show_state(q)
	pencil.begin()
	_photos(q)
	pencil.end()
	signs.show_state(q)


func _spot(id: int, reach: float, strength: float) -> Vector4:
	var p := stage.at(id)
	return Vector4(p.x, p.y, reach, strength)
