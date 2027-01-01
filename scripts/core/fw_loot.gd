class_name FwLoot
extends RefCounted
## FWB16 (G1b / G1c): the card offer of a won four-wedge street fight, from the loot table of its enemy (FwLootConfigData).
## Per offered card ONE rarity draw (the breakdown of a normal or an elite / rack fight, `rarity_of`) and ONE weighted card draw over
## the cards of that rarity on the enemy's table (sorted by id, so ties break by id); a rarity with no card left falls to the next lower
## rarity (the same draw), then upward. No card is offered twice in one offer. Both draws come from the stream `rng` it is given (the
## campaign stream: a seeded replay rolls the same offer). GLITCH (J) and uniques (Q) are never on a table (FwLootConfigData.RARITIES).

## The rarity a draw `x` (0 <= x < 1) gives on breakdown `bd`: the first rarity whose running percent passes x * 100; past the end,
## the last rarity with a share.
static func rarity_of(bd: Dictionary, x: float) -> String:
	var a: float = x * 100.0
	for r in FwLootConfigData.RARITIES:
		a -= float(int(bd.get(r, 0)))
		if a < 0.0:
			return r
	for i in range(FwLootConfigData.RARITIES.size() - 1, -1, -1):
		if int(bd.get(FwLootConfigData.RARITIES[i], 0)) > 0:
			return FwLootConfigData.RARITIES[i]
	return FwLootConfigData.RARITIES[0]


## The offer of an `enemy_id` fight (`elite`: an elite or rack node): up to loot.offer_n + `more` distinct card ids, in draw order.
static func roll_offer(rng: ProtoRng, loot: FwLootConfigData, content: FwContent, enemy_id: String, elite: bool, more: int = 0) -> PackedStringArray:
	var pool: Array = loot.pool(content)
	var out: Array = []
	while out.size() < loot.offer_n + more and _slot(rng, loot, content, pool, enemy_id, elite, out):
		pass
	return PackedStringArray(out)


## What a shop has: rolled as an elite's stickers are (a shop's goods were always the richer row), from no enemy's table, so every sticker weighs the same.
static func roll_shop(rng: ProtoRng, content: FwContent) -> PackedStringArray:
	return roll_offer(rng, FwLootConfigData.shipped(), content, "", true)


## One card into `out`: the rarity draw, then the weighted draw over the first rarity that still has a card (lower first, then upward).
static func _slot(rng: ProtoRng, loot: FwLootConfigData, content: FwContent, pool: Array, enemy_id: String, elite: bool, out: Array) -> bool:
	var rk: int = FwLootConfigData.RARITIES.find(rarity_of(loot.breakdown(elite), rng.next_float()))
	var order: Array[int] = []
	for i in range(rk, -1, -1):
		order.append(i)
	for i in range(rk + 1, FwLootConfigData.RARITIES.size()):
		order.append(i)
	var x: float = rng.next_float()
	for i in order:
		var cands: Array = []
		var tot: int = 0
		for k in pool:
			var d: FwCardData = content.cards[k] as FwCardData
			var w: int = loot.weight(enemy_id, String(k))
			if d.rarity == FwLootConfigData.RARITIES[i] and w > 0 and not out.has(k):
				cands.append(k)
				tot += w
		if cands.is_empty():
			continue
		var t: float = x * float(tot)
		for k in cands:
			t -= float(loot.weight(enemy_id, String(k)))
			if t < 0.0:
				out.append(k)
				return true
		out.append(cands[cands.size() - 1])
		return true
	return false
