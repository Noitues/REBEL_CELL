class_name BotManager
extends RefCounted
## BOT2: what the managers share. A manager sequences screens: it asks the profile's workers (BotRegistry) for the screen's move, takes
## the first non-empty legal choice, and falls back (with a finding) when none gives one. It names no worker. Tool code, not game code.

## Moves tried, in order, when no worker gives one (BOT1's last resorts), then any non-pause move.
const FALLBACK: Array[String] = ["continue", "commit", "yes", "proceed", "leave"]

var _cache: Dictionary = {}


## The move for `screen`: {"id", "args"?} or {"stop": cause}. {} only when only the pause menu is listed.
func decide(_screen: String, _listing: Dictionary, _ctx: BotContext) -> Dictionary:
	return {}


## "" while the layer goes on, else why it is done (the host then ends the seed as a completed layer, not a cap).
func layer_done(_screen: String, _ctx: BotContext) -> String:
	return ""


## Asks the workers of `screen` in order.
func ask(screen: String, listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	for w in BotRegistry.workers_for(ctx.profile, screen, _cache):
		var pick := w.choose(listing, ctx)
		if pick.is_empty():
			continue
		if not ids.has(String(pick.get("id", ""))):
			ctx.note("worker_illegal", {"screen": screen, "id": String(pick.get("id", "")), "worker": String(w.get_script().get_global_name())})
			continue
		return pick
	ctx.note("worker_deferred", {"screen": screen, "listed": ids})
	for want in FALLBACK:
		if ids.has(want):
			return {"id": want}
	return BotWorker.any_move(ids)
