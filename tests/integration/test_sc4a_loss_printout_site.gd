extends GutTest
## SC4a: the lost-netrun printout names the run's own street (the site the street was launched from), never another one.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SEED := 7
const MAX_MOVES := 600


func after_each() -> void:
	BView.free_buried()


func test_printout_site_row_is_the_runs_street() -> void:
	var gs := BCampaignSession.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.street != null:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	var s: StreetState = gs.c.street
	assert_not_null(s, "a street was launched")
	if s == null:
		return
	var site: Dictionary = gs.c.site(s.site_id)
	assert_false(site.is_empty())
	assert_eq(s.name, String(site["name"]), "the street carries its site's name")
	var p: BLossPrintout = add_child_autofree(BLossPrintout.new().setup(gs))
	var texts: PackedStringArray = []
	for l in p.lines:
		texts.append(l.text)
	var want: String = "%s  T%d" % [String(site["name"]), s.d_st]
	assert_true(texts.has(want), "the SITE row reads the run's street: %s in %s" % [want, str(texts)])
