class_name Transition
extends BotWorker
## BOT2: the screens that only carry the bot forward (BOT1's choices): the title, the slots page, the new-campaign page (the seed spin
## is set to the bot's seed), dialogs (yes), pause (resume), RANK picks (the first), the gate (breach), the raid pages that are not the
## tide (start defense, continue), and the run / raid / campaign summaries (continue).


func screens() -> PackedStringArray:
	return PackedStringArray(["title", "title_slots", "start", "dialog", "pause", "rank_pick", "raid", "raid_summary", "run_end",
		"campaign_end", "end_lock", "gate", "raid_setup", "transition"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	match String(listing.get("screen", "")):
		"title":
			return {"id": "new_campaign"} if ids.has("new_campaign") else BotWorker.any_move(ids)
		"title_slots":
			var n := BotWorker.first_id(ids, "new:")
			return {"id": n if n != "" else "back"}
		"start":
			_set_seed_spin(ctx)
			return {"id": "start", "args": {"corporation": "solace", "seed": ctx.seed_n}}
		"dialog":
			return {"id": "yes" if ids.has("yes") else ids[0]}
		"pause":
			return {"id": "resume" if ids.has("resume") else ids[0]}
		"rank_pick":
			return {"id": ids[0]}
		"raid":
			return {"id": "start_defense" if ids.has("start_defense") else ids[0]}
		"raid_setup":
			return {"id": "start_defense"}
		"gate":
			return {"id": "breach"}
		"end_lock":
			return {"id": "continue"}
	return {"id": "continue" if ids.has("continue") else ids[0]}


## The SeedSpin on the new-campaign page lists the next ten seeds as `start`'s legal values; the bot sets the spin to its seed.
func _set_seed_spin(ctx: BotContext) -> void:
	var spin := ctx.root.find_child("SeedSpin", true, false) as SpinBox
	if spin != null:
		spin.value = ctx.seed_n
