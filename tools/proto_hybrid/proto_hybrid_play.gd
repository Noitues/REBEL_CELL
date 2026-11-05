class_name ProtoHybridPlay
extends RefCounted
## Turn-by-turn play session of hybrid prototype P4 for tester agents (driven by tools/proto_hybrid/proto_hybrid_play.py).
## Run windowed, once per call, by the scene's `--play=<session_dir>`: reads <dir>/session.json {seed, fight, deck,
## consistency, moves: [move ids]}, replays them through ProtoHybridMoves.act (the same path as the mouse and keys),
## then writes board.png (1280x720, normal words), moves.txt (the state and one line per legal move), log.txt (one plain
## line per resolved step, only when the last move was END TURN) and result.json {applied, error, outcome, hp, seed}.
## A move that does not apply stops the replay.

const END_ID := "end_turn"


## Replays `dir`'s session on `view`, writes board.png, then quits.
static func run(view: ProtoHybridView, dir: String) -> void:
	replay(view, dir)
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		view.get_viewport().get_texture().get_image().save_png(dir + "/board.png")
	view.get_tree().quit(0)


## Replays `dir`'s session on `view`; writes moves.txt, log.txt and result.json; returns the result dict.
static func replay(view: ProtoHybridView, dir: String) -> Dictionary:
	var sess: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/session.json"))
	view.set_fight(String(sess.get("fight", ProtoHybridConfig.DEFAULT_FIGHT)), String(sess.get("deck", "")),
			String(sess.get("consistency", "")))
	view.start(int(sess.seed))
	var moves: Array = sess.get("moves", [])
	var applied := 0
	var error := ""
	var log_lines: Array = []
	for i in moves.size():
		var id := String(moves[i])
		var ev: Array = []
		if id == END_ID and view.state.outcome == "":
			ev = ProtoHybridRules.preview(view.state, view.cfg)
		var why := ProtoHybridMoves.act(view, id)
		if why != "":
			error = "move %s: %s" % [id, why]
			break
		applied += 1
		log_lines = events_text(ev) if id == END_ID else []
	view.selected = -1
	view._hover_pos = Vector2(-1, -1)
	view._refresh()
	_write(dir + "/moves.txt", moves_text(view))
	_write(dir + "/log.txt", "\n".join(log_lines) + "\n" if not log_lines.is_empty() else "")
	var res := {"applied": applied, "error": error, "outcome": view.state.outcome, "hp": view.state.hp,
			"seed": view.seed}
	_write(dir + "/result.json", JSON.stringify(res))
	return res


## The moves listing in plain words: a header (state), then one line per legal move.
static func moves_text(view: ProtoHybridView) -> String:
	var s := view.state
	var cfg := view.cfg
	var out: Array = []
	out.append("Seed %d, fight %s%s, hand move %s, turn %d, HP %d/%d, energy %d, hand: %s." % [s.seed, view.fight,
			(" (deck %s)" % view.deck) if view.fight == "hard" else "", cfg.consistency, s.turn, s.hp, cfg.start_hp,
			s.energy, ", ".join(s.hand) if not s.hand.is_empty() else "(empty)"])
	out.append("Our wheel is on the left; lanes 0-%d run top to bottom (lane 0 is next to lane %d: the wheel wraps). Columns 1-%d run left to right (column 1 is next to the wheel). Wheel turned %d step(s) this turn. A slice works %d END TURNs, then goes." % [
			cfg.lanes - 1, cfg.lanes - 1, cfg.columns, s.rot, cfg.slice_life])
	if not s.keep.is_empty():
		out.append("Marked to stay in hand for next turn: %s." % ", ".join(ProtoHybridRules.kept_cards(s)))
	if not s.buffs.is_empty():
		out.append("Buffs this turn: %s." % ", ".join(s.buffs.map(func(b): return "%s%s" % [String(b.kind).to_upper(),
				(" lanes %s" % ",".join(ProtoHybridRules.buff_lanes(cfg, b).map(func(x): return str(x))))
				if int(b.lane) >= 0 else ""])))
	var socks: Array = []
	for l in cfg.lanes:
		var k: Dictionary = s.sockets[l]
		socks.append("lane %d: %s" % [l, "empty" if String(k.kind) == "" else "%s %d HP, works %d more END TURN(s)" % [
				String(k.kind).to_upper(), int(k.hp), int(k.life)]])
	out.append("Sockets: " + "; ".join(socks))
	if s.outcome != "":
		out.append("THE FIGHT IS OVER: %s. Use restart or new --seed N." % s.outcome.to_upper())
		return "\n".join(out) + "\n"
	var es: Array = []
	for e in s.enemies:
		es.append("%s (%s, lane %d column %d, %d HP)" % [ProtoHybridRules.enemy_label(int(e.id)),
				String(e.kind).to_upper(), int(e.lane), int(e.col), int(e.hp)])
	out.append("Enemies: %s." % (", ".join(es) if not es.is_empty() else "none"))
	var inc: Array = []
	for d in ProtoHybridRules.incoming(s):
		inc.append("%s lane %d" % [String(d.kind).to_upper(), int(d.lane)])
	out.append("Next wave (enters column %d at this END TURN): %s." % [cfg.columns, ", ".join(inc) if not inc.is_empty()
			else "none"])
	out.append("If you END TURN now you lose %d HP." % ProtoHybridRules.hp_lost_now(s, cfg))
	out.append("Moves (command: move <id>):")
	for m in ProtoHybridMoves.read(view).moves:
		var id := String(m.id)
		if id in ["undo", "restart", "new_seed", "switch_fight", "switch_deck", "switch_consistency"]:
			continue
		var line := "%s  %s" % [id, String(m.name)]
		if String(m.get("preview", "")) != "":
			line += "  [END TURN after this would cost %s HP]" % m.preview
		out.append(line)
	return "\n".join(out) + "\n"


## Plain lines for the events of one END TURN (ProtoHybridRules.end_turn's list).
static func events_text(ev: Array) -> Array:
	var out: Array = []
	for e in ev:
		var who := ProtoHybridRules.enemy_label(int(e.get("enemy", -1)))
		match String(e.type):
			"mirror":
				out.append("MIRROR: a copy of the %s in lane %d works in lane %d this END TURN." % [
						String(e.kind).to_upper(), int(e.from), int(e.lane)])
			"buff":
				var parts: Array = []
				if int(e.amp) > 1:
					parts.append("x%d" % int(e.amp))
				if int(e.bonus) > 0:
					parts.append("+%d HP this END TURN" % int(e.bonus))
				if int(e.extend) > 0:
					parts.append("+%d END TURN of life" % int(e.extend))
				out.append("Buffs on the %s in lane %d: %s." % [String(e.kind).to_upper(), int(e.lane), ", ".join(parts)])
			"fire":
				out.append("%s in lane %d shoots enemy %s (lane %d, column %d) for %d: %s %s." % [String(e.kind).to_upper(),
						int(e.lane), who, int(e.at_lane), int(e.col), int(e.damage), who, "is destroyed" if bool(e.kill)
						else "survives"])
			"push":
				out.append("REPEL in lane %d pushes enemy %s back from column %d to %d." % [int(e.lane), who,
						int(e.from_col), int(e.to_col)])
			"hit":
				if String(e.kind) == "":
					out.append("Enemy %s reaches the empty socket of lane %d: you lose %d HP; %s is spent." % [who,
							int(e.lane), int(e.cost), who])
				elif bool(e.absorbed):
					out.append("Enemy %s hits the DECOY in lane %d: absorbed; %s is spent." % [who, int(e.lane), who])
				else:
					var k := String(e.kind).to_upper()
					out.append("Enemy %s hits the %s in lane %d: %s %d->%d%s; %s is spent." % [who, k, int(e.lane), k,
							int(e.slice_hp), int(e.slice_hp) - int(e.damage), ", destroyed" if bool(e.destroyed) else "",
							who])
			"expire":
				out.append("The %s in lane %d goes (its time is up)." % [String(e.kind).to_upper(), int(e.lane)])
			"step":
				out.append("Enemy %s steps from lane %d column %d to lane %d column %d." % [who, int(e.from_lane),
						int(e.from_col), int(e.to_lane), int(e.to_col)])
			"spawn":
				out.append("A new %s (%s) enters lane %d column %d." % [String(e.kind).to_upper(), who, int(e.lane),
						int(e.col)])
			"summary":
				out.append("END TURN cost %d HP; you have %d HP.%s" % [int(e.hp_lost), int(e.hp),
						(" You %s the fight." % ("WON" if e.outcome == "won" else "LOST")) if String(e.outcome) != "" else ""])
	return out


static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
