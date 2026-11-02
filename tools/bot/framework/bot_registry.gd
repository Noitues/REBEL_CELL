class_name BotRegistry
extends RefCounted
## BOT2: profile -> screen kind -> workers. Managers never name a worker; they ask here and take the first non-empty choice of the
## screen's workers, in order. Swapping a worker (a screen got a small design change or a balance update) is one line in
## `_fight_worker` / `_screen_workers`. The raid workers come from RaidProfiles (RB1: the beats, PLAN, RESPONSE and HQ workers, asked
## in order); the first-option raid worker is last in line, so a raid screen always gets a move.

const PROFILES: Array[String] = ["novice", "greedy", "lookahead", "strong", "strong2"]


static func profiles() -> Array[String]:
	return PROFILES


## The workers of `screen` under `profile`, in asking order (empty when none answers). `cache` holds the built tables.
static func workers_for(profile: String, screen: String, cache: Dictionary) -> Array[BotWorker]:
	if not cache.has(profile):
		cache[profile] = _build(profile)
	var out: Array[BotWorker] = []
	out.assign(cache[profile].get(screen, []))
	return out


static func _build(profile: String) -> Dictionary:
	var table: Dictionary = {}
	var workers: Array[BotWorker] = [_fight_worker(profile)]
	if profile == "strong" or profile == "strong2":
		var hq := HqStrong.new()  # asked before HqDefault, which stays as its fallback
		hq.protect_rank3 = profile == "strong2"
		workers.append(hq)
	workers.append_array(_screen_workers())
	workers.append_array(RaidProfiles.workers(profile))
	workers.append(RaidFirstOption.new())  # the last resort of a raid screen
	for w in workers:
		for sc in w.screens():
			if not table.has(sc):
				table[sc] = []
			(table[sc] as Array).append(w)
	return table


static func _fight_worker(profile: String) -> BotWorker:
	match profile:
		"novice":
			return FightNovice.new()
		"lookahead":
			return FightLookahead.new()
		"strong", "strong2":
			return FightStrong.new()
	return FightGreedy.new()


## The screen workers every profile shares today (the profiles differ in the fight and raid workers; a profile that plays another
## screen differently adds its worker here under that profile).
static func _screen_workers() -> Array[BotWorker]:
	return [Transition.new(), HqDefault.new(), RouteDefault.new(), LootDefault.new(), EventDefault.new(), RestDefault.new(),
		WorkshopDefault.new()]
