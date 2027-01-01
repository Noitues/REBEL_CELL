extends SceneTree
## Records the saves of `tests/fixtures/saves/old_raid`: a campaign played until it is in the middle of an old raid, and one on the page after.
## godot --headless --path . -s tools/raid_b/old_raid_saves.gd

const DRIVER := "res://tests/helpers/b_flow_driver.gd"
const CITY := "res://scripts/city3d/b_city_source.gd"
const OUT := "res://tests/fixtures/saves/old_raid/%s.json"
const SEEDS := 12
const MOST_MOVES := 3000


func _initialize() -> void:
	await process_frame  # both need the autoloads
	var driver: GDScript = load(DRIVER)
	var city: GDScript = load(CITY)
	var found: Dictionary[String, bool] = {}
	for n in range(1, SEEDS + 1):
		var gs := BCampaignSession.new_campaign(n, null, null, city.call("maker"))
		for i in MOST_MOVES:
			var kind := _kind(gs)
			if kind != "" and not found.has(kind):
				found[kind] = true
				var f := FileAccess.open(OUT % kind, FileAccess.WRITE)
				f.store_string(BCampaignSave.to_text(BCampaignSave.save(gs)))
				print("%s: campaign %d, %d moves" % [kind, n, gs.inputs.size()])
			var m: String = driver.next_move(gs)
			if found.size() == 3 or m == "" or gs.c.screen == BCampaignState.SCREEN_END:
				break
			gs.move(m)
		if found.size() == 3:
			break
	quit()


## What the campaign would be a good example of now.
func _kind(gs: BCampaignSession) -> String:
	if gs.c.screen == BCampaignState.SCREEN_RAID and gs.inputs[-1] == "round":
		return "later_stop" if gs.raid.later_stop() else "raid"
	if gs.c.screen == BCampaignState.SCREEN_AFTER and gs.c.crew.any(func(o: BOperativeState) -> bool: return not o.offers.is_empty()):
		return "after"
	return ""
