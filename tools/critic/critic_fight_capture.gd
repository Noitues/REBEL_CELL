extends Node
## Critic loop (art, 2026-11-17), UI lane: the takeover fight and the won reward page in the real game flow. A seeded
## Campaign B (default seed 7, its own city) is played through BGame by tests/helpers/b_flow_driver.gd up to the first
## netrun fight; the street's moves land (T2, the board's bits) before each shot. Shots (one PNG each):
##   fight_rest            the board at rest (nothing held, no hover)
##   fight_forecast_hover  the wedge the END TURN forecast names most often, hovered (numbered arrows + HUD steps)
##   fight_held_picks      the aimed program whose aim has the most picks held, its best wedge hovered (WORM picks)
##   fight_cannot_stick    the same program over a wedge it cannot target, clicked (circle-and-slash + refusal line)
##   fight_resolve_mid     the COMMIT replay of the first turn with at least MIN_REPLAY steps, held at its middle step
##   fight_page_flip       r5: the first new hand's page flip, held at FLIP_AT (when motion is live; else no shot)
##   fight_win             the won board (win ring, OURS NOW) once the last replay is over
##   reward_page           the won reward page, a card (and an implant when offered) selected as a press does
##   reward_bits_early / reward_bits_mid / reward_bits_late
##                         CONTINUE pressed: the page going back into the room, the rewards as bits to the purse and the
##                         deck, the room fx clock held (BRoomFx.hold) and sought to BITS_AT of its length
##   shop_c2               r5: the MAINFRAME stall (C2) staged on the same street after the reward: a shop offer rolled
##                         as a shop node rolls it (this visit's free move on), the payload with the most copies selected
##                         (pegboard, sticker roll and action strip all showing)
## Every clock the shots depend on is held or sought, so a recapture shoots the same states. Windowed only, at 1920 x 1080
## through the critic_hires wrapper:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/critic/critic_hires.tscn -- \
##       --tool=res://tools/critic/critic_fight_capture.tscn --out=<dir> [--seed=7]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 20
const MAX_STEPS := 4000
const CITY_WAIT_CAP := 1800
const MOTION_WAIT_CAP := 900
const REPLAY_WAIT_CAP := 1200
## A turn's COMMIT replay is shot mid-step when its trace has at least this many steps (else the longest one seen).
const MIN_REPLAY := 6
## The page flip's shot: the share of its turn it is held at (A4's mid-flip frame).
const FLIP_AT := 0.45
## Frames for retired pencil to wipe off (and the step playing now to write on) before the held replay is shot.
const PENCIL_SETTLE := 60
## Shares of the page-close fx length the bits are shot at.
const BITS_AT: Array[float] = [0.25, 0.5, 0.75]
const BITS_NAMES: Array[String] = ["reward_bits_early", "reward_bits_mid", "reward_bits_late"]

var out_dir: String = "user://critic_fight_capture"
var campaign_seed: int = 7
var game: BGame = null
var shots: Dictionary = {}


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


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	shots[name] = true
	print("critic_fight_capture: ", name)


## Waits (capped) until the shown street's city is drawn and its zoom has landed (as b_sc3_capture).
func _settle_street() -> void:
	# the jack-in holds the map until its switch shows the street: wait it out (capped) before anything else
	for i in CITY_WAIT_CAP:
		if not game.jacking and (game.jack == null or not game.jack.playing()):
			break
		await get_tree().process_frame
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		if v == null or not v.has_method("city_built"):
			break
		if bool(v.call("city_built")) and v.get("_city") != null and (v.get("_city") as CityView3D).model != null:
			break
		await get_tree().process_frame
	var v2: Control = game.view
	var z: Variant = v2.get("zoom") if v2 != null and v2.has_method("can_dock") else null
	if z is CityZoomToRun and is_instance_valid(z) and (z as CityZoomToRun).playing:
		(z as CityZoomToRun).complete_motion()
	await _wait_motion()


## Waits (capped) until no street move and no room fx plays and a reward page is fully in.
func _wait_motion() -> void:
	for i in MOTION_WAIT_CAP:
		var host: Control = game.street_bg if game.street_bg != null else game.view
		var mo: Variant = host.get("motion") if host != null and host.has_method("can_dock") else null
		var page_in: bool = game.view == null or not (game.view is BRewardScreen) or (game.view.visible and game.view.modulate.a >= 1.0
			and game.view.scale.is_equal_approx(Vector2.ONE))
		var fx_on: bool = game.fx != null and game.fx.playing()
		var board_in: bool = game.view == null or game.view.modulate.a >= 1.0
		if (not (mo is BStreetMotion) or not (mo as BStreetMotion).playing()) and page_in and not fx_on and board_in:
			break
		await get_tree().process_frame
	await _frames(10)


func _fv() -> Control:
	return game.view


func _wait_replay_over() -> void:
	for i in REPLAY_WAIT_CAP:
		var v: Control = _fv()
		if v == null or not is_instance_valid(v) or v.get("replay") == null:
			return
		await get_tree().process_frame


func _run() -> void:
	game.new_campaign(campaign_seed)
	var in_fight: bool = false
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		if c.screen == BCampaignState.SCREEN_FIGHT and c.fight.outcome == "" and not in_fight:
			in_fight = true
			await _wait_motion()
			await _fight_shots()
			await _fight_to_win()
			await _reward_shots()
			await _shop_shot()
			break
		var m: String = ""
		if c.screen == BCampaignState.SCREEN_NETRUN:
			await _settle_street()
			m = Driver.next_move(gs)
		else:
			m = Driver.next_move(gs)
		if m == "":
			print("critic_fight_capture: no move on ", c.screen)
			break
		var r: Dictionary = game.apply_intent(m)
		if not bool(r["ok"]):
			print("critic_fight_capture: refused ", m, " ", r)
			break
		await _wait_motion()
	print("critic_fight_capture: done ", shots.keys())
	get_tree().quit(0)


## The wedge the END TURN forecast trace targets most often (lowest index on a tie), -1 when the trace is empty.
func _busiest_wedge(fc: Dictionary) -> int:
	var n: Dictionary = {}
	for e in fc.get("trace", []):
		var t: int = int(e["target"])
		n[t] = int(n.get(t, 0)) + 1
	var best: int = -1
	var best_n: int = 0
	var top: int = -1
	for k in n.keys():
		top = maxi(top, int(k))
	for k in top + 1:  # ascending wedge index: the lowest wins a tie
		if n.has(k) and int(n[k]) > best_n:
			best_n = int(n[k])
			best = int(k)
	return best


func _fight_shots() -> void:
	var v: Control = _fv()
	v.call("set_hover", -1)
	await _shot("fight_rest")
	v.call("set_hover", _busiest_wedge(v.get("fc")))
	await _shot("fight_forecast_hover")
	v.call("set_hover", -1)
	# the aimed program with the most picks at its best wedge
	var fs: TakeoverSession = game.gs.ss.fs
	var best_hi: int = -1
	var best_seg: int = -1
	var best_n: int = 0
	for hi in fs.s.deck.hand.size():
		var card: TakeoverCardState = fs.s.deck.hand[hi]
		if not TakeoverSession.TARGETED.has(fs.C.card(card.k).target) or not fs.why_not(card).is_empty():
			continue
		for i in fs.s.segs.size():
			if not fs.can_target(card, i):
				continue
			var a: Dictionary = DefaceMarks.aim(fs, card, i)
			var np: int = (a["picks"] as Array).size()
			if np > best_n:
				best_n = np
				best_hi = hi
				best_seg = i
	if best_hi < 0:
		print("critic_fight_capture: no aimed program in hand")
		return
	print("critic_fight_capture: held %s picks %d at wedge %d" % [fs.s.deck.hand[best_hi].k, best_n, best_seg])
	v.call("press_card", best_hi)
	v.call("set_hover", best_seg)
	await _shot("fight_held_picks")
	var held_card: TakeoverCardState = fs.s.deck.hand[best_hi]
	for i in fs.s.segs.size():
		if not fs.can_target(held_card, i):
			v.call("set_hover", i)
			v.call("click_wedge", i)
			await _shot("fight_cannot_stick")
			break
	v.call("_drop")
	v.call("set_hover", -1)
	game.show_refusal("")


## Plays the driver's programs, then COMMIT through the view (so its replay runs); shoots the first long replay mid-step,
## and the won board.
## r5: the first page flip (a new hand drawn) is held at FLIP_AT of its turn and shot, then landed.
func _flip_shot() -> void:
	if shots.has("fight_page_flip") or _fv() == null:
		return
	var fl: Variant = _fv().get("_flip")
	if not (fl is PageFlip) or not is_instance_valid(fl) or not (fl as PageFlip).motion_running():
		return
	var f: PageFlip = fl
	f.set_process(false)
	f.progress = FLIP_AT
	f.queue_redraw()
	await _shot("fight_page_flip", 4)
	f.complete_motion()


func _fight_to_win() -> void:
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen != BCampaignState.SCREEN_FIGHT:
			return
		await _flip_shot()
		if c.fight.outcome != "":
			await _wait_replay_over()
			if c.fight.outcome == "won":
				_fv().call("set_hover", -1)
				await _shot("fight_win")
			return
		var m: String = Driver.fight_move(game.gs.ss.fs)
		if m != TakeoverSession.MOVE_END:
			game.apply_intent(m)
			await _frames(2)
			continue
		var v: Control = _fv()
		var n: int = ((v.get("fc") as Dictionary).get("trace", []) as Array).size()
		v.call("_commit_pressed")
		await _frames(1)
		v = _fv()
		var rp: Variant = v.get("replay") if is_instance_valid(v) else null
		if rp is DefaceReplay and not shots.has("fight_resolve_mid") and n >= MIN_REPLAY and game.gs.c.fight.outcome == "":
			v.set_process(false)
			var r: DefaceReplay = rp
			while r.at < r.trace.size() / 2:
				r.advance()
			v.call("_lay_pencil")
			v.call("_update_hud")
			v.call("flush_pencil")
			for ch in v.get_children():
				if ch is CanvasItem:
					(ch as CanvasItem).queue_redraw()
			print("critic_fight_capture: replay step %d of %d" % [r.at, r.trace.size()])
			# the pencil the commit retired (the rest forecast, earlier steps) wipes off by its own clock: let it finish
			await _shot("fight_resolve_mid", PENCIL_SETTLE)
			v.set_process(true)
		await _wait_replay_over()
	print("critic_fight_capture: fight did not end")


func _reward_shots() -> void:
	var c: BCampaignState = game.gs.c
	if c.screen == BCampaignState.SCREEN_FIGHT:
		game.apply_intent("continue")
	await _wait_motion()
	var v := game.view as BRewardScreen
	if v == null:
		print("critic_fight_capture: no reward page on ", c.screen)
		return
	var o: StreetOfferState = c.offer
	if o.cards.size() > 1:
		v.select_move("card:" + o.cards[1])
	elif not o.cards.is_empty():
		v.select_move("card:" + o.cards[0])
	if not o.imps.is_empty():
		v.select_move("imp:" + o.imps[0])
	await _shot("reward_page")
	game.fx.hold = true
	v.confirm()
	await _frames(1)
	var len_s: float = game.fx.length()
	print("critic_fight_capture: close fx %.2f s, kinds %s" % [len_s, game.fx.kinds()])
	for k in BITS_AT.size():
		game.fx.seek(len_s * BITS_AT[k])
		await _shot(BITS_NAMES[k], 4)
	game.fx.hold = false


## r5: the C2 stall, staged: the offer is rolled as StreetSession.enter_node rolls a shop node's (the capture's own
## state, after every other shot), the free move on, then the deck group with the most copies selected.
func _shop_shot() -> void:
	await _wait_motion()
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	if c.street == null or gs.ss == null or gs.ss.runner() == null:
		print("critic_fight_capture: no street for the shop shot (gap)")
		return
	var op: BOperativeState = gs.ss.runner()
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_SHOP
	o.buy = RewardRules.roll_offer(c, PackedStringArray([op.cls]), 3, true, gs.K.lv("rewardClass"), gs.K)
	o.free_ok = true
	var sale: PackedStringArray = RewardRules.roll_imps(c, 1, gs.K)
	o.imp_sale = sale[0] if not sale.is_empty() else ""
	c.offer = o
	c.screen = BCampaignState.SCREEN_SAFE
	game.refresh()
	await _wait_motion()
	var v := game.view as BOfferView
	if v == null:
		print("critic_fight_capture: no shop view (gap)")
		return
	var copies: Dictionary = {}
	var best: int = -1
	for card in op.deck:
		var key: String = "%s|%d" % [card.k, card.up]
		copies[key] = int(copies.get(key, 0)) + 1
		if best < 0 or copies[key] > int(copies.get("%s|%d" % [op.card(best).k, op.card(best).up], 0)):
			best = card.id
	if best >= 0:
		v.select_move("upgrade:%d" % best)
	await _shot("shop_c2", 60)
