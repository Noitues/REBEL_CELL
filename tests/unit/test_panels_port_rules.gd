extends GutTest
## Slice 2 (docs/storyboards/PORT_PANELS.md): what the panels read of the port. BENCH, FIELD and SELL say on every screen what the move would answer; the
## ARCHIVE meets the machine of a four-wedge fight and keeps whoever did not come back, through a save too.

const SEED := 2


func after_each() -> void:
	BCampaignSession.dev_allowed = false


## A city campaign driven until a four-wedge fight is on (null when none comes).
func _to_fight() -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	var d := BJumpDriver.new()
	d.gs = g
	for i in 200:
		if g.c.screen == BCampaignState.SCREEN_FIGHT and g.ss != null and g.ss.fw != null:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


func test_crew_moves_are_refused_in_a_fight_before_they_are_made() -> void:
	var g: BCampaignSession = _to_fight()
	assert_not_null(g)
	if g == null:
		return
	for o in g.c.crew:
		for a in ["bench", "field", "sell"]:
			var why: Dictionary = g.crew_why(a, str(o.id))
			assert_eq(String(why.get("why", why.get("reason", ""))), BCampaignSession.WHY_SCREEN, "%s is refused by the screen" % a)
			assert_false(bool(g.move("%s:%d" % [a, o.id])["ok"]), "and the move answers the same")


func test_the_archive_meets_the_machine_and_keeps_the_lost() -> void:
	var g: BCampaignSession = _to_fight()
	assert_not_null(g)
	if g == null:
		return
	var foe: String = g.ss.fw.enemy_id
	var place: String = g.c.street.name
	assert_eq(g.archive.status(BArchiveLog.K_ENEMIES, foe), BArchiveLog.SEEN)
	assert_eq(g.archive.lost.size(), 0)
	g.c.safety_net = false
	var o: BOperativeState = g.ss.runner()
	assert_true(bool(g.move(BJumpDriver.DEV_LOSE)["ok"]))
	if g.c.op(o.id) != null:
		assert_true(bool(g.move(BJumpDriver.MOVE_CONTINUE)["ok"]))
	assert_null(g.c.op(o.id), "the runner is gone")
	assert_eq(g.archive.lost.size(), 1)
	var e: Dictionary = g.archive.lost[0]
	var who: BOperativeState = BArchiveLog.person_of(e)
	assert_eq([who.id, who.cs, who.cls, who.lv], [o.id, o.cs, o.cls, o.lv])
	assert_eq([String(e["place"]), String(e["enemy"])], [place, foe], "where, and to whom")
	var kept := BArchiveLog.new()
	kept.merge_dict(JSON.parse_string(JSON.stringify(g.archive.to_dict())))
	kept.merge_dict(g.archive.to_dict())
	assert_eq(kept.lost.size(), 1, "once, also when a replay finds them again")
	assert_eq(BArchiveLog.person_of(kept.lost[0]).cs, o.cs)
