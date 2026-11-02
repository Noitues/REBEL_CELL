class_name RaidPlanSearch
extends RaidPlanWorker
## RB1 raid bots, profile `search`: the raid search. Shallow stage: every placement's HOLD preview (RaidSearch.hold_value). Deep
## stage: the best RaidSearch.PRUNE_KEEP of them (shallow value, then placement id) are searched over this beat and the next two
## (RaidSearch.deep_value: for each sealed A the best RESPONSE once the REVEAL shows it, each outcome after its best HQ step), on
## copies of the core state, while RaidSearch.MAX_NODES outcome states last. The best deep value wins (tie: the lower placement id).


func pick(flow: TideRaidFlow, _ctx: BotContext, placements: Array, keys: Array, shallow: Array) -> Array:
	var raid := flow.raid
	var order: Array = range(placements.size())
	order.sort_custom(func(x: int, y: int) -> bool:
		var vx := float(shallow[x])
		var vy := float(shallow[y])
		if absf(vx - vy) > RaidSearch.EPS:
			return vx > vy
		return IdSort.less(keys[x], keys[y]))
	var nodes := 0
	var deep_vals: Array = []
	var deep_keys: Array = []
	var deep_idx: Array = []
	for j in mini(RaidSearch.PRUNE_KEEP, order.size()):
		if nodes >= RaidSearch.MAX_NODES:
			break
		var i: int = order[j]
		var dv := RaidSearch.deep_value(raid.ctx, raid.st, placements[i])
		nodes += int(dv[1])
		deep_vals.append(float(dv[0]))
		deep_keys.append(keys[i])
		deep_idx.append(i)
	var b := RaidSearch.best_index(deep_vals, deep_keys)
	var ds := RaidSearch.spread(deep_vals)
	return [int(deep_idx[b]), {"how": "search", "nodes": nodes, "searched": deep_vals.size(), "deep_value": float(deep_vals[b]),
		"deep_spread": float(ds["spread"]), "deep_gap": float(ds["gap"]), "budget_hit": nodes >= RaidSearch.MAX_NODES}]
