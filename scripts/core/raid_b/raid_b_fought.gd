class_name RaidBFought
extends RefCounted
## A raid that was played, as one input of the campaign: only what the player did in it (`RaidBInput`). The campaign opens the raid it is waiting for itself,
## plays it again, closes it (`RaidBAfter`), lets the kept works stay (`RaidBKeep`) and goes on. The picture never hands over a result.

## The move of the campaign that hands it over (`BCampaignSession.move`): this, a colon and the list of moves as JSON.
const MOVE := "raid_b"
const CITY := "res://content/city/city.json"
const KEEP := "keep"
const NOTHING := "nothing"
const WHY_NONE := "No raid is waiting."
const WHY_NO_WAY := "No way leads to us."
const WHY_NOT_OVER := "The raid is not over."
const WHY_AFTER := "This is not said after a raid."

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


## Plays the waiting raid of `gs` with these moves and takes it into the campaign. Returns why not, or "". When not, nothing is changed.
static func take(gs: BCampaignSession, moves: Array[Dictionary]) -> String:
	var next := RaidBNext.new(ground())
	var last := next.rules.last_kind
	var reads := RaidBCampaign.in_the_city()
	var now := reads.waiting(gs, last)
	if now == null:
		return WHY_NONE
	var w := city()
	var order := next.order(w, now.stand, now.kind, now.hard)
	if order == null:
		return WHY_NO_WAY
	RaidBShop.hand_over(now.stand, order)
	var rules := load(RaidBData.CONFIG_PATH) as RaidBData
	var raid := RaidB.open(order, ground(), rules)
	var no := RaidBInput.replay(raid, moves)
	if no != "":
		return no
	if raid.state.phase != RaidBState.Phase.DONE:
		return WHY_NOT_OVER
	var numbers := load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData
	var kept: Array[String] = []
	for move in moves:
		if move["do"] == KEEP:
			kept.append(move["work"]["kind"])
	RaidBAfter.count(numbers, raid.state, kept)
	var after := RaidBAfter.close(next, numbers, now.stand, raid.state, now.is_extra)
	# with nothing kept and no wreck there is nothing that could stay: then nobody need ask what the raid after this one would be like
	if not after.is_over() and not (kept.is_empty() and after.wrecks.is_empty()):
		var then := reads.following(gs, last)
		var following := next.order(w, after.stand, then.kind, then.hard)
		if following != null:
			no = _keep(RaidBKeep.new(ground(), numbers, rules, after, following, 0, raid.state.map), moves)
			if no != "":
				return no
	reads.take(gs, now.stand, after)
	gs.raid_left = {}
	if gs.c.screen != BCampaignState.SCREEN_END:
		RaidBGains.won_raid(gs, after.result, reads.following(gs, last).kind)
		gs.raid.after_done()
	return ""


## What the player let stay, after the raid itself.
static func _keep(keep: RaidBKeep, moves: Array[Dictionary]) -> String:
	var from := moves.find_custom(func(q: Dictionary) -> bool: return q["do"] in RaidBInput.AFTER)
	for move in moves.slice(from) if from >= 0 else ([] as Array[Dictionary]):
		match move["do"]:
			KEEP:
				var no := keep.keep(move["work"])
				if no != "":
					return no
			NOTHING:
				keep.nothing()
			_:
				return WHY_AFTER
	return ""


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
