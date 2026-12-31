class_name RaidBAfterCheck
extends RefCounted
## Holds RaidBAfter, RaidBBuild and RaidBKeep against what tools/raid_b/after_fixture.js wrote down from the browser: every
## raid's end is built from the file, not played again. The browser plays every campaign in a city of its own.

const DATA := preload("res://content/config/raid_b_after.tres")

var judge := RaidBJudge.new()
var next: RaidBNext
var wrong: PackedStringArray = []
var raids: int = 0
var asked: int = 0
var kept: int = 0
var _worlds: Dictionary[int, RaidBWorld] = {}


func _init() -> void:
	next = RaidBNext.new(judge.ground)


func compare(path: String) -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for c: Dictionary in f["campaigns"]:
		var rows: Array = c["rows"]
		for i in rows.size():
			_raid("campaign %d, raid %d" % [int(c["seed"]), i], int(c["seed"]), rows[i])


func _raid(place: String, campaign_seed: int, row: Dictionary) -> void:
	raids += 1
	var stand := stand_of(campaign_seed, row["stand"])
	var s := ended(stand, row)
	var after := RaidBAfter.close(next, DATA, stand, s, row["more"])
	var then := stand_of(campaign_seed, row["then"])
	var over: bool = row["over"]
	if over:
		then.wanted = after.stand.wanted
		then.raids = after.stand.raids
		then.late = after.stand.late
		then.extra = after.stand.extra
	_same(place, "after it", _told(then), _told(after.stand))
	_same(place, "what is told", [row["took"], row["rank"], over], [after.upgrade, after.rank, after.is_over()])
	if over or not row.has("plays"):
		return
	var order := _next_order(after.stand, row)
	var keep := RaidBKeep.new(next.ground, DATA, RaidBJudge.RULES, after, order, int(row["then"]["builds"]))
	_same(place, "wrecks", row["wrecks"], keep.wrecks)
	_same(place, "works", _plain(row["lasting"]), _plain(keep.build.stand.lasting))
	_same(place, "works lost", row["works"], after.works)
	if not (row["plays"] as Array).is_empty():
		_same(place, "how many stay", row["builds"], keep.left)
	_same(place, "offers", row["plays"], _offers(keep))
	for q: Array in row["asked"]:
		asked += 1
		var work := _work(q[0])
		_same(place, "why not %s" % [q[0]], q[1], keep.build.why(work))
		if q[2] != null and q[1] == "":
			_same(place, "all of %s" % [q[0]], q[2], keep.build.whole(work))
	for l: Dictionary in row["leaves"]:
		kept += 1
		_same(place, "keeping", "", keep.keep(_work(l["q"])))
		_same(place, "what stays", _plain([l["lasting"]]), _plain([keep.build.stand.lasting[-1]]))
		_same(place, "what is left to choose", l["plays"], _offers(keep))


static func stand_of(campaign_seed: int, from: Dictionary) -> RaidBStand:
	var s := RaidBNextCheck.stand_of(campaign_seed, {"stand": from})
	s.scorched = from["scorch"]
	s.standing_blocks = PackedInt32Array(from["standing"]["blocks"])
	for x: Dictionary in from["standing"]["traps"]:
		s.standing_traps.append(_trap(x))
	return s


## The raid of `row` at its end, as far as anything afterwards looks at it.
func ended(stand: RaidBStand, row: Dictionary) -> RaidBState:
	var end: Dictionary = row["end"]
	var o := RaidBOrder.new()
	o.world = _world(stand.campaign_seed)
	o.held = stand.held
	o.open = stand.open
	o.raid = int(row["kind"])
	o.hard = row["hard"]
	o.streets = RaidBJudge.streets_of(row["base"])
	o.lasting = stand.lasting
	var s := RaidBState.new()
	s.order = o
	s.rules = RaidBJudge.RULES
	s.map = RaidBMap.new(next.ground.city, next.ground.hold(o.world, o.held, o.open), o.streets, o.lasting)
	s.phase = RaidBState.Phase.DONE
	# what was bought never stays; the raid itself knows no bought pieces yet, so they are left out here
	s.blocks = PackedInt32Array(end["blocks"].filter(func(e: float) -> bool: return not end["hired"].has(e)))
	for x: Dictionary in end["traps"]:
		if not x["buy"]:
			s.traps.append(_trap(x))
	s.wrecks = PackedInt32Array(end["wrecks"])
	for g: Dictionary in end["goals"]:
		s.goals.append(RaidBGoal.new(int(g["n"]), int(g["d"]), g["kind"], int(g["fell"])))
	s.who = end["who"]
	for q: Dictionary in end["left"]:
		s.stayed.append(RaidBLeft.new(RaidBPerson.new(q["sign"], q["kind"]), int(q["i"])))
	s.cards_burned = PackedStringArray(end["gone"])
	for a: Dictionary in end["acts"]:
		s.plays.append(_play(a))
	var r: Dictionary = end["result"]
	s.result = RaidBResult.new()
	for k: String in ["cost", "back", "up", "drop"]:
		s.result.set(k, int(r.get(k, 0)))
	s.result.works = int(r.get("leaves", 0))
	s.result.gone = bool(r.get("gone", false))
	s.result.clean = bool(r.get("clean", false))
	return s


func _world(campaign_seed: int) -> RaidBWorld:
	if not _worlds.has(campaign_seed):
		_worlds[campaign_seed] = next.ground.world_of(campaign_seed)
	return _worlds[campaign_seed]


## The raid after it, with the browser's own streets: finding them is RaidBNext's and has a test of its own.
func _next_order(stand: RaidBStand, row: Dictionary) -> RaidBOrder:
	var o := RaidBOrder.new()
	o.world = _world(stand.campaign_seed)
	o.held = stand.held
	o.open = stand.open
	o.raid = int(row["nextKind"])
	o.seed_number = next.raid_seed(stand, o.raid)
	o.streets = RaidBJudge.streets_of(row["nextBase"])
	o.crew = stand.crew
	o.upgrades = stand.upgrades
	o.standing_blocks = stand.standing_blocks
	o.standing_traps = stand.standing_traps
	return o


static func _trap(x: Dictionary) -> RaidBTrap:
	var t := RaidBTrap.new()
	t.corner = int(x["n"])
	t.kind = x["kind"]
	t.twin = bool(x.get("twin", false))
	t.who = str(x["who"]) if x.get("who") != null else ""
	t.sprung = bool(x.get("sprung", false))
	return t


static func _play(a: Dictionary) -> RaidBPlay:
	var p := RaidBPlay.new()
	p.piece = str(a["piece"]) if a.get("piece") != null else ""
	p.corner = int(a.get("n", -1))
	p.street = int(a.get("e", -1))
	p.next = int(a.get("next", -1))
	p.who = str(a["who"]) if a.get("who") != null else ""
	p.door = bool(a.get("door", false))
	p.lost = int(a.get("lost", 0))
	p.units = int(a.get("us", 0))
	p.out = int(a.get("out", 0))
	p.round = int(a["round"])
	p.step = int(a["step"])
	if a.get("two") != null:
		p.helper = a["two"]["piece"]
		p.helper_who = str(a["two"]["who"]) if a["two"].get("who") != null else ""
	return p


## A work with whole numbers, as the game has it.
static func _work(q: Dictionary) -> Dictionary:
	var out := {"kind": q["kind"]}
	for k: String in ["e", "n", "from"]:
		if q.has(k):
			out[k] = int(q[k])
	return out


## Works without the number of the raid they come from: the browser counts lines of the Heat bar there, we count the raids fought.
static func _plain(list: Array) -> Array:
	return list.map(func(q: Dictionary) -> Dictionary:
		var out := q.duplicate(true)
		if out.has("tale"):
			out["tale"] = out["tale"]["name"]
		return out)


static func _offers(keep: RaidBKeep) -> Array:
	return keep.offers.map(func(o: RaidBOffer) -> Dictionary:
		var at := o.at.duplicate()
		at["own"] = o.own
		var d := {"kind": o.kind, "score": o.score, "name": o.title, "say": o.story, "at": at}
		if o.corner >= 0:
			d.merge({"n": o.corner, "next": o.next})
		else:
			d["e"] = o.street
		return d)


static func _told(s: RaidBStand) -> Dictionary:
	return {"held": s.held, "open": s.open, "wanted": s.wanted, "hit": s.hit, "raids": s.raids, "extra": s.extra, "late": s.late,
		"crew": s.crew.map(func(q: RaidBPerson) -> String: return q.sign), "upgrades": s.upgrades, "burned": s.burned, "locks": s.locks, "hq": s.hq,
		"blocks": s.standing_blocks, "traps": s.standing_traps.map(func(t: RaidBTrap) -> Array: return [t.corner, t.kind, t.twin, t.who])}


## Compares two values as JSON has them; of two tables only the first difference is told.
func _same(place: String, what: String, want: Variant, have: Variant) -> void:
	want = JSON.parse_string(JSON.stringify(want))
	have = JSON.parse_string(JSON.stringify(have))
	if want is Dictionary and have is Dictionary and (want as Dictionary).keys().size() > 9:
		for k: String in want:
			_same(place, "%s, %s" % [what, k], want[k], have.get(k))
		return
	if typeof(want) != typeof(have) or want != have:
		wrong.append("%s, %s: %s, in the browser %s" % [place, what, str(have).left(700), str(want).left(700)])
