extends Node
## PTD1 capture pack (before / after of the reward and stash): the reward notebook (router with implants, elite), the all-taken CONTINUE, the stash box and a
## chip with post-it and tape tags. A real seeded campaign played through the flow driver, shown in BGame; each page
## is shot the first time its kind shows. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_ptd1_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 25
const MAX_STEPS := 6000

var out_dir: String = "user://b_ptd1_capture"
var campaign_seed: int = 7
var game: BGame = null
var shot_kinds: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_ptd1_capture: ", name)


func _street_move(gs: BCampaignSession) -> String:
	var want: bool = not shot_kinds.has(&"elite")
	for n in gs.c.street.next_nodes():
		if want and n.type == StreetNodeState.T_ELITE:
			return "go:%d" % n.id
	return Driver.next_move(gs)


func _run() -> void:
	game.gs = BCampaignSession.new_campaign(campaign_seed)
	game.refresh()
	await _frames(10)
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		if c.screen in [BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_EVENT]:
			await _frames(30)
			var v := game.view as BRewardScreen
			if v != null:
				var k: StringName = v.kind()
				if k != BRewardScreen.K_LOST and not shot_kinds.has(k) and (k != BRewardScreen.K_ROUTER or not c.offer.imps.is_empty() or step > 400):
					shot_kinds[k] = true
					var o: StreetOfferState = c.offer
					if k == BRewardScreen.K_TERMINAL:
						await _shot("stash")
						for id in ["implant", "upgrade", "heal"]:
							var btn: Button = v.items.get(id) as Button
							if btn != null:
								btn.mouse_entered.emit()
								await _shot("stash_hover_" + id)
								btn.mouse_exited.emit()
						v.select_move("upgrade:%d" % (gs.ss.upgrade_targets(gs.ss.runner())[0] as TakeoverCardState).id)  # PTU1: the stash UPGRADE sticker on the first un-upgraded sticker
						await _shot("stash_upgrade")
					else:
						await _shot("%s_open" % k)
						if not o.cards.is_empty():
							v.select_move("card:" + o.cards[0])
						if not o.imps.is_empty():
							v.select_move("imp:" + o.imps[0])
						if not o.uq.is_empty():
							v.select_move("uniq:skip")
						await _shot("%s_picked" % k)
		if shot_kinds.has(BRewardScreen.K_ROUTER) and shot_kinds.has(BRewardScreen.K_ELITE) and shot_kinds.has(BRewardScreen.K_TERMINAL):
			break
		var m: String = ""
		match c.screen:
			BCampaignState.SCREEN_NETRUN:
				m = _street_move(gs)
			_:
				m = Driver.next_move(gs)
		if m == "":
			print("b_ptd1_capture: no move on ", c.screen)
			break
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			print("b_ptd1_capture: refused ", m, " ", r)
			break
		game.refresh()
		await _frames(2)
	print("b_ptd1_capture: shot ", shot_kinds.keys())
	print("b_ptd1_capture: done")
	get_tree().quit()
