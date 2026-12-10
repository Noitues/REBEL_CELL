class_name Boss1Panel
extends PanelContainer
## BV1: the AUTOCLAVE boss's readout on the Takeover fight screen, in the dimmed Hud card's place (right column): the phase and the
## owned counts that move it, the barriers, the coming quarantine (and the next ones), the seals standing and their life, the wedges
## the last END TURN wiped, the refusal of a sealed wedge, and END TURN as the only move once every corp wedge is sealed. Under it the
## dev panel: the five site toggles (a held site switches its ability off; a toggle between END TURNs only, page b1panel).
## Words through tr() / TextDb. Reads state only; a toggle is an intent upward (`dev:b1held:<site>:<0|1>`), never a state change.

signal intent(move: String)

const POS := Vector2(980, 150)
const WIDTH := 290.0
const SEP := 4
const EDGE_ALPHA := 0.9

var _head: Label = null
var _body: Label = null
var _rows: VBoxContainer = null
var _abil: VBoxContainer = null
var _dev_head: Label = null
var _toggles: Dictionary = {}
## BOSSUI1: the dev strip is on (b_game sets it); the toggles exist only then.
var dev: bool = false


func _init() -> void:
	name = "Boss1Panel"
	position = POS
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("panel", GlassPanel.make(Palette.NEON_VIOLET, Color(Palette.DESK_DARK, 0.9), 8.0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", SEP)
	add_child(v)
	_head = _label(UiTheme.LABEL, Palette.NEON_VIOLET)
	_head.name = "Head"
	v.add_child(_head)
	# VP1 (3A): the body is icon rows (`rows()`); the refusal, a sentence the player needs, stays a label under them
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override("separation", 2)
	v.add_child(_rows)
	_body = _label(UiTheme.CAPTION, Palette.TEXT_HI)
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body.custom_minimum_size = Vector2(WIDTH - 24.0, 0)
	v.add_child(_body)
	_abil = VBoxContainer.new()
	_abil.name = "Abilities"
	_abil.add_theme_constant_override("separation", 1)
	v.add_child(_abil)


func _label(step: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", UiTheme.font_px(step))
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_override("font", Palette.mono())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The wedge ids as "3, 4" (ascending; "-" when none).
static func ids_text(ids: Array) -> String:
	if ids.is_empty():
		return "-"
	var l: Array = ids.duplicate()
	IdSort.sort_ids(l)
	var parts: PackedStringArray = []
	for i in l:
		parts.append(str(int(i)))
	return ", ".join(parts)


## The panel's lines for fight state `s`: [head, body]. `last` = the END TURN just played (or null), `refuse` = the refusal of the
## wedge being aimed at ("" none). Pure text, so the flow test reads it.
static func lines(s: TakeoverState, C: TakeoverContent, last: TakeoverEvent, refuse: String) -> Array[String]:
	var at: Array = TakeoverBoss1.phase_at(s, C)
	var head: String = TranslationServer.translate("AUTOCLAVE  PHASE %d") % s.bp
	var out: PackedStringArray = []
	if s.bp < 3:
		out.append(TranslationServer.translate("You hold %d wedges. Phase %d begins at %d.") % [s.owned(), s.bp + 1, int(at[s.bp - 1])])
	else:
		out.append(TranslationServer.translate("You hold %d wedges.") % s.owned())
	var bars: Array = Boss1Pen.barrier_slots(s, C)
	out.append(TranslationServer.translate("BARRIERS  %d: a wedge carried across one is wiped clean.") % bars.size())
	var outs: Array = Boss1Pen.outlines(s, C)
	if not outs.is_empty():
		var now: Array = outs[0]
		var mine: Array = []
		for i in now:
			if s.segs[int(i)].is_ours():
				mine.append(i)
		var line: String = TranslationServer.translate("QUARANTINE COMING  wedges %s, sealed at END TURN.") % ids_text(now)
		if not mine.is_empty():
			line += " " + (TranslationServer.translate("Yours: %s.") % ids_text(mine))
		out.append(line)
		for k in range(1, outs.size()):
			out.append(TranslationServer.translate("THEN +%d  wedges %s") % [k, ids_text(outs[k])])
	var sealed: Array = s.sealed.duplicate()
	IdSort.sort_ids(sealed)
	for i in sealed:
		var who: String = TextDb.ui_text("B_B1_QUARANTINED") if s.segs[int(i)].is_ours() else TextDb.ui_text("B_WEDGE_SEALED")
		out.append(TranslationServer.translate("%s  wedge %d, %s") % [who, int(i), DefaceMarks.value_text(DefaceMarks.MODE_TURNS, Boss1Pen.life_of(s, int(i)))])
	if last != null and not last.b1x.is_empty():
		out.append(TranslationServer.translate("LAST END TURN  wedges %s crossed a barrier and were wiped.") % ids_text(last.b1x))
	if Boss1Pen.all_corp_sealed(s) and s.outcome == "":
		out.append(TranslationServer.translate("Every corp wedge is sealed: END TURN is your only move."))
	if refuse != "":
		out.append(refuse)
	return [head, "\n".join(out)]


## VP1 (3A): the panel as icon rows: [{key, line, tip, pips}] (a pictogram of the talent kit's family, ONE short line, the full words of
## `lines()` for that item as the hover, counters as pips [filled, total]). Same state reads as `lines()`.
static func rows(s: TakeoverState, C: TakeoverContent, last: TakeoverEvent, refuse: String) -> Array:
	var out: Array = []
	var at: Array = TakeoverBoss1.phase_at(s, C)
	var hold_tip: String = TranslationServer.translate("You hold %d wedges.") % s.owned()
	if s.bp < 3:
		var need: int = int(at[s.bp - 1])
		hold_tip = TranslationServer.translate("You hold %d wedges. Phase %d begins at %d.") % [s.owned(), s.bp + 1, need]
		out.append({"key": "pnl_held", "line": TranslationServer.translate("Hold %d of %d") % [s.owned(), need],
			"tip": hold_tip, "pips": [mini(s.owned(), need), need]})
	else:
		out.append({"key": "pnl_held", "line": TranslationServer.translate("Hold %d") % s.owned(), "tip": hold_tip, "pips": []})
	var bars: Array = Boss1Pen.barrier_slots(s, C)
	out.append({"key": "pnl_barrier", "line": TranslationServer.translate("Barriers"),
		"tip": TranslationServer.translate("BARRIERS  %d: a wedge carried across one is wiped clean.") % bars.size(), "pips": [bars.size(), bars.size()]})
	var outs: Array = Boss1Pen.outlines(s, C)
	if not outs.is_empty():
		var now: Array = outs[0]
		var tip: String = TranslationServer.translate("QUARANTINE COMING  wedges %s, sealed at END TURN.") % ids_text(now)
		var then: PackedStringArray = []
		for k in range(1, outs.size()):
			then.append(TranslationServer.translate("THEN +%d  wedges %s") % [k, ids_text(outs[k])])
		if not then.is_empty():
			tip += "\n" + "\n".join(then)
		out.append({"key": "pnl_quarantine", "line": TranslationServer.translate("Quarantine: %s") % ids_text(now), "tip": tip, "pips": []})
	var sealed: Array = s.sealed.duplicate()
	IdSort.sort_ids(sealed)
	for i in sealed:
		var life: int = Boss1Pen.life_of(s, int(i))
		var who: String = TextDb.ui_text("B_B1_QUARANTINED") if s.segs[int(i)].is_ours() else TextDb.ui_text("B_WEDGE_SEALED")
		out.append({"key": "pnl_sealed", "line": TranslationServer.translate("Sealed: wedge %d") % int(i),
			"tip": TranslationServer.translate("%s  wedge %d, %s") % [who, int(i), DefaceMarks.value_text(DefaceMarks.MODE_TURNS, life)],
			"pips": [life, life]})
	if last != null and not last.b1x.is_empty():
		out.append({"key": "pnl_wiped", "line": TranslationServer.translate("Wiped: %s") % ids_text(last.b1x),
			"tip": TranslationServer.translate("LAST END TURN  wedges %s crossed a barrier and were wiped.") % ids_text(last.b1x), "pips": []})
	if Boss1Pen.all_corp_sealed(s) and s.outcome == "":
		out.append({"key": "pnl_endturn", "line": TranslationServer.translate("Only move: END TURN"),
			"tip": TranslationServer.translate("Every corp wedge is sealed: END TURN is your only move."), "pips": []})
	return out


## BOSSUI1: the boss's abilities as facts of the fight: [{id, name, site, off, line}] in the rules' table order. `off` = its site is held.
static func ability_rows(s: TakeoverState, C: TakeoverContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not TakeoverBoss1.on(s):
		return out
	for k in C.boss1_abilities.size():
		var a: Dictionary = C.boss1_abilities[k]
		var off: bool = not TakeoverBoss1.ability_on(s, k, C)
		var nm: String = TextDb.ui_text("B_B1_" + String(a["id"]))
		out.append({"id": String(a["id"]), "name": nm, "site": String(a["site"]), "off": off,
			"line": "%s  %s  %s" % [nm, TranslationServer.translate("off at %s") % String(a["site"]) if not off else String(a["site"]),
				TranslationServer.translate("OFF") if off else TranslationServer.translate("ON")]})
	return out


## The words of the sealed-wedge refusal in a boss fight: the seal, how long it stands (the generic words say only "sealed").
static func sealed_why(s: TakeoverState, i: int) -> String:
	var turns: String = DefaceMarks.value_text(DefaceMarks.MODE_TURNS, Boss1Pen.life_of(s, i)) if TakeoverBoss1.on(s) else ""
	if turns == "":
		return TranslationServer.translate("Sealed: nothing touches it.")
	return TranslationServer.translate("Wedge %d is sealed by the quarantine: nothing touches it for %s. END TURN lets it fall.") % [i, turns]


## Refreshes the text and the toggles from the state.
func sync(s: TakeoverState, C: TakeoverContent, last: TakeoverEvent, refuse: String) -> void:
	var l: Array[String] = lines(s, C, last, refuse)
	_head.text = l[0]
	_body.text = refuse
	_body.visible = refuse != ""
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for r in rows(s, C, last, refuse):
		var row: BIconRow = BIconRow.new().setup(String(r["key"]), Palette.NEON_VIOLET, String(r["line"]), String(r["tip"]), Palette.TEXT_HI,
			UiTheme.font_px(UiTheme.CAPTION), r["pips"])
		_rows.add_child(row)
	_rows.tooltip_text = l[1]
	for c in _abil.get_children():
		_abil.remove_child(c)
		c.queue_free()
	for r in ability_rows(s, C):
		var al: Label = _label(UiTheme.CAPTION, Palette.TEXT_LO if bool(r["off"]) else Palette.TEXT_HI)
		al.text = String(r["line"])
		al.tooltip_text = TranslationServer.translate("Held site %s switches this ability off.") % String(r["site"])
		al.mouse_filter = Control.MOUSE_FILTER_PASS
		_abil.add_child(al)
	_sync_dev(s, C)


## The dev toggles: built on the first dev pass, hidden (and kept) when the strip goes off; never made on the player path.
func _sync_dev(s: TakeoverState, C: TakeoverContent) -> void:
	if not dev:
		if _dev_head != null:
			_dev_head.visible = false
			for site in _toggles:
				(_toggles[site] as CheckBox).visible = false
		return
	var v: Node = _abil.get_parent()
	if _dev_head == null:
		_dev_head = _label(UiTheme.CAPTION, Palette.TEXT_LO)
		_dev_head.name = "DevHead"
		_dev_head.text = TranslationServer.translate("DEV: SITES HELD (a held site switches its ability off)")
		_dev_head.autowrap_mode = TextServer.AUTOWRAP_WORD
		_dev_head.custom_minimum_size = Vector2(WIDTH - 24.0, 0)
		v.add_child(_dev_head)
	_dev_head.visible = true
	var held: Dictionary = s.b1["held"]
	if _toggles.is_empty():
		for a in C.boss1_abilities:
			var site: String = String(a["site"])
			var b := CheckBox.new()
			b.name = "Toggle_" + site
			b.text = "%s  %s" % [site, TextDb.ui_text("B_B1_" + String(a["id"]))]
			b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
			b.add_theme_font_override("font", Palette.mono())
			b.toggled.connect(func(on: bool) -> void: intent.emit("dev:b1held:%s:%d" % [site, 1 if on else 0]))
			v.add_child(b)
			_toggles[site] = b
	for site in _toggles:
		(_toggles[site] as CheckBox).visible = true
		(_toggles[site] as CheckBox).set_pressed_no_signal(held.has(site))
