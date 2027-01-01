extends Control
## The city between two runs in five states of a campaign, each as a still: the first evening, after a win, a raid announced, our HQ hurt, late.
## Places are won and a raid is called by the campaign's own rules; credits, Heat and what a lost raid took are set here.
##   bash tools/cloud/render.sh <out.avi> 10 res://tools/transition_lab/b_city_states.tscn -- --out=<folder>

const SEED := 2
const SETTLED := 7.0

var game: BGame


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	BCityPage.forced = true
	await get_tree().process_frame
	_open(0, 2)
	await _still("1_first_evening")
	_open(1, 2)
	game.gs.c.credits = 65
	game.gs.c.heat = 9
	game.refresh()
	await _still("2_after_a_win")
	_open(3, 3)
	game.gs.c.credits = 40
	game.gs.c.raid_q.clear()
	game.gs.heat_add(_line(0) - game.gs.c.heat)
	game.gs.maybe_raid()
	game.refresh()
	var moves := _page().round.view.moves
	await _until(func() -> bool: return moves.at("alarm") > 0.95)
	await _until(func() -> bool: return moves.at("alarm") < 0.8)
	await _still("3_raid_announced", 0.0)
	_open(5, 3, true)
	_hurt()
	await _still("4_hq_hurt")
	_open(16, 5, true)
	game.gs.c.credits = 210
	game.gs.c.hq_hp = ceili(game.gs.c.hq_max * 0.7)
	game.gs.c.heat = _line(2) + 6
	game.refresh()
	await _still("5_late")
	get_tree().quit()


func _page() -> BCityPage:
	return game.view as BCityPage


## The Heat at which raid `i` comes.
func _line(i: int) -> int:
	return game.gs.K.lv(game.gs.cr.heat_mark_levers[i])


## A campaign of `crew` people with `sites` runs won, by one after the other. `moves`: who has won stays there (MOVE IN), and the next run starts from it.
func _open(sites: int, crew: int, moves: bool = false) -> void:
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
	while g.c.crew.size() < crew:
		var rest := Array(g.cr.op_classes).filter(func(k: String) -> bool: return not g.c.ops.has(k))
		if rest.is_empty():
			break
		g.add_op(rest[0], g.roll_set(PackedStringArray([rest[0]]))[0])
	for i in sites:
		var facts := BCityPage.facts_of(g)
		var go := _next(facts.model, i)
		if go.x == CityViewModel.NOWHERE:
			break
		g.move(facts.run_move(go.x, go.y))
		var site := String(g.c.district["site"])
		g.claim_site(g.c.site(site), g.c.street)
		if moves:
			g.c.stn_at[g.c.crew[go.y].id] = site
		g.to_city(true)
	while not RaidBGains.offer(g).is_empty():  # the sheet of the raid upgrades would lie over the city
		g.move(RaidBGains.move_of("", ""))
	game.refresh()


## The run that is made as the `i`-th: (place, person). The hardest place in reach of who is next.
func _next(m: CityViewModel, i: int) -> Vector2i:
	var best := Vector2i(CityViewModel.NOWHERE, 0)
	for n in m.crew.size():
		var who := (i + n) % m.crew.size()
		for place in m.places():
			if place == CityViewModel.THEIRS or m.too_far(who, place) != "":
				continue
			if best.x == CityViewModel.NOWHERE or int(m.free[place]["tier"]) > int(m.free[best.x]["tier"]):
				best = Vector2i(place, who)
	return best


## A raid was lost: the place won last is gone, and a good part of our HQ with it.
func _hurt() -> void:
	var c := game.gs.c
	c.credits = 10
	c.hq_hp = ceili(c.hq_max * 0.3)
	c.heat = _line(0) + 8
	var last: Dictionary = {}
	for s: Dictionary in c.sites:
		if String(s["state"]) == "claimed" and int(s["claimedAt"]) > int(last.get("claimedAt", 0)):
			last = s
	last["state"] = "taken"
	last["lostAssets"] = last["assets"]
	last["assets"] = {}
	c.raids.append({"dist": "", "thr": 0, "st": 1, "purge": false, "grade": BCampaignRaid.GRADE_REACHED, "heat": c.heat, "heatAfter": c.heat, "sitesLost": [String(last["id"])]})
	for id in c.stn_at.keys():  # who stayed there is home again
		if String(c.stn_at[id]) == String(last["id"]):
			c.stn_at.erase(id)
	game.refresh()


func _still(name_: String, after: float = SETTLED) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	var folder := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			folder = a.trim_prefix("--out=")
	get_viewport().get_texture().get_image().save_png(folder.path_join(name_ + ".png"))
	var c := game.gs.c
	print("STILL %s: Heat %d, ours %s, HQ %d of %d, crew %d, screen %s" % [name_, c.heat, _page().facts.model.ours, c.hq_hp, c.hq_max, c.crew.size(), c.screen])


func _until(done: Callable) -> void:
	var t := 0.0
	while not done.call() and t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
