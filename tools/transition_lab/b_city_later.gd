extends Control
## The city's map late in a campaign, each state as a still: a middle game with places lost and places nobody reaches, a run just won while a raid is due,
## the third raid before and after DEFEND, the last raid before and after it. Places, credits, Heat and posts are set here; who reaches what, and every raid, are the rules' own.
##   xvfb-run ... res://tools/transition_lab/b_city_later.tscn -- --out=<folder> [--only=<part of a still's name>]

const SEED := 2
const SETTLED := 6.0
## Ours in the middle of a campaign, in the order they came; where each of the crew stands; lost: one that can be taken back from there, one that cannot.
const OURS: Array[String] = ["A1", "B1", "D1", "C1", "D2", "C2"]
const POSTS: Array[String] = ["A1", "D1", "C1", "HQ"]
const LOST: Array[String] = ["E1", "B2"]

var game: BGame


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	BCityPage.forced = true
	await get_tree().process_frame
	if _wants("middle"):
		_open(OURS, LOST, POSTS, 70)
		await _still("5_6_7_middle")
		for place in _page().round.view.marks.far():
			await _point(place, "6_far_%d" % place)
	if _wants("few"):
		_open(["A1"], [], ["HQ", "HQ"], 12)
		await _still("6_few")
	if _wants("move_in"):
		_open(OURS, LOST, POSTS, 74)
		var c := game.gs.c
		c.adv = {"op": c.crew[1].id, "site": "D3"}
		game.gs.claim_site(c.site("D3"), StreetState.new())
		game.gs.heat_add(8)
		_gains()
		game.refresh()
		await _still("10_move_in")
		var s := _page().sign_of(&"move_in")
		s.mouse_entered.emit()
		await _still("10_move_in_pointed", 0.5)
	if _wants("raid_3"):
		_open(OURS, LOST, POSTS, 74)
		for kind: String in ["WALL", "JAM", "FIRE"]:
			game.gs.c.raid_b.bag_blocks += 1 if kind == "WALL" else 0
			if kind != "WALL":
				game.gs.c.raid_b.bag_traps.append(kind)
		_raid(78)
		await _known()
		await _still("23_raid_3")
		_page().sign_of(&"pieces").pressed.emit()
		await _still("25_raid_3_shop", 1.5)
		_page().sign_of(&"pieces").pressed.emit()
		await _to_the_posts("23_raid_3_posts")
	if _wants("raid_4"):
		_open(OURS, LOST, POSTS, 96)
		_raid(100)
		await _known()
		await _still("2_last_raid")
		await _to_the_posts("2_last_raid_posts")
		_page().raid.trip.coming.hand.verb.pressed.emit()
		for i in 4:
			await _still("2_last_raid_down_%d" % i, 0.6)
		await _still("2_last_raid_board")
	get_tree().quit()


func _page() -> BCityPage:
	return game.view as BCityPage


func _wants(what: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only=") and not what in a.trim_prefix("--only=").split(","):
			return false
	return true


func _open(ours: Array[String], lost: Array[String], posts: Array[String], heat: int) -> void:
	if game != null:
		game.free()
	game = BGame.new()
	game.autosave = false
	game.session_log_on = false
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g := BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	game.gs = g
	g.guided_first = false
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[0].cls)
	g.move("start")
	for cls: String in g.cr.op_classes:
		if g.c.crew.size() < posts.size() and not g.c.ops.has(cls):
			g.add_op(cls, g.roll_set(PackedStringArray([cls]))[0])
	g.streets_started = ours.size()
	for id in ours + lost:
		g.claim_site(g.c.site(id), StreetState.new())
	for id in lost:
		g.raid._take(g.c.site(id), false)
	for i in posts.size():
		g.c.stn_at[g.c.crew[i].id] = posts[i]
	g.c.heat = heat
	for l in g.cr.heat_mark_levers:
		if g.K.lv(l) <= heat:
			g.c.fired.append(g.K.lv(l))
	g.c.credits = 329
	g.c.hq_hp = ceili(g.c.hq_max * 0.8)
	g.c.raid_b = RaidBStand.new()
	g.c.raid_b.raids = g.c.fired.size()
	_gains()
	game.refresh()
	for s: Dictionary in g.c.sites:
		var at := CityCampaign.place_of(s["id"]).x
		print("SITE %s place %d %s %s" % [s["id"], at, _page().facts.model.sites.get(at, {}).get("name", ""), s["state"]])


## The sheet of the raid upgrades would lie over the city.
func _gains() -> void:
	while not RaidBGains.offer(game.gs).is_empty():
		game.gs.move(RaidBGains.move_of("", ""))


func _raid(heat: int) -> void:
	game.gs.heat_add(heat - game.gs.c.heat)
	game.gs.maybe_raid()
	_gains()
	game.refresh()


## Their streets are found and drawn.
func _known() -> void:
	await _until(func() -> bool: return _page().raid != null and _page().raid.trip != null)
	print("RAID %s" % [_page().raid.line()["to"]])


func _to_the_posts(name_: String) -> void:
	_page().sign_of(&"raid").pressed.emit()
	await _still(name_, 4.0)


func _point(place: int, name_: String) -> void:
	var e := InputEventMouseMotion.new()
	var view := _page().round.view
	e.position = view.marks.px(place)
	view._gui_input(e)
	await _still(name_, 0.5)


func _still(name_: String, after: float = SETTLED) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	var folder := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			folder = a.trim_prefix("--out=")
	get_viewport().get_texture().get_image().save_png(folder.path_join(name_ + ".png"))
	var m := _page().facts.model
	print("STILL %s: Heat %d, ours %s, gone %s, open %s, far %s" % [name_, m.heat, m.ours, m.gone, m.places(), m.far])


func _until(done: Callable) -> void:
	var t := 0.0
	while not done.call() and t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
