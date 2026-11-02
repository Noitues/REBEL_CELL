extends SceneTree
## RB1 raid bots, entry point (headless):
##   godot --headless --path . -s res://tools/bot/run_raid.gd -- --seeds 1-30 --profile novice,greedy,search --variants all --out F.jsonl
## `--variants`: "all" (claimed Sites 0/1/2 x Heat low/mid/high) or a list like "0:low,2:high". Plays each seed's queued story raid
## from the HQ through game moves only (RaidManager) and writes one JSON line per raid. Exit 0 when every raid finished, 2 when one
## did not (a finding), 1 on a setup error. The manager is loaded at run time: a `-s` script cannot name the autoloads itself
## (tools/parse_check.gd). Tool code, not game code.

const MANAGER := "res://tools/bot/managers/raid_manager.gd"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var seeds: Array = [1]
	var profiles: Array = ["search"]
	var variants_arg := "all"
	var out := "user://raid_bot.jsonl"
	var sets := ""  # RD1: "--set key=value;key=value" (RaidManager.apply_overrides), the lever runs
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var a := args[i]
		var v := args[i + 1] if i + 1 < args.size() else ""
		match a:
			"--seeds":
				seeds = _range(v)
				i += 1
			"--profile":
				profiles = Array(v.split(",", false))
				i += 1
			"--variants":
				variants_arg = v
				i += 1
			"--out":
				out = v
				i += 1
			"--set":
				sets = v
				i += 1
		i += 1
	var node: Node = (load(MANAGER) as Script).new()
	node.name = "RaidBotManager"
	root.add_child(node)
	await process_frame
	var mgr = node  # untyped: the manager's class names an autoload (see the notes)
	if sets != "":
		var done: Dictionary = mgr.apply_overrides(sets)
		if done.is_empty():
			quit(1)
			return
		print("raid bot: config set ", done)
	var variants: Array = mgr.all_variants() if variants_arg == "all" else _variants(variants_arg)
	var rc: int = await mgr.sweep(seeds, profiles, variants, out)
	quit(rc)


## "A-B" or "A,B,C" -> seeds.
static func _range(s: String) -> Array:
	var out: Array = []
	for part in s.split(",", false):
		if part.contains("-"):
			var ab := part.split("-")
			for n in range(int(ab[0]), int(ab[1]) + 1):
				out.append(n)
		else:
			out.append(int(part))
	return out


## "0:low,2:high" -> [[0, "low"], [2, "high"]].
static func _variants(s: String) -> Array:
	var out: Array = []
	for part in s.split(",", false):
		var kv := part.split(":")
		out.append([int(kv[0]), kv[1] if kv.size() > 1 else "low"])
	return out
