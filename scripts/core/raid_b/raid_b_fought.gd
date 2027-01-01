class_name RaidBFought
extends RefCounted
## A raid that was played, as one input of the campaign: only what the player did in it (`RaidBInput`). The campaign opens the raid it is waiting for itself,
## plays it again, closes it, lets the kept works stay (`RaidBVerdict`) and goes on. The picture never hands over a result.

## The move of the campaign that hands it over (`BCampaignSession.move`): this, a colon and the list of moves as JSON.
const MOVE := "raid_b"
const CITY := "res://content/city/city.json"
const WHY_NONE := "No raid is waiting."

static var _ground: RaidBGround = null
static var _city: RaidBWorld = null


## The ground of the one city, made once and never changed after that.
static func ground() -> RaidBGround:
	if _ground == null:
		var rules := load(RaidBGroundData.CONFIG_PATH) as RaidBGroundData
		_ground = RaidBGround.new(RaidBCity.new(RaidBoardCity.read(CITY), rules), rules)
	return _ground


## The districts of the one city, drawn once and never changed after that.
static func city() -> RaidBWorld:
	if _city == null:
		_city = ground().the_city()
	return _city


## Moves as the raid takes them, from their text: JSON knows only floats, a raid only whole numbers.
static func moves_of(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var told := JSON.new()  # says nothing of a broken text but its answer
	if told.parse(text) == OK and told.data is Array:
		for q: Variant in _whole(told.data):
			if q is Dictionary and q.has("do"):
				out.append(q)
	return out


## The waiting raid of `gs` was played with these moves and is over: what the campaign will make of it is worked out beside the picture, so that it is there
## when the player leaves. It changes nothing; who takes the raid with other moves, or never asked, gets the same as without it.
static func look_ahead(gs: BCampaignSession, moves: Array[Dictionary]) -> void:
	var verdict := _verdict(gs, moves)
	if verdict == null:
		return
	if gs.raid_beside == null:
		gs.raid_beside = RaidBAside.new()
	gs.raid_beside.take()  # an older answer is out of date, and as long as it lies there the next question waits
	gs.raid_beside.ask(func() -> RaidBVerdict: return verdict.judge())  # this holds it, its method alone would not


## Plays the waiting raid of `gs` with these moves and takes it into the campaign. Returns why not, or "". When not, nothing is changed.
static func take(gs: BCampaignSession, moves: Array[Dictionary]) -> String:
	var verdict := _verdict(gs, moves)
	if verdict == null:
		return WHY_NONE
	var ahead := _worked_out(gs, verdict.asked)
	verdict = ahead if ahead != null else verdict.judge()
	if verdict.why != "":
		return verdict.why
	var last := ground().rules.last_kind
	var reads := RaidBCampaign.in_the_city()
	reads.take(gs, reads.waiting(gs, last).stand, verdict.after)
	gs.raid_left = {}
	if gs.c.screen != BCampaignState.SCREEN_END:
		RaidBGains.won_raid(gs, verdict.after.result, reads.following(gs, last).kind)
		gs.raid.after_done()
	return ""


## The question to the raid that waits; null when none does.
static func _verdict(gs: BCampaignSession, moves: Array[Dictionary]) -> RaidBVerdict:
	var last := ground().rules.last_kind
	var reads := RaidBCampaign.in_the_city()
	var now := reads.waiting(gs, last)
	if now == null:
		return null
	var rules := load(RaidBData.CONFIG_PATH) as RaidBData
	var numbers := load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData
	return RaidBVerdict.new(ground(), city(), rules, numbers, now, reads.following(gs, last), moves)


## The newest answer of `look_ahead`, waited for, if that was `asked`; it serves once.
static func _worked_out(gs: BCampaignSession, asked: String) -> RaidBVerdict:
	var newest: RaidBVerdict = null
	while gs.raid_beside != null and gs.raid_beside.is_busy():
		newest = gs.raid_beside.finish().value
	gs.raid_beside = null
	return newest if newest != null and newest.asked == asked else null


static func _whole(of: Variant) -> Variant:
	if of is float:
		return int(of)
	if of is Array:
		return (of as Array).map(_whole)
	if of is Dictionary:
		var out := {}
		for k: Variant in of:
			out[k] = _whole(of[k])
		return out
	return of
