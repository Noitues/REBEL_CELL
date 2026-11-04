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
	for e in ev:
		match String(e.type):
			"fire":
				guns.append({"slice": e.slice, "sector": e.sector, "target_drone": e.enemy, "target_ring":
						"INNER" if int(e.ring) == ProtoState.INNER else "OUTER", "damage": e.damage, "kills": e.kill})
			"land":
				lands.append({"drone": e.enemy, "sector": e.sector, "slice": e.slice, "slice_kind":
						tower[int(e.slice)].kind, "blocked": e.blocked, "hp_cost": e.cost})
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
		"incoming_next_wave": ProtoRules.incoming(s),
		"hp_lost_this_end_turn": int(ev.back().hp_lost),
	}
