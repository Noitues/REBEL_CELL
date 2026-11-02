class_name LootDefault
extends BotWorker
## BOT2: the rewards and loot pages (BOT1's heuristic). Open the offer, take the first item, but SKIP a card once the deck is over
## DECK_CAP cards. Tool knob, not game tuning.

const DECK_CAP := 22


func screens() -> PackedStringArray:
	return PackedStringArray(["rewards", "loot"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	if String(listing.get("screen", "")) == "rewards":
		var o := BotWorker.first_id(ids, "open:")
		return {"id": o if o != "" else "proceed"}
	var take := BotWorker.first_id(ids, "take:")
	if take == "":
		return {"id": "skip"}
	var s := RunManager.netrun
	if s != null and s.run.operative.deck.size() > DECK_CAP:
		var offer: Dictionary = s.run.pending_rewards[0] if not s.run.pending_rewards.is_empty() else {}
		if String(offer.get("kind", "")) == "card":
			return {"id": "skip"}
	return {"id": take}
