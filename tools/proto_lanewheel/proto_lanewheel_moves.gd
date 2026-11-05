class_name ProtoLaneWheelMoves
extends RefCounted
## Game moves of lane wheel prototype P3, in the GameMoves shape (GameMoves.mv), so bots and testers play it by move id.
## Every move runs through ProtoLaneWheelView.act, the same path the mouse and keys use. A move's `preview` is the HP
## the END TURN would cost after it.

const SCREEN := "proto_lanewheel"


## {screen, moves: [GameMoves.mv]} for `view` as it stands. A card's move id names the card KIND and its target, never
## its hand position (gun_lane2, push_lane0, shift_col4), so ids do not shift after a play.
static func read(view: ProtoLaneWheelView) -> Dictionary:
	var moves: Array = []
	var s := view.state
	var cfg := view.cfg
	if s.outcome == "":
		for p in ProtoLaneWheelRules.legal_plays(s, cfg):
			var a := {"do": "play", "hand": int(p.hand_index), "target": int(p.target)}
			var c := s.copy(false)
			ProtoLaneWheelRules.play(c, cfg, int(p.hand_index), int(p.target))
			moves.append(GameMoves.mv(move_id(String(p.kind), int(p.target)), describe(view, String(p.kind),
					int(p.target)), _run(view, a), [], str(ProtoLaneWheelRules.hp_lost_now(c, cfg))))
		for pair in [["rotate_up", ProtoLaneWheelRules.UP], ["rotate_down", ProtoLaneWheelRules.DOWN]]:
			var dir: int = pair[1]
			if ProtoLaneWheelRules.why_not_rotate(s, cfg, dir) != "":
				continue
			var c := s.copy(false)
			ProtoLaneWheelRules.rotate(c, cfg, dir)
			var cost := cfg.rotation_cost(s.rot + dir) - cfg.rotation_cost(s.rot)
			moves.append(GameMoves.mv(String(pair[0]), "Turn the wheel one step %s: every slice moves one lane %s (%s)" %
					["up" if dir < 0 else "down", "up" if dir < 0 else "down", "free" if cost == 0 else
					("%d energy" % cost if cost > 0 else "refunds %d energy" % -cost)], _run(view, {"do": "rotate",
					"dir": dir}), [], str(ProtoLaneWheelRules.hp_lost_now(c, cfg))))
		moves.append(GameMoves.mv("end_turn", "END TURN", _run(view, {"do": "end"}), [],
				str(ProtoLaneWheelRules.hp_lost_now(s, cfg))))
		if not s.undo_stack.is_empty():
			moves.append(GameMoves.mv("undo", "Undo the last action", _run(view, {"do": "undo"})))
	moves.append(GameMoves.mv("restart", "Restart this fight", _run(view, {"do": "restart"})))
	moves.append(GameMoves.mv("new_seed", "A new fight", _run(view, {"do": "new_seed"})))
	moves.append(GameMoves.mv("switch_fight", "Switch to the %s fight (same seed)" % view.next_fight(),
			_run(view, {"do": "fight"})))
	return {"screen": SCREEN, "moves": moves}


## Runs move `id`; "" on success, else why not.
static func act(view: ProtoLaneWheelView, id: String) -> String:
	var m := GameMoves.find(read(view), id)
	if m.is_empty():
		return "No move %s" % id
	return String((m.run as Callable).call({}))


static func _run(view: ProtoLaneWheelView, a: Dictionary) -> Callable:
	return func(_args: Dictionary) -> String: return view.act(a)


## The id of playing card `kind` on `target`: gun_lane2, shield_lane0, push_lane3 (a lane), shift_col4 (a column).
static func move_id(kind: String, target: int) -> String:
	if kind == "shift":
		return "shift_col%d" % target
	return "%s_lane%d" % [kind, target]


## Words for playing `kind` on `target`.
static func describe(view: ProtoLaneWheelView, kind: String, target: int) -> String:
	var s := view.state
	match kind:
		"push":
			var e := ProtoLaneWheelRules.front_enemy(s, target)
			return "PUSH lane %d: enemy %s goes back from column %d to %d" % [target,
					ProtoLaneWheelRules.enemy_label(int(e.id)), int(e.col), mini(int(e.col) + view.cfg.push_columns,
					view.cfg.columns)]
		"shift":
			var ids: Array = s.enemies.filter(func(e): return int(e.col) == target).map(
					func(e): return ProtoLaneWheelRules.enemy_label(int(e.id)))
			return "SHIFT column %d: enemies %s move one lane down" % [target, ", ".join(ids)]
	var k: Dictionary = s.sockets[target]
	var now := "empty" if String(k.kind) == "" else "replaces its %s (%d HP left)" % [String(k.kind).to_upper(),
			int(k.hp)]
	return "Install %s (%d HP) into the socket facing lane %d (%s)" % [kind.to_upper(), view.cfg.hp_of(kind), target,
			now]
