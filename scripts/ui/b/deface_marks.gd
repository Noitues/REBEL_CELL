class_name DefaceMarks
extends RefCounted
## What the Deface v3 look draws on the Takeover wheel (TAKEOVER_PORT_SPEC 1-4, v3 NOTES), read from the fight
## state, the session's view API and the END TURN forecast, never computed on its own: the material of each
## wedge, your status stickers with their pencil values, the forecast marks at rest, the numbered hover steps, the
## aim (legal loops, the WORM picks in the session's order, the reason a wedge refuses the program) and the win /
## loss stamp. Pure: the fight view (b_fight_view.gd) only places and draws what these return.

## Wedge materials: your vinyl sticker, corp enamel, corp enamel under its seal lid.
const WEDGE_OURS := "ours"
const WEDGE_CORP := "corp"
const WEDGE_SEALED := "corp_sealed"
## Sticker ids for the wheel things that are not statuses (virus count, guard, mark, delayed charges).
const ST_VIRUS := "VIRUS"
const ST_BLOCK := "BLOCK"
const ST_MARK := "MARK"
const ST_BOMB := "BOMB"
const ST_LOCK := "LOCK"
## Pencil value modes (DefaceLook.value_mode).
const MODE_STACKS := "stacks"
const MODE_TURNS := "turns"
const MODE_NONE := "none"
## Pencil inks of a mark (GreasePencilMark.Ink PLAN = yellow, THREAT = red).
const INK_PLAN := "plan"
const INK_THREAT := "threat"
## Forecast mark kinds.
const MARK_TAKEN := "taken"
const MARK_LOST := "lost"
const MARK_HP := "hp"
## The charge kind of a TIME BOMB (TakeoverOpCharge).
const CHARGE_BOMB := "bomb"


## The material of wedge `owner` / sealed: yours is vinyl, the corp's enamel (its seal is the enamel lid).
static func wedge_kind(ours: bool, sealed: bool) -> String:
	if ours:
		return WEDGE_OURS
	return WEDGE_SEALED if sealed else WEDGE_CORP


## Your stickers on segment `i` in a fixed order (virus, block, mark, charges, then statuses by id): each
## {id, word, color, value (the pencil text, "" for none)}. Statuses the content does not list (internal counters)
## draw nothing.
static func status_stickers(s: TakeoverState, i: int, C: TakeoverContent, look: DefaceLook) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var g: TakeoverSegmentState = s.segs[i]
	if g.virus > 0:
		out.append(_sticker(ST_VIRUS, TranslationServer.translate("VIRUS"), "buff", look, value_text(MODE_STACKS, g.virus)))
	var guard: int = int(s.guard.get(i, 0))
	if guard > 0:
		out.append(_sticker(ST_BLOCK, TranslationServer.translate("BLOCK"), "buff", look, value_text(MODE_STACKS, guard)))
	if s.marks.has(i):
		out.append(_sticker(ST_MARK, TranslationServer.translate("MARK"), "debuff", look, ""))
	for ch in s.charges:
		if int(ch["i"]) != i:
			continue
		if String(ch.get("k", "")) == CHARGE_BOMB:
			out.append(_sticker(ST_BOMB, TranslationServer.translate("TIME BOMB"), "debuff", look,
				charge_text(int(ch["left"]), -int(ch.get("dmg", 0)))))
		else:
			out.append(_sticker(ST_LOCK, TranslationServer.translate("TIME LOCK"), "buff", look,
				charge_text(int(ch["left"]), int(ch.get("hp", 0)))))
	var keys: Array = g.st.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		var d: BStatusData = C.statuses.get(String(k), null)
		if d == null or int(g.st[k]) <= 0:
			continue
		out.append(_sticker(String(k), TextDb.t(d, "display_name"), d.side, look,
			value_text(look.value_mode(String(k), d.duration_rule), int(g.st[k]))))
	return out


## Your runner statuses (the stickers by RAM), by id: {id, word, color, value}.
static func runner_stickers(s: TakeoverState, C: TakeoverContent, look: DefaceLook) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys: Array = s.rs.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		var d: BStatusData = C.statuses.get(String(k), null)
		var v: Variant = s.rs[k]
		if d == null or not (v is int) or int(v) <= 0:
			continue
		out.append(_sticker(String(k), TextDb.t(d, "display_name"), d.side, look,
			value_text(look.value_mode(String(k), d.duration_rule), int(v))))
	return out


static func _sticker(id: String, word: String, side: String, look: DefaceLook, value: String) -> Dictionary:
	return {"id": id, "word": word.to_upper(), "color": look.status_color(id, side), "value": value}


## The pencil value of a status: "x2" for stacks, "1 turn" / "3 turns", "" for none.
static func value_text(mode: String, v: int) -> String:
	match mode:
		MODE_NONE:
			return ""
		MODE_TURNS:
			return TranslationServer.translate("1 turn") if v == 1 else TranslationServer.translate("%d turns") % v
	return "x%d" % v


## The pencil of a delayed charge: "2 turns, then -6" (the countdown is forecast).
static func charge_text(left: int, amount: int) -> String:
	return TranslationServer.translate("%s, then %s") % [value_text(MODE_TURNS, left), TextDb.signed(amount)]


## The pencil "1 turn" by your walls (a player wall lasts the turn: the resolver clears them at its end).
static func wall_text() -> String:
	return value_text(MODE_TURNS, 1)


## The forecast at rest (B-088): each wedge COMMIT changes carries one mark, in segment order: {seg, kind, text,
## ink, arrow}. Unchanged wedges carry nothing. `s` is the fight now, `t` the forecast's state after COMMIT. CO2 batch 2
## (A-210, no pointing arrows): `arrow` is always false; an HP change is its pencilled number at the wedge, no arrow in.
static func forecast_marks(s: TakeoverState, t: TakeoverState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in s.segs.size():
		var a: TakeoverSegmentState = s.segs[i]
		var b: TakeoverSegmentState = t.segs[i]
		if a.is_ours() and not b.is_ours():
			out.append({"seg": i, "kind": MARK_LOST, "ink": INK_THREAT, "arrow": false,
				"text": TranslationServer.translate("LOST %d HP") % -s.cfg.hp_per_loss if s.cfg.hp_per_loss > 0
					else TranslationServer.translate("LOST")})
		elif not a.is_ours() and b.is_ours():
			out.append({"seg": i, "kind": MARK_TAKEN, "ink": INK_PLAN, "arrow": false, "text": TranslationServer.translate("TAKEN")})
		elif a.hp != b.hp:
			var good: bool = (b.hp < a.hp) != a.is_ours()
			out.append({"seg": i, "kind": MARK_HP, "ink": INK_PLAN if good else INK_THREAT, "arrow": false, "text": str(b.hp)})
	return out


## CO2 batch 1 (tag clutter rule, TagRule.FOCUS): the forecast marks a view lays given the wedge under the mouse
## (`hover`, -1 = none). At rest (no hover) the plan's marks stay (the COMMIT queue is the plan); while a wedge is hovered
## the other wedges' marks step back, so the only pencil tags are the hovered wedge's own steps. `marks` is
## forecast_marks' result.
static func focus_marks(marks: Array[Dictionary], hover: int) -> Array[Dictionary]:
	if hover < 0:
		return marks
	var out: Array[Dictionary] = []
	for m in marks:
		if int(m["seg"]) == hover:
			out.append(m)
	return out


## True when trace entry `e` is bad for you (red pencil): a health loss, a flip to the corp, damage to your wedge
## or repair of the corp's.
static func step_bad(e: Dictionary, target_ours: bool) -> bool:
	var kd: String = String(e["kind"])
	if kd == TakeoverForecast.KIND_HEALTH:
		return int(e["amount"]) < 0
	if kd == TakeoverForecast.KIND_FLIP:
		return int(e["amount"]) != 1
	if kd == TakeoverForecast.KIND_VIRUS:
		return false
	return (kd == TakeoverForecast.KIND_DAMAGE) == target_ours


## The pencil effect word of a trace entry: "-3", "+2", "+1V", TAKEN / RETAKEN, "-1 HP".
static func step_word(e: Dictionary) -> String:
	var a: int = int(e["amount"])
	match String(e["kind"]):
		TakeoverForecast.KIND_DAMAGE:
			return TextDb.signed(-a)
		TakeoverForecast.KIND_HEAL:
			return TextDb.signed(a)
		TakeoverForecast.KIND_VIRUS:
			return TextDb.signed(a) + "V"
		TakeoverForecast.KIND_FLIP:
			return TranslationServer.translate("TAKEN") if a == 1 else TranslationServer.translate("RETAKEN")
		TakeoverForecast.KIND_HEALTH:
			return TranslationServer.translate("%s HP") % TextDb.signed(a)
	return str(a)


## The numbered steps feeding wedge `hover` (forecast on hover), in the trace's resolution order: each {n (the A3
## step.order), src_seg, target, word, ink}. `s` is the fight now (who owns the wedge).
static func hover_steps(trace: Array, s: TakeoverState, hover: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if hover < 0:
		return out
	for e in trace:
		if int(e["target"]) != hover:
			continue
		out.append({"n": String(e["n"]), "src_seg": int(e["src_seg"]), "target": hover, "word": step_word(e),
			"ink": INK_THREAT if step_bad(e, s.segs[hover].is_ours()) else INK_PLAN})
	return out


## The aim while program `c` is held and wedge `hover` is under the mouse (-1 = none): {legal: the wedges it can
## stick to (index order: the loops), picks: [{seg, n}] in the session's preview order (n = 1 for the picked
## target; WORM's selector adds the rest), why: the session's refusal for `hover` ({} when legal), reason: its
## words (red pencil at the wedge)}.
static func aim(fs: TakeoverSession, c: TakeoverCardState, hover: int) -> Dictionary:
	var legal: Array[int] = []
	for i in fs.s.segs.size():
		if fs.can_target(c, i):
			legal.append(i)
	var picks: Array[Dictionary] = []
	var why: Dictionary = {}
	if hover >= 0:
		why = fs.target_why(c, hover)
		if why.is_empty():
			var n: int = 0
			for j in fs.preview_targets(c, hover):
				n += 1
				picks.append({"seg": int(j), "n": n})
	return {"legal": legal, "picks": picks, "why": why, "reason": reason(why)}


## SC4a: the picks of `aim` worded for the panel, "TYPE n" in the wheel's own numbers (the `n` of each pick, which is what the
## numbered wedge circles show), in list order. `segs` = the fight's segments.
static func pick_words(a: Dictionary, segs: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	for p in a["picks"]:
		out.append("%s %d" % [segs[int(p["seg"])].type, int(p["n"])])
	return out


## The words of a target refusal (the session's target_why; "" when it is legal): the rule's words, per code.
static func reason(why: Dictionary) -> String:
	return "" if why.is_empty() else BWords.why(why)


## The result stamp of a finished fight: {stamp (the sticker on the hub), pencil (the yellow / red pencil word),
## won}; {} while it runs. CO2 batch 1 (A-210, no duplicate labels): the stamp is the one statement of the result, so the
## pencil word is empty while the stamp shows (OURS NOW said the same thing as WHEEL TAKEN); the win's pencil ring stays.
static func outcome_stamp(s: TakeoverState) -> Dictionary:
	if s.outcome == "":
		return {}
	var won: bool = s.outcome == "won"
	return {"won": won, "stamp": TranslationServer.translate("WHEEL TAKEN") if won else TranslationServer.translate("FIGHT LOST"),
		"pencil": ""}


# ---------------------------------------------------------------- PTF1 CB14: the hover forecast (grease pen)

## The forecast mark categories (the pencil colour: red / green / yellow / purple).
const CAT_DAMAGE := "damage"
const CAT_HEAL := "heal"
const CAT_DEF := "def"
const CAT_OTHER := "other"


## The pencil ink of a forecast category.
static func cat_ink(cat: String) -> GreasePencilMark.Ink:
	match cat:
		CAT_DAMAGE:
			return GreasePencilMark.Ink.THREAT
		CAT_HEAL:
			return GreasePencilMark.Ink.GAIN
		CAT_DEF:
			return GreasePencilMark.Ink.BLOCK  # PTK1 CB30.8: block is the blue line
	return GreasePencilMark.Ink.ARCANE


## The segments that act this turn, in the trace's resolution order (each once, at its first entry): index + 1 is its "#N".
static func acting_order(trace: Array) -> Array[int]:
	var out: Array[int] = []
	for e in trace:
		var src: int = int(e["src_seg"])
		if src >= 0 and not out.has(src):
			out.append(src)
	return out


## Segment `seg`'s "#N" (1-based place in this turn's resolution order), 0 when it does not act.
static func order_of(trace: Array, seg: int) -> int:
	return acting_order(trace).find(seg) + 1


## The forecast mark kinds (PTK1 CB30): a number change beside a wedge's value, the runner's Integrity, a BLOCK, a status.
const FK_VALUE := "value"
const FK_HEALTH := "health"
const FK_BLOCK := "block"
const FK_STATUS := "status"


## The wedge that acts on `seg` this turn (the first trace entry with a source that targets it), -1 when none: the source icon a
## BLOCK or status line starts from.
static func acting_on(trace: Array, seg: int) -> int:
	for e in trace:
		if int(e["target"]) == seg and int(e["src_seg"]) >= 0 and int(e["src_seg"]) != seg:
			return int(e["src_seg"])
	return -1


## Hovering segment `seg`: every effect going in or out of it, in the trace's order: each {from (acting segment, -1 none),
## to (target segment, -1 = the runner's health), word (what the pen writes), cat, kind (FK_*), name, amt}. The trace carries hit
## points, virus, flips and health; the BLOCK and status changes are read from the forecast's end board `t` against the board
## now `s`, their source the wedge acting on `seg` (`acting_on`, -1 none). PTK1 CB30: block writes "BLOCK x3", a status "NAME x1".
static func hover_forecast(trace: Array, s: TakeoverState, t: TakeoverState, seg: int, C: TakeoverContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if seg < 0 or seg >= s.segs.size():
		return out
	for e in trace:
		var tgt: int = int(e["target"])
		var src: int = int(e["src_seg"])
		if tgt != seg and src != seg:
			continue
		var kd: String = String(e["kind"])
		if kd == TakeoverForecast.KIND_FLIP:
			continue  # PTK2 FC3: no TAKEN word; SEND IT's green oval / red X say the flip
		var cat: String = CAT_OTHER
		if kd == TakeoverForecast.KIND_DAMAGE or (kd == TakeoverForecast.KIND_HEALTH and int(e["amount"]) < 0):
			cat = CAT_DAMAGE
		elif kd == TakeoverForecast.KIND_HEAL or kd == TakeoverForecast.KIND_HEALTH:
			cat = CAT_HEAL
		out.append({"from": src, "to": tgt, "word": step_word(e), "cat": cat, "kind": FK_HEALTH if tgt < 0 else FK_VALUE, "name": "", "amt": int(e["amount"])})
	var dg: int = int(t.guard.get(seg, 0)) - int(s.guard.get(seg, 0))
	if dg != 0:
		var gamt: int = maxi(int(t.guard.get(seg, 0)), int(s.guard.get(seg, 0)))
		out.append({"from": acting_on(trace, seg), "to": seg, "word": TranslationServer.translate("BLOCK x%d") % gamt, "cat": CAT_DEF,
			"kind": FK_BLOCK, "name": "BLOCK", "amt": gamt})
	var ids: Array = s.segs[seg].st.keys()
	for k in t.segs[seg].st.keys():
		if not ids.has(k):
			ids.append(k)
	IdSort.sort_ids(ids)
	for k in ids:
		var d: int = int(t.segs[seg].st.get(k, 0)) - int(s.segs[seg].st.get(k, 0))
		var sd: BStatusData = C.statuses.get(String(k), null) if C != null else null
		if d == 0 or sd == null:
			continue
		var nm: String = TextDb.t(sd, "display_name").to_upper()
		var samt: int = maxi(int(t.segs[seg].st.get(k, 0)), int(s.segs[seg].st.get(k, 0)))
		out.append({"from": acting_on(trace, seg), "to": seg, "word": TranslationServer.translate("%s x%d") % [nm, samt], "cat": CAT_OTHER,
			"kind": FK_STATUS, "name": nm, "amt": samt})
	return out


## Hovering SEND IT: {order: {seg: n} for every acting segment, strike: [{seg, from, to}] for every segment whose hit points
## change (the value now and its final one), lose: [seg] you lose, gain: [seg] you take}. `s` now, `t` the forecast's board.
static func send_forecast(trace: Array, s: TakeoverState, t: TakeoverState) -> Dictionary:
	var order: Dictionary = {}
	var acting: Array[int] = acting_order(trace)
	for k in acting.size():
		order[acting[k]] = k + 1
	var strike: Array[Dictionary] = []
	var lose: Array[int] = []
	var gain: Array[int] = []
	for i in s.segs.size():
		var a: TakeoverSegmentState = s.segs[i]
		var b: TakeoverSegmentState = t.segs[i]
		if a.hp != b.hp:
			strike.append({"seg": i, "from": a.hp, "to": b.hp})
		if a.is_ours() and not b.is_ours():
			lose.append(i)
		elif not a.is_ours() and b.is_ours():
			gain.append(i)
	return {"order": order, "strike": strike, "lose": lose, "gain": gain}
