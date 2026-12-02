class_name RaidLookMarks
extends RefCounted
## What the raid look shows (set 7, direction C), as plain data from the raid's state and records: the folded work
## order's corner and the unfolded order's rows, the strip's core cells and round diamonds, the CREW roster (full
## roster, designer ruling 4), the v4 icon of each corp unit, the playback's kill crosses, tallies and chain pills,
## and the after-action report's pencil. Pure and static (no nodes, no RNG): the look's draw code only places what
## this returns, so every rule here has a test (test_raid_look.gd). Reads state; never changes it.

## Roster states: on the map (a pencil tick under the sticker), fielded but not placed, not in this raid (grey).
## RV1: the procs the raid shows as a notice on the post that earned them (the frame's `fired` ids).
const NOTICE_PROCS: Array[String] = [RaidRoundResolver.P_CHAIN_RUNNER, RaidRoundResolver.P_OVERRIDE]

const PLACED := "placed"
const BENCH := "bench"
const AWAY := "away"
## Round diamonds.
const ROUND_DONE := "done"
const ROUND_NOW := "now"
const ROUND_TO_COME := "to_come"
## Work order row states.
const ROW_DONE := "done"
const ROW_NOW := "now"
const ROW_TO_COME := "to_come"
## Report pencil kinds: a loop round the value, a tick after it, a heart and a tick after it.
const MARK_CIRCLE := "circle"
const MARK_TICK := "tick"
const MARK_HEART_TICK := "heart_tick"
## The separator of an operative's act label ("KAI + SMG*", RaidActs) and of a chain's name ("HELD + BOMBARD").
const PLUS := " + "


## The units of work order row `row` ({round, lanes: {lane: {kind: n}}}) summed over its lanes: [{k, n}] in content
## id order.
static func round_units(row: Dictionary) -> Array[Dictionary]:
	var sum: Dictionary = {}
	for ln in row.get("lanes", {}):
		for kd in row["lanes"][ln]:
			sum[String(kd)] = int(sum.get(String(kd), 0)) + int(row["lanes"][ln][kd])
	var kinds: Array = sum.keys()
	IdSort.sort_ids(kinds)
	var out: Array[Dictionary] = []
	for kd in kinds:
		out.append({"k": String(kd), "n": int(sum[kd])})
	return out


## The unit count of `units` ([{k, n}]).
static func count(units: Array) -> int:
	var n: int = 0
	for u in units:
		n += int(u["n"])
	return n


## The folded order's corner for rows `rows` (BRaidWorkOrder.rows_of) at round `round_now` (0 = the briefing: round
## 1 is next): {round, units, next_round (0 = none), next: [{k, n}]}.
static func corner(rows: Array, round_now: int) -> Dictionary:
	var r: int = clampi(maxi(1, round_now), 1, maxi(1, rows.size()))
	var now: Array[Dictionary] = round_units(rows[r - 1]) if r - 1 < rows.size() else ([] as Array[Dictionary])
	var nx: int = r + 1 if r < rows.size() else 0
	return {"round": r, "units": count(now), "next_round": nx, "next": round_units(rows[nx - 1]) if nx > 0 else ([] as Array[Dictionary])}


## The unfolded order's rows: [{round, state, units, lanes: [{lane, kinds: [{k, n}]}]}] (lanes A, B, ... in order).
static func doc_rows(rows: Array, round_now: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in rows:
		var n: int = int(row["round"])
		var lanes: Array = (row["lanes"] as Dictionary).keys()
		IdSort.sort_ids(lanes)
		var ls: Array[Dictionary] = []
		for ln in lanes:
			ls.append({"lane": char(64 + int(ln)), "kinds": round_units({"lanes": {ln: row["lanes"][ln]}})})
		var state: String = ROW_TO_COME
		if n < round_now:
			state = ROW_DONE
		elif n == maxi(1, round_now):
			state = ROW_NOW
		out.append({"round": n, "state": state, "units": count(round_units(row)), "lanes": ls})
	return out


## The core tape: one cell per core point, true = still standing.
static func core_cells(core: int, core_max: int) -> Array[bool]:
	var out: Array[bool] = []
	for i in maxi(0, core_max):
		out.append(i < core)
	return out


## The round diamonds for round `now` of `rounds`.
static func round_marks(now: int, rounds: int) -> Array[String]:
	var out: Array[String] = []
	for i in maxi(0, rounds):
		out.append(ROUND_DONE if i + 1 < now else (ROUND_NOW if i + 1 == now else ROUND_TO_COME))
	return out


## The glyph of weapon `key`: its own, else its first role's, else "" (the tag shows its abbreviation).
static func weapon_glyph(look: RaidLook, k: RaidContent, key: String) -> String:
	if look.weapon_glyphs.has(key):
		return String(look.weapon_glyphs[key])
	var w: BWeaponData = k.weapons.get(key) if k != null else null
	if w != null:
		for r in w.roles:
			if look.role_glyphs.has(String(r)):
				return String(look.role_glyphs[String(r)])
	return ""


## RV1: the live feed's pips of a unit's frame letters `st`: [{letter, color}] for each of the six C6 states (the letters with a
## RaidLook.status_colors entry), in the letters' order.
static func status_pips(look: RaidLook, st: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in st.length():
		var ch: String = st[i]
		if look.status_colors.has(ch):
			out.append({"letter": ch, "color": Color(look.status_colors[ch])})
	return out


## RV1: the beam colour of weapon `key` (RaidLook.beam_colors), `fallback` for a weapon with none (every beam but PRISM).
static func beam_color(look: RaidLook, key: String, fallback: Color) -> Color:
	return look.beam_colors[key] if look.beam_colors.has(key) else fallback


## RV1: the key of the weapon docked on cell `cell` (the shooter of a pop: its `from`), "" when none is (a device, an
## operative's own shot, or a raid without dock sockets).
static func weapon_key_at(model: BRaidPlaceModel, cell: int) -> String:
	if model == null or cell < 0:
		return ""
	for p in model.pieces():
		if String(p["kind"]) == BRaidPlaceModel.WEAPON and int(p["at"]) == cell:
			return String(p["key"])
	return ""


## The short tag of weapon `key` (its abbreviation; drawn when it has no glyph).
static func weapon_abbr(k: RaidContent, key: String) -> String:
	var w: BWeaponData = k.weapons.get(key) if k != null else null
	return w.abbr if w != null and w.abbr != "" else key.left(3)


## The CREW roster (option B: the whole crew, in crew order): [{id, cs, cls, lv, state, cell, site, weapons:
## [{key, glyph, abbr, st, pid}]}]. `crew` = the campaign's BOperativeState list; `s` = the raid shown (null = none):
## an operative in its ops is fielded (placed when it has a spot), the rest are away (`sites`: crew id -> where it is,
## written in red pencil). Ops are matched by `crew_of` (raid op id -> crew id, BRaidView.crew_ids; S8e) when given,
## else by callsign (the raid numbers its ops itself, RaidSetup). A fielded operative's gear is the weapons it holds
## (pid "w:ID", the view's hold seam); an away one's its starters (pid "").
static func roster(crew: Array, s: BRaidState, k: RaidContent, look: RaidLook, sites: Dictionary = {},
		crew_of: Dictionary = {}) -> Array[Dictionary]:
	var ops: Dictionary = {}
	if s != null:
		for o in s.d.get("ops", []):
			if crew_of.is_empty():
				ops[String(o["cs"])] = o
			elif int(crew_of.get(int(o["id"]), -1)) >= 0:
				ops[int(crew_of[int(o["id"])])] = o
	var out: Array[Dictionary] = []
	for x in crew:
		var op: BOperativeState = x
		var e: Dictionary = {"id": op.id, "cs": op.cs, "cls": op.cls, "lv": op.lv, "state": AWAY, "cell": -1,
			"site": String(sites.get(op.id, "")), "weapons": [] as Array[Dictionary]}
		var gear: Array[Dictionary] = []
		var mk: Variant = op.cs if crew_of.is_empty() else op.id
		if ops.has(mk):
			var o: Dictionary = ops[mk]
			var oid: int = int(o["id"])
			e["lv"] = int(o.get("lv", op.lv))
			e["cell"] = int(o["spot"]) if o.get("spot") != null else -1
			e["state"] = PLACED if int(e["cell"]) >= 0 else BENCH
			var held: Array = (s.d.get("wpns", []) as Array).filter(func(w: Dictionary) -> bool:
				return w.get("hold") != null and int(w["hold"]) == oid)
			held.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
			for w in held:
				var gw: Dictionary = _gear(look, k, String(w["k"]), int(w.get("st", 1)))
				gw["pid"] = "w:%d" % int(w["id"])
				gear.append(gw)
		else:
			for i in op.starters.size():
				var st: int = int((op.sst as Array)[i]) if op.sst is Array and i < (op.sst as Array).size() else 1
				gear.append(_gear(look, k, String(op.starters[i]), st))
		e["weapons"] = gear
		out.append(e)
	return out


static func _gear(look: RaidLook, k: RaidContent, key: String, st: int) -> Dictionary:
	return {"key": key, "glyph": weapon_glyph(look, k, key), "abbr": weapon_abbr(k, key), "st": maxi(1, st), "pid": ""}


## The v4 icon type (RaidVehicle) of corp unit kind `kind`.
static func unit_type(look: RaidLook, kind: String) -> String:
	return String(look.unit_types.get(kind, RaidVehicle.HEAVY))


## The icon type of a frame unit `u` ({k, sh, hid, bodies}): the base type of its kind, swapped for the state variant
## (RU1: walker_shield while its shield pool holds, rover_hidden while STEALTH hides it, swarm / swarm2 / swarm1 by
## bodies left). Any other type, and a unit with none of those states, keeps the base icon.
static func unit_icon_type(look: RaidLook, u: Dictionary) -> String:
	var t: String = unit_type(look, String(u.get("k", "")))
	if t == RaidVehicle.WALKER and int(u.get("sh", 0)) > 0:
		return RaidVehicle.WALKER_SHIELD
	if t == RaidVehicle.ROVER and bool(u.get("hid", false)):
		return RaidVehicle.ROVER_HIDDEN
	if t == RaidVehicle.SWARM:
		match clampi(int(u.get("bodies", 0)), 0, 3):
			2:
				return RaidVehicle.SWARM2
			1:
				return RaidVehicle.SWARM1
	return t


## VP1 (4A): a swarm pack draws as ONE mark. `units` (frame units) with every pack ("pk" >= 0) reduced to its first body
## (the lowest id, so the pack's mark stays put while bodies die behind it); other units pass through, in order.
static func pack_leads(units: Array) -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for u in units:
		var pk: int = int(u.get("pk", -1))
		if pk >= 0:
			if seen.has(pk):
				continue
			seen[pk] = true
		out.append(u)
	return out


## A frame unit's status letters `st` ("H", "S", "J": held, slowed, jammed) as {ring: the baked ring statuses (the
## first one draws), pips: the letters with no baked ring}, in the letters' order.
static func unit_statuses(look: RaidLook, st: String) -> Dictionary:
	var ring: Array[String] = []
	var pips: Array[String] = []
	for i in st.length():
		var ch: String = st[i]
		if look.status_rings.has(ch):
			ring.append(String(look.status_rings[ch]))
		else:
			pips.append(ch)
	return {"ring": ring, "pips": pips}


## The health share (0..1) of a unit of kind `kind` with `hp` left, against its kind's health at level `lv`.
static func unit_hp(k: RaidContent, lv: BRaidConfigData, kind: String, hp: int) -> float:
	var u: BUnitData = k.units.get(kind) if k != null else null
	var full: int = 0
	if u != null:
		full = k.lever(lv, u.hp_lever) if lv != null and u.hp_lever != "" else u.hp_value
	full = maxi(full, hp)
	return clampf(float(hp) / float(full), 0.0, 1.0) if full > 0 else 0.0


## The kills of round record `ev` on tick `t`.
static func kills_at(ev: Dictionary, t: int) -> Array:
	return (ev.get("kills", []) as Array).filter(func(x: Dictionary) -> bool: return on_tick(x, t))


## PTT2 (wheel2 QUICK DRAW): does kill `x` show on frame `t`? Its own tick; a tick-0 kill (the pre-pass before anything enters) shows
## in the tick-1 frame, where its pops and calls are.
static func on_tick(x: Dictionary, t: int) -> bool:
	var kt: int = int(x.get("tick", -1))
	return kt == t or (kt == 0 and t == 1)


## The callsign that made kill `x` ("" = a device or the HQ, not an operative).
static func killer(x: Dictionary) -> String:
	var by: String = String(x.get("by", ""))
	return by.get_slice(PLUS, 0) if by.contains(PLUS) else ""


## Each operative's kills in round record `ev` up to and including tick `t` (t < 0 = the whole round): {cs: n}.
static func kill_tally(ev: Dictionary, t: int = -1) -> Dictionary:
	var out: Dictionary = {}
	for x in ev.get("kills", []):
		if t >= 0 and int(x.get("tick", -1)) > t:
			continue
		var cs: String = killer(x)
		if cs != "":
			out[cs] = int(out.get(cs, 0)) + 1
	return out


## A chain callout `nm` x `n` as a pill: {tokens: [{glyph, word}], n}: each token of the chain's name ("HELD +
## BOMBARD") is its glyph where the look has one (the pip letter "H" for HELD), else its word.
static func chain_pill(look: RaidLook, nm: String, n: int) -> Dictionary:
	var tokens: Array[Dictionary] = []
	for part in nm.split(PLUS.strip_edges(), false):
		var w: String = part.strip_edges()
		if w == "":
			continue
		var g: String = String(look.chain_tokens.get(w, ""))
		tokens.append({"glyph": g, "word": w})
	return {"tokens": tokens, "n": n}


## The Cell's pencil on the after-action report `a` (BCampaignState.after): [{row, kind}] by fact row label
## (BRaidFacts.rows): a loop round the kills, a tick when nothing leaked, a heart and a tick when the HQ took no
## damage.
static func report_marks(a: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if int(a.get("killed", 0)) > 0:
		out.append({"row": String(TranslationServer.translate("KILLED")), "kind": MARK_CIRCLE})
	if int(a.get("leaked", 0)) == 0:
		out.append({"row": String(TranslationServer.translate("LEAKED")), "kind": MARK_TICK})
	if int(a.get("hqDmg", 0)) == 0:
		out.append({"row": String(TranslationServer.translate("HQ DAMAGE")), "kind": MARK_HEART_TICK})
	return out


## True when the raid of record `a` was held (the report carries the HELD sticker).
static func held(a: Dictionary) -> bool:
	return String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD
