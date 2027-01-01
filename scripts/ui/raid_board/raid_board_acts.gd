class_name RaidBoardActs
extends RefCounted
## What the raid's machines do when something happens to them, as acts by name: a list of poses over time on their joints (RaidBoardRig says what a
## pose can say). An act begins in whatever pose the machine is in and ends in one that can stay; while it stays there the machine pulls now and
## then and rests between. No clock in here: whoever asks says how long ago (less than 0: how soon) it struck. The poses are in one file for each
## set of traps, joined in TABLE.
##
## An act: {"keys": [[seconds, ease, pose], ...], "pull": {"every", "takes", "pose"}, "breath": pose, "late": seconds}.
##   keys    the first says only when it begins; what the second does not name goes back to 0, later ones keep what they do not name
##   pull    now and then (every so many seconds, for so long) this much more, never twice the same
##   breath  this much to and fro, slowly
##   heaves  when it pulls at what holds it (seconds): whoever draws that may stretch it
##   vary    this one or that one so much more or less so, from the blow on
##   settles the machine is down and still for the first time (seconds from the blow): a name may come
##   or      acts that others of its kind do instead: they take turns by their number
##   late    up to so many seconds later for this one or that one, after the blow

const TABLE: Array[Dictionary] = [RaidBoardActsHold.ACTS, RaidBoardActsPlay.ACTS]
## Acts of any kind: it stops; what held it lets go; it goes on.
const STOP := "STOP"
const FREE := "FREE"
const GO := "GO"
const HELD := "HELD"
const ALL := 1000.0
const BREATH_SECONDS := 3.4
## A pull is this strong at least (share), and starts this much of its time late at most.
const PULL_LEAST := 0.55
const PULL_LATE := 0.45
const VARY_IN := 0.5


## The name of the act of a machine of `kind` that `what` happens to: its own, else the one of any hold; "" when it does nothing.
static func named(kind: String, what: String, id: int = 0) -> String:
	for key: String in ["%s_%s" % [kind, what], what]:
		if not of(key).is_empty():
			var n := posmod(id, (of(key).get("or", []) as Array).size() + 1)
			return key if n == 0 else String(of(key)["or"][n - 1])
	return ""


static func of(key: String) -> Dictionary:
	for t in TABLE:
		if t.has(key):
			return t[key]
	return {}


## When act `key` begins, in seconds from the blow.
static func begins(key: String) -> float:
	return float(of(key)["keys"][0][0])


## The moments (seconds from the blow) in which act `key` pulls at what holds the machine.
static func heaves(key: String) -> Array:
	return of(key).get("heaves", [])


## When it has come to its end pose, for machine `id`.
static func ends(key: String, id: int = 0) -> float:
	return _at(of(key), (of(key)["keys"] as Array).size() - 1, id)


## The pose machine `id` ends in: all there is to see with reduce motion.
static func end_pose(key: String, id: int) -> Dictionary:
	return _keyed(of(key), ALL, {}, id)


## The pose of machine `id` at `t` seconds of act `key`, which it began in pose `from`.
static func pose(key: String, t: float, from: Dictionary, id: int) -> Dictionary:
	var a := of(key)
	if a.is_empty():
		return {}
	var out := _keyed(a, t, from, id)
	var since := t - ends(key, id)
	if since <= 0.0:
		return out
	if a.has("breath"):
		_add(out, a["breath"], sin((since / BREATH_SECONDS + RaidBoardEffects.luck(id + 3)) * TAU) * smoothstep(0.0, 1.0, since))
	if a.has("pull"):
		var p: Dictionary = a["pull"]
		var every := float(p["every"]) * lerpf(0.85, 1.2, RaidBoardEffects.luck(id + 11))
		var n := floori(since / every)
		var share := (fmod(since, every) - every * PULL_LATE * RaidBoardEffects.luck(id * 7 + n * 3 + 5)) / float(p["takes"])
		_add(out, p["pose"], _pulls(share) * lerpf(PULL_LEAST, 1.0, RaidBoardEffects.luck(id * 5 + n * 11 + 2)))
	return out


## How hard it pulls after `share` (0 to 1) of a pull: it takes up the strain, heaves, and lets go slower.
static func _pulls(share: float) -> float:
	if share <= 0.0 or share >= 1.0:
		return 0.0
	return smoothstep(0.0, 0.3, share) * (1.0 - smoothstep(0.5, 1.0, share)) * (1.0 + 0.12 * sin(share * TAU * 3.0))


## When machine `id` is at rest for the first time after the blow of act `key`: what comes later is only struggle. `otherwise` when it does not say.
static func settles(key: String, id: int, otherwise: float) -> float:
	var a := of(key)
	return _late(a, float(a["settles"]), id) if a.has("settles") else otherwise


static func _at(a: Dictionary, i: int, id: int) -> float:
	return _late(a, float(a["keys"][i][0]), id)


static func _late(a: Dictionary, t: float, id: int) -> float:
	return t + float(a.get("late", 0.0)) * RaidBoardEffects.luck(id + 29) * smoothstep(0.0, 0.3, t)


static func _keyed(a: Dictionary, t: float, from: Dictionary, id: int) -> Dictionary:
	var keys: Array = a["keys"]
	var was := from.duplicate()
	for i in range(1, keys.size()):
		var next := was.duplicate()
		if i == 1:
			for c: String in next:
				next[c] = Vector3.ZERO if next[c] is Vector3 else 0.0
		next.merge(keys[i][2], true)
		var t1 := _at(a, i, id)
		if t < t1:
			var t0 := _at(a, i - 1, id)
			return _varied(a, blend(was, next, _eased(clampf((t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0), keys[i][1])), t, id)
		was = next
	return _varied(a, was, t, id)


static func _varied(a: Dictionary, pose: Dictionary, t: float, id: int) -> Dictionary:
	if a.has("vary"):
		_add(pose, a["vary"], (RaidBoardEffects.luck(id * 13 + 41) * 2.0 - 1.0) * smoothstep(0.0, VARY_IN, t))
	return pose


## Pose `a`, `share` of the way to pose `b`.
static func blend(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var out := {}
	for c: String in b.keys() + a.keys().filter(func(k: String) -> bool: return not b.has(k)):
		if (b[c] if b.has(c) else a[c]) is Vector3:
			out[c] = (a.get(c, Vector3.ZERO) as Vector3).lerp(b.get(c, Vector3.ZERO), share)
		else:
			out[c] = lerpf(a.get(c, 0.0), b.get(c, 0.0), share)
	return out


## Pose `more` on top of pose `a`.
static func both(a: Dictionary, more: Dictionary) -> Dictionary:
	if more.is_empty():
		return a
	var out := a.duplicate()
	_add(out, more, 1.0)
	return out


static func _add(out: Dictionary, more: Dictionary, share: float) -> void:
	for c: String in more:
		if more[c] is Vector3:
			out[c] = (out.get(c, Vector3.ZERO) as Vector3) + (more[c] as Vector3) * share
		else:
			out[c] = float(out.get(c, 0.0)) + float(more[c]) * share


## "out": at once and then slower; "in": slow and then hard; "both"; "past": a little too far and back.
static func _eased(s: float, how: String) -> float:
	match how:
		"out":
			return 1.0 - pow(1.0 - s, 3.0)
		"in":
			return s * s
		"past":
			return 1.0 + 2.2 * pow(s - 1.0, 3.0) + 1.2 * pow(s - 1.0, 2.0)
	return smoothstep(0.0, 1.0, s)
