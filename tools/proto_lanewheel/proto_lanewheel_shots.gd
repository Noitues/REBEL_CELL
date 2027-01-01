class_name ProtoLaneWheelShots
extends RefCounted
## The read-test set of lane wheel prototype P3: 24 seeded mid-fight boards, each saved as <n>.png, <n>_nw.png (every
## word hidden) and <n>.json (the ground truth from the END TURN preview), plus hover frames (a card aimed, a rotate
## button). Run windowed only:
##   python tools/run_windowed.py --log <log> -- res://tools/proto_lanewheel/proto_lanewheel.tscn -- --shots=<dir> [--fight=hard]

const COUNT := 24
const FIRST_SEED := 300


## Captures the set into `dir` with `view`, then quits.
static func capture(view: ProtoLaneWheelView, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var cfg := view.cfg
	for i in COUNT:
		var s := board(cfg, i)
		view.state = s
		view.seed = s.seed
		view.selected = -1
		view.last_lost = -1
		view._hover_pos = Vector2(-1, -1)
		var base := "%s/%02d" % [dir, i]
		for nw in [false, true]:
			view.no_words = nw
			await _save(view, base + ("_nw.png" if nw else ".png"))
		var f := FileAccess.open(base + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify(truth(view.state, cfg), "  "))
		f.close()
	view.no_words = false
	# Hover frames: a GUN aimed at a lane, and the pointer on each rotate button.
	var hs := board(cfg, 1)
	view.state = hs
	var gi := hs.hand.find("gun")
	if gi < 0:
		hs.hand[0] = "gun"
		gi = 0
	hs.energy = cfg.energy_per_turn
	view.selected = gi
	view._hover_pos = ProtoLaneWheelView.cell_center(int(hs.enemies[0].lane) if not hs.enemies.is_empty() else 0, 3)
	await _save(view, dir + "/hover_install.png")
	view.selected = -1
	for pair in [["up", ProtoLaneWheelView.ROT_UP_RECT], ["down", ProtoLaneWheelView.ROT_DOWN_RECT]]:
		view._hover_pos = (pair[1] as Rect2).get_center()
		await _save(view, dir + "/hover_rotate_%s.png" % pair[0])
	view.get_tree().quit(0)


static func _save(view: ProtoLaneWheelView, path: String) -> void:
	view._refresh()
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	view.get_viewport().get_texture().get_image().save_png(path)


## Board `i`: seed FIRST_SEED + i, 1 + (i % 5) turns of seeded random play (a rotation half the time, then cards),
## then this turn: a rotation on odd boards and (i % 3) cards.
static func board(cfg: ProtoLaneWheelConfig, i: int) -> ProtoLaneWheelState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + i
	for turns in range(1 + i % 5, -1, -1):
		var s := ProtoLaneWheelRules.fight_from_seed(cfg, FIRST_SEED + i)
		for t in turns:
			if rng.randi_range(0, 1) == 1:
				ProtoLaneWheelRules.rotate(s, cfg, [ProtoLaneWheelRules.UP, ProtoLaneWheelRules.DOWN][rng.randi_range(0, 1)])
			_random_cards(s, cfg, rng, cfg.energy_per_turn)
			ProtoLaneWheelRules.end_turn(s, cfg)
		if s.outcome != "":
			continue
		if i % 2 == 1:
			ProtoLaneWheelRules.rotate(s, cfg, ProtoLaneWheelRules.DOWN if i % 4 == 1 else ProtoLaneWheelRules.UP)
		_random_cards(s, cfg, rng, i % 3)
		return s
	return ProtoLaneWheelRules.fight_from_seed(cfg, FIRST_SEED + i)


static func _random_cards(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoLaneWheelRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoLaneWheelRules.play(s, cfg, int(p.hand_index), int(p.target))


## Ground truth of board `s`: sockets, enemies, what each gun hits, what reaches the wheel, HP lost, where each enemy
## stands after END TURN, and what one rotation step either way would change (HP lost then).
static func truth(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> Dictionary:
	var ev := ProtoLaneWheelRules.preview(s, cfg)
	var sockets: Array = []
	for l in cfg.lanes:
		var k: Dictionary = s.sockets[l]
		sockets.append({"lane": l, "kind": "EMPTY" if String(k.kind) == "" else String(k.kind).to_upper(), "hp": k.hp})
	var guns: Array = []
	var hits: Array = []
	for e in ev:
		match String(e.type):
			"fire":
				guns.append({"lane": e.lane, "target": ProtoLaneWheelRules.enemy_label(int(e.enemy)), "damage": e.damage,
						"kills": e.kill})
			"hit":
				hits.append({"enemy": ProtoLaneWheelRules.enemy_label(int(e.enemy)), "lane": e.lane, "socket_kind":
						"EMPTY" if String(e.kind) == "" else String(e.kind).to_upper(), "destroys_slice": e.destroyed,
						"hp_cost": e.cost})
	var enemies: Array = []
	var nxt := ProtoLaneWheelRules.next_positions(s, cfg)
	for e in s.enemies:
		var n: Dictionary = nxt.get(int(e.id), {})
		enemies.append({"letter": ProtoLaneWheelRules.enemy_label(int(e.id)), "kind": e.kind, "lane": e.lane,
				"col": e.col, "hp": e.hp, "next": n if not n.is_empty() else "gone"})
	var rot := {}
	for pair in [["up", ProtoLaneWheelRules.UP], ["down", ProtoLaneWheelRules.DOWN]]:
		var c := s.copy(false)
		c.energy = 99
		ProtoLaneWheelRules.rotate(c, cfg, int(pair[1]))
		rot[pair[0]] = ProtoLaneWheelRules.hp_lost_now(c, cfg)
	return {"seed": s.seed, "turn": s.turn, "hp": s.hp, "sockets": sockets, "enemies": enemies, "guns": guns,
			"hits": hits, "incoming": ProtoLaneWheelRules.incoming(s), "hp_lost_this_end_turn": int(ev.back().hp_lost),
			"hp_lost_after_one_step": rot}
