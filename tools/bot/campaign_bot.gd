extends SceneTree
## BOT1's entry, kept as a thin alias of run_campaign.gd. The work is in tools/bot/framework/bot_cli.gd, loaded at run time (a `-s` script cannot
## name the autoloads itself, see tools/parse_check.gd).
##   godot --headless --path . -s tools/bot/campaign_bot.gd -- --seeds 1-10 --profile greedy --out F.json
## Options: see bot_cli.gd (`--policy` is accepted as `--profile`). Not game code.


func _initialize() -> void:
	var cli: Node = (load("res://tools/bot/framework/bot_cli.gd") as Script).new()
	cli.name = "BotCli"
	cli.set("layer", "campaign")
	root.add_child.call_deferred(cli)
