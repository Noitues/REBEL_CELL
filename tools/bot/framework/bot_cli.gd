class_name BotCli
extends Node
## BOT2: the command-line driver the entry points (run_fight.gd, run_netrun.gd, run_campaign.gd) share. They are `-s` scripts and
## cannot name the autoloads, so each only loads this node at run time and sets `layer`.
##
##   godot --headless --path . -s tools/bot/run_campaign.gd -- --seeds 1-10 --profile greedy --out F.json
##
## Options: --seeds 1-50 | 3,7,9   --profile novice|greedy|lookahead   --out <file>   --slot <name> (this process's save folder)
##          --max-moves N   --max-netruns N   --seed-wall SECONDS   --time-scale X   --move-lines (keep every move line in the record)
## The record file is rewritten after each seed: {layer, policy, ..., seeds: [record]}.

const DEFAULT_SEEDS := "1-5"
const DEFAULT_PROFILE := "greedy"
const DEFAULT_MAX_MOVES := 20000
const DEFAULT_MAX_NETRUNS := 40
## Wall clock per campaign (seconds): the sweep's cap, raised from BOT1's 900.
const DEFAULT_SEED_WALL := 3600.0
const DEFAULT_TIME_SCALE := 1.0

## "fight" | "netrun" | "campaign" (set by the entry script before it adds this node).
var layer: String = "campaign"

var profile: String = DEFAULT_PROFILE
var seeds: Array[int] = []
var out_path: String = ""
var slot: String = ""
var max_moves: int = DEFAULT_MAX_MOVES
var max_netruns: int = DEFAULT_MAX_NETRUNS
var seed_wall: float = DEFAULT_SEED_WALL
var time_scale: float = DEFAULT_TIME_SCALE
var move_lines: bool = false
var settle: int = -1
## BOT3: "--set key=value;key=value" config what-if (tool side, as RD1's raid bot: the loaded config is changed in this process only,
## the shipped defaults are not). Lists use "|" between numbers.
var config_sets: String = ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_parse_args()
	var results: Array = []
	if layer == "fight":
		var fm := FightManager.new()
		for sd in seeds:
			var rec := fm.play_seed(sd, profile)
			results.append(rec)
			_write(results)
			print("seed %d: %d fights, %.1fs" % [sd, (rec["fights"] as Array).size(), rec["wall_sec"]])
		get_tree().quit(0)
		return
	if config_sets != "":
		var done := _apply_sets(config_sets)
		if done.is_empty():
			get_tree().quit(1)
			return
		print("bot: config set ", done)
	var host := BotHost.new()
	host.name = "BotHost"
	host.profile = profile
	host.max_moves = max_moves
	host.seed_wall = seed_wall
	host.time_scale = time_scale
	host.keep_move_lines = move_lines
	if settle >= 0:
		host.settle_frames = settle
	host.save_slot = slot if slot != "" else "p%d" % OS.get_process_id()
	var cm := CampaignManager.new()
	cm.max_netruns = 1 if layer == "netrun" else max_netruns
	cm.netrun_layer.stop_at_run_end = layer == "netrun"
	host.manager = cm
	add_child(host)
	host.setup()
	for sd in seeds:
		var rec := await host.play_seed(sd)
		results.append(rec)
		_write(results)
		print("seed %d: %s in %d moves, %.1fs" % [sd, rec["end"]["result"], rec["moves"], rec["wall_sec"]])
	host.teardown()
	get_tree().quit(0)


## Applies "key=value;..." to RunManager.config() (this process only). {} on an unknown key.
func _apply_sets(spec: String) -> Dictionary:
	var cfg: Object = RunManager.config()
	var done := {}
	for part in spec.split(";", false):
		var kv := part.split("=")
		var key := kv[0].strip_edges()
		var raw := kv[1].strip_edges() if kv.size() > 1 else ""
		if not key in cfg:
			push_error("bot: no config key %s" % key)
			return {}
		var cur: Variant = cfg.get(key)
		var val: Variant = raw
		if cur is bool:
			val = raw == "true"
		elif cur is int:
			val = int(raw)
		elif cur is float:
			val = float(raw)
		elif cur is PackedInt32Array:
			var arr := PackedInt32Array()
			for x in raw.split("|", false):
				arr.append(int(x))
			val = arr
		cfg.set(key, val)
		done[key] = str(cfg.get(key))
	return done


func _parse_args() -> void:
	var a := OS.get_cmdline_user_args()
	var seed_text := DEFAULT_SEEDS
	var i := 0
	while i < a.size():
		var k := a[i]
		var v := a[i + 1] if i + 1 < a.size() else ""
		var step := 2
		match k:
			"--seeds":
				seed_text = v
			"--profile", "--policy":
				profile = v
			"--out":
				out_path = v
			"--slot":
				slot = v
			"--max-moves":
				max_moves = int(v)
			"--max-netruns":
				max_netruns = int(v)
			"--seed-wall":
				seed_wall = float(v)
			"--time-scale":
				time_scale = float(v)
			"--settle":
				settle = int(v)
			"--set":
				config_sets = v
			"--move-lines":
				move_lines = true
				step = 1
		i += step
	for part in seed_text.split(","):
		if part.contains("-"):
			var lh := part.split("-")
			for s in range(int(lh[0]), int(lh[1]) + 1):
				seeds.append(s)
		elif part != "":
			seeds.append(int(part))


func _write(results: Array) -> void:
	if out_path == "":
		return
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("bot: cannot write %s" % out_path)
		return
	f.store_string(JSON.stringify({"layer": layer, "policy": profile, "max_moves": max_moves, "max_netruns": max_netruns, "time_scale": time_scale, "config_sets": config_sets, "seeds": results}, " "))
	f.close()
