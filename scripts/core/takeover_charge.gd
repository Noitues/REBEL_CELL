class_name TakeoverCharge
extends RefCounted
## SY19 (prototype TS-B, lever chargeState): a delayed charge the player sets (TIME BOMB, TIME LOCK, CLUSTER CHARGE, SLOW BURN,
## TRIPWIRE, the DELAY start status) is ONE CHARGED state on the wedge {state_id, wedge, turns, value, owner, kind}. The list
## `s.charges` holds its PROJECTION {i, left, dmg | hp, sp, k} (the page's shape), so every digest is unchanged. Two named
## hook points exist as seams (ops vocabulary hooks; template ON_CHARGE_SET / ON_DETONATE): `charge.set` when a charge is set,
## `charge.detonate` when one goes off. `owner` is "us" for every charge built today; it exists for corp-owned charges later.
## chargeState 0 = the v59-2 inline push. Both give the same `s.charges` (tests/unit/test_sy19_charge_state.gd).

const STATE_ID := "CHARGED"
const OWNER_US := "us"
const HOOK_SET := "charge.set"
const HOOK_DETONATE := "charge.detonate"
const KIND_BOMB := "bomb"


## The CHARGED state record of a charge: `value` is the damage of a bomb or the integrity of a lock.
static func record(wedge: int, turns: int, value: int, splash: int, kind: String, owner: String = OWNER_US) -> Dictionary:
	return {"state_id": STATE_ID, "wedge": wedge, "turns": turns, "value": value, "sp": splash, "owner": owner, "kind": kind}


## The `s.charges` entry of a CHARGED record (page shape, key order as the page pushes it).
static func project(rec: Dictionary) -> Dictionary:
	if String(rec["kind"]) == KIND_BOMB:
		return {"i": int(rec["wedge"]), "left": int(rec["turns"]), "dmg": int(rec["value"]), "sp": int(rec["sp"]), "k": String(rec["kind"])}
	return {"i": int(rec["wedge"]), "left": int(rec["turns"]), "hp": int(rec["value"]), "k": String(rec["kind"])}


## The CHARGED record an `s.charges` entry stands for (owner "us").
static func of_entry(c: Dictionary) -> Dictionary:
	var bomb: bool = String(c["k"]) == KIND_BOMB
	return record(int(c["i"]), int(c["left"]), int(c["dmg"]) if bomb else int(c["hp"]), int(c.get("sp", 0)), String(c["k"]))


## Sets a charge on wedge `i` (chargeSet): `turns` already went through the delay rule. chargeState 1: the CHARGED record, hook
## charge.set, then its projection is pushed; 0: the page's inline push.
static func set_charge(s: TakeoverState, x: TakeoverOpContext, i: int, turns: int, value: int, splash: int, kind: String) -> void:
	if s.cfg.charge_state == 0:
		if kind == KIND_BOMB:
			s.charges.append({"i": i, "left": turns, "dmg": value, "sp": splash, "k": kind})
		else:
			s.charges.append({"i": i, "left": turns, "hp": value, "k": kind})
		return
	var rec: Dictionary = record(i, turns, value, splash, kind)
	TakeoverHooks.fire(s, HOOK_SET, x, i)
	s.charges.append(project(rec))


## A charge `c` (an `s.charges` entry) goes off on its wedge (fireCharges): chargeState 1 fires hook charge.detonate for it.
static func detonate(s: TakeoverState, x: TakeoverOpContext, c: Dictionary) -> void:
	if s.cfg.charge_state != 0:
		TakeoverHooks.fire(s, HOOK_DETONATE, x, int(c["i"]))
