class_name RaidResponseSearch
extends RaidResponseWorker
## RB1 raid bots, profile `search`: each listed response row looked at one beat further: its outcomes under the revealed sealed A,
## each after its best HQ step (RaidSearch.rows_value with the HQ step), on copies of the core state. Best wins (tie: lower id).


func pick(flow: TideRaidFlow, _ctx: BotContext, rows: Array, keys: Array, _shallow: Array) -> Array:
	var raid := flow.raid
	var a := flow.real_a()
	var deep: Array = []
	var nodes := 0
	for r: Dictionary in rows:
		var rv := RaidSearch.rows_value(SolaceTideRules.forecast(raid.ctx, raid.st, raid.place, r["resp"]), a, true, flow.cfg)
		deep.append(float(rv[0]))
		nodes += int(rv[1])
	var b := RaidSearch.best_index(deep, keys)
	return [b, {"how": "search", "nodes": nodes, "deep_value": float(deep[b]), "deep_spread": float(RaidSearch.spread(deep)["spread"])}]
