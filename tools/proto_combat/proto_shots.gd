class_name ProtoShots
extends RefCounted
## The no-words read-test set (brief P_PROTO1 check 4): 24 seeded mid-turn boards, each saved as <n>.png, <n>_nw.png
## (every word hidden) and <n>.json (the ground truth from the END TURN preview). Run windowed only:
##   python tools/run_windowed.py --log <log> -- res://tools/proto_combat/proto_combat.tscn -- --shots=<dir>

const COUNT := 24
const FIRST_SEED := 300


## Captures the set into `dir` with `view`, then quits.
static func capture(view: ProtoCombatView, dir: String) -> void:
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
			view._refresh()
			await view.get_tree().process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			view.get_viewport().get_texture().get_image().save_png(base + ("_nw.png" if nw else ".png"))
		var f := FileAccess.open(base + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify(truth(view.state, cfg), "  "))
		f.close()
	view.get_tree().quit(0)


## Review shots for a human look (--demo=DIR): turn 1, a mid-fight turn with a waiting OUTER drone, a Zap hover, win, loss.
static func capture_demo(view: ProtoCombatView, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_dir = dir
	var cfg := view.cfg
	var s := ProtoRules.fight_from_seed(cfg, 7)
	await _demo_shot(view, s, "1_turn1", -1, -1)
	var mid := ProtoRules.fight_from_seed(cfg, 11)
	for t in 12:
		if ProtoRules.preview(mid, cfg).any(func(e): return e.type == "wait") and mid.hand.has("zap"):
			break
		ProtoRules.end_turn(mid, cfg)
	await _demo_shot(view, mid, "2_mid_blocked", -1, -1)
	var zi := mid.hand.find("zap")
	var target := -1
	for e in ProtoRules.preview(mid, cfg):
		if String(e.type) == "fire" and int(mid.enemy(int(e.enemy)).hp) > cfg.gun_damage:
			target = int(e.enemy)
			break
	if target < 0 and not mid.enemies.is_empty():
		target = int(mid.enemies[0].id)
	await _demo_shot(view, mid, "3_zap_hover", zi, target)
	var w := mid.copy(false)
	w.outcome = "won"
	await _demo_shot(view, w, "4_win", -1, -1)
	var l := mid.copy(false)
	l.outcome = "lost"
	l.hp = 0
	await _demo_shot(view, l, "5_loss", -1, -1)
	view.get_tree().quit(0)


static func _demo_shot(view: ProtoCombatView, s: ProtoState, name: String, sel: int, hover_enemy: int) -> void:
	view.state = s
	view.seed = s.seed
	view.selected = sel
	view.last_lost = -1
	view._hover_pos = Vector2(-1, -1)
	if hover_enemy >= 0:
		view._hover_pos = view.enemy_pos(s.enemy(hover_enemy))
	view._refresh()
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	view.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, name])


static var _dir := ""


## Board `i`: seed FIRST_SEED + i, (i % 4) turns played by seeded random cards, then (i % 3) cards of this turn.
static func board(cfg: ProtoConfig, i: int) -> ProtoState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + i
	for turns in range(i % 4, -1, -1):
		var s := ProtoRules.fight_from_seed(cfg, FIRST_SEED + i)
		for t in turns:
			_random_cards(s, cfg, rng, 3)
			ProtoRules.end_turn(s, cfg)
		if s.outcome != "":
			continue
		_random_cards(s, cfg, rng, i % 3)
		for k in rng.randi_range(0, cfg.sectors - 1):
			ProtoRules.turn_tower(s, cfg, 1)
		return s
	return ProtoRules.fight_from_seed(cfg, FIRST_SEED + i)


static func _random_cards(s: ProtoState, cfg: ProtoConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoRules.play(s, cfg, int(p.hand_index), p.target)


## Ground truth of board `s`: what each gun hits and for how much, each landing's slice and HP cost or BLOCKED, the
## ghosts, the HP lost this END TURN (all from ProtoRules.preview).
static func truth(s: ProtoState, cfg: ProtoConfig) -> Dictionary:
	var ev := ProtoRules.preview(s, cfg)
	var tower: Array = []
	for slice in cfg.sectors:
		tower.append({"slice": slice, "kind": cfg.tower_layout[slice] if cfg.tower_layout[slice] != "" else "BLANK",
				"faces_sector": ProtoRules.slice_sector(s, cfg, slice), "braced": bool(s.braced[slice])})
	var guns: Array = []
	var lands: Array = []
	var ghosts: Array = []
	var waits: Array = []
	for e in ev:
		match String(e.type):
			"fire":
				guns.append({"slice": e.slice, "sector": e.sector, "target_drone": e.enemy, "target_ring":
						"INNER" if int(e.ring) == ProtoState.INNER else "OUTER", "damage": e.damage, "kills": e.kill})
			"land":
				lands.append({"drone": e.enemy, "sector": e.sector, "slice": e.slice, "slice_kind":
						tower[int(e.slice)].kind, "blocked": e.blocked, "hp_cost": e.cost})
			"wait":
				waits.append({"drone": e.enemy, "outer_sector": e.from, "blocked_inner_sector": e.to})
			"step":
				ghosts.append({"drone": e.enemy, "from_outer_sector": e.from, "to_inner_sector": e.to, "step": e.step})
	var drones: Array = []
	for d in s.enemies:
		drones.append({"id": d.id, "ring": "INNER" if int(d.ring) == ProtoState.INNER else "OUTER", "sector": d.sector,
				"hp": d.hp, "step": d.step})
	var idle: Array = []
	for slice in cfg.sectors:
		if cfg.tower_layout[slice] == ProtoRules.GUN and not guns.any(func(g): return int(g.slice) == slice):
			idle.append(slice)
	return {
		"seed": s.seed, "turn": s.turn, "hp": s.hp, "rotation": s.rotation,
		"sector_note": "sector 0 is at the top, numbers run clockwise",
		"tower": tower, "drones": drones, "hand": s.hand, "energy": s.energy,
		"actions_this_turn": s.undo_stack.size(),
		"guns": guns, "guns_with_no_target": idle, "landings": lands, "ghosts": ghosts,
		"waiting_on_outer": waits, "inner_drones_after_end_turn": _inner_after(s, cfg),
		"incoming_next_wave": ProtoRules.incoming(s),
		"hp_lost_this_end_turn": int(ev.back().hp_lost),
	}


## The ids of the drones standing on INNER after this END TURN (the ones that carry over), sorted.
static func _inner_after(s: ProtoState, cfg: ProtoConfig) -> Array:
	var c := s.copy(false)
	ProtoRules.end_turn(c, cfg)
	var ids: Array = []
	for e in c.enemies:
		if int(e.ring) == ProtoState.INNER:
			ids.append(int(e.id))
	ids.sort()
	return ids
