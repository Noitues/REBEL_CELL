extends SceneTree
## BOT1 (designer 2026-11-01): a no-LLM campaign bot that plays v2 from the title through game moves only and records win rates.
## This is the headless entry; the work is in tools/bot/bot_runner.gd (loaded at run time: a `-s` script cannot name the autoloads
## itself, see tools/parse_check.gd). Not game code.
##
##   godot --headless --path . -s tools/bot/campaign_bot.gd -- --seeds 1-50 --policy greedy --out D:/rc_tmp/bot1/greedy.json
##
## Options: --seeds 1-50 | 3,7,9   --policy greedy|lookahead|novice   --out <file>   --max-moves N   --max-netruns N
##          --seed-wall SECONDS   (all optional; defaults are the constants at the head of bot_runner.gd)


func _initialize() -> void:
	var runner: Node = (load("res://tools/bot/bot_runner.gd") as Script).new()
	runner.name = "BotRunner"
	root.add_child.call_deferred(runner)
