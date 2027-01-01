class_name WorldFxRaidCues
extends RefCounted
## FX3-D: which world-space effects a raid playback tick plays, read from the round's record (the resolver's `rev`:
## frames, kills, breaches, snipes) as data. Pure and deterministic: the same round gives the same cues, in a fixed
## order (family, event, then unit / cell id), each with a seed of its own (round, tick, event, id), so a replay shows
## the same bursts. The view's seam (FX3_D_seams.patch) maps the cells to the city and plays them, and holds its
## playback clock for `hold_of` (a kill's hit-stop).
##
## A cue: {family (StringName), event (StringName), cell (int; -1 = the core), from_cell (int; a shot's shooter, else
## -1), to_cs (Array of crew short ids a snipe aims at), id (int: the unit / wall's), seed (int)}.

const FAMILY_KILL := &"world_kill_burst"
const FAMILY_SPAWN := &"world_spawn_tracer"
const CORE := -1
## The record's word for a snipe aimed at a decoy (RaidRoundResolver: "DECOY@<cell>").
const DECOY_TAG := "DECOY@"


## The cues of frame `i` of round record `rev` (what changed from frame i - 1; frame 0 spawns what it shows).
static func of_tick(rev: Dictionary, i: int) -> Array:
	var frames: Array = rev.get("frames", [])
	if i < 0 or i >= frames.size():
		return []
	var fr: Dictionary = frames[i]
	var prev: Dictionary = frames[i - 1] if i > 0 else {}
	var t: int = int(fr.get("t", i))
	var rnd: int = int(rev.get("round", 0))
	var out: Array = []
	var was: Dictionary = {}
	for u in prev.get("units", []):
		was[int(u["id"])] = u
	var cells: Dictionary = {}
	for u in fr.get("units", []):
		var id: int = int(u["id"])
		cells[id] = int(u["cell"])
		if not was.has(id):
			out.append(_cue(FAMILY_SPAWN, WorldSpawnTracer.ENEMY_SPAWN, int(u["cell"]), id, rnd, t))
			continue
		var p: Dictionary = was[id]
		if int(u["hp"]) < int(p["hp"]):
			out.append(_cue(FAMILY_SPAWN, WorldSpawnTracer.HIT_RING, int(u["cell"]), id, rnd, t))
		elif _gained(String(p.get("st", "")), String(u.get("st", ""))):
			out.append(_cue(FAMILY_SPAWN, WorldSpawnTracer.UNIT_STATUS, int(u["cell"]), id, rnd, t))
	for k in rev.get("kills", []):
		if int(k["tick"]) == t:
			out.append(_cue(FAMILY_KILL, WorldKillBurst.UNIT_KILL, int(k["cell"]), int(k["id"]), rnd, t))
	for b in rev.get("breaches", []):
		if int(b["tick"]) == t:
			out.append(_cue(FAMILY_KILL, WorldKillBurst.BREACH, CORE, int(b["id"]), rnd, t))
	var walls0: Dictionary = {}
	for w in prev.get("walls", []):
		walls0[int(w["cell"])] = int(w["hp"])
	for w in fr.get("walls", []):
		var c: int = int(w["cell"])
		if walls0.has(c) and int(w["hp"]) < int(walls0[c]):
			var ev: StringName = WorldKillBurst.BARRICADE_BROKEN if int(w["hp"]) <= 0 else WorldSpawnTracer.BARRICADE_DAMAGE
			out.append(_cue(FAMILY_KILL if int(w["hp"]) <= 0 else FAMILY_SPAWN, ev, c, c, rnd, t))
	for s in rev.get("snipes", []):
		if int(s["t"]) != t:
			continue
		var id: int = shooter_id(String(s.get("u", "")))
		var q: Dictionary = _cue(FAMILY_SPAWN, WorldSpawnTracer.ENEMY_SNIPE, -1, id, rnd, t)
		q["from_cell"] = int(cells.get(id, (was.get(id, {}) as Dictionary).get("cell", -1)))
		var at: String = String(s.get("at", ""))
		if at.begins_with(DECOY_TAG):
			q["to_cs"] = []
			q["decoy"] = at.substr(DECOY_TAG.length())
		else:
			q["to_cs"] = Array(at.split("+", false))
		out.append(q)
	out.sort_custom(_before)
	return _capped(out)


## The unit id in a snipe record's shooter word ("<name> #<id>"; -1 when it has none).
static func shooter_id(word: String) -> int:
	var at: int = word.rfind("#")
	return int(word.substr(at + 1)) if at >= 0 and word.substr(at + 1).is_valid_int() else -1


## The playback hit-stop the cues ask for (s, real): the longest of theirs (WorldFxPlan.hitstop_of).
static func hold_of(cues: Array) -> float:
	var m: float = 0.0
	for q in cues:
		var fam: WorldFxFamilyData = family(StringName(q["family"]))
		if fam != null:
			m = maxf(m, WorldFxPlan.hitstop_of(fam, fam.option_data(), StringName(q["event"])))
	return m


## The family config named `id`.
static func family(id: StringName) -> WorldFxFamilyData:
	match id:
		FAMILY_KILL:
			return WorldKillBurst.config()
		FAMILY_SPAWN:
			return WorldSpawnTracer.config()
	return null


static func _cue(fam: StringName, ev: StringName, cell: int, id: int, rnd: int, t: int) -> Dictionary:
	return {"family": fam, "event": ev, "cell": cell, "from_cell": -1, "to_cs": [], "id": id,
		"seed": hash([rnd, t, String(ev), id])}


static func _gained(before: String, now: String) -> bool:
	for ch in now:
		if not before.contains(ch):
			return true
	return false


static func _before(a: Dictionary, b: Dictionary) -> bool:
	if a["family"] != b["family"]:
		return String(a["family"]) < String(b["family"])
	if a["event"] != b["event"]:
		return String(a["event"]) < String(b["event"])
	return int(a["id"]) < int(b["id"])


## At most the family's `max_per_tick` cues of each event (0 = all): a crowded tick keeps its first ones by id.
static func _capped(cues: Array) -> Array:
	var out: Array = []
	var n: Dictionary = {}
	for q in cues:
		var fam: WorldFxFamilyData = family(StringName(q["family"]))
		var cap: int = fam.max_per_tick if fam != null else 0
		var key: String = String(q["event"])
		n[key] = int(n.get(key, 0)) + 1
		if cap <= 0 or int(n[key]) <= cap:
			out.append(q)
	return out
