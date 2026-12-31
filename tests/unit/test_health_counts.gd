extends GutTest
## The most health somebody can have counts in the four-wedge fight (`FwSeamConfigData.health_counts`, off).

const OFF := preload("res://content/config/fw_seam_config.tres")


func _seam(on: bool) -> FwSeamConfigData:
	var out: FwSeamConfigData = OFF.duplicate()
	out.health_counts = on
	return out


## A campaign with a runner of class `cls` and level `level` on their first street.
func _out(cls: String, level: int, on: bool, cards: Array[String] = []) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(2)
	gs.fw_seam = _seam(on)
	gs.move("op:GUNNER")
	gs.move("start")
	var o: BOperativeState = gs.c.crew[0]
	o.cls = cls
	o.lv = level
	for k in cards:
		o.deck.append(TakeoverCardState.make(900 + o.deck.size(), k, 0))
	for s: Dictionary in gs.c.sites:
		if gs.site_why(String(s["id"]), o.id).is_empty():
			gs.move("site:%s@%d" % [s["id"], o.id])
			break
	assert_not_null(gs.c.street)
	return gs


func test_it_ships_off_and_everybody_has_15() -> void:
	assert_false(OFF.health_counts)
	for cls: String in ["FIXER", "HACKER", "GUNNER", "SAPPER"]:
		var gs := _out(cls, 5, false)
		assert_eq(gs.run_health(), {"hp": 15, "max": 15})
		assert_eq(gs.full_integrity(gs.c.crew[0]), 15)


func test_every_part_counts_by_itself() -> void:
	for told: Array in [["GUNNER", 1, 15], ["SAPPER", 1, 15], ["FIXER", 1, 16], ["HACKER", 1, 14], ["FIXER", 3, 18], ["HACKER", 5, 18]]:
		assert_eq(_out(told[0], told[1], true).run_health(), {"hp": told[2], "max": told[2]}, str(told))
	var energy: Array[String] = ["U_ENERGY"]
	var echo: Array[String] = ["U_ECHO"]
	for cls: String in ["GUNNER", "HACKER", "FIXER"]:
		var plain: int = _out(cls, 1, true).run_health()["max"]
		assert_eq(_out(cls, 1, true, energy).run_health()["max"], plain - 1, "3 health is 1 integrity for a " + cls)
		assert_eq(_out(cls, 1, true, echo).run_health()["max"], plain - 2)
	var gs := _out("HACKER", 1, true)
	assert_eq(gs.ss.integrity_full(gs.c.crew[0], 8), 18, "the hack of the HQ street gives 4")


func test_the_fight_starts_with_it_and_hands_back_what_is_left() -> void:
	var gs := _out("FIXER", 3, true)
	gs.move("go:%d" % gs.c.street.next_nodes()[0].id)
	if gs.ss.fw == null:
		fail_test("the first room is a fight")
		return
	assert_eq(gs.ss.fw.state.integrity, 18)
	var s := gs.c.street
	for full in range(9, 25):
		var most := full * 2 + 1
		for left in range(1, full + 1):
			var health := FwStreetAdapter.hp_out(most, most, full, left)
			assert_eq(FwStreetAdapter.integrity_in(health, most, full), left, "%d of %d" % [left, full])
	assert_eq(s.integrity_full, 18)


func test_a_heal_is_whole_integrity() -> void:
	for cls: String in ["FIXER", "HACKER", "GUNNER"]:
		var gs := _out(cls, 2, true)
		var s := gs.c.street
		var full: int = s.integrity_full
		for left in range(1, full + 1):
			for told: Array in [[6, 3], [5, 3]]:
				s.hp = FwStreetAdapter.hp_of(left, s.max_hp, full)
				gs.ss.heal_run(told[0])
				assert_eq(gs.run_health()["hp"], mini(full, left + told[1]), "%s %d of %d, heal %d" % [cls, left, full, told[0]])


func test_a_heal_is_told_as_the_bar_shows_it() -> void:
	for on: bool in [false, true]:
		for cls: String in ["FIXER", "HACKER", "GUNNER"]:
			var gs := _out(cls, 2, on)
			var s := gs.c.street
			for hp in range(1, s.max_hp + 1):
				for n: int in [5, 6]:
					s.hp = hp
					var told := gs.ss.heal_gives(n)
					var had: int = gs.run_health()["hp"]
					assert_eq(s.hp, hp, "asking heals nobody")
					gs.ss.heal_run(n)
					assert_eq(gs.run_health()["hp"], had + told, "%s %d of %d, heal %d" % [cls, hp, s.max_hp, n])
			assert_eq(gs.ss.heal_gives(6), 0, "nothing at full health")
			assert_eq(BEventPage.effect_text({"verb": "HEAL", "n": 6}, gs.ss), "heal 0")
