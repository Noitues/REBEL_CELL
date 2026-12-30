extends "res://tools/city_view_lab/city_view_lab.gd"
## Lab: the stills under the boards of group "firstnight" (docs/storyboards/transitions, A3, A6, B4): the city from the title's pose down
## to the city view. Nothing moves here; `make_firstnight_sheets.py` draws the boards over them.
##   bash tools/cloud/render.sh <f.avi> 6 res://tools/transition_lab/firstnight_stills.tscn -- --out=<dir> [--shots=a,b]

const BOOK := "res://tools/raid_board_lab/fixtures/book.json"
const CARD_GAP := 26.0

var light := ColorRect.new()
var news: AnswerNews
var _stage: FirstnightStage


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var out := "user://firstnight"
	var shots := FirstnightShots.ALL.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			shots = Array(a.trim_prefix("--shots=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	_stage = FirstnightStage.new()
	stage = _stage
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	stage.open(size)
	marks = FirstnightMarks.new(stage)
	news = AnswerNews.new(stage)
	light.material = ShaderMaterial.new()
	(light.material as ShaderMaterial).shader = load("res://tools/transition_lab/firstnight_light.gdshader")
	for c: Control in [light, marks, hud, _over, news]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key: String in shots:
		_show(FirstnightShots.ALL[key])
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(key + ".png"))
		print("SHOT ", key)
	get_tree().quit()


func _show(q: Dictionary) -> void:
	for n in _over.get_children():
		n.free()
	pencil = PencilSet.under(_over)
	_stage.stand(Vector2.ZERO, CityViewShots.LEAST, size * 0.5, 40.0, 0.0)
	var pose := stage.fit(q.get("fit", [1, 2, 3, 8, CityViewMarks.THEIRS]), CityViewShots.ROOM, CityViewShots.LEAST)
	stage.aim(pose[0], pose[1], pose[2])
	var home := stage.at(CityViewMarks.HOME)
	if q.has("low"):  # between the title's pose (0) and rest (1)
		var k: float = q["low"]
		var end := stage.pixel(home)
		_stage.stand(home, FirstnightShots.TITLE_WIDE * pow(float(pose[1]) / FirstnightShots.TITLE_WIDE, k), FirstnightShots.TITLE_ON.lerp(end, k), lerpf(9.0, 40.0, k), lerpf(50.0, 0.0, k))
	elif q.has("wide"):
		stage.aim(home, float(q["wide"]), stage.pixel(home).lerp(q.get("to", Vector2(640, 380)), float(q.get("pull", 1.0))))
	var ground := {}
	for id in range(1, stage.sites.size() + 1):
		ground[id] = Vector4(0, 0, 0 if id in CityViewShots.NEAR else 1, 0)
	for id: int in q["ours"]:
		ground[id] = Vector4(1, 0, 0, 0)
	var spots := []
	for id: int in q["free"]:
		ground[id] = Vector4(0, 1, 0, 0)
		spots.append(Vector4(stage.at(id).x, stage.at(id).y, 330.0, 1.0))
	stage.set_ground(ground)
	stage.set_spots(spots)
	stage.set_fires([])
	_stage.tower.set_shader_parameter(&"bars", float(q.get("bars", 5.0)))
	stage.set_hush(float(q.get("dark", 0.0)))
	_stage.tower.set_shader_parameter(&"glow", float(q.get("tower", 1.0)))
	stage.shoot()
	var lit: float = q.get("light", 0.0)
	light.visible = lit > 0.0
	var m := light.material as ShaderMaterial
	m.set_shader_parameter(&"at", stage.pixel(home, 14.0))
	m.set_shader_parameter(&"strength", lit)
	m.set_shader_parameter(&"reach", float(q.get("reach", 90.0)))
	m.set_shader_parameter(&"squash", sin(deg_to_rad(maxf(stage.camera.pitch_deg, 20.0))))
	marks.start = Vector2.INF
	marks.show_state(q)
	hud.visible = q.get("hud", false)
	hud.show_state(q)
	pencil.begin()
	_photos(q)
	var foot := stage.pixel(stage.at(CityViewMarks.THEIRS))
	var head := stage.pixel(stage.at(CityViewMarks.THEIRS), FirstnightStage.HIGH)
	for w: Array in q.get("pencil", []):  # [word, site it is written by, px from there, ours, type step]
		pencil.word(w[0], w[0], stage.pixel(stage.at(int(w[1]))) + (w[2] as Vector2), int(w[4]), GreasePencilMark.Ink.PLAN if w[3] else GreasePencilMark.Ink.THREAT, 1.0)
	if q.has("target"):
		pencil.circle("target", (foot + head) * 0.5, Vector2(44, (foot.y - head.y) * 0.5 + 26), GreasePencilMark.Ink.THREAT, 4, 1.0, true)
	if q.has("reach_all"):  # one line over all three that can be taken: it names none of them
		var ends: Array = q["reach_all"]
		pencil.stroke("over", [PencilShapes.chaikin(PackedVector2Array(ends))] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN, 1.0, 0.0, false, 5, true)
	pencil.end()
	_cards(q)
	news.show_state(q)
	print("AT home ", stage.pixel(home), " tower ", foot, " ", head, " sites ", [2, 3, 8].map(func(i: int) -> Vector2: return stage.pixel(stage.at(i))))


## The upgrades to choose from, or the one that is stuck on our house already.
func _cards(q: Dictionary) -> void:
	var book := RaidBoardBook.read(BOOK)
	var list: Array = q.get("cards", [])
	var wide := list.size() * RaidUpgradeSticker.BIG.x + (list.size() - 1) * CARD_GAP
	for i in list.size():
		var c := RaidUpgradeSticker.new(RaidBoardView.LOOK, book, list[i], 1, true)
		_over.add_child(c)
		c.size = RaidUpgradeSticker.BIG
		c.position = Vector2((size.x - wide) * 0.5 + i * (c.size.x + CARD_GAP), float(q.get("cards_at", 150.0)))
		c.rotation_degrees = [-1.6, 1.1, -0.7][i]
	if q.has("stuck"):
		var s := RaidUpgradeSticker.new(RaidBoardView.LOOK, book, q["stuck"], 1)
		_over.add_child(s)
		s.size = RaidUpgradeSticker.SMALL
		s.rotation_degrees = 5.0
		s.position = stage.pixel(stage.at(CityViewMarks.HOME)) + (q.get("stuck_at", Vector2(20, -44)) as Vector2)
