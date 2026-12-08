class_name FwStreetAdapter
extends RefCounted
## FWB9 (B4): the one seam between a street run and the four-wedge fight. StreetSession.start_fight asks `wants`; when the
## switch is on it makes an adapter (`start`), routes the fight's moves to `move`, and finish_fight reads `result` in place of
## the Takeover state. Neither fight knows the other: this class reads the street / operative and FwFight's public API only.
## Mapping (seam spec, OVERNIGHT defaults logged in DECISIONS 2026-12-07 FWB9):
##   - enemy   = FwSeamConfigData table by the node's wheel (elite / rack: the elite enemy); no draw.
##   - family  = by the operative's class; deck = the config starter + the family signature (the operative's Takeover deck has
##               no four-wedge cards yet: B5).
##   - seed    = the street fight's own seed (ProtoRng.fight_seed_of, from the run seed; the campaign stream does not move).
##   - integrity (INTEGRITY BLOCK) = run health scaled to FwConfig.int_hp, rounded up (`integrity_in`); after the fight the run
##               health drops to the integrity left, scaled back and rounded down (`hp_out`); an unchanged integrity keeps the
##               run health, and integrity_in(hp_out(k)) == k (when max health >= int_hp).
##   - outcome = "won" / "lost" (FwState "win" / "lose"); a lost fight is the street's usual loss (operative lost, payout lost).
## Talents and implants have no four-wedge hook yet: `unhooked` lists them; nothing is faked.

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
## The operative's talents and implants the fight could not apply (B5).
var unhooked: PackedStringArray = PackedStringArray()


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
## implants `imps` the street fight would bring.
static func start(n: StreetNodeState, op: BOperativeState, hp: int, p_max: int, street_seed: int, imps: PackedStringArray,
		seam: FwSeamConfigData, p_content: FwContent) -> FwStreetAdapter:
	var a := FwStreetAdapter.new()
	a.content = p_content
	a.enemy_id = enemy_for(n, seam)
	a.family = family_for(op.cls, seam)
	a.hp_in = hp
	a.max_hp = p_max
	a.integ_in = integrity_in(hp, p_max, p_content.cfg.int_hp)
	for t in op.tal:
		a.unhooked.append("talent:" + t)
	for k in imps:
		a.unhooked.append("implant:" + k)
	a.state = FwFight.new_fight(p_content, a.enemy_id, seed_of(street_seed), a.family, deck_for(a.family, seam), seam.mode, a.integ_in)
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


## What finish_fight reads in place of the Takeover state: {outcome, turns, held, esc, g1cr, rhp, fw}. A lost fight's health is
## mapped like a won one (the street's loss rule decides what it costs).
func result() -> Dictionary:
	var integ_out: int = 0 if state.down else state.integrity
	return {"outcome": outcome(), "turns": state.turn, "held": held(), "esc": 0, "g1cr": 0,
		"rhp": hp_out(hp_in, max_hp, content.cfg.int_hp, integ_out),
		"fw": {"enemy": enemy_id, "family": family, "integ_in": integ_in, "integ_out": integ_out, "unhooked": Array(unhooked)}}
