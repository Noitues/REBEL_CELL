extends SceneTree
## Records what the port tells our end pictures at five moments of real campaigns (seed 2, the port's scripted player).
const P := "res://content/city/districts.json"
var places := {}
var out := {}
func _init() -> void:
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(P)) as Dictionary)["sites"]:
		places[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	_run(0, "up", "won")
	_run(2, "up_first", "lost")
	var f := FileAccess.open("res://tools/transition_lab/port_ends.txt", FileAccess.WRITE)
	f.store_string(var_to_str(out))
	quit()
func _run(lose: int, up: String, end: String) -> void:
	var b := BCampaignBot.new()
	b.enable()
	b.lose_boss = lose
	b.gs = BCampaignSession.new_campaign(2)
	var tries := 0
	while b.gs.c.screen != BCampaignState.SCREEN_END:
		b.gs.move(b.next_move(""))
		if b.gs.crew_book.tries.size() > tries:
			tries += 1
			if lose == 0:
				_keep(b.gs, up)
			elif tries == 2:
				_keep(b.gs, "up_again")
	_keep(b.gs, end)
func _keep(gs: BCampaignSession, name: String) -> void:
	var f := EndCampaign.hq(gs, places)
	var d := EndCampaign.file(gs, places)
	out[name] = {"hq": _plain(f), "file": _plain(d)}
func _plain(o: Object) -> Dictionary:
	var r := {}
	for p in o.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			r[p["name"]] = o.get(p["name"])
	return r
