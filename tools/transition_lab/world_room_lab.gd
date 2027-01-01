extends Control
## The halls behind the windows of a run's street in the World (group "rooms"): stills at a time of the way in. A frame depends on the time alone.
##   ... world_room_lab.tscn -- --out=<dir> --stills=0.0,0.3,0.6 [--room=r2_1] [--kind=router] [--elite=1] [--site=1]
##   ... --whats=1 --out=<dir> [--still=0.55]: the room of every enemy in its own pose with the light it has behind a wheel, one still each
##   ... --whats=1 --out=<dir> --foes=intake,sepsis --lives=6: of these, six stills 0.8 s apart (run it with --fixed-fps 10)

var world := World.of_session()
var campaign := CityLabCampaign.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	world.lend(self)
	var site := int(arg.get("site", "1"))
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	world.prepare_street(site, 7)
	while not world.has_street(site):
		await get_tree().process_frame
	await get_tree().process_frame
	var id := String(arg.get("room", "r2_1"))
	var kind := String(arg.get("kind", "router"))
	if arg.has("whats"):
		await _whats(id, String(arg["out"]), float(arg.get("still", "0.55")), String(arg.get("foes", "")).split(",", false), int(arg.get("lives", "1")))
		get_tree().quit()
		return
	var room := WorldRoom.behind(world.street, id, kind, arg.has("elite"), "solace")
	room.open_in(world)
	var aspect := size.x / size.y
	var u := float(world.street.plan.columns[int(id.substr(1, 1))]["u"])
	var goal := room.ring_pose(aspect) if kind == RoomMaterial.FIGHT_KIND else room.whole_pose(aspect)
	print("ROOM ", id, " window ", room.window_size, " columns ", world.street.plan.columns)
	var path := CameraPath.new(world.street_pose(u)).to(room.window_pose(aspect, float(room.look["air"])), 0.45).to(goal, 0.3)
	room.set_light(1.0, 0.0)
	for s: String in String(arg.get("stills", "0.0")).split(","):
		world.show_from(path.at(float(s)))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(arg["out"]).path_join("%s_%03d.png" % [kind, roundi(float(s) * 100)]))
		print("STILL ", s)
	get_tree().quit()


func _whats(id: String, out: String, still: float, only: PackedStringArray, lives: int) -> void:
	var foes: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]["foes"]
	for foe: String in foes:
		if not only.is_empty() and not foe in only:
			continue
		var elite: bool = foes[foe]["family"] == "cage"
		var room := WorldRoom.behind(world.street, id, "router", elite, "solace", RoomWhat.of("router", elite, 1, 0, foe))
		room.open_in(world)
		room.set_light(1.0, 0.0)
		room.set_still(still)
		world.show_from(room.ring_pose(size.x / size.y))
		for n in lives:
			for i in (4 if n == 0 else 8):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s%s.png" % [foe, "" if n == 0 else "_%d" % n]))
		room.leave()
		await get_tree().process_frame
