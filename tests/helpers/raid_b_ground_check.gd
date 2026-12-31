class_name RaidBGroundCheck
extends RefCounted
## Holds the game's ground rules (scripts/core/raid_b) against what the browser's rules said, as written down by
## `tools/raid_b/ground_fixture.js`. Used by the test on the committed set and by `tools/raid_b/compare_ground.gd` on any other.

const RULES := preload("res://content/config/raid_b_ground.tres")
const CITY := "res://content/city/city.json"

var ground: RaidBGround
var search: RaidBSearch
## What differed, in words; how many answers were compared; the slowest search for a raid's streets in milliseconds, and all of them together.
var wrong: PackedStringArray = []
var asked: int = 0
var slowest: float = 0.0
var searching: float = 0.0
## Tells the time in microseconds, for the tool that measures; a test measures nothing.
var clock: Callable = func() -> int: return 0


func _init() -> void:
	ground = RaidBGround.new(RaidBCity.new(RaidBoardCity.read(CITY), RULES), RULES)
	ground.corp_by_seed = true
	search = RaidBSearch.new(ground)


## Whole numbers as the fixture has them: how many, and one number for all.
static func sum(l: Variant) -> Array:
	var h := 7
	for v: int in l:
		h = (h * 31 + v + 11) % 2147483647
	return [l.size(), h]


## The fixture in file `path`.
static func read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Plays one campaign of the fixture through our rules.
func campaign(c: Dictionary) -> void:
	var name := "seed %d" % int(c["seed"])
	var w := ground.world_of(int(c["seed"]))
	_same(name + " home, start", [w.home, w.start], [c["home"], c["start"]])
	_same(name + " corp", [w.corp.site, w.corp.house], c["corp"])
	_same(name + " districts", w.districts.map(func(d: RaidBDistrict) -> Array: return [d.site, d.house, d.kind, d.next, sum(d.blocks)]),
		c["districts"].map(func(d: Dictionary) -> Array: return [d["site"], d["house"], d["kind"], d["next"], d["blocks"]]))
	var t := RaidBTiers.of(ground, int(c["seed"]), 5)
	_same(name + " tiers", [t.world.seed_number, _pairs(t.tier), _pairs(t.takes)], [c["tiers"]["seed"], c["tiers"]["tier"], c["tiers"]["takes"]])
	for i: int in c["raids"].size():
		_raid("%s raid %d" % [name, i], w, c["raids"][i])


func _raid(name: String, w: RaidBWorld, q: Dictionary) -> void:
	var held := _ints(q["held"])
	var open := _ints(q["open"])
	var s := int(q["seed"])
	var lasting: Array[Dictionary] = []
	lasting.assign(q["lasting"])
	var g := ground.hold(w, held, open)
	_same(name + " whose", [g.count, [sum(g.blocks), sum(g.corners), sum(g.streets)]], [q["ours"], q["hold"]])
	var aim := int(q["aim"])
	if not held.is_empty():
		_same(name + " aim", ground.draw_site(w, held, s, _ints(q["among"])), aim)
	var before: int = clock.call()
	var found := search.find(w, held, open, s, aim, int(q["kind"]) == 3, lasting)
	var took := (int(clock.call()) - before) / 1000.0
	slowest = maxf(slowest, took)
	searching += took
	var f: Dictionary = q["found"]
	_same(name + " found", [found.target, found.dropped, found.open], [f["target"], f["dropped"], f["open"]])
	_streets(name + " streets", found.streets, f["streets"])
	var pairs := search.lasts.pairs(w, held, s)
	_same(name + " pairs", [pairs.size(), pairs.slice(0, 3).map(func(p: RaidBPair) -> Array: return Array(p.districts) + [p.view])], q["pairs"])
	if q.has("last"):
		_streets(name + " last", search.lasts.draw(w, held, open, s, pairs[1 if pairs.size() > 1 else 0], lasting), q["last"])
	if q.has("run"):
		_same(name + " after", ground.after(w, held, open, int(q["run"])), q["after"])


func _streets(name: String, b: RaidBStreets, want: Variant) -> void:
	if b == null or want == null:
		_same(name, b == null, want == null)
		return
	var got := {"start": b.start, "from": b.from, "target": b.target, "site": b.site, "house": b.house, "way": b.way, "out": b.outside, "works": b.works,
		"box": [[b.low.x, b.high.x], [b.low.y, b.high.y]], "lines": b.lines, "gates": b.gates, "joins": b.joins, "comes": b.comes, "loose": b.loose, "corners": sum(b.corners)}
	if b.last:
		got.merge({"goals": b.goals, "pair": b.pair, "aims": b.aims, "legs": b.legs.map(func(l: Vector2i) -> Array: return [l.x, l.y]), "view": b.view})
	_same(name + " facts", got.keys(), want.keys())
	for k: String in got:
		_same(name + " " + k, got[k], want.get(k))


func _pairs(d: Dictionary) -> Array:
	var out := d.keys().map(func(k: int) -> Array: return [k, d[k]])
	out.sort()
	return out


static func _ints(l: Array) -> PackedInt32Array:
	return PackedInt32Array(l)


func _same(what: String, got: Variant, want: Variant) -> void:
	asked += 1
	var a := _plain(got)
	var b := _plain(want)
	if a != b:
		wrong.append("%s: %s, the browser has %s" % [what, a, b])


## Anything as text, numbers without a needless ".0".
static func _plain(v: Variant) -> String:
	if v is float or v is int:
		return str(int(v)) if float(v) == floorf(v) else str(v)
	if v is String:
		return v
	if typeof(v) >= TYPE_ARRAY:
		return "[" + ", ".join(Array(v).map(_plain)) + "]"
	return str(v)
