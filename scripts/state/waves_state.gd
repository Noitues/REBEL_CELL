class_name WavesState
extends RefCounted
## One Shifting Waves fight (GDD 2). Pure data; the rules are WavesResolver / WavesDamage / WavesGeometry.
## to_dict / from_dict follow docs/design/v2/waves_port/FIXTURES.md exactly; `events` is the last action's log and is
## not part of the dict or the hash.

var node: StringName = &"router"
var has_adjuster: bool = true
var entry_growth: int = 0
## R1 (Genome Core, GDD 11.6 Virus Exploit): every unit enters this many HP down. Saved only when above 0 (the golden fixtures are unchanged).
var entry_wound: int = 0
var run_hp: int = 0
var run_hp_start: int = 0
var turn: int = 1
var ram: int = 0
## Card piles, each kept sorted by card kind (a multiset).
var hand: Array[StringName] = []
var draw_pile: Array[StringName] = []
var discard: Array[StringName] = []
## Tower slices by slice index; slice i faces sector (i + rotation) mod sectors.
var tower: Array[WavesSliceState] = []
var rotation: int = 0
## Ring NOW, +1, +2.
var rings: Array[WavesRingState] = []
## The printed lineup: per wave an Array of {kind: StringName, width: int, sector: int}.
var lineup: Array = []
var next_wave: int = 0
var next_uid: int = 1
## The Adjuster's sector per lash (index lash_count) and the printed step per turn (index turn - 1).
var adjuster_sectors: PackedInt32Array = PackedInt32Array()
var steps: PackedInt32Array = PackedInt32Array()
## The Adjuster as a unit (id 0, width 1); hp 0 / max 0 in a fight without it.
var adjuster: WavesUnitState = WavesUnitState.new()
var lash_count: int = 0
var adjuster_pulled: bool = false
## The pending Twist (ring 1 or 2, +1 / -1); 0 / 0 = none.
var twist_ring: int = 0
var twist_amount: int = 0
var twisted_ids: PackedInt32Array = PackedInt32Array()
## Per slice index: 1 = braced this turn.
var brace: PackedInt32Array = PackedInt32Array()
## Per sector: Scorch burns left.
var scorch: PackedInt32Array = PackedInt32Array()
var turn_rider: bool = false
## This turn's counters.
var dealt: int = 0
var taken: int = 0
var kills: int = 0
var raw: int = 0
var trigger_hits: int = 0
var refunds: int = 0
var refund_kinds: Array[StringName] = []
var challenges: Array[StringName] = []
## The step the last END TURN set (-1 = none).
var set_step: int = -1
var done: bool = false
## The last action's event log (not saved, not hashed).
var events: Array[Dictionary] = []


## A deep copy (the event log is not copied).
func duplicate_state() -> WavesState:
	var s := WavesState.new()
	s.node = node; s.has_adjuster = has_adjuster; s.entry_growth = entry_growth; s.entry_wound = entry_wound
	s.run_hp = run_hp; s.run_hp_start = run_hp_start; s.turn = turn; s.ram = ram
	s.hand = hand.duplicate(); s.draw_pile = draw_pile.duplicate(); s.discard = discard.duplicate()
	for sl in tower:
		s.tower.append(sl.duplicate_slice())
	s.rotation = rotation
	for r in rings:
		s.rings.append(r.duplicate_ring())
	s.lineup = lineup.duplicate(true)
	s.next_wave = next_wave; s.next_uid = next_uid
	s.adjuster_sectors = adjuster_sectors.duplicate(); s.steps = steps.duplicate()
	s.adjuster = adjuster.duplicate_unit(); s.lash_count = lash_count; s.adjuster_pulled = adjuster_pulled
	s.twist_ring = twist_ring; s.twist_amount = twist_amount; s.twisted_ids = twisted_ids.duplicate()
	s.brace = brace.duplicate(); s.scorch = scorch.duplicate(); s.turn_rider = turn_rider
	s.dealt = dealt; s.taken = taken; s.kills = kills; s.raw = raw
	s.trigger_hits = trigger_hits; s.refunds = refunds; s.refund_kinds = refund_kinds.duplicate()
	s.challenges = challenges.duplicate(); s.set_step = set_step; s.done = done
	return s


## Inserts `card` into `pile` keeping it sorted (card kinds compare as strings).
static func insert_sorted(pile: Array[StringName], card: StringName) -> void:
	var i := 0
	while i < pile.size() and String(pile[i]) <= String(card):
		i += 1
	pile.insert(i, card)


## Sorts a card pile by kind.
static func sort_pile(pile: Array[StringName]) -> void:
	pile.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))


## The FIXTURES.md state dict.
func to_dict() -> Dictionary:
	var tw: Array = []
	for sl in tower:
		tw.append(sl.to_dict())
	var rs: Array = []
	for r in rings:
		rs.append(r.to_dict())
	var lu: Array = []
	for wave in lineup:
		var w: Array = []
		for e in wave:
			w.append({"kind": String(e["kind"]), "width": int(e["width"]), "sector": int(e["sector"])})
		lu.append(w)
	var out := {
		"node": String(node), "has_adjuster": has_adjuster, "entry_growth": entry_growth,
		"run_hp": run_hp, "run_hp_start": run_hp_start, "turn": turn, "ram": ram,
		"hand": _names(hand), "draw_pile": _names(draw_pile), "discard": _names(discard),
		"tower": tw, "rotation": rotation, "rings": rs, "lineup": lu,
		"next_wave": next_wave, "next_uid": next_uid,
		"adjuster_sectors": Array(adjuster_sectors), "steps": Array(steps),
		"adjuster": {"hp": adjuster.hp, "max_hp": adjuster.max_hp}, "lash_count": lash_count,
		"adjuster_pulled": adjuster_pulled, "twist_ring": twist_ring, "twist_amount": twist_amount,
		"twisted_ids": Array(twisted_ids), "brace": Array(brace), "scorch": Array(scorch), "turn_rider": turn_rider,
		"dealt": dealt, "taken": taken, "kills": kills, "raw": raw, "trigger_hits": trigger_hits,
		"refunds": refunds, "refund_kinds": _names(refund_kinds), "challenges": _names(challenges),
		"set_step": set_step, "done": done,
	}
	if entry_wound > 0:
		out["entry_wound"] = entry_wound
	return out


## Reads a FIXTURES.md state dict (JSON numbers may arrive as floats; card piles are re-sorted).
static func from_dict(d: Dictionary) -> WavesState:
	var s := WavesState.new()
	s.node = StringName(d["node"]); s.has_adjuster = bool(d["has_adjuster"]); s.entry_growth = int(d["entry_growth"]); s.entry_wound = int(d.get("entry_wound", 0))
	s.run_hp = int(d["run_hp"]); s.run_hp_start = int(d["run_hp_start"]); s.turn = int(d["turn"]); s.ram = int(d["ram"])
	s.hand = _pile(d["hand"]); s.draw_pile = _pile(d["draw_pile"]); s.discard = _pile(d["discard"])
	for td in d["tower"]:
		s.tower.append(WavesSliceState.from_dict(td))
	s.rotation = int(d["rotation"])
	for rd in d["rings"]:
		s.rings.append(WavesRingState.from_dict(rd))
	for wave in d["lineup"]:
		var w: Array = []
		for e in wave:
			w.append({"kind": StringName(e["kind"]), "width": int(e["width"]), "sector": int(e["sector"])})
		s.lineup.append(w)
	s.next_wave = int(d["next_wave"]); s.next_uid = int(d["next_uid"])
	s.adjuster_sectors = _ints(d["adjuster_sectors"]); s.steps = _ints(d["steps"])
	s.adjuster = WavesUnitState.new()
	s.adjuster.id = 0; s.adjuster.kind = WavesRules.ADJUSTER_KIND; s.adjuster.width = 1
	s.adjuster.hp = int(d["adjuster"]["hp"]); s.adjuster.max_hp = int(d["adjuster"]["max_hp"])
	s.lash_count = int(d["lash_count"]); s.adjuster_pulled = bool(d["adjuster_pulled"])
	s.twist_ring = int(d["twist_ring"]); s.twist_amount = int(d["twist_amount"]); s.twisted_ids = _ints(d["twisted_ids"])
	s.brace = _ints(d["brace"]); s.scorch = _ints(d["scorch"]); s.turn_rider = bool(d["turn_rider"])
	s.dealt = int(d["dealt"]); s.taken = int(d["taken"]); s.kills = int(d["kills"]); s.raw = int(d["raw"])
	s.trigger_hits = int(d["trigger_hits"]); s.refunds = int(d["refunds"])
	for k in d["refund_kinds"]:
		s.refund_kinds.append(StringName(k))
	for c in d["challenges"]:
		s.challenges.append(StringName(c))
	s.set_step = int(d["set_step"]); s.done = bool(d["done"])
	return s


## A stable digest of the whole state (sha256 of the key-sorted dict JSON).
func state_hash() -> String:
	return JSON.stringify(to_dict(), "", true).sha256_text()


static func _names(a: Array[StringName]) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	return out


static func _pile(a: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in a:
		out.append(StringName(x))
	sort_pile(out)
	return out


static func _ints(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for x in a:
		out.append(int(x))
	return out
