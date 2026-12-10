class_name FwLootConfigData
extends Resource
## FWB16 (G1b / G1c, designer 2026-12-08, OVERNIGHT defaults): the loot tables of the four-wedge street fights (hand-made,
## content/config/fw_loot_config.tres). A won four-wedge fight pays its card offer from the table of its enemy: the rarity of each
## offered card is rolled first from a percent breakdown (normal fight or elite / rack fight), then a weighted card of that rarity.
## Tuning is data only: a row of `tables` lists the weights of one enemy's cards; a card the row does not name weighs `default_weight`
## (so an empty row = the whole offerable pool at the same weight); a weight of 0 takes the card off that enemy's table.
## Read-only at runtime (rule 3).

const CONFIG_PATH: String = "res://content/config/fw_loot_config.tres"
## The card rarities a loot table pays, lowest first (the fallback order: the next lower rarity, then upward). Q (unique) and J (GLITCH)
## never come from a loot table.
const RARITIES: Array[String] = ["C", "U", "R"]

## Percent breakdown of the offered cards' rarity for a normal fight: {"C": n, "U": n, "R": n} (sums to 100).
@export var rarity_normal: Dictionary = {"C": 60, "U": 30, "R": 10}
## The same for an elite or rack fight (G1c: better odds).
@export var rarity_elite: Dictionary = {"C": 30, "U": 45, "R": 25}
## The weight of a card a row does not name.
@export var default_weight: int = 1
## The implants an elite or rack fight offers on top of its cards (G1c: one; the offer is taken or skipped like any implant offer).
@export var elite_implants: int = 1
## Cards in one offer (distinct).
@export var offer_n: int = 3
## enemy export id -> {card id: weight}. An enemy without a row (or an empty one) pays the default pool.
@export var tables: Dictionary = {}


static func shipped() -> FwLootConfigData:
	return load(CONFIG_PATH) as FwLootConfigData


## The percent breakdown of a fight (`elite` = an elite or rack node).
func breakdown(elite: bool) -> Dictionary:
	return rarity_elite if elite else rarity_normal


## The offerable pool of `content`: every card of a table rarity that is not a status, sorted by id.
func pool(content: FwContent) -> Array:
	var out: Array = []
	for k in content.cards.keys():
		var d: FwCardData = content.cards[k] as FwCardData
		if d != null and RARITIES.has(d.rarity) and not d.is_status:
			out.append(String(k))
	IdSort.sort_ids(out)
	return out


## The weight of card `k` on the table of `enemy_id`.
func weight(enemy_id: String, k: String) -> int:
	var row: Dictionary = tables.get(enemy_id, {})
	return int(row.get(k, default_weight))


## Errors of the resource alone (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for pair in [["rarity_normal", rarity_normal], ["rarity_elite", rarity_elite]]:
		var sum: int = 0
		for r in (pair[1] as Dictionary).keys():
			if not RARITIES.has(String(r)):
				out.append("%s: rarity '%s' is not one of %s" % [pair[0], r, RARITIES])
			if int((pair[1] as Dictionary)[r]) < 0:
				out.append("%s: '%s' is below 0" % [pair[0], r])
			sum += int((pair[1] as Dictionary)[r])
		if sum != 100:
			out.append("%s sums to %d, not 100" % [pair[0], sum])
	if default_weight < 0:
		out.append("default_weight is below 0")
	if elite_implants < 0:
		out.append("elite_implants is below 0")
	if offer_n < 1:
		out.append("offer_n is below 1")
	return out


## Errors against the four-wedge `content` too (empty = valid): a row names a known enemy and offerable cards, and every enemy has
## at least one card at a positive weight in each rarity the breakdowns pay.
func check(content: FwContent) -> PackedStringArray:
	var out: PackedStringArray = validate()
	var p: Array = pool(content)
	for e in tables.keys():
		if not content.enemies.has(String(e)):
			out.append("tables: enemy '%s' is not in the four-wedge content" % e)
		for k in (tables[e] as Dictionary).keys():
			if not p.has(String(k)):
				out.append("tables[%s]: '%s' is not an offerable card" % [e, k])
			if int((tables[e] as Dictionary)[k]) < 0:
				out.append("tables[%s]: '%s' weighs below 0" % [e, k])
	for e in content.enemies.keys():
		if (content.enemies[e] as FwEnemyData).guide or (content.enemies[e] as FwEnemyData).boss != "":
			continue   # v25: the guided fight pays no reward; v26: the HQ boss has its own payout (the port's)
		var any: bool = false
		for k in p:
			if weight(String(e), String(k)) > 0:
				any = true
		if not any:
			out.append("enemy '%s' has no card on its table" % e)
	return out
