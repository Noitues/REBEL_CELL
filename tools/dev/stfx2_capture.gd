extends Node
## STFX2 capture (windowed only, via tools/run_windowed.py): a weapon card (rest / peel / lift), a hand card's play dissolve, a talent
## sticker in hand (lift, drop slam, dissolve). The StickerFx states are stepped by hand so the frames are exact.
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/stfx2_capture.tscn -- --out=D:/rc_tmp/stfx2/frames

var _out: String = "D:/rc_tmp/stfx2/frames"
var _bg: ColorRect = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _step(fx: StickerFx, ms: float) -> void:
	fx.set_process(false)
	fx.state.step(ms)
	fx.call("_refresh")


func _settle(fx: StickerFx) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	fx.set_process(false)


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	_bg = ColorRect.new()
	_bg.color = Color(0.59, 0.57, 0.54)
	_bg.size = Vector2(1280, 720)
	add_child(_bg)
	# 1. weapon card
	var k: RaidContent = RaidContent.shared()
	var res: Resource = k.weapons["TESLA"] as Resource
	var wc := FwWeaponCard.new()
	wc.position = Vector2(40, 40)
	_bg.add_child(wc)
	wc.setup("TESLA", res, k.cfg, "TESLA", 3, 0, false, "")
	await _settle(wc.fx)
	await _frame("weapon_00_rest")
	wc.fx.hover_enter(Vector2(wc.size.x * 0.8, 30))
	await _settle(wc.fx)
	_step(wc.fx, 200.0)
	await _frame("weapon_01_peel")
	wc.selected = true
	_step(wc.fx, 200.0)
	await _frame("weapon_02_selected_lift")
	# 2. hand card play dissolve
	var hc := FwHandCard.new()
	hc.position = Vector2(400, 120)
	_bg.add_child(hc)
	hc.setup(0, "RANGE", "RANGE", 1, "KIND_NOW", PackedStringArray(["RANGE"]), false, true, null)
	hc.fx.hover_enter(Vector2(40, 60))
	await _settle(hc.fx)
	_step(hc.fx, 200.0)
	await _frame("hand_00_hover")
	hc.fx.execute()
	_step(hc.fx, 85.0)
	await _frame("hand_01_slam_fall")
	_step(hc.fx, 75.0)
	await _frame("hand_02_impact")
	_step(hc.fx, 200.0)
	await _frame("hand_03_dissolve_a")
	_step(hc.fx, 180.0)
	await _frame("hand_04_dissolve_b")
	# 3. talent sticker in hand
	var tid: String = ""
	for id in TalentWheel2.cfg().w2_talents:
		if TalentWheelUi.has(String(id)) and not TalentWheelUi.is_major(String(id)):
			tid = String(id)
			break
	var host := Control.new()
	host.position = Vector2(700, 80)
	host.size = Vector2(500, 300)
	_bg.add_child(host)
	var sz: Vector2 = TalentWheelUiItem.item_size(tid) * 0.5
	var face := Rect2(Vector2(150, 100) - sz * 0.5, sz)
	var fx: StickerFx = StickerFx.attach(host)
	fx.hides_host = false
	var c: Vector2 = Vector2(150, 100)
	fx.set_painter(func(ci: CanvasItem, origin: Vector2) -> void: TalentWheelUiItem.draw(ci, tid, origin + c, 0.5, 0.0), face, 24.0)
	fx.set_lifted(true)
	await _settle(fx)
	_step(fx, 200.0)
	await _frame("talent_00_in_hand")
	fx.execute()
	_step(fx, 85.0)
	await _frame("talent_01_slam")
	_step(fx, 150.0)
	await _frame("talent_02_dissolve_a")
	_step(fx, 150.0)
	await _frame("talent_03_dissolve_b")
	print("STFX2_CAPTURE_DONE ", _out, " ", tid)
	get_tree().quit()
