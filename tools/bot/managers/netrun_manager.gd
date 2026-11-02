class_name NetrunManager
extends BotManager
## BOT2: sequences the screens of one netrun (gate, route, fight, rewards, loot, event, rest, workshop, mainframe, run_end), asking the
## registry's workers. For a fight screen it hands the workers the fight in play and its kind. With `stop_at_run_end` the layer is done
## when the netrun is over and its summary shows (the netrun layer, run_netrun.gd); the campaign manager plays on through the raid.

var stop_at_run_end: bool = false


func decide(screen: String, listing: Dictionary, ctx: BotContext) -> Dictionary:
	if screen == "fight":
		var s := RunManager.netrun
		ctx.fight = s.waves if s != null else null
		ctx.scratch["fight_kind"] = String((s.run.v2.get("fight", {}) as Dictionary).get("kind", "")) if s != null else ""
	return ask(screen, listing, ctx)


func layer_done(screen: String, _ctx: BotContext) -> String:
	if stop_at_run_end and screen == "run_end" and RunManager.netrun != null and RunManager.netrun.run.is_over():
		return "netrun over"
	return ""
