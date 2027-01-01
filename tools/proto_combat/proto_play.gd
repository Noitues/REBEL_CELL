class_name ProtoPlay
extends RefCounted
## Turn-by-turn play session of combat prototype P1 for tester agents (driven by tools/proto_combat/proto_play.py).
## Run windowed, once per call, by the scene's `--play=<session_dir>` argument:
##   reads <dir>/session.json {seed, moves: [move ids]}, replays the seed and the moves through ProtoMoves.act (the same
##   path as the mouse and keys), then writes <dir>/board.png (normal words, 1280x720), <dir>/moves.txt (one line per
##   legal move: id and plain words), <dir>/log.txt (one plain line per resolved step, only when the last move was END
##   TURN) and <dir>/result.json {applied, error, outcome, hp, seed}. A move that does not apply stops the replay;
##   `applied` tells the driver how many of the logged moves stand.

const END_ID := "end_turn"


## Replays `dir`'s session on `view`, writes board.png, then quits.
static func run(view: ProtoCombatView, dir: String) -> void:
	replay(view, dir)
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		view.get_viewport().get_texture().get_image().save_png(dir + "/board.png")
	view.get_tree().quit(0)


## Replays `dir`'s session on `view`; writes moves.txt, log.txt and result.json; returns the result dict.
static func replay(view: ProtoCombatView, dir: String) -> Dictionary:
	var sess: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/session.json"))
	view.start(int(sess.seed))
	var moves: Array = sess.get("moves", [])
	var applied := 0
	var error := ""
	var log_lines: Array = []
	for i in moves.size():
		var id := String(moves[i])
		var ev: Array = []
		if id == END_ID and view.state.outcome == "":
			ev = ProtoRules.end_turn(view.state.copy(false), view.cfg)
		var why := ProtoMoves.act(view, id)
		if why != "":
			error = "move %s: %s" % [id, why]
			break
		view.act({"do": "skip"})
		applied += 1
		log_lines = events_text(ev, view.cfg) if id == END_ID else []
	view.selected = -1
	view.last_lost = -1
	view._refresh()
	_write(dir + "/moves.txt", moves_text(view))
	_write(dir + "/log.txt", "\n".join(log_lines) + "\n" if not log_lines.is_empty() else "")
	var res := {"applied": applied, "error": error, "outcome": view.state.outcome, "hp": view.state.hp,
			"seed": view.seed}
	_write(dir + "/result.json", JSON.stringify(res))
	return res


## The moves listing in plain words: a header (state), then one line per legal move.
static func moves_text(view: ProtoCombatView) -> String:
	var s := view.state
	var cfg := view.cfg
	var out: Array = []
	out.append("Seed %d, turn %d, HP %d/%d, energy %d, hand: %s." % [s.seed, s.turn, s.hp, cfg.start_hp, s.energy,
			", ".join(s.hand) if not s.hand.is_empty() else "(empty)"])
	out.append("Sectors are numbered 0-%d clockwise from the top. Each tower slice faces one sector:" % (cfg.sectors - 1))
	var faces: Array = []
	for slice in cfg.sectors:
		var k: String = cfg.tower_layout[slice] if cfg.tower_layout[slice] != "" else "BLANK"
		faces.append("%s%s faces sector %d" % [k, " (braced)" if bool(s.braced[slice]) else "", ProtoRules.slice_sector(s, cfg, slice)])
	out.append("  " + "; ".join(faces))
	if s.outcome != "":
		out.append("THE FIGHT IS OVER: %s. Use restart or new --seed N." % s.outcome.to_upper())
		return "\n".join(out) + "\n"
	var drones: Array = []
	for e in s.enemies:
		drones.append("%s (%s sector %d, %d HP)" % [ProtoRules.drone_label(int(e.id)), "INNER" if int(e.ring) == ProtoState.INNER else "OUTER", int(e.sector), int(e.hp)])
	out.append("Drones: %s." % (", ".join(drones) if not drones.is_empty() else "none"))
	var tc := ProtoRules.turn_cost(s, cfg)
	out.append("Turning the tower: %s." % ("the first step this turn is free, later steps cost %d energy each" % cfg.extra_turn_cost if tc == 0 else "no free step left, each step costs %d energy" % tc))
	out.append("If you END TURN now you lose %d HP. Drones stay on INNER until killed (one per INNER sector; an OUTER drone whose INNER sector is held waits)." % ProtoRules.hp_lost_now(s, cfg))
	out.append("Moves (command: move <id>):")
	for m in ProtoMoves.read(view).moves:
		var id := String(m.id)
		if id in ["undo", "restart", "new_seed"]:
			continue
		var line := "%s  %s" % [id, String(m.name)]
		if String(m.get("preview", "")) != "":
			line += "  [END TURN after this would cost %s HP]" % m.preview
		out.append(line)
	return "\n".join(out) + "\n"


## Plain lines for the events of one END TURN (ProtoRules.end_turn's list).
static func events_text(ev: Array, cfg: ProtoConfig) -> Array:
	var out: Array = []
	for e in ev:
		match String(e.type):
			"fire":
				out.append("Gun (slice %d, facing sector %d) hits drone %s on the %s ring for %d%s." % [int(e.slice),
						int(e.sector), ProtoRules.drone_label(int(e.enemy)), "INNER" if int(e.ring) == ProtoState.INNER else "OUTER",
						int(e.damage), " and destroys it" if bool(e.kill) else ""])
			"land":
				var k: String = cfg.tower_layout[int(e.slice)] if cfg.tower_layout[int(e.slice)] != "" else "BLANK"
				if bool(e.blocked):
					out.append("Drone %s hits slice %d (%s, sector %d): blocked%s; it stays on INNER." % [ProtoRules.drone_label(int(e.enemy)), int(e.slice), k,
							int(e.sector), (", still costs %d HP" % int(e.cost)) if int(e.cost) > 0 else ""])
				else:
					out.append("Drone %s hits slice %d (%s, sector %d): you lose %d HP; it stays on INNER." % [ProtoRules.drone_label(int(e.enemy)), int(e.slice),
							k, int(e.sector), int(e.cost)])
			"wait":
				out.append("Drone %s cannot step in: INNER sector %d is held, so it waits on OUTER sector %d." % [ProtoRules.drone_label(int(e.enemy)), int(e.to), int(e.from)])
			"step":
				out.append("Drone %s steps in from OUTER sector %d to INNER sector %d." % [ProtoRules.drone_label(int(e.enemy)), int(e.from), int(e.to)])
			"spawn":
				out.append("A new drone (%s) appears on OUTER sector %d." % [ProtoRules.drone_label(int(e.get("enemy", -1))), int(e.get("sector", -1))])
			"summary":
				out.append("END TURN cost %d HP; you have %d HP; %d drones stand on INNER.%s" % [int(e.hp_lost), int(e.hp), int(e.get("inner_left", 0)),
						(" You %s the fight." % ("WON" if e.outcome == "won" else "LOST")) if String(e.outcome) != "" else ""])
	return out


static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
