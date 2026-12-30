extends Control
## Lab: the stills under the boards of group "firstnight" (docs/storyboards/transitions, A3, A6, B4), on the city view as built: from the
## title's pose down to REST. Nothing moves here; `make_firstnight_sheets.py` draws the boards over them.
##   bash tools/cloud/render.sh <f.avi> 6 res://tools/transition_lab/firstnight_stills.tscn -- --out=<dir> [--shots=a,b]

const BOOK := "res://tools/raid_board_lab/fixtures/book.json"
const CARD_GAP := 26.0
const SETTLE := 3

var look: CityViewLookData = load(CityViewLookData.CONFIG_PATH)
var stage := FirstnightStage.new(look)
var moves := CityMoves.new()
var marks := FirstnightMarks.new(stage, moves)
var hand := CityHand.new(marks, moves, CityViewChoice.new())
var line := CityHeatLine.new(look)
var light := ColorRect.new()
var pencil: PencilSet
var _over := Control.new()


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
	light.material = ShaderMaterial.new()
	(light.material as ShaderMaterial).shader = load("res://tools/transition_lab/firstnight_light.gdshader")
	for c: Control in [stage, light, marks, hand, line, _over]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var camp := CityLabCampaign.new()
	stage.open(CityLabCampaign.city, CityLabCampaign.MAP, camp.from, camp.to, size)
	stage.raise_tower(camp.sites[CityViewModel.THEIRS]["at"])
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
	var camp := CityLabCampaign.new()
	camp.ours.assign(q.get("ours", FirstnightShots.OURS))
	camp.crew.assign((q.get("crew", []) as Array).duplicate(true))
	camp.heat = q.get("heat", 0)
	camp.hq = CityLabCampaign.HQ_MOST
	camp.free.assign(q.get("free", FirstnightShots.FREE))
	var m := camp.model()
	stage.set_places(m)
	stage.smoke(not q.has("low"))
	stage.low(Vector2.ZERO, look.least_wide, size * 0.5, look.pitch_deg, 0.0)
	var pose := stage.rest(m)  # what is not lit yet is in the picture already
	stage.stand(pose)
	var home := stage.at(CityViewModel.HOME)
	if q.has("low"):  # between the title's pose (0) and rest (1)
		var k: float = q["low"]
		var end := stage.pixel(home)
		stage.low(home, FirstnightShots.TITLE_WIDE * pow(pose.z / FirstnightShots.TITLE_WIDE, k), FirstnightShots.TITLE_ON.lerp(end, k), lerpf(6.0, look.pitch_deg, k), lerpf(50.0, 0.0, k), lerpf(FirstnightShots.TITLE_TURN, 0.0, k))
		if q.has("pose"):  # [metres from our HQ, metres across, px, pitch, lens, degrees turned from the slant]
			var a: Array = q["pose"]
			stage.low(home + (a[0] as Vector2), a[1], a[2], a[3], a[4], a[5])
	elif q.has("wide"):
		stage.low(home, float(q["wide"]), q["to"], look.pitch_deg, 0.0)
	var lit := []
	var ground := {}
	for id: int in m.sites:
		var is_free: bool = q.has("free") and id in m.free
		ground[id] = Vector4(1.0 if id in (q["on"] as Array) else 0.0, 1.0 if is_free else 0.0, 0.0 if is_free or id in m.ours or id in m.near else 1.0, 0.0)
		if is_free:
			lit.append(Vector4(stage.at(id).x, stage.at(id).y, look.lamp_reach, look.lamp_rest))
			moves.put("lamp%d" % id, look.lamp_rest)
	if not q.has("free"):
		m.free = {}
	stage.set_ground(ground)
	stage.set_spots(lit)
	stage.set_fires([])
	stage.set_hush(float(q.get("dark", 0.0)))
	stage.tower.set_shader_parameter(&"bars", float(q.get("bars", 5.0)))
	stage.tower.set_shader_parameter(&"glow", float(q.get("tower", 1.0)))
	_light(q, home)
	marks.model = m
	marks.health = m.health
	marks.ours_drawn = not q.get("bare", false)
	marks.chevrons = q.get("chevrons", false)
	marks.came = q.get("came", false)
	marks.queue_redraw()
	hand.visible = q.get("hud", false)
	line.visible = hand.visible
	hand.deal(m)
	hand.settle()
	hand.arrange()
	line.heat = m.heat
	line.lines = m.lines
	line.add = q.get("add", 0)
	line.next = m.next_line()
	line.drawn = 1.0
	line.queue_redraw()
	_plan(q)
	_cards(q)


## The pink light of our house on the picture, until the shader of the city has one.
func _light(q: Dictionary, home: Vector2) -> void:
	light.visible = q.has("light")
	var mat := light.material as ShaderMaterial
	mat.set_shader_parameter(&"at", stage.pixel(home, 14.0))
	mat.set_shader_parameter(&"strength", float(q.get("light", 0.0)))
	mat.set_shader_parameter(&"reach", float(q.get("reach", 90.0)))
	mat.set_shader_parameter(&"squash", sin(deg_to_rad(maxf(stage.camera.pitch_deg, 20.0))))


func _plan(q: Dictionary) -> void:
	pencil.begin()
	var foot := stage.pixel(stage.at(CityViewModel.THEIRS))
	var head := stage.pixel(stage.at(CityViewModel.THEIRS), FirstnightStage.HIGH)
	for w: Array in q.get("pencil", []):  # [word, place it is written by, px from there, ours, type step]
		pencil.word(w[0], w[0], stage.pixel(stage.at(int(w[1]))) + (w[2] as Vector2), int(w[4]), GreasePencilMark.Ink.PLAN if w[3] else GreasePencilMark.Ink.THREAT, 1.0)
	if q.has("target"):
		pencil.circle("target", (foot + head) * 0.5, Vector2(38, (foot.y - head.y) * 0.5 + 24), GreasePencilMark.Ink.THREAT, 4, 1.0, true)
	var c := stage.pixel(stage.at(CityViewModel.HOME))
	for id: int in q.get("from_home", []):  # one line to each that can be taken: it favours none of them
		var to := stage.pixel(stage.at(id))
		var way := c.direction_to(to)
		var side := way.orthogonal() * 9.0
		var a := c + way * 44.0
		var b := to - way * (104.0 if way.x < -0.9 else 36.0)  # to the left the name is in the way
		pencil.stroke("to%d" % id, [PencilShapes.chaikin(PackedVector2Array([a, (a + b) * 0.5 + side, b])), PackedVector2Array([b - way.rotated(0.6) * 15.0, b, b - way.rotated(-0.6) * 15.0])] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN, 1.0, 0.0, false, 5, true)
	pencil.end()
	print("AT home ", c, " tower ", foot, " ", head)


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
		s.position = stage.pixel(stage.at(CityViewModel.HOME)) + (q["stuck_at"] as Vector2)
