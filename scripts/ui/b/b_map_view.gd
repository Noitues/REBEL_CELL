extends BView
## Campaign map (S8a, placeholder overlays on art's 3D city): the site grid (chains by tier, our HQ left, the Corp
## HQ right) with states, claims and the operatives stationed there; the crew list (pick a runner); Heat with its
## raid marks and HQ integrity; launch, restation, advance, recruit and the map shop. Intents: `site:ID@OP`,
## `station:OP@SITE:cr`, `advance:yes|no`, `recruit:CLASS`, `shop:heat|net|hq`. Art seam: `SiteLayer` (the overlay
## drawn over `CityBackdrop`).
## RC1b city mode (designer 2026-11-16, "Real city lots"): `CityBackdrop` is the campaign's own 3D city (a CityView3D,
## its picture `CityBackdropPicture`) under an iso camera fitted to every station; each site is drawn on its real
## building (`g.city.site_place(id)`: the footprint outlined, the label box beside it), the links between stations as
## the real street walks between their doors, and while a raid is called (`rctx.route`) its whole route
## (`g.city.route_polyline(path)`) as a line on the city. Golden mode (no city): the site grid as a diagram.

## The player asked for the HQ workshop / recruit (BGame opens it over the map; not a move).
signal hq_requested

const LEFT_W := 300.0
const CELL := Vector2(150, 74)
const GAP := Vector2(46, 26)
## City mode: a site's label box (px), and the frame's padding round the stations (px).
const CITY_CELL := Vector2(96, 42)
const CITY_PAD := 24.0
## City mode: the label box stands this far (px) above its building's center.
const LABEL_LIFT := 34.0
## Size of the view before it has one (the body under the top bar at 1280 x 720).
const REF_SIZE := Vector2(1280, 680)

## The operative picked in the crew list (a view selection, not game state).
var sel_op: int = -1
var hover_site: String = ""
## The map camera of the last layout (null in golden mode; art seam).
var cam: CityIsoCamera = null
var _sites: Control = null
var _info: Label = null
var _rects: Dictionary = {}
## City mode: site id ("_home" = our HQ) -> footprint outline (px, SiteLayer-local); link and route lines (px).
var _feet: Dictionary = {}
var _links: Array[PackedVector2Array] = []
var _route_px: PackedVector2Array = PackedVector2Array()
var _city: CityView3D = null
var _tex: TextureRect = null
var _grounded: bool = false


func _ready() -> void:
	resized.connect(_place)


## The seed of the city the map is drawn on: the campaign's own (`gs.c.city_seed`), the running default in golden mode.
func city_seed() -> int:
	return gs.c.city_seed if gs != null and gs.c.city_seed != 0 else CityPlan.current_seed()


## The map's city on the campaign's own city seed: made on the first rebuild, made again when the campaign changes
## cities (golden mode draws no city).
func _ensure_city() -> void:
	if not CityView3D.can_render() or gs.city == null:
		return
	var want: int = city_seed()
	if _city != null and _city.city_seed == want:
		return
	if _city != null:
		bury(_city)
		bury(_tex)
	_grounded = false
	_city = CityView3D.new()
	_city.name = "CityBackdrop"
	_city.city_seed = want
	_city.size = Vector2i(_vs())
	add_child(_city)
	var net: Node3D = _city.layer(&"network")
	if net != null:
		net.visible = false
	_city.add_child(CityViewMotion.make(_city))
	_tex = TextureRect.new()
	_tex.name = "CityBackdropPicture"
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.modulate = Palette.TEXT_MID
	_tex.texture = _city.get_texture()
	add_child(_tex)
	move_child(_tex, 0)
	_city.model_ready.connect(_place)


func _process(_d: float) -> void:
	# The city's ground lands a little after the view opens: re-seat the camera and the sites once on it.
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()


func _vs() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


## True when the map's city is drawn and its chunks are placed (headless or golden mode: always).
func city_built() -> bool:
	return _city == null or _city.built()


func _keep(n: Node) -> bool:
	return n == _city or n == _tex


func _rebuild() -> void:
	_ensure_city()
	for ch in get_children():
		if not _keep(ch):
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
	_place()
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
			# v46 buy-and-merge (page "+MERGE"): shown only when legal, as the page does
			if gs.merge.on() and A.why(BCampaignArmory.KIND_W, st, i, op.id, true).is_empty():
				v.add_child(make_move_button(tr("%s   %d credits  +MERGE") % [wn, int(of["wp"][i])], mv + ":m", ""))
		_merges(v, op)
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


## v46 city merges (SY6, minimum view; page mgb): one MERGE button per weapon and star the operative holds (locker
## entries, then starters), with its refusal in words when it cannot merge.
func _merges(v: VBoxContainer, op: BOperativeState) -> void:
	if not gs.merge.on():
		return
	var seen: Array[String] = []
	for e in op.keep:
		if e.get(BCampaignRaid.F_LK) != null and int(e[BCampaignRaid.F_LK]) != 0:
			var key: String = "%s:%d" % [e["k"], int(e["st"])]
			if not seen.has(key):
				seen.append(key)
	var sst: Array = op.sst if op.sst is Array else []
	for j in op.starters.size():
		var st0: int = int(sst[j]) if j < sst.size() and sst[j] != null and int(sst[j]) != 0 else 1
		var key2: String = "%s:%d" % [op.starters[j], st0]
		if not seen.has(key2):
			seen.append(key2)
	for key in seen:
		var k: String = key.get_slice(":", 0)
		var st: int = int(key.get_slice(":", 1))
		var w: Dictionary = gs.merge.why(op.id, k, st)
		var wres: Resource = gs.RK.weapons.get(k)
		var wn: String = TextDb.t(wres, "display_name") if wres != null else k
		v.add_child(make_move_button(tr("MERGE %s %s%s") % [op.cs, wn, RaidActs._stars(st)], "lmerge:%d:%s:%d" % [op.id, k, st],
			"" if w.is_empty() else BWords.why(w)))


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


## Lays the sites out (Call Down from refresh / resize): city mode on the campaign's real city, else the diagram.
func _place() -> void:
	if gs == null or _sites == null or not is_instance_valid(_sites):
		return
	_feet.clear()
	_links.clear()
	_route_px = PackedVector2Array()
	if gs.city != null:
		_layout_city()
	else:
		cam = null
		if _tex != null:
			_tex.visible = false
		_layout_sites()
	_sites.queue_redraw()


## The part of the view the stations are framed in (px): the site layer, over the info line.
func frame_rect() -> Rect2:
	var r := Rect2(_sites.position, _sites.size) if _sites != null else Rect2(Vector2(LEFT_W, 0), _vs() - Vector2(LEFT_W, 0))
	r.size.y = minf(r.size.y, _vs().y - r.position.y) - UiTheme.font_px(UiTheme.BASE_SIZE) * 3.0
	return r.grow(-CITY_PAD)


## The places on the map (site id -> BCityMap place; "_home" = our HQ).
func _places() -> Dictionary:
	var out: Dictionary = {}
	var m: BCityMap = gs.city
	for s in gs.c.sites:
		var p: Dictionary = m.site_place(String(s["id"]))
		if not p.is_empty():
			out[String(s["id"])] = p
	var home: Dictionary = m.place_at(0, m.our_row)
	if not home.is_empty():
		out["_home"] = home
	return out


## City mode: the iso camera fitted to every station's building (and the called raid's route), each site's label box
## above its real building, the links as real street walks, the route line.
func _layout_city() -> void:
	_rects.clear()
	var cfg: CityConfig = CityView3D.CONFIG
	var m: BCityMap = gs.city
	var vs: Vector2 = _vs()
	var ground: Callable = Callable()
	if _city != null and _city.model != null:
		ground = _city.model.ground_at
	var places: Dictionary = _places()
	var route: PackedVector2Array = route_lots()
	var pts: Array[Vector3] = []
	for id in places:
		var cell: Rect2i = places[id]["cell"]
		for corner in [Vector2(cell.position), Vector2(cell.end)]:
			pts.append(CityIsoCamera.lot_to_world(cfg, corner, _g(ground, corner)))
	for lp in route:
		pts.append(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
	cam = CityIsoCamera.for_view(cfg, "grid", vs)
	# The label boxes stand above their buildings: the frame keeps room for them at its top.
	var fr: Rect2 = frame_rect()
	fr.position.y += LABEL_LIFT + CITY_CELL.y * 0.5
	fr.size.y -= LABEL_LIFT + CITY_CELL.y * 0.5
	BStreetStage.fit_in_rect(cam, pts, CITY_CELL.x * 0.5 * float(cfg.views["grid"][2]) / vs.x, float(cfg.views["netrun"][2]),
		float(cfg.views["grid"][2]) * 2.0, fr)
	if _city != null:
		_city.set_view_size(Vector2i(vs.round()))
		_city.set_iso(cam)
	if _tex != null:
		_tex.visible = true
	var off: Vector2 = _sites.position
	var ids: Array = places.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var p: Dictionary = places[id]
		var cell: Rect2i = p["cell"]
		var foot := PackedVector2Array()
		var gy: float = _g(ground, p["pos"])
		for corner in [Vector2(cell.position), Vector2(cell.end.x, cell.position.y), Vector2(cell.end), Vector2(cell.position.x, cell.end.y)]:
			foot.append(cam.project(CityIsoCamera.lot_to_world(cfg, corner, gy)) - off)
		_feet[id] = foot
		var c: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, p["pos"], gy)) - off
		_rects[id] = Rect2(c - Vector2(CITY_CELL.x * 0.5, LABEL_LIFT + CITY_CELL.y), CITY_CELL)
	# Links: the real street walk between neighboring stations (and from each first-tier site home).
	for s in gs.c.sites:
		var a := [int(s["col"]), int(s["row"])]
		for nid in gs.nbr_ids(String(s["id"])):
			var o: Dictionary = gs.c.site(String(nid))
			if not o.is_empty() and String(nid) > String(s["id"]):
				_links.append(_px(cfg, m.route_polyline([a, [int(o["col"]), int(o["row"])]]), ground, off))
		if int(s["col"]) == 1:
			var home_path: Array = [a, [0, int(s["row"])]]
			if int(s["row"]) != m.our_row:
				home_path.append([0, m.our_row])
			_links.append(_px(cfg, m.route_polyline(home_path), ground, off))
	if not route.is_empty():
		_route_px = _px(cfg, route, ground, off)


## The called raid's whole route on the city (lot centers, source first; empty when no road raid is called).
func route_lots() -> PackedVector2Array:
	var rt: Variant = gs.c.rctx.get("route")
	if gs.city == null or not (rt is Dictionary) or not (rt as Dictionary).has("path"):
		return PackedVector2Array()
	return gs.city.route_polyline((rt as Dictionary)["path"])


## The screen outline (SiteLayer-local px) of site `id`'s real building ("_home" = our HQ; empty in golden mode).
func site_footprint(id: String) -> PackedVector2Array:
	return _feet.get(id, PackedVector2Array())


func _px(cfg: CityConfig, lots: PackedVector2Array, ground: Callable, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for lp in lots:
		var p: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
		if p != Vector2.INF:
			out.append(p - off)
	return out


static func _g(ground: Callable, lot: Vector2) -> float:
	return float(ground.call(lot)) if ground.is_valid() else 0.0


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
	if cam != null:
		_draw_city_marks()
	else:
		# links
		for s in c.sites:
			var a: Rect2 = _rects[String(s["id"])]
			for nid in gs.nbr_ids(String(s["id"])):
				if _rects.has(nid) and String(nid) > String(s["id"]):
					_sites.draw_line(a.get_center(), (_rects[nid] as Rect2).get_center(), Color(DIM, 0.5), 2.0)
		for s in c.sites:
			if int(s["col"]) == 1 and _rects.has("_home"):
				_sites.draw_line((_rects["_home"] as Rect2).get_center(), (_rects[String(s["id"])] as Rect2).get_center(), Color(TEAL, 0.4), 2.0)
	var home: Rect2 = _rects.get("_home", Rect2())
	var home_occ: PackedStringArray = []
	for o in gs.occupants(BCampaignState.HQ):
		home_occ.append(o.cs)
	if home.has_area():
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
		if _rects.has(id):
			_draw_box(_rects[id], "%s  T%d" % [id, int(s["tier"])], sub, col, font, id == hover_site)


## City mode: the street links, the called raid's route, each station's real building outlined and tied to its box.
func _draw_city_marks() -> void:
	for line in _links:
		if line.size() > 1:
			_sites.draw_polyline(line, Color(TEAL, 0.45), 2.0)
	for id in _feet:
		var fp: PackedVector2Array = _feet[id]
		if fp.size() < 3:
			continue
		var hot: bool = String(id) == hover_site
		var col: Color = PENCIL_YELLOW if hot else INK
		var loop: PackedVector2Array = fp.duplicate()
		loop.append(fp[0])
		_sites.draw_colored_polygon(fp, Color(col, 0.18))
		_sites.draw_polyline(loop, col, 2.0)
		var r: Rect2 = _rects.get(id, Rect2())
		if r.has_area():
			_sites.draw_line(Vector2(r.get_center().x, r.end.y), (fp[0] + fp[2]) * 0.5, Color(col, 0.7), 1.5)
	if _route_px.size() > 1:
		_sites.draw_polyline(_route_px, Color(PENCIL_RED, 0.35), 9.0)
		_sites.draw_polyline(_route_px, PENCIL_RED, 4.0)
		var a: Vector2 = _route_px[_route_px.size() - 2]
		var b: Vector2 = _route_px[_route_px.size() - 1]
		var d: Vector2 = (b - a).normalized() if a != b else Vector2.RIGHT
		_sites.draw_colored_polygon(PackedVector2Array([b + d * 12.0, b - d * 6.0 + d.orthogonal() * 9.0, b - d * 6.0 - d.orthogonal() * 9.0]), PENCIL_RED)
		_sites.draw_circle(_route_px[0], 7.0, PENCIL_RED)


func _draw_box(r: Rect2, title: String, sub: String, col: Color, font: Font, hot: bool) -> void:
	var t_y: float = r.size.y * 0.36
	_sites.draw_rect(r, Color(col, 0.85))
	_sites.draw_rect(r, PENCIL_YELLOW if hot else INK, false, 3.0 if hot else 1.0)
	_sites.draw_string(font, r.position + Vector2(8, t_y), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.LABEL), INK)
	_sites.draw_string(font, r.position + Vector2(8, t_y * 2.0), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.CAPTION), INK)
