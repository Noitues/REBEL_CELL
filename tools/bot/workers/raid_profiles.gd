class_name RaidProfiles
extends RefCounted
## RB1 raid bots: the raid workers of each profile, for the bot registry (bot_registry.gd includes this map; managers never name a
## worker). A manager asks the workers in order and takes the first non-empty choice. `lookahead` (the contract's top profile
## name) plays the raid with the search workers. Swapping a worker = one line here.

const PROFILES: Array[String] = ["novice", "greedy", "search"]


## The raid workers of `profile` (the novice ones for an unknown profile).
static func workers(profile: String) -> Array[BotWorker]:
	var out: Array[BotWorker] = [RaidBeatWorker.new()]
	match profile:
		"greedy":
			out.append_array([RaidPlanGreedy.new(), RaidResponseGreedy.new(), RaidHqGreedy.new()])
		"search", "lookahead", "strong", "strong2":
			out.append_array([RaidPlanSearch.new(), RaidResponseSearch.new(), RaidHqGreedy.new()])
		_:
			out.append_array([RaidPlanNovice.new(), RaidResponseNovice.new(), RaidHqNovice.new()])
	return out
