class_name RaidResponseWorker
extends BotWorker
## RB1 raid bots: the RESPONSE beat of the tide raid. Once per raid the profile picks one of the listed response rows (`pick`, the
## subclass; a row is a `respond:<group>:<member>` move, its response read from the flow's groups); then the worker selects it and
## COMMITs (again when the commit asks twice). With no row listed it COMMITs (HOLD, nothing to decide). The decision is recorded
## with every row's shallow value: the mean score of that response's outcomes under the sealed A the REVEAL showed (the same
## yardstick for every profile).

## Moves one raid's RESPONSE may take before the worker gives up (a "loop" finding).
const MAX_STEER := 12

var _flow_id: int = 0
var _row_id: String = ""
var _group: int = -2
var _steps: int = 0


func screens() -> PackedStringArray:
	return PackedStringArray(["raid_tide"])


## The index into `rows` ([{id, group, member, resp, key}]) this profile plays. `shallow[i]` is row i's value. [index, extra fields].
func pick(_flow: TideRaidFlow, _ctx: BotContext, _rows: Array, _keys: Array, _shallow: Array) -> Array:
	return [0, {}]


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var flow := RaidSearch.flow_of(ctx.root)
	if flow == null or flow.phase != TideRaidFlow.Phase.RESPONSE:
		return {}
	if flow.get_instance_id() != _flow_id:
		_flow_id = flow.get_instance_id()
		_group = -2
		_row_id = ""
		_steps = 0
	if _group == -2:
		_decide(flow, listing, ctx)
	_steps += 1
	if _steps > MAX_STEER:
		ctx.note("loop", {"beat": "response", "row": _row_id, "steps": _steps})
		return {}
	var id := "commit" if (_group < 0 or flow.resp_sel == _group) else _row_id
	if not listed(listing, id):
		ctx.note("steer_unlisted", {"beat": "response", "want": id, "listed": ids_of(listing)})
		return {}
	return {"id": id}


func _decide(flow: TideRaidFlow, listing: Dictionary, ctx: BotContext) -> void:
	var raid := flow.raid
	var rows: Array = []
	for id in ids_of(listing):
		if not id.begins_with("respond:"):
			continue
		var parts := id.split(":")
		var gi := int(parts[1])
		var mi := int(parts[2])
		var resp: Array = flow.groups[gi]["members"][mi]["resp"]
		rows.append({"id": id, "group": gi, "member": mi, "resp": resp, "key": RaidSearch.resp_key(resp)})
	if rows.is_empty():
		_group = -1
		ctx.record("decision", {"beat": "response", "options": 0, "chosen": "commit", "cls": "none", "n": 0})
		return
	var keys: Array = []
	var shallow: Array = []
	var a := flow.real_a()
	for r: Dictionary in rows:
		keys.append(String(r["key"]))
		shallow.append(float(RaidSearch.rows_value(SolaceTideRules.forecast(raid.ctx, raid.st, raid.place, r["resp"]), a, false, flow.cfg)[0]))
	var got := pick(flow, ctx, rows, keys, shallow)
	var i := int(got[0])
	_group = int(rows[i]["group"])
	_row_id = String(rows[i]["id"])
	var rec := {"beat": "response", "chosen": String(keys[i]), "chosen_value": float(shallow[i]), "options": rows.size(),
		"best_key": String(keys[RaidSearch.best_index(shallow, keys)]), "head": SolaceTideRules.ui_head(rows[i]["resp"]),
		"offered": RaidSearch.offered(keys, shallow)}
	rec.merge(RaidSearch.spread(shallow))
	rec.merge(got[1] as Dictionary, true)
	ctx.record("decision", rec)
