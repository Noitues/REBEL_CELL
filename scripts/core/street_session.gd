class_name StreetSession
extends RefCounted
## A Campaign B street (ENGINE_ORDER D, E5, E6): the runner walks the street node by node (`go:NODE`), fights at
## fight / elite / rack / boss nodes (TakeoverSession; the fight config comes from the node tier and type only, never
## the build), takes rewards (`card:` / `imp:` / `uniq:` / `reroll` / `continue`), shops at a MAINFRAME (`buy:`,
## `buyimp:`, `upgrade:`, `remove:`, `impup:`, `transform:`, `patch`, `leave`), uses a TERMINAL (`heal`, `implant`,
## `upgrade2`), carries run health over the whole street, banks at a SERVER RACK, and on a lost fight uses the safety
## net once or loses the operative for good with the unbanked loot. Every move returns {ok: true} or
## {ok: false, why: <code>, ...details} (PORT_SPEC 13.2: a refused intent always says why).
## The claim, the city and the raid that may follow belong to slice S7 / S6: the street ends with `over` set.

## Refusal codes (the screen words them).
## SY11 (V56 raised bossHpBase 3 -> 10): the legacy goldens (golden_port, TakeoverFightConfig.proto_replay, tests only) were recorded at
## the old value (export README: replay env `bossHpBase:3`), so under proto_replay the HQ boss keeps it. The live game reads the lever.
const PROTO_REPLAY_BOSS_HP_BASE := 3
const WHY_UNKNOWN := "unknown_move"
const WHY_SCREEN := "wrong_screen"
const WHY_NODE := "not_next_node"
const WHY_FIGHT_ON := "fight_not_over"
## FWB36: the guided first fight's SKIP button.
const MOVE_SKIP := "skip"
const WHY_PLAY := "play_refused"
const WHY_TAKEN := "already_taken"
const WHY_NOT_OFFERED := "not_offered"
const WHY_CREDITS := "not_enough_credits"
const WHY_NO_CARD := "no_such_card"
const WHY_MAX_UP := "upgraded_already"
const WHY_DECK_MIN := "deck_minimum"
const WHY_CARRIED := "implant_carried"
const WHY_NOT_CARRIED := "implant_not_carried"
const WHY_IMP_UP := "implant_upgraded_already"
const WHY_UNIQUE := "unique_card"
const WHY_NO_TRANSFORM := "no_transform_target"
const WHY_FULL := "health_full"
const WHY_POWER_PICK := "power_pick_no_reroll"
const WHY_NO_IMPLANT := "no_implant"
const WHY_EVENT := "event_option_refused"  # SY32: an ev: option cannot be taken now (extra: reason)
const WHY_STASH_OFFERS := "stash_offers_something"  # SLV1: the stash's LEAVE is legal only when it offers nothing
## Street end kinds.
const OVER_CLEARED := "cleared"
const OVER_DEAD := "dead"
## Page fight-config hacks of the HQ street (campaign.json hacks; their effects become data in slice S7).
## The HQ hack effects (BCampaignRulesData.hack_effects: the lever each feeds -> the hack id; no hack id in code).
const HACK_POWER := "hackPower"
## What a shop sells for the old fight only: no four-wedge fight knows an upgraded sticker or implant, nor the deck these change.
const OLD_DECK_WARES: Array[String] = ["upgrade", "transform", "impup"]
const HACK_VOLT := "hackRunHp"
const HACK_ARMOR := "hackBossHp"
const HACK_KILL := "hackEsc"
const HACK_PLANS := "noElite"
static var _hack_ids: Dictionary = {}


## The id of the hack that grants `effect` (one of the HACK_* effects), "" when none does.
static func hack_of(effect: String) -> String:
	if _hack_ids.is_empty():
		_hack_ids = (load(BCampaignSession.RULES_PATH) as BCampaignRulesData).hack_effects
	return String(_hack_ids.get(effect, ""))
## Unique cost kind that lowers the run's max health.
const UQ_COST_MAXHP := "maxhp"
## Page deck floor of a removal (the MAINFRAME refuses below it).
const DECK_MIN := 6
## SY28 (G1b) street minors read after a fight: TILL (+1 credit per fight won), PACK RAT (a second payload reward).
const TILL := "W_TILL"
const PACK_RAT := "PACK"
## The node type a rack fight is configured as.
const RACK_FIGHT_TYPE := "elite"
## Cards offered after a won fight, and implants offered after an elite or rack fight (page: pick 1 of each).
const OFFER_CARDS := 3
const IMP_CHOICES := 2

var c: BCampaignState = null
var K: TakeoverContent = null
## The raid content (the inventory size a lost operative's weapon locker is cut to); null = RaidContent.shared().
var RK: RaidContent = null
var fs: TakeoverSession = null
## FWB9 (B4): the switch (FwSeamConfigData.netrun_fight, copied from the campaign session) and the four-wedge fight on screen
## (null = none, or the fight is Takeover's). The one seam: start_fight / _fight_move / finish_fight.
var netrun_fight: String = FwSeamConfigData.FIGHT_TAKEOVER
var fw: FwStreetAdapter = null
var fw_seam: FwSeamConfigData = null
var fw_content: FwContent = null
## FWB38: this street's number in its campaign, 0-based: the count of streets the campaign started before it (set by BCampaignSession.start_street).
var street_ord: int = 0
## What each corp wedge of this street's elites and racks has more (below 0: less).
var elite_hp: int = 0
## FWB36: the guided first fight is on screen (`fw` is it): it pays nothing, leaves the run alone, and SKIP or a finished fight goes on to the first room.
var guided: bool = false
## SY31 (G4): the cell doctrine rules, for the boss that pays a doctrine pick instead of an implant (null = the layer is off).
var cell: BCellDoctrine = null
## "" while the street runs; cleared / dead once it is over (S7 claims the site / goes back to the city).
var over: String = ""


static func make(p_c: BCampaignState, p_K: TakeoverContent) -> StreetSession:
	var ss := StreetSession.new()
	ss.c = p_c
	ss.K = p_K
	return ss


## Generation options of a district visit (page newRun): the HQ street is hqDepth deep with the boss, a reclaim
## reclaimDepth, else streetDepth; Heat at the first raid mark adds heatElitePlus to the elite chance; PLANS: no elites.
static func gen_options(snap: Dictionary, K: TakeoverContent) -> Dictionary:
	var dd: Dictionary = snap["district"]
	var boss: bool = bool(dd["boss"])
	var depth: int = K.lv("hqDepth") if boss else (K.lv("reclaimDepth") if bool(dd["reclaim"]) else K.lv("streetDepth"))
	var heat: int = int(snap["heat"])
	var ep: int = K.lv("elitePct") + (K.lv("heatElitePlus") if heat >= K.lv("heatRaid1") else 0)
	var hacks: Array = snap["hacks"]
	return StreetGenerator.options(depth, boss, PackedStringArray(), boss and hacks.has(hack_of(HACK_PLANS)), ep)


## Page `startStreet` / `newRun` for district `d` (a StreetState holding the district fields) and operative `op_id`:
## the street is generated from the run seed, run health = runMaxHp (+ hackRunHp on the HQ street with VOLT).
func start(d: StreetState, op_id: int, opt: Dictionary) -> StreetState:
	var seed: int = StreetGenerator.run_seed(c.seed, d.d_seed, d.street_no, K)
	var s: StreetState = StreetGenerator.generate(seed, d.d_st, opt, K)
	_copy_district(d, s)
	var o: BOperativeState = c.op(op_id)
	s.op = op_id
	s.deck0 = BOperativeState.clone_deck(o.deck)
	var hb: int = K.lv("hackRunHp") if s.boss and c.hacks.has(hack_of(HACK_VOLT)) else 0
	s.max_hp = run_max_hp(o) + hb
	s.integrity_full = integrity_full(o, hb) if seam().health_counts else 0
	s.hp = s.max_hp
	c.street = s
	c.screen = BCampaignState.SCREEN_NETRUN
	over = ""
	return s


static func _copy_district(d: StreetState, s: StreetState) -> void:
	s.d_st = d.d_st
	s.d_seed = d.d_seed
	s.street_no = d.street_no
	s.boss = d.boss
	s.reclaim = d.reclaim
	s.patrol = d.patrol
	s.site_id = d.site_id
	s.name = d.name
	s.d_fights = d.d_fights.duplicate(true)


## The seam between the street and its fights: that of this session, else the shipped one.
func seam() -> FwSeamConfigData:
	return fw_seam if fw_seam != null else FwSeamConfigData.shipped()


## The full integrity of `o` in a fight, `hack` more health from a hack: their class, levels and uniques each count by themselves.
func integrity_full(o: BOperativeState, hack: int = 0) -> int:
	var parts: Array[int] = [K.lv("runHp%s" % o.cls) - seam().health_even, K.lv("runHpPerLv") * maxi(0, o.lv - 1), hack]
	for x in o.deck:
		parts.append(-_health_cost(x))
	return seam().integrity_of(parts)


## What card `x` takes from the most health of whoever has it in the deck.
func _health_cost(x: TakeoverCardState) -> int:
	var d: BCardData = K.card(x.k)
	var cost: Dictionary = d.unique_def.get("cost", {}) if d.unique else {}
	return int(cost.get("n", 0)) if String(cost.get("k", "")) == UQ_COST_MAXHP else 0


## Page `runMaxHp(o)`: runHp<class> + runHpPerLv x (level - 1), minus the maxhp costs of the uniques in the deck; at least 1.
func run_max_hp(o: BOperativeState) -> int:
	var cut: int = 0
	for x in ([] as Array[TakeoverCardState]) if c.fw_goods else o.deck:  # a unique costs what its four-wedge row says, inside the fight
		cut += _health_cost(x)
	return maxi(1, K.lv("runHp%s" % o.cls) + K.lv("runHpPerLv") * maxi(0, o.lv - 1) - cut)


## Page `nodeWheel(n)`: the wheel a fight node shows on the street map; "" (hidden until the fight opens) when the
## maskTypes lever is on (designer: the real game shows only regular versus elite; default ruled at G3).
static func shown_wheel(n: StreetNodeState, K: TakeoverContent) -> String:
	if not n.is_fight() or K.lv("maskTypes") > 0:
		return ""
	return n.arch


## The runner (page `runOp(C)`).
func runner() -> BOperativeState:
	return c.op(c.street.op) if c.street != null else null


func _ok() -> Dictionary:
	return {"ok": true}


func _no(why: String, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"ok": false, "why": why}
	d.merge(extra)
	return d


## Applies one move id (the golden / page move vocabulary of the street screens).
func move(m: String) -> Dictionary:
	if over != "" or c.street == null:
		return _no(WHY_SCREEN)
	var i: int = m.find(":")
	var a: String = m if i < 0 else m.left(i)
	var b: String = "" if i < 0 else m.substr(i + 1)
	match c.screen:
		BCampaignState.SCREEN_NETRUN:
			if a == "go":
				for n in c.street.next_nodes():
					if n.id == int(b) and b.is_valid_int():
						return enter_node(n)
				return _no(WHY_NODE, {"node": b})
			return _no(WHY_UNKNOWN, {"move": m})
		BCampaignState.SCREEN_FIGHT:
			return _fight_move(m, a)
		BCampaignState.SCREEN_REWARD:
			return _reward_move(a, b)
		BCampaignState.SCREEN_SAFE:
			if a == "mf":
				var j: int = b.find(":")
				return shop_move(b if j < 0 else b.left(j), "" if j < 0 else b.substr(j + 1))
			return shop_move(a, b)
		BCampaignState.SCREEN_EVENT:
			return _event_move(a, b)
	return _no(WHY_SCREEN, {"screen": c.screen})


# ---------------------------------------------------------------- nodes and fights

## Page `enterNode(C, n)` (ENGINE_ORDER E6).
func enter_node(n: StreetNodeState) -> Dictionary:
	var s: StreetState = c.street
	s.path.append(n.id)
	s.pos = n.id
	s.cur = n.id
	s.hp_at[n.layer] = s.hp
	if n.is_fight():
		return start_fight(n)
	var op: BOperativeState = runner()
	var o := StreetOfferState.new()
	if n.type == StreetNodeState.T_SHOP:
		o.kind = StreetOfferState.K_SHOP
		o.buy = FwLoot.roll_shop(c.rng, four_wedge()) if c.fw_goods else RewardRules.roll_offer(c, PackedStringArray([op.cls]), 3, true, K.lv("rewardClass"), K)
		o.free_ok = TakeoverFightConfig.proto_replay and s.d_st == 1 and not (s.street_no > 0)  # PTU1 MF5: the free move left the rules; only the page goldens keep it
		var sale: PackedStringArray = RewardRules.roll_imps(c, 1, K)
		o.imp_sale = sale[0] if not sale.is_empty() else ""
		c.offer = o
		c.screen = BCampaignState.SCREEN_SAFE
		return _ok()
	o.kind = StreetOfferState.K_EVENT
	# SY32 (C8, lever eventData): the event of the node is a data row; one eligible row = no draw, else one draw on the campaign stream
	var evr: BEventData = EventRules.pick(c, K) if K.lv("eventData") != 0 else null
	if evr != null:
		o.ev = evr.proto_id
		if evr.proto_id != EventRules.EV_STASH:
			o.ev_new = true
			c.offer = o
			c.screen = BCampaignState.SCREEN_EVENT
			return _ok()
	var imp: PackedStringArray = RewardRules.roll_imps(c, 1, K)
	o.imp = free_imp_event(imp[0] if not imp.is_empty() else "")
	if TakeoverFightConfig.proto_replay:  # the page's two random payloads; PTU1 ST2: the stash upgrade is the player's pick
		var plain: Array = []
		for x in op.deck:
			if x.up == 0:
				plain.append(x)
		c.rng.shuffle(plain)
		for x in plain.slice(0, 2):
			o.ups.append((x as TakeoverCardState).id)
	c.offer = o
	c.screen = BCampaignState.SCREEN_EVENT
	return _ok()


## The fight request of node `n` (page startStreetFight): tier, type, wheel and boss variant of the node, the cell's
## implants, the runner's class / talents / deck and run health; Heat and the HQ boss add corp integrity.
func fight_request(n: StreetNodeState) -> TakeoverFightRequest:
	var s: StreetState = c.street
	var node_type: String = RACK_FIGHT_TYPE if n.type == StreetNodeState.T_RACK else n.type
	var q: TakeoverFightRequest = street_request(c, K, runner(), node_type, n.tier, n.arch, n.pv, s.hp, s.max_hp, s.d_st)
	q.seed = ProtoRng.fight_seed_of(c.seed, s.d_st, s.d_seed, n.id, s.street_no)
	return q


## Page `streetCfg(C, n, op, hp, maxHp)` (v42: shared by the street fight and the opening check): the request of a
## fight of type `node_type` ("fight" | "elite" | "boss") at strength `row` on wheel `arch` for operative `op` with
## run health `hp` / `max_hp` in a district of tier `d_st` (0 = none). The seed is left 0 (the caller sets it).
static func street_request(c: BCampaignState, K: TakeoverContent, op: BOperativeState, node_type: String, row: int, arch: String,
		pv: String, hp: int, max_hp: int, d_st: int) -> TakeoverFightRequest:
	var q := TakeoverFightRequest.new()
	q.node_type = node_type
	# SY34 (lever boss1Camp, page streetCfg bossB1): a boss node is the AUTOCLAVE, the tier 3 sites the cell holds switch its abilities
	# off. In street_request (not fight_request) so the opening check builds the same boss as the page.
	if node_type == StreetNodeState.T_BOSS:
		q.b1 = TakeoverBoss1.hq_spec(c.sites, c.seed, K, BCampaignSession.TIERS)
	q.row = row
	q.arch = arch
	q.pv = pv
	q.imps = c.run_imps(op.id, K.lv("scope2") != 0)  # SY29 (G2, page runImps): the runner's own implants at scope2
	# The page passes no impUp to a street fight (DECISIONS slice S5: prototype bug, mirrored for parity).
	q.imp_up = PackedStringArray()
	q.trig2 = K.lv("implTrig2") != 0  # SY35 (PGA2 Q3, page streetCfg): the six trigger implants
	q.trig_en = c.street.skip_en if c.street != null else 0
	q.classes = PackedStringArray([op.cls])
	q.crew_talents = [op.tal.duplicate()]
	q.first = c.fights.is_empty()
	q.deck = op.deck
	q.rhp0 = hp
	q.rhp_max = max_hp
	q.hp_per_loss = K.lv("hpLossT1") if d_st == 1 and K.lv("hpLossT1") > 0 else K.lv("hpPerLoss")
	var add: int = 0
	if c.heat >= K.lv("heatRaid2"):
		add += K.lv("heat50Hp")
	if node_type == StreetNodeState.T_BOSS:
		add += (c.heat / K.lv("heatUnit")) * K.lv("hqHeatHp") + (PROTO_REPLAY_BOSS_HP_BASE if TakeoverFightConfig.proto_replay else K.lv("bossHpBase")) \
			+ K.lv("bossShortHp") * maxi(0, K.lv("crewPlaces") - c.crew.size()) - (K.lv("hackBossHp") if c.hacks.has(hack_of(HACK_ARMOR)) else 0)
	# PCW1 SCORCHED EARTH: the Corp HQ boss loses the integrity the cell's lost sites took (never below the street's own bonus of 0)
	if node_type == StreetNodeState.T_BOSS and c.scorch > 0 and c.street != null and c.street.site_id == BCampaignState.HQ:
		add -= mini(c.scorch, maxi(0, add))
	q.hp_bonus_add = add
	q.junk_glitch = c.junk_glitch
	# PCW1 GHOST PROTOCOL: the first fight of each netrun starts with corp wedges already ours
	if c.street != null and c.street.fight_n == 0:
		q.ghost = int(c.doc_fx.get(BCellDoctrineData.FX_FIRST_FIGHT_WEDGE, 0))
	if c.w2 != 0:  # SY28 (G1b, page g1NetApply): the runner's wheel as fight numbers, built when the fight starts
		g1_request(q, op, K)
	q.assists = BenchAssist.fight_cfg(c.crew, op, K)  # SY30 (G3, page asCfg): the bench assists, built when the fight starts
	# v42 opening rule (page streetCfg): the guard's levers on every street fight
	q.open_set = true
	q.open_guard = K.lv("openGuard")
	q.open_max = K.lv("openMaxLoss")
	q.open_tries = K.lv("openTries")
	q.open_hp_cap = K.lv("openHpCap")
	return q


## SY28 (page g1NetCfg + g1NetApply): the runner's talent numbers on request `q` ({} when the wheel holds nothing). SECOND HOLSTER
## takes the first payload of the deck by id that is neither junk nor an answer (the pick move is not built).
static func g1_request(q: TakeoverFightRequest, op: BOperativeState, K: TakeoverContent) -> void:
	var o: Dictionary = {"wheel": op.wheel, "holster": op.holster}
	var deck: Array = []
	var skip: Dictionary = {}
	for cd in op.deck:
		deck.append({"k": cd.k, "id": cd.id})
		var d: BCardData = K.card(cd.k)
		if d == null or d.junk or d.ops_tags.has(TakeoverEffects.TAG_ANSWER):
			skip[cd.k] = true
	q.g1 = TalentWheel2.net_cfg(o, deck, skip)
	if not q.g1.is_empty():
		q.g1_adds = TalentWheel2.cfg_adds(o)


## Page `startStreetFight(C, n)`.
func start_fight(n: StreetNodeState) -> Dictionary:
	var node_type: String = RACK_FIGHT_TYPE if n.type == StreetNodeState.T_RACK else n.type
	if FwStreetAdapter.wants(netrun_fight, node_type):
		return _start_fw(n)
	var q: TakeoverFightRequest = fight_request(n)
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
	if q.trig_en != 0:
		c.street.skip_en = 0  # SY35 (page startStreetFight): the banked energy is spent by this fight
	if n.type == StreetNodeState.T_BOSS and c.hacks.has(hack_of(HACK_KILL)) and cfg.esc_from > 0:
		cfg.esc_from += K.lv("hackEsc")
	c.fight = TakeoverSetup.new_fight(cfg, q.seed, q.deck, K)
	fs = TakeoverSession.make(c.fight, K)
	c.fighter = c.street.op
	c.fturns = 0
	c.screen = BCampaignState.SCREEN_FIGHT
	return _ok()


## FWB9: a street fight on the four-wedge side of the switch (the adapter builds it from the node and the runner).
func _start_fw(n: StreetNodeState) -> Dictionary:
	var s: StreetState = c.street
	var op: BOperativeState = runner()
	if fw_seam == null:
		fw_seam = FwSeamConfigData.shipped()
	four_wedge()
	var seed: int = _fw_seed(n)
	# FWB37 (engine v26): the HQ boss fight reads the tier 3 sites the cell holds (each switches one ability off); every fight brings the bench
	var held := PackedStringArray()
	if n.type == StreetNodeState.T_BOSS:
		held = PackedStringArray(TakeoverBoss1.held_ids(c.sites, K, BCampaignSession.TIERS))
	var rack: String = _fw_rack(n)
	fw = FwStreetAdapter.start(n, op, s.hp, s.max_hp, seed, c.run_imps(op.id, K.lv("scope2") != 0), fw_seam, fw_content, s.skip_en, null, c.seed,
		held, bench_classes(op), rack, s.integrity_full, _edge(n))
	s.skip_en = 0  # FWB12 (SY35 as on Takeover): the banked energy is spent by this fight (DEEP WELL -> en_bonus)
	c.fight = null
	fs = null
	c.fighter = s.op
	c.fturns = 0
	c.screen = BCampaignState.SCREEN_FIGHT
	return _ok()


## Who waits in node `n` of the open street: the id of the four-wedge enemy its fight will have; "" when nobody fights there.
func foe_of(n: StreetNodeState) -> String:
	if c.street == null or not n.type in [StreetNodeState.T_FIGHT, StreetNodeState.T_ELITE, StreetNodeState.T_RACK, StreetNodeState.T_BOSS]:
		return ""
	return FwStreetAdapter.enemy_for(n, seam(), _fw_seed(n), four_wedge().cfg.elites, _fw_rack(n))


func _fw_seed(n: StreetNodeState) -> int:
	var s: StreetState = c.street
	return ProtoRng.fight_seed_of(c.seed, s.d_st, s.d_seed, n.id, s.street_no)


## FWB38 (engine v27): the street's final rack plays the rack its number picks (FwRack: the campaign seed's order, street_ord % 5).
func _fw_rack(n: StreetNodeState) -> String:
	if n.type != StreetNodeState.T_RACK or n.layer != c.street.depth:
		return ""
	return FwRack.of_street(c.seed, street_ord, four_wedge().cfg)


## What the campaign adds to the fight at `n`, as its inputs: on the first street the elites' wedges have less health; the hacks take from the HQ's boss,
## ARMOR its wedges' health, KILL the turn its enrage starts on.
func _edge(n: StreetNodeState) -> Dictionary:
	if n.is_elite():
		return {"corp_hp_bonus": elite_hp}
	if not c.fw_goods or n.type != StreetNodeState.T_BOSS:
		return {}
	return {"corp_hp_bonus": -K.lv("hackBossHp") if c.hacks.has(hack_of(HACK_ARMOR)) else 0,
		"enrage_shift": -K.lv("hackEsc") if c.hacks.has(hack_of(HACK_KILL)) else 0}


## FWB37: the classes of the benched operatives (the crew but the runner, in operative id order): one assist each, once per fight.
func bench_classes(op: BOperativeState) -> PackedStringArray:
	var list: Array = []
	for o in c.crew:
		if (o as BOperativeState).id != op.id:
			list.append(o)
	list.sort_custom(func(a: BOperativeState, b: BOperativeState) -> bool: return a.id < b.id)
	var out := PackedStringArray()
	for o in list:
		out.append((o as BOperativeState).cls)
	return out


## FWB36 (engine v25): the guided first fight on the four-wedge side, before the street's first room. The street was just made.
## `whole`: with the health of every other fight, not with the engine's own for this one.
func start_guided(whole: bool = false) -> Dictionary:
	var op: BOperativeState = runner()
	if fw_seam == null:
		fw_seam = FwSeamConfigData.shipped()
	four_wedge()
	fw = FwStreetAdapter.start_guided(op, c.seed, c.run_imps(op.id, K.lv("scope2") != 0), fw_seam, fw_content, whole)
	guided = true
	c.fight = null
	fs = null
	c.fighter = c.street.op
	c.fturns = 0
	c.screen = BCampaignState.SCREEN_FIGHT
	return _ok()


## FWB36: leaves the guided fight (finished, or skipped): no record, no reward, no run health, the street goes on at its first room.
func finish_guided() -> Dictionary:
	fw = null
	guided = false
	c.fight = null
	fs = null
	c.fighter = 0
	c.fturns = 0
	c.screen = BCampaignState.SCREEN_NETRUN
	return _ok()


func _fight_move(m: String, a: String) -> Dictionary:
	if guided and fw != null:
		if a == MOVE_SKIP:
			return finish_guided()
		if a == "continue":
			return finish_guided() if fw.is_over() else _no(WHY_FIGHT_ON)
		return _ok() if fw.move(m) else _no(WHY_PLAY, {"move": m})
	if fw != null:
		if a == "continue":
			return finish_fight() if fw.is_over() else _no(WHY_FIGHT_ON)
		if not fw.move(m):
			return _no(WHY_PLAY, {"move": m})
		if fw.is_over() and c.fturns == 0:
			c.fturns = fw.state.turn
		return _ok()
	if a == "continue":
		if c.fight.outcome == "":
			return _no(WHY_FIGHT_ON)
		return finish_fight()
	if c.fight.outcome != "":
		return _no(WHY_PLAY, {"move": m})
	if not fs.apply_move(m):
		return _no(WHY_PLAY, {"move": m})
	c.fight = fs.s
	if c.fight.outcome != "" and c.fturns == 0:
		c.fturns = c.fight.turn - 1 if m == TakeoverSession.MOVE_END else c.fight.turn
	return _ok()


## Page `heldOf(S)`: our segments by type.
static func held_of(f: TakeoverState) -> Dictionary:
	var h: Dictionary = {}
	for g in f.segs:
		if g.is_ours():
			h[g.type] = int(h.get(g.type, 0)) + 1
	return h


## Page `overCap(C, held)`: segments held this fight beyond the cap per asset type over the visit's banked fights.
## PTO1 RW17 (designer 2026-11-25): NOT a rule of the game any more (finish_fight pays nothing for it); kept only so the
## prototype goldens (TakeoverFightConfig.proto_replay) still replay their recorded credits.
func over_cap(held: Dictionary) -> int:
	var prior: Dictionary = {}
	for f in c.street.d_fights:
		for k in f.keys():
			prior[k] = int(prior.get(k, 0)) + int(f[k])
	var cap: int = K.street_rules.asset_cap * maxi(1, K.lv("segPerAsset"))
	var n: int = 0
	for k in K.street_rules.asset_keys:
		var h: int = int(held.get(k, 0))
		if h == 0:
			continue
		n += mini(h, maxi(0, int(prior.get(k, 0)) + h - cap))
	return n


## Page `finishFight(C)` on a street (ENGINE_ORDER D3).
func finish_fight() -> Dictionary:
	var s: StreetState = c.street
	var n: StreetNodeState = s.node(s.cur)
	var fr: Dictionary = fw.result() if fw != null else _takeover_result()
	var held: Dictionary = fr["held"]
	var won: bool = fr["outcome"] == "won"
	var turns: int = int(fr["turns"])
	var esc: int = int(fr["esc"])
	var fast: bool = K.lv("creditsFast") > 0 and won and n.type != StreetNodeState.T_BOSS and esc > 0 and turns < esc
	var op: BOperativeState = c.op(c.fighter)
	var over_n: int = over_cap(held) if TakeoverFightConfig.proto_replay and won and n.type != StreetNodeState.T_BOSS else 0
	var cred_over: int = mini(over_n * K.lv("creditsPerSeg"), K.lv("creditsOverCap"))
	var cred_fast: int = K.lv("creditsFast") if fast else 0
	# SY28 (G1b, wheel2): TILL (+1 per fight won) and HEADHUNTER (the talents' fight credits), both on the runner's wheel
	var cred_g: int = 0
	if fr.has("cred"):
		cred_g = int(fr["cred"])  # FWB12: a four-wedge fight pays its own HEADHUNTER / TILL (s.cred), never the Takeover count too
	elif c.w2 != 0 and op != null and TalentWheel2.is_w2(op.wheel):
		cred_g = (TalentWheel2.count(op.wheel, TILL) if won else 0) + int(fr["g1cr"])
	# FWB23: a won four-wedge fight pays a flat amount (6 normal, 10 elite / rack), none on a boss node
	var cred_win: int = 0
	if fr.has("fw") and won and n.type != StreetNodeState.T_BOSS:
		if fw_seam == null:
			fw_seam = FwSeamConfigData.shipped()
		cred_win = fw_seam.elite_win_credits if n.is_elite() else fw_seam.win_credits
	s.unb_credits += cred_over + cred_fast + cred_g + cred_win
	var rec: Dictionary = {"node": n.id, "layer": n.layer, "type": n.type, "arch": n.arch, "outcome": fr["outcome"], "turns": turns,
		"held": held, "heat": 0, "over": over_n, "credOver": cred_over, "fast": fast, "credFast": cred_fast, "credWin": cred_win, "netUsed": false, "runnerLost": false}
	if fr.has("fw"):
		rec["fw"] = fr["fw"]
	c.fights.append(rec)
	s.unb_fights.append(rec)
	s.hp = maxi(0, int(fr["rhp"]))
	s.fight_n += 1
	c.fight = null
	fs = null
	fw = null
	c.last = rec
	c.fighter = 0
	if n.type == StreetNodeState.T_BOSS and not won and boss_camp_on():
		return boss_loss(op, rec)
	if n.type == StreetNodeState.T_BOSS:
		c.result = "won" if won else "lost"
		c.end_kind = "won" if won else "boss"
		c.screen = BCampaignState.SCREEN_END
		over = OVER_CLEARED if won else OVER_DEAD
		return _ok()
	if not won:
		return street_death(op, rec, n)
	if n.type == StreetNodeState.T_ELITE or (n.type == StreetNodeState.T_RACK and n.layer < s.depth):
		heat_add(elite_heat())
		rec["heat"] = elite_heat()
	if n.type == StreetNodeState.T_RACK and n.layer == s.depth:
		s.done = true
	var pp: bool = K.lv("bossPrep") > 0 and s.d_st == 3 and n.type == StreetNodeState.T_RACK and n.layer == s.depth and not s.reclaim \
		and not c.power_picked and not c.fw_goods
	if pp:
		c.power_picked = true
	var uq: Dictionary = {}
	# SY32 (C8): at rarity5Rule 1 the separate tier 3 unique roll is skipped; the UNIQUE column of the offer table replaces it
	# (a four-wedge offer has no such column: there the roll is back)
	if (K.lv("rarity5Rule") == 0 or c.fw_goods) and not s.reclaim and s.d_st == 3 and n.type == StreetNodeState.T_RACK and n.layer == s.depth \
			and not c.uq_sites.has(s.name):
		uq = RewardRules.unique_roll(c, op, s.name, K)
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_REWARD
	o.power_pick = pp
	o.for_op = op.id
	o.for_cs = op.cs
	o.for_cls = op.cls
	o.rich = n.is_elite() or s.patrol
	var n_cards: int = OFFER_CARDS + int(c.doc_fx.get(BCellDoctrineData.FX_REWARD_CARDS, 0))  # PCW1 OPEN SOURCE
	o.tbl = RewardRules.offer_ctx(c, n, K)
	if fr.has("fw") and not pp:  # FWB16 (G1b): a four-wedge street fight pays from its enemy's loot table (the boss-prep power pick stays: it readies the Takeover boss)
		o.loot = {"enemy": String((fr["fw"] as Dictionary)["enemy"]), "elite": n.is_elite()}
	o.cards = RewardRules.roll_powers(c, n_cards, K) if pp else _roll_cards(o, n_cards)
	if not o.loot.is_empty() and n.is_elite():
		o.imps = _fw_elite_imps(n)
	else:
		o.imps = free_imps_fight(n, RewardRules.roll_imps(c, IMP_CHOICES, K) if n.is_elite() else PackedStringArray())
	o.uq = uq
	# SY28 PACK RAT (wheel2): a won normal fight (not elite / boss / power pick) gives a second payload reward
	if c.w2 != 0 and op != null and TalentWheel2.is_w2(op.wheel) and (op.wheel["seg"] as Array).has(PACK_RAT) \
			and n.type == StreetNodeState.T_FIGHT and not pp:
		o.pack_n = 1
	c.offer = o
	c.screen = BCampaignState.SCREEN_REWARD
	return _ok()


## The Takeover side of finish_fight: what the fight on screen hands back.
func _takeover_result() -> Dictionary:
	var f: TakeoverState = c.fight
	return {"outcome": f.outcome, "turns": c.fturns if c.fturns != 0 else f.turn, "held": held_of(f), "esc": f.cfg.esc_from,
		"g1cr": f.g1cr, "rhp": f.rhp}


## SY31 (G4, page `freeImpEvent`, lever implFree2): the implant an event / stash offers. At most one per netrun: the first offer that shows an
## implant keeps it, later ones drop it. The roll was made already (the streams do not move).
func free_imp_event(imp: String) -> String:
	if K.lv("implFree2") == 0 or imp == "":
		return imp
	if c.street.fi_s != 0:
		return ""
	c.street.fi_s = 1
	return imp


## SY31 (G4, page `bossPaysDoctrine`): clearing this street claims a site whose tier is a doctrine milestone ("tier:N") not yet reached, with
## a free slot, and no site of that tier is claimed yet: `check_milestones` will queue a doctrine pick for it.
func boss_pays_doctrine() -> bool:
	if cell == null or not cell.on():
		return false
	var site: Dictionary = c.site(c.street.site_id)
	if site.is_empty():
		return false
	var t: int = int(site["tier"])
	for m in cell.cfg.milestones:
		var q: PackedStringArray = m.split(":")
		if q[0] != BCellConfigData.MS_TIER or int(q[1]) != t or c.doc_ms.has(m) or c.doc_ms.size() >= cell.cfg.slots_max:
			continue
		for x in c.sites:
			if int(x["tier"]) == t and String(x["state"]) == "claimed":
				return false
		return true
	return false


## SY31 (G4, page `freeImpsFight`, lever implFree2): the implant offer of a won street fight. Elites and mid-street racks pay their cards only;
## the final rack (the street's boss) offers its pair once, unless its clear pays a doctrine pick.
func free_imps_fight(n: StreetNodeState, imps: PackedStringArray) -> PackedStringArray:
	if K.lv("implFree2") == 0 or imps.is_empty():
		return imps
	if not (n.type == StreetNodeState.T_RACK and n.layer == c.street.depth):
		return PackedStringArray()
	if c.street.fi_b != 0 or boss_pays_doctrine():
		return PackedStringArray()
	c.street.fi_b = 1
	return imps


## SY29 (G2 SUPPLY LINES, page `supplyOffer`): the runner takes one payload before the first node, on the ordinary reward page (card:K /
## card:skip / reroll); the page then continues to the street map. OPEN SOURCE adds a card. Draws on the campaign stream like any reward.
func supply_offer(op: BOperativeState) -> void:
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_REWARD
	o.supply = true
	o.for_op = op.id
	o.for_cs = op.cs
	o.for_cls = op.cls
	if K.lv("rarity5Rule") != 0:
		o.tbl = {"type": RewardRules.OFFER_SUPPLY, "tier": RewardRules.tier_of(c)}
	if c.fw_goods:
		o.loot = {"enemy": "", "elite": false}  # no enemy's table: every sticker weighs the same
	o.cards = _roll_cards(o, 0) if c.fw_goods else RewardRules.roll_offer(c, PackedStringArray([op.cls]), OFFER_CARDS + int(c.doc_fx.get(BCellDoctrineData.FX_REWARD_CARDS, 0)), false,
		K.lv("rewardClass"), K, o.tbl)
	o.imp_taken = true
	c.offer = o
	c.screen = BCampaignState.SCREEN_REWARD


## SY29 (page `eliteHeat(C)`): the Heat of an elite / mid rack win; 0 inside GHOST PROTOCOL's netrun.
func elite_heat() -> int:
	return 0 if c.ghost_on() else K.lv("heatElite")


## SY29 (page `deathHeat(C)`): the Heat of a lost runner (heatDeath + min(3, tier)); 0 inside GHOST PROTOCOL's netrun.
func death_heat(s: StreetState) -> int:
	return 0 if c.ghost_on() else K.lv("heatDeath") + mini(3, s.d_st)


## Page `heatAdd(C, n)`: Heat within 0..heatMax; a raise across a raid mark not yet fired queues that raid.
func heat_add(n: int) -> void:
	var h0: int = c.heat
	c.heat = clampi(h0 + n, 0, K.lv("heatMax"))
	if n <= 0:
		return
	for t in [K.lv("heatRaid1"), K.lv("heatRaid2"), K.lv("heatRaid3"), K.lv("heatPurge")]:
		if h0 < t and c.heat >= t and not c.fired.has(t):
			c.fired.append(t)
			c.raid_q.append(t)


## Page `streetDeath(C, op, rec, n)`: the unbanked loot is gone, Heat heatDeath + min(3, tier); the safety net (once)
## restores the deck of the last bank, else the operative is lost for good (no operative left: the campaign is lost).
func street_death(op: BOperativeState, rec: Dictionary, n: StreetNodeState) -> Dictionary:
	var s: StreetState = c.street
	s.dead = true
	s.lost_cr = s.unb_credits
	var dh: int = death_heat(s)
	heat_add(dh)
	rec["heat"] = dh
	s.unb_credits = 0
	s.unb_fights.clear()
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_LOST
	if op != null and c.safety_net:
		c.safety_net = false
		rec["netUsed"] = true
		op.deck = BOperativeState.clone_deck(s.deck0)
		o.saved = true
	elif op != null:
		rec["runnerLost"] = true
		lose_locker(op)
		c.crew.erase(op)
		var oi: int = c.ops.find(op.cls)
		if oi >= 0:
			c.ops.remove_at(oi)
		c.lost_ops.append(op.cs)
		if c.crew.is_empty():
			c.result = "lost"
			c.end_kind = "cell"
			c.screen = BCampaignState.SCREEN_END
			over = OVER_DEAD
			return _ok()
	c.offer = o
	c.screen = BCampaignState.SCREEN_REWARD
	return _ok()


## Page `bossCampOn(C)` (SY34): the campaign's HQ fight is the AUTOCLAVE and losing it is a lost runner plus a retry raid.
func boss_camp_on() -> bool:
	return K.lv("boss1Camp") > 0


## Page `bossLoss(C, op, rec, n)` (SY34): the unbanked loot is gone (no Heat), the safety net (once) restores the deck of the last bank, else
## the operative is lost for good (none left: the campaign is lost, endKind "cell"). The boss is restored (the next attempt is a new fight,
## the held sites read again) and the Heat 100 retry raid is pending; the lost screen says so (offer.boss).
func boss_loss(op: BOperativeState, rec: Dictionary) -> Dictionary:
	var s: StreetState = c.street
	s.dead = true
	s.lost_cr = s.unb_credits
	s.unb_credits = 0
	s.unb_fights.clear()
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_LOST
	o.boss = true
	if op != null and c.safety_net:
		c.safety_net = false
		rec["netUsed"] = true
		op.deck = BOperativeState.clone_deck(s.deck0)
		o.saved = true
	elif op != null:
		rec["runnerLost"] = true
		lose_locker(op)
		c.crew.erase(op)
		var oi: int = c.ops.find(op.cls)
		if oi >= 0:
			c.ops.remove_at(oi)
		c.lost_ops.append(op.cs)
		if c.crew.is_empty():
			c.result = "lost"
			c.end_kind = "cell"
			c.screen = BCampaignState.SCREEN_END
			over = OVER_DEAD
			return _ok()
	var prev: Dictionary = c.boss_retry
	c.boss_retry = {"n": int(prev.get("n", 0)) + 1, "pend": true, "heat0": int(prev.get("heat0", -1)), "held": int(prev.get("held", 0)), "go": false}
	c.offer = o
	c.screen = BCampaignState.SCREEN_REWARD
	return _ok()


## Page `bankRun(C)`: the unbanked credits and fights become the cell's; the deck as it stands is the new bank.
## Page `loseRunner` (v43, lockerRule 1): the weapon locker of a lost operative goes to the cell's shared inventory
## (C.carry, best star first, cut to the raid inventory size incl. bought slots); it arrives in the next raid.
func lose_locker(op: BOperativeState) -> void:
	stash_locker(c, K, RK, op)


## The same without a street: the weapons of `op`, who is gone, stay with the cell as far as there is room.
static func stash_locker(to: BCampaignState, levers: TakeoverContent, weapons: RaidContent, op: BOperativeState) -> void:
	if levers.lv("lockerRule") == 0 or op.keep.is_empty():
		return
	for e in op.keep:
		to.carry.append({"k": e["k"], "st": e["st"]})
	to.carry.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["st"]) > int(b["st"]) or (int(a["st"]) == int(b["st"]) and String(a["k"]) < String(b["k"])))
	var rk: RaidContent = weapons if weapons != null else RaidContent.shared()
	to.carry = to.carry.slice(0, rk.lever(rk.cfg, "ARMORY") + int(to.up.get("inv", 0)))


func bank_run() -> void:
	var s: StreetState = c.street
	c.credits += s.unb_credits
	s.banked_cr += s.unb_credits
	for f in s.unb_fights:
		s.d_fights.append(f["held"])
	s.unb_credits = 0
	s.unb_fights.clear()
	var op: BOperativeState = runner()
	if op != null:
		s.deck0 = BOperativeState.clone_deck(op.deck)


## Page `healRun(C, n)`: heals up to max run health; returns the health gained.
func heal_run(n: int) -> int:
	var h := _heal(n)
	c.street.hp += h
	return h


## What a heal of `n` gives now, in the integrity the fight and the runner's card count: with it the bar goes up by exactly this.
func heal_gives(n: int) -> int:
	return integrity_at(c.street.hp + _heal(n)) - integrity_at(c.street.hp)


## The integrity that the street's health `hp` is.
func integrity_at(hp: int) -> int:
	var s := c.street
	return FwStreetAdapter.integrity_in(hp, s.max_hp, s.integrity_full if s.integrity_full > 0 else seam().integrity_scale)


## The health a heal of `n` adds now.
func _heal(n: int) -> int:
	var s: StreetState = c.street
	if s.integrity_full > 0:  # whole integrity: every full or begun `health_step` of a heal is 1
		var had := FwStreetAdapter.integrity_in(s.hp, s.max_hp, s.integrity_full)
		n = FwStreetAdapter.hp_of(mini(s.integrity_full, had + ceili(float(n) / seam().health_step)), s.max_hp, s.integrity_full) - s.hp
	return maxi(0, mini(n, s.max_hp - s.hp))


## Page `nextFloor(C)`: after a node: bank at a rack (the mid rack heals), end the street when it is done or lost,
## else back to the street map; a queued raid starts there (slice S6: screen brief).
func next_floor() -> Dictionary:
	var s: StreetState = c.street
	if c.offer != null and c.offer.kind == StreetOfferState.K_LOST:
		return _street_over(OVER_DEAD)
	var n: StreetNodeState = s.node(s.cur) if s.cur >= 0 else null
	if n != null and n.type == StreetNodeState.T_RACK and s.pos == n.id and not s.banked.has(n.id):
		s.banked.append(n.id)
		s.racks += 1
		bank_run()
		if n.layer < s.depth:
			s.rack_healed = heal_run(K.lv("rackHeal"))
			s.mid_taken = true
	if s.done:
		return _street_over(OVER_CLEARED)
	c.offer = null
	c.screen = BCampaignState.SCREEN_NETRUN
	if not c.raid_q.is_empty() and not raids_wait_for_street_end():
		c.screen = BCampaignState.SCREEN_BRIEF
	return _ok()


## v39 (page maybeRaid guard, lever raidWaitStreet; designer 2026-11-15): a raid never starts inside a street. A
## threshold crossed mid-street stays in raid_q and fires when the street ends (slice S7). 0 = the v38 interlude.
func raids_wait_for_street_end() -> bool:
	return K.lv("raidWaitStreet") != 0


## The street is over (page streetOver: the claim, the clear Heat and the return to the city are slice S7's).
func _street_over(kind: String) -> Dictionary:
	over = kind
	c.offer = null
	c.screen = BCampaignState.SCREEN_MAP
	return _ok()


# ---------------------------------------------------------------- reward

func _reward_move(a: String, b: String) -> Dictionary:
	var o: StreetOfferState = c.offer
	if a == "continue" and o.kind == StreetOfferState.K_LOST:
		return next_floor()
	if a == "uniq":
		return _uniq_move(o, b)
	if a == "reroll":
		if o.card_taken or o.power_pick or o.kind == StreetOfferState.K_LOST:
			return _no(WHY_POWER_PICK if o.power_pick else WHY_TAKEN)
		var pr: int = PriceRules.hag(c, PriceRules.reroll_price(o.rerolls, K))
		if c.purse() < pr:
			return _no(WHY_CREDITS, {"price": pr, "have": c.purse()})
		c.spend(pr)
		o.rerolls += 1
		o.cards = _roll_cards(o, 3)
		return _ok()
	if a == "card":
		if o.card_taken:
			return _no(WHY_TAKEN)
		if b != "skip":
			if not o.cards.has(b):
				return _no(WHY_NOT_OFFERED, {"card": b})
			var ro: BOperativeState = c.op(o.for_op)
			if ro == null:
				return _no(WHY_NOT_OFFERED)
			if not o.loot.is_empty():
				ro.fw_cards.append(b)  # FWB16: a four-wedge loot card joins the operative's four-wedge deck, not its Takeover deck
			else:
				ro.deck.append(TakeoverCardState.make(_uid(), b, 0))
			if o.loot.is_empty() and K.lv("rarity5Rule") != 0 and K.card(b).unique:  # SY32: a unique taken from the table adds its junk cost and counts as the campaign's unique
				for j in RewardRules.unique_junk(b, K):
					ro.deck.append(TakeoverCardState.make(_uid(), j, 0))
				c.uq_found = b
		elif K.lv("implTrig2") != 0:
			_trig_skip()
		o.card_taken = true
		return _reward_done()
	if a == "imp":
		if o.imp_taken:
			return _no(WHY_TAKEN)
		if b == "skip" and not o.imps.is_empty():
			o.imp_taken = true
			return _reward_done()
		if not o.imps.has(b):
			return _no(WHY_NOT_OFFERED, {"implant": b})
		_give_imp(b)
		o.imp_taken = true
		return _reward_done()
	return _no(WHY_UNKNOWN, {"move": a})


## SY35 (PGA2 Q3, page `trigSkip`): skipping a payload reward with a runner who carries the ON_REWARD implant (DEEP WELL) banks `trigSkipEn`
## energy for the next fight of this street (set, not added; spent at the fight start; replayed, so not in the digest).
func _trig_skip() -> void:
	var op: BOperativeState = c.op(c.street.op) if c.street != null else null
	if op != null and TakeoverTrig2.carries(c.run_imps(op.id, K.lv("scope2") != 0), K, TakeoverTrig2.T_REWARD):
		c.street.skip_en = K.lv("trigSkipEn")


## SY29 (page `giveImp`): the implant joins the cell; with scope2 on the carrier is noted too.
func _give_imp(k: String) -> void:
	c.give_imp(k, K.lv("scope2") != 0)


func _uid() -> int:
	var u: int = c.uid
	c.uid += 1
	return u


func _uniq_move(o: StreetOfferState, b: String) -> Dictionary:
	if o.uq.is_empty() or bool(o.uq["done"]):
		return _no(WHY_NOT_OFFERED)
	if b == "skip":
		o.uq["done"] = true
		c.uq_skips += 1
		return _reward_done()
	if not (o.uq["opts"] as Array).has(b):
		return _no(WHY_NOT_OFFERED, {"card": b})
	var ro: BOperativeState = c.op(o.for_op)
	if ro == null:
		return _no(WHY_NOT_OFFERED)
	ro.deck.append(TakeoverCardState.make(_uid(), b, 0))
	if not c.fw_goods:  # its four-wedge row says which dead card it brings
		for j in RewardRules.unique_junk(b, K):
			ro.deck.append(TakeoverCardState.make(_uid(), j, 0))
	c.uq_found = b
	o.uq["done"] = true
	return _reward_done()


## FWB16 (G1c): the implant offer of a won four-wedge elite or rack fight: FwLootConfigData.elite_implants of them (one) through the ordinary
## implant offer (taken or skipped, `imp:` grants it), whatever the street's implFree2 rule says of Takeover elites; the street's final rack
## that pays a doctrine pick instead keeps paying that.
func _fw_elite_imps(n: StreetNodeState) -> PackedStringArray:
	if n.type == StreetNodeState.T_RACK and n.layer == c.street.depth and boss_pays_doctrine():
		return PackedStringArray()
	return RewardRules.roll_imps(c, FwLootConfigData.shipped().elite_implants, K)


## The payload cards of offer `o` (`n` of them) on the campaign stream: a four-wedge fight's loot table (FwLoot) when the offer has one,
## else the Takeover roll. A reroll and a second PACK RAT offer go through here, so they roll the table of the same enemy.
func _roll_cards(o: StreetOfferState, n: int) -> PackedStringArray:
	if not o.loot.is_empty():
		return FwLoot.roll_offer(c.rng, FwLootConfigData.shipped(), four_wedge(), String(o.loot["enemy"]), bool(o.loot["elite"]),
			int(c.doc_fx.get(BCellDoctrineData.FX_REWARD_CARDS, 0)) if c.fw_goods else 0)
	return RewardRules.roll_offer(c, PackedStringArray([o.for_cls]), n, o.rich, K.lv("rewardClass"), K, o.tbl)


## Page `rewardDone(C)`: on when the card is settled, the implant too (or none was offered) and the unique offer.
func _reward_done() -> Dictionary:
	var o: StreetOfferState = c.offer
	if o.card_taken and o.pack_n > 0:  # SY28 PACK RAT: a full payload offer newly rolled (the campaign stream), once
		o.pack_n -= 1
		o.card_taken = false
		var n_cards: int = OFFER_CARDS + int(c.doc_fx.get(BCellDoctrineData.FX_REWARD_CARDS, 0))
		o.cards = _roll_cards(o, n_cards)
		return _ok()
	if o.card_taken and (o.imp_taken or o.imps.is_empty()) and (o.uq.is_empty() or bool(o.uq["done"])):
		return next_floor()
	return _ok()


# ---------------------------------------------------------------- MAINFRAME

## Page `mfFree(C)`: the one free card action of a tier-1 first visit. PTU1 MF5: only the page goldens (proto_replay) set
## `free_ok`; the game has no free move.
func _mf_free() -> bool:
	return not c.offer.free_used and c.offer.free_ok


## PTU1 MF5: the UPGRADE sticker on the MAINFRAME pegboard. Why it cannot be bought ({} = usable): no un-upgraded sticker in the
## runner's deck, or the purse is short. The price is the existing upgrade rule for an un-upgraded sticker (rising per upgrade).
func upgrade_sticker_why() -> Dictionary:
	var op: BOperativeState = runner()
	if upgrade_targets(op).is_empty():
		return _no(WHY_MAX_UP, {"rule": "all_upgraded"})
	var price: int = PriceRules.hag(c, PriceRules.upgrade_sticker_price(op, K))
	if c.purse() < price:
		return _no(WHY_CREDITS, {"price": price, "have": c.purse()})
	return {}


## PTU1: the un-upgraded stickers of `op`'s deck (the targets of an UPGRADE sticker), in deck order.
func upgrade_targets(op: BOperativeState) -> Array:
	var out: Array = []
	if c.fw_goods:  # no four-wedge sticker can be upgraded
		return out
	for x in op.deck:
		if (x as TakeoverCardState).up == 0:
			out.append(x)
	return out


## The four-wedge content.
func four_wedge() -> FwContent:
	if fw_content == null:
		fw_content = FwContent.of_campaign(c)
	return fw_content


## The stickers `op` has won or bought for the four-wedge deck; the id of each is its place in `fw_cards`. Only these can be sold or removed, never what
## the deck began with.
func won_stickers(op: BOperativeState) -> Array[TakeoverCardState]:
	var out: Array[TakeoverCardState] = []
	for i in op.fw_cards.size():
		out.append(TakeoverCardState.make(i, op.fw_cards[i], 0))
	return out


## What the shop asks for sticker `k`.
func sticker_price(k: String) -> int:
	return PriceRules.hag(c, PriceRules.fw_card_price(four_wedge().cards[k], K) if c.fw_goods else PriceRules.card_price(k, K))


## Page `mfWhy(C, w, x)`: why a MAINFRAME move is refused ({} = legal).
func shop_why(w: String, x: String) -> Dictionary:
	var op: BOperativeState = runner()
	var o: StreetOfferState = c.offer
	if c.fw_goods and OLD_DECK_WARES.has(w):
		return _no(WHY_NOT_OFFERED, {"ware": w})
	match w:
		"leave":
			return {}
		"buy":
			if not o.buy.has(x):
				return _no(WHY_NOT_OFFERED, {"card": x})
			if not _mf_free() and c.purse() < sticker_price(x):
				return _no(WHY_CREDITS, {"price": sticker_price(x), "have": c.purse()})
			return {}
		"buyimp":
			if o.imp_sale != x or x == "":
				return _no(WHY_NOT_OFFERED, {"implant": x})
			if c.imps.has(x):
				return _no(WHY_CARRIED, {"implant": x})
			if c.purse() < PriceRules.hag(c, PriceRules.implant_price(x, K)):
				return _no(WHY_CREDITS, {"price": PriceRules.hag(c, PriceRules.implant_price(x, K)), "have": c.purse()})
			return {}
		"upgrade":
			if x == "" and not TakeoverFightConfig.proto_replay:
				return upgrade_sticker_why()  # the preview of the UPGRADE sticker itself, before a target is chosen
			var cu: TakeoverCardState = op.card(int(x)) if x.is_valid_int() else null
			if cu == null:
				return _no(WHY_NO_CARD, {"card": x})
			if cu.up >= PriceRules.max_up(cu, K) or (cu.up > 0 and not TakeoverFightConfig.proto_replay):
				return _no(WHY_MAX_UP, {"card": x, "unique": K.card(cu.k).unique})  # PTU1: the sticker upgrades an un-upgraded card only
			if not _mf_free() and c.purse() < PriceRules.hag(c, PriceRules.upgrade_price(cu, op, K)):
				return _no(WHY_CREDITS, {"price": PriceRules.hag(c, PriceRules.upgrade_price(cu, op, K)), "have": c.purse()})
			return {}
		"impup":
			if not c.imps.has(x):
				return _no(WHY_NOT_CARRIED, {"implant": x})
			if c.imp_up.has(x):
				return _no(WHY_IMP_UP, {"implant": x})
			if c.purse() < PriceRules.hag(c, PriceRules.implant_up_price(c, K)):
				return _no(WHY_CREDITS, {"price": PriceRules.hag(c, PriceRules.implant_up_price(c, K)), "have": c.purse()})
			return {}
		"transform":
			var ct: TakeoverCardState = op.card(int(x)) if x.is_valid_int() else null
			if ct == null:
				return _no(WHY_NO_CARD, {"card": x})
			if K.card(ct.k).unique:
				return _no(WHY_UNIQUE, {"card": x})
			if transform_pool(op, ct).is_empty():
				return _no(WHY_NO_TRANSFORM, {"card": x})
			if c.purse() < PriceRules.hag(c, PriceRules.transform_price(op, K)):
				return _no(WHY_CREDITS, {"price": PriceRules.hag(c, PriceRules.transform_price(op, K)), "have": c.purse()})
			return {}
		"remove":
			if c.fw_goods:
				if not x.is_valid_int() or int(x) < 0 or int(x) >= op.fw_cards.size():
					return _no(WHY_NO_CARD, {"card": x})
				var pw: int = PriceRules.hag(c, PriceRules.remove_price(op, K))
				return _no(WHY_CREDITS, {"price": pw, "have": c.purse()}) if c.purse() < pw else {}
			var cr: TakeoverCardState = op.card(int(x)) if x.is_valid_int() else null
			if cr == null:
				return _no(WHY_NO_CARD, {"card": x})
			if op.deck.size() <= DECK_MIN:
				return _no(WHY_DECK_MIN, {"min": DECK_MIN, "operative": op.cs})
			if not _mf_free() and c.purse() < PriceRules.hag(c, PriceRules.remove_price(op, K)):
				return _no(WHY_CREDITS, {"price": PriceRules.hag(c, PriceRules.remove_price(op, K)), "have": c.purse()})
			return {}
		"patch":
			if c.street.hp >= c.street.max_hp:
				return _no(WHY_FULL)
			var pc: int = PriceRules.patch_price(o.patches, K)
			if c.purse() < pc:
				return _no(WHY_CREDITS, {"price": pc, "have": c.purse()})
			return {}
	return _no(WHY_UNKNOWN, {"move": w})


## Page `transformPool(C, op, c)`: the runner's class offers of the same rarity and the same POWER-ness, not the card
## itself, not banned, not unique, no second copy of a one-per-cell card; sorted by id.
func transform_pool(op: BOperativeState, card: TakeoverCardState) -> Array:
	var d: BCardData = K.card(card.k)
	var out: Array = []
	var offers: Array = Array((K.classes[op.cls] as BClassData).class_pool)
	for k in K.rules.neutral_cards:
		if not offers.has(k):
			offers.append(k)
	for k in offers:
		var e: BCardData = K.card(k)
		if k == card.k or c.ban.has(k) or e.rarity != d.rarity or e.unique:
			continue
		if TagReads.kind_named(e.kind, RewardRules.KIND_POWER, K.lv("tagHooks")) != TagReads.kind_named(d.kind, RewardRules.KIND_POWER, K.lv("tagHooks")):
			continue
		if e.one_per_cell and op.deck.any(func(x: TakeoverCardState) -> bool: return x.k == k):
			continue
		out.append(k)
	IdSort.sort_ids(out)
	return out


## Page `mfMove(C, w, x)`: one MAINFRAME move (ENGINE_ORDER E5).
func shop_move(w: String, x: String) -> Dictionary:
	var why: Dictionary = shop_why(w, x)
	if not why.is_empty():
		return why
	var op: BOperativeState = runner()
	var o: StreetOfferState = c.offer
	match w:
		"leave":
			return next_floor()
		"buy":
			if _mf_free():
				o.free_used = true
			else:
				c.spend(sticker_price(x))
			if c.fw_goods:
				op.fw_cards.append(x)
			else:
				op.deck.append(TakeoverCardState.make(_uid(), x, 0))
			o.buy.remove_at(o.buy.find(x))
		"buyimp":
			c.spend(PriceRules.hag(c, PriceRules.implant_price(x, K)))
			_give_imp(x)
			o.imp_sale = ""
		"upgrade":
			if x == "":
				return _no(WHY_NO_CARD, {"card": x})  # a target is needed; the preview above only says the sticker is usable
			var cu: TakeoverCardState = op.card(int(x))
			if not _mf_free():
				c.spend(PriceRules.hag(c, PriceRules.upgrade_price(cu, op, K)))
			else:
				o.free_used = true
			PriceRules.bump_up(cu, op)
			cu.up = (1 if cu.up > 0 else 0) + 1
		"impup":
			c.spend(PriceRules.hag(c, PriceRules.implant_up_price(c, K)))
			c.imp_up.append(x)
		"transform":
			var ct: TakeoverCardState = op.card(int(x))
			c.spend(PriceRules.hag(c, PriceRules.transform_price(op, K)))
			op.bump_use(BOperativeState.USE_TRANSFORM)
			var L: Array = transform_pool(op, ct)
			var nk: String = String(L[ProtoNum.js_floor(c.rng.next_float() * float(L.size()))])
			o.transformed.append([ct.k, nk])
			ct.k = nk
		"remove":
			var cr: TakeoverCardState = op.card(int(x))
			if not _mf_free():
				c.spend(PriceRules.hag(c, PriceRules.remove_price(op, K)))
			else:
				o.free_used = true
			op.bump_use(BOperativeState.USE_REMOVE)
			if c.fw_goods:
				op.fw_cards.remove_at(int(x))
			else:
				op.deck.erase(cr)
		"patch":
			c.spend(PriceRules.patch_price(o.patches, K))
			heal_run(K.lv("patchHeal"))
			o.patches += 1
	return _ok()


# ---------------------------------------------------------------- TERMINAL

## PTU1 ST2: why the stash's UPGRADE sticker cannot go onto sticker `x` ({} = it can). `x` empty = the offer itself: usable
## while the runner's deck holds an un-upgraded sticker. Free; it is one pick among the stash's options.
func stash_upgrade_why(x: String) -> Dictionary:
	var op: BOperativeState = runner()
	if x == "":
		return {} if not upgrade_targets(op).is_empty() else _no(WHY_MAX_UP, {"rule": "all_upgraded"})
	var cu: TakeoverCardState = op.card(int(x)) if x.is_valid_int() else null
	if cu == null:
		return _no(WHY_NO_CARD, {"card": x})
	if cu.up > 0:
		return _no(WHY_MAX_UP, {"card": x})
	return {}


## SLV1 (DECISIONS 2026-11-29): why the stash's LEAVE is refused ({} = legal). Legal only when heal, implant and upgrade are all
## refused (full health, no implant offered, every sticker upgraded): otherwise the soft lock cannot arise. Pure and free; the
## stash view asks this same function.
func stash_leave_why() -> Dictionary:
	var o: StreetOfferState = c.offer
	if c.street.hp < c.street.max_hp:
		return _no(WHY_STASH_OFFERS, {"option": "heal"})
	if o != null and o.imp != "":
		return _no(WHY_STASH_OFFERS, {"option": "implant"})
	if stash_upgrade_why("").is_empty():
		return _no(WHY_STASH_OFFERS, {"option": "upgrade"})
	return {}


## SY32 (page `evMove`): ev:OPTION[:CARDID] on a data event. `leave` goes on; an option that cannot be taken is refused with its reason;
## else cost, loss and gain apply (`EventRules.apply`) and the street goes on, except a CARD_OFFER, which opens the card page first.
func _ev_move(a: String, b: String) -> Dictionary:
	if a != "ev":
		return _no(WHY_UNKNOWN, {"move": a})
	var ev: BEventData = K.events.get(c.offer.ev, null)
	var q: PackedStringArray = b.split(":")
	var opt: Dictionary = ev.option(q[0]) if ev != null else {}
	if opt.is_empty():
		return _no(WHY_UNKNOWN, {"move": a + ":" + b})
	if q[0] == EventRules.LEAVE:
		return next_floor()
	var why: String = EventRules.why(self, opt, q[1] if q.size() > 1 else "")
	if why != "":
		return _no(WHY_EVENT, {"reason": why})
	var res: Dictionary = EventRules.apply(self, opt, q[1] if q.size() > 1 else "")
	for g in res["gain"]:
		if String((g as Dictionary)["verb"]) == EventRules.V_CARD_OFFER:
			return _ok()
	return next_floor()


func _event_move(a: String, b: String = "") -> Dictionary:
	var o: StreetOfferState = c.offer
	if o.ev_new:  # SY32 (C8): a data event plays through ev:OPTION[:CARDID] only
		return _ev_move(a, b)
	if a == "ev":
		return _no(WHY_UNKNOWN, {"move": a})
	match a:
		"leave":
			var lw: Dictionary = stash_leave_why()
			if not lw.is_empty():
				return lw
			return next_floor()
		"heal":
			if c.street.hp >= c.street.max_hp:
				return _no(WHY_FULL)
			heal_run(K.lv("termHeal"))
			return next_floor()
		"implant":
			if o.imp == "":
				return _no(WHY_NO_IMPLANT)
			_give_imp(o.imp)
			return next_floor()
		"upgrade":
			var why: Dictionary = stash_upgrade_why(b)
			if not why.is_empty():
				return why
			(runner().card(int(b))).up = 1  # PTU1 ST2: free, and it does not count toward the shop's rising upgrade price
			return next_floor()
		"upgrade2":
			if not TakeoverFightConfig.proto_replay:
				return _no(WHY_UNKNOWN, {"move": a})
			for id in o.ups:
				var f: Dictionary = c.find_card(id)
				if not f.is_empty():
					(f["c"] as TakeoverCardState).up = 1
			return next_floor()
	return _no(WHY_UNKNOWN, {"move": a})


# ---------------------------------------------------------------- digest

## The street digest (tests/fixtures/b_street, page streetDigest of street_fixture.js).
func digest() -> Dictionary:
	var crew: Array = []
	for o in c.crew:
		crew.append(o.digest())
	return {"screen": c.screen, "credits": c.credits, "heat": c.heat, "safety_net": c.safety_net, "imps": Array(c.imps), "imp_up": Array(c.imp_up),
		"uid": c.uid, "rng": c.rng.get_state(), "crew": crew, "lost_ops": Array(c.lost_ops), "fights_n": c.fights.size(),
		"run": c.street.run_digest() if c.street != null and over == "" else null,
		"offer": c.offer.digest() if c.offer != null and c.screen != BCampaignState.SCREEN_FIGHT else null,
		"uq": {"sites": Array(c.uq_sites), "found": c.uq_found if c.uq_found != "" else null, "skips": c.uq_skips},
		"power_picked": c.power_picked, "raid_q": c.raid_q.duplicate(), "last": _last_digest()}


func _last_digest() -> Variant:
	if c.last.is_empty():
		return null
	var L: Dictionary = c.last
	return {"outcome": L["outcome"], "over": L["over"], "cred_over": L["credOver"], "heat": L["heat"], "net_used": L["netUsed"],
		"runner_lost": L["runnerLost"], "turns": L["turns"]}
