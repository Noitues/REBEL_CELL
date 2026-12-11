extends Node
## WS1 / WS2 capture: the workshop weapon cards for the parity sheet. Part A: the kit's golden cards (8 at rest) and the six frame cards (selected, rest,
## hover, poor) rendered one by one on a transparent 202x252 viewport, the kit's prices on them (the kit's compositor draws its own), the numbers from
## the game's content. Part B: the real WEAPONS screen at 1280x720 (HQ market, the shown offers at the campaign's prices, one credit short of the dearest).
## Run through tools/run_windowed.py, never a bare windowed godot (muted):
##   python tools/run_windowed.py --log <log> -- --resolution 1280x720 res://tools/fw_lab/ws1_cards_capture.tscn -- --out=D:/rc_tmp/ws2/cap

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 4
const SETTLE := 6
const SCREEN_SETTLE := 40
## [id, state] of the kit's golden cards, and of its frame_workshop.png slots 0..5.
## WS2: every golden of the NF38 kit (21, orbit and pod included) is read from assets/fw/kit/workshop/golden/.
const GOLDEN_DIR := "res://assets/fw/kit/workshop/golden"
const FRAME: Array = [["tesla", "selected"], ["shotgun", "rest"], ["laneg", "rest"], ["mine", "hover"], ["barricade", "rest"], ["pistol", "poor"]]
## Every kit id at rest, for the all-ids sheet.
var out_dir: String = "D:/rc_tmp/ws2/cap"
var _k: RaidContent = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _card(id: String, state: String) -> FwWeaponCard:
	_k = RaidContent.shared()
	var res: Resource = (_k.weapons.get(id.to_upper()) as Resource) if _k.weapons.has(id.to_upper()) else (_k.devices.get(id.to_upper()) as Resource)
	var kit: Dictionary = FwWeaponCardModel.entry(id)
	var price: int = int(kit["price"])
	var c := FwWeaponCard.new()
	c.setup(id, res, _k.cfg, String(kit["name"]), price, price if state == "poor" else 0, state == "selected", "")
	c.hovered = state == "hover"
	return c


func _shoot(c: FwWeaponCard, path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(202, 252)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(c)
	await _frames(SETTLE)
	vp.get_texture().get_image().save_png(path)
	vp.queue_free()


func _run() -> void:
	for f in DirAccess.get_files_at(GOLDEN_DIR):
		if f.begins_with("card_") and f.ends_with("_rest.png"):
			var gid: String = f.trim_prefix("card_").trim_suffix("_rest.png")
			await _shoot(_card(gid, "rest"), "%s/card_%s_rest.png" % [out_dir, gid])
	for id in ["tesla", "orbit", "pod", "mine", "pistol"]:
		await _shoot(_card(id, "poor"), "%s/poor_%s.png" % [out_dir, id])
	for i in FRAME.size():
		var f: Array = FRAME[i]
		await _shoot(_card(String(f[0]), String(f[1])), "%s/frame_%d_%s_%s.png" % [out_dir, i, f[0], f[1]])
	for id in FwWeaponCardModel.kit_ids():
		var st: String = "rest"
		await _shoot(_card(id, st), "%s/all_%s.png" % [out_dir, id])
	await _screen()
	print("ws1_cards_capture: done")
	get_tree().quit(0)


func _screen() -> void:
	var game: BGame = (load(SCENE) as PackedScene).instantiate() as BGame
	game.save_path = "user://ws1_capture.save"
	add_child(game)
	await _frames(5)
	game.new_campaign(SEED)
	for i in 3000:
		if game.gs != null:
			break
		await get_tree().process_frame
	var g: BCampaignSession = game.gs
	game.apply_intent("op:" + g.cr.op_classes[0])
	game.apply_intent("op:" + g.cr.op_classes[1])
	game.apply_intent("start")
	var of: Dictionary = g.armory.offers(BCampaignArmory.HQ)
	var top: int = 0
	for p in (of["wp"] as Array) + (of["dp"] as Array):
		top = maxi(top, int(p))
	g.c.credits = maxi(top - 1, 0)
	game.open_workshop(BWorkshopScreen.TAB_WEAPONS)
	await _frames(SCREEN_SETTLE)
	get_viewport().get_texture().get_image().save_png("%s/weapons_screen.png" % out_dir)
	print("ws1_cards_capture: weapons screen, credits ", g.c.credits)
