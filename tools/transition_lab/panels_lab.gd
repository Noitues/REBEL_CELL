extends "res://tools/visual_qa/review_pack.gd"
## Lab for the panels always within reach, over the game's real screens (reached the review pack's way).
## Stills: every panel over each screen, landed:
##   -- --out=<dir> --screens=hq,route,combat_start [--panels=none,pause,hq,crew] [--fixture]
## Films, one per edge of docs/storyboards/transitions: PA opens, PB turns over, PC closes (prints where the film may be cut):
##   bash tools/cloud/render.sh out.avi 30 res://tools/transition_lab/panels_lab.tscn -- --out=<dir> --screens=combat_start --edge=PA
## --mode=raid tells the pages they are in that mode, whatever the screen is.
## --waits=talent|upgrade|root: with --fixture, a choice waits there (it may be made in the city only).
## --hand: with --waits=root, the second offer hangs at the pointer, over the last wedge but one.
## --lens=N puts the pointer on the Nth thing of the page.
## --fixture feeds the browser rules' facts (tools/transition_lab/panels_fixture.gd) in place of today's.

const PANELS := "none,pause,hq,crew"
const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
## So long each film rests before and after what it shows (seconds).
const REST := 0.7

var _panels: PackedStringArray
var _edge := ""
var _fixture := false
var _mode := &""
var _lens := -1
var _hand := false


func _ready() -> void:
	_panels = PANELS.split(",")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--panels="):
			_panels = a.trim_prefix("--panels=").split(",")
		elif a.begins_with("--edge="):
			_edge = a.trim_prefix("--edge=")
		elif a.begins_with("--mode="):
			_mode = StringName(a.trim_prefix("--mode="))
		elif a.begins_with("--waits="):
			FIXTURE.waits = StringName(a.trim_prefix("--waits="))
		elif a == "--hand":
			_hand = true
		elif a.begins_with("--lens="):
			_lens = int(a.trim_prefix("--lens="))
		elif a == "--fixture":
			_fixture = true
	super()


func _capture(screen: String, method: String, _what: String) -> void:
	await _reset()
	_warnings.clear()
	_done = false
	_gen += 1
	var since := Time.get_ticks_msec()
	Callable(self, &"_run_screen").call(method)
	while not _done and (Time.get_ticks_msec() - since) / 1000.0 < screen_timeout:
		await get_tree().process_frame
	var layers := get_tree().get_nodes_in_group(PanelLayer.GROUP)
	if layers.is_empty():
		print("panels_lab: %s has no panels" % screen)
		return
	var panels := layers[0] as PanelLayer
	if _fixture:
		panels.facts_of = FIXTURE.read
	if _mode != &"":
		panels.mode_of = func() -> StringName: return _mode
	process_mode = PROCESS_MODE_ALWAYS
	if _edge != "":
		await _film(panels)
	else:
		for p in _panels:
			await _still(panels, screen, p)
	panels.close_now()
	process_mode = PROCESS_MODE_INHERIT


func _still(panels: PanelLayer, screen: String, what: String) -> void:
	panels.close_now()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	# crew.1 is the second leaf of CREW
	var leaf := int(what.get_slice(".", 1)) if what.contains(".") else 0
	if what != "none":
		panels.open(StringName(what.get_slice(".", 0)), {&"talent": &"flint", &"": null}.get(FIXTURE.waits, FIXTURE.waits))
		if leaf > 0:
			panels.page().turn_to(leaf)
		panels.finish()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	MotionSkip.complete_all(panels, null)
	if _hand and panels.page() is HqPage:
		var hq := panels.page() as HqPage
		(hq.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PanelOffer)[1] as PanelOffer).taken.emit()
		hq.hand.at = hq.wheel.global_position + hq.wheel.sticker_at(3) + Vector2(70, 40)
	if _lens >= 0 and panels.page() is PanelSheet:
		var at := panels.page().find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.get_script() == null and not c.mouse_entered.get_connections().is_empty())
		if _lens < at.size():
			at[_lens].mouse_entered.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [what.replace(".", ""), screen]))


func _film(panels: PanelLayer) -> void:
	Settings.reduce_motion = false
	await _until(_cities_ready, "the city")
	await _rest()
	await _rest()  # it has faded in
	match _edge:
		"PB":
			panels.open(&"hq")
			panels.finish()
		"PC":
			panels.open(&"crew")
			panels.finish()
	await _rest()
	print("CUT FROM frame %d" % Engine.get_process_frames())
	await _rest()
	match _edge:
		"PA":
			panels.open(&"crew")
		"PB":
			for id: StringName in [&"crew", &"hq", &"pause"]:
				panels.open(id)
				await _rest()
		"PC":
			panels.close()
	print("EDGE %s at frame %d" % [_edge, Engine.get_process_frames()])
	await _rest()
	await _rest()
	print("CUT TO frame %d" % Engine.get_process_frames())


func _rest() -> void:
	await get_tree().create_timer(REST).timeout
