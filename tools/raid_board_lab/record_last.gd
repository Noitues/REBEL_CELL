extends SceneTree
## Records a last raid whose places lie close together for the board's lab and tests, played by the game's own rules from a list of moves: nobody decides
## anything. Writes `fixtures/raid_<name>.json`, as `export_fixtures.js` does for the browser's raids.
##   godot --headless --path . -s tools/raid_board_lab/record_last.gd -- <name>

const DIR := "res://tools/raid_board_lab/fixtures/"
const RULES := "res://content/config/raid_b.tres"
const GROUND := "res://content/config/raid_b_ground.tres"
## Name -> the campaign's seed and the districts we hold; which of our sites (the HQ is 0) everybody goes to, in turn.
const RAIDS := {
	"close3": {"seed": 9, "held": [11, 2, 12, 1, 5]},
	"close2": {"seed": 5, "held": [8, 11, 2, 12]},
}
const CREW := {"BRAM": "GUNNER", "URSA": "SAPPER", "MOTH": "HACKER", "TALLOW": "GUNNER", "LATCH": "FIXER"}
## So many roadblocks and traps are set down round our HQ, and so many steps are walked.
const BLOCKS := 2
const TRAPS := 3
const STEPS := 5
const LAST := 3


func _initialize() -> void:
	await process_frame
	var name_ := OS.get_cmdline_user_args()[0]
	var q: Dictionary = RAIDS[name_]
	var numbers: RaidBGroundData = load(GROUND)
	var ground := RaidBGround.new(RaidBCity.new(RaidBoardCity.read(DIR + "city.json"), numbers), numbers)
	var w := ground.the_city()
	var stand := RaidBStand.new()
	stand.campaign_seed = q["seed"]
	stand.raids = LAST
	stand.held = PackedInt32Array(q["held"])
	for sign: String in CREW:
		stand.crew.append(RaidBPerson.new(sign, CREW[sign]))
	var next := RaidBNext.new(ground)
	stand.wanted = next.aim(w, stand)
	var raid := RaidB.open(next.order(w, stand, LAST, true), ground, load(RULES))
	var s := raid.state
	var picture := RaidBPicture.new()
	var data := picture.ground(s, raid.hold())
	var frames := [picture.frame(s)]
	var ours: Array = [w.home] + Array(stand.held)
	var yards := s.posts.filter(func(p: RaidBPost) -> bool: return not p.must and p.kind == "FREIGHT")
	var to := s.posts.filter(func(p: RaidBPost) -> bool: return p.must) + yards + s.posts.filter(func(p: RaidBPost) -> bool: return not p.must and p.kind != "FREIGHT")
	for i in s.crew.size():
		_do(raid, {"do": "post", "sign": s.crew[i].sign, "site": ours.find(to[i].district)}, "post", picture, frames)
	var home := s.map.exit
	var near := range(s.map.ends.size())
	near.sort_custom(func(a: int, b: int) -> bool: return _far(s, a, home) < _far(s, b, home) or _far(s, a, home) == _far(s, b, home) and a < b)
	var n := 0
	for e: int in near:
		if n < BLOCKS and raid.no_block(e) == "":
			_do(raid, {"do": "wall", "street": e}, "roadblock", picture, frames)
			n += 1
	n = 0
	var corners := range(s.map.spots.size())
	corners.sort_custom(func(a: int, b: int) -> bool: return s.map.spots[a].distance_to(s.map.spots[home]) < s.map.spots[b].distance_to(s.map.spots[home]))
	for c: int in corners:
		for kind in RaidBState.TRAPS:
			if n < TRAPS and raid.kit_at(c, kind) > 0 and raid.no_trap(c, kind) == "" and RaidBTraps.at(s, c) == null:
				_do(raid, {"do": "trap", "corner": c, "kind": kind}, "trap", picture, frames)
				n += 1
	_do(raid, {"do": "start"}, "start", picture, frames)
	for i in STEPS:
		_do(raid, {"do": "step"}, "step", picture, frames)
	data["frames"] = frames
	data["bound"] = {}
	var file := FileAccess.open(DIR + "raid_%s.json" % name_, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("RECORDED %s: %s, %d frames" % [name_, data["targets"].map(func(t: Dictionary) -> String: return t["name"]), frames.size()])
	quit()


func _do(raid: RaidB, move: Dictionary, did: String, picture: RaidBPicture, frames: Array) -> void:
	var events: Array[Dictionary] = []
	var said := RaidBInput.act(raid, move, events)
	if said.is_empty() or said[1] != "":
		printerr("%s: %s" % [move, said])
		return
	frames.append(picture.frame(raid.state, events, did))


func _far(s: RaidBState, e: int, home: int) -> float:
	return ((s.map.spots[s.map.ends[e].x] + s.map.spots[s.map.ends[e].y]) * 0.5).distance_to(s.map.spots[home])
