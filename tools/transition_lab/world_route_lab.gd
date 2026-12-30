extends Control
## The run's street page on the World (group "rooms"), without a run: a graph of its own. Stills of a state or of a passage at a time.
##   ... world_route_lab.tscn -- --out=<dir> --stills=street,hover,overview,in_fight:0.3,out:0.2 [--site=1] [--room=<id>] [--bloom=<layers>:<band>]

const KINDS := [["router"], ["router", "cache", "router"], ["terminal", "router", "rest"], ["mainframe", "router", "router"], ["rest", "server_rack"],
	["router", "workshop", "router"], ["router", "rest"], ["server_rack"]]

var world := World.of_session()
var campaign := CityLabCampaign.new()
var view: WorldRouteView


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	var site := int(arg.get("site", "1"))
	world.lend(self)
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	world.prepare_street(site, 7, WorldRouteData.kinds_of(graph()))
	var data := WorldRouteData.of_graph(world, site, graph(), "solace")
	print("ROUTE error '", data.error, "' rooms ", data.derive.get("rooms", {}).size())
	view = WorldRouteView.new()
	add_child(view)
	var visited := ["L1_0", "L2_1"]
	var options := ["L3_0", "L3_1", "L3_2"]
	view.setup(data, null, "L2_1", visited, options)
	while not world.has_street(site):
		await get_tree().process_frame
	await get_tree().process_frame
	if arg.has("bloom"):
		var told := String(arg["bloom"]).split(":")
		view.ground().show_bloom(float(told[0]), int(told[1]), 1.0)
	for s: String in String(arg.get("stills", "street")).split(","):
		await _show(s, String(arg.get("room", "L3_1")))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(arg["out"]).path_join("route_%s.png" % s.replace(":", "_")))
		print("STILL ", s)
	get_tree().quit()


func _show(s: String, room: String) -> void:
	var q := s.split(":")
	view.wake_on_street()
	view.hover_id = ""
	view.base_view = StreetRouteRules.View.DECISION
	match q[0]:
		"street":
			view.wake_on_street()
		"hover":
			view._set_hover(room)
			for i in 60:
				view._process(0.05)
				view.rig._process(0.05)
		"overview":
			view.set_base_view(StreetRouteRules.View.OVERVIEW)
			for i in 60:
				view.rig._process(0.05)
		_:
			var out := q[0].begins_with("out")
			if out:
				var last := RoomPassage.new()
				add_child(last)
				last.start(view, room, "in_fight")
				last.complete_motion()
				view.win_room()
				view._win_tween.custom_step(9.0)
			var p := RoomPassage.new()
			add_child(p)
			p.start(view, room, q[0])
			p.set_process(false)
			p._process(float(q[1]))
	view.rig._process(5.0)
	for i in 3:
		await get_tree().process_frame


## A run of eight steps, every kind of room in it.
static func graph() -> Dictionary:
	var nodes: Array = []
	var edges: Array = []
	for l in KINDS.size():
		for i in (KINDS[l] as Array).size():
			nodes.append({"id": "L%d_%d" % [l + 1, i], "layer": l + 1, "index": i, "type": KINDS[l][i], "elite": l == 5 and i == 0})
			if l + 1 < KINDS.size():
				for j in (KINDS[l + 1] as Array).size():
					if absi(i - j) <= 1:
						edges.append({"a": "L%d_%d" % [l + 1, i], "b": "L%d_%d" % [l + 2, j]})
	return {"version": 1, "run": "lab", "layers": KINDS.size(), "nodes": nodes, "edges": edges}
