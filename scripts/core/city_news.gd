class_name CityNews
extends RefCounted
## What the city has to tell: the difference between the state it showed last and the one that is true now, in one order for ever:
## won, got, paid, next (docs/storyboards/transitions/E2_what_changed.md). Pure: no view works out a change by itself.
## Lost ground is not told here: a raid's own return does that (F6).


## The news from `before` to `now` with their times by `look`. `rest_moves`: the camera's REST is another one with the new lamps.
static func between(before: CityShown, now: CityShown, look: CityNewsLookData, rest_moves: bool = false) -> Array[CityNewsItem]:
	var out: Array[CityNewsItem] = []
	var won := _new(before.ours, now.ours)
	for id in won:
		var item := CityNewsItem.new(CityNewsItem.Kind.GROUND, look.ground)
		item.site = id
		out.append(item)
	for id in _sorted(now.locked.keys()):
		if before.locked.get(id, &"") != now.locked[id]:
			var item := CityNewsItem.new(CityNewsItem.Kind.PERSON, look.photo + look.padlock)
			item.person = id
			item.site = now.locked[id]
			item.level = id in now.levels and id not in before.levels
			item.seconds += look.chevrons if item.level else 0.0
			out.append(item)
	for n in now.powers_lost:
		if n not in before.powers_lost:
			var item := CityNewsItem.new(CityNewsItem.Kind.POWER, look.power)
			item.number = n
			out.append(item)
	if now.choices > before.choices:
		var item := CityNewsItem.new(CityNewsItem.Kind.CHOICE, look.choice)
		item.number = now.choices
		out.append(item)
	for id in _new(before.crew, now.crew):
		var item := CityNewsItem.new(CityNewsItem.Kind.RECRUIT, look.recruit)
		item.person = id
		out.append(item)
	if now.heat != before.heat:
		var item := CityNewsItem.new(CityNewsItem.Kind.HEAT, look.heat)
		item.number = before.heat
		item.to = now.heat
		out.append(item)
	if now.raid_due:
		if not before.raid_due and not now.raid_waits:
			out.append(CityNewsItem.new(CityNewsItem.Kind.RAID, look.raid))
	else:
		_next(out, before, now, look, rest_moves)
	var t := 0.0
	for item in out:
		item.at = t
		t = item.end() + look.gap
	return out


## What can be done now and could not before: new lamps, a new tier, their HQ. One of them, the greatest: it opens all lamps.
static func _next(out: Array[CityNewsItem], before: CityShown, now: CityShown, look: CityNewsLookData, rest_moves: bool) -> void:
	var lamps := _new(before.free, now.free)
	var item: CityNewsItem = null
	if now.hq_open and not before.hq_open:
		item = CityNewsItem.new(CityNewsItem.Kind.HQ_OPEN, look.hq_open)
	elif now.tier > before.tier:
		item = CityNewsItem.new(CityNewsItem.Kind.TIER, look.tier_alone if lamps.is_empty() else look.tier)
	elif not lamps.is_empty():
		item = CityNewsItem.new(CityNewsItem.Kind.LAMPS, look.lamps + (look.rest if rest_moves else 0.0))
	if item != null:
		item.number = now.tier
		item.sites = lamps
		out.append(item)


## How long all of `news` take (seconds).
static func seconds(news: Array[CityNewsItem]) -> float:
	return 0.0 if news.is_empty() else news.back().end()


## The state the city has shown once the news are told or skipped: all of `now`, but while a raid is at hand what can be done next
## stays untold, so that it is news when the raid is over.
static func shown_after(before: CityShown, now: CityShown) -> CityShown:
	var s := now.copy()
	if now.raid_due:
		s.free = before.free.filter(func(id: StringName) -> bool: return id in now.free)
		s.tier = mini(before.tier, now.tier)
		s.hq_open = before.hq_open and now.hq_open
	return s


static func _new(before: Array[StringName], now: Array[StringName]) -> Array[StringName]:
	return _sorted(now.filter(func(id: StringName) -> bool: return id not in before))


static func _sorted(ids: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(ids)
	IdSort.sort_ids(out)
	return out
