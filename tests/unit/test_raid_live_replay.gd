extends GutTest
## A recorded raid, played again move by move through the live source, gives the board the recording's own frames.

const DIR := "res://tools/raid_board_lab/fixtures/"
const RULES := preload("res://content/config/raid_b.tres")
const NUMBERS := preload("res://content/config/raid_b_after.tres")
## Seconds of game time a wait for the rules may take (see test_raid_live).
const PATIENCE := 120.0
## What the recording still says of a unit that is out, and the rules clear: nobody draws it.
const GONE := ["hold", "by", "back", "way_back"]
const AFTER := ["gain", "gained", "keep", "kept"]


func test_the_late_raid_is_the_same_by_the_rules() -> void:
	var judge := RaidBJudge.new()
	var order: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "order_late.json"))
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "raid_late.json"))
	var view: RaidBoardView = add_child_autofree(RaidBoardView.new())
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var live: RaidLive = add_child_autofree(RaidLive.new())
	var refused: PackedStringArray = []
	live.refused.connect(func(why: String) -> void: refused.append(why))
	live.after = RaidLiveAfter.new(judge.ground, _stand(judge.order_of(order)), func(_s: RaidBStand) -> Array: return [2, true])
	live.open(RaidB.open(judge.order_of(order), judge.ground, RULES), view, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	for k: String in ["corners", "streets", "sites", "targets", "places", "features", "joins", "crew", "evidence"]:
		assert_eq(_text(live.model.data[k]), _text(told[k]), "the ground: %s" % k)
	var frames: Array = told["frames"]
	var same := 0
	for i in frames.size():
		if frames[i]["phase"] in AFTER:
			break
		if i > 0:
			var move := RaidMoves.between(frames[i - 1], frames[i])
			live.play(move)
			await BoundedWait.until(get_tree(), func() -> bool: return not live.is_busy(), PATIENCE)
			if not refused.is_empty() or live.model.frames.size() != i + 1:
				fail_test("frame %d, %s: %s, %d frames" % [i, move, refused, live.model.frames.size()])
				return
		var wrong := _differs(frames[i], live.model.frames[i])
		if not wrong.is_empty():
			fail_test("frame %d (%s): %s" % [i, frames[i]["did"], ", ".join(wrong)])
			return
		same += 1
	assert_eq(same, 69, "from the first post to the end")
	assert_eq(live.raid.state.phase, RaidBState.Phase.DONE)
	var named: Array = live.model.frames[-1]["result"]["combos"]
	assert_eq(named.map(func(q: Dictionary) -> Array: return [q["word"], int(q["times"])]), RaidBTally.of(RULES, live.raid.state.combos).map(func(t: RaidBTally) -> Array: return [t.combo.title, t.times]), "their report names every combo")
	assert_gt(named.size(), 0)
	live.play({"do": "step"})
	await BoundedWait.until(get_tree(), func() -> bool: return live.model.frames.size() > same, PATIENCE)
	var plays: Array = live.model.frames[-1].get("keep", [])
	var foam := plays.find_custom(func(q: Dictionary) -> bool: return q["piece"] == "FOAM")
	assert_eq(_text(plays[foam] if foam >= 0 else null), _text(frames[same]["keep"][0]), "FUSE's FOAM may stay where it lay")
	watch_signals(live)
	live.play({"do": "keep", "play": foam})
	assert_eq(live.after.aftermath.stand.lasting.back()["kind"], "RUBBLE", "and it stays")
	assert_eq(live.model.frames[-1]["phase"], "kept")
	live.play({"do": "step"})
	await get_tree().process_frame
	assert_signal_emitted(live, "left", "one is all this raid allows")
	assert_eq(live.moves.size(), same, "all the player did, in order")
	assert_eq(live.moves[-1]["do"], "keep")
	var again := RaidB.open(judge.order_of(order), judge.ground, RULES)
	var kept: Array[Dictionary] = []
	kept.assign(JSON.parse_string(JSON.stringify(live.moves)))
	assert_eq(RaidBInput.replay(again, kept), "", "the saved moves alone")
	assert_eq(again.state.phase, RaidBState.Phase.DONE)
	RaidBAfter.count(NUMBERS, again.state, Array(NUMBERS.titles.keys(), TYPE_STRING, &"", null))
	assert_gt(_plays(live.raid.state)[4].size(), 0, "there are plays to compare")
	assert_eq(_plays(again.state), _plays(live.raid.state), "give the same raid again, without board and looks ahead")


## How the raid ended and what every act of ours bought that may leave something; a raid of a save notes no others, and counts these when asked. What an act gained us (`bought`) is only for the live report.
static func _plays(s: RaidBState) -> Array:
	return [s.evidence, s.steps, s.result.cost, s.combos.size(), s.plays.filter(func(p: RaidBPlay) -> bool: return NUMBERS.leaves.has(p.piece)).map(func(p: RaidBPlay) -> Array: return [p.piece, p.corner, p.street, p.lost, p.out, p.crowd, p.units])]


## The campaign the raid was made from, as far as the recording says.
static func _stand(o: RaidBOrder) -> RaidBStand:
	var s := RaidBStand.new()
	s.held = o.held
	s.open = o.open
	s.wanted = o.streets.target
	s.raids = o.raid
	s.lasting = o.lasting
	s.crew = o.crew
	s.upgrades = o.upgrades
	s.hq = o.hq
	s.campaign_seed = o.world.seed_number
	return s


## The fields in which two frames are not the same, with both values.
func _differs(told: Dictionary, played: Dictionary) -> PackedStringArray:
	var want := _bare(told)
	var got := _bare(played)
	var out: PackedStringArray = []
	for k: String in want:
		if _text(want[k]) != _text(got.get(k)):
			out.append("%s: %s, not %s" % [k, _text(got.get(k)).left(160), _text(want[k]).left(160)])
	for k: String in got:
		if not want.has(k):
			out.append("%s is not in the recording" % k)
	return out


## The frame without what is known not to be the same.
static func _bare(f: Dictionary) -> Dictionary:
	var out := f.duplicate(true)
	for u: Dictionary in out["units"]:
		for k: String in GONE if u["out"] else []:
			u.erase(k)
	(out.get("result", {}) as Dictionary).erase("combos")  # the report's lines on them are ours alone, see `named`
	out.erase("trap_corners")  # not in the browser; test_raid_last_hand asks the rules
	out.erase("side_streets")  # neither; test_raid_sides
	out.erase("would")  # neither; test_raid_last_hand
	return out


## Its text with the keys in order: which key comes first says nothing.
static func _text(v: Variant) -> String:
	return JSON.stringify(v, "", true)
