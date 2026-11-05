class_name ProtoHybridMoves
extends RefCounted
## Game moves of hybrid prototype P4, in the GameMoves shape (GameMoves.mv), so bots and testers play it by move id.
## Every move runs through ProtoHybridView.act, the same path the mouse and keys use. A move's `preview` is the HP the
## END TURN would cost after it.

const SCREEN := "proto_hybrid"


## {screen, moves: [GameMoves.mv]} for `view` as it stands. A card's move id names the card KIND and its target, never
## its hand position (gun_lane2, amp_lane5, harden), so ids do not shift after a play; swap_<kind> / keep_<kind> make
## the consistency move on that card.
static func read(view: ProtoHybridView) -> Dictionary:
	var moves: Array = []
	var s := view.state
	var cfg := view.cfg
	if s.outcome == "":
		for p in ProtoHybridRules.legal_plays(s, cfg):
			var a := {"do": "play", "hand": int(p.hand_index), "target": int(p.target)}
			var c := s.copy(false)
			ProtoHybridRules.play(c, cfg, int(p.hand_index), int(p.target))
			moves.append(GameMoves.mv(move_id(String(p.kind), int(p.target)), describe(view, String(p.kind),
					int(p.target)), _run(view, a), [], str(ProtoHybridRules.hp_lost_now(c, cfg))))
		for pair in [["rotate_up", ProtoHybridRules.UP], ["rotate_down", ProtoHybridRules.DOWN]]:
			var dir: int = pair[1]
			if ProtoHybridRules.why_not_rotate(s, cfg, dir) != "":
				continue
			var c := s.copy(false)
			ProtoHybridRules.rotate(c, cfg, dir)
			var cost := ProtoHybridRules.step_cost(s, cfg, dir)
			moves.append(GameMoves.mv(String(pair[0]), "Turn the wheel one step %s: every slice moves one lane %s (%s)" %
					["up" if dir < 0 else "down", "up" if dir < 0 else "down", "free" if cost == 0 else
					("%d energy" % cost if cost > 0 else "refunds %d energy" % -cost)], _run(view, {"do": "rotate",
					"dir": dir}), [], str(ProtoHybridRules.hp_lost_now(c, cfg))))
		for m in ProtoHybridRules.consistency_moves(s, cfg):
			var kind := String(m.kind)
			var words := ("Swap %s: discard it and draw the next card (free, once a turn, can't be undone)" % kind.to_upper()
					if String(m.do) == "swap" else ("Unmark %s (it will not stay)" % kind.to_upper() if s.keep.has(kind)
					else "Keep %s: it stays in hand for next turn" % kind.to_upper()))
			moves.append(GameMoves.mv("%s_%s" % [String(m.do), kind], words, _run(view, {"do": "cons",
					"hand": int(m.hand_index)})))
		moves.append(GameMoves.mv("end_turn", "END TURN", _run(view, {"do": "end"}), [],
				str(ProtoHybridRules.hp_lost_now(s, cfg))))
		if not s.undo_stack.is_empty():
			moves.append(GameMoves.mv("undo", "Undo the last action", _run(view, {"do": "undo"})))
	moves.append(GameMoves.mv("restart", "Restart this fight", _run(view, {"do": "restart"})))
	moves.append(GameMoves.mv("new_seed", "A new fight", _run(view, {"do": "new_seed"})))
	moves.append(GameMoves.mv("switch_fight", "Switch to the %s fight (same seed)" % view.next_fight(),
			_run(view, {"do": "fight"})))
	if not cfg.deck_order.is_empty():
		moves.append(GameMoves.mv("switch_deck", "Switch to the %s deck (same seed)" % view.next_deck(),
				_run(view, {"do": "deck"})))
	moves.append(GameMoves.mv("switch_consistency", "Switch the hand move to %s (same seed, restarts)" %
			view.next_consistency(), _run(view, {"do": "consistency"})))
	return {"screen": SCREEN, "moves": moves}


## Runs move `id`; "" on success, else why not.
static func act(view: ProtoHybridView, id: String) -> String:
	var m := GameMoves.find(read(view), id)
	if m.is_empty():
		return "No move %s" % id
	return String((m.run as Callable).call({}))


static func _run(view: ProtoHybridView, a: Dictionary) -> Callable:
	return func(_args: Dictionary) -> String: return view.act(a)


## The id of playing card `kind` on `target`: gun_lane2, amp_lane5 (a lane), harden / charge (no pick).
static func move_id(kind: String, target: int) -> String:
	if target < 0:
		return kind
	return "%s_lane%d" % [kind, target]


## Words for playing `kind` on `target`.
static func describe(view: ProtoHybridView, kind: String, target: int) -> String:
	var s := view.state
	var cfg := view.cfg
	match kind:
		"amp", "extend":
			var ls: Array = ProtoHybridRules.buff_lanes(cfg, {"kind": kind, "lane": target})
			return "%s on lanes %s (this END TURN)" % [kind.to_upper(), ", ".join(ls.map(func(x): return str(x)))]
		"mirror":
			return "MIRROR lane %d: a copy of its slice works in lane %d this END TURN" % [target,
					ProtoHybridRules.mirror_lane(cfg, target)]
		"harden":
			return "HARDEN: +%d HP on every slice this END TURN" % cfg.harden_hp
		"charge":
			return "CHARGE: +%d energy now" % cfg.charge_energy
		"draw":
			return "DRAW: draw %d cards now (can't be undone)" % cfg.draw_cards
	var k: Dictionary = s.sockets[target]
	var now := "empty" if String(k.kind) == "" else "replaces its %s (%d HP, %d turns left)" % [
			String(k.kind).to_upper(), int(k.hp), int(k.life)]
	var life := 1 if kind == "decoy" else cfg.slice_life
	return "Install %s (%d HP, works %d END TURN%s) into the socket facing lane %d (%s)" % [kind.to_upper(),
			cfg.hp_of(kind), life, "" if life == 1 else "s", target, now]
