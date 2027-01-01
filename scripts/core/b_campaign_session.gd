class_name BCampaignSession
extends RefCounted
## The Campaign B campaign (ENGINE_ORDER C, D, F, G; slice S7): a new campaign from a seed (the city, the crew
## candidates), the class pick, the city map (launch a netrun from a station, recruit, restation, advance after a
## win), the street (StreetSession) with the claim and the clear Heat at its end, Heat and the raid queue, stations
## and pins. Every move returns {ok: true} or {ok: false, why: <code>, ...} (PORT_SPEC 13.2). No content id in code:
## names, classes, asset kinds and hacks come from BCampaignRulesData / BStreetRulesData; numbers are levers.

## PV2: the value of the page's lever rosterRule (b_campaign_config roster_rule) that plays the paired campaign rules.
const ROSTER_RULE_PAIRED := 1
## PV2 (tests only, like TakeoverFightConfig.proto_replay): >= 0 pins rosterRule for campaigns without a city (the page's
## rosterRule 0 start for the legacy rules tests); -1 = the live config.
static var roster_rule_override: int = -1
const WHY_UNKNOWN := "unknown_move"
const WHY_SCREEN := "wrong_screen"
const WHY_NO_SITE := "no_such_site"
const WHY_LOCKED := "site_locked"
const WHY_CLAIMED := "site_claimed"
const WHY_NO_OP := "no_such_operative"
const WHY_REACH := "out_of_reach"
const WHY_ADVANCE := "advance_pending"
const WHY_NO_ADVANCE := "no_advance"
const WHY_CREDITS := "not_enough_credits"
const WHY_CREW_FULL := "crew_full"
const WHY_BENCH := "bench_refused"
## What the workshop sells for the old raid alone, and the pool of a won netrun that is a raid weapon (`old_raid_out`).
const WS_OLD_RAID: Array[String] = ["slot", "inv", "dev", "order", "depot", "vault"]
const POOL_WEAPON := "wpn"
const RULE_OLD_RAID := "old_raid"
const WHY_NOT_OFFERED := "not_offered"
const WHY_STATION := "station_refused"
const WHY_PICK := "pick_two"
const WHY_RAID := "raid_not_ported"
const WHY_DEV := "dev_move_refused"
const DEV_MOVE := "dev"
## Page fixed engine numbers (not levers): a rolled operative gets a second trait with this chance (rollOp), a city
## site seed is 1 + floor(rnd * SITE_SEED_SPAN) (genCity2), cross streets per chain (genCity2: 3 tiers), the class
## pick of a new campaign takes two classes.
const SECOND_TRAIT_P := 0.45
const SITE_SEED_SPAN := 900000
const TIERS := 3
const PICK_N := 2
## The roll ids of candidates and recruits start here (page rollSet: oid 90 + index; addOp gives the real id).
const ROLL_OID0 := 90
const STREET_SCREENS: Array[String] = [BCampaignState.SCREEN_NETRUN, BCampaignState.SCREEN_FIGHT, BCampaignState.SCREEN_REWARD,
	BCampaignState.SCREEN_SAFE, BCampaignState.SCREEN_EVENT]
## Screens where the HQ workshop is open (page WSSC: between raids).
const WS_SCREENS: Array[String] = [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_SAFE, BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_AFTER,
	BCampaignState.SCREEN_RECRUIT]
const WHY_WS := "workshop_refused"
## PCW1: screens where the doctrine moves (`doc:pick`, `doc:move`) are open: the map (HQ), the raid briefing and aftermath, the
## netrun-complete page (a milestone met on the run is picked there).
const DOC_SCREENS: Array[String] = [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_AFTER, BCampaignState.SCREEN_NRWARD]
## PTT2a: the HQ move of a talent sticker (`tal:OPID@A@B`, segment A to B), open on the workshop screens.
const TAL_MOVE := "tal"
## SY28d (page holsterMove, wheel2): holster:OPID:KEY picks the SECOND HOLSTER payload.
const HOLSTER_MOVE := "holster"
## FWB14 (G4): fwholster:OPID:KEY picks the card of the operative's four-wedge deck its SECOND HOLSTER keeps in the opening hand.
const FW_HOLSTER_MOVE := "fwholster"
## SY28d (page cellMend, wheel2): mend:W spends one waiting MENDER repair on cracked /root wedge W.
const MEND_MOVE := "mend"
const RULES_PATH := "res://content/b/campaign_rules/b_campaign_rules.tres"
const CC_PATH := "res://content/config/b_campaign_config.tres"

## JS1 (designer 2026-11-25, jump-in saves): the one gate of the dev-only moves (`dev:win`, `dev:lose`, `dev:heat:N`, `dev:calm`). False in
## every normal run; only a jump start (BJumpDriver.enable) or a test turns it on. A dev move is an ordinary input in the input
## log, so a save holding one replays; BCampaignSave refuses such a save while the gate is off.
static var dev_allowed: bool = false

var c: BCampaignState = null
var K: TakeoverContent = null
var RK: RaidContent = null
var cr: BCampaignRulesData = null
var cc: BCampaignConfigData = null
## PRS1: the start pick, the netrun-complete reward and the raid bots (content/config/b_start_config.tres).
var sc: BStartConfigData = null
var ss: StreetSession = null
## FWB9 (B4): the netrun fight switch (FwSeamConfigData.netrun_fight, copied at creation; a save says its own; a test or the dev
## flag --takeover sets it before the first street). Each street session gets it.
var netrun_fight: String = FwSeamConfigData.FIGHT_TAKEOVER:
	set(v):
		netrun_fight = v
		if c != null:
			c.fw_perks = fw_perks()
			_goods_start()


## FWB34: true while the street fight is four-wedge: the `fw_only` perks (wheel2 stickers, implants) are offered only then.
func fw_perks() -> bool:
	return netrun_fight == FwSeamConfigData.FIGHT_FOUR_WEDGE
## The seam between the street and its fights, where it is not the shipped one (null).
var fw_seam: FwSeamConfigData = null
## Opened elsewhere than it was saved, for it was saved in a raid of the old kind (`BOldRaidSave`). Never saved.
var left_old_raid: bool = false
## What only served the old raid is left out, and raid upgrades are won in its place (`RaidBGains`): no page shows traits or raid weapons, nothing sells or
## pays them, talents that do nothing any more are not offered. Set by `RaidBAfterData.upgrades_won` for a campaign in the city that begins now; the save says
## it (format 15), and an older one is played on as it was.
var old_raid_out: bool = false
## The first hour asks for nothing a newcomer cannot know or pay: the first raid upgrades are plain ones, one of the stolen goods is within the cell's
## credits, the guided fight has the health of every other one. On for a campaign in the city that begins now; the save says it, one without the word is
## played on as it was.
var plain_start: bool = false
## The raid side (briefing, hand-over, raid, aftermath; slice S7 part 2).
var raid: BCampaignRaid = null
## The city armory (v44, armoryRule; slice SY4d).
var armory: BCampaignArmory = null
## City weapon merges (v46, mergeAnytime; slice SY6).
var merge: BCampaignMerge = null
## PCW1: /root wedge damage, the doctrine stickers and milestones, the BENCH talents.
var cell: BCellDoctrine = null
## The levels a won netrun gives and the player hands out (J2.12).
var levels: BLevels = null
## PHB1: what the cell has met (the ARCHIVE's seen / owned marks and its incident reports). Derived from the campaign by `sweep`
## after every move, so a replay rebuilds it; never part of the digest.
var archive: BArchiveLog = BArchiveLog.new()
## Who was ever in the cell, who won what, who fell where. Derived and swept as `archive` is.
var crew_book: BCrewBook = BCrewBook.new()
## Every input since the new campaign, in order (the save; BCampaignSave): a move id, or {inject: kind, data} for a
## bot's choice the port does not make itself (golden pseudo-moves).
var inputs: Array = []
## The waiting raid as far as the player has come in it, when they left it in the middle (`RaidLive.left_off`): {"moves": the moves as JSON, "asked"}; empty:
## not begun. No input of the campaign: that is the whole raid, once it is over.
var raid_left: Dictionary = {}
## What comes of a raid that is over and not yet handed over, worked out beside the picture (`RaidBFought.look_ahead`); null: nobody asked. Never saved.
var raid_beside: RaidBAside = null
## The combos and kinds of traps its raids have shown: later they are shown shorter. Pictures only: no rule reads it, and it is no part of the digest.
var raid_seen: Array[String] = []
## The session log (PORT_SPEC 13): one plain record per input {n, move, ok, why, screen, heat, credits, hq, raids},
## plus fact records {k: raid | aftermath | end | restart, ...}.
var log: Array[Dictionary] = []
## The input count at the start of the current fight or raid (-1 = none): `restart` goes back there.
var restart_at: int = -1
## RC1 city mode: the campaign's street grid on its seeded city (raid layouts, netrun rooms), or null (golden mode).
## Derived, never saved: `city_maker` (a Callable(BCampaignState) -> BCityMap, BCitySource.map_for outside the core)
## builds it again on a load or a restart.
var city: BCityMap = null
var city_maker: Callable = Callable()
## The city config (corp, cut mode).
var city_cfg: BCityConfigData = null


## Page `newCampaign(seed)`: the streams, HQ integrity, credits, the city (genCity2) and the class candidates.
## RC1: with a valid `p_city_maker` and `city_mode` on in the city config, the campaign is in city mode: its own city
## seed, the config's corp (Solace; the pick draws no RNG, so no stream moves) and the city map built from the city.
static func new_campaign(p_seed: int, p_K: TakeoverContent = null, p_RK: RaidContent = null, p_city_maker: Callable = Callable(),
		p_draft_signature: bool = true, p_fight: String = "", p_goods: bool = true) -> BCampaignSession:
	var g := BCampaignSession.new()
	g.draft_signature = p_draft_signature  # FWB14: false only while a save made before drafting replays
	g.city_cfg = load(BCityConfigData.CONFIG_PATH) as BCityConfigData
	g.city_maker = p_city_maker
	g.K = p_K if p_K != null else TakeoverContent.shared()
	g.RK = p_RK if p_RK != null else RaidContent.shared()
	g.cr = load(RULES_PATH) as BCampaignRulesData
	g.cc = load(CC_PATH) as BCampaignConfigData
	g.sc = BStartConfigData.shipped()
	if TakeoverFightConfig.proto_replay:  # SY12F: a legacy-golden session (a loaded save too) starts on the v56 campaign levers
		g.apply_levers(TakeoverContent.LEGACY_V56)
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	# RED1: the legacy goldens (proto_replay, tests only) were recorded on Takeover; the shipped switch is four-wedge since FWB32
	g.netrun_fight = seam.netrun_fight if seam != null and not TakeoverFightConfig.proto_replay else FwSeamConfigData.FIGHT_TAKEOVER
	if p_fight != "":  # a test (or a replay) names its fight before the first roll: the perk pools depend on it (FWB34)
		g.netrun_fight = p_fight
	var C := BCampaignState.new()
	g.c = C
	C.fw_perks = g.fw_perks()
	if p_goods:  # false only while a campaign begun before the four-wedge goods is played again: the first implants depend on it
		g._goods_start()
	else:
		g.fw_goods_from = NEVER
	if p_goods and g.fw_perks():
		g.first_elite_hp = seam.first_street_elite_hp
		C.fw_changes = seam.card_changes
	g.raid = BCampaignRaid.make(g)
	g.armory = BCampaignArmory.make(g)
	g.merge = BCampaignMerge.make(g)
	g.cell = BCellDoctrine.make(g)
	g.levels = BLevels.make(g)
	C.seed = maxi(1, p_seed)
	C.rng = ProtoRng.from_state(ProtoRng.campaign_seed(C.seed))
	C.orng = ProtoRng.from_state(ProtoRng.operatives_seed(C.seed))
	C.hq_hp = g.K.lv("hqStart")
	C.hq_max = C.hq_hp
	C.credits = g.K.lv("creditsStart")
	C.screen = BCampaignState.SCREEN_OPS
	g.gen_city()
	if g.fw_goods_from == 0:  # nobody in the four-wedge fight reads it
		g.deal_power_hack(false)
	if p_city_maker.is_valid() and g.city_cfg.city_mode:
		C.city_mode = true
		C.city_seed = RngStreams.city_seed_for(C.seed)
		C.corp = g.city_cfg.corp
		g.city = p_city_maker.call(C) as BCityMap
		g.old_raid_out = (load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData).upgrades_won
		g.plain_start = true
	C.junk_glitch = g.cc.junk_glitch  # V58c: the fights of this session play its junkGlitch (apply_levers keeps it in step)
	g.sync_talent_levers()
	if g.paired():
		g.roll_start_pairs()
	else:
		C.cand = g.roll_set(g.cr.op_classes)
	g.archive.sweep(g)
	return g


## PRS1 / PV2: the paired campaign rules apply: a city-mode campaign (the game) or the page's lever rosterRule 1
## (b_campaign_config roster_rule, the V51 goldens without a city). The proto_replay goldens keep the page's start and recruit pool.
func paired() -> bool:
	return c != null and (c.city_mode or roster_rule() == ROSTER_RULE_PAIRED) and not TakeoverFightConfig.proto_replay


## PV2: the lever rosterRule in force: the live `b_campaign_config` value, or `roster_rule_override` when a test pins it.
func roster_rule() -> int:
	return cc.roster_rule if roster_rule_override < 0 else roster_rule_override


## SY8: a golden header's `levers` (page lever id -> value, e.g. {activeMax: 2}) applied to THIS session: the start config and the
## campaign config are replaced by private copies with the values set (the shipped resources are never written). A lever that sits in
## neither config is returned in the result (the caller fails on it); `botCellFirst` is the page bot's choice (the moves carry the
## picks), so it is accepted and has no effect here.
func apply_levers(levers: Dictionary) -> PackedStringArray:
	var unknown: PackedStringArray = PackedStringArray()
	var sc_own: BStartConfigData = null
	var cc_own: BCampaignConfigData = null
	var proto_of: Dictionary = BCampaignConfigData.PROTO_IDS
	for lv in levers.keys():
		var page_id: String = String(lv)
		var start_field: String = page_id.to_snake_case()
		var done: bool = false
		if sc.get(start_field) != null:
			if sc_own == null:
				sc_own = sc.duplicate() as BStartConfigData
			sc_own.set(start_field, levers[lv])
			done = true
		for fname in proto_of.keys():
			if String(proto_of[fname]) == page_id:
				if cc_own == null:
					cc_own = cc.duplicate() as BCampaignConfigData
				cc_own.set(String(fname), levers[lv])
				done = true
		if not done:
			unknown.append(page_id)
	if sc_own != null:
		sc = sc_own
	if cc_own != null:
		cc = cc_own
		if c != null:
			c.junk_glitch = cc.junk_glitch
			sync_talent_levers()
		# SY16: the master levers (page CL.gap1129 / CL.gap1130) also gate the fight, street and reward numbers read through K.
		var master: Dictionary = {}
		for mk in ["gap1129", "gap1130", "tagReads2", "scope2", "implPrice2", "assist2", "implFree2", "assistRaid", "rarity5Rule", "eventData", "eventNew", "boss1Camp", "retryWaveAdd", "retryWavePct", "retryStack", "implTrig2", "corpAllAct"]:  # SY35: implTrig2 and corpAllAct gate the street fight (K);  # SY34: the BOSS1b levers gate the street and raid rules (K); SY32: the C8 levers gate the reward draws (K) too; SY30: assist2 also gates the fight and raid; SY25: tagReads2 also gates the fight (ROOT ACCESS, SNARE)
			if levers.has(mk) and K.levers.has(mk) and int(K.levers[mk]) != int(levers[mk]):
				master[mk] = levers[mk]
		if not master.is_empty():
			K = K.with_levers(master)
	return unknown


## PTT2a: operatives keep their talents on the sticker wheel (TalentWheel): the game's rules with the wheel config on.
func wheel_on() -> bool:
	return paired() and BTalentWheelConfigData.shipped().wheel_on


## PRS2: operatives the cell holds at most (bench included). The game: `roster_cap` (6); the prototype goldens: crewPlaces.
## SY29 (G2, page rosterCap): DEEP BENCH adds `deepBenchAdd`.
func roster_cap() -> int:
	if not paired():
		return K.lv("crewPlaces")
	return sc.roster_cap + (cc.deep_bench_add if c.doc_on(BCellDoctrine.PID_DEEP_BENCH) else 0)


## PRS2: operatives that fight in one raid at most. The game: `active_max` (4); the prototype goldens: everyone.
## SY29 (G2, page activeMax): SAFEHOUSE adds `safehouseAdd` (no raid slot is added).
func active_max() -> int:
	if not paired():
		return maxi(K.lv("crewPlaces"), c.crew.size())
	return sc.active_max + (cc.safehouse_add if c.doc_on(BCellDoctrine.PID_SAFEHOUSE) else 0)


## SY29 (page `giveImp`): the implant joins the cell; with scope2 on the carrier is noted too.
func give_imp(k: String) -> void:
	c.give_imp(k, cc.scope2 != 0)


## FWB14 (G2): a wheel2 operative is drafted with its signature as the wheel's core. False only while an older save replays (its recorded
## crew was drafted without one; `ensure_signatures` gives them theirs after the replay, by the same rule).
var draft_signature: bool = true
## FWB36 (engine v25): the first street opens with the guided fight (FwSeamConfigData.guided_first; the title's new campaign turns it on, a save
## says its own, a test leaves it off). `guided_done` = the one street that had it has started (a replay rebuilds both).
var guided_first: bool = false
var guided_done: bool = false
## From which input on the street's shop sells for the four-wedge deck (`FwSeamConfigData.shop_goods`): 0 in a new campaign, later in one begun before
## there was such a shop (what was played before replays by the old rules), NEVER: not at all.
var fw_goods_from: int = 0
## The hack that gives a POWER card lies at a site of this campaign (campaigns begun before it was taken off the list).
var power_hack: bool = true
## What the corp's wedges have more in the elite and rack fights of its first street (`FwSeamConfigData.first_street_elite_hp`); 0 in an older campaign.
var first_elite_hp: int = 0
var _power_site: String = ""  ## where it was dealt, "" when at none
const NEVER := -1
## From this input on raids are made as today (`BCampaignState.raids_now`): 0 for a new campaign; for one that was saved before, what it had played by then.
var raids_from: int = 0
## FWB38 (engine v27): the streets this campaign has started (a replay rebuilds it); the next street's number is this count.
var streets_started: int = 0


## FWB14 (G2): gives every operative of a wheel2 campaign that holds no signature its drafted one (the crew, the candidates, the recruit
## pool): the migration of a save made before drafting. The same seeded rule as `roll_op`. Returns how many were given one.
func ensure_signatures() -> int:
	var n: int = 0
	if c.w2 == 0:
		return n
	for lst in [c.crew, c.cand, c.rcand]:
		for o in lst:
			if FwSignatureDraft.give(o as BOperativeState, c.seed):
				n += 1
	return n


## Hands the wheel flag of the campaign config to the state its street fights read.
func sync_talent_levers() -> void:
	c.w2 = 1 if wheel_on() and cc.wheel2 != 0 else 0  # SY28 (page `C.w2 = CL.wheelRule && CL.wheel2` at creation; levers apply right after it)
	sync_w2()


## SY28: the wheel flag under the campaign's `c.w2`; called again when a format 7 save is loaded at wheel2 0. SY35: the C2 talent levers are gone.
func sync_w2() -> void:
	pass


## PRS2: the operative `id` is on the bench (does not fight in a raid).
func is_benched(id: int) -> bool:
	return c.bench.has(id)


## PRS2: the crew that fights, in crew order (the crew minus the bench).
func active_crew() -> Array[BOperativeState]:
	var out: Array[BOperativeState] = []
	for o in c.crew:
		if not c.bench.has(o.id):
			out.append(o)
	return out


## PRS2 sell rule (DEFAULT, designer to confirm): `sell_pct` percent of the base recruit price plus `sell_per_level` for each level
## above 1 (content/config/b_start_config.tres). Preview == paid.
func sell_price(o: BOperativeState) -> int:
	return K.lv("recruitCost") * sc.sell_pct / 100 + maxi(0, o.lv - 1) * sc.sell_per_level


## The integrity `o` starts a netrun's fights with.
func full_integrity(o: BOperativeState) -> int:
	var seam := fw_seam if fw_seam != null else FwSeamConfigData.shipped()
	if not seam.health_counts:
		return seam.integrity_scale
	var street := StreetSession.make(c, K)
	street.fw_seam = seam
	return street.integrity_full(o)


## The integrity of whoever is on a netrun ({hp, max}), {} outside one: on the fight's scale, live in a fight, the run health carried to that scale
## (FwStreetAdapter.integrity_in) everywhere else on the street.
func run_health() -> Dictionary:
	if c.street == null:
		return {}
	if ss != null and ss.fw != null and ss.fw.state != null:
		return {"hp": maxi(ss.fw.state.integrity, 0), "max": ss.fw.scale}
	var scale: int = c.street.integrity_full if c.street.integrity_full > 0 \
		else (ss.fw_seam if ss != null and ss.fw_seam != null else FwSeamConfigData.shipped()).integrity_scale
	return {"hp": FwStreetAdapter.integrity_in(c.street.hp, c.street.max_hp, scale), "max": scale}


## The losses that cost the runner nothing: what is left of them in a fight, else what the next fight begins with (FwFight.new_fight).
func free_losses() -> int:
	if ss == null or c.street == null:
		return 0
	if ss.fw != null and ss.fw.state != null:
		return ss.fw.state.integrity_shields
	var content: FwContent = ss.four_wedge()
	var op: BOperativeState = ss.runner()
	var seam: FwSeamConfigData = ss.fw_seam if ss.fw_seam != null else FwSeamConfigData.shipped()
	var perks: Array = FwStreetAdapter.loadout(op, c.run_imps(op.id, K.lv("scope2") != 0), 0, seam, content, FwCampaignMapData.shipped(), c.seed)["perks"] if op != null else []
	return content.cfg.int_block + (FwPerks.n1(content, "I_BALLAST") if perks.has("I_BALLAST") else 0)


## The deck's family of the fight `boss_state` lays out; the paper shows nothing of it.
const BOSS_PAPER_FAMILY := "virus"


## The boss of the campaign's HQ as the ARCHIVE's paper shows it (FwBossModel.boss_panel reads it): the fight against it while it is on, else that fight
## as it would begin with the sites the cell holds now. Null when the campaign's boss is not a four-wedge one. Changes nothing.
func boss_state() -> FwState:
	if ss != null and ss.fw != null and not ss.fw.state.bz.is_empty():
		return ss.fw.state
	var spec: Dictionary = TakeoverBoss1.hq_spec(c.sites, c.seed, K, TIERS) if fw_perks() else {}
	if spec.is_empty():
		return null
	var n := StreetNodeState.new()
	n.type = StreetNodeState.T_BOSS
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	var foe: String = FwStreetAdapter.enemy_for(n, seam)
	return FwFight.new_fight(FwContent.of_campaign(c), foe, 1, BOSS_PAPER_FAMILY, seam.starter_deck, seam.mode, -1, {"held": spec["held"]})


## Where BENCH, FIELD and SELL are taken: the map, the raid briefing and the netrun-complete page.
const CREW_SCREENS: Array[String] = [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_NRWARD]


## PRS2: why crew move `a:b` is refused now ({} = legal). Pure; the same check the move runs (preview == result).
func crew_why(a: String, b: String) -> Dictionary:
	if not b.is_valid_int() or c.op(int(b)) == null:
		return _no(WHY_NO_OP, {"op": b})
	if not CREW_SCREENS.has(c.screen):
		return _no(WHY_SCREEN, {"screen": c.screen})
	var o: BOperativeState = c.op(int(b))
	match a:
		"bench":
			if c.bench.has(o.id):
				return _no(WHY_BENCH, {"rule": "already"})
			if active_crew().size() <= 1:
				return _no(WHY_BENCH, {"rule": "last_active"})
		"field":
			if not c.bench.has(o.id):
				return _no(WHY_BENCH, {"rule": "already"})
			if active_crew().size() >= active_max():
				return _no(WHY_BENCH, {"rule": "active_full", "max": active_max()})
		"sell":
			if c.crew.size() <= 1:
				return _no(WHY_BENCH, {"rule": "last_operative"})
		_:
			return _no(WHY_UNKNOWN, {"move": a})
	return {}


## PRS2: the crew moves `bench:ID` (an active operative sits out; the last active one cannot), `field:ID` (a benched one fights; at most
## `active_max` fight) and `sell:ID` (the operative leaves for `sell_price` credits; the last operative cannot be sold). Legal on the
## map, the raid briefing and the netrun-complete page; refused elsewhere. A sold operative's weapons go to the stash (`C.carry`, as a
## lost runner's locker), its class opens up again, implants are the cell's and stay. Returns {} when `a` is not a crew move.
func crew_move(a: String, b: String) -> Dictionary:
	if a != "bench" and a != "field" and a != "sell":
		return {}
	var why: Dictionary = crew_why(a, b)
	if not why.is_empty():
		return why
	var o: BOperativeState = c.op(int(b))
	match a:
		"bench":
			c.bench.append(o.id)
		"field":
			c.bench.erase(o.id)
		"sell":
			var price: int = sell_price(o)
			c.credits += price
			for e in o.keep:
				c.carry.append({"k": e["k"], "st": e["st"]})
			c.carry.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["st"]) > int(y["st"]) or (int(x["st"]) == int(y["st"]) and String(x["k"]) < String(y["k"])))
			c.crew.erase(o)
			c.bench.erase(o.id)
			var oi: int = c.ops.find(o.cls)
			if oi >= 0:
				c.ops.remove_at(oi)
			if active_crew().is_empty() and not c.crew.is_empty():
				c.bench.erase(c.crew[0].id)
			stn()
	return _ok()


## PRS1: operatives to pick at the start (CY3: one pair; the page picks PICK_N classes).
func pick_n() -> int:
	return sc.start_pick_n if paired() else PICK_N


## PRS1 (CY3, designer 2026-11-24 5C): the start offers `start_offer_n` operatives of distinct random classes (the operatives
## stream), each paired with a random implant (RewardRules.roll_imps on the campaign stream, three different ones).
func roll_start_pairs() -> void:
	var classes: Array = c.orng.shuffle(Array(cr.op_classes))
	c.cand = roll_set(PackedStringArray(classes.slice(0, mini(sc.start_offer_n, classes.size()))))
	c.cand_imp = RewardRules.roll_imps(c, c.cand.size(), K)


## RC1: the room of node `node` of the current netrun street on the city ({} in golden mode or off the street).
func room_lot(node: int) -> Dictionary:
	if city == null or c.street == null:
		return {}
	return city.room_lot(c.street.site_id, c.street, node)


## RC3: the current netrun's straight street run, the contract art's plate view builds on (BCityMap.street_run: cells,
## dir, frontage_side, frontage, rooms, links, near_side); {} in golden mode or off the street.
func street_run() -> Dictionary:
	if city == null or c.street == null:
		return {}
	return city.street_run(c.street.site_id, c.street)


## RC1: the current netrun street's polyline (lot centers) for the street camera (empty in golden mode).
func street_polyline() -> PackedVector2Array:
	if city == null or c.street == null:
		return PackedVector2Array()
	return city.street_polyline(c.street.site_id, c.street.layers.size())


func _ok() -> Dictionary:
	return {"ok": true}


func _no(why: String, extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"ok": false, "why": why}
	r.merge(extra)
	return r


func stationing() -> bool:
	return K.lv("stationing") != 0


# ---------------------------------------------------------------- the city and the crew rolls

## Page `genCity2(C)`: avenues, cross streets and the hack order shuffled from the campaign stream, one site per
## chain and tier (asset kind, street seed; tier 1 open), a Heat objective per two chains, the Corp HQ.
func gen_city() -> void:
	var n_ch: int = mini(K.lv("cityChains"), cr.city_chains.length())
	var ave: Array = c.rng.shuffle(Array(cr.avenue_names)).slice(0, n_ch)
	var xs: Array = c.rng.shuffle(Array(cr.cross_street_names)).slice(0, TIERS)
	var idx: Array = []
	for i in cr.hacks.size():
		idx.append(i)
	var hack_order: Array = c.rng.shuffle(idx)
	var akeys: Array = Array(K.street_rules.asset_keys)
	for r in n_ch:
		for t in range(1, TIERS + 1):
			var kind: String = String(c.rng.pick(akeys))
			var sd: int = 1 + int(floor(c.rng.next_float() * SITE_SEED_SPAN))
			c.sites.append({"id": cr.city_chains[r] + str(t), "chain": r, "tier": t, "col": t, "row": r, "name": "%s at %s" % [ave[r], xs[t - 1]],
				"kind": kind, "seed": sd, "state": "open" if t == 1 else "locked", "tries": 0, "cleared": false, "assets": null, "lostAssets": null,
				"hack": hack_order[r % hack_order.size()] if t == TIERS else null, "heatObj": false, "takenCount": 0, "claimedAt": 0, "retook": false})
	var p: int = 0
	while p + 1 < n_ch:
		var ch: int = p + (0 if c.rng.next_float() < 0.5 else 1)
		var t2: int = 1 + int(floor(c.rng.next_float() * 2))
		for s in c.sites:
			if int(s["chain"]) == ch and int(s["tier"]) == t2:
				s["heatObj"] = true
				break
		p += 2
	c.sites.append({"id": BCampaignState.HQ, "chain": -1, "tier": TIERS + 1, "col": TIERS + 1, "row": n_ch / 2, "name": "Corp HQ", "kind": null,
		"seed": 1 + int(floor(c.rng.next_float() * SITE_SEED_SPAN)), "state": "locked", "tries": 0, "cleared": false, "assets": null,
		"lostAssets": null, "hack": null, "heatObj": false, "takenCount": 0, "claimedAt": 0, "retook": false})
	c.ave = PackedStringArray(ave)
	c.xs = PackedStringArray(xs)
	c.corp = cr.corps[(c.seed - 1) % cr.corps.size()]
	c.n_ch = n_ch
	c.our_row = n_ch / 2


## Page `rollSet(C, classes)`: one rolled operative per class from the operatives stream (callsign, traits, starter
## weapons); callsigns already in the crew, among the lost or earlier in this set are not picked again.
func roll_set(classes: PackedStringArray) -> Array[BOperativeState]:
	var out: Array[BOperativeState] = []
	for k in classes:
		var used: Dictionary = {}
		for o in c.crew:
			used[o.cs] = true
		for cs in c.lost_ops:
			used[cs] = true
		for o in out:
			used[o.cs] = true
		var o: BOperativeState = roll_op(k, used, ROLL_OID0 + out.size())
		o.starters = pick_starters(o)
		out.append(o)
	return out


## Page `AM.rollOp(s, cls, false)` on the operatives stream.
func roll_op(cls: String, used: Dictionary, oid: int) -> BOperativeState:
	var free: Array = []
	for n in cr.callsigns:
		if not used.has(n):
			free.append(n)
	var o := BOperativeState.new()
	o.id = oid
	o.cs = String(c.orng.pick(free)) if not free.is_empty() else "Op%d" % oid
	o.cls = cls
	if draft_signature and c.w2 != 0:  # FWB14 (G2): drafted with a signature, drawn on a stream of its own (the operatives stream does not move)
		FwSignatureDraft.give(o, c.seed)
	var sig: Array = Array((K.classes[cls] as BClassData).raid_signature_traits)
	var t1: String = String(c.orng.pick(sig))
	o.traits = PackedStringArray([t1])
	if c.orng.next_float() < SECOND_TRAIT_P:
		var rest: Array = []
		for t in RK.rules.trait_order:
			if t != t1:
				rest.append(t)
		o.traits.append(String(c.orng.pick(rest)))
	return o


## Page `pickStarters(C, o)`: starterWeapons weapons, not rare, cost <= starterMaxCost, of the class bias or of a
## weapon group one of the operative's traits has a synergy with; drawn from the operatives stream.
func pick_starters(o: BOperativeState) -> PackedStringArray:
	var bias: Array = cr.starter_weapon_bias.get(o.cls, [])
	var pool: Array = []
	for k in RK.rules.weapon_order:
		var w: BWeaponData = RK.weapons[k]
		if w.rare or w.n6 or w.n6b or w.cost > K.lv("starterMaxCost"):  # SY24 (C6): a starter is never one of the eight
			continue
		var ok: bool = bias.has(k)
		if not ok:
			for y in RK.synergies:
				if o.traits.has((y as BTraitSynergyData).trait_id) and w.type_tags.has((y as BTraitSynergyData).weapon_group):
					ok = true
					break
		if ok:
			pool.append(k)
	var out: PackedStringArray = PackedStringArray()
	while out.size() < K.lv("starterWeapons") and not pool.is_empty():
		var i: int = int(floor(c.orng.next_float() * pool.size()))
		out.append(String(pool[i]))
		pool.remove_at(i)
	return out


## Page `TK.starterCards(cls, size)`: the first (size - class starters) of the core, then the class starters.
func starter_cards(cls: String) -> Array:
	var cs: Array = Array((K.classes[cls] as BClassData).class_starter_deck)
	return Array(cr.starter_core).slice(0, maxi(0, K.lv("starterSize") - cs.size())) + cs


## Page `addOp(C, k, o)`: the class joins, the rolled operative gets the next id, its starter deck and HQ as station.
func add_op(k: String, roll: BOperativeState) -> BOperativeState:
	c.ops.append(k)
	var o: BOperativeState = roll.copy()
	o.id = c.oid_n
	c.oid_n += 1
	o.deck.clear()
	for kk in starter_cards(k):
		o.deck.append(TakeoverCardState.make(c.uid, String(kk), 0))
		c.uid += 1
	if paired() and active_crew().size() >= active_max():
		c.bench.append(o.id)  # PRS2: a recruit past the active places starts on the bench
	c.crew.append(o)
	stn()
	c.stn_at[o.id] = BCampaignState.HQ
	return o


## Page `refreshRcand(C)`: a fresh recruit pool of the classes not in the cell (none left: no pool).
func refresh_rcand() -> void:
	if paired():  # PRS1 (HQ9): no recruit pool on the map; recruits are a netrun-complete reward
		c.rcand_on = false
		c.rcand = [] as Array[BOperativeState]
		return
	var rest: PackedStringArray = PackedStringArray()
	for k in cr.op_classes:
		if not c.ops.has(k):
			rest.append(k)
	c.rcand_on = not rest.is_empty()
	c.rcand = roll_set(rest) if c.rcand_on else ([] as Array[BOperativeState])


## Page `recruitCostNow(C)`: free while the crew is short (recruitFreeShort), else recruitCost.
func recruit_cost() -> int:
	return 0 if K.lv("recruitFreeShort") != 0 and c.crew.size() < active_max() else K.lv("recruitCost")


# ---------------------------------------------------------------- moves

## Applies one move id (the golden / page move vocabulary), records it (the save, the session log) and keeps the
## restart point (the start of a fight or a raid, page DEV RST).
func move(m: String) -> Dictionary:
	var sc0: String = c.screen
	var raids0: int = c.raids.size()
	var crew0: Array[BOperativeState] = c.crew.duplicate()
	var fell: Dictionary = archive.whereabouts(self)
	var lost0: int = c.lost_ops.size()
	var r: Dictionary = move0(m)
	if sc0 == BCampaignState.SCREEN_FIGHT and c.screen == sc0 and ss != null and ss.fw != null and FwStreetAdapter.is_move(m):
		inputs.append(m)  # a card or SEND IT changes the fight alone: nothing the cell or the archive reads
		_log_move(m, r, sc0, raids0)
		return r
	cell_step()
	archive.sweep(self)
	crew_book.sweep(self)
	if c.lost_ops.size() > lost0:
		for o in crew0:
			if not c.crew.has(o):
				archive.add_lost(o, fell)
	inputs.append(m)
	goods_step()
	raids_step()
	_log_move(m, r, sc0, raids0)
	if bool(r["ok"]) and sc0 != c.screen and (c.screen == BCampaignState.SCREEN_FIGHT or c.screen == BCampaignState.SCREEN_RAID):
		restart_at = inputs.size()
	elif c.screen != BCampaignState.SCREEN_FIGHT and c.screen != BCampaignState.SCREEN_RAID:
		restart_at = -1
	return r


## PCW1: after every move the /root wedges follow HQ integrity, the milestones are checked and the doctrine effects recomputed.
func cell_step() -> void:
	cell.sync()
	cell.check_milestones()
	cell.refresh()


func _log_move(m: String, r: Dictionary, sc0: String, raids0: int) -> void:
	log.append({"n": inputs.size(), "move": m, "ok": bool(r["ok"]), "why": r.get("why"), "screen": c.screen, "heat": c.heat, "credits": c.credits,
		"hq": c.hq_hp})
	if sc0 != BCampaignState.SCREEN_BRIEF and c.screen == BCampaignState.SCREEN_BRIEF and not c.rctx.is_empty():
		log.append({"k": "raid", "name": c.rctx["name"], "thr": c.rctx["thr"], "kind": String((c.rctx["sr"] as Dictionary)["kind"]) if c.rctx.get("sr") != null else "road",
			"target": (c.rctx["sr"] as Dictionary)["target"] if c.rctx.get("sr") != null else c.rctx["route"].get("sourceId")})
	if c.raids.size() > raids0:
		var a: Dictionary = c.raids[-1]
		log.append({"k": "aftermath", "name": a["dist"], "grade": a["grade"], "hq_damage": a["hqDmg"], "heat_delta": a["dh"], "taken": a["taken"]})
	if sc0 != BCampaignState.SCREEN_END and c.screen == BCampaignState.SCREEN_END:
		log.append({"k": "end", "result": c.result, "end_kind": c.end_kind})


## The bot's slot kinds at a raid briefing (golden pseudo-move `bot:brief_slots`): recorded as an input.
func bot_slots(kinds: Array) -> void:
	raid.bot_slots(kinds)
	inputs.append({"inject": "brief_slots", "data": kinds.duplicate(true)})
	log.append({"n": inputs.size(), "move": "bot:brief_slots", "ok": true, "screen": c.screen})


## The bot's raid setup (golden pseudo-move `bot:raid_setup`): the page's raid state replaces the port's; recorded.
func inject_raid(rec: Dictionary) -> void:
	raid.inject(rec)
	inputs.append({"inject": "raid_setup", "data": rec.duplicate(true)})
	log.append({"n": inputs.size(), "move": "bot:raid_setup", "ok": true, "screen": c.screen})


## With `on` the POWER hack lies where the city dealt it, else that site gives no hack. Draws nothing.
func deal_power_hack(on: bool) -> void:
	power_hack = on
	var power := StreetSession.hack_of(StreetSession.HACK_POWER)
	var at: int = Array(cr.hacks).find_custom(func(h: Dictionary) -> bool: return String(h["id"]) == power)
	for s in c.sites:
		if s["hack"] != null and int(s["hack"]) == at:
			_power_site = String(s["id"])
		if String(s["id"]) == _power_site:
			s["hack"] = at if on else null


## The hacks there are to find in this campaign, each {id, name, text}.
func hacks_about() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Dictionary in cr.hacks:
		if power_hack or String(h["id"]) != StreetSession.hack_of(StreetSession.HACK_POWER):
			out.append(h)
	return out


func _goods_start() -> void:
	c.fw_goods = false
	fw_goods_from = inputs.size() if fw_perks() and FwSeamConfigData.shipped().shop_goods else NEVER
	goods_step()


## Turns the campaign's goods to the four-wedge deck once `fw_goods_from` inputs are played. A shop that stands open then keeps its implant and its patch; its
## stickers of the old deck are gone.
func goods_step() -> void:
	if c.fw_goods or fw_goods_from == NEVER or inputs.size() < fw_goods_from:
		return
	c.fw_goods = true
	if c.offer != null and c.offer.kind == StreetOfferState.K_SHOP:
		c.offer.buy = PackedStringArray()


## Raids as today, once `raids_from` inputs are played.
func raids_step() -> void:
	c.raids_now = raids_from != NEVER and inputs.size() >= raids_from


## A campaign saved before raids were made as today has them from now on.
func raids_as_today() -> void:
	if raids_from == NEVER:
		raids_from = inputs.size()
		raids_step()


## A campaign begun before there was such a shop gets it from now on.
func sell_four_wedge() -> void:
	if fw_goods_from == NEVER:
		_goods_start()


## Applies one recorded input (a move or an injection); false when a move is refused.
func apply_input(inp: Variant) -> bool:
	if inp is Dictionary:
		match String(inp.get("inject", "")):
			"brief_slots":
				bot_slots(inp["data"])
				return true
			"raid_setup":
				inject_raid(inp["data"])
				return true
		return false
	move(String(inp))
	return true


## Seeded restart (page DEV.restart): the current fight or raid starts over from its first move (the campaign is
## replayed from its seed up to there); {ok: false} outside a fight or a raid.
func restart() -> Variant:
	if restart_at < 0:
		return _no("no_restart_point", {"screen": c.screen})
	var g2: BCampaignSession = BCampaignSession.new_campaign(c.seed, K, RK, city_maker, draft_signature, netrun_fight, fw_goods_from == 0)  # FWB9: the restart replays on the same fight (RED1: from creation, the perk pools depend on it)
	g2.guided_first = guided_first  # FWB36: the replay opens the first street the same way
	g2.old_raid_out = old_raid_out
	g2.deal_power_hack(power_hack)
	g2.first_elite_hp = first_elite_hp
	g2.c.fw_changes = c.fw_changes
	g2.plain_start = plain_start
	g2.fw_goods_from = mini(fw_goods_from, restart_at)
	g2.c.fw_goods = false
	g2.goods_step()
	g2.raids_from = mini(raids_from, restart_at)
	g2.raids_step()
	for i in restart_at:
		g2.apply_input(inputs[i])
	g2.raid_seen = raid_seen.duplicate()  # what the player has seen, they have seen
	g2.log = log.duplicate(true)
	g2.log.append({"k": "restart", "at": restart_at, "screen": g2.c.screen})
	return g2


## JS1: a dev-only move (refused unless `dev_allowed`): `win` = the fight on screen is won (finish it with `continue`);
## `heat:N` = Heat +N through the normal rule (a mark crossed queues its raid, which starts on the map); `calm` = the queued
## raids are dropped (a jump pilot's way past a raid it did not come for); `hq:N` = our HQ stands at N; `crew:N` = N are in the crew: who is on the
## street stays, else the first ones do, and new ones come class by class.
func dev_move(b: String) -> Dictionary:
	if not dev_allowed:
		return _no(WHY_DEV, {"rule": "off"})
	if b == "win" or b == "lose":  # SY34: `lose` = the fight on screen is lost (the scripted loss of the boss tests and the bot)
		if c.screen != BCampaignState.SCREEN_FIGHT:
			return _no(WHY_SCREEN, {"screen": c.screen})
		if ss != null and ss.fw != null:  # JUMPFIX: a four-wedge fight is settled through its own state (the adapter reads outcome / down)
			if ss.fw.is_over():
				return _no(WHY_SCREEN, {"screen": c.screen})
			ss.fw.state.outcome = "win" if b == "win" else "lose"
			ss.fw.state.down = b == "lose"
			if b == "win":  # as every won fight ends
				for w: FwWedge in ss.fw.state.wedges:
					w.o = FwFight.OWNER_PLAYER
			c.fturns = ss.fw.state.turn
			return _ok()
		if c.fight == null or c.fight.outcome != "":
			return _no(WHY_SCREEN, {"screen": c.screen})
		c.fight.outcome = "won" if b == "win" else "lost"
		c.fturns = c.fight.turn
		return _ok()
	if b == "calm":
		c.raid_q.clear()
		return _ok()
	if b.begins_with("heat:") and b.substr(5).is_valid_int():
		heat_add(int(b.substr(5)))
		if c.screen == BCampaignState.SCREEN_MAP:
			maybe_raid()
		return _ok()
	if b.begins_with("hq:") and b.substr(3).is_valid_int():
		c.hq_hp = clampi(int(b.substr(3)), 1, c.hq_max)
		return _ok()
	if b.begins_with("crew:") and b.substr(5).is_valid_int():
		return _dev_crew(int(b.substr(5)))
	if b.begins_with("b1held:") and ss != null and ss.fs != null and ss.fs.s != null and TakeoverBoss1.on(ss.fs.s):
		# BV1: the AUTOCLAVE dev panel (page b1panel): `b1held:<site>:<0|1>` = that site held or not, between END TURNs
		var p: PackedStringArray = b.split(":")
		if p.size() == 3:
			TakeoverBoss1.set_held(ss.fs.s, p[1], p[2] == "1", K)
			return _ok()
	return _no(WHY_UNKNOWN, {"move": "dev:" + b})


func _dev_crew(count: int) -> Dictionary:
	var out := c.street.op if c.street != null else 0
	for i in range(c.crew.size() - 1, -1, -1):
		if c.crew.size() > maxi(1, count) and c.crew[i].id != out and (c.crew.size() > 1):
			c.ops.erase(c.crew[i].cls)
			c.crew.remove_at(i)
	for cls: String in cr.op_classes:
		if c.crew.size() < count and not c.ops.has(cls):
			add_op(cls, roll_set(PackedStringArray([cls]))[0])
	return _ok()


## Page doMove0: the move counter rises first (a refused move counts too).
func move0(m: String) -> Dictionary:
	c.moves += 1
	var i: int = m.find(":")
	var a: String = m if i < 0 else m.left(i)
	var b: String = "" if i < 0 else m.substr(i + 1)
	if a == DEV_MOVE:
		return dev_move(b)
	if a == "ws" and WS_SCREENS.has(c.screen):
		return ws_move(b)
	if a == "doc" and DOC_SCREENS.has(c.screen):
		return cell.move(b)
	if a == MEND_MOVE and DOC_SCREENS.has(c.screen):
		return cell.mend(b)
	if a == BLevels.MOVE and cell.on() and BLevels.SCREENS.has(c.screen):
		return levels.move(b)
	if a == TAL_MOVE and WS_SCREENS.has(c.screen):
		return raid.tal_move(b)
	if a == RaidBFought.MOVE and c.screen == BCampaignState.SCREEN_BRIEF:
		var why := RaidBFought.take(self, RaidBFought.moves_of(b))
		return _ok() if why == "" else _no(why)
	if a == RaidBBag.BUY or a == RaidBBag.BACK:
		var no := RaidBBag.move(self, a, b)
		return _ok() if no == "" else _no(no)
	if a == RaidBGains.MOVE:
		var not_taken := RaidBGains.move(self, b)
		return _ok() if not_taken == "" else _no(not_taken)
	if a == HOLSTER_MOVE and WS_SCREENS.has(c.screen):
		return holster_move(b)
	if a == FW_HOLSTER_MOVE and WS_SCREENS.has(c.screen):
		return fw_holster_move(b)
	if STREET_SCREENS.has(c.screen) and ss != null and c.street != null:
		var r: Dictionary = ss.move(m)
		# a runner lost on the street leaves the stations at once (page streetDeath reads stn(C): the pin and the
		# regroup list forget the operative)
		if bool(r["ok"]) and stationing():
			stn()
		if bool(r["ok"]) and ss.over != "" and c.screen != BCampaignState.SCREEN_END:
			_after_street(ss.over)
		return r
	match c.screen:
		BCampaignState.SCREEN_OPS:
			return _ops_move(a, b)
		BCampaignState.SCREEN_MAP:
			return _map_move(a, b)
		BCampaignState.SCREEN_BRIEF:
			return raid.brief_move(a, b)
		BCampaignState.SCREEN_RAID:
			return raid.raid_move(a, b)
		BCampaignState.SCREEN_AFTER:
			return raid.after_move(a, b)
		BCampaignState.SCREEN_RECRUIT:
			return _recruit_move(a, b)
		BCampaignState.SCREEN_NRWARD:
			return _nr_move(a, b)
	return _no(WHY_SCREEN, {"screen": c.screen})


## SY28d (page holsterKeys): the payload keys a SECOND HOLSTER may name (the deck's payloads that are neither junk nor an answer), sorted.
func holster_keys(op: BOperativeState) -> Array:
	var seen: Dictionary = {}
	for cd in op.deck:
		var d: BCardData = TakeoverContent.shared().card(cd.k)
		if d != null and not d.junk and not d.ops_tags.has(TakeoverEffects.TAG_ANSWER):
			seen[cd.k] = true
	var out: Array = seen.keys()
	IdSort.sort_ids(out)
	return out


## SY28d (page holsterWhy): "" when holster:OPID:KEY is legal: wheel2 on, the operative's wheel2 wheel holds SECOND HOLSTER, KEY is a
## payload of its deck.
func holster_why(b: String) -> String:
	if not c.w2:
		return "SECOND HOLSTER needs wheel2."
	var q: PackedStringArray = b.split(":")
	if q.size() != 2 or not q[0].is_valid_int():
		return "holster:OPID:KEY"
	var op: BOperativeState = c.op(int(q[0]))
	if op == null:
		return "No such operative."
	if not TalentWheel2.is_w2(op.wheel) or not (op.wheel["seg"] as Array).has(TalentWheel2.HOLSTER):
		return "%s holds no SECOND HOLSTER." % op.cs
	return "" if holster_keys(op).has(q[1]) else "%s is not a payload in %s's deck." % [q[1], op.cs]


## SY28d (page holsterMove): sets the operative's SECOND HOLSTER payload.
func holster_move(b: String) -> Dictionary:
	var why: String = holster_why(b)
	if why != "":
		return _no(why, {})
	var q: PackedStringArray = b.split(":")
	c.op(int(q[0])).holster = q[1]
	return _ok()


## The deck `op` brings into a four-wedge fight, without what implants add.
func fw_deck(op: BOperativeState) -> PackedStringArray:
	return FwStreetAdapter.loadout(op, PackedStringArray(), 0, FwSeamConfigData.shipped(), FwContent.shared(), FwCampaignMapData.shipped(), c.seed)["deck"]


## FWB14 (G4): the cards a four-wedge SECOND HOLSTER may name: the operative's fight deck (starter, family signature, cross-trained and
## unique cards) without the dead card (rarity J), sorted by id, each once.
func fw_holster_keys(op: BOperativeState) -> Array:
	var content: FwContent = FwContent.shared()
	var seen: Dictionary = {}
	for k in fw_deck(op):
		var cd: FwCardData = content.cards.get(String(k)) as FwCardData
		if cd != null and cd.rarity != FwCardData.RARITY_DEAD:
			seen[String(k)] = true
	var out: Array = seen.keys()
	IdSort.sort_ids(out)
	return out


## FWB14 (G4): "" when fwholster:OPID:KEY is legal: wheel2 on, the operative's wheel holds SECOND HOLSTER, KEY is a card of its fight deck.
func fw_holster_why(b: String) -> String:
	if not c.w2:
		return "SECOND HOLSTER needs wheel2."
	var q: PackedStringArray = b.split(":")
	if q.size() != 2 or not q[0].is_valid_int():
		return "fwholster:OPID:KEY"
	var op: BOperativeState = c.op(int(q[0]))
	if op == null:
		return "No such operative."
	if not TalentWheel2.is_w2(op.wheel) or not (op.wheel["seg"] as Array).has(TalentWheel2.HOLSTER):
		return "%s holds no SECOND HOLSTER." % op.cs
	return "" if fw_holster_keys(op).has(q[1]) else "%s is not a card in %s's fight deck." % [q[1], op.cs]


## FWB14 (G4): sets the operative's four-wedge SECOND HOLSTER card; it stays until changed.
func fw_holster_move(b: String) -> Dictionary:
	var why: String = fw_holster_why(b)
	if why != "":
		return _no(why, {})
	var q: PackedStringArray = b.split(":")
	c.op(int(q[0])).fw_holster = q[1]
	return _ok()


func _ops_move(a: String, b: String) -> Dictionary:
	if a == "op" and cr.op_classes.has(b):
		var j: int = c.pick.find(b)
		if j >= 0:
			c.pick.remove_at(j)
		elif paired() and _cand_index(b) < 0:
			return _no(WHY_NOT_OFFERED, {"class": b})
		elif c.pick.size() < pick_n():
			c.pick.append(b)
		else:
			return _no(WHY_PICK)
		return _ok()
	if a == "start" and c.pick.size() == pick_n():
		for k in c.pick:
			var ci: int = _cand_index(k)
			if ci >= 0:
				add_op(k, c.cand[ci])
				if ci < c.cand_imp.size() and not c.imps.has(c.cand_imp[ci]):
					give_imp(c.cand_imp[ci])  # PRS1: the paired implant joins the cell
		c.cand.clear()
		c.cand_imp = PackedStringArray()
		RaidBGains.begun(self)
		to_city(false)
		return _ok()
	return _no(WHY_PICK if a == "start" else WHY_UNKNOWN)


func _cand_index(cls: String) -> int:
	for i in c.cand.size():
		if c.cand[i].cls == cls:
			return i
	return -1


func _map_move(a: String, b: String) -> Dictionary:
	if a == "sell" or a == "bench" or a == "field":
		return crew_move(a, b)
	if not c.adv.is_empty():
		return advance_move(b) if a == "advance" else _no(WHY_ADVANCE)
	if a == "station":
		return station_move(b)
	if a == "site":
		var j: int = b.find("@")
		if j < 0 or j == b.length() - 1:
			return _no(WHY_NO_OP)
		return enter_site(b.left(j), int(b.substr(j + 1)))
	if a == "recruit":
		if paired():
			return _no(WHY_SCREEN, {"screen": c.screen, "rule": "recruit_is_a_reward"})
		if not c.rcand_on or c.crew.size() >= cr.op_classes.size():
			return _no(WHY_CREW_FULL)
		for o in c.rcand:
			if o.cls == b:
				var rc: int = recruit_cost()
				if c.credits < rc:
					return _no(WHY_CREDITS, {"need": rc, "have": c.credits})
				c.credits -= rc
				add_op(b, o)
				refresh_rcand()
				return _ok()
		return _no(WHY_NOT_OFFERED, {"class": b})
	if a == "shop":
		return shop_move(b)
	if a == "arm":
		return armory.move(b)
	if a == "lmerge":
		return merge.move(b)
	return _no(WHY_UNKNOWN, {"move": a})


## Page recruit screen (`recruit:CLASS|skip` then nextStep): no code of the page opens it any more (v39: recruits are
## a map move, `recruit:CLASS`), so every move there is refused with the reason (DECISIONS slice S7 part 2).
func _recruit_move(a: String, _b: String) -> Dictionary:
	return _no(WHY_SCREEN, {"screen": c.screen, "rule": "never_opened", "move": a})


# ---------------------------------------------------------------- the map shop (page shopMove on the map)

## Page `shopWhy(C, w, id)` for the map items (heat, net, hq, remove:ID, upgrade:ID); the workshop items go to wsWhy.
func shop_why(w: String, x: String) -> Dictionary:
	if ["slot", "inv", "dev", "repair", "order", "depot", "vault"].has(w):
		return ws_why(w, x)
	match w:
		"heat":
			if c.heat <= 0:
				return _no(WHY_WS, {"rule": "heat_zero"})
			return _lack(K.lv("shopHeat"))
		"net":
			if c.safety_net:
				return _no(WHY_WS, {"rule": "net_ready"})
			return _lack(K.lv("shopNet"))
		"hq":
			if c.hq_hp >= c.hq_max:
				return _no(WHY_WS, {"rule": "hq_full"})
			var aim: Dictionary = cell.repair_why(x)  # PCW1: `hq:W` mends the /root wedge W first
			return aim if not aim.is_empty() else _lack(shop_hq_cost())
		"remove", "upgrade":
			if c.fw_goods:
				return _no(StreetSession.WHY_NOT_OFFERED, {"ware": w})
			var f: Dictionary = c.find_card(int(x)) if x.is_valid_int() else {}
			if f.is_empty():
				return _no(StreetSession.WHY_NO_CARD, {"card": x})
			var o: BOperativeState = f["o"]
			var cd: TakeoverCardState = f["c"]
			if w == "remove":
				if o.deck.size() <= StreetSession.DECK_MIN:
					return _no(StreetSession.WHY_DECK_MIN, {"min": StreetSession.DECK_MIN, "operative": o.cs})
				return _lack(PriceRules.hag(c, PriceRules.remove_price(o, K)))
			if cd.up >= PriceRules.max_up(cd, K):
				return _no(StreetSession.WHY_MAX_UP, {"card": x})
			return _lack(PriceRules.hag(c, PriceRules.upgrade_price(cd, o, K)))
	return _no(WHY_WS, {"rule": "not_an_item", "item": w})


## Page `shopMove(C, b)` on the map: lie low (Heat down), restore the safety net, repair HQ, remove / upgrade a card.
func shop_move(b: String) -> Dictionary:
	var j: int = b.find(":")
	var w: String = b if j < 0 else b.left(j)
	var x: String = "" if j < 0 else b.substr(j + 1)
	if ["slot", "inv", "dev", "repair", "order", "depot", "vault"].has(w):
		return ws_move(b)
	var why: Dictionary = shop_why(w, x)
	if not why.is_empty():
		return why
	match w:
		"heat":
			c.credits -= K.lv("shopHeat")
			c.heat = clampi(c.heat - K.lv("shopHeatDown"), 0, K.lv("heatMax"))
		"net":
			c.credits -= K.lv("shopNet")
			c.safety_net = true
		"hq":
			c.credits -= shop_hq_cost()
			cell.repair_aim(x)
			c.hq_hp = mini(c.hq_max, c.hq_hp + K.lv("shopHq"))
		"remove":
			var f: Dictionary = c.find_card(int(x))
			var o: BOperativeState = f["o"]
			c.credits -= PriceRules.hag(c, PriceRules.remove_price(o, K))
			o.bump_use(BOperativeState.USE_REMOVE)
			o.deck.erase(f["c"])
		"upgrade":
			var f: Dictionary = c.find_card(int(x))
			var cd: TakeoverCardState = f["c"]
			c.credits -= PriceRules.hag(c, PriceRules.upgrade_price(cd, f["o"], K))
			PriceRules.bump_up(cd, f["o"])
			cd.up = (1 if cd.up > 0 else 0) + 1
	return _ok()


# ---------------------------------------------------------------- the HQ workshop (ENGINE_ORDER E5)

## SY29 (G2, page `hqPay(C, c, rep, ws)`): the price of an HQ action. BLACK BUDGET: `blackBudgetOff` less, at least 1, on a workshop
## buy (`ws`); HARDLINE: a /root repair (`rep`) costs half, rounded up, after it. Both read `doc_on`, which is false outside scope2.
func hq_pay(cost: int, rep: bool, ws: bool) -> int:
	var p: int = cost
	if cc.scope2 != 0:
		if ws and c.doc_on(BCellDoctrine.PID_BLACK_BUDGET):
			p = maxi(1, p - cc.black_budget_off)
		if rep and c.doc_on(BCellDoctrine.PID_HARDLINE):
			p = int(ceil(float(p) / 2.0))
	return p


## SY29 (page `wsC(C, w)`): the credits workshop buy `w` (inv, dev, depot, vault, repair) costs now.
func ws_cost(w: String) -> int:
	match w:
		"inv":
			return hq_pay(K.lv("buyInv"), false, true)
		"dev":
			return hq_pay(K.lv("buyDevStar"), false, true)
		"depot":
			return hq_pay(K.lv("buyDepot"), false, true)
		"vault":
			return hq_pay(K.lv("buyVault"), false, true)
	return hq_pay(K.lv("repairCost"), true, true)


## SY29 (page `shopHqC(C)`): the safehouse shop's HQ repair; HARDLINE halves it, BLACK BUDGET does not apply (not a workshop buy).
func shop_hq_cost() -> int:
	return hq_pay(K.lv("shopHqCost"), true, false)


## Page `wsSlotCost(C)`: buySlot + buySlotStep x slots bought (SY29: less BLACK BUDGET).
func ws_slot_cost() -> int:
	return hq_pay(K.lv("buySlot") + K.lv("buySlotStep") * int(c.up["slotsBought"]), false, true)


## Page `wsOrderCost(st)`: round(orderCost x orderStarMul ^ (star - 1)). `priced` (page: a C is passed): the workshop's own order,
## less BLACK BUDGET; the raid shop's order price is not an HQ action.
func ws_order_cost(st: int, priced: bool = false) -> int:
	var p: int = ProtoNum.js_round(float(K.lever("orderCost")) * pow(float(K.lever("orderStarMul")), maxi(1, st) - 1))
	return hq_pay(p, false, true) if priced else p


func _lack(cost: int) -> Dictionary:
	return {} if c.credits >= cost else _no(WHY_CREDITS, {"need": cost, "have": c.credits})


## Page `wsWhy(C, w, x)`: {} = the workshop buy is legal.
func ws_why(w: String, x: String) -> Dictionary:
	if old_raid_out and WS_OLD_RAID.has(w):
		return _no(WHY_WS, {"rule": RULE_OLD_RAID, "item": w})
	var u: Dictionary = c.up
	match w:
		"slot":
			var o: BOperativeState = c.op(int(x)) if x.is_valid_int() else null
			if o == null:
				return _no(WHY_NO_OP)
			if int((u["slots"] as Dictionary).get(o.id, 0)) >= K.lv("buySlotMax"):
				return _no(WHY_WS, {"rule": "slot_max"})
			return _lack(ws_slot_cost())
		"inv":
			return _no(WHY_WS, {"rule": "inv_max"}) if int(u["inv"]) >= K.lv("buyInvMax") else _lack(ws_cost("inv"))
		"dev":
			var k: String = x.to_upper()
			if not RK.devices.has(k) or not cr.workshop_devices.has(k):
				return _no(WHY_WS, {"rule": "no_device", "kind": k})
			return _no(WHY_WS, {"rule": "star2_already"}) if (u["dev"] as Dictionary).has(k) else _lack(ws_cost("dev"))
		"repair":
			if c.hq_hp >= c.hq_max:
				return _no(WHY_WS, {"rule": "hq_full"})
			var aim: Dictionary = cell.repair_why(x)  # PCW1: `repair:W` mends the /root wedge W the player picked
			return aim if not aim.is_empty() else _lack(ws_cost("repair"))
		"depot":
			return _no(WHY_WS, {"rule": "depot_max"}) if int(u["depot"]) >= K.lv("depotMax") else _lack(ws_cost("depot"))
		"vault":
			return _no(WHY_WS, {"rule": "vault_built"}) if int(u["vault"]) >= K.lv("vaultMax") else _lack(ws_cost("vault"))
		"order":
			if u.get("order") is Dictionary and not (u["order"] as Dictionary).is_empty():
				return _no(WHY_WS, {"rule": "order_waiting", "order": u["order"]})
			var p: Dictionary = ws_order_parse(x)
			if not orderable(String(p["k"])):
				return _no(WHY_WS, {"rule": "not_orderable", "weapon": p["k"]})
			if int(p["st"]) < 1 or int(p["st"]) > K.lv("orderStarMax"):
				return _no(WHY_WS, {"rule": "order_star", "most": K.lv("orderStarMax")})
			return _lack(ws_order_cost(int(p["st"]), true))
	return _no(WHY_WS, {"rule": "not_an_item", "item": w})


## Page `wsParse` for `ws:order:KEY[:STAR]`: the weapon key (an id or a display name, any case) and the star (1).
func ws_order_parse(x: String) -> Dictionary:
	var q: PackedStringArray = x.split(":")
	var k: String = q[0].to_upper() if q.size() > 0 else ""
	if not RK.weapons.has(k):
		for wk in RK.weapons:
			if (RK.weapons[wk] as BWeaponData).display_name.to_upper() == k:
				k = wk
	var st: int = 1 if q.size() < 2 or q[1] == "" else (int(q[1]) if q[1].is_valid_int() else -1)
	return {"k": k, "st": st}


## A weapon the workshop can order: not rare, unless a relic in the kit opens that rare weapon in the raid shop.
func orderable(k: String) -> bool:
	if not RK.weapons.has(k):
		return false
	if (RK.weapons[k] as BWeaponData).n6 and cc.weapon_c6 == 0:  # SY24 (C6, page ws order): the eight new weapons need the campaign lever
		return false
	if (RK.weapons[k] as BWeaponData).n6b and cc.weapon_c6b == 0:  # SY33 (C6b): the pod and the marker need their campaign lever
		return false
	if not (RK.weapons[k] as BWeaponData).rare:
		return true
	var R: Dictionary = RK.raid_rules().relic_effects
	for rel in R:
		if c.kit.has(rel) and String((R[rel] as Dictionary).get("shop_weapon", "")) == k:
			return true
	return false


## Page `wsMove(C, b)`: one workshop buy (a weapon order is delivered at the next raid's deploy).
func ws_move(b: String) -> Dictionary:
	var j: int = b.find(":")
	var w: String = b if j < 0 else b.left(j)
	var x: String = "" if j < 0 else b.substr(j + 1)
	var why: Dictionary = ws_why(w, x)
	if not why.is_empty():
		return why
	var u: Dictionary = c.up
	var cost: int = 0
	match w:
		"slot":
			cost = ws_slot_cost()
			var id: int = int(x)
			(u["slots"] as Dictionary)[id] = int((u["slots"] as Dictionary).get(id, 0)) + 1
			u["slotsBought"] = int(u["slotsBought"]) + 1
		"inv":
			cost = ws_cost("inv")
			u["inv"] = int(u["inv"]) + 1
		"dev":
			cost = ws_cost("dev")
			(u["dev"] as Dictionary)[x.to_upper()] = true
		"repair":
			cost = ws_cost("repair")
			cell.repair_aim(x)
			c.hq_hp = mini(c.hq_max, c.hq_hp + K.lv("repairAmt"))
		"depot":
			cost = ws_cost("depot")
			u["depot"] = int(u["depot"]) + 1
		"vault":
			cost = ws_cost("vault")
			u["vault"] = int(u["vault"]) + 1
		"order":
			var p: Dictionary = ws_order_parse(x)
			cost = ws_order_cost(int(p["st"]), true)
			u["order"] = {"k": p["k"], "st": p["st"]}
	c.credits -= cost
	(u["buys"] as Dictionary)[w] = int((u["buys"] as Dictionary)[w]) + 1
	return _ok()


# ---------------------------------------------------------------- stations (ENGINE_ORDER F)

## Page `stn(C)`: every operative has a station (HQ by default), stations of operatives gone are dropped, the pin
## and the regroup list forget them.
func stn() -> void:
	if c.stn_n.is_empty():
		for k in ["moveHeat", "moveCr", "moveFree", "advance", "evac", "remote", "launch", "fallback"]:
			c.stn_n[k] = 0
	var ids: Dictionary = {}
	for o in c.crew:
		ids[o.id] = true
		if not c.stn_at.has(o.id):
			c.stn_at[o.id] = BCampaignState.HQ
	for k in c.stn_at.keys():
		if not ids.has(k):
			c.stn_at.erase(k)
	if c.stn_last >= 0 and not ids.has(c.stn_last):
		c.stn_last = -1
	var keep: Array[int] = []
	for id in c.stn_regroup:
		if ids.has(id):
			keep.append(id)
	c.stn_regroup = keep


## Page `siteState(C, s)`: the Corp HQ is open once hacksNeeded hacks are extracted.
func site_state(s: Dictionary) -> String:
	if String(s["id"]) == BCampaignState.HQ:
		if String(s["state"]) == "claimed":
			return "claimed"
		return "open" if c.hacks.size() >= K.lv("hacksNeeded") else "locked"
	return String(s["state"])


## Page `nbrIds(C, st)`: our HQ is next to every tier 1 site; a site is next to the sites one column or one row away;
## a tier 3 site is next to the Corp HQ.
func nbr_ids(st: String) -> Array:
	var out: Array = []
	if st == BCampaignState.HQ:
		for s in c.sites:
			if int(s["col"]) == 1:
				out.append(s["id"])
		return out
	var a: Dictionary = c.site(st)
	if a.is_empty() or String(a["id"]) == BCampaignState.HQ:
		return out
	for s in c.sites:
		if String(s["id"]) == BCampaignState.HQ:
			continue
		var dc: int = absi(int(s["col"]) - int(a["col"]))
		var dr: int = absi(int(s["row"]) - int(a["row"]))
		if (dc == 1 and dr == 0) or (dc == 0 and dr == 1):
			out.append(s["id"])
	if int(a["col"]) == TIERS:
		out.append(BCampaignState.HQ)
	return out


## Page `claimedIds(C)`: claimed sites, sorted by id.
func claimed_ids() -> Array:
	var out: Array = []
	for s in c.sites:
		if String(s["state"]) == "claimed" and String(s["id"]) != BCampaignState.HQ:
			out.append(String(s["id"]))
	IdSort.sort_ids(out)
	return out


## Page `reachInfo(C, op, s)`: {ok, remote, heat} or {ok: false, why}.
func reach_info(o: BOperativeState, s: Dictionary) -> Dictionary:
	if not stationing():
		return {"ok": true, "remote": false, "heat": 0}
	var st: String = c.station_of(o.id)
	if cc.scope2 != 0 and st != BCampaignState.HQ:  # SY29 (G2, page reachInfo): a disabled site launches nothing without SCORCHED EARTH
		var at: Dictionary = c.site(st)
		if not at.is_empty() and String(at["state"]) == "taken" and not c.doc_on(BCellDoctrine.PID_SCORCHED):
			return {"ok": false, "why": WHY_REACH, "site": s["id"], "from": st, "op": o.cs, "rule": "disabled_site"}
	if nbr_ids(st).has(s["id"]):
		return {"ok": true, "remote": false, "heat": 0}
	if st == BCampaignState.HQ and K.lv("remoteReach") == 1:
		# remoteReach 1 (default since v45, designer 2026-11-16 option c): a cell at HQ runs only the sites next to HQ
		return {"ok": false, "why": WHY_REACH, "site": s["id"], "from": st, "op": o.cs, "rule": "remote_reach"}
	if st == BCampaignState.HQ:
		for id in claimed_ids():
			if nbr_ids(id).has(s["id"]):
				return {"ok": true, "remote": true, "heat": 0 if c.ghost_go() else K.lv("remoteHeat")}
		return {"ok": false, "why": WHY_REACH, "site": s["id"], "from": st}
	return {"ok": false, "why": WHY_REACH, "site": s["id"], "from": st, "op": o.cs}


## Page `siteWhy(C, id, opId)`: {} = the launch is legal.
func site_why(id: String, op_id: int) -> Dictionary:
	var s: Dictionary = c.site(id)
	if s.is_empty():
		return _no(WHY_NO_SITE, {"site": id})
	var st: String = site_state(s)
	if st == "locked":
		return _no(WHY_LOCKED, {"site": id})
	if st == "claimed":
		return _no(WHY_CLAIMED, {"site": id})
	var o: BOperativeState = c.op(op_id)
	if o == null:
		return _no(WHY_NO_OP, {"op": op_id})
	var ri: Dictionary = reach_info(o, s)
	if not bool(ri["ok"]):
		return ri
	return {}


## Page `occupants(C, id)`.
func occupants(id: String) -> Array[BOperativeState]:
	var out: Array[BOperativeState] = []
	for o in c.crew:
		if c.station_of(o.id) == id:
			out.append(o)
	return out


## Page `runnable` / `noRun(C)`: no operative can launch at any open or taken site.
func no_run() -> bool:
	for s in c.sites:
		var st: String = site_state(s)
		if st != "open" and st != "taken":
			continue
		for o in c.crew:
			if bool(reach_info(o, s)["ok"]):
				return false
	return true


## Page `pinOf(C, o)`: "" = not pinned, else the pin rule that holds the operative.
func pin_of(o: BOperativeState) -> String:
	if not stationing():
		return ""
	stn()
	var r: int = K.lv("pinRule")
	if r == 0:
		return "" if c.stn_regroup.has(o.id) else "locked_cells"
	if (r == 2 or r == 3) and c.stn_last == o.id:
		return "last_runner"
	return ""


## Page `moveFree(C, o)`: pinRule 0 and 2 move for free.
func move_free() -> bool:
	return K.lv("pinRule") == 0 or K.lv("pinRule") == 2 or c.doc_on(BCellDoctrine.PID_ENTRENCH)  # SY29 (G2): ENTRENCH


## Page `restPrice(C).cr`: restationCost + restationStep x paid moves since the last raid.
func restation_credits() -> int:
	stn()
	return K.lv("restationCost") + K.lv("restationStep") * c.stn_paid


## Page `stationWhy(C, op, dest, pay)`: {} = legal.
func station_why(o: BOperativeState, dest: String, pay: String) -> Dictionary:
	if not stationing():
		return _no(WHY_STATION, {"rule": "off"})
	if c.screen != BCampaignState.SCREEN_MAP or not c.adv.is_empty() or c.street != null:
		return _no(WHY_STATION, {"rule": "map_only"})
	if o == null:
		return _no(WHY_NO_OP)
	var cur: String = c.station_of(o.id)
	if dest == cur:
		return _no(WHY_STATION, {"rule": "already_there"})
	if dest != BCampaignState.HQ:
		var s: Dictionary = c.site(dest)
		if s.is_empty() or String(s["id"]) == BCampaignState.HQ:
			return _no(WHY_NO_SITE, {"site": dest})
		if String(s["state"]) != "claimed":
			return _no(WHY_STATION, {"rule": "not_claimed"})
		if occupants(dest).size() >= K.lv("stationCap"):
			return _no(WHY_STATION, {"rule": "full"})
	if dest == BCampaignState.HQ and no_run():
		return {} if pay == "free" else _no(WHY_STATION, {"rule": "fallback_is_free"})
	var pin: String = pin_of(o)
	if pin != "":
		return _no(WHY_STATION, {"rule": "pinned", "pin": pin})
	if move_free():
		return {} if pay == "free" else _no(WHY_STATION, {"rule": "free_move"})
	if pay == "heat":
		return {}
	if pay == "cr":
		var p: int = restation_credits()
		return {} if c.credits >= p else _no(WHY_CREDITS, {"need": p, "have": c.credits})
	return _no(WHY_STATION, {"rule": "pick_price"})


## Page `stationMove(C, b)`: `OPID@DEST:heat|cr|free`.
func station_move(b: String) -> Dictionary:
	var rx := RegEx.create_from_string("^(\\d+)@(HQ|[A-H]\\d):(heat|cr|free)$")
	var mt: RegExMatch = rx.search(b)
	if mt == null:
		return _no(WHY_STATION, {"rule": "syntax"})
	var o: BOperativeState = c.op(int(mt.get_string(1)))
	var dest: String = mt.get_string(2)
	var pay: String = mt.get_string(3)
	var why: Dictionary = station_why(o, dest, pay)
	if not why.is_empty():
		return why
	stn()
	var key: String = "moveHeat" if pay == "heat" else ("moveCr" if pay == "cr" else "moveFree")
	c.stn_n[key] = int(c.stn_n[key]) + 1
	if pay == "free":
		var i: int = c.stn_regroup.find(o.id)
		if i >= 0 and K.lv("pinRule") == 0:
			c.stn_regroup.remove_at(i)
	elif pay == "heat":
		c.stn_paid += 1
		heat_add(K.lv("restationHeat"))
	else:
		var p: int = restation_credits()
		c.stn_paid += 1
		c.credits -= p
	c.stn_at[o.id] = dest
	maybe_raid()
	return _ok()


## Page `advanceMove(C, b)`: after a won street the runner stays or moves into the site just taken (free).
func advance_move(b: String) -> Dictionary:
	if c.adv.is_empty() or (b != "yes" and b != "no"):
		return _no(WHY_NO_ADVANCE)
	var o: BOperativeState = c.op(int(c.adv["op"]))
	stn()
	if b == "yes":
		if o == null:
			return _no(WHY_NO_OP)
		var s: Dictionary = c.site(String(c.adv["site"]))
		if s.is_empty() or String(s["state"]) != "claimed" or occupants(String(s["id"])).size() >= K.lv("stationCap"):
			return _no(WHY_STATION, {"rule": "full"})
		c.stn_at[o.id] = String(s["id"])
		c.stn_n["advance"] = int(c.stn_n["advance"]) + 1
	c.adv = {}
	maybe_raid()
	return _ok()


# ---------------------------------------------------------------- a netrun at a site (ENGINE_ORDER D)

## Page `enterSite(C, id, opId)`: the launch (station counters, remote Heat), the district visit and the street.
func enter_site(id: String, op_id: int) -> Dictionary:
	if c.screen != BCampaignState.SCREEN_MAP:
		return _no(WHY_SCREEN)
	if not c.adv.is_empty():
		return _no(WHY_ADVANCE)
	var why: Dictionary = site_why(id, op_id)
	if not why.is_empty():
		return why
	var s: Dictionary = c.site(id)
	var o: BOperativeState = c.op(op_id)
	c.ghost_start(cc.scope2 != 0 and cell.on())  # SY29 (G2, page ghostStart)
	if stationing():
		stn()
		var ri: Dictionary = reach_info(o, s)
		var from: String = c.station_of(o.id)
		c.stn_last = o.id
		c.stn_regroup.clear()
		c.stn_n["launch"] = int(c.stn_n["launch"]) + 1
		if bool(ri["remote"]):
			c.stn_n["remote"] = int(c.stn_n["remote"]) + 1
		if from != BCampaignState.HQ:
			c.stn_launches[from] = int(c.stn_launches.get(from, 0)) + 1
		if bool(ri["remote"]):
			heat_add(int(ri["heat"]))
	s["tries"] = int(s["tries"]) + 1
	var is_hq: bool = String(s["id"]) == BCampaignState.HQ
	if is_hq and c.hq_heat < 0:
		c.hq_heat = c.heat
	var reclaim: bool = String(s["state"]) == "taken"
	var st: int = int(s["tier"])
	if reclaim and bool(s["retook"]):
		st = maxi(1, st - RK.cfg.reclaim_ease)
	c.district = {"site": s["id"], "st": st, "name": s["name"], "seed": s["seed"], "streetNo": int(s["tries"]) - 1, "boss": is_hq, "reclaim": reclaim}
	c.offer = null
	if is_hq and not c.fw_goods and c.hacks.has(StreetSession.hack_of(StreetSession.HACK_POWER)):
		for k in RewardRules.roll_powers(c, K.lv("hackPower"), K):
			o.deck.append(TakeoverCardState.make(c.uid, k, 0))
			c.uid += 1
	return start_street(o)


## Page `startStreet` / `newRun`: the street generated from the run seed, run health, the runner.
func start_street(o: BOperativeState) -> Dictionary:
	var d := StreetState.new()
	d.d_st = int(c.district["st"])
	d.d_seed = int(c.district["seed"])
	d.street_no = int(c.district["streetNo"])
	d.boss = bool(c.district["boss"])
	d.reclaim = bool(c.district["reclaim"])
	d.patrol = false
	d.site_id = String(c.district["site"])
	d.name = String(c.district["name"])
	ss = StreetSession.make(c, K)
	ss.fw_seam = fw_seam
	ss.RK = RK
	ss.netrun_fight = netrun_fight  # FWB9
	ss.cell = cell  # SY31 (G4): the boss that pays a doctrine pick
	ss.street_ord = streets_started  # FWB38: the street's number, for the rack it ends in
	ss.elite_hp = first_elite_hp if streets_started == 0 else 0
	streets_started += 1
	var snap: Dictionary = {"district": {"boss": d.boss, "reclaim": d.reclaim}, "heat": c.heat, "hacks": Array(c.hacks)}
	var opt: Dictionary = StreetSession.gen_options(snap, K)
	if not d.boss:
		opt["dom"] = RewardRules.dom_builds(o.deck, K)
	ss.start(d, o.id, opt)
	c.fighter = 0
	c.screen = BCampaignState.SCREEN_NETRUN
	if c.doc_on(BCellDoctrine.PID_SUPPLY_LINES):  # SY29 (G2, page startStreet): SUPPLY LINES opens a payload page first
		ss.supply_offer(o)
	elif guided_first and not guided_done and fw_perks():  # FWB36: the first street only, the four-wedge fight only
		guided_done = true
		ss.start_guided(plain_start)
	return _ok()


## The street ended (StreetSession.over): a cleared street adds its clear Heat, then the claim, the advance choice
## and the return to the city (page nextFloor -> streetOver).
func _after_street(kind: String) -> void:
	var s: Dictionary = c.site(String(c.district.get("site", "")))
	var R: StreetState = c.street
	if kind == StreetSession.OVER_CLEARED and not s.is_empty():
		heat_add(clear_heat(s))
	if R != null and R.done and not R.dead and not s.is_empty():
		claim_site(s, R)
	var won: bool = R != null and R.done and not R.dead and not s.is_empty() and String(s["id"]) != BCampaignState.HQ \
		and String(s["state"]) == "claimed" and c.op(R.op) != null
	# PRS1 (HQ9): a claimed netrun ends on its reward page; the raid queue waits until it is settled
	var rewarded: bool = paired() and R != null and R.done and not R.dead and not s.is_empty() and String(s["id"]) != BCampaignState.HQ
	if rewarded:
		if cell.on():
			levels.won()
		RaidBGains.won_site(self, int(s["tier"]))
		cell.after_netrun([R.op])  # PCW1: the netrun count (milestones) and the benched operatives' BENCH talents (SY28d: the runner took part)
	if won and stationing():
		to_city(true)
		c.adv = {"op": R.op, "site": s["id"]}
		if rewarded:
			_open_nr()
		return
	if rewarded:
		to_city(true)
		_open_nr()
		return
	to_city(false)


# ---------------------------------------------------------------- the netrun-complete reward (PRS1, HQ9)

## Opens the reward page when the offer is not empty; otherwise the raid queue runs as it would have.
func _open_nr() -> void:
	roll_netrun_reward()
	var done_site: Dictionary = c.site(String(c.district.get("site", "")))
	if not done_site.is_empty():
		archive.add_report(String(done_site["id"]), String(done_site.get("name", "")))  # PHB1: the stolen document is kept
	if not c.nr.is_empty():
		c.screen = BCampaignState.SCREEN_NRWARD
	elif c.adv.is_empty():
		maybe_raid()


## The default offer rule (designer to confirm): up to `reward_offer_n` entries, each from a different pool of
## `reward_pools` (op, imp, impup, wpn, upg; never a single sticker), the pools' picks drawn on the campaign stream, the pools in
## the config's fixed order, then the entries shuffled on that stream and cut to the offer size. A pool with nothing to offer
## adds none. Every price is the game's own price rule; an entry you cannot afford is shown and refused on the take.
func roll_netrun_reward() -> void:
	var entries: Array = []
	for pool in sc.reward_pools:
		if old_raid_out and pool == POOL_WEAPON:
			continue
		var e: Dictionary = _nr_entry(String(pool))
		if not e.is_empty():
			entries.append(e)
	c.rng.shuffle(entries)
	c.nr.clear()
	var cut: Array = entries.slice(0, sc.reward_offer_n)
	# PRS2: the offer always holds an operative: when the cut dropped it, it takes the last place (no tier scaling)
	var op_e: Variant = null
	for e in entries:
		if String((e as Dictionary)["kind"]) == "op":
			op_e = e
	if op_e != null and not cut.has(op_e):
		cut[cut.size() - 1] = op_e
	for e in cut:
		c.nr.append(e)
	if plain_start:
		_within_reach()


## One of the stolen goods at least costs no more than the cell has: when all are dearer, the cheapest (the first of them) goes for what there is. Somebody
## new is no goods, unless there is nothing else.
func _within_reach() -> void:
	var goods: Array = c.nr.filter(func(e: Dictionary) -> bool: return String(e["kind"]) != "op")
	if goods.is_empty():
		goods = c.nr
	var least: Dictionary = {}
	for e: Dictionary in goods:
		if least.is_empty() or int(e["price"]) < int(least["price"]):
			least = e
	if not least.is_empty() and int(least["price"]) > c.credits:
		least["price"] = maxi(c.credits, 0)


func _nr_entry(pool: String) -> Dictionary:
	match pool:
		"op":
			# PRS2 (designer 2026-11-26): an operative is always offered, even on a full roster (the take then asks to sell one);
			# a class not in the cell first, else any class (the cell may hold two of a class)
			var rest: PackedStringArray = PackedStringArray()
			for k in cr.op_classes:
				if not c.ops.has(k):
					rest.append(k)
			if rest.is_empty():
				rest = cr.op_classes
			var pk: String = String(c.rng.pick(Array(rest)))
			var rolls: Array[BOperativeState] = roll_set(PackedStringArray([pk]))
			return {"kind": "op", "id": pk, "price": recruit_cost(), "roll": rolls[0]}
		"imp":
			var got: PackedStringArray = RewardRules.roll_imps(c, 1, K)
			return {} if got.is_empty() else {"kind": "imp", "id": got[0], "price": PriceRules.hag(c, PriceRules.implant_price(got[0], K))}
		"impup":
			if c.fw_goods:  # no fight reads an implant's upgrade
				return {}
			var held: Array = []
			for k in c.imps:
				if not c.imp_up.has(k):
					held.append(k)
			IdSort.sort_ids(held)
			if held.is_empty():
				return {}
			return {"kind": "impup", "id": String(c.rng.pick(held)), "price": PriceRules.hag(c, PriceRules.implant_up_price(c, K))}
		"wpn":
			if c.up.get("order") is Dictionary and not (c.up["order"] as Dictionary).is_empty():
				return {}
			var pool_w: Array = []
			for k in RK.rules.weapon_order:
				if orderable(String(k)):
					pool_w.append(String(k))
			if pool_w.is_empty():
				return {}
			var w: String = String(c.rng.pick(pool_w))
			return {"kind": "wpn", "id": w, "price": ws_order_cost(1)}
		"upg":
			var items: Array = []
			for it in sc.reward_upgrades:
				var item: String = String(it)
				if old_raid_out and WS_OLD_RAID.has(item):
					continue
				if item == "slot":
					for o in c.crew:
						var arg: String = "slot:%d" % o.id
						if ws_why("slot", str(o.id)).get("why", "") != WHY_WS:
							items.append(arg)
				elif ws_why(item, "").get("why", "") != WHY_WS:
					items.append(item)
			if items.is_empty():
				return {}
			var pick: String = String(c.rng.pick(items))
			var j: int = pick.find(":")
			var w2: String = pick if j < 0 else pick.left(j)
			var x2: String = "" if j < 0 else pick.substr(j + 1)
			return {"kind": "upg", "id": pick, "price": _ws_price(w2, x2)}
	return {}


## The credits workshop item `w` (arg `x`) costs now.
func _ws_price(w: String, x: String) -> int:
	match w:
		"slot":
			return ws_slot_cost()
		"inv", "depot", "vault", "repair", "dev":
			return ws_cost(w)
	return 0


## The reward page's moves: `nr:take:N` (offer N, 0-based) and `nr:skip`. Either settles the page.
func _nr_move(a: String, b: String) -> Dictionary:
	if a == "sell" or a == "bench" or a == "field":
		return crew_move(a, b)  # PRS2: sell an operative to make room without leaving the page
	if a != "nr":
		return _no(WHY_UNKNOWN, {"move": a})
	if b == "skip":
		_close_nr()
		return _ok()
	if b.begins_with("take:") and b.substr(5).is_valid_int():
		var i: int = int(b.substr(5))
		if i < 0 or i >= c.nr.size():
			return _no(WHY_NOT_OFFERED, {"index": i})
		var e: Dictionary = c.nr[i]
		var price: int = int(e["price"])
		if c.credits < price:
			return _no(WHY_CREDITS, {"need": price, "have": c.credits})
		match String(e["kind"]):
			"op":
				if c.crew.size() >= roster_cap():
					return _no(WHY_CREW_FULL, {"rule": "sell_or_skip", "cap": roster_cap()})
				c.credits -= price
				add_op(String(e["id"]), e["roll"])
			"imp":
				c.credits -= price
				give_imp(String(e["id"]))
			"impup":
				c.credits -= price
				c.imp_up.append(String(e["id"]))
			"wpn":
				var r: Dictionary = ws_move("order:%s" % String(e["id"]))
				if not bool(r["ok"]):
					return r
			"upg":
				var own: int = _ws_price(String(e["id"]).get_slice(":", 0), "")
				c.credits += maxi(own - price, 0)  # the workshop takes its own price; the page may ask less
				var r2: Dictionary = ws_move(String(e["id"]))
				if not bool(r2["ok"]):
					c.credits -= maxi(own - price, 0)
					return r2
		_close_nr()
		return _ok()
	return _no(WHY_UNKNOWN, {"move": "nr:" + b})


func _close_nr() -> void:
	c.nr.clear()
	c.screen = BCampaignState.SCREEN_MAP
	if c.adv.is_empty():
		maybe_raid()


## Page `clearHeat(C, s)`: heatWin, + heatHack at a tier 3 site not taken back, - heatScrub at an open Heat objective.
func clear_heat(s: Dictionary) -> int:
	var ghost: bool = c.ghost_on()  # SY29 (G2, page clearHeatItems): inside GHOST PROTOCOL's netrun the positive items are 0
	var h: int = 0 if ghost else K.lv("heatWin")
	if int(s["tier"]) == TIERS and String(s["state"]) != "taken":
		h += 0 if ghost else K.lv("heatHack")
	if bool(s["heatObj"]) and site_state(s) == "open":
		h -= K.lv("heatScrub")
	return h


## Page `claimSite(C, s)`: claimed (claim order), assets from the street's banked fights (or the lost assets on a
## reclaim), the next tier of the chain opens, a tier 3 site gives its hack.
func claim_site(s: Dictionary, R: StreetState) -> void:
	if String(s["id"]) == BCampaignState.HQ:
		return
	var re: bool = String(s["state"]) == "taken"
	s["state"] = "claimed"
	c.claim_seq += 1
	s["claimedAt"] = c.claim_seq
	s["cleared"] = true
	s["retook"] = false
	if re:
		s["assets"] = s["lostAssets"] if s["lostAssets"] != null else {}
		s["lostAssets"] = null
		return
	var t: Dictionary = {}
	for f in R.d_fights:
		for k in K.street_rules.asset_keys:
			if int((f as Dictionary).get(k, 0)) != 0:
				t[k] = int(t.get(k, 0)) + int(f[k])
	var cap: int = K.street_rules.asset_cap
	var a: Dictionary = {}
	for k in K.street_rules.asset_keys:
		if int(t.get(k, 0)) != 0:
			a[k] = mini(cap, int(floor(float(t[k]) / maxi(1, K.lv("segPerAsset")))))
	var units: int = K.lv("siteUnits%d" % int(s["tier"]))
	a[s["kind"]] = mini(cap, int(a.get(s["kind"], 0)) + (units if units != 0 else 1))
	s["assets"] = a
	for nx in c.sites:
		if int(nx["chain"]) == int(s["chain"]) and int(nx["tier"]) == int(s["tier"]) + 1 and String(nx["state"]) == "locked":
			nx["state"] = "open"
	if s["hack"] != null:
		var hid: String = String((cr.hacks[int(s["hack"])] as Dictionary)["id"])
		if not c.hacks.has(hid):
			c.hacks.append(hid)


## Page `toCity(C, noRaid)`: back to the map, a fresh recruit pool, a queued raid starts.
func to_city(no_raid: bool) -> void:
	if armory.on():
		armory.prune()
	c.district = {}
	if cc.scope2 != 0:  # SY29 (G2, page toCity): GHOST PROTOCOL's netrun ends when the city is reached
		c.ghost_live = 0
	c.street = null
	c.fighter = 0
	c.screen = BCampaignState.SCREEN_MAP
	c.offer = null
	ss = null
	refresh_rcand()
	if not no_raid:
		maybe_raid()


# ---------------------------------------------------------------- Heat and raids (ENGINE_ORDER C)

## Page `heatAdd(C, n)`: Heat within 0..heatMax; a raise across a raid mark not fired yet queues that raid.
func heat_add(n: int) -> void:
	var h0: int = c.heat
	c.heat = clampi(h0 + n, 0, K.lv("heatMax"))
	if n <= 0:
		return
	for lever in cr.heat_mark_levers:
		var t: int = K.lv(lever)
		if h0 < t and c.heat >= t and not c.fired.has(t):
			c.fired.append(t)
			c.raid_q.append(t)


## Page `maybeRaid(C)`: a queued raid starts unless the campaign is over, a raid or an advance choice is pending, or
## a street runs (raidWaitStreet).
func maybe_raid() -> bool:
	# SY34 (page maybeRaid): a pending boss retry raid starts after any raid already queued, never inside a street or an advance choice
	if c.raid_q.is_empty() and bool(c.boss_retry.get("pend", false)) and c.screen != BCampaignState.SCREEN_END and c.rctx.is_empty() \
			and c.adv.is_empty() and c.street == null:
		begin_retry()
		return true
	if c.raid_q.is_empty() or c.screen == BCampaignState.SCREEN_END or not c.rctx.is_empty() or not c.adv.is_empty():
		return false
	if c.street != null and K.lv("raidWaitStreet") != 0:
		return false
	var thr: int = c.raid_q[0]
	c.raid_q.remove_at(0)
	raid.begin_raid(thr)
	return true


## Page `beginRetry(C)` (SY34): the Heat 100 raid on our HQ (the existing builder, the route forced to the HQ). Heat reads heatPurge for its
## length (heat0 keeps the old value; BCampaignRaid.after_done puts it back), and the raid context says `retry` = the boss fights lost.
func begin_retry() -> void:
	var b: Dictionary = c.boss_retry
	b["pend"] = false
	b["heat0"] = c.heat
	var thr: int = K.lv("heatPurge")
	if c.heat < thr:
		c.heat = thr
	b["go"] = true
	raid.begin_raid(thr)
	b["go"] = false
	c.rctx["name"] = "RETRY RAID (Heat %d, boss attempt %d next)" % [thr, int(b["n"]) + 1]


# ---------------------------------------------------------------- digest

## The golden campaign digest (data/golden/README "Campaign digest"; replay_golden.js campDigest + otherDigest).
func digest() -> Dictionary:
	var imps: Array = Array(c.imps)
	IdSort.sort_ids(imps)
	var crew: Array = []
	for o in c.crew:
		var entry: Dictionary = {"cs": o.cs, "cls": o.cls, "lv": o.lv, "xp": o.xp, "traits": Array(o.traits), "tal": Array(o.tal), "deck": o.deck_hash()}
		if wheel_on():  # V54: the page digest carries the wheel "core|seg0,...,seg8" when the wheel is on (an operative not yet given one reads as its adopted wheel, what BCampaignRaid.wheel_of would set; a digest never mutates)
			var w: Dictionary = o.wheel if not o.wheel.is_empty() else TalentWheel.adopt(Array(o.tal))
			entry["wheel"] = "%s|%s" % [w.get("core", ""), ",".join(PackedStringArray(w.get("seg", [])))]
		crew.append(entry)
	var sp: PackedStringArray = PackedStringArray()
	for s in c.sites:
		sp.append("%s:%s:%d" % [s["id"], s["state"], int(s["takenCount"])])
	var at: Dictionary = {}
	for k in c.stn_at.keys():
		at[str(k)] = c.stn_at[k]
	var la: Dictionary = {}
	for k in c.stn_launches.keys():
		la[String(k)] = c.stn_launches[k]
	var rg: Array = Array(c.stn_regroup).duplicate()  # a copy: the digest sorts it and must not reorder the state
	IdSort.sort_ids(rg)
	var kit: Dictionary = {}
	for k in c.kit.keys():
		kit[String(k)] = c.kit[k]
	var out: Dictionary = {"screen": c.screen, "heat": c.heat, "hq": [c.hq_hp, c.hq_max], "credits": c.credits, "step": c.step,
		"result": c.result if c.result != "" else null, "end_kind": c.end_kind if c.end_kind != "" else null, "safety_net": c.safety_net,
		"imps": imps, "hacks": Array(c.hacks), "kit": kit, "ops_unlocked": Array(c.ops), "lost_ops": Array(c.lost_ops), "crew": crew,
		"sites": ",".join(sp), "fights_n": c.fights.size(), "raids_n": c.raids.size(), "moves": c.moves,
		"stations": {"at": at, "last": c.stn_last if c.stn_last >= 0 else null, "paid": c.stn_paid, "launches": la, "regroup": rg,
			"adv": {"op": c.adv["op"], "site": c.adv["site"]} if not c.adv.is_empty() else null, "n": c.stn_n.duplicate()},
		"last": c.last.get("outcome") if not c.last.is_empty() else null}
	if cell.on():  # V53: the page digest carries the cell block when the cell layer is on
		out["cell"] = cell.digest()
		out["levels"] = c.levels
	if old_raid_out:
		out["raid_up"] = [Array(c.raid_b.upgrades), c.raid_wins.owed, Array(c.raid_wins.offer), c.raid_wins.dealt] if c.raid_wins != null else []
	if not c.boss_retry.is_empty():  # SY34: absent until the first boss loss (every golden reads boss1Camp 0)
		var br: Dictionary = c.boss_retry.duplicate()
		out["boss_retry"] = br
	return out
