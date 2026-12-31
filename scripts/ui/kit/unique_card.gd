class_name UniqueCard
extends RefCounted
## A unique as the four-wedge fight plays it: the campaign's deck holds it under its old id (U_ECHO), the fight has its own card, rule and price for it.

## The fight's row of the unique `id`; null for any other sticker, and while netruns are fought the old way.
static func perk_of(id: String) -> FwPerkData:
	if FwSeamConfigData.shipped().netrun_fight != FwSeamConfigData.FIGHT_FOUR_WEDGE:
		return null
	var row := FwContent.shared().perks.get(id) as FwPerkData
	return row if row != null and row.kind == "UNIQUE" else null


## The id of the card the fight puts in the deck for the unique `id`; "" for any other.
static func card_of(id: String) -> String:
	var row := perk_of(id)
	return row.card if row != null else ""


## What the unique `id` does and what it costs its holder; "" for any other.
static func text_of(id: String) -> String:
	var row := perk_of(id)
	return "%s COST: %s" % [row.line, row.cost_line] if row != null else ""
