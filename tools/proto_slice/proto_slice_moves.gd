class_name ProtoSliceMoves
extends RefCounted
## Game moves of slice prototype P2, in the GameMoves shape (GameMoves.mv), so bots and testers play it by move id.
## Every move runs through ProtoSliceView.act, the same path the mouse and keys use. A move's `preview` is the HP the
## END TURN would cost after it.

const SCREEN := "proto_slice"


## {screen, moves: [GameMoves.mv]} for `view` as it stands. A card's move id names the card KIND and the socket, never
## its hand position, so ids do not shift after a play (two copies of a card share the id; the first one in hand plays).
static func read(view: ProtoSliceView) -> Dictionary:
	var moves: Array = []
	var s := view.state
	var cfg := view.cfg
	if s.outcome == "":
		for p in ProtoSliceRules.legal_plays(s, cfg):
			var a := {"do": "install", "hand": int(p.hand_index), "socket": int(p.socket)}
			moves.append(GameMoves.mv(move_id(p.kind, int(p.socket)), describe(view, p.kind, int(p.socket)), _run(view, a),
					[], str(_lost_after(view, int(p.hand_index), int(p.socket)))))
		# PROTO2g: the fight's consistency move (swap_<kind>, keep_<kind>, redraw). It changes the hand, not the board, so
		# its END TURN cost is the board's as it stands.
		for m in ProtoSliceRules.consistency_moves(s, cfg):
			var a := {"do": "cons", "hand": int(m.hand_index)}
			moves.append(GameMoves.mv(cons_id(m), cons_words(view, m), _run(view, a), [],
					str(ProtoSliceRules.hp_lost_now(s, cfg))))
		moves.append(GameMoves.mv("end_turn", "END TURN", _run(view, {"do": "end"}), [],
				str(ProtoSliceRules.hp_lost_now(s, cfg))))
		if not s.undo_stack.is_empty():
			moves.append(GameMoves.mv("undo", "Undo the last card", _run(view, {"do": "undo"})))
	moves.append(GameMoves.mv("restart", "Restart this fight", _run(view, {"do": "restart"})))
	moves.append(GameMoves.mv("new_seed", "A new fight", _run(view, {"do": "new_seed"})))
	moves.append(GameMoves.mv("switch_fight", "Switch to the %s fight (same seed)" % view.next_fight(),
			_run(view, {"do": "fight"})))
	moves.append(GameMoves.mv("switch_deck", "Fight 2 with the %s deck (same seed)" % view.next_deck(),
			_run(view, {"do": "deck"})))
	return {"screen": SCREEN, "moves": moves}


## The id of consistency move `m` (ProtoSliceRules.consistency_moves): swap_gun, keep_amp, redraw.
static func cons_id(m: Dictionary) -> String:
	return "redraw" if String(m.do) == "redraw" else "%s_%s" % [String(m.do), String(m.kind)]


## Words for consistency move `m`.
static func cons_words(view: ProtoSliceView, m: Dictionary) -> String:
	var cfg := view.cfg
	match String(m.do):
		"swap":
			return "Swap %s: discard it and draw a card (%s; a draw can't be undone)" % [String(m.kind).to_upper(),
					"free" if cfg.swap_cost == 0 else "%d energy" % cfg.swap_cost]
		"keep":
			if view.state.keep.has(String(m.kind)):
				return "Stop keeping %s (it is discarded at END TURN like the rest)" % String(m.kind).to_upper()
			return "Keep %s: it stays in hand for next turn (up to %d kept)" % [String(m.kind).to_upper(), cfg.keep_cards]
	return "Redraw: discard your hand and draw as many cards (%d a fight; a draw can't be undone)" % cfg.redraws_per_fight


## Runs move `id`; "" on success, else why not.
static func act(view: ProtoSliceView, id: String) -> String:
	var m := GameMoves.find(read(view), id)
	if m.is_empty():
		return "No move %s" % id
	return String((m.run as Callable).call({}))


## A move's run: takes the bridge's filled args (none here) and does `a` through the view's one input path.
static func _run(view: ProtoSliceView, a: Dictionary) -> Callable:
	return func(_args: Dictionary) -> String: return view.act(a)


## The id of installing card `kind` into socket `socket`, e.g. gun_socket2, shield_socket0; a buff names the socket its
## area starts at (amp_socket4 = sockets 4 and 5); a buff with no pick is its kind alone (harden).
static func move_id(kind: String, socket: int) -> String:
	if socket < 0:
		return kind
	return "%s_socket%d" % [kind, socket]


## Words for installing `kind` into `socket`.
static func describe(view: ProtoSliceView, kind: String, socket: int) -> String:
	var cfg := view.cfg
	if cfg.is_buff(kind):
		var words: String = view.card_words(kind)[1]
		if socket < 0:
			return "Play %s: %s" % [kind.to_upper(), words]
		return "Play %s on sockets %s: %s" % [kind.to_upper(), ", ".join(view.play_sockets(kind, socket).map(
				func(x): return str(x))), words]
	var slot: Dictionary = view.state.sockets[socket]
	if ProtoSliceRules.absorbs_all(cfg, kind):
		return "Install DECOY into socket %d (absorbs every hit there this END TURN, then goes; %s)" % [socket,
				"empty" if String(slot.kind) == "" else "replaces its %s" % String(slot.kind).to_upper()]
	var now := "empty" if String(slot.kind) == "" else "replaces its %s (%d HP left)" % [String(slot.kind).to_upper(),
			int(slot.hp)]
	return "Install %s (%d HP) into socket %d, facing sector %d (%s)" % [kind.to_upper(), view.cfg.hp_of(kind), socket,
			socket, now]


static func _lost_after(view: ProtoSliceView, hand: int, socket: int) -> int:
	var c := view.state.copy(false)
	ProtoSliceRules.install(c, view.cfg, hand, socket)
	return ProtoSliceRules.hp_lost_now(c, view.cfg)
