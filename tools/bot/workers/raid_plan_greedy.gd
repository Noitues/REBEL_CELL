class_name RaidPlanGreedy
extends RaidPlanWorker
## RB1 raid bots, profile `greedy`: the PLAN target is the placement whose preview (its HOLD forecast, every outcome counted the
## same) scores best by RaidSearch.score (HOME, Sites kept, Heat, INFECTED); a tie takes the lower placement id.


func pick(_flow: TideRaidFlow, _ctx: BotContext, _placements: Array, keys: Array, shallow: Array) -> Array:
	return [RaidSearch.best_index(shallow, keys), {"how": "hold_preview"}]
