class_name BRaidPlaceModel
extends RefCounted
## Raid placement adapter (S8c): the ONE place the raid screen asks the rules where a piece may go and why not. The
## view holds a piece id ("w:ID" a weapon, "d:ID" a device, "o:ID" an operative when the raid does not dock), asks
## `slots` (cells lit while it is held), `targets` (legal now), `why` (the refusal of one cell, in the rules' words)
## and `move_for` (the move id to emit). v40 docks weapons on sockets (RaidDock); v42 route slots (SY4b, slotRule 1):
## every street cell near a post is a slot, one piece per slot, and a held street device lights the same slots (the
## ones a weapon holds too, refused as `slot_piece`). Read only: it never changes the raid state.

const WEAPON := "w"
const DEVICE := "d"
const OPERATIVE := "o"

var s: BRaidState = null
var k: RaidContent = null
var _acts: RaidActs = null


## A model over raid state `p_s` (read only) and content `p_k`.
static func make(p_s: BRaidState, p_k: RaidContent) -> BRaidPlaceModel:
	var m := BRaidPlaceModel.new()
	m.s = p_s
	m.k = p_k
	m._acts = RaidActs.make(p_s, p_k)
	return m


## True when weapons dock on slots near a fixed post (v40 dockRule 1); false = operatives are placed (v39).
func dock_on() -> bool:
	return RaidDock.on(s)


## True while the raid takes planning moves.
func planning() -> bool:
	return s.d.get("result") == null and String(s.d.get("phase", "")) == "plan"


## The fielded operatives as posts: [{oid, cs, cls, cell}] in roster order (cell -1 = benched).
func posts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in s.d["ops"]:
		out.append({"oid": int(o["id"]), "cs": String(o["cs"]), "cls": String(o.get("cls", "")),
			"cell": int(o["spot"]) if o.get("spot") != null else -1})
	return out


## Every piece the player may move now: weapons in hand of fielded operatives (dock on), else the operatives; plus
## the devices in the inventory or on the map. [{id, kind, ref, owner, key, at}] (at -1 = not placed).
func pieces() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dock_on():
		for o in s.d["ops"]:
			for w in _acts.in_hand(o):
				out.append({"id": "%s:%d" % [WEAPON, int(w["id"])], "kind": WEAPON, "ref": int(w["id"]), "owner": int(o["id"]),
					"key": String(w["k"]), "st": int(w.get("st", 1)), "at": int(w["sock"]) if w.get("sock") != null else -1})
	else:
		for o in s.d["ops"]:
			out.append({"id": "%s:%d" % [OPERATIVE, int(o["id"])], "kind": OPERATIVE, "ref": int(o["id"]), "owner": int(o["id"]),
				"key": String(o.get("cls", "")), "st": 0, "at": int(o["spot"]) if o.get("spot") != null else -1})
	for d in s.d.get("dinv", []):
		out.append({"id": "%s:%d" % [DEVICE, int(d["id"])], "kind": DEVICE, "ref": int(d["id"]), "owner": -1,
			"key": String(d["k"]), "st": 0, "at": -1})
	for d in s.d.get("dev", []):
		out.append({"id": "%s:%d" % [DEVICE, int(d["id"])], "kind": DEVICE, "ref": int(d["id"]), "owner": -1,
			"key": String(d["k"]), "st": 0, "at": int(d["cell"])})
	return out


## RAIDUX1: the ids ("w:ID") of the weapons of fielded operatives that sit on no slot (an undocked weapon does not fire),
## ascending by weapon id. Empty when weapons do not dock.
func undocked() -> Array[String]:
	var ids: Array[int] = []
	var fielded: Dictionary = {}
	for o in s.d["ops"]:
		if o.get("spot") != null:
			fielded[int(o["id"])] = true
	for p in pieces():
		if String(p["kind"]) == WEAPON and int(p["at"]) < 0 and fielded.has(int(p["owner"])):
			ids.append(int(p["ref"]))
	IdSort.sort_ids(ids)
	var out: Array[String] = []
	for i in ids:
		out.append("%s:%d" % [WEAPON, i])
	return out


## The piece record of `pid` ({} = none).
func piece(pid: String) -> Dictionary:
	for p in pieces():
		if String(p["id"]) == pid:
			return p
	return {}


## The cells lit while `pid` is held: the owner's sockets (dock on), else the legal cells.
func slots(pid: String) -> Array[int]:
	var p: Dictionary = piece(pid)
	var out: Array[int] = []
	if p.is_empty():
		return out
	if String(p["kind"]) == WEAPON:
		var o: Variant = _op(int(p["owner"]))
		if o != null:
			for c in RaidDock.sockets_of(s, o):
				out.append(int(c))
		return out
	if String(p["kind"]) == DEVICE and RaidDock.slot_piece(s, k, String(p["key"])):
		# v42 route slots (page renderMap): a held street device lights every post's slots that take it now, plus the
		# slots a weapon holds (shown as refused: one piece per slot)
		var seen: Dictionary = {}
		for o in s.d["ops"]:
			for c in RaidDock.sockets_of(s, o):
				if seen.has(c):
					continue
				seen[c] = true
				if RaidDock.slot_wpn_at(s, k, int(c), String(p["key"])) != null or why(pid, int(c)).is_empty():
					out.append(int(c))
		out.sort_custom(func(a: int, b: int) -> bool: return a < b)  # cell numbers, ascending
		return out
	return targets(pid)


## The cells `pid` may go to now (ascending).
func targets(pid: String) -> Array[int]:
	var out: Array[int] = []
	if not planning():
		return out
	for c in s.grid.cells.size():
		if why(pid, c).is_empty():
			out.append(c)
	return out


## Why `pid` may not go to cell `c`: {} = legal, else {why, short, text} in the rules' words.
func why(pid: String, c: int) -> Dictionary:
	var p: Dictionary = piece(pid)
	if p.is_empty():
		return {"why": "no_such_thing", "short": "no piece", "text": "No such piece."}
	match String(p["kind"]):
		WEAPON:
			var r: Dictionary = RaidDock.why_dock(s, k, int(p["ref"]), c)
			return r
		DEVICE:
			var wd: Variant = RaidPlacement.why_dev(s, k, int(p["ref"]), c)
			if wd == null:
				return {}
			if RaidDock.slot_wpn_at(s, k, c, String(p["key"])) != null:
				# v42: the slot holds a weapon (page "weapon here"); the sentence is the rules' first reason
				return {"why": RaidDock.WHY_SLOT_PIECE, "short": "weapon here", "text": String(wd)}
			return {"why": RaidPlan.WHY_RULE, "short": "", "text": String(wd)}
		OPERATIVE:
			var wo: Variant = RaidPlacement.why_place(s, k, int(p["ref"]), c)
			return {} if wo == null else {"why": RaidPlan.WHY_RULE, "short": "", "text": String(wo)}
	return {"why": "no_such_thing", "short": "", "text": ""}


## v50 supOverride: true when the held weapon `pid` (a defender's) may go to cell `c` by sending back the supporter's
## weapon docked there (page "replace support").
func replaces_support(pid: String, c: int) -> bool:
	var p: Dictionary = piece(pid)
	if String(p.get("kind", "")) != WEAPON or not why(pid, c).is_empty():
		return false
	var w: Variant = RaidDock._w(s, int(p["ref"]))
	return w is Dictionary and not RaidDock.dock_disp(s, w, c).is_empty()


## The move that puts `pid` on cell `c` (the session checks it again).
func move_for(pid: String, c: int) -> String:
	var p: Dictionary = piece(pid)
	match String(p.get("kind", "")):
		WEAPON:
			return "dock:%d@%d" % [int(p["ref"]), c]
		DEVICE:
			return "dplace:%d@%d" % [int(p["ref"]), c]
		OPERATIVE:
			return "place:%d@%d" % [int(p["ref"]), c]
	return ""


## The move that takes `pid` off the map ("" = it is not on the map).
func lift_move(pid: String) -> String:
	var p: Dictionary = piece(pid)
	if p.is_empty() or int(p["at"]) < 0:
		return ""
	match String(p["kind"]):
		WEAPON:
			return "undock:%d" % int(p["ref"])
		DEVICE:
			return "dpick:%d" % int(p["ref"])
		OPERATIVE:
			return "bench:%d" % int(p["ref"])
	return ""


## The placed piece on cell `c` ("" = none; a weapon before a device).
func piece_at(c: int) -> String:
	for p in pieces():
		if int(p["at"]) == c:
			return String(p["id"])
	return ""


## The reach a held weapon shows: {center, r} (a Chebyshev square round the owner's post), {} for other pieces.
func radius(pid: String) -> Dictionary:
	var p: Dictionary = piece(pid)
	if p.is_empty() or String(p["kind"]) != WEAPON:
		return {}
	var o: Variant = _op(int(p["owner"]))
	if o == null or o.get("spot") == null:
		return {}
	return {"center": int(o["spot"]), "r": s.lv.dock_radius_hq if s.lv.dock_hq != 0 else s.lv.dock_radius}


## True when the held weapon's dock radius limits something: some route (street) cell is not among its post's slots
## (art set 8 `radius_limits`, B-104 #3). In the PURGE every route cell is a slot for every post: no ring.
func radius_limits(pid: String) -> bool:
	if radius(pid).is_empty():
		return false
	var have: Dictionary = {}
	for c in slots(pid):
		have[c] = true
	for cl in s.grid.cells:
		if cl.road and not cl.hq and cl.entry < 0 and not have.has(cl.id):
			return true
	return false


## The shot of `pid` (a weapon, or an operative's first act): {cell, rng, shape} ({} = it does not fire), from
## `at` when given (a hovered slot), else from where it is.
func act_of(pid: String, at: int = -1) -> Dictionary:
	var p: Dictionary = piece(pid)
	if p.is_empty() or String(p["kind"]) == DEVICE:
		return {}
	var A: RaidActs = _acts
	var o: Variant = _op(int(p["owner"]))
	if at >= 0 and String(p["kind"]) == WEAPON:
		# The shot as if docked on `at` (an undocked weapon does not fire): the same rules on a copy.
		var cp: BRaidState = s.clone()
		for w in cp.d["wpns"]:
			if int(w["id"]) == int(p["ref"]):
				w["sock"] = at
		A = RaidActs.make(cp, k)
		o = null
		for x in cp.d["ops"]:
			if int(x["id"]) == int(p["owner"]):
				o = x
	if o == null:
		return {}
	var F: Array = A.fielded()
	var calc: Dictionary = A.op_calc(o, F, A.team_of(F))
	for a in calc.get("list", []):
		var hit: bool = String(p["kind"]) == OPERATIVE or (a.get("wid") != null and int(a["wid"]) == int(p["ref"]))
		if hit:
			var c: Variant = at if at >= 0 else a.get("cell")
			if c == null:
				return {}
			return {"cell": int(c), "rng": int(a.get("rng", 0)), "shape": String(a.get("shape", ""))}
	return {}


## PTT2 (wheel2 RELAY): the reach of a placed device that reaches (a kind whose config has a `<kind>_reach` lever): {cell, rng, shape, relay} with
## the relayed extra (RaidActs.g1_relay) already in `rng`; {} for another piece or a device without a reach.
func device_reach(pid: String) -> Dictionary:
	var p: Dictionary = piece(pid)
	if p.is_empty() or String(p["kind"]) != DEVICE or int(p["at"]) < 0:
		return {}
	# SV1: the reach lever of a device kind is "<kind id lowercased>_reach" in the raid config (content): no kind named here
	var base: int = int(s.lv.get(String(p["key"]).to_lower() + "_reach")) if String(p["key"]).to_lower() + "_reach" in s.lv else 0
	if base <= 0:
		return {}
	for d in s.d.get("dev", []):
		if int(d["id"]) == int(p["ref"]):
			var relay: int = _acts.g1_relay(d)
			return {"cell": int(d["cell"]), "rng": base + relay, "shape": "", "relay": relay}
	return {}


## The cells a shot {cell, rng, shape} covers (ascending).
func reach_cells(act: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if act.is_empty():
		return out
	for c in s.grid.cells.size():
		if s.grid.in_shape(int(act["cell"]), c, int(act["rng"]), String(act["shape"])):
			out.append(c)
	return out


func _op(oid: int) -> Variant:
	for o in s.d["ops"]:
		if int(o["id"]) == oid:
			return o
	return null
