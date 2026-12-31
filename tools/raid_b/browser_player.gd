extends RefCounted
## Has the browser's careful bot play a raid of the game (`raid_by_browser_bot.js`): the strongest player there is, for measurements. The moves are then
## played by the game's own rules; `left` is what the browser says is left, to compare.

const SCRIPT := "res://tools/raid_b/raid_by_browser_bot.js"

var moves: Array[Dictionary] = []
var left := -1
var failure := ""


func search(order: RaidBOrder, ground: RaidBGround, rules: RaidBData, tries: int, _seed: int = 1) -> void:
	var name := OS.get_user_data_dir().path_join("raid_%d" % OS.get_process_id())
	var out := FileAccess.open(name + ".json", FileAccess.WRITE)
	out.store_string(JSON.stringify(told(order), "", false))
	out.close()
	var said: Array = []
	moves = []
	failure = ""
	if OS.execute("node", [ProjectSettings.globalize_path(SCRIPT), name + ".json", name + "_moves.json", str(tries)], said, true) != 0:
		failure = "the browser's bot: " + str(said).left(400)
		return
	var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(name + "_moves.json"))
	moves.assign(RaidBFought.moves_of(JSON.stringify(got["moves"])))
	left = int(got["left"])
	# its bot ends a raid that is safe by itself; here they walk on until the raid says so
	var raid := RaidB.open(order, ground, rules)
	failure = RaidBInput.replay(raid, moves)
	raid.state.again = false
	while failure == "" and raid.state.phase in [RaidBState.Phase.RUN, RaidBState.Phase.STAY]:
		var move := {"do": "step"} if raid.state.phase == RaidBState.Phase.RUN else {"do": "stay", "yes": false}
		failure = RaidBInput.act(raid, move)[1]
		moves.append(move)


## What the browser makes a raid from.
static func told(o: RaidBOrder) -> Dictionary:
	var b := o.streets
	var base := {"seed": b.seed_number, "out": b.outside, "box": [[b.low.x, b.high.x], [b.low.y, b.high.y]]}
	for k: String in ["start", "from", "target", "site", "house", "way", "loose", "works", "lines", "gates", "joins", "comes"]:
		base[k] = b.get(k)
	if b.last:
		base.merge({"last": true, "view": b.view, "pair": b.pair, "goals": b.goals, "aims": b.aims, "legs": b.legs.map(func(l: Vector2i) -> Array: return [l.x, l.y])})
	var traps := o.standing_traps.map(func(t: RaidBTrap) -> Dictionary:
		var q := {"n": t.corner, "kind": t.kind}
		if t.twin:
			q["twin"] = true
		if t.who != "":
			q["who"] = t.who
		return q)
	# talents that do something there and nothing in our raid (SCOPE, PACK RAT ...) are left out: the bot plays by our rules
	var rules := load(RaidBData.CONFIG_PATH) as RaidBData
	var talents := {}
	for sign in o.talents:
		talents[sign] = Array(o.talents[sign]).filter(func(k: String) -> bool: return rules.talent_of(k) != null or rules.minors.has(k))
	var opts := {"raid": o.raid, "hard": o.hard, "world": o.world.seed_number, "held": o.held, "open": o.open, "target": b.target, "base": base, "standing": {"blocks": o.standing_blocks, "traps": traps},
		"lasting": o.lasting, "crew": o.crew.map(func(q: RaidBPerson) -> Dictionary: return {"sign": q.sign, "kind": q.kind}), "talents": talents, "power": o.upgrades, "locks": o.locks,
		"who": o.who if o.who != "" else null, "hq": o.hq, "more": o.more, "gone": o.burned, "dealt": o.dealt, "bought": {"blocks": o.bought_blocks, "traps": o.bought_traps}, "early": o.early}
	var w := o.world
	return {"seed": o.seed_number, "opts": opts, "world": {"seed": w.seed_number, "home": w.home, "start": w.start,
		"districts": w.districts.map(func(d: RaidBDistrict) -> Dictionary: return {"i": d.id, "site": d.site, "house": d.house, "x": d.x, "y": d.y, "lots": d.blocks, "next": d.next, "kind": d.kind})}}
