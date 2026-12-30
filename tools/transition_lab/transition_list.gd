class_name TransitionList
extends RefCounted
## Every way from A1 to H7 and every raid event and ending, from `all_transitions.json`: groups of entries {id, name, state, note, versions
## [{name, scene (under res://tools/), args}]}. Reads only.

const PATH := "res://tools/transition_lab/all_transitions.json"
const TOOLS := "res://tools/"
const STATES := {"game": "in the game", "lab": "lab only", "missing": "missing"}
## The table made from it (`all_transitions_table.gd`).
const TABLE := "res://docs/storyboards/transitions/ALL.md"

var groups: Array = []


func _init() -> void:
	groups = JSON.parse_string(FileAccess.get_file_as_string(PATH))["groups"]


## All entries in the order of the list.
func entries() -> Array:
	var out: Array = []
	for g: Dictionary in groups:
		out.append_array(g["entries"])
	return out


## The entry called `id`, {} when there is none.
func entry(id: String) -> Dictionary:
	for e: Dictionary in entries():
		if String(e["id"]).to_lower() == id.to_lower():
			return e
	return {}


## The place of version `name` in entry `e`, -1 when it has none of that name.
static func version(e: Dictionary, name: String) -> int:
	for i in (e["versions"] as Array).size():
		if e["versions"][i]["name"] == name:
			return i
	return -1


## The whole list as the page `TABLE`.
func table() -> String:
	var count := {"game": 0, "lab": 0, "missing": 0}
	for e: Dictionary in entries():
		count[e["state"]] += 1
	var out := "# Every transition, raid event and ending\n"
	out += "Made from `tools/transition_lab/all_transitions.json` by `tools/transition_lab/all_transitions_table.gd`: change that, not this page.\n\n"
	out += "**Try them:** `godot --path . res://tools/transition_lab/all_transitions.tscn`. Number key or click plays, SPACE again, F the other version, ESC the list.\n\n"
	out += "**Film one:** `bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/all_transitions.tscn -- --play <id> --quit [--version \"<version>\"]`; on the designer's computer the same scene and arguments behind `python tools/run_windowed.py --log <file> --`.\n\n"
	out += "In the game %d, lab only %d, missing %d. \"In the game\": the game plays it today. \"Lab only\": built, not joined to the game. \"Missing\": not built on this branch; where it can be played all the same, it shows what stands there today.\n" % [count["game"], count["lab"], count["missing"]]
	for g: Dictionary in groups:
		out += "\n## %s\n| Id | What | State | Versions | Note |\n|---|---|---|---|---|\n" % g["name"]
		for e: Dictionary in g["entries"]:
			var names := (e["versions"] as Array).map(func(v: Dictionary) -> String: return v["name"])
			out += "| %s | %s | %s | %s | %s |\n" % [e["id"], e["name"], STATES[e["state"]], ", ".join(names) if not names.is_empty() else "nothing to play", e["note"]]
	out += "\n## What is missing\n"
	for e: Dictionary in entries():
		if e["state"] == "missing":
			out += "- **%s %s**: %s\n" % [e["id"], e["name"], e["note"]]
	return out
