extends Control
## The fight's drawing alone, on plain dark like its plates, to hold beside them: no room, seconds to run.
## User args: --out=<dir>. One still per moment in SHOTS; `null` shows what no recording has (a NULL wedge, our losses, every chip).

const SHOTS := [["router_plan", "solace_router", 2, "held"], ["router_act", "solace_router", 2, "act"], ["router_start", "solace_router", 1, "plan"],
	["elite_plan", "solace_elite", 3, "held"], ["boss_plan", "solace_boss", 3, "held"], ["boss_act", "solace_boss", 3, "act"], ["boss_end", "solace_boss", 3, "end"], ["null", "solace_elite", 2, "null"]]


func _ready() -> void:
	var out := "user://"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var port := SubViewport.new()
	port.size = Vector2i(1000, 1000)
	port.transparent_bg = true
	port.msaa_2d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var face := FightFace.new()
	port.add_child(face)
	add_child(port)
	var back := ColorRect.new()
	back.color = Color("#0B0F17")
	back.size = Vector2(1280, 720)
	add_child(back)
	var ring := TextureRect.new()
	ring.texture = port.get_texture()
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.position = FightScreen.HUB - Vector2(250, 250)
	ring.size = Vector2(500, 500)
	add_child(ring)
	var screen := FightScreen.new()
	add_child(screen)
	for s: Array in SHOTS:
		if only != "" and not String(s[0]).contains(only):
			continue
		var take := FightTake.new(FightRecord.new(s[1], s[2]))
		var zero := take.send + FightTake.PRESS
		var d := take.at({"plan": 0.3, "held": take.send - 0.9, "act": zero + take.acting_s() * 0.5, "end": zero + take.acting_s() + 0.1, "null": 0.3}[s[3]])
		if s[3] == "null":
			_strange(d)
		face.show_it = d
		screen.phase = 1 if s[1] == "solace_boss" else 0
		screen.show_it = d
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
	get_tree().quit()


func _strange(d: Dictionary) -> void:
	var ws: Array[Dictionary] = d["wedges"]
	for i in 12:
		ws[i]["statuses"] = {["VIRUS", "TOXIN", "MARK", "THORNS", "JAM", "WEAKENED"][i % 6]: i % 4}
	ws[3]["us"] = true
	ws[3]["kind"] = "null"
	ws[5]["us"] = true
	ws[5]["kind"] = "status"
	for i: int in [1, 6, 7]:
		ws[i]["turned"] = 1.0
	ws[2]["falls"] = true
