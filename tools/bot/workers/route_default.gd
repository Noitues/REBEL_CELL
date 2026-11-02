class_name RouteDefault
extends BotWorker
## BOT2: the route page (BOT1's heuristic). Room types in order of liking; a REST jumps to the front when HP is at or under
## REST_HP_PCT of max, and is not worth a visit while healthy; an elite room is passed over for a plain one when HP is at or under
## ELITE_HP_PCT. Tool knobs, not game tuning.

const PREF: Array[String] = ["REST", "WORKSHOP", "TERMINAL", "CACHE", "ROUTER", "MAINFRAME", "SERVER_RACK"]
const REST_HP_PCT := 60
const ELITE_HP_PCT := 50


func screens() -> PackedStringArray:
	return PackedStringArray(["route"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	var s := RunManager.netrun
	var go: Array[String] = []
	for id in ids:
		if id.begins_with("go:"):
			go.append(id)
	if go.is_empty() or s == null:
		if ids.has("jack_out"):
			return {"id": "jack_out"}
		var meet := BotWorker.first_id(ids, "meet_raid")
		return {"id": meet if ids.has("meet_raid") else ids[0]}
	var op := s.run.operative
	var hp_pct := 100 * op.hp / maxi(1, op.max_hp)
	var best := go[0]
	var best_rank := 1 << 30
	for id in go:
		var node := s.run.map.get_node(StringName(id.trim_prefix("go:")))
		if node.is_empty():
			continue
		var t: String = RC.InfilNodeType.keys()[int(node["type"])]
		var rank := PREF.find(t)
		if rank < 0:
			rank = PREF.size()
		if t == "REST" and hp_pct > REST_HP_PCT:
			rank = PREF.size() - 1
		if t == "REST" and hp_pct <= REST_HP_PCT:
			rank = -1
		if bool(node.get("elite", false)) and t != "SERVER_RACK" and hp_pct <= ELITE_HP_PCT:
			rank += PREF.size()
		if rank < best_rank:
			best_rank = rank
			best = id
	return {"id": best}
