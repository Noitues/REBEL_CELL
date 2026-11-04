class_name ProtoSliceShots
extends RefCounted
## The no-words read-test set of slice prototype P2: 24 seeded mid-fight boards, each saved as <n>.png, <n>_nw.png (every
## word hidden) and <n>.json (the ground truth from the END TURN preview). Run windowed only:
##   python tools/run_windowed.py --log <log> -- res://tools/proto_slice/proto_slice.tscn -- --shots=<dir> [--fight=hard]

const COUNT := 24
const FIRST_SEED := 300


## Captures the set into `dir` with `view`, then quits.
static func capture(view: ProtoSliceView, dir: String) -> void:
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
	# One extra frame (not in the read test): a card picked and the pointer on a socket, showing the install preview.
	var hs := ProtoSliceRules.fight_from_seed(cfg, FIRST_SEED)
	ProtoSliceRules.end_turn(hs, cfg)
	view.state = hs
	view.no_words = false
	view.selected = 0
	view._hover_pos = view.socket_pos(int(hs.enemies[0].sector))
	view._refresh()
	await view.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	view.get_viewport().get_texture().get_image().save_png(dir + "/hover_install.png")
	view.get_tree().quit(0)


## Board `i`: seed FIRST_SEED + i, 1 + (i % 4) turns played by seeded random installs, then (i % 3) installs this turn.
static func board(cfg: ProtoSliceConfig, i: int) -> ProtoSliceState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + i
	for turns in range(1 + i % 4, -1, -1):
		var s := ProtoSliceRules.fight_from_seed(cfg, FIRST_SEED + i)
		for t in turns:
			_random_cards(s, cfg, rng, cfg.energy_per_turn)
			ProtoSliceRules.end_turn(s, cfg)
		if s.outcome != "":
			continue
		_random_cards(s, cfg, rng, i % 3)
		return s
	return ProtoSliceRules.fight_from_seed(cfg, FIRST_SEED + i)


static func _random_cards(s: ProtoSliceState, cfg: ProtoSliceConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoSliceRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoSliceRules.install(s, cfg, int(p.hand_index), int(p.socket))


static func _sorted_keys(d: Dictionary) -> Array:
	var k: Array = d.keys()
	k.sort()
	return k


## Ground truth of board `s`: the sockets, what each gun hits and for how much, what each INNER drone's hit does (slice HP
## taken, slice destroyed, or player HP lost), the ghosts, the HP lost this END TURN (all from ProtoSliceRules.preview).
static func truth(s: ProtoSliceState, cfg: ProtoSliceConfig) -> Dictionary:
	var ev := ProtoSliceRules.preview(s, cfg)
	var sockets: Array = []
	for i in cfg.sectors:
		var k: Dictionary = s.sockets[i]
		sockets.append({"socket": i, "kind": "EMPTY" if String(k.kind) == "" else String(k.kind).to_upper(), "hp": k.hp,
				"life": int(k.get("life", 0))})
	var guns: Array = []
	var expires: Array = []
	var hits: Array = []
	var ghosts: Array = []
	for e in ev:
		match String(e.type):
			"fire":
				guns.append({"socket": e.socket, "target_drone": e.enemy, "target_ring":
						"INNER" if int(e.ring) == ProtoSliceState.INNER else "OUTER", "damage": e.damage, "kills": e.kill})
			"hit":
				hits.append({"drone": e.enemy, "socket": e.socket, "socket_kind": "EMPTY" if String(e.kind) == "" else
						String(e.kind).to_upper(), "slice_damage": e.damage, "destroys_slice": e.destroyed, "hp_cost": e.cost})
			"expire":
				expires.append(int(e.socket))
			"step":
				ghosts.append({"drone": e.enemy, "from_outer_sector": e.from, "to_inner_sector": e.to})
	var drones: Array = []
	for d in s.enemies:
		drones.append({"id": d.id, "letter": ProtoSliceRules.drone_label(int(d.id)), "ring": "INNER" if int(d.ring) ==
				ProtoSliceState.INNER else "OUTER", "sector": d.sector, "hp": d.hp, "kind": ProtoSliceRules.drone_kind(d)})
	return {
		"seed": s.seed, "turn": s.turn, "hp": s.hp,
		"sector_note": "sector 0 is at the top, numbers run clockwise; socket n faces sector n",
		"sockets": sockets, "drones": drones, "hand": s.hand, "energy": s.energy,
		"actions_this_turn": s.undo_stack.size(),
		"guns": guns, "hits": hits, "ghosts": ghosts, "expiring_sockets": expires,
		"incoming_next_wave": ProtoSliceRules.incoming(s),
		"next_kill_drones": _sorted_keys(ProtoSliceRules.next_kills(s, cfg)),
		"hp_lost_this_end_turn": int(ev.back().hp_lost),
	}
