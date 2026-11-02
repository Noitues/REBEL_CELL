class_name WorkshopDefault
extends BotWorker
## BOT2: the WORKSHOP and MAINFRAME rooms (BOT1's heuristic). WORKSHOP: buy the first purchase listed (BUY) or leave; MAINFRAME is
## left. Tool knob, not game tuning.

const BUY := true


func screens() -> PackedStringArray:
	return PackedStringArray(["workshop", "mainframe"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	if String(listing.get("screen", "")) == "mainframe":
		return {"id": "leave"}
	var b := BotWorker.first_id(BotWorker.ids_of(listing), "buy:")
	return {"id": b if b != "" and BUY else "leave"}
