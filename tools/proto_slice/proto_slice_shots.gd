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
	# PROTO2e: each buff card picked with the pointer on a socket (the area it would cover), when the fight has buffs.
	for kind in ["amp", "extend", "harden"]:
		if not _has_buffs(cfg) or int(cfg.deck_counts.get(kind, 0)) <= 0:
			continue
		var bs := ProtoSliceRules.fight_from_seed(cfg, FIRST_SEED + 1)
		ProtoSliceRules.end_turn(bs, cfg)
		bs.hand[0] = kind
		bs.energy = cfg.energy_per_turn
		for h in range(1, bs.hand.size()):
			if not cfg.is_buff(String(bs.hand[h])):
				ProtoSliceRules.install(bs, cfg, h, int(bs.enemies[0].sector))
				break
		view.state = bs
		view.selected = 0
		view._hover_pos = view.socket_pos(int(bs.enemies[0].sector))
		view._refresh()
		await view.get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.get_viewport().get_texture().get_image().save_png(dir + "/hover_%s.png" % kind)
	# PROTO2g: a card dragged onto the swap spot (the spot lit), when the fight has the swap.
	if cfg.consistency != "":
		var ss := ProtoSliceRules.fight_from_seed(cfg, FIRST_SEED + 2)
		view.state = ss
		view.selected = 0
		view._hover_pos = ProtoSliceView.CONS_RECT.get_center()
		view._refresh()
		await view.get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.get_viewport().get_texture().get_image().save_png(dir + "/hover_swap.png")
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
		# PROTO2g: on every other board the swap is made first (the spot's dot goes hollow).
		if cfg.consistency == "swap" and i % 2 == 0 and not s.hand.is_empty():
			ProtoSliceRules.swap(s, cfg, rng.randi_range(0, s.hand.size() - 1))
		if _has_buffs(cfg):
			_buff_turn(s, cfg, rng, i)
		else:
			_random_cards(s, cfg, rng, i % 3)
		# PROTO2g: on every third board a DECOY stands in front of an INNER drone (put in hand for the shot).
		if cfg.decoy_absorbs_all and i % 3 == 1:
			_decoy(s, cfg)
		return s
	return ProtoSliceRules.fight_from_seed(cfg, FIRST_SEED + i)


static func _has_buffs(cfg: ProtoSliceConfig) -> bool:
	for k in cfg.deck_counts:
		if cfg.is_buff(String(k)) and int(cfg.deck_counts[k]) > 0:
			return true
	return false


## A fight with buff cards (PROTO2e): on two boards of three a buff (AMP, EXTEND, HARDEN in turn) is played first, then
## 1-2 slices go into its area; the third board has slices only (1-3), so every board shows this turn's slices.
static func _buff_turn(s: ProtoSliceState, cfg: ProtoSliceConfig, rng: RandomNumberGenerator, i: int) -> void:
	var n := 1 + i % 3
	# PROTO2f: MIRROR joins the buffs shown when the fight's deck has it.
	var shown: Array = ["amp", "extend", "harden"]
	if int(cfg.deck_counts.get("mirror", 0)) > 0:
		shown.append("mirror")
	if i % 3 == 2 and int(cfg.deck_counts.get("sweep", 0)) > 0:
		# PROTO2f: the slices-only boards show a SWEEP, set beside a drone's sector.
		_swap_into_hand(s, "sweep")
		if s.hand.has("sweep") and not s.enemies.is_empty() and cfg.cost_of("sweep") <= s.energy:
			var d: Dictionary = s.enemies[rng.randi_range(0, s.enemies.size() - 1)]
			ProtoSliceRules.install(s, cfg, s.hand.find("sweep"), posmod(int(d.sector) + (1 if i % 2 == 0 else -1),
					cfg.sectors))
			n -= 1
	if i % 3 != 2:
		n = 2 + i % 2
		var want: String = shown[(i / 3) % shown.size()]
		# A hand that holds this buff (the same cards, one swapped with the deck or, PROTO2f, the discard).
		_swap_into_hand(s, want)
		if s.hand.has(want):
			var start := rng.randi_range(0, cfg.sectors - 1)
			ProtoSliceRules.install(s, cfg, s.hand.find(want), start)
			n -= 1
			var area := ProtoSliceRules.buff_sockets(cfg, s.buffs.back()) if not s.buffs.is_empty() else []
			for k in n:
				var slices: Array = []
				for h in s.hand.size():
					if not cfg.is_buff(String(s.hand[h])) and cfg.cost_of(String(s.hand[h])) <= s.energy:
						slices.append(h)
				if slices.is_empty() or area.is_empty():
					break
				var sock: int = area[rng.randi_range(0, area.size() - 1)]
				ProtoSliceRules.install(s, cfg, int(slices[rng.randi_range(0, slices.size() - 1)]), sock)
			return
	for k in n:
		var ps := ProtoSliceRules.legal_plays(s, cfg).filter(func(p): return not cfg.is_buff(String(p.kind)))
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoSliceRules.install(s, cfg, int(p.hand_index), int(p.socket))


## PROTO2g: a DECOY installed in front of the first INNER drone not facing a slice (the card is put in hand for the
## shot, free of energy).
static func _decoy(s: ProtoSliceState, cfg: ProtoSliceConfig) -> void:
	for e in s.enemies:
		if int(e.ring) == ProtoSliceState.INNER and String(s.sockets[int(e.sector)].kind) == "":
			s.hand.append("decoy")
			s.energy += cfg.cost_of("decoy")
			ProtoSliceRules.install(s, cfg, s.hand.size() - 1, int(e.sector))
			return


## Puts a card `kind` in the hand (swapped with the deck's first copy) when the hand has none.
static func _swap_into_hand(s: ProtoSliceState, kind: String) -> void:
	if s.hand.has(kind) or s.hand.is_empty():
		return
	for pile in [s.draw_pile, s.discard]:
		if (pile as Array).has(kind):
			pile[(pile as Array).find(kind)] = s.hand[0]
			s.hand[0] = kind
			return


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
	var fxs := ProtoSliceRules.buff_effects(s, cfg)
	var sockets: Array = []
	for i in cfg.sectors:
		var k: Dictionary = s.sockets[i]
		var fx: Dictionary = fxs[i]
		sockets.append({"socket": i, "kind": "EMPTY" if String(k.kind) == "" else String(k.kind).to_upper(), "hp": k.hp,
				"life": int(k.get("life", 0)), "bonus_hp": int(fx.bonus) if String(k.kind) != "" else 0,
				"amp": int(fx.amp) if String(k.kind) != "" else 1, "extend": int(fx.extend) if String(k.kind) != "" else 0})
	var buffs: Array = []
	for b in s.buffs:
		buffs.append({"kind": String(b.kind).to_upper(), "sockets": ProtoSliceRules.buff_sockets(cfg, b)})
	var guns: Array = []
	var expires: Array = []
	var pushed: Array = []
	var mirrors: Array = []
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
			"push":
				pushed.append(int(e.enemy))
			"mirror":
				mirrors.append({"from": int(e.from), "socket": int(e.socket), "kind": String(e.kind).to_upper()})
			"step":
				ghosts.append({"drone": e.enemy, "from_outer_sector": e.from, "to_inner_sector": e.to})
	var drones: Array = []
	for d in s.enemies:
		drones.append({"id": d.id, "letter": ProtoSliceRules.drone_label(int(d.id)), "ring": "INNER" if int(d.ring) ==
				ProtoSliceState.INNER else "OUTER", "sector": d.sector, "hp": d.hp, "kind": ProtoSliceRules.drone_kind(d)})
	return {
		"seed": s.seed, "turn": s.turn, "hp": s.hp,
		"sector_note": "sector 0 is at the top, numbers run clockwise; socket n faces sector n",
		"sockets": sockets, "drones": drones, "hand": s.hand, "energy": s.energy, "buffs": buffs,
		"actions_this_turn": s.undo_stack.size(),
		"swaps_used": s.swaps, "swaps_per_turn": cfg.swaps_per_turn, "consistency": cfg.consistency,
		"guns": guns, "hits": hits, "ghosts": ghosts, "expiring_sockets": expires, "pushed_drones": pushed, "mirrors": mirrors,
		"incoming_next_wave": ProtoSliceRules.incoming(s),
		"next_kill_drones": _sorted_keys(ProtoSliceRules.next_kills(s, cfg)),
		"hp_lost_this_end_turn": int(ev.back().hp_lost),
	}
