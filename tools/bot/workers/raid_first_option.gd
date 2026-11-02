class_name RaidFirstOption
extends BotWorker
## BOT2: the fallback tide-raid worker (BOT1's choice; used when no raid profile worker is registered). CONTINUE through the beats;
## PLAN: the first card on the first district, FORECAST, LAUNCH; the first RESPONSE, COMMIT; the HQ step's first plan. The raid outcomes
## of this worker are those of an unskilled raid defender and say little about raid balance.


func screens() -> PackedStringArray:
	return PackedStringArray(["raid_tide"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	for want in ["continue", "city_falls", "launch", "commit"]:
		if ids.has(want):
			return {"id": want}
	if ids.has("forecast"):
		return {"id": "forecast"}
	for pre in ["place:", "name:", "card:", "respond:", "hq:"]:
		var m := BotWorker.first_id(ids, pre)
		if m != "":
			return {"id": m}
	return {"id": ids[0]}
