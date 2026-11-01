class_name MovesTide
extends RefCounted
## GA1: the game moves of the Solace tide raid screen (GameMoves), from its TideRaidFlow and each beat's phase: CONTINUE on DECAY,
## DRAW and the aftermath (THE CITY FALLS when the loss is forced); on PLAN pick a card, stand it on a district, name a wild card,
## take a sentry back, the ghost, UNDO and FORECAST; on the forecast BACK and LAUNCH; a RESPONSE row and COMMIT; the HQ step's
## options and DONE. Each calls the screen's own intent (the one its buttons and keys call).


static func list(ts: TideRaidScreen, _host: Node) -> Dictionary:
	var flow := ts.flow
	if flow == null:
		return {"waiting": "raid loading"}
	var out: Array[Dictionary] = []
	if ts.city_lost_showing():
		out.append(GameMoves.mv("continue", "CONTINUE (CITY LOST)", func(_a: Dictionary) -> String:
			ts.cont()
			return ""))
		return {"moves": out}
	match flow.phase:
		TideRaidFlow.Phase.DECAY, TideRaidFlow.Phase.DRAW, TideRaidFlow.Phase.AFTERMATH:
			if flow.phase == TideRaidFlow.Phase.DECAY and flow.forced():
				out.append(GameMoves.mv("city_falls", TranslationServer.translate("THE CITY FALLS"), func(_a: Dictionary) -> String:
					ts.city_falls()
					return ""))
			else:
				# the beat's page title in the words: each beat is its own page (DECAY, DRAW, AFTERMATH)
				out.append(GameMoves.mv("continue", "CONTINUE (%s)" % ts.phase_label().to_upper(), func(_a: Dictionary) -> String:
					ts.cont()
					return ""))
		TideRaidFlow.Phase.PLAN:
			out = _plan(ts, flow)
		TideRaidFlow.Phase.FORECAST:
			out.append(GameMoves.mv("back", TranslationServer.translate("BACK"), func(_a: Dictionary) -> String:
				ts.back()
				return ""))
			out.append(GameMoves.mv("launch", "LAUNCH%s" % (" (asks twice)" if flow.friction() != TideRaidFlow.FRICTION_NONE and not flow.launch_armed else ""),
					func(_a: Dictionary) -> String:
				ts.launch()
				return ""))
			if flow.can_undo():
				out.append(_undo(ts))
		TideRaidFlow.Phase.RESPONSE:
			out = _response(ts, flow)
		TideRaidFlow.Phase.HQ_STEP:
			out = _hq_step(ts, flow)
		TideRaidFlow.Phase.PLAYOUT:
			return {"waiting": "raid playout"}
		_:
			return {"waiting": "raid %s" % String(TideRaidFlow.Phase.keys()[flow.phase]).to_lower()}
	return {"moves": out}


static func _undo(ts: TideRaidScreen) -> Dictionary:
	return GameMoves.mv("undo", TranslationServer.translate("UNDO"), func(_a: Dictionary) -> String:
		ts.undo()
		return "")


## PLAN: the hand's cards that can stand guard, the districts the picked one can stand on, a wild card's names, the sentries to take
## back, the ghost, UNDO, FORECAST (when the placement is legal).
static func _plan(ts: TideRaidScreen, flow: TideRaidFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flow.is_naming():
		for t in flow.name_choices():
			var tt := t
			out.append(GameMoves.mv("name:%s" % t, "Name the wild card %s" % flow.type_name(t), func(_a: Dictionary) -> String:
				ts.name_wild(tt)
				return ""))
		return out
	for c: Dictionary in flow.hand_cards():
		if String(c["site"]) != "" or not SolaceTideRules.PLACEABLE.has(c["verb"]):
			continue
		var cid := String(c["id"])
		var picked := flow.sel_card == cid
		out.append(GameMoves.mv("card:%s" % cid, "%s card %s %s" % ["Put back" if picked else "Pick", flow.type_name(String(c["type"])), String(c["verb"])],
				func(_a: Dictionary) -> String:
			ts.card_pressed(cid)
			return ""))
	if flow.sel_card != "":
		var sites: Array = flow.placeable_sites()
		IdSort.sort_ids(sites)
		for site in sites:
			if flow.place_error(flow.sel_card, StringName(site)) != "":
				continue
			var sid := StringName(site)
			out.append(GameMoves.mv("place:%s" % sid, "Stand it on %s" % flow.site_name(sid), func(_a: Dictionary) -> String:
				ts.site_clicked(sid)
				return ""))
	else:
		var on: Array = (flow.raid.place["sentries"] as Dictionary).keys()
		IdSort.sort_ids(on)
		for site in on:
			var sid := StringName(site)
			out.append(GameMoves.mv("unplace:%s" % sid, "Take the sentry back from %s" % flow.site_name(sid), func(_a: Dictionary) -> String:
				ts.site_clicked(sid)
				return ""))
	var ghost_on: bool = flow.raid.place["ghost"] != &""
	if ghost_on or flow.raid.st.ghost > 0:
		out.append(GameMoves.mv("ghost", "GHOST %s" % ("off HOME" if ghost_on else "on HOME"), func(_a: Dictionary) -> String:
			ts.ghost()
			return ""))
	if flow.can_undo():
		out.append(_undo(ts))
	if flow.place_is_legal():
		out.append(GameMoves.mv("forecast", TranslationServer.translate("FORECAST"), func(_a: Dictionary) -> String:
			ts.to_forecast()
			return ""))
	return out


## RESPONSE: each row (a group's variant) picks it; COMMIT plays the picked one (HOLD when there is nothing to decide). A lethal or
## worse HOLD asks twice: the second COMMIT confirms.
static func _response(ts: TideRaidScreen, flow: TideRaidFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gi in flow.groups.size():
		var members: Array = flow.groups[gi]["members"]
		for mi in members.size():
			var resp: Array = members[mi]["resp"]
			var g := gi
			var m := mi
			out.append(GameMoves.mv("respond:%d:%d" % [gi, mi], "%s%s" % ["> " if flow.resp_sel == gi else "", flow.resp_label_long(resp)],
					func(_a: Dictionary) -> String:
				ts.select_group(g, m)
				return ""))
	if flow.resp_sel >= 0 or flow.nothing_to_decide():
		out.append(GameMoves.mv("commit", "COMMIT%s" % (" (asks twice)" if flow.lethal_armed or flow.hold_armed else ""), func(_a: Dictionary) -> String:
			ts.commit()
			return ""))
	return out


## HQ STEP: every Schematics plan the rules allow (repair, build, patch together) with its total, as the rows pick it, then DONE.
static func _hq_step(ts: TideRaidScreen, flow: TideRaidFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Array in flow.hq_options():
		var sel: Array = [StringName(o[0]), String(o[1]), bool(o[2])]
		var parts := PackedStringArray()
		if sel[2]:
			parts.append("PATCH HOME")
		if sel[0] != &"":
			parts.append("REPAIR %s" % flow.site_name(sel[0]))
		if sel[1] == SolaceTideRules.BUILD_CLEAN:
			parts.append("CLEAN an INFECTED card")
		elif sel[1] == SolaceTideRules.BUILD_COOL:
			parts.append("COOL: Heat -%d" % flow.cfg.heat_purchase_amount)
		var words := " + ".join(parts) if not parts.is_empty() else "nothing"
		out.append(GameMoves.mv("hq:%s:%s:%d" % [sel[0], sel[1], int(sel[2])], "DONE with %s (%d Schematics)" % [words, flow.hq_total(sel)],
				func(_a: Dictionary) -> String:
			ts.set("_hq_repair", sel[0])
			ts.set("_hq_build", sel[1])
			ts.set("_hq_patch", sel[2])
			ts.done_hq()
			return ""))
	return out
