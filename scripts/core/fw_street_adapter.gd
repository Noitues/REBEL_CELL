class_name FwStreetAdapter
extends RefCounted
## FWB9 (B4): the one seam between a street run and the four-wedge fight. StreetSession.start_fight asks `wants`; when the
## switch is on it makes an adapter (`start`), routes the fight's moves to `move`, and finish_fight reads `result` in place of
## the Takeover state. Neither fight knows the other: this class reads the street / operative and FwFight's public API only.
## Mapping (seam spec, OVERNIGHT defaults logged in DECISIONS 2026-12-07 FWB9):
##   - enemy   = FwSeamConfigData table by the node's wheel (elite / rack: the elite enemy); no draw.
##   - family  = FWB12: the family of the operative's signature (its wheel2 core, picked at level 2); without one (before
##               level 2) the class default (`fallback` in the record). Deck = the config starter + the family signature card + one
##               card per CROSS-TRAINED sticker (the operative's Takeover deck has no four-wedge cards).
##   - seed    = the street fight's own seed (ProtoRng.fight_seed_of, from the run seed; the campaign stream does not move).
##   - integrity (INTEGRITY BLOCK) = run health scaled to FwConfig.int_hp, rounded up (`integrity_in`); after the fight the run
##               health drops to the integrity left, scaled back and rounded down (`hp_out`); an unchanged integrity keeps the
##               run health, and integrity_in(hp_out(k)) == k (when max health >= int_hp).
##   - outcome = "won" / "lost" (FwState "win" / "lose"); a lost fight is the street's usual loss (operative lost, payout lost).
## FWB12 (B5b): the operative's build (`loadout`): every wheel2 sticker and implant goes through the generated table
## (FwCampaignMapData) to its FwPerkData row. FIGHT rows -> the fight's `perks` (held once each); CROSS-TRAINED -> a card in the
## deck; DEEP WELL -> `en_bonus` (the energy the street banked, SY35); SECOND HOLSTER -> `holster` = the family signature card.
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
var family: String = ""
## Run health and its max when the fight started, and the integrity they became.
var hp_in: int = 0
var max_hp: int = 0
var integ_in: int = 0
## FWB12: the operative's build as the fight took it (see `loadout`): signature, fallback, perks, holster, en_bonus, adds.
var build: Dictionary = {}
## The operative's talents and implants the fight could not apply, by reason ({reason: ["talent:ID" | "implant:ID", ...]}).
var unhooked: Dictionary = {}


## True when a street fight on node type `node_type` runs on four-wedge under switch `netrun_fight` (bosses stay Takeover).
static func wants(netrun_fight: String, node_type: String) -> bool:
	return netrun_fight == FwSeamConfigData.FIGHT_FOUR_WEDGE and node_type != StreetNodeState.T_BOSS


## The enemy of street node `n` (type and wheel) by the seam table.
static func enemy_for(n: StreetNodeState, seam: FwSeamConfigData) -> String:
	if n.type == StreetNodeState.T_ELITE or n.type == StreetNodeState.T_RACK:
		return seam.enemy_elite
	return String(seam.enemy_by_arch.get(n.arch, seam.enemy_default))


## The family of class `cls`.
static func family_for(cls: String, seam: FwSeamConfigData) -> String:
	return String(seam.family_by_class.get(cls, seam.family_default))


## Reasons an owned talent / implant is not in the fight (besides the row states SEAM, NEEDS_LINE, NOT_BUILT, WAIT, DROP, INPUT).
const WHY_STACK := "STACK"
const WHY_NO_ROW := "NO_ROW"
## A talent of the old sticker wheel (not wheel2): the four-wedge table covers wheel2 ids only.
const WHY_OLD_WHEEL := "OLD_WHEEL"
## The implant whose INPUT row feeds `en_bonus` (DEEP WELL).
const DEEP_WELL := "I_DEEPWELL"


## FWB12: the fight inputs from operative `op` and the implants `imps` it brings, with `banked_en` energy banked on the street (SY35):
## {signature, family, fallback, perks, holster, en_bonus, adds, unhooked}. `family` = the signature's family, or the class default
## (`fallback` true) without one. Talent ids sorted, implants in the order `imps` lists them (acquisition order), each perk once; `uniques` =
## the unique rows held in the deck (sorted), their cards in `adds`; nothing owned is dropped without a reason in `unhooked`.
static func loadout(op: BOperativeState, imps: PackedStringArray, banked_en: int, seam: FwSeamConfigData, p_content: FwContent,
		bmap: FwCampaignMapData) -> Dictionary:
	var out: Dictionary = {"signature": "", "family": "", "fallback": true, "perks": [], "holster": "", "en_bonus": 0, "adds": [],
		"uniques": [], "unhooked": {}}
	var tal: Array = []
	var w: Variant = op.wheel
	if TalentWheel2.is_w2(w):
		var core: String = String((w as Dictionary)["core"])
		if core != "":
			var row: FwPerkData = _row(bmap.talents, core, p_content)
			if row != null and row.kind == "SIGNATURE" and seam.family(row.family) != null:
				out["signature"] = core
				out["family"] = row.family
				out["fallback"] = false
			else:
				_why(out, WHY_NO_ROW, "talent:" + core)
		for x in (w as Dictionary)["seg"]:
			if String(x) != "":
				tal.append(String(x))
	else:
		for t in op.tal:
			_why(out, WHY_OLD_WHEEL, "talent:" + t)
	if bool(out["fallback"]):
		out["family"] = family_for(op.cls, seam)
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
	if (out["perks"] as Array).has(TalentWheel2.HOLSTER):
		var fd: FwFamilyData = seam.family(String(out["family"]))
		out["holster"] = fd.signature if fd != null else ""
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


## The integrity run health `hp` of `max_hp` carries into a fight of integrity scale `scale` (at least 1 while hp > 0).
static func integrity_in(hp: int, p_max: int, scale: int) -> int:
	if hp <= 0 or p_max <= 0:
		return 0
	return mini(scale, ceili(float(hp) * float(scale) / float(p_max)))


## The run health after a fight that left integrity `integ_out` (started from `hp` of `p_max`, scale `scale`).
static func hp_out(hp: int, p_max: int, scale: int, integ_out: int) -> int:
	if integ_out <= 0:
		return 0
	return mini(hp, floori(float(integ_out) * float(p_max) / float(scale)))


## The fight seed from the street fight's seed (FwFight needs a positive one).
static func seed_of(street_seed: int) -> int:
	return maxi(1, street_seed & SEED_MASK)


## A four-wedge fight for street node `n`, operative `op` at run health `hp` / `p_max`, street fight seed `street_seed`, with the
## implants `imps` the street fight would bring and `banked_en` energy the street banked (DEEP WELL). `bmap` null = the shipped table.
static func start(n: StreetNodeState, op: BOperativeState, hp: int, p_max: int, street_seed: int, imps: PackedStringArray,
		seam: FwSeamConfigData, p_content: FwContent, banked_en: int = 0, bmap: FwCampaignMapData = null) -> FwStreetAdapter:
	var a := FwStreetAdapter.new()
	a.content = p_content
	a.enemy_id = enemy_for(n, seam)
	var lo: Dictionary = loadout(op, imps, banked_en, seam, p_content, bmap if bmap != null else FwCampaignMapData.shipped())
	a.family = String(lo["family"])
	a.unhooked = lo["unhooked"]
	a.build = {"signature": lo["signature"], "fallback": lo["fallback"], "perks": (lo["perks"] as Array).duplicate(),
		"holster": lo["holster"], "en_bonus": lo["en_bonus"], "adds": (lo["adds"] as Array).duplicate(), "uniques": (lo["uniques"] as Array).duplicate()}
	a.hp_in = hp
	a.max_hp = p_max
	a.integ_in = integrity_in(hp, p_max, p_content.cfg.int_hp)
	var deck: PackedStringArray = deck_for(a.family, seam)
	deck.append_array(PackedStringArray(lo["adds"]))
	a.state = FwFight.new_fight(p_content, a.enemy_id, seed_of(street_seed), a.family, deck, seam.mode, a.integ_in,
		{"perks": (lo["perks"] as Array).duplicate(), "holster": lo["holster"], "en_bonus": lo["en_bonus"]})
	return a


## The fight's move id for playing hand card `h` on `slot` (NO_SLOT = a card that needs no wedge).
static func play_move(h: int, slot: int) -> String:
	return "%s%d%s%d" % [MOVE_PLAY, h, SLOT_SEP, slot]


## True when `m` is a four-wedge fight move.
static func is_move(m: String) -> bool:
	return m.begins_with(MOVE_PREFIX)


## Applies move `m` (play_move / MOVE_SEND). False (nothing changes) when it is not a legal move now.
func move(m: String) -> bool:
	if is_over():
		return false
	if m == MOVE_SEND:
		FwResolver.end_turn(state, content)
		return true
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
	var fwr: Dictionary = {"enemy": enemy_id, "family": family, "integ_in": integ_in, "integ_out": integ_out, "cred": state.cred,
		"unhooked": unhooked.duplicate(true)}
	fwr.merge(build.duplicate(true))
	return {"outcome": outcome(), "turns": state.turn, "held": held(), "esc": 0, "g1cr": 0, "cred": state.cred,
		"rhp": hp_out(hp_in, max_hp, content.cfg.int_hp, integ_out), "fw": fwr}
