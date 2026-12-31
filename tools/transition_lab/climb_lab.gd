extends "res://tools/transition_lab/rooms_lab.gd"
## The run at their HQ on THE GENOME CORE (storyboard H1b) in the real netrun scene. User args: --at=<layer,...>: a picture of the choice at each of these
## layers of the climb (0 = before the gate, 1 = the gate); --ov=1: then the overview from the last of them; --hover=1: with the first choice pointed at, too; --stills=<s,...>:
## the way into the first choice of the last layer at these seconds, --back=<s,...>: and out of it. --out=<dir>.
## --rows=<n,n,...>: the run has the shape of a street with so many rooms in each step and one last room (the port's HQ run: up to four rooms).
## --gap=<layers>: THE BLOOM so far behind us; --out=1 too: the boss has powers (`_boss`). Dev tool.


func _play() -> void:
	RunWorld.forced = true
	_net = load(SCENE).instantiate()
	add_child(_net)
	_net.new_campaign(int(_args.get("seed", "3")))
	var c := RunManager.campaign
	RunManager.netrun = NetrunSession.start_hq_ladder(RunManager.resolver, c, c.roster[0].id, &"t1_a", 4, 5, RunManager.corporation)
	if _args.has("rows"):
		_street_run(String(_args["rows"]))
	if _args.has("film"):
		await _film()
		return
	var last := ""
	for at in String(_args.get("at", "4")).split(","):
		var from := Time.get_ticks_msec()
		_stand_on(int(at))
		_net._show_current()
		var view: StreetRouteView = _net.street_view
		while not view.rig.is_prepared():
			await get_tree().process_frame
		view.rig.complete_move()
		if _args.has("out"):
			(view as HelixRouteView).tell(_boss())
		await _wait(0.8)
		_mark("layer %s, %s, %d ms" % [at, view.data.error if view.data.error != "" else view.get_script().get_global_name(), Time.get_ticks_msec() - from])
		await _picture("at_" + at)
		last = String(RunManager.netrun.available_nodes()[0])
		if _args.has("hover"):
			view.select(last)
			await _frames(3)
			view.rig.complete_move()
			await _wait(0.5)
			await _picture("hover_" + at)
			view.selected_id = ""
			view._refresh(false, 0.0)
	if _args.has("ov"):
		_net.street_view.set_base_view(StreetRouteRules.View.OVERVIEW)
		await _frames(2)
		_net.street_view.rig.complete_move()
		await _wait(0.4)
		await _picture("ov")
		_net.street_view.set_base_view(StreetRouteRules.View.DECISION)
		_net.street_view.rig.complete_move()
	if _args.has("stills"):
		_net.street_view.select(last)
		await _wait(0.5)
		_net.confirm_route_node()
		await _edge("H1b", String(_args["stills"]))
	RunManager.delete_save()
	get_tree().quit()


## `--film=1`, for Movie Maker: into the first shop of the climb, out and up to the next choice, the overview; then from the last choice into the
## boss's room. "ROOMS cut" marks where the film leaves out the time it takes to stand elsewhere.
func _film() -> void:
	var s := RunManager.netrun
	s.run.corp_theme.solace.front_milli = -90000
	var gate := await _ready_on(0)
	_mark("gate")
	await _wait(1.2)
	await _go(gate, s.available_nodes()[0])
	await _wait(0.6)
	_mark("cut1")
	var shop := 4
	while not s.run.map.nodes_in_layer(shop).any(func(n: Dictionary) -> bool: return n["type"] == RC.InfilNodeType.MAINFRAME):
		shop += 1
	var view := await _ready_on(shop - 1)
	_mark("film")
	await _wait(1.6)
	var id := s.available_nodes()[0]
	for o in s.available_nodes():
		if s.run.map.get_node(o)["type"] == RC.InfilNodeType.MAINFRAME:
			id = o
	await _go(view, id)
	await _wait(1.0)
	_net.leave_shop()
	await _over()
	await _wait(1.2)
	for layer in range(shop - 1, shop + 2):
		_mark("near %d %s" % [layer, view.climb().is_low(String(s.run.map.nodes_in_layer(layer)[0]["id"]))])
	view.set_base_view(StreetRouteRules.View.OVERVIEW)
	await _wait(2.6)
	_mark("cut")
	view = await _ready_on(s.run.map.layer_count() - 1)
	_mark("on")
	await _wait(1.2)
	await _go(view, s.available_nodes()[0])
	await _wait(1.0)
	_mark("end")
	RunManager.delete_save()
	get_tree().quit()


func _ready_on(layer: int) -> HelixRouteView:
	_stand_on(layer)
	_net._show_current()
	var view: HelixRouteView = _net.street_view
	while not view.rig.is_prepared():
		await get_tree().process_frame
	view.set_base_view(StreetRouteRules.View.DECISION)
	view.tell(_boss())
	view.rig.complete_move()
	await _frames(3)
	return view


func _go(view: HelixRouteView, id: StringName) -> void:
	view.select(String(id))
	await _wait(0.7)
	_net.confirm_route_node()
	await _over()


## Until the passage that has begun is over.
func _over() -> void:
	await _frames(2)
	while _net.passage != null:
		await get_tree().process_frame


## A boss whose powers 0, 1 and 4 (`--powers=0,1,4`) are out.
func _boss() -> HqFacts:
	var f := HqFacts.new()
	f.corp_name = "Solace Biosystems"
	f.boss = "The Bloom"
	var gone := String(_args.get("powers", "0,1,4")).split(",")
	for i in 5:
		f.powers.append({"name": ["FEED", "SHORT", "MORE", "SHIELD", "DEEP"][i], "out": str(i) in gone})
	return f


func _picture(as_name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := String(_args.get("out", "user://climb"))
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, as_name])


## Its map becomes a street's: `counts` rooms in each step, each with ways to the nearest ones of the next, and the boss at the end.
func _street_run(counts: String) -> void:
	var map := RunManager.netrun.run.map
	var kinds := [RC.InfilNodeType.ROUTER, RC.InfilNodeType.TERMINAL, RC.InfilNodeType.ROUTER, RC.InfilNodeType.MAINFRAME]
	var crown: Dictionary = (map.layers[-1][0] as Dictionary).duplicate(true)
	var like: Dictionary = map.layers[1][0]
	var rows: Array = Array(counts.split(",")).map(func(c: String) -> int: return int(c))
	var out: Array = []
	for l in rows.size():
		var row: Array = []
		for i: int in rows[l]:
			var n := like.duplicate(true)
			n["id"] = MapGraph.make_id(l + 1, i)
			n["layer"] = l + 1
			n["index"] = i
			n["type"] = kinds[(l + i) % kinds.size()]
			var next: Array[StringName] = []
			if l + 1 < rows.size():
				var at: float = float(i) / maxi(1, rows[l] - 1) * (rows[l + 1] - 1)
				for j: int in rows[l + 1]:
					if absf(j - at) < 1.0 or l == 0 and absf(j - at) < 1.6:
						next.append(MapGraph.make_id(l + 2, j))
			else:
				next.append(crown["id"])
			n["next"] = next
			row.append(n)
		out.append(row)
	crown["layer"] = rows.size() + 1
	crown["id"] = MapGraph.make_id(rows.size() + 1, 0)
	for n: Dictionary in out[-1]:
		n["next"] = [crown["id"]] as Array[StringName]
	map.layers = out + [[crown]]


## The run stands on `layer`: up strand A, but over a bridge in between.
func _stand_on(layer: int) -> void:
	var run := RunManager.netrun.run
	run.visited = []
	for l in range(1, layer):
		var row := run.map.nodes_in_layer(l)
		run.visited.append(row[mini(row.size() - 1, 1 if l > 3 else 0)]["id"])
	var here := run.map.nodes_in_layer(maxi(layer, 1))
	run.current_node_id = here[mini(here.size() - 1, 1 if layer > 3 else 0)]["id"]
	run.phase = RunState.Phase.MAP
	if layer == 0:
		run.current_node_id = &""
	if _args.has("gap"):
		run.corp_theme.solace.layer_milli = layer * 1000
		run.corp_theme.solace.front_milli = int((layer - float(_args["gap"])) * 1000.0)
