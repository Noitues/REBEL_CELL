class_name ProtoHybridShots
extends RefCounted
## The shot set of hybrid prototype P4: COUNT seeded mid-fight boards of the fight the view runs, each saved as <n>.png,
## <n>_nw.png (every word hidden) and <n>.json (the ground truth from the END TURN preview), plus hover frames (a slice
## aimed, a buff aimed, a rotate button, the swap / keep spot). Run windowed only:
##   python tools/run_windowed.py --log <log> -- res://tools/proto_hybrid/proto_hybrid.tscn -- --shots=<dir> [--fight=hard]

const COUNT := 8
const FIRST_SEED := 400


## Captures the set into `dir` with `view`, then quits.
static func capture(view: ProtoHybridView, dir: String) -> void:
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
	# Hover frames: a slice aimed at a lane, a buff aimed at a lane, each rotate button, a card over the swap / keep spot.
	var hs := board(cfg, 1)
	hs.energy = cfg.energy_per_turn
	view.state = hs
	var lane := int(hs.enemies[0].lane) if not hs.enemies.is_empty() else 0
	for kind in ["gun", "amp"]:
		var gi := hs.hand.find(kind)
		if gi < 0:
			hs.hand[hs.hand.size() - 1] = kind
			gi = hs.hand.size() - 1
		view.selected = gi
		view._hover_pos = ProtoHybridView.cell_center(lane, 3)
		await _save(view, dir + "/hover_%s.png" % kind)
	view.selected = -1
	for pair in [["up", ProtoHybridView.ROT_UP_RECT], ["down", ProtoHybridView.ROT_DOWN_RECT]]:
		view._hover_pos = (pair[1] as Rect2).get_center()
		await _save(view, dir + "/hover_rotate_%s.png" % pair[0])
	view.selected = 0
	view._hover_pos = ProtoHybridView.CONS_RECT.get_center()
	await _save(view, dir + "/hover_consistency.png")
	view.get_tree().quit(0)


static func _save(view: ProtoHybridView, path: String) -> void:
	view._refresh()
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	view.get_viewport().get_texture().get_image().save_png(path)


## Board `i`: seed FIRST_SEED + i, 1 + (i % 5) turns of seeded random play (a rotation half the time, then cards),
## then this turn: a rotation on odd boards and (i % 3) cards.
static func board(cfg: ProtoHybridConfig, i: int) -> ProtoHybridState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + i
	for turns in range(1 + i % 5, -1, -1):
		var s := ProtoHybridRules.fight_from_seed(cfg, FIRST_SEED + i)
		for t in turns:
			if rng.randi_range(0, 1) == 1:
				ProtoHybridRules.rotate(s, cfg, [ProtoHybridRules.UP, ProtoHybridRules.DOWN][rng.randi_range(0, 1)])
			_random_cards(s, cfg, rng, cfg.energy_per_turn)
			ProtoHybridRules.end_turn(s, cfg)
		if s.outcome != "":
			continue
		if i % 2 == 1:
			ProtoHybridRules.rotate(s, cfg, ProtoHybridRules.DOWN if i % 4 == 1 else ProtoHybridRules.UP)
		_random_cards(s, cfg, rng, i % 3)
		return s
	return ProtoHybridRules.fight_from_seed(cfg, FIRST_SEED + i)


static func _random_cards(s: ProtoHybridState, cfg: ProtoHybridConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoHybridRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoHybridRules.play(s, cfg, int(p.hand_index), int(p.target))


## Ground truth of board `s`: sockets (kind, HP, life), this turn's buffs, what each shooter hits, what reaches the wheel,
## what expires, HP lost and where each enemy stands after END TURN.
static func truth(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Dictionary:
	var ev := ProtoHybridRules.preview(s, cfg)
	var sockets: Array = []
	for l in cfg.lanes:
		var k: Dictionary = s.sockets[l]
		sockets.append({"lane": l, "kind": "EMPTY" if String(k.kind) == "" else String(k.kind).to_upper(), "hp": k.hp,
				"life": k.life})
	var shots: Array = []
	var hits: Array = []
	var expires: Array = []
	for e in ev:
		match String(e.type):
			"fire":
				shots.append({"lane": e.lane, "kind": e.kind, "target": ProtoHybridRules.enemy_label(int(e.enemy)),
						"damage": e.damage, "kills": e.kill})
			"hit":
				hits.append({"enemy": ProtoHybridRules.enemy_label(int(e.enemy)), "lane": e.lane, "socket_kind":
						"EMPTY" if String(e.kind) == "" else String(e.kind).to_upper(), "destroys_slice": e.destroyed,
						"absorbed": e.absorbed, "hp_cost": e.cost})
			"expire":
				expires.append({"lane": e.lane, "kind": e.kind})
	var enemies: Array = []
	var nxt := ProtoHybridRules.next_positions(s, cfg)
	for e in s.enemies:
		var n: Dictionary = nxt.get(int(e.id), {})
		enemies.append({"letter": ProtoHybridRules.enemy_label(int(e.id)), "kind": e.kind, "lane": e.lane,
				"col": e.col, "hp": e.hp, "next": n if not n.is_empty() else "gone"})
	return {"seed": s.seed, "turn": s.turn, "hp": s.hp, "sockets": sockets, "buffs": s.buffs, "enemies": enemies,
			"shots": shots, "hits": hits, "expires": expires, "incoming": ProtoHybridRules.incoming(s),
			"hp_lost_this_end_turn": int(ev.back().hp_lost)}
