class_name RaidBeatWorker
extends BotWorker
## RB1 raid bots: the tide raid's pages with nothing to decide (DECAY, DRAW, AFTERMATH, CITY LOST): CONTINUE, or THE CITY FALLS
## when the loss is forced. Every profile shares it.


func screens() -> PackedStringArray:
	return PackedStringArray(["raid_tide"])


func choose(listing: Dictionary, _ctx: BotContext) -> Dictionary:
	for id in ["continue", "city_falls"]:
		if listed(listing, id):
			return {"id": id}
	return {}
