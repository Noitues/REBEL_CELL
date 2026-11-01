class_name MovesFight
extends RefCounted
## GA1: the game moves of a Shifting Waves fight (GameMoves), from its WavesSession: every legal card play at every legal target,
## every END TURN (soak x SET) with the row's own words and its next-turn line, UNDO / REWIND when the turn has plays, CONTINUE
## once the fight is settled, and the pause menu. The plays and END TURNs call WavesFight's own intents (`play`, `end_turn`, as the
## target chips, the wheel and the END TURN button do); their ids are the actions' keys (never a label).


## {moves} or {waiting} for the fight scene `ws` (a WavesScene).
static func list(ws: Node) -> Dictionary:
	var f: WavesFight = ws.get("fight") as WavesFight
	if f == null or f.session == null:
		return {"waiting": "fight loading"}
	var s := f.session
	var out: Array[Dictionary] = []
	if s.is_over():
		var settled := RunManager.netrun == null or RunManager.netrun.waves == null
		if not settled or (f.motion != null and f.motion.playing()):
			return {"waiting": "fight result"}
		out.append(GameMoves.mv("continue", TranslationServer.translate("CONTINUE"), func(_a: Dictionary) -> String:
			ws.call("continue_run")
			return ""))
		out.append(GameMoves.pause_move(ws))
		return {"moves": out}
	var slots := f.slot_kinds()
	var hp: int = s.state.run_hp
	for a in s.legal_plays():
		var slot := slots.find(a.card)
		var after := WavesFight.hp_after(hp, int(f.end_after(a)["end"]["run_hp_lost"]))
		var act := a
		out.append(GameMoves.mv(a.key(), "Play card %d %s" % [slot + 1, f.describe(a)], func(_a: Dictionary) -> String:
			return "" if f.play(act) else "the play was refused", [],
			"%s %d" % [TranslationServer.translate("END TURN after this: HP"), after]))
	for e: Dictionary in s.end_previews():
		var a: WavesAction = e["action"]
		var pv: Dictionary = e["preview"]
		var words := "%s %s" % [TranslationServer.translate("END TURN"), f._end_head(a, pv)]
		if (pv["state"] as WavesState).run_hp <= 0:
			# the first press arms the confirm (the banner says so); the list says it too, so that press is a change
			var armed: bool = f.get("_lethal_confirm_sig") == "%s|%s|%d" % [s.state.state_hash(), ",".join(PackedStringArray(Array(a.soak))), a.set_step]
			words += " (loses the fight: %s)" % ("press again to take the loss" if armed else "END TURN asks twice")
		var end := a
		out.append(GameMoves.mv(a.key(), words, func(_a: Dictionary) -> String:
			# The row's press (it picks this soak and SET), then END TURN's press.
			f.end_soak = end.soak.duplicate()
			f.end_set = end.set_step
			f.refresh()
			f.end_turn()
			return "", [], f._price_line(a).strip_edges()))
	if f.rewind_blocked_reason() == "":
		out.append(GameMoves.mv("undo", "UNDO (take back the last play)", func(_a: Dictionary) -> String:
			f.undo()
			return ""))
		out.append(GameMoves.mv("rewind", "REWIND (back to this turn's draw)", func(_a: Dictionary) -> String:
			f.rewind()
			return ""))
	out.append(GameMoves.pause_move(ws))
	return {"moves": out}
