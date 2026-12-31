class_name FwWheelModel
extends RefCounted
## FWB6 (B3a): the state -> view seam of the four-wedge wheel. Turns a live FwState (plus the FwResolver forecast) into the dict shape
## of the kit's <still>_state.json, which FwWheelSvg draws: wedges (index, angle, side, type, hp, block, statuses, immunities, buffs,
## acts, value, needle, just-taken), needles, owned counts, turn, rot, geometry, corp signature, camera, and the forecast (each wedge
## after SEND IT, owned counts after) for the pen. Pure reads of the core (scripts/core/four_wedge is not changed); no Node.

const STAT: Array[String] = ["VIRUS", "JAM", "MARK"]   ## the statuses the wheel draws (the generator's FW.STAT)


## The model of a live fight at rest (before SEND IT): forecast included.
static func from_fight(s: FwState, c: FwContent) -> Dictionary:
	var m: Dictionary = from_board(s, c)
	m["forecast"] = forecast_of(s, c)
	m["reach"] = FwReach.items(s, c)   # FWB7: the forecast pen's arches
	return m


## FWB8: the model of a board without the forecast pen (a board in the middle of the SEND IT playback, FwSenditPlayback).
static func from_board(s: FwState, c: FwContent) -> Dictionary:
	var g: Dictionary = FwWheelSvg.glyphs()
	var geo: Dictionary = (g.get("G3", {}) as Dictionary).duplicate()
	geo["RA"] = (g["RA"] as Dictionary).duplicate()
	var wedges: Array = []
	for i in s.wedges.size():
		wedges.append(wedge_of(s, c, i))
	var needles: Array = []
	for slot: int in c.cfg.needles:
		for i in s.wedges.size():
			if s.pos(i, c.cfg) == slot:
				needles.append({"slot": slot, "wedge": i, "angle_deg": angle_of(slot)})
	var enemy: FwEnemyData = c.enemies.get(s.enemy_id)
	# "quiet": only what is needed before SEND IT is written on the wheel (a still of the kit has every word of its plate)
	var m: Dictionary = {"quiet": true, "turn": s.turn, "rot": s.rot, "ours_owned": s.owned("P"), "corp_owned": s.owned("C"), "wedges": wedges,
		"needles": needles, "geometry": geo, "corp_signature": enemy.signature_status if enemy != null else "",
		"camera_push_k": 0, "camera_scale": 1, "camera_focus_wedge": -1, "active_steps": []}
	return m


## One wedge in the state.json shape.
static func wedge_of(s: FwState, c: FwContent, i: int) -> Dictionary:
	var w: FwWedge = s.wedges[i]
	var inf: FwActInfo = FwResolver.info(s, c, i)
	var sts: Dictionary = {}
	for k: String in STAT:
		sts[k] = int(w.st.get(k, 0))
	for k: String in FwWheelKitSticker.HARMS + FwWheelKitSticker.HELPS:   # FWB21: the NF8 / NF9 stickers
		sts[k] = int(w.st.get(k, 0))
	var imm: Dictionary = {}
	for k: String in STAT:
		if w.res.get(k, false):
			imm[k] = 1
	var acts: int = 0 if (w.fl or inf.bomb or w.sl > 0 or inf.type_name == FwResolver.NULL_TYPE) else maxi(0, inf.times - int(w.st.get("JAM", 0)))
	var buffs: Array = []
	for b in w.b:
		buffs.append(String(b))
	return {"index": i, "angle_deg": angle_of(s.pos(i, c.cfg)), "slot": s.pos(i, c.cfg), "side": "ours" if w.o == "P" else "corp",
		"owner_code": w.o, "forced": w.o == "P" and w.sd != 0, "type": inf.type_name if w.sd != 0 else w.t, "hp": w.hp, "block": w.blk, "statuses": sts, "immune": imm, "buffs": buffs, "charged": inf.bomb, "refit": w.sr, "jammed": acts == 0 or w.fl,
		"acts": acts, "jam_left": maxi(0, int(w.st.get("JAM", 0)) - inf.times), "value": inf.val, "under_needle": s.pointed(i, c.cfg), "threat": w.o == "C" and s.pointed(i, c.cfg) and acts > 0,
		"owner_changed_since_turn_start": w.fl, "just_taken": w.fl, "hp_zero": w.hp <= 0}


## The rules' words for a wedge of yours the corp changed for the turn (ENGINE_ORDER N; the prototype's hover sentence); "" for any other wedge.
static func corp_change_words(wedge: Dictionary) -> String:
	if String(wedge.get("side", "")) != "ours" or not bool(wedge.get("forced", false)):
		return ""
	if String(wedge["type"]) == FwResolver.NULL_TYPE:
		return TextDb.mark("NULL this turn: the corp disabled it, it does nothing. A mode card on it ends this.")
	return TextDb.mark("The corp changed it to %s this turn (a mode card on it ends this).") % String(wedge["type"])


## The tags of a wedge of theirs that is not under a needle, by wheel position: they are not drawn on the wheel.
static func hidden_tags(m: Dictionary) -> Dictionary:
	var words: Dictionary = FwWheelSvg.glyphs()["BUFFT"]
	var out: Dictionary = {}
	for w: Dictionary in m.get("wedges", []):
		if not bool(m.get("quiet", false)) or String(w["side"]) != "corp" or bool(w["under_needle"]):
			continue
		var say: Array[String] = []
		for b: String in w["buffs"]:
			if not FwPlay.MODE_SD.has(b):
				say.append(String(words.get(b, b)))
		if not say.is_empty():
			out[int(w["slot"])] = say
	return out


## The ring as a fight leaves it: whose wedge is whose, the count in its hub, and nothing else written on it.
static func after_fight(m: Dictionary) -> Dictionary:
	var out := m.duplicate()
	out["bare"] = true
	out["reach"] = []
	out["active_steps"] = []
	out.erase("forecast")
	return out


## The ring of a lost fight once our wedges went out: all plates are theirs, the count stays.
static func gone_out(m: Dictionary) -> Dictionary:
	var out := LockLosing.all_theirs(m)
	for k: String in ["ours_owned", "corp_owned", "needles"]:
		out[k] = m[k]
	out["bare_hub"] = false
	return out


## Our wedges by wheel position, from the top down both sides.
static func ours_from_top(m: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for w: Dictionary in m["wedges"]:
		if String(w["side"]) == "ours":
			out.append(int(w["slot"]))
	out.sort_custom(func(a: int, b: int) -> bool:
		var da := mini(a, 12 - a)
		var db := mini(b, 12 - b)
		return da < db if da != db else a < b)
	return out


## The forecast for the pen: {ours_owned, corp_owned, wedges: [{index, side, hp, block, statuses}]} after SEND IT (before the turn).
static func forecast_of(s: FwState, c: FwContent) -> Dictionary:
	var f: Dictionary = FwResolver.forecast(s, c)
	var after: FwState = f["after"]
	var ws: Array = []
	for i in after.wedges.size():
		var w: FwWedge = after.wedges[i]
		var sts: Dictionary = {}
		for k: String in STAT:
			sts[k] = int(w.st.get(k, 0))
		ws.append({"index": i, "side": "ours" if w.o == "P" else "corp", "hp": w.hp, "block": w.blk, "statuses": sts})
	return {"ours_owned": after.owned("P"), "corp_owned": after.owned("C"), "wedges": ws}


## The wheel angle (degrees) of a slot position: the generator's angWV, -90 + pos * 30.
static func angle_of(pos: int) -> int:
	return -90 + pos * 30


## A kit still's state.json made a model: the kit states carry no corp signature (the kit fight's enemy is the virus family, so VIRUS
## unless given) and no camera focus (the last take / loss / THREAT step, else the last step: the push-in's target).
static func from_kit_state(d: Dictionary, signature: String = "VIRUS") -> Dictionary:
	var m: Dictionary = d.duplicate(true)
	# just taken (FwWedge.fl, sits out this turn): the kit marks a change of owner since the turn started; after the spin the new
	# turn has begun and nothing is just taken any more
	var after_spin: bool = String(m.get("board_source", "")).begins_with("after the spin")
	for w: Dictionary in m.get("wedges", []):
		if not w.has("just_taken"):
			w["just_taken"] = bool(w.get("owner_changed_since_turn_start", false)) and not after_spin
	if not m.has("corp_signature"):
		m["corp_signature"] = signature
	if not m.has("camera_focus_wedge"):
		var focus: int = -1
		for st: Dictionary in m.get("active_steps", []):
			if String(st.get("kind", "")) in ["take", "loss", "threat"] and st.get("wedge") != null:
				focus = int(st["wedge"])
		if focus < 0:
			var steps: Array = m.get("active_steps", [])
			if not steps.is_empty() and (steps[steps.size() - 1] as Dictionary).get("wedge") != null:
				focus = int(steps[steps.size() - 1]["wedge"])
		m["camera_focus_wedge"] = focus
	return m
