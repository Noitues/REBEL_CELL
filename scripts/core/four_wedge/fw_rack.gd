class_name FwRack
extends RefCounted
## FWB38 (engine v27, ENGINE_ORDER.md section M): which street-end rack a street gets. The set of five racks is shuffled once by the campaign
## seed with the engine's own generator (`FwRng`, the same one a fight uses); street `n` (0-based) ends in `order[n % 5]`. Pure: no state.


## The rack order of campaign seed `camp_seed`: the export's `rackOrder(seed)`. The generator starts at (max(1, seed) * rack_mul) as an
## int32; the set (engine order, `FwConfigData.racks`) is shuffled Fisher-Yates from the end.
static func order(camp_seed: int, cfg: FwConfigData) -> PackedStringArray:
	var word: int = (maxi(1, camp_seed) * cfg.rack_mul) & FwRng.MASK
	var signed_state: int = word - FwRng.WORD if word >= FwRng.HALF else word
	var rng: FwRng = FwRng.from_state(signed_state, cfg)
	var a: Array = Array(cfg.racks)
	rng.shuffle(a)
	return PackedStringArray(a)


## The rack the street numbered `street_n` (0-based) of campaign seed `camp_seed` ends in.
static func of_street(camp_seed: int, street_n: int, cfg: FwConfigData) -> String:
	var o: PackedStringArray = order(camp_seed, cfg)
	return o[maxi(0, street_n) % o.size()]
