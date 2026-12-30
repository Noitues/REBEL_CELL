extends Control
## Films the doors' edges as takes: one city, one camera, nothing shut (ruling 4 of 2026-12-30).
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/takes_lab.tscn -- --stills=/dir

const PRESS := 0.8

var city := TitleCity.new()
var campaign := CityLabCampaign.new()
var _words := {}
var _sign := NeonSign.new()
var _glass := PanelContainer.new()
var _rows: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await get_tree().process_frame
	city.open(self, campaign.model())
	for i in 3:  # the city stands before the title is shown
		await RenderingServer.frame_post_draw
	_menu()
	_page()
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
		city.show_from(city.get(k))
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join(k + ".jpg"), 0.9)
	# the Core alone: its powers go out from the top down, and one comes back
	for c: CanvasItem in get_children():
		c.visible = false
	city.show_from(city.framed(Vector3(-1500, 380, -690), Vector2(0.5, 0.52)))
	var steps: Array[Array] = [[1.0, 1.0, 1.0, 1.0, 1.0], [1.0, 1.0, 1.0, 1.0, 0.0], [1.0, 0.0, 1.0, 0.5, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]
	for i in steps.size():
		city.world.core.set_levels(Array(steps[i], TYPE_FLOAT, &"", null))
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("powers_%d.jpg" % i), 0.9)
	print("TAKES DONE")
	get_tree().quit()


## OVERTHROW: over our roofs to the one we are going to overthrow, then Esc, the same way back.
func _a2() -> void:
	_leave_menu("OVERTHROW")
	_fly(_words["OVERTHROW"], Vector2(40, 30), 0.75, 0.4)
	var path := city.to_core()
	print("A2 flight s: ", path.seconds())
	var run := CameraRun.start(self, path, city.show_from)
	await _wait(path.seconds() - 0.9)
	_open(true)
	if run.running():
		await run.ended
	await _wait(1.6)
	_open(false)
	_fly(_words["OVERTHROW"], _words["OVERTHROW"].get_meta("home"), 1.0, 0.4)
	await CameraRun.start(self, city.to_title(), city.show_from).ended
	_back_menu()
	await _wait(0.8)


## BREACH: up off our roofs and over the city to the slant, no word in between.
func _a4() -> void:
	_leave_menu("")
	await CameraRun.start(self, city.to_rest(), city.show_from).ended
	# the city view goes on from the very same stand and the same light
	var view := CityView.new(city.world)
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.open(city.look.city, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	var name_of := Label.new()  # the campaign's own name
	name_of.text = "SOLACE BIOSYSTEMS"
	name_of.add_theme_font_override(&"font", Palette.display())
	name_of.add_theme_font_size_override(&"font_size", 28)
	name_of.add_theme_color_override(&"font_color", Palette.TEXT_HI)
	name_of.position = Vector2(40, 52)
	name_of.visible_ratio = 0.0
	add_child(name_of)
	name_of.create_tween().tween_property(name_of, "visible_ratio", 1.0, 0.35)
	await _wait(1.8)
	name_of.queue_free()
	view.queue_free()
	city.world.set_spots([])
	await CameraRun.start(self, city.to_title(), city.show_from).ended
	_back_menu()
	await _wait(0.8)


## QUIT TO MAIN MENU: A4 backwards. SAVED is written at our house and stays with it all the way down to our roof.
func _p2() -> void:
	SaveService.save_dir = "user://saves/takes_lab"
	RunManager.scene_switching_enabled = false
	Fx.hold_saved(true)  # SAVED is said at our house, not in the corner
	RunManager.new_campaign(7)
	_sign.modulate.a = 0.0
	for w: String in _words:
		_words[w].modulate.a = 0.0
	city.show_from(city.rest)
	var view := CityView.new(city.world)
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.open(city.look.city, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	process_mode = PROCESS_MODE_ALWAYS
	var panels := PanelLayer.mount(self, func() -> StringName: return &"city")
	await _wait(0.8)
	panels.open(&"pause")
	await _wait(1.2)
	panels.close_now()
	panels.visible = false  # its tabs go with the screen they belong to
	var gone := view.create_tween()
	gone.tween_property(view, "modulate:a", 0.0, 0.12)
	gone.tween_callback(view.queue_free)
	city.world.set_spots([])
	var saved := Label.new()
	saved.text = "> SAVED"
	saved.add_theme_font_override(&"font", Palette.mono())
	saved.add_theme_font_size_override(&"font_size", EdgeLayer.LOOK.said_px)
	saved.add_theme_color_override(&"font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	saved.add_theme_color_override(&"font_outline_color", Palette.INK)
	saved.add_theme_constant_override(&"outline_size", 10)
	saved.visible_ratio = 0.0
	add_child(saved)
	saved.position = _our_house() + Vector2(24, -14)
	saved.create_tween().tween_property(saved, "visible_ratio", 1.0, 0.2)
	await CameraRun.start(self, city.to_title(), func(pose: WorldPose) -> void:
		city.show_from(pose)
		saved.position = (_our_house() + Vector2(24, -14)).clamp(Vector2.ZERO, size - saved.size - Vector2(24, 24))).ended
	saved.create_tween().tween_property(saved, "modulate:a", 0.0, 0.2).set_delay(0.5)
	_sign.create_tween().tween_property(_sign, "modulate:a", 1.0, 0.1)
	for w: String in _words:  # BREACH first: that is where the campaign waits
		_slap(_words[w])
		await _wait(0.16 if w == "BREACH" else 0.05)
	await _wait(1.0)
	SaveService._remove_tree("user://saves/takes_lab")


## BREACH with a run open: over our roofs and down into the street where they stand. Their photo is what one looks at all the way.
func _a5() -> void:
	var site := campaign.model().free.keys().filter(func(id: int) -> bool: return campaign.sites[id]["kind"] != "HARBOR")[0] as int
	for one in OS.get_cmdline_user_args():
		if one.begins_with("--site="):
			site = int(one.trim_prefix("--site="))
	var w := city.world
	w.prepare_street(site, 7)
	while not w.has_street(site):  # while the title is read
		await get_tree().process_frame
	var photo := CityHandPhoto.new(campaign.crew[2], load(CityViewLookData.CONFIG_PATH) as CityViewLookData)
	photo.lit = true
	add_child(photo)
	var from := Vector2(420, 282)
	photo.stand(from, 0.55, 4.0)
	await _wait(1.0)
	_leave_menu("BREACH")
	StickerUsed.play(self, _words["BREACH"])
	var goal := w.street_pose(w.numbers.first_stand)
	var at := w.at(site) * w.look.metre
	var high := WorldPose.new(Vector3(at.x, 0.0, at.y), goal.yaw, 34.0, 700.0 * w.look.metre, city.look.lens)
	var path := CameraPath.new(w.shown()).to(high, 1.2, &"fall").to(goal, 1.4, &"land")
	print("A5 flight s: ", path.seconds())
	var t := photo.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(func(k: float) -> void: photo.stand(from.lerp(size * 0.5, k), lerpf(0.55, 1.25, k), lerpf(4.0, -2.0, k)), 0.0, 1.0, 0.45)
	t.tween_interval(path.seconds() - 1.05)
	t.set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(k: float) -> void: photo.stand((size * 0.5).lerp(Vector2(110, 590), k), lerpf(1.25, 1.0, k), lerpf(-2.0, -3.0, k)), 0.0, 1.0, 0.5)
	await CameraRun.start(self, path, city.show_from).ended
	await _wait(1.5)


func _our_house() -> Vector2:
	return city.world.pixel(city.world.at(CityViewModel.HOME))


func _slap(s: VerbSticker) -> void:
	s.position = s.get_meta("home")
	s.pivot_offset = s.size * 0.5
	s.scale = Vector2.ONE * 1.35
	var t := s.create_tween().set_parallel()
	t.tween_property(s, "modulate:a", 1.0, 0.04)
	t.tween_property(s, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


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
