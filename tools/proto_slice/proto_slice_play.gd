class_name ProtoSlicePlay
extends RefCounted
## Turn-by-turn play session of slice prototype P2 for tester agents (driven by tools/proto_slice/proto_slice_play.py).
## Run windowed, once per call, by the scene's `--play=<session_dir>` argument:
##   reads <dir>/session.json {seed, fight (optional, "easy"), deck (optional: fight 2 with that deck), moves: [move ids]}, replays the seed and the moves through ProtoSliceMoves.act (the
##   same path as the mouse and keys), then writes <dir>/board.png (normal words, 1280x720), <dir>/moves.txt (the state
##   and one line per legal move: id and plain words), <dir>/log.txt (one plain line per resolved step, only when the
##   last move was END TURN) and <dir>/result.json {applied, error, outcome, hp, seed}. A move that does not apply stops
##   the replay; `applied` tells the driver how many of the logged moves stand.

const END_ID := "end_turn"


## Replays `dir`'s session on `view`, writes board.png, then quits.
static func run(view: ProtoSliceView, dir: String) -> void:
	replay(view, dir)
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		view.get_viewport().get_texture().get_image().save_png(dir + "/board.png")
	view.get_tree().quit(0)


## Replays `dir`'s session on `view`; writes moves.txt, log.txt and result.json; returns the result dict.
static func replay(view: ProtoSliceView, dir: String) -> Dictionary:
	var sess: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/session.json"))
	view.set_fight(String(sess.get("fight", ProtoSliceConfig.DEFAULT_FIGHT)))
	# PROTO2g: {deck: NAME} plays fight 2 with that deck.
	if String(sess.get("deck", "")) != "":
		view.set_deck(String(sess.deck))
	view.start(int(sess.seed))
	var moves: Array = sess.get("moves", [])
	var applied := 0
	var error := ""
	var log_lines: Array = []
	for i in moves.size():
		var id := String(moves[i])
		var ev: Array = []
		if id == END_ID and view.state.outcome == "":
			ev = ProtoSliceRules.end_turn(view.state.copy(false), view.cfg)
		var why := ProtoSliceMoves.act(view, id)
		if why != "":
			error = "move %s: %s" % [id, why]
			break
		view.act({"do": "skip"})
		applied += 1
		log_lines = events_text(ev) if id == END_ID else []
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
static func moves_text(view: ProtoSliceView) -> String:
	var s := view.state
	var cfg := view.cfg
	var out: Array = []
	out.append("Seed %d, %s, turn %d, HP %d/%d, energy %d, hand: %s." % [s.seed, "fight 1" if view.fight != "hard"
			else "fight 2, deck %s" % view.deck, s.turn, s.hp, cfg.start_hp, s.energy,
			", ".join(s.hand) if not s.hand.is_empty() else "(empty)"])
	match cfg.consistency:
		"swap":
			out.append("Swap (discard a card, draw one; %s): %s." % ["free" if cfg.swap_cost == 0 else "%d energy" %
					cfg.swap_cost, "used this turn" if cfg.swaps_per_turn > 0 and s.swaps >= cfg.swaps_per_turn
					else "open"])
		"redraw":
			out.append("Redraw (the whole hand, %d a fight): %d left." % [cfg.redraws_per_fight,
					maxi(cfg.redraws_per_fight - s.redraws, 0)])
		"keep":
			var kept := ProtoSliceRules.kept_cards(s)
			out.append("Kept for next turn: %s." % (", ".join(kept) if not kept.is_empty() else "none"))
	out.append("Sectors are numbered 0-%d clockwise from the top. Socket n of the tower faces sector n (the tower never turns):" % (cfg.sectors - 1))
	var socks: Array = []
	for i in cfg.sectors:
		var k: Dictionary = s.sockets[i]
		var life := int(k.get("life", 0))
		socks.append("socket %d %s%s" % [i, "empty" if String(k.kind) == "" else "%s %d/%d HP" % [String(k.kind).to_upper(),
				int(k.hp), cfg.hp_of(String(k.kind))], "" if String(k.kind) == "" or life <= 0 else
				(", expires at this END TURN" if life == 1 else ", %d END TURNs left" % life)])
	out.append("  " + "; ".join(socks))
	if not s.buffs.is_empty():
		var bl: Array = []
		for b in s.buffs:
			var bs := ProtoSliceRules.buff_sockets(cfg, b)
			bl.append("%s on sockets %s" % [String(b.kind).to_upper(), ", ".join(bs.map(func(x): return str(x)))])
		out.append("Buffs played this turn (they act at END TURN on the slices standing then): %s." % "; ".join(bl))
	if s.outcome != "":
		out.append("THE FIGHT IS OVER: %s. Use restart or new --seed N." % s.outcome.to_upper())
		return "\n".join(out) + "\n"
	var drones: Array = []
	for e in s.enemies:
		var dk := ProtoSliceRules.drone_kind(e)
		drones.append("%s (%s%s sector %d, %d HP)" % [ProtoSliceRules.drone_label(int(e.id)),
				"" if dk == ProtoSliceConfig.BASE_DRONE else dk.to_upper() + ", ", "INNER" if int(e.ring) ==
				ProtoSliceState.INNER else "OUTER", int(e.sector), int(e.hp)])
	out.append("Drones: %s." % (", ".join(drones) if not drones.is_empty() else "none"))
	var inc: Array = []
	for d in ProtoSliceRules.incoming(s):
		inc.append(str(int(d.sector)))
	out.append("Next wave (appears on OUTER at this END TURN): %s." % ("sectors " + ", ".join(inc) if not inc.is_empty() else "none"))
	out.append("If you END TURN now you lose %d HP." % ProtoSliceRules.hp_lost_now(s, cfg))
	out.append("Moves (command: move <id>):")
	for m in ProtoSliceMoves.read(view).moves:
		var id := String(m.id)
		if id in ["undo", "restart", "new_seed", "switch_fight", "switch_deck"]:
			continue
		var line := "%s  %s" % [id, String(m.name)]
		if String(m.get("preview", "")) != "":
			line += "  [END TURN after this would cost %s HP]" % m.preview
		out.append(line)
	return "\n".join(out) + "\n"


## Plain lines for the events of one END TURN (ProtoSliceRules.end_turn's list).
static func events_text(ev: Array) -> Array:
	var out: Array = []
	for e in ev:
		var who := ProtoSliceRules.drone_label(int(e.get("enemy", -1)))
		match String(e.type):
			"buff":
				var parts: Array = []
				if int(e.amp) != 1 or int(e.plus) != 0:
					parts.append("AMP: %s %s" % ["damage" if ProtoSliceRules.SHOOTERS.has(String(e.kind)) else "HP",
							("x%d" % int(e.amp)) if int(e.plus) == 0 else "+%d" % int(e.plus)])
				if int(e.bonus) > 0:
					parts.append("+%d HP this END TURN" % int(e.bonus))
				if int(e.extend) > 0:
					parts.append("+%d END TURN of life" % int(e.extend))
				out.append("%s at socket %d: %s." % [String(e.kind).to_upper(), int(e.socket), ", ".join(parts)])
			"mirror":
				out.append("MIRROR copies the %s of socket %d into socket %d." % [String(e.kind).to_upper(), int(e.from),
						int(e.socket)])
			"push":
				out.append("REPEL at socket %d pushes drone %s back to OUTER." % [int(e.socket), who])
			"fire":
				out.append("%s at socket %d shoots drone %s (%s) for %d: drone %s %s." % [String(e.get("kind",
						"gun")).to_upper(), int(e.socket), who,
						"INNER" if int(e.ring) == ProtoSliceState.INNER else "OUTER", int(e.damage), who,
						"is destroyed" if bool(e.kill) else "survives"])
			"hit":
				var after := " %s stays on INNER." % who if bool(e.stays) else " %s is spent." % who
				if String(e.kind) == "":
					out.append("drone %s hits empty socket %d: you lose %d HP;%s" % [who, int(e.socket), int(e.cost), after])
				elif bool(e.get("absorbed", false)):
					out.append("drone %s hits DECOY at socket %d: the DECOY absorbs it;%s" % [who, int(e.socket), after])
				else:
					var k := String(e.kind).to_upper()
					var left := maxi(int(e.slice_hp) - int(e.damage), 0)
					out.append("drone %s hits %s at socket %d: %s %d->%d%s;%s" % [who, k, int(e.socket), k, int(e.slice_hp),
							left, ", destroyed" if bool(e.destroyed) else "", after])
			"step":
				out.append("Drone %s steps in from OUTER sector %d to INNER sector %d." % [who, int(e.from), int(e.to)])
			"spawn":
				out.append("A new drone (%s) appears on OUTER sector %d." % [who, int(e.sector)])
			"summary":
				out.append("END TURN cost %d HP; you have %d HP.%s" % [int(e.hp_lost), int(e.hp),
						(" You %s the fight." % ("WON" if e.outcome == "won" else "LOST")) if String(e.outcome) != "" else ""])
	return out


static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
