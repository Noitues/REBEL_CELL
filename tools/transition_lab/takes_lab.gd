extends Control
## Films the doors' edges as takes: one city, one camera, nothing shut (ruling 4 of 2026-12-30).
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/takes_lab.tscn -- --stills=/dir

const M := 0.1
const LENS := 50.0

var city := TakeCity.new(preload("res://content/config/city_view_look.tres"))


## A pose that looks from `eye` at `at` (metres, y up).
static func seen(eye: Vector3, at: Vector3, lens := LENS) -> CityPose:
	var d := at - eye
	return CityPose.new(at * M, rad_to_deg(atan2(-d.z, d.x)), rad_to_deg(asin(-d.y / d.length())), 2.0 * d.length() * tan(deg_to_rad(lens) * 0.5) * M, lens)


## `seen`, turned so that `at` stands at `on` of the screen (0 to 1).
static func framed(eye: Vector3, at: Vector3, on: Vector2, lens := LENS) -> CityPose:
	var p := seen(eye, at, lens)
	var k := tan(deg_to_rad(lens) * 0.5)
	var yaw := deg_to_rad(p.yaw + rad_to_deg(atan((on.x - 0.5) * 2.0 * k)))
	var pitch := deg_to_rad(p.pitch + rad_to_deg(atan((0.5 - on.y) * 2.0 * k * 9.0 / 16.0)))
	var way := Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch))
	return seen(eye, eye + way * (at - eye).length(), lens)


const CORE := Vector3(-3141, 420, -950)
const PRESS := 0.8

## Our house under the Core: x 943, y 605; the Core whole, clear of the sign.
var title := framed(Vector3(1050, 190, -109), CORE, Vector2(0.66, 0.29))
var over := framed(Vector3(-100, 270, -420), CORE, Vector2(0.66, 0.42))
var core := framed(Vector3(-1000, 330, -500), CORE, Vector2(0.73, 0.49))
var rest := CityPose.new(Vector3(-1131, 0, -1399) * M, 135, 40, 7600 * M)
var _words := {}
var _sign := NeonSign.new()
var _glass := PanelContainer.new()
var _rows: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(city)
	city.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await get_tree().process_frame
	city.enter(size)
	_menu()
	_page()
	city.show_pose(title)
	var take := "a2"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--take="):
			take = a.trim_prefix("--take=")
		elif a.begins_with("--stills="):
			await _stills(a.trim_prefix("--stills="))
			return
	await _wait(PRESS)
	await call("_" + take)
	print("TAKES DONE")
	get_tree().quit()


func _stills(dir: String) -> void:
	for k: String in ["title", "over", "core", "rest"]:
		city.show_pose(get(k))
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join(k + ".jpg"), 0.9)
	# the Core alone: its powers go out from the top down, and one comes back
	for c: CanvasItem in get_children():
		c.visible = c == city
	city.show_pose(framed(Vector3(-1150, 420, -650), CORE, Vector2(0.5, 0.52)))
	var steps: Array[Array] = [[1.0, 1.0, 1.0, 1.0, 1.0], [1.0, 1.0, 1.0, 1.0, 0.0], [1.0, 0.0, 1.0, 0.5, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]
	for i in steps.size():
		city.helix.set_levels(Array(steps[i], TYPE_FLOAT, &"", null))
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("powers_%d.jpg" % i), 0.9)
	print("TAKES DONE")
	get_tree().quit()


## OVERTHROW: over our roofs to the one we are going to overthrow, then Esc, the same way back.
func _a2() -> void:
	_leave_menu("OVERTHROW")
	_fly(_words["OVERTHROW"], Vector2(40, 30), 0.75, 0.4)
	var path := CameraPath.new(title).to(over, 1.1, &"fall").to(core, CameraPath.land_seconds(title, over, 1.1, over, core), &"land")
	print("A2 flight s: ", path.seconds())
	var run := CameraRun.start(self, path, city.show_pose)
	await _wait(path.seconds() - 0.9)
	_open(true)
	if run.running():
		await run.ended
	await _wait(1.6)
	_open(false)
	_fly(_words["OVERTHROW"], _words["OVERTHROW"].get_meta("home"), 1.0, 0.4)
	await CameraRun.start(self, CameraPath.new(core).to(title, 1.4), city.show_pose).ended
	_back_menu()
	await _wait(0.8)


## BREACH: up off our roofs and over the city to the slant, no word in between.
func _a4() -> void:
	_leave_menu("")
	var path := CameraPath.new(title).to(rest, 2.0)
	await CameraRun.start(self, path, city.show_pose).ended
	await _wait(1.0)
	await CameraRun.start(self, CameraPath.new(rest).to(title, 1.6), city.show_pose).ended
	_back_menu()
	await _wait(0.8)


func _menu() -> void:
	add_child(_sign)
	_sign.position = Vector2(56, 34)
	var y := 250.0
	for w: Array in [["BREACH", VerbSticker.Fill.PINK, -5.0], ["SIMULATE", VerbSticker.Fill.GLITCH, 3.0], ["OVERTHROW", VerbSticker.Fill.BLUE, -3.0]]:
		var s := VerbSticker.new(w[0], w[1], 48, w[2], (w[0] as String).to_lower())
		add_child(s)
		s.position = Vector2(70, y)
		s.set_meta("home", s.position)
		_words[w[0]] = s
		y += 92.0


func _leave_menu(keep: String) -> void:
	_sign.create_tween().tween_property(_sign, "modulate:a", 0.0, 0.15)
	for w: String in _words:
		if w != keep:
			_fly(_words[w], (_words[w].get_meta("home") as Vector2) - Vector2(620, 0), 1.0, 0.25)


func _back_menu() -> void:
	_sign.create_tween().tween_property(_sign, "modulate:a", 1.0, 0.1)
	for w: String in _words:
		_fly(_words[w], _words[w].get_meta("home"), 1.0, 0.25)


func _fly(c: Control, to: Vector2, big: float, seconds: float) -> void:
	c.pivot_offset = Vector2.ZERO
	var t := c.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position", to, seconds)
	t.tween_property(c, "scale", Vector2.ONE * big, seconds)


## The page of choices, a stand-in: its rows type open while the camera lands.
func _page() -> void:
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(Palette.INK, 0.72)
	glass.border_color = PaletteSkins.chrome(Palette.NET_CYAN)
	glass.set_border_width_all(1)
	glass.set_content_margin_all(20)
	_glass.add_theme_stylebox_override(&"panel", glass)
	_glass.position = Vector2(48, 150)
	_glass.custom_minimum_size = Vector2(560, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	_glass.add_child(box)
	for l: Array in [["> TARGET", 15], ["SOLACE BIOSYSTEMS", 34], ["THE GENOME CORE", 17], ["> HOME", 15], ["SAFEHOUSE", 26], ["> CREW", 15], ["GUNNER   SAPPER   HACKER", 22]]:
		var t := Label.new()
		t.text = l[0]
		t.add_theme_font_override(&"font", Palette.mono() if int(l[1]) < 20 else Palette.display())
		t.add_theme_font_size_override(&"font_size", l[1])
		t.add_theme_color_override(&"font_color", PaletteSkins.chrome(Palette.NET_CYAN) if int(l[1]) < 20 else Palette.TEXT_HI)
		box.add_child(t)
		_rows.append(t)
	var start := VerbSticker.new("START", VerbSticker.Fill.PINK, 40, -3.0, "start")
	add_child(_glass)
	add_child(start)
	start.position = Vector2(440, 440)
	_rows.append(start)
	_glass.visible = false
	start.visible = false


func _open(on: bool) -> void:
	_glass.visible = on
	_rows[-1].visible = on
	for i in _rows.size():
		var r := _rows[i]
		r.modulate.a = 0.0
		if on:
			r.create_tween().tween_property(r, "modulate:a", 1.0, 0.08).set_delay(0.09 * i)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
