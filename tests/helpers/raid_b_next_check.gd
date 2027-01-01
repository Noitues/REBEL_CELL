class_name RaidBNextCheck
extends RefCounted
## Asks RaidBNext what tools/raid_b/next_fixture.js asked the browser and says where the first difference of each answer is. For the test on
## the committed set and for tools/raid_b/compare_next.gd on any other. The browser plays every campaign in a city of its own.

const RULES := preload("res://content/config/raid_b_ground.tres")
## The browser's own evidence on top, by kind: the second raid of ours has less (DECISIONS, batch 32).
const BROWSER_EVIDENCE: PackedInt32Array = [16, 62, 64, 50]

var next: RaidBNext
var wrong: PackedStringArray = []
var asked: int = 0
var _worlds: Dictionary[int, RaidBWorld] = {}


func _init() -> void:
	next = RaidBNext.new(RaidBGroundCheck.new().ground)
	next.rules = next.rules.duplicate() as RaidBGroundData  # the content itself stays as it is
	next.rules.wave_evidence = BROWSER_EVIDENCE


## Every question of the file, or only every `each`-th one.
func compare(path: String, each: int = 1) -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for c: Dictionary in f["campaigns"]:
		var rows: Array = c["rows"]
		for i in range(0, rows.size(), each):
			_ask(int(c["seed"]), i, rows[i])


## The campaign of `row` as the game would have it.
static func stand_of(campaign_seed: int, row: Dictionary) -> RaidBStand:
	var from: Dictionary = row["stand"]
	var s := RaidBStand.new()
	s.campaign_seed = campaign_seed
	for k: String in ["wanted", "raids", "extra", "late", "hq"]:
		s.set(k, int(from[k]))
	for k: String in ["held", "open", "hit"]:
		s.set(k, PackedInt32Array(from[k]))
	s.lasting.assign(from["lasting"])
	for q: Dictionary in from["crew"]:
		s.crew.append(RaidBPerson.new(q["sign"], q["kind"]))
	s.upgrades = PackedStringArray(from["upgrades"])
	s.burned = PackedStringArray(from["burned"])
	for k: String in from["locks"]:
		s.locks[k] = int(from["locks"][k])
	s.pack = from["pack"]
	return s


func world(campaign_seed: int) -> RaidBWorld:
	if not _worlds.has(campaign_seed):
		_worlds[campaign_seed] = next.ground.world_of(campaign_seed)
	return _worlds[campaign_seed]


func _ask(campaign_seed: int, i: int, row: Dictionary) -> void:
	var w := world(campaign_seed)
	var stand := stand_of(campaign_seed, row)
	if row["how"] == "won" or row["how"] == "drawn" and not row["stand"]["lost"]:
		stand = next.after_run(w, stand, int(row["d"]))
	asked += 1
	var o := next.order(w, stand, int(row["kind"]), row["hard"])
	var place := "campaign %d, question %d (%s)" % [campaign_seed, i, row["how"]]
	if o == null:
		wrong.append(place + ": no streets at all")
		return
	var b := o.streets
	var have := {"kind": o.raid, "hard": o.hard, "seed": o.seed_number, "held": o.held, "open": o.open, "works": o.lasting.size(), "more": o.more,
		"dealt": o.dealt, "hq": o.hq, "locks": o.locks, "gone": o.burned, "power": o.upgrades,
		"crew": o.crew.map(func(q: RaidBPerson) -> String: return q.sign),
		"base": {"start": b.start, "from": b.from, "target": b.target, "site": b.site, "way": b.way, "works": b.works, "lines": b.lines,
			"gates": b.gates, "joins": b.joins, "comes": b.comes, "loose": b.loose, "corners": _sum(b.corners), "pair": b.pair, "aims": b.aims}}
	have = JSON.parse_string(JSON.stringify(have))
	for k: String in have["base"]:
		have["streets " + k] = have["base"][k]
		row["streets " + k] = row["base"].get(k)
	have.erase("base")
	for k: String in have:
		if not row.has(k) or typeof(have[k]) != typeof(row[k]) or have[k] != row[k]:
			wrong.append("%s: %s is %s, in the browser %s" % [place, k, str(have[k]).left(300), str(row.get(k)).left(300)])
			return


## A list as its length and one number, as next_fixture.js has it.
func _sum(list: PackedInt32Array) -> Array:
	var h := 7
	for v in list:
		h = (h * 31 + v + 11) % 2147483647
	return [list.size(), h]
