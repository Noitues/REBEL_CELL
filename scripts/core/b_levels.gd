class_name BLevels
extends RefCounted
## Levels are given, not earned by running (J2.12, `growth.js` LEVELS_WON, MAX_LEVEL; orchestrator 2026-12-31): a won netrun puts levels into the cell's
## pool, and the player gives one to whom they like. What somebody would be offered can be looked at for nothing; only the pick takes the level. City mode
## only: the prototype's goldens never see it. The offer is the port's own (signatures, then sheets), on a stream of its own that hangs on the campaign,
## the person and their level alone, so that looking is always the same and no other stream moves.

const MOVE := "talent"
const SKIP := "skip"
const WHY := "level_refused"
## Never while a raid runs. (Offers left from the port's own raid are taken on its aftermath page as before.)
const SCREENS: Array[String] = [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF]
const SALT_LEVEL := 0x1E7E1

var cfg := BLevelsConfigData.shipped()
var _w: WeakRef


static func make(session: BCampaignSession) -> BLevels:
	var out := BLevels.new()
	out._w = weakref(session)
	return out


func _g() -> BCampaignSession:
	return _w.get_ref() as BCampaignSession


## A netrun was won (a site taken, or taken back).
func won() -> void:
	_g().c.levels += cfg.levels_won


## Why operative `op` cannot be given a level now ({}: they can). An offer that waits from a raid needs none from the pool.
func why(op: int) -> Dictionary:
	var g := _g()
	var o := g.c.op(op)
	if o == null:
		return {"ok": false, "why": BCampaignSession.WHY_NO_OP, "op": op}
	if o.offers.is_empty():
		if o.lv >= cfg.level_max:
			return {"ok": false, "why": WHY, "rule": "highest", "max": cfg.level_max}
		if g.c.levels < 1:
			return {"ok": false, "why": WHY, "rule": "none_to_give"}
		if offer(op).is_empty():
			return {"ok": false, "why": WHY, "rule": "nothing_to_offer"}
	if not SCREENS.has(g.c.screen):
		return {"ok": false, "why": BCampaignSession.WHY_SCREEN, "screen": g.c.screen}
	return {}


## What operative `op` may choose from: the offer that waits, else the one their next level brings ([]: no such person, or nothing left to offer).
func offer(op: int) -> Array:
	var g := _g()
	var o := g.c.op(op)
	if o == null:
		return []
	if not o.offers.is_empty():
		return o.offers[0]
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	s.gap1129 = g.cc.gap1129
	s.fw_perks = g.fw_perks()
	if g.old_raid_out:
		s.talents_out = (load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData).talents_out
	s.sheet_full = g.raid.sheet_full_on()
	var wheel := o.wheel
	s.d = {"ops": [g.raid.op_record(o)], "rng": seed_of(g.c.seed, o.id, o.lv)}
	o.wheel = wheel  # the record gives somebody their first wheel: looking must not
	return RaidRolls.roll_offer(s, g.RK, s.d["ops"][0])


## The move `talent:OP@I[@PLACE]` on the map or at the briefing: entry I of `offer(OP)`. The level is taken only when the pick is legal.
func move(b: String) -> Dictionary:
	var g := _g()
	var parts := b.split("@")
	var op := parts[0].to_int() if parts[0].is_valid_int() else -1
	var no := why(op)
	if not no.is_empty():
		return no
	var o := g.c.op(op)
	if not o.offers.is_empty():
		return g.raid.after_talent(b)
	if parts.size() > 1 and parts[1] == SKIP:
		return {"ok": false, "why": WHY, "rule": "nothing_to_skip"}
	o.offers = [offer(op)]
	var r := g.raid.after_talent(b)
	if not bool(r["ok"]):
		o.offers = []
		return r
	o.lv += 1
	g.c.levels -= 1
	return r


static func seed_of(campaign: int, op: int, level: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(campaign, ProtoNum.to_int32(0x9E3779B1)) ^ ProtoNum.imul(op * 16 + level, ProtoNum.to_int32(0x85EBCA6B)) ^ SALT_LEVEL)
