class_name RaidBJudge
extends RefCounted
## Plays the raids that tools/raid_b/raid_record.js wrote down through the game's own rules and says where the first
## difference is. Used by the test on the committed set and by tools/raid_b/compare_raid.gd on any other.

const RULES := preload("res://content/config/raid_b.tres")
const AFTER: RaidBAfterData = preload("res://content/config/raid_b_after.tres")
const NONE := RaidBMap.NONE

var ground: RaidBGround
## What differed, a raid a line; moves played; answers and states compared.
var wrong: PackedStringArray = []
var moves: int = 0
## The slowest look ahead, and all of them, in milliseconds, when `clock` tells microseconds. A test measures nothing.
var slowest: float = 0.0
var looking: float = 0.0
var looks: int = 0
## The same for finding what RUN stops for.
var longest: float = 0.0
var stopping: float = 0.0
var stopped: int = 0
## The same for the board's frames.
var longest_frame: float = 0.0
var drawing: float = 0.0
var drawn_frames: int = 0
var clock: Callable = func() -> int: return 0

var _worlds: Dictionary[int, RaidBWorld] = {}


func _init() -> void:
	ground = RaidBGroundCheck.new().ground


## Plays the raid in `path` to its end, or to the first difference.
func play(path: String) -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var raid := RaidB.open(order_of(f), ground, RULES)
	var want: Dictionary = f["first"]
	if _differs(f["name"], "before the first move", want, RaidBTold.of(raid.state)):
		return
	var picture := RaidBPicture.new()
	var frame: Dictionary = f.get("frame", {})
	if f.has("ground"):
		var o := raid.state.order
		if _differs(f["name"], "the ground", f["ground"], RaidBTold.board(picture.ground(raid.state, ground.hold(o.world, o.held, o.open)))) or _differs(f["name"], "the first frame", frame, RaidBTold.board(picture.frame(raid.state))):
			return
	var list: Array = f["moves"]
	# places that fell just before somebody was asked: the recorder has them told after the answer
	var fell: Array[Dictionary] = []
	for i in list.size():
		var then: Dictionary = f["then"][i]
		var events: Array[Dictionary] = []
		var had := raid.state.combos.size()
		var no := move(raid, list[i], events)
		moves += 1
		var place := "move %d %s" % [i, list[i]]
		_change(want, then["was"])
		if no != str(then.get("no", "")):
			wrong.append("%s, %s: said '%s', the browser '%s'" % [f["name"], place, no, then.get("no", "")])
			return
		var from: int = clock.call()
		if raid.state.phase == RaidBState.Phase.RUN:
			raid.ahead()
			var took: float = (clock.call() - from) / 1000.0
			slowest = maxf(slowest, took)
			looking += took
			looks += 1
		if _differs(f["name"], place, want, RaidBTold.of(raid.state)):
			return
		for q: Array in then["asks"]:
			var said := _answer(raid, q)
			var want_said: Variant = RaidBTold.plain(q[2] if q[0] == "why" else q[-1])
			if said != str(want_said):
				wrong.append("%s, %s: %s says '%s', in the browser '%s'" % [f["name"], place, q, said, want_said])
				return
		if then.has("ev") and _differs(f["name"], place + " events", {"ev": then["ev"]}, {"ev": RaidBTold.plain(events.filter(func(e: Dictionary) -> bool: return e["type"] != "combo"))}):
			return
		if then.has("stops"):
			from = clock.call()
			var stops := raid.stops(fell + events if list[i][0] == "stay" else events) if list[i][0] in ["step", "stay"] else raid.stops_at_start() if list[i][0] == "start" else raid.stops_before_run()
			if f.get("words", false) and (list[i][0] == "step" or raid.state.phase != RaidBState.Phase.STAY):
				fell = events.filter(func(e: Dictionary) -> bool: return e["type"] == "fell" and list[i][0] == "step")
			var time: float = (clock.call() - from) / 1000.0
			longest = maxf(longest, time)
			stopping += time
			stopped += 1
			if stops.any(func(w: RaidBStop) -> bool: return w.units.is_empty() and w.what in [RaidBStop.What.NEAR, RaidBStop.What.MOVE, RaidBStop.What.VOICE, RaidBStop.What.DOOR]):
				wrong.append("%s, %s: a stop does not say whom it is about" % [f["name"], place])
				return
			if _differs(f["name"], place + " stops", {"l": then["stops"]}, {"l": RaidBTold.stops(stops)}):
				return
		if f.get("words", false) and (_differs(f["name"], place + " words", {"l": then.get("say")}, {"l": RaidBTold.report(raid.state.report)}) or _differs(f["name"], place + " talents", {"l": then.get("works")}, {"l": RaidBTold.worked(raid.state.worked)})):
			return
		if then.has("frame"):
			_change(frame, then["frame"])
			for c in raid.state.combos.slice(had) if not list[i][0] in ["step", "stay"] else []:
				events.append({"type": "combo", "combo": c})
			from = clock.call()
			var drawn := picture.frame(raid.state, events)
			drawing += (clock.call() - from) / 1000.0
			longest_frame = maxf(longest_frame, (clock.call() - from) / 1000.0)
			drawn_frames += 1
			if _differs(f["name"], place + " frame", frame, RaidBTold.board(drawn)):
				return
		raid.state.report = null
		raid.state.worked = []
	_play_again(f, raid.state)


## The same moves as a save brings them (`RaidBState.again`): the same raid in the end, and the same plays to keep.
func _play_again(f: Dictionary, s: RaidBState) -> void:
	var raid := RaidB.open(order_of(f), ground, RULES)
	var list: Array = f["moves"]
	for i in list.size():
		raid.state.again = i < list.size() - 1
		var events: Array[Dictionary] = []
		move(raid, list[i], events)
	var want := RaidBTold.of(s)
	var have := RaidBTold.of(raid.state)
	want.erase("plays")
	have.erase("plays")
	if _differs(f["name"], "played again", want, have):
		return
	var kinds: Array[String] = [AFTER.leaves_door]
	kinds.append_array(AFTER.leaves.values())
	RaidBAfter.count(AFTER, raid.state, kinds)
	_differs(f["name"], "played again", {"best": _best(s)}, {"best": _best(raid.state)})


static func _best(s: RaidBState) -> Array:
	return RaidBAfter.best_of(AFTER, s).map(func(o: RaidBOffer) -> Array: return [o.kind, o.score, o.story, o.corner, o.street, o.next])


## Fields that changed; null: gone.
static func _change(all: Dictionary, now: Dictionary) -> void:
	for k: String in now:
		if now[k] == null:
			all.erase(k)
		else:
			all[k] = now[k]


## What the game would give the raid of file `f`.
func order_of(f: Dictionary) -> RaidBOrder:
	var given: Dictionary = f["opts"]
	var o := RaidBOrder.new()
	var seed_number := int(given["world"])
	if not _worlds.has(seed_number):
		_worlds[seed_number] = ground.world_of(seed_number)
	o.world = _worlds[seed_number]
	o.seed_number = int(f["seed"])
	o.raid = int(given["raid"])
	o.hard = given["hard"]
	o.held = PackedInt32Array(given["held"])
	o.open = PackedInt32Array(given.get("open", []))
	o.streets = streets_of(given["base"])
	o.standing_blocks = PackedInt32Array(given.get("standing", {}).get("blocks", []))
	for x: Dictionary in given.get("standing", {}).get("traps", []):
		var t := RaidBTrap.new()
		t.corner = int(x["n"])
		t.kind = x["kind"]
		t.twin = x.get("twin", false)
		t.who = str(x.get("who", ""))
		o.standing_traps.append(t)
	o.lasting.assign(given.get("lasting", []))
	for q: Dictionary in given["crew"]:
		o.crew.append(RaidBPerson.new(q["sign"], q["kind"]))
	var talents: Variant = given.get("talents")
	if talents is Dictionary:
		for k: String in talents:
			o.talents[k] = PackedStringArray(talents[k])
	o.upgrades = PackedStringArray(given["power"])
	for k: String in given.get("locks", {}):
		o.locks[k] = int(given["locks"][k])
	o.who = str(given["who"]) if given.get("who") != null else ""
	o.hq = int(given.get("hq", 100))
	o.more = int(given.get("more", 0))
	o.burned = PackedStringArray(given.get("gone", []))
	o.dealt = int(given.get("dealt", 0))
	var bought: Variant = given.get("bought")
	if bought is Dictionary:
		o.bought_blocks = int(bought["blocks"])
		o.bought_traps = PackedStringArray(bought["traps"])
	o.early = given.get("early", false)
	return o


## The streets as the browser has them; raid_b_ground_check.gd has the same table the other way.
static func streets_of(b: Dictionary) -> RaidBStreets:
	var s := RaidBStreets.new()
	s.seed_number = int(b["seed"])
	s.outside = int(b["out"])
	s.low = Vector2(b["box"][0][0], b["box"][1][0])
	s.high = Vector2(b["box"][0][1], b["box"][1][1])
	for k: String in ["start", "from", "target", "site", "house", "way", "loose"]:
		s.set(k, int(b[k]))
	for k: String in ["works", "lines", "gates", "joins", "comes", "corners"]:
		s.set(k, PackedInt32Array(b[k]))
	s.last = b.get("last", false)
	if s.last:
		s.view = int(b["view"])
		for k: String in ["pair", "goals", "aims"]:
			s.set(k, PackedInt32Array(b[k]))
		for l: Array in b["legs"]:
			s.legs.append(Vector2i(l[0], l[1]))
	return s


## Makes one of the browser's moves; `events` takes what a step tells. Returns why it was refused, or "".
func move(raid: RaidB, m: Array, events: Array[Dictionary]) -> String:
	match m[0]:
		"guard":
			return raid.guard(m[1])
		"post":
			return raid.post(int(m[1]), str(m[2]) if m.size() > 2 and m[2] != null else "")
		"block":
			return raid.block(int(m[1]))
		"drive":
			return raid.drive(int(m[1]), int(m[2]))
		"gate":
			return raid.gate(int(m[1]))
		"undo":
			return raid.undo()
		"trap":
			return raid.trap(int(m[1]), m[2])
		"twin":
			return raid.twin(int(m[1]))
		"wire":
			return raid.wire(int(m[1]))
		"aim":
			return raid.aim(int(m[1]), int(m[2]))
		"rearm":
			return raid.rearm(int(m[1]))
		"rewire":
			return raid.rewire(int(m[1]), int(m[2]))
		"fire":
			return raid.fire(_use(m[1]))
		"sacrifice":
			return raid.burn(m[1])
		"spring":
			RaidBSpring.spring(raid.state, _use(m[1]))
			return ""
		"settle":
			RaidBEnd.settle(raid.state)
			return ""
		"start":
			return raid.start()
		"step":
			events.append_array(raid.step())
			return ""
		"stay":
			return raid.stay(m.size() > 1 and m[1], events)
	return "no such move: %s" % m[0]


static func _use(x: Dictionary) -> RaidBUse:
	if x.has("yard"):
		return RaidBUse.yard(int(x["yard"]), int(x.get("off", -1)))
	return RaidBUse.span(int(x["feature"])) if x.has("feature") else RaidBUse.trap(int(x["trap"]))


## The answer to a question of the judge.
func _answer(raid: RaidB, q: Array) -> String:
	match q[0]:
		"canBlock":
			return raid.no_block(int(q[1]))
		"noMove":
			return raid.no_move(int(q[1]))
		"noTrap":
			return raid.no_trap(int(q[1]), q[2])
		"kitAt":
			return str(raid.kit_at(int(q[1]), q[2]))
		"why":
			var ids := raid.affected(_use(q[1])).map(func(u: RaidBUnit) -> int: return u.id)
			var want: Array = RaidBTold.plain(q[3])
			if not q[1].has("yard") and ids != want:
				return "reaches %s, not %s" % [ids, want]
			return raid.why(_use(q[1]))
	return _warning(raid.state, q)


## What the board asks before a click.
func _warning(s: RaidBState, q: Array) -> String:
	match q[0]:
		"shorter":
			return str(RaidBWarnings.shorter(s, int(q[1]), int(q[2])).map(func(v: Vector2i) -> Array: return [v.x, v.y]))
		"missed":
			return str(Array(RaidBWarnings.missed(s, int(q[1]), int(q[2]))))
		"missedShut":
			return str(Array(RaidBWarnings.missed_shut(s, int(q[1]))))
		"partners":
			var p := RaidBPartners.of(s, q[1], int(q[2]), 3)
			var names := Array(p.combos)
			names.sort()
			return str([Array(p.corners), Array(p.streets), names])
		"silenced":
			var u := RaidBWarnings.silenced(s, int(q[1]))
			return str(u.id if u != null else -1)
		"lasts":
			return RaidBTrapWords.on_corner(s, int(q[1]))
		"tally":
			return str(RaidBTally.of(s.rules, s.combos).map(func(l: RaidBTally) -> Array: return [l.combo.id, l.times, s.combos.find(l.best)]))
	return "no such question: %s" % q[0]


func _differs(name: String, place: String, want: Dictionary, have: Dictionary) -> bool:
	want = RaidBTold.plain(want)
	var keys := want.keys()
	for k: String in have:
		if not want.has(k):
			keys.append(k)
	keys.sort()
	for k: String in keys:
		var a: Variant = want.get(k)
		var b: Variant = have.get(k)
		if typeof(a) == typeof(b) and a == b:
			continue
		# inside lists and tables only what differs
		while a is Array and b is Array and a.size() == b.size() or a is Dictionary and b is Dictionary and a.has_all(b.keys()) and b.has_all(a.keys()):
			for i: Variant in a if a is Dictionary else range(a.size()):
				if typeof(a[i]) != typeof(b[i]) or a[i] != b[i]:
					k += "[%s]" % i
					var inner: Variant = a[i]
					b = b[i]
					a = inner
					break
		wrong.append("%s, %s: %s is %s, in the browser %s" % [name, place, k, JSON.stringify(b).left(300), JSON.stringify(a).left(300)])
		return true
	return false
