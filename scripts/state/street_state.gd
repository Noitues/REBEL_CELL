class_name StreetState
extends RefCounted
## One Campaign B street (a site visit): the generated street (page `streetGen` result `sg`), the district it
## belongs to (page `C.D`: tier, seed, visit number, boss / reclaim) and the run on it (page `C.run`: the runner,
## position, run health, unbanked loot, the deck at the last bank). Serializable; every number is copied from the
## config at creation (rule 3).

# --- the generated street (sg) ---
var st: int = 1
var seed: int = 0
var depth: int = 0
## layers[l] = the nodes of layer l + 1, by index.
var layers: Array = []
var places: PackedStringArray = PackedStringArray()

# --- the district (C.D) ---
var d_st: int = 1
var d_seed: int = 0
var street_no: int = 0
var boss: bool = false
var reclaim: bool = false
var patrol: bool = false
var site_id: String = ""
var name: String = ""
## Held segments by type of every banked fight of this visit (page `D.fights[].held`, for overCap).
var d_fights: Array[Dictionary] = []
## The current node id (page `D.cur`), -1 = none.
var cur: int = -1

# --- the run (C.run) ---
var op: int = 0
var pos: int = -1
var path: Array[int] = []
var unb_credits: int = 0
## Unbanked fight records (page `R.unb.fights`).
var unb_fights: Array[Dictionary] = []
var deck0: Array[TakeoverCardState] = []
var racks: int = 0
var done: bool = false
var dead: bool = false
var banked: Array[int] = []
var max_hp: int = 0
var hp: int = 0
## The full integrity of the runner's fights on this street (`FwSeamConfigData.health_counts`); 0 = that of everybody. Not in the digest.
var integrity_full: int = 0
## Run health on entering each layer (page `R.hpAt`): layer -> health.
var hp_at: Dictionary = {}
var fight_n: int = 0
var rack_healed: int = 0
var mid_taken: bool = false
## SY31 (G4, page `nrLedger` `C.run.fi`, lever implFree2): the free implants of this netrun, 1 once an event / stash (`fi_s`) or the final boss (`fi_b`)
## offered one. Not in the digest: a save replays its moves, and a replay rebuilds it.
var fi_s: int = 0
var fi_b: int = 0
## SY35 (PGA2 Q3, page `C.run.skipEn`): the energy DEEP WELL banked from a skipped payload reward for the next fight of this street.
var skip_en: int = 0
var lost_cr: int = 0
var banked_cr: int = 0


## The node with id `id`, or null.
func node(id: int) -> StreetNodeState:
	for L in layers:
		for n in L:
			if (n as StreetNodeState).id == id:
				return n
	return null


## Every node, layer by layer.
func nodes() -> Array[StreetNodeState]:
	var out: Array[StreetNodeState] = []
	for L in layers:
		for n in L:
			out.append(n)
	return out


## Page `nextNodes(C)`: the first layer before the first step, else the links of the current node (in link order).
func next_nodes() -> Array[StreetNodeState]:
	var out: Array[StreetNodeState] = []
	if pos < 0:
		for n in layers[0]:
			out.append(n)
		return out
	var n0: StreetNodeState = node(pos)
	if n0 == null:
		return out
	for id in n0.links:
		out.append(node(id))
	return out


## The street in the fixture form {st, seed, depth, places, layers: [[node digest]]}.
func street_digest() -> Dictionary:
	var ls: Array = []
	for L in layers:
		var row: Array = []
		for n in L:
			row.append((n as StreetNodeState).digest())
		ls.append(row)
	return {"st": st, "seed": seed, "depth": depth, "places": Array(places), "layers": ls}


## The run in the fixture form (page `runOut`).
func run_digest() -> Dictionary:
	var bk: Array = []
	for b in banked:
		bk.append(str(b))
	IdSort.sort_ids(bk)
	var ha: Dictionary = {}
	var keys: Array = hp_at.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		ha[str(k)] = hp_at[k]
	var d0: Array = []
	for c in deck0:
		d0.append(c.tag())
	return {"pos": pos if pos >= 0 else null, "path": path.duplicate(), "hp": hp, "max_hp": max_hp, "unb_credits": unb_credits,
		"unb_fights": unb_fights.size(), "unb_held": _held_list(), "racks": racks, "done": done, "dead": dead, "banked": bk, "fight_n": fight_n, "hp_at": ha,
		"deck0": d0, "no": street_no, "op": op}


func _held_list() -> Array:
	var out: Array = []
	for f in unb_fights:
		var h: Dictionary = f.get("held", {})
		var ks: Array = h.keys()
		IdSort.sort_ids(ks)
		var row: Dictionary = {}
		for k in ks:
			row[k] = h[k]
		out.append(row)
	return out


## Loads the run fields from the fixture form (a street resumed after a raid interlude).
func load_run(r: Dictionary) -> void:
	pos = int(r["pos"]) if r["pos"] != null else -1
	cur = pos
	path.clear()
	for p in r["path"]:
		path.append(int(p))
	hp = int(r["hp"])
	max_hp = int(r["max_hp"])
	unb_credits = int(r["unb_credits"])
	unb_fights.clear()
	for h in r.get("unb_held", []):
		var held: Dictionary = {}
		for k in (h as Dictionary).keys():
			held[String(k)] = int(h[k])
		unb_fights.append({"held": held})
	racks = int(r["racks"])
	done = bool(r["done"])
	dead = bool(r["dead"])
	banked.clear()
	for b in r["banked"]:
		banked.append(int(b))
	fight_n = int(r["fight_n"])
	hp_at.clear()
	for k in (r["hp_at"] as Dictionary).keys():
		hp_at[int(k)] = int(r["hp_at"][k])
	deck0 = BOperativeState.cards_from_tags(r["deck0"])
	street_no = int(r["no"])
	op = int(r["op"])


## A street from the fixture form (a resumed street: the layers are read, not generated).
static func from_street_digest(d: Dictionary) -> StreetState:
	var s := StreetState.new()
	s.st = int(d["st"])
	s.seed = int(d["seed"])
	s.depth = int(d["depth"])
	s.places = PackedStringArray(d["places"])
	var li: int = 0
	for L in d["layers"]:
		var row: Array = []
		var i: int = 0
		for nd in L:
			row.append(StreetNodeState.from_digest(String(nd), li + 1, i, s.places[li] if li < s.places.size() else ""))
			i += 1
		s.layers.append(row)
		li += 1
	return s
