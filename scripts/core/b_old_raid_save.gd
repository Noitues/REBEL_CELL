class_name BOldRaidSave
extends RefCounted
## A campaign saved in the middle of a raid of the old kind, or on the page after one, opens where the game of today can go on: at the brief
## before that raid, with nothing of it done, or in the city after it, with nothing taken that was not answered. What comes out is again a
## campaign made of its seed and its moves, so it is saved and loaded like any other.

const CONTINUE := "continue"
const NO_RELIC := "relic:skip"

## The raid that was called last, and how many moves were made before it began (-1: it has not begun).
var _called: Dictionary = {}
var _before: int = -1


## The campaign in the save `d` (`BCampaignSave.load_save`), out of the old raid; or why it cannot be loaded.
static func open(d: Variant, K: TakeoverContent = null, RK: RaidContent = null, city_maker: Callable = Callable()) -> Variant:
	var watch := BOldRaidSave.new()
	var got: Variant = BCampaignSave.load_save(d, K, RK, city_maker, watch._see)
	if not got is BCampaignSession or not is_inside(got):
		return got
	var gs: BCampaignSession = got
	if gs.c.screen != BCampaignState.SCREEN_AFTER:
		got = BCampaignSave.load_save(BCampaignSave.shortened(d, watch._before), K, RK, city_maker)
		if got is BCampaignSession:
			(got as BCampaignSession).left_old_raid = true
		return got
	finish(gs)
	gs.left_old_raid = true
	return gs


## Leaves the page after an old raid: a relic nobody answered is not taken, a level that waits stays with its operative.
static func finish(gs: BCampaignSession) -> void:
	if not bool(gs.c.after["relicTaken"]) and not (gs.c.after["relics"] as Array).is_empty():
		gs.move(NO_RELIC)
	gs.move(CONTINUE)


## True in an old raid: while it is played, between two of its stops, or on the page after it.
static func is_inside(gs: BCampaignSession) -> bool:
	var screen := gs.c.screen
	return screen == BCampaignState.SCREEN_RAID or screen == BCampaignState.SCREEN_AFTER or screen == BCampaignState.SCREEN_BRIEF and gs.raid.later_stop()


## Watches the moves of a save being made again. A raid begins with the first move that sends the crew out or gives a site up.
func _see(gs: BCampaignSession, at: int) -> void:
	var raid := gs.c.rctx
	if not is_same(raid, _called):
		_called = raid
		_before = -1
	elif _before < 0 and not raid.is_empty() and (gs.c.screen != BCampaignState.SCREEN_BRIEF or int(raid.get("evacs", 0)) > 0):
		_before = at
