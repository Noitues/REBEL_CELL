class_name FwStreetAdapter
extends RefCounted
## FWB9 (B4): the one seam between a street run and the four-wedge fight. StreetSession.start_fight asks `wants`; when the
## switch is on it makes an adapter (`start`), routes the fight's moves to `move`, and finish_fight reads `result` in place of
## the Takeover state. Neither fight knows the other: this class reads the street / operative and FwFight's public API only.
## Mapping (seam spec, OVERNIGHT defaults logged in DECISIONS 2026-12-07 FWB9):
##   - enemy   = FwSeamConfigData table by the node's wheel for a plain fight node (no draw). FWB18: an elite or rack node draws from the
##               elite table instead (the export's `elites`, FwConfigData.elites), and is harder by `elite_integrity_malus` (integrity it starts with, 0 now),
##               `elite_corp_hp_bonus` and `elite_enrage_shift` (the fight's v22 inputs, 0 now).
##   - family  = the family of the operative's signature (its wheel2 core). FWB14 (G2): every operative is drafted with one; an operative
##               that holds none (a campaign without wheel2) gets the drafted one by the same seeded rule (FwSignatureDraft), so there
##               is no class fallback. Deck = the config starter + the family signature card + one card per CROSS-TRAINED sticker (the
##               operative's Takeover deck has no four-wedge cards).
##   - seed    = the street fight's own seed (ProtoRng.fight_seed_of, from the run seed; the campaign stream does not move).
##   - integrity (INTEGRITY BLOCK) = run health scaled to FwSeamConfigData.integrity_scale (FWB14, G3: 15), rounded up (`integrity_in`); after the fight the run
##               health drops to the integrity left, scaled back and rounded down (`hp_out`); an unchanged integrity keeps the
##               run health, and integrity_in(hp_out(k)) == k (when max health >= int_hp).
##   - outcome = "won" / "lost" (FwState "win" / "lose"); a lost fight is the street's usual loss (operative lost, payout lost).
## FWB12 (B5b): the operative's build (`loadout`): every wheel2 sticker and implant goes through the generated table
## (FwCampaignMapData) to its FwPerkData row. FIGHT rows -> the fight's `perks` (held once each); CROSS-TRAINED -> a card in the
## deck; DEEP WELL -> `en_bonus` (the energy the street banked, SY35); SECOND HOLSTER -> `holster` = the card the player picked from the
## fight deck (FWB14, G4: `BOperativeState.fw_holster`), the family signature card until one is picked.
## Everything else stays in `unhooked` by reason (the row's state, STACK for a second copy, NO_ROW for an id outside the table,
## OLD_WHEEL for a talent of the pre-wheel2 wheel).
## FWB13 (B5c): the 14 uniques. A unique the operative holds in its deck (Campaign B card id = the unique row's id, e.g. U_BLOCK) joins the fight
## deck as its four-wedge card (`row.card`), plus the card the row says the campaign adds (`adds_card`: GLITCH, one per such unique). The implants
## keep the ORDER THE CELL ACQUIRED THEM (`BCampaignState.imps`, append order; a duplicate id keeps its first place): the fight's perks list
## follows it, so DEAD AIR (a unique whose cost turns the first implant in the list off) switches off the earliest FIGHT implant taken.
## The reward pools still do not offer four-wedge uniques; a unique reaches the deck through the street's own unique offer.
## Credits: the fight's own `cred` (HEADHUNTER, TILL) is what finish_fight pays; the Takeover-side TILL count and g1cr are not.

const MOVE_PREFIX := "fw:"
const MOVE_PLAY := "fw:play:"
const MOVE_SEND := "fw:send"
## FWB37: a bench assist, "fw:assist:<CLASS>@<slot>".
const MOVE_ASSIST := "fw:assist:"
## The street fight screen's move that leaves a finished fight (StreetSession._fight_move).
const MOVE_CONTINUE := "continue"
const SLOT_SEP := "@"
const NO_SLOT := -1
const WON := "won"
const LOST := "lost"
const SEED_MASK := 0x7FFFFFFF

var content: FwContent = null
var state: FwState = null
var enemy_id: String = ""
## FWB36: this is the guided first fight (no reward, the run is untouched).
var guided: bool = false
## FWB37 (engine v26): the tier 3 site ids held when the HQ boss fight began (each switches one ability off) and the benched operatives' classes
## (one assist each, once per fight).
var held_sites: PackedStringArray = PackedStringArray()
var bench: PackedStringArray = PackedStringArray()
var family: String = ""
## Run health and its max when the fight started, and the integrity they became.
var hp_in: int = 0
var max_hp: int = 0
var integ_in: int = 0
## FWB16: the integrity the fight started with (`integ_in` less the elite handicap; equal to it in a plain fight).
var integ_start: int = 0
## The integrity scale the fight was made on (FwSeamConfigData.integrity_scale).
var scale: int = 0
## FWB12: the operative's build as the fight took it (see `loadout`): signature, fallback, perks, holster, en_bonus, adds.
var build: Dictionary = {}
## The operative's talents and implants the fight could not apply, by reason ({reason: ["talent:ID" | "implant:ID", ...]}).
var unhooked: Dictionary = {}


## True when a street fight on node type `node_type` runs on four-wedge under switch `netrun_fight` (FWB37: the HQ boss node too, AUTOCLAVE).
static func wants(netrun_fight: String, node_type: String) -> bool:
	return netrun_fight == FwSeamConfigData.FIGHT_FOUR_WEDGE


## The enemy of street node `n`: a plain fight by the seam table of its wheel; an elite or rack node (FWB18, designer 2026-12-09) from the
## elite table instead (`elites`, the export's list): sorted by id, one pick on the seeded stream `ELITE_STREAM` of the fight's seed
## `street_seed` (the same seed, the same enemy). FWB22. FWB38 (engine v27): `rack` (not "") = the rack this street ends in (FwRack): the
## street's final rack node plays it instead of an elite pick.
static func enemy_for(n: StreetNodeState, seam: FwSeamConfigData, street_seed: int = 0, elites: PackedStringArray = PackedStringArray(),
		rack: String = "") -> String:
	if n.type == StreetNodeState.T_BOSS:
		return seam.boss_enemy
	if rack != "" and n.type == StreetNodeState.T_RACK:
		return rack
	if n.is_elite() and not elites.is_empty():
		var ids: Array = Array(elites)
		IdSort.sort_ids(ids)
		var rng: RandomNumberGenerator = RngStreams.make_stream(seed_of(street_seed), RngStreams.FW_ELITE_STREAM)
		return String(ids[rng.randi_range(0, ids.size() - 1)])
	return String(seam.enemy_by_arch.get(n.arch, seam.enemy_default))


## Reasons an owned talent / implant is not in the fight (besides the row states SEAM, NEEDS_LINE, NOT_BUILT, WAIT, DROP, INPUT).
const WHY_STACK := "STACK"
const WHY_NO_ROW := "NO_ROW"
## A talent of the old sticker wheel (not wheel2): the four-wedge table covers wheel2 ids only.
const WHY_OLD_WHEEL := "OLD_WHEEL"
## The implant whose INPUT row feeds `en_bonus` (DEEP WELL).
const DEEP_WELL := "I_DEEPWELL"


## FWB12: the fight inputs from operative `op` and the implants `imps` it brings, with `banked_en` energy banked on the street (SY35):
## {signature, family, perks, holster, en_bonus, adds, uniques, deck, unhooked}. `family` = the signature's family; the signature is the
## wheel2 core, or (an operative with none) the one FwSignatureDraft draws for `camp_seed`. `deck` = the fight deck. Talent ids sorted, implants in the order `imps` lists them (acquisition order), each perk once; `uniques` =
## the unique rows held in the deck (sorted), their cards in `adds`; nothing owned is dropped without a reason in `unhooked`.
static func loadout(op: BOperativeState, imps: PackedStringArray, banked_en: int, seam: FwSeamConfigData, p_content: FwContent,
		bmap: FwCampaignMapData, camp_seed: int = 0) -> Dictionary:
	var out: Dictionary = {"signature": "", "family": "", "perks": [], "holster": "", "en_bonus": 0, "adds": [],
		"uniques": [], "deck": PackedStringArray(), "unhooked": {}}
	var tal: Array = []
	var w: Variant = op.wheel
	var core: String = ""
	if TalentWheel2.is_w2(w):
		core = String((w as Dictionary)["core"])
		for x in (w as Dictionary)["seg"]:
			if String(x) != "":
				tal.append(String(x))
	else:
		for t in op.tal:
			_why(out, WHY_OLD_WHEEL, "talent:" + t)
	if core == "":
		core = FwSignatureDraft.pick(camp_seed, op.cs, op.cls)
	if core != "":
		var srow: FwPerkData = _row(bmap.talents, core, p_content)
		if srow != null and srow.kind == "SIGNATURE" and seam.family(srow.family) != null:
			out["signature"] = core
			out["family"] = srow.family
		else:
			_why(out, WHY_NO_ROW, "talent:" + core)
	IdSort.sort_ids(tal)
	var held: Dictionary = {}
	for t in tal:
		_take(out, held, "talent:", String(t), _row(bmap.talents, String(t), p_content))
	for k in imps:
		var row: FwPerkData = _row(bmap.implants, String(k), p_content)
		if row != null and row.proto_id == DEEP_WELL and row.state == FwPerkData.STATE_INPUT:
			if held.has(DEEP_WELL):
				_why(out, WHY_STACK, "implant:" + String(k))
			else:
				held[DEEP_WELL] = true
				out["en_bonus"] = maxi(0, banked_en)
			continue
		_take(out, held, "implant:", String(k), row)
	# the uniques in the deck: each one's card, then the card the campaign adds with it (ids sorted; one of each)
	var uqs: Array = []
	for cs in op.deck:
		var urow: FwPerkData = p_content.perks.get(cs.k) as FwPerkData
		if urow != null and urow.kind == "UNIQUE" and not uqs.has(urow.proto_id):
			uqs.append(urow.proto_id)
	IdSort.sort_ids(uqs)
	for uid in uqs:
		var ur: FwPerkData = p_content.perks[uid]
		(out["uniques"] as Array).append(uid)
		(out["adds"] as Array).append(ur.card)
		if ur.adds_card != "":
			(out["adds"] as Array).append(ur.adds_card)
	var deck: PackedStringArray = deck_for(String(out["family"]), seam)
	deck.append_array(PackedStringArray(out["adds"]))
	for fk in op.fw_cards:  # FWB16: the four-wedge cards its loot offers gave it
		if p_content.cards.has(fk):
			deck.append(fk)
	out["deck"] = deck
	if (out["perks"] as Array).has(TalentWheel2.HOLSTER):
		var fd: FwFamilyData = seam.family(String(out["family"]))
		var sig_card: String = fd.signature if fd != null else ""
		out["holster"] = op.fw_holster if op.fw_holster != "" and deck.has(op.fw_holster) else sig_card
	return out


## The deck `op` brings to a four-wedge fight: what the fight itself is given.
static func deck_of(op: BOperativeState, camp_seed: int) -> PackedStringArray:
	return loadout(op, PackedStringArray(), 0, FwSeamConfigData.shipped(), FwContent.shared(), FwCampaignMapData.shipped(), camp_seed)["deck"]


## Whether implant `k` has no rule in the four-wedge fight (REGULATOR).
static func is_dropped(k: String) -> bool:
	var row := _row(FwCampaignMapData.shipped().implants, k, FwContent.shared())
	return row != null and row.state == FwPerkData.STATE_DROP


## The deck of `op` as every page shows it, [{k, up}] for each sticker: the one the campaign's netrun fights are played with.
static func shown_deck(c: BCampaignState, op: BOperativeState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if op == null:
		return out
	if c.fw_goods:
		for k in deck_of(op, c.seed):
			out.append({"k": k, "up": 0})
	else:
		for x in op.deck:
			out.append({"k": x.k, "up": x.up})
	return out


static func _row(table: Dictionary, id: String, p_content: FwContent) -> FwPerkData:
	var pid: String = String(table.get(id, ""))
	return p_content.perks.get(pid) as FwPerkData if pid != "" else null


## One owned talent / implant `id` (row `row`, null = not in the table) into `out`.
static func _take(out: Dictionary, held: Dictionary, what: String, id: String, row: FwPerkData) -> void:
	if row == null:
		_why(out, WHY_NO_ROW, what + id)
	elif row.state == FwPerkData.STATE_FIGHT:
		if held.has(row.proto_id):
			_why(out, WHY_STACK, what + id)
		else:
			held[row.proto_id] = true
			(out["perks"] as Array).append(row.proto_id)
	elif row.kind == "CROSS_TRAINED" and row.adds_card != "":
		(out["adds"] as Array).append(row.adds_card)
	else:
		_why(out, row.state, what + id)


static func _why(out: Dictionary, reason: String, item: String) -> void:
	var u: Dictionary = out["unhooked"]
	if not u.has(reason):
		u[reason] = []
	(u[reason] as Array).append(item)


## The deck of family `fam`: the starter cards, then the family signature.
static func deck_for(fam: String, seam: FwSeamConfigData) -> PackedStringArray:
	var d: PackedStringArray = seam.starter_deck.duplicate()
	var fd: FwFamilyData = seam.family(fam)
	if fd != null and fd.signature != "":
		d.append(fd.signature)
	return d


## The integrity run health `hp` of `max_hp` carries into a fight of integrity scale `p_scale` (at least 1 while hp > 0).
static func integrity_in(hp: int, p_max: int, p_scale: int) -> int:
	if hp <= 0 or p_max <= 0:
		return 0
	return mini(p_scale, ceili(float(hp) * float(p_scale) / float(p_max)))


## What one point of the health of street `s` is in the integrity the fight and the runner's card count, for what is shown.
static func integrity_per_health(s: StreetState) -> float:
	return float(FwSeamConfigData.shipped().integrity_scale) / float(maxi(s.max_hp, 1)) if s != null else 1.0


## The run health after a fight that left integrity `integ_out` (started from `hp` of `p_max`, scale `p_scale`).
static func hp_out(hp: int, p_max: int, p_scale: int, integ_out: int) -> int:
	if integ_out <= 0:
		return 0
	return mini(hp, hp_of(integ_out, p_max, p_scale))


## The run health that is `integ` of `p_scale`: `integrity_in` makes the same integrity of it again.
static func hp_of(integ: int, p_max: int, p_scale: int) -> int:
	return floori(float(integ) * float(p_max) / float(p_scale))


## The fight seed from the street fight's seed (FwFight needs a positive one).
static func seed_of(street_seed: int) -> int:
	return maxi(1, street_seed & SEED_MASK)


## A four-wedge fight for street node `n`, operative `op` at run health `hp` / `p_max`, street fight seed `street_seed`, with the
## implants `imps` the street fight would bring and `banked_en` energy the street banked (DEEP WELL). `bmap` null = the shipped table.
## `full` = the runner's full integrity (0: everybody's). `camp_seed` = the campaign seed (the signature of an operative that holds none is drafted from it).
## `edge` = what is added to the fight's corp_hp_bonus and enrage_shift.
static func start(n: StreetNodeState, op: BOperativeState, hp: int, p_max: int, street_seed: int, imps: PackedStringArray,
		seam: FwSeamConfigData, p_content: FwContent, banked_en: int = 0, bmap: FwCampaignMapData = null, camp_seed: int = 0,
		held: PackedStringArray = PackedStringArray(), bench: PackedStringArray = PackedStringArray(), rack: String = "",
		full: int = 0, edge: Dictionary = {}) -> FwStreetAdapter:
	var a := FwStreetAdapter.new()
	a.content = p_content
	a.held_sites = held
	a.bench = bench
	a.enemy_id = enemy_for(n, seam, street_seed, p_content.cfg.elites, rack)
	var lo: Dictionary = loadout(op, imps, banked_en, seam, p_content, bmap if bmap != null else FwCampaignMapData.shipped(), camp_seed)
	a.family = String(lo["family"])
	a.unhooked = lo["unhooked"]
	a.build = {"signature": lo["signature"], "perks": (lo["perks"] as Array).duplicate(),
		"holster": lo["holster"], "en_bonus": lo["en_bonus"], "adds": (lo["adds"] as Array).duplicate(), "uniques": (lo["uniques"] as Array).duplicate()}
	a.hp_in = hp
	a.max_hp = p_max
	a.scale = full if full > 0 else seam.integrity_scale
	a.integ_in = integrity_in(hp, p_max, a.scale)
	a.integ_start = a.integ_in
	if n.is_elite():  # FWB16 (G1 A): the elite lever, through the fight's integrity input (at least 1 while alive)
		a.integ_start = maxi(1, a.integ_in - seam.elite_integrity_malus) if a.integ_in > 0 else 0
	var deck: PackedStringArray = lo["deck"]
	a.state = FwFight.new_fight(p_content, a.enemy_id, seed_of(street_seed), a.family, deck, seam.mode, a.integ_start,
		{"perks": (lo["perks"] as Array).duplicate(), "holster": lo["holster"], "en_bonus": lo["en_bonus"],
		"corp_hp_bonus": (seam.elite_corp_hp_bonus if n.is_elite() else 0) + int(edge.get("corp_hp_bonus", 0)),
		"enrage_shift": (seam.elite_enrage_shift if n.is_elite() else 0) + int(edge.get("enrage_shift", 0)),
		"held": Array(held), "bench": Array(bench)})
	return a


## FWB36: the guided first fight for operative `op` (its signature's family adds the signature card; the deck, perks and holster are the guide's
## own). It gives no reward and touches no run health: nothing of `result()` is read (the street's `finish_guided` drops it).
static func start_guided(op: BOperativeState, camp_seed: int, imps: PackedStringArray, seam: FwSeamConfigData, p_content: FwContent, whole: bool = false) -> FwStreetAdapter:
	var a := FwStreetAdapter.new()
	a.content = p_content
	a.guided = true
	var lo: Dictionary = loadout(op, imps, 0, seam, p_content, FwCampaignMapData.shipped(), camp_seed)
	a.family = String(lo["family"])
	a.enemy_id = p_content.guide.enemy
	a.scale = seam.integrity_scale
	a.state = FwFight.new_fight(p_content, a.enemy_id, seed_of(camp_seed), a.family, PackedStringArray(), seam.mode, seam.integrity_scale if whole else -1)
	return a


## The fight's move id for playing hand card `h` on `slot` (NO_SLOT = a card that needs no wedge).
static func play_move(h: int, slot: int) -> String:
	return "%s%d%s%d" % [MOVE_PLAY, h, SLOT_SEP, slot]


## FWB37: the fight's move id for the benched `cls` assisting `slot`.
static func assist_move(cls: String, slot: int) -> String:
	return "%s%s%s%d" % [MOVE_ASSIST, cls, SLOT_SEP, slot]


## True when `m` is a four-wedge fight move.
static func is_move(m: String) -> bool:
	return m.begins_with(MOVE_PREFIX)


## Applies move `m` (play_move / MOVE_SEND). False (nothing changes) when it is not a legal move now.
func move(m: String) -> bool:
	if is_over():
		return false
	if m == MOVE_SEND:
		return not FwResolver.end_turn(state, content).is_empty()
	if m.begins_with(MOVE_ASSIST):
		var q: PackedStringArray = m.substr(MOVE_ASSIST.length()).split(SLOT_SEP)
		return q.size() == 2 and q[1].is_valid_int() and FwBoss.assist(state, content, q[0], int(q[1]))
	if not m.begins_with(MOVE_PLAY):
		return false
	var p: PackedStringArray = m.substr(MOVE_PLAY.length()).split(SLOT_SEP)
	if p.size() != 2 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return false
	return FwPlay.play(state, content, int(p[0]), int(p[1]))


func is_over() -> bool:
	return state.outcome != ""


## "won" / "lost" once over, "" while the fight goes on.
func outcome() -> String:
	if state.outcome == "":
		return ""
	return WON if state.outcome == "win" else LOST


## Our wedges by type (the street record's `held`).
func held() -> Dictionary:
	var h: Dictionary = {}
	for w in state.wedges:
		if w.o == FwFight.OWNER_PLAYER:
			h[w.t] = int(h.get(w.t, 0)) + 1
	return h


## What finish_fight reads in place of the Takeover state: {outcome, turns, held, esc, g1cr, cred, rhp, fw}. A lost fight's health is
## mapped like a won one (the street's loss rule decides what it costs). `cred` = the fight's own credits (HEADHUNTER, TILL: s.cred);
## finish_fight pays it in place of the Takeover-side TILL count + g1cr, so nothing is paid twice.
func result() -> Dictionary:
	var integ_out: int = 0 if state.down else state.integrity
	if integ_out > 0:
		integ_out = maxi(1, integ_out + integ_in - integ_start)  # FWB16: the handicap costs no run health (only the integrity lost does)
	var fwr: Dictionary = {"enemy": enemy_id, "family": family, "integ_in": integ_in, "integ_start": integ_start, "integ_out": integ_out, "cred": state.cred,
		"unhooked": unhooked.duplicate(true)}
	fwr.merge(build.duplicate(true))
	return {"outcome": outcome(), "turns": state.turn, "held": held(), "esc": 0, "g1cr": 0, "cred": state.cred,
		"rhp": hp_out(hp_in, max_hp, scale, integ_out), "fw": fwr}
