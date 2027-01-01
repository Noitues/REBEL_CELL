extends SceneTree
## Whole campaigns in the city, to see how hard the raids make them: every fight is won (`dev:win`), every raid is played by its rules by the same
## player (`RaidWinner`, `--tries`; with `--buys=1` it spends its credits on pieces; with `--careful=1` the browser's bot plays the raids, one try; with `--levels=1` it gives its levels, with `--picks=1` it chooses upgrades by their worth), each seed once with raid upgrades and once without.
##   godot --headless --path . -s tools/raid_b/campaigns.gd -- --seeds=1,2,3 --out=<file.jsonl>      (many: `run_campaigns.py`)

const UPGRADES: Array[bool] = [true, false]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := {"seeds": "1", "tries": "40", "buys": "", "careful": "", "levels": "", "picks": "", "keep": "", "out": ""}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var file := FileAccess.open(args["out"], FileAccess.WRITE)
	var bot: GDScript = load("res://tools/raid_b/campaign_player.gd")
	for number: int in Array(args["seeds"].split(",")).map(func(q: String) -> int: return int(q)):
		for upgrades in UPGRADES:
			var start := Time.get_ticks_msec()
			var player: RefCounted = bot.new()
			player.set("tries", int(args["tries"]))
			player.set("buys", args["buys"] != "")
			player.set("levels", args["levels"] != "")
			player.set("picks", args["picks"] != "")
			player.set("careful", args["careful"] != "")
			player.set("keep", args["keep"])
			var told: Dictionary = player.call("campaign", number, upgrades)
			told.merge({"seed": number, "upgrades": upgrades, "seconds": (Time.get_ticks_msec() - start) / 1000.0})
			file.store_line(JSON.stringify(told))
			file.flush()
	quit()
