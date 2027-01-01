class_name FightRecord
extends RefCounted
## One turn of a recorded fight (tools/fight_lab/fixtures/solace_*.json, README.md there) in the order of the places on the wheel. Read
## only: it holds what the rules said and works nothing out. A wedge is known by its place at the start of the turn.

const NEEDLES: Array[int] = [0, 4, 8]

var enemy: String
var rule: String
var signature: String ## the status it puts on us
var turn: Dictionary
var next: Dictionary ## the turn after it, {} when the fight ended here
var wedges: Array[Dictionary] = [] ## by place
var place_of: Dictionary = {} ## wedge id -> place
var before: Array[int] = [] ## health after SEND IT without the cards, by place
var after: Array[int] = [] ## and with them
var falls_before: Array[bool] = [] ## changes sides, without the cards
var falls_after: Array[bool] = []
var acts: Array[Dictionary] = [] ## the events of SEND IT, `from` and `to` as places
var steps := 0


func _init(file: String, number: int) -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/fight_lab/fixtures/%s.json" % file))
	enemy = all["enemy_name"]
	rule = all["rule"]
	signature = String(all["signature_status"])
	turn = all["turns"][number - 1]
	next = all["turns"][number] if number < (all["turns"] as Array).size() else {}
	steps = int((turn.get("wheel", {}) as Dictionary).get("steps", 0))
	wedges.resize(12)
	for w: Dictionary in turn["ring"]:
		wedges[int(w["position"])] = w
		place_of[int(w["id"])] = int(w["position"])
	for w in wedges:
		var id := int(w["id"])
		before.append(int(turn["preview_before_cards"]["wedge_health"][id]))
		after.append(int(turn["preview"]["wedge_health"][id]))
		falls_before.append(turn["preview_before_cards"]["sides"][id] != w["side"])
		falls_after.append(turn["preview"]["sides"][id] != w["side"])
	for e: Dictionary in turn["send_it"]:
		var d := e.duplicate(true)
		d["from"] = place_of[int(e["from"])] if e["from"] != null else -1
		for list: String in ["targets", "changes"]:
			for x: Dictionary in d[list]:
				var key := "to" if list == "targets" else "id"
				x[key] = place_of[int(x[key])]
		acts.append(d)


## The number of turns in the recording `file`.
static func turns_of(file: String) -> int:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/fight_lab/fixtures/%s.json" % file))
	return (all["turns"] as Array).size()
