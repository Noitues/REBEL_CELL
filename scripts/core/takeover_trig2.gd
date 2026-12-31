class_name TakeoverTrig2
extends RefCounted
## SY35 (prototype PGA2 Q3, page `cfg.trig2`, master lever implTrig2; ENGINE_ORDER.md section AO): six opening-bonus implants state ONE
## trigger each, read from the implant row's `trigger` word (no content id here): ON_FIRE (CORTEX), ON_ASSIST_USED (PLATED), ON_LOSE
## (EMITTER), ON_BLOCKED (THORNCOAT), ON_REWARD (DEEPWELL), ON_POINTER_LANDS (DOSSIERCHIP). A trigger fires only in a fight whose config
## carries `trig2` (a campaign street fight at implTrig2 1); a scenario fight and every golden keep the old start-of-fight bonuses, which
## come from the levers implStart*, deepWell and dossierMarks. Nothing here draws from a stream; the forecast runs the same code on a copy
## (the per-fight and per-turn counters live in `s.flags`, which `copy()` duplicates).

const T_FIRE := "ON_FIRE"
const T_ASSIST := "ON_ASSIST_USED"
const T_LOSE := "ON_LOSE"
const T_BLOCK := "ON_BLOCKED"
const T_REWARD := "ON_REWARD"
const T_POINTER := "ON_POINTER_LANDS"
const FLAG_FIRES := "t2fire"
const FLAG_CORTEX := "t2cortex"
const FLAG_DOSSIER := "t2dossier"
const ST_THORNS := "THORNS"
const ST_FOCUS := "FOCUS"
const ST_PLATING := "PLATING"
const ST_SHROUD := "SHROUD"
## trigger -> [runner status, lever of its old start-of-fight number] (implTrig2 0).
const LEGACY_STATUS: Dictionary = {T_FIRE: [ST_FOCUS, "implStartFocus"], T_ASSIST: [ST_PLATING, "implStartPlating"],
	T_LOSE: [ST_SHROUD, "implStartShroud"], T_BLOCK: [ST_THORNS, "implStartThorns"]}
const LEVER_FOCUS := "trigFocus"
const LEVER_PLATING := "trigPlating"
const LEVER_SHROUD := "trigShroud"
const LEVER_THORNS := "trigThorns"
const LEVER_THORNS_MAX := "trigThornsMax"


## The TextDb field the player reads for an implant: its old start-of-fight text (`text_old`) at implTrig2 0 when it has one, else `text`.
static func text_field(d: BImplantData, C: TakeoverContent) -> String:
	return "text_old" if d != null and d.text_old != "" and C.lv("implTrig2") == 0 else "text"


## True when the fight carries trigger `trig` live: `cfg.trig2` and one of the runner's implants states it.
static func has(s: TakeoverState, C: TakeoverContent, trig: String) -> bool:
	if not s.cfg.trig2:
		return false
	return carries(s.cfg.imps, C, trig)


## True when one of the implants `imps` states trigger `trig` (the row's `trigger` word).
static func carries(imps: PackedStringArray, C: TakeoverContent, trig: String) -> bool:
	for k in imps:
		var d: BImplantData = C.implants.get(k, null)
		if d != null and d.trigger == trig:
			return true
	return false


## Page `fire()` (CORTEX): your wedge fires; the second fire of one wedge in one turn, once a fight, gives FOCUS.
static func on_fire(s: TakeoverState, x: TakeoverOpContext, i: int) -> void:
	if not has(s, x.C, T_FIRE) or s.flags.has(FLAG_CORTEX):
		return
	var f: Dictionary = s.flags.get(FLAG_FIRES, {})
	if int(f.get("t", -1)) != s.turn:
		f = {"t": s.turn, "c": {}}
	var counts: Dictionary = f["c"]
	counts[i] = int(counts.get(i, 0)) + 1
	s.flags[FLAG_FIRES] = f
	if int(counts[i]) == 2:
		s.flags[FLAG_CORTEX] = true
		TakeoverHit.give_status(s, -1, ST_FOCUS, x.C.lv(LEVER_FOCUS), x)


## Page `assist()` (PLATED): a bench assist was used.
static func on_assist(s: TakeoverState, x: TakeoverOpContext) -> void:
	if has(s, x.C, T_ASSIST):
		TakeoverHit.give_status(s, -1, ST_PLATING, x.C.lv(LEVER_PLATING), x)


## Page `flip()` (EMITTER): the corp took one of your wedges.
static func on_lose(s: TakeoverState, x: TakeoverOpContext) -> void:
	if has(s, x.C, T_LOSE):
		TakeoverHit.give_status(s, -1, ST_SHROUD, x.C.lv(LEVER_SHROUD), x)


## Page `hit0()` (THORNCOAT): a GUARD blocked a hit; THORNS up to trigThornsMax (the cap is the page's).
static func on_block(s: TakeoverState, x: TakeoverOpContext) -> void:
	if has(s, x.C, T_BLOCK) and int(s.rs.get(ST_THORNS, 0)) < x.C.lv(LEVER_THORNS_MAX):
		TakeoverHit.give_status(s, -1, ST_THORNS, x.C.lv(LEVER_THORNS), x)


## Page `firePointers()` (DOSSIERCHIP): the first pointer that lands on a corp wedge in a fight marks it (corp-owned, not sealed).
static func on_pointer_corp(s: TakeoverState, x: TakeoverOpContext, i: int) -> void:
	if s.flags.has(FLAG_DOSSIER) or not has(s, x.C, T_POINTER):
		return
	s.flags[FLAG_DOSSIER] = true
	if not TakeoverEffects.is_sealed(s, i):
		s.marks[i] = 1
