class_name RaidHqWorker
extends BotWorker
## RB1 raid bots: the HQ step that closes the tide raid. The listed `hq:<repair>:<build>:<patch>` moves are the flow's hq_options in
## order; the profile picks one (`pick`, the subclass). Recorded with every option's value: RaidSearch.score of the state the step
## leaves (SolaceTideRules.between on a copy of the campaign's tide state).


func screens() -> PackedStringArray:
	return PackedStringArray(["raid_tide"])


## The index into `opts` (the hq_options, with `ids` their move ids) this profile plays. [index, extra fields].
func pick(_flow: TideRaidFlow, _ctx: BotContext, _ids: Array, _values: Array) -> Array:
	return [0, {}]


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var flow := RaidSearch.flow_of(ctx.root)
	if flow == null or flow.phase != TideRaidFlow.Phase.HQ_STEP:
		return {}
	var st := SolaceTideCampaign.load_state(flow.campaign, flow.corp, flow.cfg)
	var ids: Array = []
	var values: Array = []
	for o: Array in flow.hq_options():
		var id := "hq:%s:%s:%d" % [o[0], o[1], int(o[2])]
		if not listed(listing, id):
			continue
		ids.append(id)
		values.append(RaidSearch.score(SolaceTideRules.between(st, o, flow.cfg)))
	if ids.is_empty():
		ctx.note("steer_unlisted", {"beat": "hq", "listed": ids_of(listing)})
		return {}
	var got := pick(flow, ctx, ids, values)
	var i := int(got[0])
	var rec := {"beat": "hq", "chosen": String(ids[i]), "chosen_value": float(values[i]), "options": ids.size(),
		"best_key": String(ids[RaidSearch.best_index(values, ids)]), "offered": RaidSearch.offered(ids, values)}
	rec.merge(RaidSearch.spread(values))
	rec.merge(got[1] as Dictionary, true)
	ctx.record("decision", rec)
	return {"id": String(ids[i])}
