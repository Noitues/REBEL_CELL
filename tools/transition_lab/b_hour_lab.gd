extends Control
## The joined game played by a hand from outside, for a film of what a new player does: the game stands still until the next line comes in, so whoever plays can
## look at a still first. Everything goes in as the mouse and the keys; nothing is decided here but the turns of `turn` and `fight`.
##   HAND=<file with the lines> SHOTS=<folder> bash tools/cloud/render.sh <out.avi> 10 res://tools/transition_lab/b_hour_lab.tscn
## KEEP=1 leaves the campaign of the last play to CONTINUE.
## Lines: `w SECONDS`, `m X Y` (go there), `c X Y` (press there), `d X Y X2 Y2` (carry), `k KEY`, `p CARD WEDGE` (a card of the hand on a wedge, both seen on the
## screen), `send`, `turn`, `fight` (turns to the end, by the greedy player), `win` (dev: the fight is won), `heat N` (dev: that much more Heat), `own ID ...` (dev: these sites are ours, the first of the crew stands at the last), `u` (names what lies under the pointer), `s NAME` (a still), `q`.

const Greedy := preload("res://tests/integration/test_fwb9_street_run.gd")
const DIR := "user://hour_lab"
const REACH := 0.4
const REST := 0.25
const POLL_MS := 100
const TURNS := 20
const LONGEST := 60.0

var game := BGame.new()
var _layer := CanvasLayer.new()
var _pointer := Control.new()
var _at := Vector2(640, 420)
var _down := false
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS  # the hand plays in PAUSE and CREW too
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(at) if OS.get_environment("KEEP") == "" else PackedStringArray():
		DirAccess.remove_absolute(at.path_join(f))
	if OS.get_environment("KEEP") != "":
		BJumpDriver.enable()  # its save may hold `win` and `heat`
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	game._offered = 2
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.layer = 128
	add_child(_layer)
	_layer.add_child(_pointer)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_pointer.position = _at
	await _listen()
	get_tree().quit()


func _process(dt: float) -> void:
	_t += dt


## Reads the lines as they come; between them no frame passes.
func _listen() -> void:
	var path := OS.get_environment("HAND")
	var done := 0
	while true:
		var lines := FileAccess.get_file_as_string(path).split("\n", false) if FileAccess.file_exists(path) else PackedStringArray()
		if done >= lines.size():
			OS.delay_msec(POLL_MS)
			continue
		var a := lines[done].strip_edges().split(" ", false)
		done += 1
		if a.is_empty():
			continue
		if a[0] == "q":
			return
		await _do(a)
		print("%d %.1f [%s] %s" % [done, _t, " ".join(a), _where()])


func _where() -> String:
	var c: BCampaignState = game.gs.c if game.gs != null else null
	var v: Script = game.view.get_script() if game.view != null else null
	var st: StreetState = c.street if c != null else null
	return "hp=%s was=%s view=%s screen=%s heat=%s over=%s" % [st.hp if st != null else "-", st.hp_at if st != null else "-", v.resource_path.get_file() if v != null else "-", c.screen if c != null else "-", c.heat if c != null else "-",
			game.overlay != null]


func _do(a: PackedStringArray) -> void:
	match a[0]:
		"w":
			await _wait(a[1].to_float())
		"m":
			await _go(Vector2(a[1].to_float(), a[2].to_float()))
		"c":
			await _go(Vector2(a[1].to_float(), a[2].to_float()))
			await _click()
		"d":
			await _go(Vector2(a[1].to_float(), a[2].to_float()))
			_button(true)
			await _go(Vector2(a[3].to_float(), a[4].to_float()))
			_button(false)
			await _wait(REST)
		"k":
			for down: bool in [true, false]:
				var k := InputEventKey.new()
				k.keycode = OS.find_keycode_from_string(a[1])
				k.physical_keycode = k.keycode
				k.pressed = down
				Input.parse_input_event(k)
				await get_tree().process_frame
		"p":
			await _play(a[1].to_int(), a[2].to_int())
		"own":
			for id in a.slice(1):
				game.gs.claim_site(game.gs.c.site(id), StreetState.new())
			game.gs.c.stn_at[game.gs.c.crew[0].id] = a[-1]
			for s: Dictionary in game.gs.c.sites:
				if int(s["tier"]) == 3:
					print("TIER 3: ", s["id"], " hack=", s["hack"], " heat=", s["heatObj"])
			game.refresh()
			await _wait(REST)
		"u":
			await get_tree().process_frame
			var over := get_viewport().gui_get_hovered_control()
			print("UNDER THE POINTER: ", "nothing" if over == null else "%s %s" % [over.get_path(), over.get_global_rect()])
		"send":
			await _send()
		"turn":
			await _turn()
		"win":
			BJumpDriver.enable()
			game.apply_intent("dev:win")
			await _wait(REST)
		"heat":
			BJumpDriver.enable()
			game.apply_intent("dev:heat:" + a[1])
			await _wait(REST)
		"fight":
			for i in TURNS:
				if game.gs.ss.fw == null or game.gs.ss.fw.is_over():
					break
				await _turn()
		"s":
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(OS.get_environment("SHOTS"))
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS").path_join("%s.png" % a[1]))


func _screen() -> FwFightScreen:
	return game.view as FwFightScreen


## Hand card `h` on wheel position `pos` (0 on top, clockwise; below 0: a card that needs none).
func _play(h: int, pos: int) -> void:
	var v := _screen().view
	await _go(_window(v.hand_cards()[h].get_global_rect().get_center()))
	await _click()
	if pos >= 0:
		var o := v.overlay
		await _go(_window(o.get_global_transform() * (o.centre + Vector2.UP.rotated(TAU * pos / 12.0) * lerpf(o.r0, o.r1, 0.6))))
		await _click()


func _send() -> void:
	var v := _screen().view
	await _go(_window(v.send_button.get_global_rect().get_center()))
	await _click()
	var from := _t
	while is_instance_valid(v) and v.is_playing() and _t < from + LONGEST:
		await get_tree().process_frame
	await _wait(REST)


func _turn() -> void:
	var fw := game.gs.ss.fw
	while not fw.is_over():
		var m := Greedy.greedy_move(fw)
		if m == FwStreetAdapter.MOVE_SEND:
			break
		var play := m.trim_prefix(FwStreetAdapter.MOVE_PLAY).split(FwStreetAdapter.SLOT_SEP)
		var pos := -1
		for p in 12:
			if play[1].to_int() >= 0 and _screen().controller.slot_at_pos(p) == play[1].to_int():
				pos = p
		var held := fw.state.hand.size()
		await _play(play[0].to_int(), pos)
		if fw.state.hand.size() == held:
			print("PRESS WITHOUT EFFECT: ", m)
			break
	await _send()


func _wait(seconds: float) -> void:
	var until := _t + seconds
	while _t < until:
		await get_tree().process_frame


## A place on the screen of the game in the px of the window, in which the mouse moves.
func _window(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


func _go(to: Vector2) -> void:
	var from := _at
	var start := _t
	while _at != to:
		await get_tree().process_frame
		var next := to if _t >= start + REACH else from.lerp(to, smoothstep(0.0, 1.0, (_t - start) / REACH))
		var m := InputEventMouseMotion.new()
		m.position = next
		m.global_position = next
		m.relative = next - _at
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if _down else 0
		_at = next
		_pointer.position = next
		Input.warp_mouse(next)
		Input.parse_input_event(m)
	await _wait(REST)


func _click() -> void:
	_button(true)
	await get_tree().process_frame
	_button(false)
	await _wait(REST)


func _button(down: bool) -> void:
	_down = down
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	b.pressed = down
	b.position = _at
	b.global_position = _at
	Input.parse_input_event(b)


func _draw_pointer() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(0, 22), Vector2(5, 17), Vector2(9, 25), Vector2(13, 23), Vector2(9, 15), Vector2(16, 15)])
	_pointer.draw_colored_polygon(pts, Palette.TEXT_HI)
	pts.append(pts[0])
	_pointer.draw_polyline(pts, Palette.VINYL_EXTRUDE, 2.0, true)
