class_name BSlotFiles
extends RefCounted
## The files of the three campaigns, and the one thing the program wants of them before it has read the game (`GameStart`): how the last one ended.
## `BSaveSlots` is what everybody else asks; it knows the save's whole format and with it the rules.

const COUNT := 3
const FILE := "campaign_b_%d.save"


## The result ("won", "lost", ... or "" while it runs or when there is none) of the campaign in `dir` that was saved last, as `BSaveSlots.latest` finds it.
static func last_result(dir: String = "user://") -> String:
	var best := ""
	var best_at := -1
	for slot in range(1, COUNT + 1):
		var path := dir.path_join(FILE % slot)
		var at := int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else -1
		if at <= best_at:
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
			continue
		var digest: Variant = (json.data as Dictionary).get("digest")
		if not digest is Dictionary:
			continue
		best_at = at
		var result: Variant = (digest as Dictionary).get("result")
		best = String(result) if result is String else ""
	return best
