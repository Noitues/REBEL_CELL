class_name BOfferRowData
extends BContentData
## SY32 (prototype C8, offer_table.json `rows`): one row of the reward offer table, fight type x netrun tier -> whole percents of
## common / uncommon / rare / epic / unique (sum 100). `tier` is "1", "2", "3" or "HQ". `rich` says the offer is rich (RIG / POWER cards
## allowed). The table's `measured_old` column (what the old per-card weights handed out) is documentation and is not imported.

const TYPES: PackedStringArray = ["normal", "patrol", "elite", "rack_mid", "rack_final", "supply"]
const TIERS: PackedStringArray = ["1", "2", "3", "HQ"]

@export var type: String = ""
@export var tier: String = ""
@export var common: int = 0
@export var uncommon: int = 0
@export var rare: int = 0
@export var epic: int = 0
@export var unique: int = 0
@export var rich: bool = false


func kind_name() -> String:
	return "offer_row"


## The five percents in rarity order (common, uncommon, rare, epic, unique).
func percents() -> PackedInt32Array:
	return PackedInt32Array([common, uncommon, rare, epic, unique])


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not TYPES.has(type):
		errors.append("Offer row %s: unknown fight type '%s'." % [id, type])
	if not TIERS.has(tier):
		errors.append("Offer row %s: unknown tier '%s'." % [id, tier])
	for p in percents():
		if p < 0:
			errors.append("Offer row %s: a negative percent." % id)
	if common + uncommon + rare + epic + unique != 100:
		errors.append("Offer row %s: the percents sum to %d, not 100." % [id, common + uncommon + rare + epic + unique])
	return errors
