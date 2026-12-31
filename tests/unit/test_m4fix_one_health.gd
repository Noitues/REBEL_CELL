extends GutTest
## M4FIX (designer 2026-12-10): one health number per mode. In a netrun the only health is the operative's integrity: the HUD
## (BGame.run_health) reads the fight's OPERATIVE number (the integrity scale, live in a fight); a lost netrun fight and the street
## around it never change HQ integrity. Raids keep changing HQ integrity (the raid rule tests, unchanged).

const SEED := 2
const MAX_MOVES := 400


## A golden-mode campaign driven to the start of its first street (no guided fight); the session, or null.
func _first_street() -> BCampaignSession:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(SEED)
	d.gs.guided_first = false
	for n in range(MAX_MOVES):
		if d.gs.c.street != null:
			return d.gs
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(d.gs.move(m)["ok"]):
			return null
	return null


func _fight_node(gs: BCampaignSession) -> StreetNodeState:
	for n in gs.c.street.next_nodes():
		if n.is_fight():
			return n
	return null


func test_the_hud_reads_the_operatives_integrity_on_the_fights_scale() -> void:
	var gs: BCampaignSession = _first_street()
	assert_not_null(gs, "a first street starts")
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	var run: Dictionary = BGame.run_health(gs)
	assert_eq(int(run["max"]), seam.integrity_scale, "the street map shows the fight's scale")
	assert_eq(int(run["hp"]), FwStreetAdapter.integrity_in(gs.c.street.hp, gs.c.street.max_hp, seam.integrity_scale))
	var n: StreetNodeState = _fight_node(gs)
	assert_not_null(n, "the first street offers a fight")
	assert_true(bool(gs.ss.enter_node(n)["ok"]))
	assert_not_null(gs.ss.fw, "the fight is the four-wedge one")
	run = BGame.run_health(gs)
	assert_eq(int(run["hp"]), gs.ss.fw.state.integrity, "in the fight the HUD reads the OPERATIVE box's number")
	assert_eq(int(run["hp"]), gs.ss.fw.integ_in, "a fresh street starts at the same number the street map showed")


func test_a_lost_netrun_fight_leaves_hq_integrity_alone() -> void:
	var gs: BCampaignSession = _first_street()
	assert_not_null(gs)
	var hq: int = gs.c.hq_hp
	var hq_max: int = gs.c.hq_max
	var n: StreetNodeState = _fight_node(gs)
	assert_true(bool(gs.ss.enter_node(n)["ok"]))
	gs.ss.fw.state.integrity = 0
	gs.ss.fw.state.down = true
	gs.ss.fw.state.outcome = "lost"
	assert_eq(int(BGame.run_health(gs)["hp"]), 0, "a lost fight shows 0 operative integrity")
	assert_true(bool(gs.move("continue")["ok"]), "the loss is taken")
	assert_eq(gs.c.hq_hp, hq, "HQ integrity is the same after a lost netrun fight")
	assert_eq(gs.c.hq_max, hq_max)
	# and in the netrun the HUD shows the operative's number only (the loss moved the operative, never HQ)
	if gs.c.street != null:
		var after: Dictionary = BGame.run_health(gs)
		assert_eq(int(after["hp"]), FwStreetAdapter.integrity_in(gs.c.street.hp, gs.c.street.max_hp, int(after["max"])))


func test_the_pages_of_a_netrun_say_the_health_the_bar_says() -> void:
	var gs: BCampaignSession = _first_street()
	assert_not_null(gs)
	assert_ne(gs.c.street.max_hp, int(BGame.run_health(gs)["max"]), "the run counts on another scale than the bar, else this proves nothing")
	assert_eq(gs.shown_health(gs.c.street.max_hp), int(BGame.run_health(gs)["max"]))
	gs.c.street.hp -= 4
	assert_eq(gs.shown_health(gs.c.street.hp), int(BGame.run_health(gs)["hp"]))
	gs.c.offer = StreetOfferState.new()
	var shop := BOfferView.new()
	shop.gs = gs
	var said: String = shop._read_of("patch", "")["sub"]
	shop.free()
	assert_string_contains(said, "%d/%d" % [int(BGame.run_health(gs)["hp"]), int(BGame.run_health(gs)["max"])], "the shop's MED PATCH")
