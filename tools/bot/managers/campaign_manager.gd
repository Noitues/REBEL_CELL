class_name CampaignManager
extends BotManager
## BOT2: sequences a whole campaign: title, new campaign, HQ, netruns (NetrunManager), raids (the registry's raid workers, RB1's), the
## campaign's end. It owns the netrun cap: a JACK IN past `max_netruns` stops the seed (a cap, not a campaign end). `netruns_started`
## is kept by the host in ctx.scratch.

var max_netruns: int = 15
var netrun_layer: NetrunManager = NetrunManager.new()


func decide(screen: String, listing: Dictionary, ctx: BotContext) -> Dictionary:
	var pick := netrun_layer.decide(screen, listing, ctx)
	if screen == "hq" and String(pick.get("id", "")).begins_with("jack_in:") and int(ctx.scratch.get("netruns_started", 0)) >= max_netruns:
		return {"stop": "netrun cap (%d)" % max_netruns}
	return pick


func layer_done(screen: String, ctx: BotContext) -> String:
	return netrun_layer.layer_done(screen, ctx)
