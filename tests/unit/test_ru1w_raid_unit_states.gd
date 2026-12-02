extends GutTest
## RU1W: the raid board's unit icon variant follows live unit state (walker_shield while the shield pool holds, rover_hidden
## while STEALTH hides it, swarm / swarm2 / swarm1 by bodies left), through the function the board calls
## (RaidLookMarks.unit_icon_type, via RaidBoardLook.units()), fed from the frame fields the resolver keeps. Levers 0: base icon.

const FIX := "res://tests/fixtures/b_raid_v51/raids.json"

var K: RaidContent = null
var _start: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	_start = (raids[0] as Dictionary)["start"]


func _first_frame_unit(levers: Array, key: String) -> Dictionary:
	var s: BRaidState = BRaidState.from_page(_start, K.cfg, K)
	s.lv.r_dmg_type = levers[0]
	s.lv.r_shield = levers[1]
	s.lv.r_behavior = levers[2]
	s.d["corp"] = []
	s.d["waves"][int(s.d["round"]) - 1] = [{"k": key, "lane": 1}]
	for o in s.d["ops"]:
		o["spot"] = null
	var ev: Variant = RaidRoundResolver.new().run(s, K)
	assert_not_null(ev, "the round runs")
	for f in (ev as Dictionary)["frames"]:
		for u in f["units"]:
			if String(u["k"]) == key:
				return u
	return {}


func _icon(u: Dictionary) -> String:
	return RaidLookMarks.unit_icon_type(RaidLook.shared(), u)


func test_walker_shield_while_the_pool_holds() -> void:
	var u: Dictionary = _first_frame_unit([0, 1, 0], "A")
	assert_gt(int(u["sh"]), 0, "the frame carries the pool")
	assert_eq(_icon(u), RaidVehicle.WALKER_SHIELD)
	u["sh"] = 0
	assert_eq(_icon(u), RaidVehicle.WALKER, "shield to 0: the plain walker")


func test_walker_base_when_shield_lever_is_off() -> void:
	var u: Dictionary = _first_frame_unit([0, 0, 0], "A")
	assert_eq(int(u["sh"]), 0)
	assert_eq(_icon(u), RaidVehicle.WALKER)


func test_rover_hidden_until_revealed() -> void:
	var u: Dictionary = _first_frame_unit([0, 0, 1], "Z")
	assert_true(bool(u["hid"]), "STEALTH hides it")
	assert_eq(_icon(u), RaidVehicle.ROVER_HIDDEN)
	u["hid"] = false
	assert_eq(_icon(u), RaidVehicle.ROVER, "revealed: the plain rover")


func test_rover_base_when_behavior_lever_is_off() -> void:
	var u: Dictionary = _first_frame_unit([0, 0, 0], "Z")
	assert_false(bool(u["hid"]))
	assert_eq(_icon(u), RaidVehicle.ROVER)


func test_swarm_icon_follows_bodies_left() -> void:
	var u: Dictionary = _first_frame_unit([0, 0, 1], "N")
	assert_gt(int(u["bodies"]), 0, "the frame carries the bodies left")
	var pack: Array = [{"id": 1, "pk": 1, "dead": false}, {"id": 2, "pk": 1, "dead": false}, {"id": 3, "pk": 1, "dead": false}]
	var expect: Array[String] = [RaidVehicle.SWARM, RaidVehicle.SWARM2, RaidVehicle.SWARM1]
	for i in 3:
		var left: int = RaidRoundResolver.bodies_left(pack, pack[2])
		assert_eq(left, 3 - i)
		assert_eq(_icon({"k": "N", "bodies": left}), expect[i], "%d bodies" % left)
		pack[i]["dead"] = true
	assert_eq(RaidRoundResolver.bodies_left([{"id": 5, "dead": false}], {"id": 5}), 0, "no pack: no swarm state")


func test_a_swarm_pack_draws_as_one_mark() -> void:
	# VP1 (4A): the frame marks each body with its pack ("pk"); the board draws the pack's first body only
	var u: Dictionary = _first_frame_unit([0, 0, 1], "N")
	assert_true(u.has("pk"), "the frame carries the pack id")
	var fr: Array = [{"id": 1, "pk": 1}, {"id": 2, "pk": 1}, {"id": 3, "pk": 1}, {"id": 4, "pk": -1}, {"id": 5, "pk": 5}]
	var leads: Array = RaidLookMarks.pack_leads(fr)
	var ids: Array = []
	for x in leads:
		ids.append(int(x["id"]))
	assert_eq(ids, [1, 4, 5], "one mark per pack, lone units untouched, in order")


func test_swarm_base_when_behavior_lever_is_off() -> void:
	var u: Dictionary = _first_frame_unit([0, 0, 0], "N")
	assert_eq(int(u["bodies"]), 0, "no pack")
	assert_eq(_icon(u), RaidVehicle.SWARM, "behaviorRule 0: the base icon")
	assert_eq(_icon({"k": "N"}), RaidVehicle.SWARM, "no state given: the base icon")
