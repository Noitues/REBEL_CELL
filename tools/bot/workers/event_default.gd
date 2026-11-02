class_name EventDefault
extends BotWorker
## BOT2: the event page (BOT1's heuristic). When HP is at or under LOW_HP_PCT of max, the first option costing no HP; otherwise the
## first option. A choice that did nothing is remembered (ctx.scratch["event_dead"], filled by the host) and gone round. A choice
## that opens an event wheel is a dead end (no move turns one: finding BOT1-1), so it is taken only when nothing else is legal, and
## every avoided choice is recorded as a finding ("event_wheel_avoided"). Tool knobs, not game tuning.

const LOW_HP_PCT := 50


func screens() -> PackedStringArray:
	return PackedStringArray(["event"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	var choices: Array[String] = []
	for id in ids:
		if id.begins_with("choose:"):
			choices.append(id)
	if choices.is_empty():
		return {"id": ids[0]}
	var s := RunManager.netrun
	if s == null or s.current_event() == null:
		return {"id": choices[0]}
	var ev := s.current_event()
	var dead: Dictionary = ctx.scratch.get("event_dead", {})
	var live: Array[String] = []
	for id in choices:
		if not dead.has("%s/%s" % [ev.id, id]):
			live.append(id)
	if not live.is_empty():
		choices = live
	var no_wheel: Array[String] = []
	var wheel: Array[String] = []
	for id in choices:
		var idx0 := int(id.trim_prefix("choose:"))
		if idx0 < ev.choices.size() and ev.choices[idx0].event_wheel != null:
			wheel.append(id)
		else:
			no_wheel.append(id)
	if not no_wheel.is_empty():
		for id in wheel:
			_note_once(ctx, "event_wheel_avoided", "%s/%s" % [ev.id, id])
		choices = no_wheel
	else:
		ctx.note("event_wheel_only", {"screen": "event", "event": String(ev.id)})
	var op := s.run.operative
	if 100 * op.hp / maxi(1, op.max_hp) <= LOW_HP_PCT:
		for id in choices:
			var idx := int(id.trim_prefix("choose:"))
			if idx < ev.choices.size() and s.choice_hp_loss(ev.choices[idx]) <= 0:
				return {"id": id}
	return {"id": choices[0]}


## Each avoided choice is recorded once per room (not on every look at the page).
func _note_once(ctx: BotContext, kind: String, what: String) -> void:
	var seen: Dictionary = ctx.scratch.get("noted_once", {})
	var room := RunManager.netrun.run.visited.size()
	if int(seen.get(what, -1)) == room:
		return
	seen[what] = room
	ctx.scratch["noted_once"] = seen
	ctx.note(kind, {"screen": "event", "choice": what})
