class_name ProtoMoves
extends RefCounted
## Game moves of combat prototype P1, in the GameMoves shape (GameMoves.mv), so bots and testers play it by move id.
## Every move runs through ProtoCombatView.act, the same path the mouse and keys use. A move's `preview` is the HP the
## END TURN would cost after it.

const SCREEN := "proto_combat"


## {screen, moves: [GameMoves.mv]} for `view` as it stands. A card's move id names the card KIND and its target, never its
## hand position, so ids do not shift after a play (two copies of a card share the id; the first one in hand is played).
static func read(view: ProtoCombatView) -> Dictionary:
	var moves: Array = []
	var s := view.state
	var cfg := view.cfg
	if s.outcome == "":
		var seen: Dictionary = {}
		for i in s.hand.size():
			var kind: String = s.hand[i]
			if seen.has(kind) or ProtoRules.why_not(s, cfg, i) != "":
				continue
			seen[kind] = true
			for t in ProtoRules.targets_for(s, cfg, kind):
				var a := {"do": "play", "hand": i, "target": t}
				moves.append(GameMoves.mv(move_id(kind, t, s, cfg), describe(view, kind, t), _run(view, a), [],
						str(_lost_after(view, i, t))))
		for dir in [-1, 1]:
			var c := s.copy(false)
			var cost := ProtoRules.turn_cost(s, cfg)
			if ProtoRules.turn_tower(c, cfg, dir) != "":
				continue
			var word := "clockwise" if dir > 0 else "counter-clockwise"
			moves.append(GameMoves.mv("turn_%s" % ("cw" if dir > 0 else "ccw"), "Turn the tower one slice %s (%s)" % [word,
					"free" if cost == 0 else "costs %d energy" % cost], _run(view, {"do": "turn", "dir": dir}), [],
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


## The id of playing card `kind` at target `t`: <kind>_<drone letter>[_cw|_ccw] or brace_s<n> where n is the SECTOR the
## chosen slice faces now (the board labels sectors only), e.g. zap_A, shove_C_ccw, brace_s3. Without a state the tower is
## taken at rotation 0.
static func move_id(kind: String, t: Dictionary, s: ProtoState = null, cfg: ProtoConfig = null) -> String:
	if t.has("slice"):
		var sector := int(t.slice) if s == null else ProtoRules.slice_sector(s, cfg, int(t.slice))
		return "%s_s%d" % [kind, sector]
	var tail := ""
	if t.has("dir"):
		tail = "_cw" if int(t.dir) > 0 else "_ccw"
	return "%s_%s%s" % [kind, ProtoRules.drone_label(int(t.enemy)), tail]


## Words for playing `kind` at `t`.
static func describe(view: ProtoCombatView, kind: String, t: Dictionary) -> String:
	var cfg := view.cfg
	if kind == "brace":
		return "Brace the slice facing sector %d (%s)" % [ProtoRules.slice_sector(view.state, cfg, int(t.slice)),
				_slice_word(view, int(t.slice))]
	var e := view.state.enemy(int(t.enemy))
	var where := "drone %s (%s sector %d, %d HP)" % [ProtoRules.drone_label(int(e.id)),
			"INNER" if int(e.ring) == ProtoState.INNER else "OUTER", int(e.sector), int(e.hp)]
	if kind == "zap":
		return "Zap %s" % where
	var dir := int(t.dir)
	var dest := posmod(int(e.sector) + dir, cfg.sectors)
	var other := ProtoRules.occupant(view.state, int(e.ring), dest, int(e.id))
	var out := "Shove %s %s" % [where, "clockwise" if dir > 0 else "counter-clockwise"]
	if other.is_empty():
		var slice := ProtoRules.facing_slice(view.state, cfg, dest)
		return out + " to sector %d, which faces the %s slice" % [dest, _slice_word(view, slice)]
	return out + ": into drone %s in sector %d, both take %d and nobody moves" % [ProtoRules.drone_label(int(other.id)), dest,
			cfg.shove_bump_damage]


static func _slice_word(view: ProtoCombatView, slice: int) -> String:
	var k: String = view.cfg.tower_layout[slice]
	return k if k != "" else "BLANK"


static func _lost_after(view: ProtoCombatView, hand: int, t: Dictionary) -> int:
	var c := view.state.copy(false)
	ProtoRules.play(c, view.cfg, hand, t)
	return ProtoRules.hp_lost_now(c, view.cfg)
