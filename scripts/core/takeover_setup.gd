class_name TakeoverSetup
extends RefCounted
## Start of a Takeover fight (ENGINE_ORDER A1): the fight config from the strength row and node type
## (page `fightCfg0` + `fightCfg` + `applyUq` + the street numbers of `startStreetFight`), then the
## fight itself (page `newFight` + `startImps`), bit for bit with the prototype's streams.
## Never reads the player's build beyond the runner's own deck, implants and class (ruling 2026-11-12).

## Implant start_mod fields -> how they change the config (an engine table: the vocabulary's field names).
## The wheel status a "harden" unique cost adds (the cost kind names it; the unique row has no status field).
const HARDEN_STATUS := "HARDEN"
const START_MOD_FIELDS: Array[String] = ["chain_energy", "esc_from", "hand", "energy_turn", "counter", "virus_dmg", "free_per_turn"]
## The opening rule's penalty for a broken start segment (page openGuard's 1000: any broken opening is worse than
## every health loss).
const OPEN_BROKE: int = 1000


## SY12 (page startStreetFight, gap1129): corp integrity on every segment of a tier 3a (row 5) or 3b (row 6) fight. The legacy goldens
## (proto_replay) were recorded at gap1129 0.
static func _gap_hp(q: TakeoverFightRequest, F: BFightConfigData, C: TakeoverContent) -> int:
	if q.node_type != "fight" or C.lv("gap1129") == 0 or TakeoverFightConfig.proto_replay:
		return 0
	return C.lv("t3aHp") if q.row == 5 else (C.lv("t3bHp") if q.row == 6 else 0)


## SY16 (page archHp5): extra integrity of four tier 3 wheels (C5; 0 for every other wheel and at gap1130 0).
static func _arch_hp5(arch: String, C: TakeoverContent) -> int:
	match arch:
		"firewall":
			return C.lv("fwHp")
		"gyro":
			return C.lv("gyHp")
		"bunker":
			return C.lv("bkHp")
		"noise":
			return C.lv("nzHp")
	return 0


## SY16 (page fightCfg0, V59a): the corp-side integrity of rows 4 (t2Hp), the boss (bossHpAdd) and the four tier 3 wheels (rows 5 and up).
## The levers read 0 at gap1130 0 (TakeoverContent.lever), so this is 0 for the v58-3 build (and for the legacy goldens, which pin it).
static func _v59_hp(q: TakeoverFightRequest, C: TakeoverContent) -> int:
	if q.node_type == "boss":
		return C.lv("bossHpAdd")
	if q.node_type != "fight":
		return 0
	if q.row == 4:
		return C.lv("t2Hp")
	return _arch_hp5(q.arch, C) if q.row >= 5 else 0


## The fight config of a request (page `fightCfg(R, node)` and the street numbers after it).
static func fight_config(q: TakeoverFightRequest, C: TakeoverContent) -> TakeoverFightConfig:
	var F: BFightConfigData = C.fight_config
	var c := TakeoverFightConfig.new()
	c.play_reshuffle = not TakeoverFightConfig.proto_replay  # PTB1 CB28: golden replays keep the prototype rule
	c.all_act = not TakeoverFightConfig.proto_replay  # PRP2 CB22: golden replays keep "only pointed wedges act, once"
	c.pointed_acts = 1 if TakeoverFightConfig.proto_replay else BPointerConfigData.shipped().pointed_acts
	var boss: bool = q.node_type == "boss"
	var elite: bool = q.node_type == "elite"
	var t: BStrengthRowData = C.rows.get("elite" if elite else ("boss" if boss else str(q.row)), C.rows.get("6"))
	var tf: BStrengthRowData = C.rows.get(str(q.row), null)
	var wheel: BWheelData = C.wheels[q.arch]
	var early: bool = q.node_type == "fight" and q.row <= 2
	var class_old: bool = C.lv("classOld") > 0
	var has_cls := func(k: String) -> bool: return q.classes.has(k)
	c.arch = q.arch
	c.elite = elite
	c.boss = boss
	c.energy = F.energy
	c.hand = F.hand + (1 if class_old and has_cls.call("FIXER") else 0)
	c.counter = maxi(0, t.counter + F.counter_delta - F.counter_cut + (C.lv("t2Ctr") if q.node_type == "fight" and q.row == 4 else 0))
	c.hp_bonus = maxi(-2, t.hp + F.hp_delta + (C.lv("cntHp") if not wheel.cnt.is_empty() else 0) + wheel.hp + (F.early_hp if early else 0) + _gap_hp(q, F, C) + _v59_hp(q, C))
	c.flip_hp = F.flip_hp + (tf.flip if tf != null else 0)
	# v42 opening rule data (sequence_check start_bonus, page OPEN_START): extra start-segment integrity per wheel:row
	c.start_hp = F.start_hp + int(C.rules.open_start.get("%s:%s" % [q.arch, "boss" if boss else ("elite" if elite else str(q.row))], 0))
	c.chain_energy = F.chain_energy
	if elite and C.lv("eliteSoftTurns") > 0:
		c.soft = {"turns": C.lv("eliteSoftTurns"), "hp": C.lv("eliteSoftHp"), "arm": C.lv("eliteSoftArm")}
	c.shield_aoe = C.lv("shieldAoe")
	c.pro = {"broodMax": C.lever("broodMax"), "broodFrom": C.lever("broodFrom"), "turret": C.lever("proTurret"), "node": C.lever("proNode"),
		"reach": C.lever("nodeReach"), "ice": C.lever("proIce"), "virus": C.lever("proVirus"), "relay": C.lever("proRelay"),
		"spawn": C.lever("proSpawn"), "broodHp": C.lever("broodHp"), "broodEvery": C.lever("broodEvery"),
		"spawnDmg": C.lever("proSpawnDmg"), "cache": C.lever("proCache"), "fw": C.lever("proFw")}
	c.esc_from = (C.lv("bossEscFrom") if boss else C.lv("escFrom")) - (F.early_lock if early else 0)
	c.esc_arm = C.lv("escArm")
	c.esc_hp = C.lv("escHp")
	c.esc_arm_max = C.lv("escArmMax")
	c.esc_hp_max = C.lv("escHpMax")
	c.p4 = t.p4
	var gunner: bool = class_old and has_cls.call("GUNNER")
	var sapper: bool = class_old and has_cls.call("SAPPER")
	var hacker: bool = class_old and has_cls.call("HACKER")
	var fixer: bool = class_old and has_cls.call("FIXER")
	c.turret_dmg = (3 if gunner else 2) + C.lv("gunTurretAdd")
	c.node_dmg = (2 if gunner else 1) + C.lv("gunNodeAdd")
	c.virus_dmg = 3 if sapper else 2
	c.ctrl_draw = 1 if hacker else 0
	c.sap_first_hp = C.lv("sapFirstHp") if sapper else 0
	c.hack_spoof = C.lv("hackSpoof") if hacker else 0
	c.gun_first = C.lv("gunFirst") if gunner else 0
	c.fix_start = C.lv("fixStart") if fixer else 0
	c.syn_delay = C.lv("synDelay") if has_cls.call("SAPPER") else 0
	c.syn_mark_cost = C.lv("synMarkCost") if has_cls.call("HACKER") else 0
	c.syn_chain = C.lv("synChain") if has_cls.call("GUNNER") else 0
	c.syn_block_hp = C.lv("synBlockHp") if has_cls.call("FIXER") else 0
	c.free_per_turn = F.free_per_turn
	c.guard_refund = C.lv("guardRefund")
	c.esc_flip = F.esc_flip
	if wheel.retake != "" and (C.lv("retakeFirst") > 0 or not q.first):
		c.retake = {"type": wheel.retake, "hp": F.retake_hp}
	c.purge = F.purge
	c.sp = {"longNudge": C.lever("spLongNudge"), "overMax": C.lever("spOverMax"), "overHp": C.lever("spOverHp"), "primed": C.lever("spPrimedDraw")}
	c.imps = q.imps.duplicate()
	# Talent config changes (start_mod ops of every crew member's talents, page fightCfg0 chainTalent).
	for tal in q.crew_talents:
		for tk in tal:
			var td: BTalentData = C.talents.get(tk, null)
			if td != null:
				for op in td.ops.get("base", []):
					if String(op["op"]) == "start_mod":
						_start_mod(c, op, C)
	# Implant config changes (start_mod ops). The page applies them in fightCfg0 / fightCfg; every one is a
	# plain add or set on its own field, so their order among themselves does not matter, but they come
	# before the escalation adjustments below (FAILSAFE's esc_from is in fightCfg0).
	for k in q.imps:
		var imp: BImplantData = C.implants.get(k, null)
		if imp == null:
			continue
		for op in imp.ops.get("base", []):
			if String(op["op"]) == "start_mod":
				_start_mod(c, op, C)
	# fightCfg proper
	var t0: BStrengthRowData = C.rows.get("boss" if boss else str(q.row), null)
	if t0 != null and t0.esc > 0 and c.esc_from > 0:
		c.esc_from = maxi(C.lv("escMinFrom"), c.esc_from - t0.esc)
	c.esc_dmg = C.lv("escDmg")
	c.esc_dmg_every = C.lv("escDmgEvery")
	c.esc_dmg_max = C.lv("escDmgMax")
	c.esc_cap_turns = F.esc_cap_turns
	var edf: int = C.lv("bossEscDmgFrom") if boss else C.lv("escDmgFrom")
	c.esc_dmg_from = (edf if edf > 0 else c.esc_from + C.lv("escDmgOff")) if c.esc_from > 0 else 0
	c.hp_per_loss = F.hp_per_loss
	c.hp_wipe = F.hp_wipe
	c.card_heal = F.card_heal
	c.guard_hits = C.lv("guardHits")
	c.bulwark = C.lv("bulwark")
	c.cm_dmg = C.lv("cmDmg")
	c.cnt = wheel.cnt.duplicate()
	var T: BStrengthRowData = C.rows.get("boss" if boss else str(q.row), null)
	c.seq_plus = T.plan if T != null else 0
	c.seq_hp = T.shield if T != null else 0
	var tpro: int = T.pro if T != null else 0
	var t2pro: int = C.lv("t2Pro") if q.node_type == "fight" and q.row == 4 else 0  # SY16 (V59a C6): tier 2 protocol damage, not in pro_plus
	c.pro["turret"] = int(c.pro["turret"]) + tpro + t2pro
	c.pro["node"] = int(c.pro["node"]) + tpro + t2pro
	c.pro_plus = tpro
	if q.node_type == "fight" and q.row == 4 and (C.lv("t2Pro") != 0 or C.lv("t2Ctr") != 0):  # SY17 (V59b): turn 1 does not play them
		c.t2_open_ctr = C.lv("t2Ctr")
		c.t2_open_pro = C.lv("t2Pro")
	c.hit_runner = T.hit if T != null else 0
	c.wall_n = T.wall if T != null else 0
	c.seal_n = T.seal if T != null else 0
	c.crush_dmg = T.crush if T != null and T.crush != 0 else C.lv("crushDmg")
	c.wave_b = T.wave_b if T != null and T.wave_b != 0 else C.lv("waveBase")
	c.wave_s = T.wave_s if T != null and T.wave_s != 0 else C.lv("waveStep")
	c.wave_l = T.wave_l if T != null and T.wave_l != 0 else C.lv("waveLen")
	c.rare_on = T != null and T.crush != 0
	if wheel.crush_type != "":
		c.rare = wheel.crush_type
	elif elite:
		c.rare = "crush" if q.arch.length() % 2 == 1 else "wave"
	var ws: PackedStringArray = wheel.wst.duplicate()
	if q.arch != "boss" and T != null:
		for w in T.buff:
			if not ws.has(w):
				ws.append(w)
	c.wst_scale = ws
	c.seq_on = boss or (tf != null and tf.seq != 0) or wheel.sig_plan
	c.sig = c.seq_on and (boss or elite or q.node_type == "rack")
	c.wst = ws.duplicate()
	c.reboot_type = wheel.reboot_type
	for k in q.imp_up:
		if q.imps.has(k):
			c.imp_up.append(k)
	_apply_unique_costs(c, q.deck, C)
	c.pv = q.pv if boss else ""
	if c.pv.contains("c") or c.pv.contains("f"):
		c.layout_ov = _variant_layout(c.pv, C)
	# SY26 (page fightCfg, ENGINE_ORDER W): a boss node with a boss1 spec is the AUTOCLAVE; bossProto 0 runs none of it
	if boss and not q.b1.is_empty() and (C.lv("bossProto") > 0 or C.lv("boss1Camp") > 0):
		c.b1 = TakeoverBoss1.spec_of(q.b1.get("held"), C)
	c.b1_stub = C.lv("boss1Stub") > 0
	_attach_plan(c, q, C)
	# startStreetFight: the street's numbers
	c.rhp0 = q.rhp0
	c.rhp_max = q.rhp_max
	c.hp_per_loss = q.hp_per_loss
	c.hp_bonus += q.hp_bonus_add
	c.esc_from += q.esc_from_add
	c.open_set = q.open_set
	c.open_guard = q.open_guard
	c.open_max = q.open_max
	c.open_tries = q.open_tries
	c.open_hp_cap = q.open_hp_cap
	c.ghost = q.ghost
	c.cell_open = q.cell_open.duplicate()
	c.tal_open = q.tal_open.duplicate()
	if not q.assists.is_empty():  # SY30 (G3, page cfg.as)
		c.assists = q.assists.duplicate(true)
	if not q.g1.is_empty():  # SY28 (G1b, page g1NetApply): the talent numbers, and TRIGGER / PATCH / RIG on the config
		c.g1 = q.g1.duplicate(true)
		c.fix_start += int(q.g1_adds.get("fix_start", 0))
		c.guard_hits += int(q.g1_adds.get("guard_hits", 0))
		var rig: int = int(q.g1_adds.get("plating", 0))
		if rig > 0:
			c.start_rs[TakeoverG1.ST_PLATING] = int(c.start_rs.get(TakeoverG1.ST_PLATING, 0)) + rig
	c.junk_glitch = q.junk_glitch if q.junk_glitch >= 0 else C.lv("junkGlitch")
	c.tag_hooks = C.lv("tagHooks")
	c.charge_state = C.lv("chargeState")
	c.tag_reads2 = C.lv("tagReads2")
	return c


## Page `planKeyOf(node)`: "wheel:row" for rows 1-6, "wheel:e<row>" for an elite on that strength row, "boss:boss".
static func plan_key_of(q: TakeoverFightRequest) -> String:
	if q.node_type == "boss":
		return "%s:boss" % q.arch
	return "%s:%s%d" % [q.arch, "e" if q.node_type == "elite" else "", q.row]


## The fight plan of a config, or null (planRule 0 or no plan: the v44 seeded fight).
static func plan_of(cfg: TakeoverFightConfig, C: TakeoverContent) -> BFightPlanData:
	if cfg != null and cfg.plan_key == TakeoverBoss1.PLAN_KEY:
		return C.boss1_plan  # SY26: page planOf reads B1PLAN for an AUTOCLAVE config
	return C.fight_plans.get(cfg.plan_key, null) if cfg != null and cfg.plan_key != "" else null


## v45 fight plans (page fightCfg, ENGINE_ORDER H.1; lever planRule): with planRule 1, no layout override and no boss
## variant, the fight takes the plan of its key: the start segment is the plan's (the v42 start table is not read) and
## the escalation starts at the plan's enrage turn (lever enrageTurn above 0 overrides every plan), plus the implants'
## own esc_from additions (page: FAILSAFE +1); escDmgFrom follows it. Unique "esc" costs before it are overridden, as
## on the page.
static func _attach_plan(c: TakeoverFightConfig, q: TakeoverFightRequest, C: TakeoverContent) -> void:
	if C.lv("planRule") == 0 or c.layout_ov != "" or c.pv != "":
		return
	var key: String = TakeoverBoss1.PLAN_KEY if not c.b1.is_empty() else plan_key_of(q)
	var p: BFightPlanData = C.boss1_plan if not c.b1.is_empty() else C.fight_plans.get(key, null)
	if p == null:
		return
	c.plan_key = key
	c.start_hp = p.start
	var et: int = C.lv("enrageTurn") if C.lv("enrageTurn") > 0 else p.enrage_turn
	c.esc_from = et + _imp_esc_add(c.imps, C) if et > 0 else 0
	var edf: int = C.lv("bossEscDmgFrom") if c.boss else C.lv("escDmgFrom")
	c.esc_dmg_from = (edf if edf > 0 else c.esc_from + C.lv("escDmgOff")) if c.esc_from > 0 else 0


## The escalation turns the implants add (their start_mod esc_from rows in add mode).
static func _imp_esc_add(imps: PackedStringArray, C: TakeoverContent) -> int:
	var n: int = 0
	for k in imps:
		var imp: BImplantData = C.implants.get(k, null)
		if imp == null:
			continue
		for op in imp.ops.get("base", []):
			if String(op["op"]) == "start_mod" and String(op["field"]) == "esc_from" and String(op.get("mode", "add")) == "add":
				n += TakeoverAmt.static_int(op["n"], C)
	return n


## A new fight (page `newFight(cfg, seed, deck)` + `startImps`). `deck` is copied.
static func new_fight(cfg: TakeoverFightConfig, seed: int, deck: Array[TakeoverCardState], C: TakeoverContent) -> TakeoverState:
	var s := TakeoverState.new()
	s.cfg = cfg
	s.rng = ProtoRng.from_state(ProtoRng.fight_seed(seed))
	s.en = cfg.energy + cfg.fix_start
	for k in cfg.start_rs.keys():
		s.rs[k] = cfg.start_rs[k]
	s.rhp = cfg.rhp0
	s.rhp_max = cfg.rhp_max
	var types: Array = []
	var layout: String = cfg.layout_ov if cfg.layout_ov != "" else (C.wheels[cfg.arch] as BWheelData).layout
	for part in layout.split(","):
		var kv: PackedStringArray = part.split(":")
		for i in int(kv[1]):
			types.append(kv[0])
	while types.size() < TakeoverState.N - 1:
		types.append("NODE")
	types.resize(TakeoverState.N - 1)
	s.rng.shuffle(types)
	# v45: with a plan the wheel is the plan's; the shuffle above still runs, so the deck order is the v44 one
	var plan: BFightPlanData = plan_of(cfg, C)
	if plan != null:
		types = Array(plan.types)
	s.brood_sp = types.count("SPAWNER")
	s.segs.append(TakeoverSegmentState.make(TakeoverSegmentState.OWNER_US, "NODE", cfg.start_hp))
	var soft_hp: int = int(cfg.soft.get("hp", 0))
	var key_type: String = String(cfg.cnt.get("type", ""))
	for ti in types.size():
		var t: String = String(types[ti])
		var hp: int = 0
		if plan != null:
			hp = plan.hp[ti] + (cfg.hp_bonus - plan.hp_bonus0) - soft_hp
		else:
			hp = (C.protocols[t] as BProtocolData).hp + cfg.hp_bonus - soft_hp
			if key_type != "" and key_type == t:
				hp += C.lv("cntKeyHp") + int(cfg.cnt.get("x", 0))
		s.segs.append(TakeoverSegmentState.make(TakeoverSegmentState.OWNER_CORP, t, hp))
	for k in cfg.imps:
		var imp: BImplantData = C.implants.get(k, null)
		if imp != null:
			for op in imp.ops.get("base", []):
				if String(op["op"]) == "rule_mod" and String(op["rule"]) == "start_owned_opposite":
					var g: TakeoverSegmentState = s.segs[TakeoverState.N / 2]
					g.owner = TakeoverSegmentState.OWNER_US
					g.hp = cfg.flip_hp
	# PCW1 GHOST PROTOCOL: `cfg.ghost` corp wedges start ours (from the one opposite the start, clockwise; at flip hp)
	var gl: int = cfg.ghost
	for k in TakeoverState.N - 1:
		if gl <= 0:
			break
		var gs: TakeoverSegmentState = s.segs[(TakeoverState.N / 2 + k - 1) % (TakeoverState.N - 1) + 1]
		if gs.owner == TakeoverSegmentState.OWNER_CORP:
			gs.owner = TakeoverSegmentState.OWNER_US
			gs.hp = cfg.flip_hp
			gl -= 1
	s.iseed = seed
	s.flags["zd"] = true  # page newFight zd: true (ZERO DAY: the first card while it holds)
	s.esc_order = plan.esc_order.duplicate() if plan != null else esc_order_of(seed, types)
	intent_to(s, 8, C)
	for k in cfg.wst:
		var st: BStatusData = C.statuses[k]
		if st.init_lever != "":
			s.cs[k] = C.lv(st.init_lever)
		elif st.init_text:
			s.cs[k] = ""
		else:
			s.cs[k] = 0
	_start_statuses(s, C, "set")
	if TakeoverRules.cnt_key(s, "drain"):
		s.en = mini(s.en, C.lv("cntDrainCap"))
	var pile: Array = []
	for c in deck:
		pile.append(c.copy())
	s.rng.shuffle(pile)
	# stable: innate cards go LAST (drawn first)
	var plain: Array[TakeoverCardState] = []
	var inn: Array[TakeoverCardState] = []
	for c in pile:
		if C.card(c.k).inn:
			inn.append(c)
		else:
			plain.append(c)
	plain.append_array(inn)
	s.deck.draw = plain
	if not cfg.g1.is_empty():
		TakeoverG1.init(s)  # SY28 (G1b, page g1Init): the talent state, SECOND HOLSTER
	TakeoverRules.draw(s, 0, C)
	for _q in int(cfg.g1.get("relay", 0)):
		TakeoverRules.draw1(s, C)  # SY28 RELAY
	_start_imps(s, C)
	open_guard(s, C)
	if not cfg.b1.is_empty():
		TakeoverBoss1.start(s, C)  # SY26: page b1New, the last step of newFight
	return s


## v42 opening rule (page `openGuard(s, cfg)`, designer 2026-11-15): the first END TURN with nothing played must not
## break the start segment and may cost at most cfg.open_max run health. A fight's spins are one fixed sequence (a pure
## function of the seed); when its opening breaks the rule the sequence starts k steps further along (the smallest k
## below open_tries that passes; its order is untouched); when none passes, the start segment gains 1..open_hp_cap
## integrity (the smallest that lets some k pass). Returns the shift used, -1 when nothing passes (the least bad shift
## is kept, no integrity added). Off (0) unless the street set the levers, and off for a fight with a v45 plan.
static func open_guard(s: TakeoverState, C: TakeoverContent) -> int:
	var cfg: TakeoverFightConfig = s.cfg
	if cfg.open_guard == 0 or not cfg.open_set or cfg.plan_key != "":
		return 0
	var tries: int = maxi(1, cfg.open_tries)
	var best: int = -1
	var bl: int = 1 << 30
	for k in tries:
		var loss: int = opening_loss(s, k, C)
		if loss <= cfg.open_max:
			s.open_shift = k
			return k
		if loss < bl:
			bl = loss
			best = k
	var base: int = s.segs[0].hp
	for add in range(1, cfg.open_hp_cap + 1):
		s.segs[0].hp = base + add
		for k in tries:
			if opening_loss(s, k, C) <= cfg.open_max:
				s.open_shift = k
				s.open_hp = add
				return k
	s.segs[0].hp = base
	_set_spin_off(s, maxi(0, best), C)
	s.open_shift = -1
	return -1


## The opening's cost with the sequence started `k` steps along (sets s.spin_off and regenerates the first spins):
## run health the first END TURN takes with nothing played, plus OPEN_BROKE when it breaks the start segment (thrown
## out, or segment 0 no longer ours). Plays the END TURN on a copy.
static func opening_loss(s: TakeoverState, k: int, C: TakeoverContent) -> int:
	_set_spin_off(s, k, C)
	var t: TakeoverState = s.copy()
	var h0: int = t.rhp
	var ev: TakeoverEvent = TakeoverResolver.end_turn(t, C)
	TakeoverResolver.keep_intents(s, t)  # the page's copy shares the intent arrays
	return h0 - t.rhp + (OPEN_BROKE if ev.thrown or not t.segs[0].is_ours() else 0)


static func _set_spin_off(s: TakeoverState, k: int, C: TakeoverContent) -> void:
	s.spin_off = k
	s.intent.clear()
	s.intent2.clear()
	intent_to(s, 8, C)


## Page `intentTo(s, n)`: the spins of turns up to n (pure function of the seed and the turn index; with a v45 plan the
## spins of its first timeline, the boss's phase 1 included).
static func intent_to(s: TakeoverState, n: int, C: TakeoverContent) -> void:
	var R: BTakeoverRulesData = C.rules
	var plan: BFightPlanData = plan_of(s.cfg, C)
	if plan != null:
		var tl: Dictionary = plan.timeline(0)
		while s.intent.size() < n:
			var rec: Array = BFightPlanData.record(tl, s.intent.size() + 1)
			s.intent.append(int(rec[BFightPlanData.T_SPIN]))
			s.intent2.append(int(rec[BFightPlanData.T_SPIN2]))
		return
	while s.intent.size() < n:
		var r := ProtoRng.from_state(ProtoRng.fight_spin_seed(s.iseed, s.intent.size() + s.spin_off))
		var a: int = int(r.pick(Array(R.corp_spins)))
		s.intent.append(a)
		s.intent2.append(-signi(a) * (R.spin_back_min + r.next_below(R.spin_back_max - R.spin_back_min + 1)))


## Page `escOrderOf(seed, types)`: the corp types (CORE excluded) sorted by name, one shuffle on the
## escalation-order stream.
static func esc_order_of(seed: int, types: Array) -> PackedStringArray:
	var u: Array = []
	for t in types:
		if t != "CORE" and not u.has(t):
			u.append(t)
	IdSort.sort_ids(u)
	ProtoRng.from_state(ProtoRng.fight_escalation_order_seed(seed)).shuffle(u)
	return PackedStringArray(u)


static func _start_mod(c: TakeoverFightConfig, op: Dictionary, C: TakeoverContent) -> void:
	var f: String = String(op["field"])
	var n: int = TakeoverAmt.static_int(op["n"], C)
	var set_mode: bool = String(op.get("mode", "add")) == "set"
	match f:
		"chain_energy": c.chain_energy = n if set_mode else c.chain_energy + n
		"esc_from": c.esc_from = n if set_mode else c.esc_from + n
		"hand": c.hand = n if set_mode else c.hand + n
		"energy_turn": c.energy = n if set_mode else c.energy + n
		"counter": c.counter = n if set_mode else c.counter + n
		"virus_dmg": c.virus_dmg = n if set_mode else c.virus_dmg + n
		"free_per_turn": c.free_per_turn = n if set_mode else c.free_per_turn + n
		"energy_turn1": pass  # applied to the fight's first energy in _start_imps
		_: assert(false, "start_mod field %s has no rule" % f)


## Runner start statuses of the implants: `mode` "set" at newFight, "add" at startImps (page order).
static func _start_statuses(s: TakeoverState, C: TakeoverContent, mode: String) -> void:
	for k in s.cfg.imps:
		var imp: BImplantData = C.implants.get(k, null)
		if imp == null:
			continue
		for op in imp.ops.get("base", []):
			if String(op["op"]) != "start_status" or String(op.get("mode", "add")) != mode:
				continue
			var st: String = String(op["st"])
			var n: int = TakeoverAmt.static_int(op["n"], C)
			s.rs[st] = n if mode == "set" else int(s.rs.get(st, 0)) + n


## Page `startImps`: additive start statuses, first-turn energy, fight-start triggers, upgraded implants.
static func _start_imps(s: TakeoverState, C: TakeoverContent) -> void:
	_start_statuses(s, C, "add")
	for k in s.cfg.imps:
		var imp: BImplantData = C.implants.get(k, null)
		if imp == null:
			continue
		for op in imp.ops.get("base", []):
			if String(op["op"]) == "start_mod" and String(op["field"]) == "energy_turn1":
				s.en += TakeoverAmt.static_int(op["n"], C)
			elif String(op["op"]) == "trigger" and String(op["on"]) == "fight.start":
				TakeoverEffects.run(s, op["then"], TakeoverOpContext.make(s, C))
	# Upgraded implants: the data is in BBuildData.implant_up_ops (one rider per build); no golden uses them yet, the
	# handlers for their rows (charge, virus, start_mod opening_draw) come with the slice that needs them.
	assert(s.cfg.imp_up.is_empty(), "upgraded implants (IUPB): their rows have no handlers yet")
	_open_tags(s, C, s.cfg.cell_open)
	_open_tags(s, C, s.cfg.tal_open)  # SY21 (C2): the talents' opening bonuses after the cell doctrines (page startImps)


## SY20 (page `startImps`, `cfg.cellOpen`; SY21 `cfg.talOpen`): each opening tag (cell doctrine or talent) runs the one-rule bonus of that build's implant rider
## (BLOCK PLATING 1, POWER SHROUD 1, DELAY a TIME BOMB on the strongest corp wedge), after the implants; nothing is drawn.
static func _open_tags(s: TakeoverState, C: TakeoverContent, tags: PackedStringArray) -> void:
	for tag in tags:
		var b: BBuildData = C.builds.get(tag, null)
		if b == null:
			continue
		for op in b.implant_up_ops.get("base", []):
			var kind: String = String(op["op"])
			if kind == "start_status" and String(op.get("sel", "runner")) == "runner":
				var st: String = String(op["st"])
				s.rs[st] = int(s.rs.get(st, 0)) + TakeoverAmt.static_int(op["n"], C)
			elif kind == "start_status":  # SY21 (C2): EXPOSED / WEAKENED on every corp segment (page giveSt)
				var as_status: Dictionary = op.duplicate()
				as_status["op"] = "status"
				TakeoverEffects.run(s, [as_status], TakeoverOpContext.make(s, C))
			elif kind == "start_mod" and String(op["field"]) == "energy_turn1":
				s.en += TakeoverAmt.static_int(op["n"], C)
			elif kind == "start_mod" and String(op["field"]) == "opening_draw":  # SY21 (C2): one extra card in the opening hand
				for i in TakeoverAmt.static_int(op["n"], C):
					s.drawing = true
					TakeoverRules.draw1(s, C)
					s.drawing = false
			elif kind == "trigger" and String(op["on"]) == "fight.start":
				TakeoverEffects.run(s, op["then"], TakeoverOpContext.make(s, C))


## Page `applyUq(c, deck)`: the costs of the uniques in the runner's deck, in deck order.
static func _apply_unique_costs(c: TakeoverFightConfig, deck: Array[TakeoverCardState], C: TakeoverContent) -> void:
	var F: BFightConfigData = C.fight_config
	for card in deck:
		var u: BUniqueData = C.uniques.get(card.k, null)
		if u == null or u.cost_kind == "":
			continue
		match u.cost_kind:
			"counter": c.counter += u.cost_n
			"corphp": c.hp_bonus += u.cost_n
			"esc":
				if c.esc_from > 0:
					c.esc_from = maxi(C.lv("escMinFrom"), c.esc_from - u.cost_n)
					if c.esc_dmg_from > 0:
						c.esc_dmg_from = maxi(1, c.esc_dmg_from - u.cost_n)
			"harden":
				if not c.wst.has(HARDEN_STATUS):
					c.wst.append(HARDEN_STATUS)
			"playhp": c.play_hp[card.k] = u.cost_n
			"start": c.start_rs[u.cost_status] = u.cost_n
			"implant":
				if not c.imps.is_empty():
					c.imps.remove_at(0)
			_: pass  # junk / maxhp act on the deck and the street, not on the fight
	if F == null:
		return


## Boss variants c / f: FIREWALLs added by taking TURRETs and NODEs in turn (page fightCfg).
static func _variant_layout(pv: String, C: TakeoverContent) -> String:
	var fw_n: int = maxi(C.lv("purgeCFw") if pv.contains("c") else 0, C.lv("dampFw") if pv.contains("f") else 0)
	var m: Dictionary = {}
	var order: Array = []
	for p in (C.wheels["boss"] as BWheelData).layout.split(","):
		var kv: PackedStringArray = p.split(":")
		if not m.has(kv[0]):
			order.append(kv[0])
		m[kv[0]] = int(kv[1])
	if not m.has("FIREWALL"):
		m["FIREWALL"] = 0
		order.append("FIREWALL")
	var need: int = maxi(0, fw_n - int(m["FIREWALL"]))
	var q: int = 0
	var ord: Array[String] = ["TURRET", "NODE"]
	while need > 0 and (int(m.get("TURRET", 0)) > 1 or int(m.get("NODE", 0)) > 1):
		var k: String = ord[q % 2]
		q += 1
		if int(m.get(k, 0)) > 1:
			m[k] = int(m[k]) - 1
			m["FIREWALL"] = int(m["FIREWALL"]) + 1
			need -= 1
	var parts: PackedStringArray = PackedStringArray()
	for k in order:
		parts.append("%s:%d" % [k, int(m[k])])
	return ",".join(parts)
