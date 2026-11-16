extends BView
## Campaign map (S8a, placeholder overlays on art's 3D city): the site grid (chains by tier, our HQ left, the Corp
## HQ right) with states, claims and the operatives stationed there; the crew list (pick a runner); Heat with its
## raid marks and HQ integrity; launch, restation, advance, recruit and the map shop. Intents: `site:ID@OP`,
## `station:OP@SITE:cr`, `advance:yes|no`, `recruit:CLASS`, `shop:heat|net|hq`. Art seam: `SiteLayer` (the overlay
## drawn over `CityBackdrop`).

## The player asked for the HQ workshop / recruit (BGame opens it over the map; not a move).
signal hq_requested

const LEFT_W := 300.0
const CELL := Vector2(150, 74)
const GAP := Vector2(46, 26)

## The operative picked in the crew list (a view selection, not game state).
var sel_op: int = -1
var hover_site: String = ""
var _sites: Control = null
var _info: Label = null
var _rects: Dictionary = {}


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		var city := NeonCity.new()
		city.name = "CityBackdrop"
		city.set_anchors_preset(Control.PRESET_FULL_RECT)
		city.mouse_filter = Control.MOUSE_FILTER_IGNORE
		city.modulate = Palette.TEXT_MID
		add_child(city)
		move_child(city, 0)
		city.city3d = true


func _rebuild() -> void:
	for ch in get_children():
		if ch.name != "CityBackdrop":
			bury(ch)
	var c: BCampaignState = gs.c
	if sel_op < 0 or c.op(sel_op) == null:
		sel_op = c.crew[0].id if not c.crew.is_empty() else -1
	var bg := ColorRect.new()
	bg.color = PANEL
	bg.position = Vector2.ZERO
	bg.size = Vector2(LEFT_W, 700)
	add_child(bg)
	var v := VBoxContainer.new()
	v.name = "Crew"
	v.position = Vector2(12, 8)
	v.custom_minimum_size = Vector2(LEFT_W - 24, 0)
	add_child(v)
	var hq := Button.new()
	hq.name = "OpenHq"
	hq.text = tr("HQ WORKSHOP")
	hq.pressed.connect(func() -> void: hq_requested.emit())
	v.add_child(hq)
	v.add_child(make_label(tr("CREW"), UiTheme.font_px(UiTheme.LABEL), PUNK))
	for o in c.crew:
		var b := Button.new()
		b.name = "Op_%d" % o.id
		var st: String = c.station_of(o.id)
		b.text = tr("%s  %s  lv %d  deck %d  @ %s") % [o.cs, o.cls.to_upper(), o.lv, o.deck.size(), st]
		b.toggle_mode = true
		b.button_pressed = o.id == sel_op
		var oid: int = o.id
		b.pressed.connect(func() -> void:
			sel_op = oid
			_rebuild())
		v.add_child(b)
	v.add_child(make_label(tr("Click a site to launch the picked operative; right-click to restation."), UiTheme.font_px(UiTheme.CAPTION), DIM))
	_restation(v)
	_heat_bar(v)
	if not c.adv.is_empty():
		var o: BOperativeState = c.op(int(c.adv["op"]))
		v.add_child(make_label(tr("%s took %s. Advance into it?") % [o.cs if o != null else "?", c.adv["site"]], UiTheme.font_px(UiTheme.BASE_SIZE), PENCIL_YELLOW))
		var row := HBoxContainer.new()
		v.add_child(row)
		row.add_child(make_move_button(tr("ADVANCE"), "advance:yes"))
		row.add_child(make_move_button(tr("STAY"), "advance:no"))
	if c.rcand_on and c.crew.size() < gs.cr.op_classes.size():
		v.add_child(make_label(tr("RECRUIT  (%d credits)") % gs.recruit_cost(), 15, TEAL))
		for o in c.rcand:
			var why: String = "" if c.credits >= gs.recruit_cost() else BWords.why({"why": "not_enough_credits",
				"need": gs.recruit_cost(), "have": c.credits})
			v.add_child(make_move_button("%s  %s" % [o.cs, o.cls.to_upper()], "recruit:" + o.cls, why))
	v.add_child(make_label(tr("SAFEHOUSE"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
	for pair in [["heat", tr("DEFLECT HEAT (Heat -%d)") % gs.K.lv("shopHeatDown"), "shopHeat"],
			["net", tr("RESTORE SAFETY NET"), "shopNet"], ["hq", tr("REPAIR HQ"), "shopHqCost"]]:
		var w: Dictionary = gs.shop_why(String(pair[0]), "")
		var label: String = tr("%s   %d credits") % [String(pair[1]), gs.K.lv(String(pair[2]))]
		v.add_child(make_move_button(label, "shop:" + String(pair[0]), "" if w.is_empty() else BWords.why(w)))
	_armory(v)
	_sites = Control.new()
	_sites.name = "SiteLayer"
	_sites.position = Vector2(LEFT_W + 20, 20)
	_sites.size = Vector2(940, 620)
	_sites.mouse_filter = Control.MOUSE_FILTER_STOP
	_sites.draw.connect(_draw_sites)
	_sites.gui_input.connect(_site_input)
	add_child(_sites)
	_info = make_label("", UiTheme.font_px(UiTheme.BASE_SIZE), INK)
	_info.name = "SiteInfo"
	_info.position = Vector2(LEFT_W + 20, 600)
	add_child(_info)
	_layout_sites()
	_show_info()


## The restation prices, in the order the buttons show them.
const STATION_PAYS: Array[String] = ["free", "heat", "cr"]


## The picked operative's legal restation moves (page legal `station:OP@DEST:free|heat|cr`), one button each, so
## the Heat price has a control too (SY5c: the v45 seed-2 golden pays Heat); right-click on a site stays the credits
## shortcut.
func _restation(v: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var o: BOperativeState = c.op(sel_op)
	if o == null or not gs.stationing():
		return
	var dests: Array = [BCampaignState.HQ]
	dests.append_array(gs.claimed_ids())
	var row := HFlowContainer.new()
	row.name = "Restation"
	for d in dests:
		for pi in STATION_PAYS.size():
			var pay: String = STATION_PAYS[pi]
			if not gs.station_why(o, String(d), pay).is_empty():
				continue
			var price: String = tr("free")
			if pi == 1:
				price = tr("Heat +%d") % gs.K.lv("restationHeat")
			elif pi == 2:
				price = tr("%d credits") % gs.restation_credits()
			row.add_child(make_move_button(tr("TO %s (%s)") % [String(d), price], "station:%d@%s:%s" % [o.id, String(d), pay]))
	if row.get_child_count() == 0:
		row.free()
		return
	v.add_child(make_label(tr("RESTATION %s") % o.cs, UiTheme.font_px(UiTheme.CAPTION), TEAL))
	v.add_child(row)


## v44 city armory (SY4d, minimum view): per station the weapon offers (into the picked operative's locker when it
## is stationed there, else the station's first operative) and the device offers (into the station's stock), each a
## move button `arm:w:ST:I@OP` / `arm:d:ST:I` with its refusal in words; the lockers and the stock in one line.
func _armory(v: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var A: BCampaignArmory = gs.armory
	if not c.adv.is_empty():
		return
	for S in A.stations():
		var st: String = S["id"]
		var ops: Array = S["ops"]
		var op: BOperativeState = ops[0]
		for o in ops:
			if (o as BOperativeState).id == sel_op:
				op = o
		v.add_child(make_label(tr("ARMORY %s  (for %s; offers stay until the next raid is over)") % [st, op.cs], UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
		var of: Dictionary = A.offers(st)
		for i in (of["w"] as Array).size():
			if of["w"][i] == null:
				continue
			var mv: String = "arm:w:%s:%d@%d" % [st, i, op.id]
			var w: Dictionary = A.why(BCampaignArmory.KIND_W, st, i, op.id)
			var wres: Resource = gs.RK.weapons.get(String(of["w"][i]))
			var wn: String = TextDb.t(wres, "display_name") if wres != null else String(of["w"][i])
			v.add_child(make_move_button(tr("%s   %d credits") % [wn, int(of["wp"][i])], mv, "" if w.is_empty() else BWords.why(w)))
		for i in (of["d"] as Array).size():
			var mv: String = "arm:d:%s:%d" % [st, i]
			var w: Dictionary = A.why(BCampaignArmory.KIND_D, st, i, -1)
			var dres: Resource = gs.RK.devices.get(String(of["d"][i]))
			var dn: String = TextDb.t(dres, "display_name") if dres != null else String(of["d"][i])
			v.add_child(make_move_button(tr("%s   %d credits  (stock)") % [dn, int(of["dp"][i])], mv, "" if w.is_empty() else BWords.why(w)))
		var stock: Array = []
		for k in A.stock_of(st):
			var dres: Resource = gs.RK.devices.get(String(k))
			stock.append(TextDb.t(dres, "display_name") if dres != null else String(k))
		var lk: Array = []
		for o in ops:
			lk.append(tr("%s %d spare") % [(o as BOperativeState).cs, BCampaignArmory.spares(o)])
		v.add_child(make_label(tr("locker %s · stock %s (%d/%d)") % [", ".join(lk), ", ".join(stock) if not stock.is_empty() else tr("none"),
			stock.size(), gs.K.lv("siteStockMax")], UiTheme.font_px(UiTheme.CAPTION), DIM))


func _heat_bar(v: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var bar := Control.new()
	bar.name = "HeatBar"
	bar.custom_minimum_size = Vector2(LEFT_W - 24, 34)
	var hmax: int = maxi(1, gs.K.lv("heatMax"))
	bar.draw.connect(func() -> void:
		var w: float = bar.size.x
		bar.draw_rect(Rect2(0, 14, w, 12), ENAMEL)
		bar.draw_rect(Rect2(0, 14, w * c.heat / hmax, 12), PENCIL_RED)
		for m in gs.cr.heat_marks:
			var x: float = w * m / hmax
			bar.draw_line(Vector2(x, 10), Vector2(x, 30), PENCIL_YELLOW if c.fired.has(m) else INK, 2.0)
		bar.draw_string(get_theme_default_font(), Vector2(0, 11), tr("HEAT %d   raids at %s") % [c.heat,
			", ".join(Array(gs.cr.heat_marks).map(func(m: int) -> String: return str(m)))], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.CAPTION), INK))
	v.add_child(bar)


func _layout_sites() -> void:
	_rects.clear()
	var c: BCampaignState = gs.c
	var rows: int = maxi(1, c.n_ch)
	var top: float = maxf(0.0, (520.0 - rows * (CELL.y + GAP.y)) / 2.0)
	var home := Rect2(Vector2(0, top + (rows - 1) * (CELL.y + GAP.y) / 2.0), CELL)
	for s in c.sites:
		var col: int = int(s["col"])
		var row: float = float(s["row"])
		_rects[String(s["id"])] = Rect2(Vector2(col * (CELL.x + GAP.x), top + row * (CELL.y + GAP.y)), CELL)
	_rects["_home"] = home


## The site id under local point `p` of the site layer ("" = none; our HQ is "HQ" only for restation).
func site_at(p: Vector2) -> String:
	var ids: Array = _rects.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if String(id) != "_home" and (_rects[id] as Rect2).has_point(p):
			return String(id)
	return ""


func _site_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h: String = site_at((e as InputEventMouseMotion).position)
		if h != hover_site:
			hover_site = h
			_show_info()
			_sites.queue_redraw()
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		var id: String = site_at(mb.position)
		if id == "":
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			click_site(id)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			restation(id)


## Launch the picked operative at site `id` (our HQ is not a launch target).
func click_site(id: String) -> void:
	var c: BCampaignState = gs.c
	if id == BCampaignState.HQ and c.site(id).is_empty():
		return
	intent.emit("site:%s@%d" % [id, sel_op])


## Restation the picked operative to site `id` (paid in credits; the session words a refusal).
func restation(id: String) -> void:
	intent.emit("station:%d@%s:cr" % [sel_op, id])


func _show_info() -> void:
	if _info == null:
		return
	var c: BCampaignState = gs.c
	var s: Dictionary = c.site(hover_site) if hover_site != "" else {}
	if s.is_empty():
		_info.text = tr("Hover a site.")
		return
	var occ: PackedStringArray = []
	for o in gs.occupants(hover_site):
		occ.append(o.cs)
	var line: String = "%s   %s   T%d   %s" % [String(s["name"]), String(s["kind"]) if s["kind"] != null else "",
		int(s["tier"]), BWords.site_state_word(gs.site_state(s))]
	if not occ.is_empty():
		line += "   " + tr("stationed: %s") % ", ".join(occ)
	if sel_op >= 0:
		var w: Dictionary = gs.site_why(hover_site, sel_op)
		line += "\n" + (tr("Click to launch.") if w.is_empty() else BWords.why(w))
	_info.text = line


func _draw_sites() -> void:
	var c: BCampaignState = gs.c
	var font: Font = get_theme_default_font()
	# links
	for s in c.sites:
		var a: Rect2 = _rects[String(s["id"])]
		for nid in gs.nbr_ids(String(s["id"])):
			if _rects.has(nid) and String(nid) > String(s["id"]):
				_sites.draw_line(a.get_center(), (_rects[nid] as Rect2).get_center(), Color(DIM, 0.5), 2.0)
	var home: Rect2 = _rects["_home"]
	for s in c.sites:
		if int(s["col"]) == 1:
			_sites.draw_line(home.get_center(), (_rects[String(s["id"])] as Rect2).get_center(), Color(TEAL, 0.4), 2.0)
	var home_occ: PackedStringArray = []
	for o in gs.occupants(BCampaignState.HQ):
		home_occ.append(o.cs)
	_draw_box(home, tr("OUR HQ"), tr("HQ %d / %d") % [c.hq_hp, c.hq_max] + "  " + ", ".join(home_occ), TEAL, font, false)
	for s in c.sites:
		var id: String = String(s["id"])
		var st: String = gs.site_state(s)
		var col: Color = ENAMEL
		match st:
			"claimed": col = PUNK
			"open": col = TEAL.darkened(0.3)
			"taken": col = PENCIL_RED.darkened(0.3)
		var occ: PackedStringArray = []
		# "HQ" is both the Corp HQ site and our HQ station: the operatives at home are drawn on OUR HQ
		for o in (gs.occupants(id) if id != BCampaignState.HQ else []):
			occ.append(o.cs)
		var sub: String = BWords.site_state_word(st) + ("  " + ", ".join(occ) if not occ.is_empty() else "")
		_draw_box(_rects[id], "%s  T%d" % [id, int(s["tier"])], sub, col, font, id == hover_site)


func _draw_box(r: Rect2, title: String, sub: String, col: Color, font: Font, hot: bool) -> void:
	_sites.draw_rect(r, Color(col, 0.85))
	_sites.draw_rect(r, PENCIL_YELLOW if hot else INK, false, 3.0 if hot else 1.0)
	_sites.draw_string(font, r.position + Vector2(8, 26), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.LABEL), INK)
	_sites.draw_string(font, r.position + Vector2(8, 52), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.CAPTION), INK)
