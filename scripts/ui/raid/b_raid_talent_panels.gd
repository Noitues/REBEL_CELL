class_name BRaidTalentPanels
extends VBoxContainer
## PTT2 (wheel2): "active from talents" in a raid: one glass panel per stationed wheel2 operative at the top of the raid info, the
## operative's callsign, then name + raid line of every sticker in force now (RaidActs.g1_raid_list). A view: it reads, it changes nothing.

const TEXT_PX := 11
const WRAP_W := 330.0


## The panels as data: [{id, cs, rows: [{id, n, line, other}]}] for every stationed operative of raid state `s` that holds a wheel2
## wheel and has at least one sticker in force, in operative order.
static func data(s: BRaidState, k: RaidContent) -> Array:
	var out: Array = []
	var a: RaidActs = RaidActs.make(s, k)
	for o in s.d.get("ops", []):
		if o.get("spot") == null or not TalentWheel2.is_w2(o.get("wheel")):
			continue
		var rows: Array = a.g1_raid_list(o)
		if not rows.is_empty():
			out.append({"id": int(o.get("id", 0)), "cs": String(o.get("cs", "")), "rows": rows})
	return out


## PTT2 (wheel2 FORTIFIER, the resolver's rule): the walls among `cells` that stop at a floor this round: {cell: floor}, a wall within
## one cell of a fielded operative holding FORTIFIER (G_FORT) while the round is within `g1_fort_rounds`.
static func fort_floors(s: BRaidState, k: RaidContent, cells: Array) -> Dictionary:
	var out: Dictionary = {}
	if int(s.d.get("round", 0)) > s.lv.g1_fort_rounds:
		return out
	var a: RaidActs = RaidActs.make(s, k)
	for o in a.fielded():
		if not TalentWheel.fx_ids(o, k).has("G_FORT"):
			continue
		for anc in RaidDock.anchors(s, o):
			for c in cells:
				if s.grid.cheb(int(anc), int(c)) <= 1:
					out[int(c)] = s.lv.g1_fort_floor
	return out


## Call Down: builds one panel per entry of `panels` (data()). Returns self.
func setup(panels: Array, edge: Color, glass: Color, k: RaidContent = null) -> BRaidTalentPanels:
	name = "TalentPanels"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	for p in panels:
		var card := PanelContainer.new()
		card.name = "TalentPanel_%d" % int(p["id"])
		card.add_theme_stylebox_override("panel", GlassPanel.make(edge, glass, 6.0))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		card.add_child(v)
		v.add_child(_label("%s  %s" % [String(p["cs"]).to_upper(), TranslationServer.translate("ACTIVE FROM TALENTS")], edge))
		for r in p["rows"]:
			# VP1 (3A): a pictogram and the sticker's name; the raid line is the hover
			var row: BIconRow = BIconRow.of_talent(String(r["id"]), k, true, Palette.TEXT_HI, TEXT_PX)
			if TalentW2Text.old_raid(String(r["id"])) == "":
				row.tooltip_text = "%s\n%s" % [TalentW2Text.name_of(String(r["id"])), String(r["line"])]
			row.name = "Talent_%s" % String(r["id"])
			v.add_child(row)
		add_child(card)
	return self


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
