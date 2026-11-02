class_name MovesNetrun
extends RefCounted
## GA1: the game moves of the netrun page (GameMoves), from the run's NetrunSession: the route's next rooms, the rewards list and a
## loot sheet's picks, a Terminal event's choices, REST and WORKSHOP, the Mainframe's exit, the Central Server's gate, the waiting
## tide raid, the run's end. Each calls the page's own intent (the one its buttons and keys call), or emits the node page's signal.


## {screen, moves} or {screen, waiting} for the netrun page `ns`.
static func read(ns: Node) -> Dictionary:
	var s := RunManager.netrun
	if s == null:
		return {"screen": "netrun", "waiting": "no run"}
	if bool(ns.get("_travelling")):
		return {"screen": "route", "waiting": "travelling to the room"}
	var gate: Node = ns.get("gate")
	if gate != null and is_instance_valid(gate):
		return {"screen": "gate", "moves": [
			GameMoves.mv("breach", TranslationServer.translate("BREACH"), func(_a: Dictionary) -> String:
				gate.emit_signal(&"breach_pressed")
				return ""),
			GameMoves.mv("back", TranslationServer.translate("BACK"), func(_a: Dictionary) -> String:
				gate.emit_signal(&"back_pressed")
				return ""),
		]}
	var out: Array[Dictionary] = []
	var screen := "netrun"
	match s.run.phase:
		RunState.Phase.MAP:
			screen = "route"
			out = _route(ns, s)
		RunState.Phase.COMBAT:
			return {"screen": "fight", "waiting": "the fight opens"}
		RunState.Phase.REWARD:
			if bool(ns.call("rewards_list_on")):
				screen = "rewards"
				out = _reward_list(ns, s)
			else:
				screen = "loot"
				out = _loot(ns, s)
		RunState.Phase.EVENT:
			screen = "event"
			out = _event(ns, s)
		RunState.Phase.SHOP:
			screen = "mainframe"
			out.append(GameMoves.mv("leave", TranslationServer.translate("LEAVE"), func(_a: Dictionary) -> String:
				ns.call("leave_shop")
				return ""))
		RunState.Phase.RAID:
			screen = "raid_setup"
			out.append(GameMoves.mv("start_defense", TranslationServer.translate("START DEFENSE"), func(_a: Dictionary) -> String:
				ns.call("raid_fight")
				return ""))
		RunState.Phase.REST, RunState.Phase.WORKSHOP:
			var page := ns.find_child("NodePage", true, false) as NodePage
			if page == null:
				return {"screen": "rest", "waiting": "the page opens"}
			screen = "rest" if s.run.phase == RunState.Phase.REST else "workshop"
			out = _rest(page, s) if s.run.phase == RunState.Phase.REST else _workshop(page, s)
		_:
			screen = "run_end"
			out.append(GameMoves.mv("continue", TranslationServer.translate("BACK TO HQ"), func(_a: Dictionary) -> String:
				ns.call("finish_run")
				return ""))
	out.append(GameMoves.pause_move(ns))
	return {"screen": screen, "moves": out}


## The route: one move per room the run can go to next (its sticker's words: kind, Heat, ADJUSTER), as the room's number key
## goes there; JACK OUT when offered; the waiting tide raid (met on the GRID VIEW).
static func _route(ns: Node, s: NetrunSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if s.tide_raid_waiting():
		out.append(GameMoves.mv("meet_raid", "GRID VIEW: meet the waiting RAID", func(_a: Dictionary) -> String:
			var sv: Node = ns.get("street_view")
			if sv != null and is_instance_valid(sv):
				ns.call("_zoom_out_to_grid")
			else:
				ns.set("_grid_zoomed", true)  # the ROUTE window's GRID VIEW button
				ns.call("_show_map")
			return ""))
	var ids: Array = s.available_nodes()
	IdSort.sort_ids(ids)
	for id in ids:
		var nid := StringName(id)
		var why := String(ns.call("route_blocked_reason", String(nid)))
		if why != "":
			continue
		out.append(GameMoves.mv("go:%s" % nid, "Go to %s" % String(ns.call("_street_tag", String(nid))), func(_a: Dictionary) -> String:
			ns.set("_route_mouse_pick", false)
			ns.call("_route_press", nid)
			return ""))
	if s.can_jack_out():
		out.append(GameMoves.mv("jack_out", TranslationServer.translate("JACK OUT"), func(_a: Dictionary) -> String:
			ns.call("jack_out")
			return ""))
	return out


## The rewards list: open a pick (its row), or PROCEED (it asks first while picks are untaken).
static func _reward_list(ns: Node, s: NetrunSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in s.run.pending_rewards.size():
		var offer := s.run.pending_rewards[i]
		var idx := i
		out.append(GameMoves.mv("open:%d" % i, "%s: PICK 1 OF %d" % [String(ns.call("_loot_word", String(offer["kind"]))).to_upper(),
				(offer["options"] as Array).size()], func(_a: Dictionary) -> String:
			ns.call("open_reward", idx)
			return ""))
	out.append(GameMoves.mv("proceed", TranslationServer.translate("PROCEED"), func(_a: Dictionary) -> String:
		ns.call("proceed_rewards")
		return ""))
	return out


## A loot sheet: take option n (a Firmware chip: into a slot it fits), SKIP, and BACK to the list when the list has more.
static func _loot(ns: Node, s: NetrunSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var oi := int(ns.call("_offer_index"))
	var offer := s.reward_at(oi)
	if offer.is_empty():
		return out
	var kind := String(offer["kind"])
	var options: Array = offer["options"]
	for i in options.size():
		var id := StringName(String(options[i]))
		var idx := i
		var label := _offer_name(s, kind, id)
		if kind == "firmware":
			for k in s.run.operative.slot_slice_ids.size():
				if s.firmware_slot_error(id, k) != "":
					continue
				var slot := k
				out.append(GameMoves.mv("take:%d:%d" % [i, k], "Take %s into slot %d" % [label, k + 1], func(_a: Dictionary) -> String:
					ns.call("choose_reward", idx, slot)
					return ""))
		else:
			out.append(GameMoves.mv("take:%d" % i, "Take %s" % label, func(_a: Dictionary) -> String:
				ns.call("choose_reward", idx, -1)
				return ""))
	out.append(GameMoves.mv("skip", TranslationServer.translate("Skip").to_upper(), func(_a: Dictionary) -> String:
		ns.call("skip_reward")
		return ""))
	var done: Array = ns.get("_reward_done")
	if done.size() > 0 or s.run.pending_rewards.size() >= 2:
		out.append(GameMoves.mv("back", "BACK to the rewards", func(_a: Dictionary) -> String:
			ns.call("close_reward_row")
			return ""))
	return out


## An offer's name as its sticker prints it (a Waves card: its name and effect).
static func _offer_name(s: NetrunSession, kind: String, id: StringName) -> String:
	if s.is_waves() and kind == "card":
		var rules := WavesRules.load_default()
		var wc := rules.card(id)
		if wc != null:
			return "%s (%s)" % [WavesHand.card_name(id), WavesHand.effect_text(wc, id)]
	var res := s.lookup.get_content(id)
	return TextDb.t(res, "display_name") if res != null else String(id)


## A Terminal event: every choice the rules allow now, with its costs as the page prints them.
static func _event(ns: Node, s: NetrunSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ev := s.current_event()
	if ev == null:
		return out
	for i in ev.choices.size():
		var c := ev.choices[i]
		if s.choice_error(c) != "":
			continue
		var costs := OutcomeRow.words(OutcomeRow.of_choice(s, c))
		var idx := i
		var wheel_lines := s.wheel_outcomes(c)  # EW1: a wheel choice lists what it can land on
		var gamble := "" if wheel_lines.is_empty() else " [wheel: %s]" % " / ".join(wheel_lines)
		out.append(GameMoves.mv("choose:%d" % i, (String(ns.call("_choice_text", TextDb.t(c, "label"), costs)).replace("\n", " ")) + gamble,
				func(_a: Dictionary) -> String:
			Typing.finish_all(ns.get_tree())  # a press while the words still type shows them whole first (the page holds its choices)
			ns.call("_poll_held_choices")
			ns.call("choose_event", idx)
			return ""))
	return out


## REST: PATCH, a REWIRE of slot a with slot b, UNDO (once spent), LEAVE: the page's own signals.
static func _rest(page: NodePage, s: NetrunSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var done := s.rest_done()
	if not done and s.rest_error() == "":
		var pv := s.rest_patch_preview()
		out.append(GameMoves.mv("patch", "PATCH +%d HP -> %d/%d" % [pv["heal"], pv["hp_after"], pv["max_hp"]], func(_a: Dictionary) -> String:
			page.patch_pressed.emit()
			return ""))
	if not done:
		var n := s.run.operative.slot_slice_ids.size()
		for a in n:
			for b in n:
				if a == b or s.rest_rewire_error(a, b) != "":
					continue
				var fa := a
				var fb := b
				out.append(GameMoves.mv("rewire:%d:%d" % [a, b], "REWIRE slot %d with slot %d" % [a + 1, b + 1], func(_a: Dictionary) -> String:
					page.rewire_confirmed.emit(fa, fb)
					return ""))
	else:
		out.append(GameMoves.mv("undo", TranslationServer.translate("UNDO"), func(_a: Dictionary) -> String:
			page.undo_pressed.emit()
			return ""))
	out.append(GameMoves.mv("leave", TranslationServer.translate("LEAVE"), func(_a: Dictionary) -> String:
		page.leave_pressed.emit()
		return ""))
	return out


## WORKSHOP: BUY offer o into wheel slot k (each pair the rules allow, with its price), LEAVE.
static func _workshop(page: NodePage, s: NetrunSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var offers: Array = s.run.node_state.get("offers", [])
	for o in offers.size():
		for k in s.run.operative.slot_slice_ids.size():
			if s.workshop_error(o, k) != "":
				continue
			var pv := s.workshop_preview(o, k)
			var fo := o
			var fk := k
			var res := s.lookup.get_content(StringName(String(offers[o])))
			out.append(GameMoves.mv("buy:%d:%d" % [o, k], "BUY %s into slot %d: %d Cycles (%d left)" % [TextDb.t(res, "display_name") if res != null else String(offers[o]),
					k + 1, pv["price"], pv["cycles_after"]], func(_a: Dictionary) -> String:
				page.buy_confirmed.emit(fo, fk)
				return ""))
	out.append(GameMoves.mv("leave", TranslationServer.translate("LEAVE"), func(_a: Dictionary) -> String:
		page.leave_pressed.emit()
		return ""))
	return out
