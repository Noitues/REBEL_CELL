class_name ProtoMoves
extends RefCounted
## Game moves of combat prototype P1, in the GameMoves shape (GameMoves.mv), so bots and testers play it by move id.
## Every move runs through ProtoCombatView.act, the same path the mouse and keys use. A move's `preview` is the HP the
## END TURN would cost after it.

const SCREEN := "proto_combat"


## {screen, moves: [GameMoves.mv]} for `view` as it stands.
static func read(view: ProtoCombatView) -> Dictionary:
	var moves: Array = []
	var s := view.state
	var cfg := view.cfg
	if s.outcome == "":
		for i in s.hand.size():
			var kind: String = s.hand[i]
			if ProtoRules.why_not(s, cfg, i) != "":
				continue
			for t in ProtoRules.targets_for(s, cfg, kind):
				var a := {"do": "play", "hand": i, "target": t}
				moves.append(GameMoves.mv(move_id(i, t), describe(view, kind, t), _run(view, a), [],
						str(_lost_after(view, i, t))))
		for dir in [-1, 1]:
			var c := s.copy(false)
			ProtoRules.turn_tower(c, cfg, dir)
			moves.append(GameMoves.mv("turn_%s" % ("cw" if dir > 0 else "ccw"), "Turn the tower %s (free)" %
					("clockwise" if dir > 0 else "counter-clockwise"), _run(view, {"do": "turn", "dir": dir}), [],
					str(ProtoRules.hp_lost_now(c, cfg))))
		moves.append(GameMoves.mv("end_turn", "END TURN", _run(view, {"do": "end"}), [],
				str(ProtoRules.hp_lost_now(s, cfg))))
		if not s.undo_stack.is_empty():
			moves.append(GameMoves.mv("undo", "Undo the last card", _run(view, {"do": "undo"})))
	moves.append(GameMoves.mv("restart", "Restart this fight", _run(view, {"do": "restart"})))
	moves.append(GameMoves.mv("new_seed", "A new fight", _run(view, {"do": "new_seed"})))
	return {"screen": SCREEN, "moves": moves}


## Runs move `id`; "" on success, else why not.
static func act(view: ProtoCombatView, id: String) -> String:
	var m := GameMoves.find(read(view), id)
	if m.is_empty():
		return "No move %s" % id
	return String((m.run as Callable).call({}))


## A move's run: takes the bridge's filled args (none here) and does `a` through the view's one input path.
static func _run(view: ProtoCombatView, a: Dictionary) -> Callable:
	return func(_args: Dictionary) -> String: return view.act(a)


## The id of playing hand card `hand` at target `t`: play<hand>_<kind of target><values>, e.g. play0_enemy3, play2_enemy3_cw.
static func move_id(hand: int, t: Dictionary) -> String:
	if t.has("slice"):
		return "play%d_slice%d" % [hand, int(t.slice)]
	if t.has("enemy") and t.has("dir"):
		return "play%d_enemy%d_%s" % [hand, int(t.enemy), "cw" if int(t.dir) > 0 else "ccw"]
	if t.has("enemy"):
		return "play%d_enemy%d" % [hand, int(t.enemy)]
	return "play%d_%s" % [hand, "cw" if int(t.dir) > 0 else "ccw"]


## Words for playing `kind` at `t`.
static func describe(view: ProtoCombatView, kind: String, t: Dictionary) -> String:
	var dir_word := "clockwise" if int(t.get("dir", 0)) > 0 else "counter-clockwise"
	match kind:
		"turn":
			return "Turn the tower %s" % dir_word
		"brace":
			return "Brace slice %d (%s)" % [int(t.slice), _slice_word(view, int(t.slice))]
	var e := view.state.enemy(int(t.enemy))
	var where := "drone %d (%s sector %d, %d HP)" % [int(e.id), "INNER" if int(e.ring) == ProtoState.INNER else "OUTER",
			int(e.sector), int(e.hp)]
	if kind == "zap":
		return "Zap %s" % where
	return "Shove %s %s" % [where, dir_word]


static func _slice_word(view: ProtoCombatView, slice: int) -> String:
	var k: String = view.cfg.tower_layout[slice]
	return k if k != "" else "BLANK"


static func _lost_after(view: ProtoCombatView, hand: int, t: Dictionary) -> int:
	var c := view.state.copy(false)
	ProtoRules.play(c, view.cfg, hand, t)
	return ProtoRules.hp_lost_now(c, view.cfg)
