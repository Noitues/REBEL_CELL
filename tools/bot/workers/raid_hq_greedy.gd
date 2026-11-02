class_name RaidHqGreedy
extends RaidHqWorker
## RB1 raid bots, profiles `greedy` and `search`: the HQ-step plan whose end state scores best (RaidSearch.score); a tie takes the
## lower move id. (The search profile uses it too: the next raid's draw is not known at the HQ step, so there is nothing deeper to
## search here.)


func pick(_flow: TideRaidFlow, _ctx: BotContext, ids: Array, values: Array) -> Array:
	return [RaidSearch.best_index(values, ids), {"how": "best_end_state"}]
