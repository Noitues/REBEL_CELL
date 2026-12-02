class_name BFightAssistPanel
extends VBoxContainer
## AV1 (prototype G3, lever assist2): the "Bench assists" panel of a street fight, beside "Active from talents". One block per bench
## operative: callsign, class, uses left, one short line (the class effect plus its riders), then one button per legal wedge (dimmed with
## the reason when it cannot be used). Hovering a button shows the exact forecast (TakeoverAssist.forecast: preview == result). A view:
## it reads the fight and emits `intent("assist:OID@WEDGE")`; it changes nothing.

## The player pressed a wedge button (the move text).
signal intent(move: String)

const TEXT_PX := 11
const WRAP_W := 270.0
const INK := Palette.TEXT_HI
const DIM := Palette.TEXT_LO
const YELLOW := Palette.CELL_ACID

var _s: TakeoverState = null
var _c: TakeoverContent = null
var _fc_label: Label = null


## The panel rows as data: [{oid, cs, cls, left, uses, why, targets, line}] for every bench operative of fight `s`, in bench order.
## `why` is the rules' code ("" = usable), `line` the worded effect with riders. [] when the fight has no bench (lever off).
static func data(s: TakeoverState) -> Array:
	var out: Array = []
	if s == null or s.cfg.assists.is_empty():
		return out
	var as_cfg: Dictionary = s.cfg.assists
	for a in as_cfg.get("list", []):
		var row: Dictionary = a
		out.append({"oid": int(row["oid"]), "cs": String(row["cs"]), "cls": String(row["cls"]), "left": TakeoverAssist.left(s, row),
			"uses": int(as_cfg["uses"]), "why": TakeoverAssist.why(s, row), "targets": TakeoverAssist.targets(s, int(row["oid"])),
			"line": line_of(row, as_cfg)})
	return out


## One short line: what the class assist does (with the fight's numbers) and what its riders add.
static func line_of(a: Dictionary, as_cfg: Dictionary) -> String:
	var t: String = ""
	match String(a["cls"]):
		BenchAssist.CLS_SAPPER:
			t = TranslationServer.translate("Plants a TIME BOMB on a corp wedge.")
		BenchAssist.CLS_HACKER:
			t = TranslationServer.translate("Scrambles a corp wedge: it skips its protocol this END TURN.")
		BenchAssist.CLS_GUNNER:
			t = TranslationServer.translate("Hits a corp wedge for %d.") % int(as_cfg["hit"])
		_:
			t = TranslationServer.translate("Puts %d GUARD on a wedge of yours.") % int(as_cfg["guard"])
	var rid: Array = a.get("rid", [])
	if rid.has(BenchAssist.RIDER_MENDER):
		t += " " + TranslationServer.translate("Mends %d on your weakest wedge.") % int(as_cfg["mend"])
	if rid.has(BenchAssist.RIDER_BANK):
		t += " " + TranslationServer.translate("Your next sticker is free.")
	if rid.has(BenchAssist.RIDER_LEARN):
		t += " " + TranslationServer.translate("Draws %d.") % int(as_cfg["draw"])
	return t


## VP1: the pictogram of a bench class (the talent kit's family: no class pictograms exist yet, so the nearest tag's).
static func class_key(cls: String) -> String:
	match cls:
		BenchAssist.CLS_SAPPER:
			return TalentPictograms.key_of("BOMBARD")
		BenchAssist.CLS_HACKER:
			return TalentPictograms.key_of("SLOW")
		BenchAssist.CLS_GUNNER:
			return TalentPictograms.key_of("DAMAGE")
		_:
			return TalentPictograms.key_of("BLOCK")


## VP1: the effect in a few words (`line_of`, the full line, is the hover).
static func short_of(a: Dictionary, as_cfg: Dictionary) -> String:
	var t: String = ""
	match String(a["cls"]):
		BenchAssist.CLS_SAPPER:
			t = TranslationServer.translate("Time bomb on a corp wedge")
		BenchAssist.CLS_HACKER:
			t = TranslationServer.translate("Scramble a corp wedge")
		BenchAssist.CLS_GUNNER:
			t = TranslationServer.translate("Hit a corp wedge for %d") % int(as_cfg["hit"])
		_:
			t = TranslationServer.translate("%d GUARD on your wedge") % int(as_cfg["guard"])
	var rid: Array = a.get("rid", [])
	if rid.has(BenchAssist.RIDER_MENDER):
		t += TranslationServer.translate(", mend")
	if rid.has(BenchAssist.RIDER_BANK):
		t += TranslationServer.translate(", free sticker")
	if rid.has(BenchAssist.RIDER_LEARN):
		t += TranslationServer.translate(", draw")
	return t


## The refusal code worded for the player.
static func why_text(code: String) -> String:
	match code:
		TakeoverAssist.WHY_USED:
			return TranslationServer.translate("Used up this fight.")
		TakeoverAssist.WHY_NOT_PLAY:
			return TranslationServer.translate("Only while you are playing.")
		TakeoverAssist.WHY_OVER:
			return TranslationServer.translate("The fight is over.")
		TakeoverAssist.WHY_NO_TARGET:
			return TranslationServer.translate("No wedge to use it on.")
		_:
			return TranslationServer.translate("Not available.")


## The forecast line of assist `oid` on wedge `i` (the same functions as the real move), "" when it is refused.
static func forecast_line(s: TakeoverState, k: TakeoverContent, oid: int, i: int) -> String:
	var f: Dictionary = TakeoverAssist.forecast(s, k, oid, i)
	if f.is_empty():
		return ""
	var took: int = (f["ev"] as TakeoverEvent).took.size()
	var end: Dictionary = f["end"]
	var head: String = TranslationServer.translate("Takes %d wedge now.") % took if took == 1 \
		else TranslationServer.translate("Takes %d wedges now.") % took
	return head + " " + TranslationServer.translate("Then END TURN: %d taken, %d health lost.") % [int(end["taken"]), int(end["lost"])]


## Call Down: builds the panel from fight `s`. Returns self (check `data(s)` first: no bench, no panel).
func setup(s: TakeoverState, k: TakeoverContent) -> BFightAssistPanel:
	_s = s
	_c = k
	name = "AssistList"
	add_theme_constant_override("separation", 3)
	add_child(_label(TranslationServer.translate("BENCH ASSISTS"), YELLOW))
	for r in data(s):
		var row: Dictionary = r
		var oid: int = int(row["oid"])
		# VP1 (3A): the class pictogram, the callsign and ONE short line, the uses left as pips; the full effect is the hover
		var h: BIconRow = BIconRow.new().setup(class_key(String(row["cls"])), YELLOW,
			"%s  %s" % [String(row["cs"]).to_upper(), short_of(row, s.cfg.assists)], String(row["line"]), INK, TEXT_PX,
			[int(row["left"]), int(row["uses"])])
		h.name = "AssistHead_%d" % oid
		add_child(h)
		var why: String = String(row["why"])
		if why != "":
			var w: Label = _label(why_text(why), DIM)
			w.name = "AssistWhy_%d" % oid
			add_child(w)
			continue
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 2)
		for i in row["targets"]:
			var wi: int = int(i)
			var b := Button.new()
			b.name = "Assist_%d_%d" % [oid, wi]
			b.text = str(wi)
			b.tooltip_text = TranslationServer.translate("Use on wedge %d") % wi
			b.add_theme_font_size_override("font_size", TEXT_PX)
			b.custom_minimum_size = Vector2(28.0, 22.0)
			b.pressed.connect(func() -> void: intent.emit("assist:%d@%d" % [oid, wi]))
			b.mouse_entered.connect(show_forecast.bind(oid, wi))
			b.mouse_exited.connect(show_forecast.bind(-1, -1))
			flow.add_child(b)
		add_child(flow)
	_fc_label = _label("", YELLOW)
	_fc_label.name = "AssistForecast"
	add_child(_fc_label)
	return self


## Shows the forecast of assist `oid` on wedge `i` (oid < 0 clears it).
func show_forecast(oid: int, i: int) -> void:
	if _fc_label != null:
		_fc_label.text = "" if oid < 0 else forecast_line(_s, _c, oid, i)


func _label(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(WRAP_W, 0.0)
	l.add_theme_font_override("font", Palette.mono())
	l.add_theme_font_size_override("font_size", TEXT_PX)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
