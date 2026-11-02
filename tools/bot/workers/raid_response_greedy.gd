class_name RaidResponseGreedy
extends RaidResponseWorker
## RB1 raid bots, profile `greedy`: the listed response row whose outcomes under the revealed sealed A score best (RaidSearch.score);
## a tie takes the lower response id.


func pick(_flow: TideRaidFlow, _ctx: BotContext, _rows: Array, keys: Array, shallow: Array) -> Array:
	return [RaidSearch.best_index(shallow, keys), {"how": "revealed_preview"}]
