extends BView
## Campaign map (S8a, placeholder overlays on art's 3D city): the site grid (chains by tier, our HQ left, the Corp
## HQ right) with states, claims and the operatives stationed there; the crew list (pick a runner); Heat with its
## raid marks and HQ integrity; launch, restation, the advance stickers, the doors and the map shop. Intents:
## `site:ID@OP`, `station:OP@SITE:cr`, `advance:yes|no`, `shop:heat|net|hq`. Art seam: `SiteLayer` (the overlay
## drawn over `CityBackdrop`), `AdvanceLayer` (the STAY / GO stickers).
## RC1b city mode (designer 2026-11-16, "Real city lots"): `CityBackdrop` is the campaign's own 3D city (a CityView3D,
## its picture `CityBackdropPicture`) under an iso camera fitted to every station; each site is drawn on its real
## building (`g.city.site_place(id)`: the footprint outlined, the label box beside it), the links between stations as
## the real street walks between their doors, and while a raid is called (`rctx.route`) its whole route
## (`g.city.route_polyline(path)`) as a line on the city. Golden mode (no city): the site grid as a diagram.

## SC1 (B-107): the doors of the map page (CREW / MARKET / DEFENSE) open the HQ screens over the map; recruit, the city
## armory, the city merges and talents live on those screens (BRecruitScreen, BWeaponsScreen, BTalentsScreen), the HQ
## upgrades behind DEFENSE (BHqScreen). After a won netrun the advance choice is two stickers on the map: STAY over the
## operative's station, GO over the site just taken (keys S / G); GO alone is left out when the rules would refuse it.

## The player asked for the HQ upgrades (the DEFENSE door; BGame opens BHqScreen over the map; not a move).
signal hq_requested
## The player asked for an HQ workshop screen (BWorkshopScreen.TAB_*; the CREW / MARKET doors).
signal workshop_requested(tab: String)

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
## SC1b (A-152): the site panel's size at the foot.
const ADVANCE_PANEL_W := 400.0
## A-157: the gap (px) between the STAY tag and its station's box (STAY stands beside the box, clear of the END ring).
const STAY_GAP := 14.0
## Critic r1 (city 3): STAY / GO are die-cut stickers (BAdvanceSticker) at this tilt, a
## tail from each to its site's badge (tip clear of it by the rim), and the wax arrow STAY > GO with its head and ring.
const STAY_TILT := -3.0
const GO_TILT := 3.0
const TAIL_RIM := 2.0
const ARROW_BEND := 0.22
const ARROW_HEAD := 12.0
const ARROW_POINTS := 12
const ARROW_RING_GAP := 6.0
## Critic r1 (city 1-2): the badges' stalk ink and width, the hover wash over the lot and the hover plate's gap / pad.
const STEM_W := 2.0
const STEM_BACK_W := 4.0
const STEM_FOOT_R := 3.0
const HOVER_WASH_ALPHA := 0.32
const HOVER_EDGE_W := 2.5
const HOVER_WASH_GROW := 6.0
const PLATE_GAP := 10.0
const PLATE_PAD := 8.0
const PLATE_W := 250.0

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
## Art lane B (B-106): the called raid's stop rings in screen space, [{role, parts: Array[PackedVector2Array]}].
var _stop_px: Array[Dictionary] = []
var _city: CityView3D = null
var _tex: TextureRect = null
var _grounded: bool = false
## Art lane B (B-106): the marks as 3D light in the city (CityMapMarks; null in golden mode or with zr_mm_on off).
var marks3d: CityMapMarks = null
## Critic r1 (city): site id -> its badge (BMapSiteBadge), its building's screen point (SiteLayer px), the hover plate,
## and the called raid's stop marks on the map (the raid look's RaidStopMarksLayer: dotted route, reticle, chips).
var _badges: Dictionary = {}
var _anchors: Dictionary = {}
var _plate: PanelContainer = null
var _plate_head: Label = null
var stop_marks: RaidStopMarksLayer = null
var _pencil: PencilSet = null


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
	marks3d = null
	if CityView3D.CONFIG.zr_mm_on:
		marks3d = CityMapMarks.new()  # art lane B (B-106)
		_city.add_child(marks3d)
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
	_doors(v)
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
	v.add_child(make_label(tr("SAFEHOUSE"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
	for pair in [["heat", tr("DEFLECT HEAT (Heat -%d)") % gs.K.lv("shopHeatDown"), "shopHeat"],
			["net", tr("RESTORE SAFETY NET"), "shopNet"], ["hq", tr("REPAIR HQ"), "shopHqCost"]]:
		var w: Dictionary = gs.shop_why(String(pair[0]), "")
		var label: String = tr("%s   %d credits") % [String(pair[1]), gs.K.lv(String(pair[2]))]
		v.add_child(make_move_button(label, "shop:" + String(pair[0]), "" if w.is_empty() else BWords.why(w)))
	_sites = Control.new()
	_sites.name = "SiteLayer"
	_sites.position = Vector2(LEFT_W + 20, 20)
	_sites.size = Vector2(940, 620)
	_sites.mouse_filter = Control.MOUSE_FILTER_STOP
	_sites.draw.connect(_draw_sites)
	_sites.gui_input.connect(_site_input)
	add_child(_sites)
	_badges.clear()
	stop_marks = null
	_info = make_label("", UiTheme.font_px(UiTheme.BASE_SIZE), INK)
	_info.name = "SiteInfo"
	_info.position = Vector2(LEFT_W + 20, 600)
	if gs.city != null:
		_make_plate()
	else:
		add_child(_info)
	_advance_stickers()
	_place()
	_show_info()


## Critic r1 (city 2): the hover plate in navy terminal glass, shown beside the hovered site (`_place_plate`): the name in
## display caps, then the site line (`_info`: kind, tier, state, who is stationed, launch or why not).
func _make_plate() -> void:
	_plate = PanelContainer.new()
	_plate.name = "SitePlate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.TERMINAL_BG
	sb.border_color = Palette.TERMINAL_EDGE
	sb.border_width_top = int(STEM_BACK_W)
	sb.set_border_width(SIDE_LEFT, 1)
	sb.set_border_width(SIDE_RIGHT, 1)
	sb.set_border_width(SIDE_BOTTOM, 1)
	sb.set_content_margin_all(PLATE_PAD)
	_plate.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	_plate.add_child(v)
	_plate_head = make_label("", UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	_plate_head.name = "PlateHead"
	_plate_head.add_theme_font_override("font", Palette.display())
	v.add_child(_plate_head)
	_info.position = Vector2.ZERO
	_info.add_theme_font_override("font", Palette.mono())
	_info.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	_info.add_theme_color_override("font_color", Palette.TERMINAL_TEXT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info.custom_minimum_size.x = PLATE_W
	v.add_child(_info)
	_plate.visible = false
	add_child(_plate)


## The hovered site (a view selection): grows its badge, washes its lot, shows its plate beside it ("" = none).
func set_hover_site(id: String) -> void:
	if id == hover_site:
		return
	if _badges.has(hover_site):
		(_badges[hover_site] as BMapSiteBadge).hot = false
	hover_site = id
	if _badges.has(id):
		var b: BMapSiteBadge = _badges[id]
		b.hot = true
		b.place_at(_rects[id].get_center())
		_sites.move_child(b, -1)
	_show_info()
	_place_plate()
	if _sites != null:
		_sites.queue_redraw()


## Puts the hover plate beside the hovered badge (right of it, flipped left at the view's edge; kept on screen).
func _place_plate() -> void:
	if _plate == null or not is_instance_valid(_plate):
		return
	var r: Rect2 = _rects.get(hover_site, Rect2())
	_plate.visible = hover_site != "" and r.has_area() and cam != null
	if not _plate.visible:
		return
	_plate.reset_size()
	var sz: Vector2 = _plate.get_combined_minimum_size()
	var k: float = BMapSiteBadge.HOVER_SCALE
	var c: Vector2 = _sites.position + r.get_center()
	var half: float = r.size.x * 0.5 * k
	# Candidate sides in a fixed order (right, left, below, above); the first that covers the fewest other badges wins.
	var cands: Array[Vector2] = [Vector2(c.x + half + PLATE_GAP, c.y - sz.y * 0.5), Vector2(c.x - half - PLATE_GAP - sz.x, c.y - sz.y * 0.5),
		Vector2(c.x - sz.x * 0.5, c.y + half + PLATE_GAP), Vector2(c.x - sz.x * 0.5, c.y - half - PLATE_GAP - sz.y)]
	var lo := Vector2(_sites.position.x + PLATE_GAP, PLATE_GAP)
	var hi: Vector2 = _vs() - sz - Vector2(PLATE_GAP, PLATE_GAP)
	var best := Vector2.INF
	var best_n: int = -1
	for at in cands:
		var q := Vector2(clampf(at.x, lo.x, maxf(lo.x, hi.x)), clampf(at.y, lo.y, maxf(lo.y, hi.y)))
		var box := Rect2(q, sz)
		if box.intersects(Rect2(r.position + _sites.position, r.size)):
			continue
		var n: int = 0
		for id in _rects:
			var o: Rect2 = _rects[id]
			if String(id) != hover_site and box.intersects(Rect2(o.position + _sites.position, o.size).grow(PLATE_GAP)):
				n += 1
		if best_n < 0 or n < best_n:
			best = q
			best_n = n
	_plate.position = best if best_n >= 0 else cands[0]


## Critic r1 (city 1): one badge per site and our HQ on the site layer at the declutter's places (`_rects` = the discs,
## what a click picks), made on first use and refilled each layout.
func _sync_badges() -> void:
	var c: BCampaignState = gs.c
	var chips: Dictionary = {}
	for id in _anchors:
		chips[id] = _chip_of(String(id))
	var laid: Dictionary = BMapSiteBadge.declutter(_anchors, chips)
	var ids: Array = laid.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var sid: String = String(id)
		var b: BMapSiteBadge = _badges.get(sid)
		if b == null:
			b = BMapSiteBadge.new()
			_sites.add_child(b)
			_badges[sid] = b
		var s: Dictionary = c.site(sid) if sid != BMapSiteBadge.HOME else {}
		var kind: String = String(s["kind"]) if not s.is_empty() and s["kind"] != null else ""
		var st: String = gs.site_state(s) if not s.is_empty() else BMapSiteBadge.ST_CLAIMED
		var col: bool = bool(laid[id]["collapsed"])
		b.setup(sid, kind, st, int(s.get("tier", 0)), String(chips[id]), col)
		b.hot = sid == hover_site
		var cc: Vector2 = laid[id]["c"]
		b.place_at(cc)
		var rr: float = BMapSiteBadge.radius(col)
		_rects[sid] = Rect2(cc - Vector2(rr, rr), Vector2(rr, rr) * 2.0)
	for id in _badges.keys():
		if not laid.has(id):
			(_badges[id] as BMapSiteBadge).queue_free()
			_badges.erase(id)
	if _badges.has(hover_site):
		_sites.move_child(_badges[hover_site], -1)


## The chip under site `id`'s badge: its tier; our HQ's name and integrity.
func _chip_of(id: String) -> String:
	if id == BMapSiteBadge.HOME:
		return tr("OUR HQ  %d/%d") % [gs.c.hq_hp, gs.c.hq_max]
	return tr("T%d") % int(gs.c.site(id).get("tier", 0))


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


## SC1: the map page's doors (B-107 frame): CREW opens Recruit (Talents is its sibling tab), MARKET opens Weapons (the
## STASH and the city armories, the roster, merges), DEFENSE the HQ upgrades (`OpenHq`).
func _doors(v: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var row := HBoxContainer.new()
	row.name = "Doors"
	row.add_theme_constant_override("separation", 4)
	v.add_child(row)
	var raid_on: bool = not c.rctx.is_empty()
	for d in [["DoorCrew", tr("CREW\n%d / %d") % [c.crew.size(), gs.K.lv("crewPlaces")], BWorkshopScreen.TAB_RECRUIT],
			["DoorMarket", tr("MARKET\n%d CR") % c.credits, BWorkshopScreen.TAB_WEAPONS],
			["OpenHq", tr("DEFENSE\nRAID PENDING") if raid_on else tr("DEFENSE\nHQ %d / %d") % [c.hq_hp, c.hq_max], ""]]:
		var b := Button.new()
		b.name = String(d[0])
		b.text = String(d[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		var t: String = d[2]
		if t == "":
			b.add_theme_color_override("font_color", PENCIL_RED)
			b.pressed.connect(func() -> void: hq_requested.emit())
		else:
			b.pressed.connect(func() -> void: workshop_requested.emit(t))
		row.add_child(b)
	# a waiting talent pick is said on the map (picks are taken at a raid's aftermath, the Talents screen shows them)
	for o in c.crew:
		if not o.offers.is_empty():
			v.add_child(make_label(tr("%s has a talent pick waiting.") % o.cs, UiTheme.font_px(UiTheme.CAPTION), PENCIL_YELLOW))


## The advance choice after a won netrun (`c.adv`): the GO move is legal when the site just taken is still claimed and
## has a free station place (the rules' advance_move checks; preview == result in test_sc1_advance_stickers).
func go_why() -> Dictionary:
	var c: BCampaignState = gs.c
	if c.adv.is_empty():
		return {"ok": false, "why": BCampaignSession.WHY_NO_ADVANCE}
	if c.op(int(c.adv["op"])) == null:
		return {"ok": false, "why": BCampaignSession.WHY_NO_OP}
	var s: Dictionary = c.site(String(c.adv["site"]))
	if s.is_empty() or String(s["state"]) != "claimed" or gs.occupants(String(s["id"])).size() >= gs.K.lv("stationCap"):
		return {"ok": false, "why": BCampaignSession.WHY_STATION, "rule": "full"}
	return {}


## STAY over the operative's station (our HQ's box when stationed home), GO over the site just taken, a dispatch line,
## the key chip. Positioned by `_place_advance` once the sites are laid out.
func _advance_stickers() -> void:
	var c: BCampaignState = gs.c
	if c.adv.is_empty():
		return
	var o: BOperativeState = c.op(int(c.adv["op"]))
	var site: Dictionary = c.site(String(c.adv["site"]))
	var from_id: String = c.station_of(o.id) if o != null else BCampaignState.HQ
	var from_name: String = tr("our HQ") if from_id == BCampaignState.HQ else String(c.site(from_id).get("name", from_id))
	var to_name: String = String(site.get("name", c.adv["site"]))
	var layer := Control.new()
	layer.name = "AdvanceLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var stay := BAdvanceSticker.new("STAY", Palette.TEXT_HI, STAY_TILT, tr("hold %s") % from_name)
	stay.name = "Move_advance_no"
	stay.set_meta("move", "advance:no")
	stay.set_meta("at", from_id)
	stay.tooltip_text = tr("hold %s") % from_name
	stay.pressed.connect(func() -> void: intent.emit("advance:no"))
	layer.add_child(stay)
	var gw: Dictionary = go_why()
	if gw.is_empty():
		var go := BAdvanceSticker.new("GO", Palette.CELL_ACID, GO_TILT, tr("move up"))
		go.name = "Move_advance_yes"
		go.set_meta("move", "advance:yes")
		go.set_meta("at", String(c.adv["site"]))
		go.tooltip_text = tr("move up to %s") % to_name
		go.pressed.connect(func() -> void: intent.emit("advance:yes"))
		layer.add_child(go)
	var line: String = tr("DISPATCH // %s is ours. Move %s up, or hold %s?") % [to_name, o.cs if o != null else "?", from_name]
	if not gw.is_empty():
		line = tr("DISPATCH // %s is ours. %s holds %s: %s") % [to_name, o.cs if o != null else "?", from_name, BWords.why(gw)]
	var disp := make_label(line, UiTheme.font_px(UiTheme.BASE_SIZE), PENCIL_YELLOW)
	disp.name = "Dispatch"
	layer.add_child(disp)
	layer.add_child(_advance_panel(site, o, from_name, to_name, gw.is_empty()))
	var keys := make_label(tr("G  go   .   S  stay") if gw.is_empty() else tr("S  stay"), UiTheme.font_px(UiTheme.CAPTION), TEAL)
	keys.name = "AdvanceKeys"
	layer.add_child(keys)
	_pencil = PencilSet.under(layer)  # critic r1 (city 3): the wax arrow STAY > GO and the ring round GO's site, over the stickers


## The site panel of the advance choice: the site taken (tier, name), who goes, what it gives, and STAY / GO as the two
## options with their keys.
func _advance_panel(site: Dictionary, o: BOperativeState, from_name: String, to_name: String, can_go: bool) -> Control:
	var panel := PanelContainer.new()
	panel.name = "SitePanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.NET_BG_INNER, 0.94)
	sb.border_color = Palette.CELL_ACID
	sb.set_border_width_all(2)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(ADVANCE_PANEL_W, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	var head := make_label(tr("T%d // %s") % [int(site.get("tier", 0)), to_name.to_upper()], UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	head.name = "SiteHead"
	v.add_child(head)
	var who: String = o.cs.to_upper() if o != null else "?"
	v.add_child(make_label(tr("CREW HERE  %s") % who if can_go else tr("CREW  %s  holds %s") % [who, from_name], UiTheme.font_px(UiTheme.CAPTION), TEAL))
	var gives: PackedStringArray = PackedStringArray()
	var a: Variant = site.get("assets")
	if a is Dictionary:
		var ks: Array = (a as Dictionary).keys()
		IdSort.sort_ids(ks)
		for k in ks:
			gives.append("%s x%d" % [String(k).to_upper(), int((a as Dictionary)[k])])
	var gl := make_label(tr("GIVES  %s") % (" . ".join(gives) if not gives.is_empty() else tr("a street to hold")), UiTheme.font_px(UiTheme.CAPTION), PENCIL_YELLOW)
	gl.name = "Gives"
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD
	gl.max_lines_visible = 1
	gl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	gl.custom_minimum_size.x = ADVANCE_PANEL_W - 24.0
	v.add_child(gl)
	var stay := make_label(tr("S  STAY   hold %s") % from_name, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	stay.name = "OptionStay"
	v.add_child(stay)
	var go := make_label(tr("G  GO     move up to %s") % to_name if can_go else tr("GO     not possible now"), UiTheme.font_px(UiTheme.BODY),
		Palette.CELL_ACID if can_go else Palette.TEXT_LO)
	go.name = "OptionGo"
	v.add_child(go)
	return panel


## Puts STAY / GO over their sites' boxes (SiteLayer px + its offset), the dispatch line and the key chip at the foot.
func _place_advance() -> void:
	var layer: Control = get_node_or_null("AdvanceLayer")
	if layer == null or _sites == null:
		return
	var tips: Dictionary = {}
	for n in ["Move_advance_no", "Move_advance_yes"]:
		var s: BAdvanceSticker = layer.get_node_or_null(n)
		if s == null:
			continue
		var id: String = String(s.get_meta("at"))
		var r: Rect2 = _rects.get("_home" if id == BCampaignState.HQ else id, Rect2())
		if not r.has_area():
			r = Rect2(Vector2(40, 40), Vector2.ZERO)
		var sz: Vector2 = s.size
		# critic r1 (city 3): GO stands up-right of its site's badge with its tail down to it, never over it
		var at: Vector2 = _sites.position + Vector2(r.end.x + STAY_GAP, r.position.y - sz.y - STAY_GAP)
		if n == "Move_advance_no":
			# A-157: STAY stands beside its station (left of the box, else right), never over the ring drawn at the END stop
			at = _sites.position + Vector2(r.position.x - sz.x - STAY_GAP, r.get_center().y - sz.y * 0.5)
			if at.x < 2.0:
				at.x = _sites.position.x + r.end.x + STAY_GAP
		s.position = Vector2(clampf(at.x, 2.0, _vs().x - sz.x - 2.0), clampf(at.y, 2.0, _vs().y - sz.y - 2.0))
		var bc: Vector2 = _sites.position + r.get_center()
		var sc: Vector2 = s.position + sz * 0.5
		var d: Vector2 = (sc - bc).normalized() if sc != bc else Vector2.UP
		var tip: Vector2 = bc + d * (r.size.x * 0.5 + TAIL_RIM * 2.0)
		s.tail_to = tip - s.position
		tips[n] = {"sticker": Rect2(s.position, sz), "badge": bc, "r": r.size.x * 0.5}
	_lay_advance_pencil(tips)
	var disp: Label = layer.get_node_or_null("Dispatch")
	if disp != null:
		disp.position = Vector2(LEFT_W + 20.0, _vs().y - 30.0)
	var panel: Control = layer.get_node_or_null("SitePanel")
	if panel != null:
		panel.position = Vector2(_vs().x - ADVANCE_PANEL_W - 14.0, _vs().y - panel.get_combined_minimum_size().y - 34.0)
	var keys: Label = layer.get_node_or_null("AdvanceKeys")
	if keys != null:
		keys.position = Vector2(_vs().x - 160.0, _vs().y - 28.0)


## Critic r1 (city 3, advance_choice): the player's plan in wax (the kit's PencilSet): an arrow bent from STAY up to GO's
## site, stopping short of its badge, and a hand ring round that badge. Laid again each layout (the marks keep their
## write-on). No GO (the rules refuse it): no pencil.
func _lay_advance_pencil(tips: Dictionary) -> void:
	if _pencil == null or not is_instance_valid(_pencil):
		return
	_pencil.begin()
	if tips.has("Move_advance_no") and tips.has("Move_advance_yes"):
		var st: Rect2 = tips["Move_advance_no"]["sticker"]
		var bc: Vector2 = tips["Move_advance_yes"]["badge"]
		var br: float = float(tips["Move_advance_yes"]["r"])
		var a := Vector2(st.end.x, st.position.y)
		var d: Vector2 = (bc - a).normalized() if bc != a else Vector2.UP
		var b: Vector2 = bc - d * (br * BMapSiteBadge.HOVER_SCALE + ARROW_HEAD)
		var mid: Vector2 = (a + b) * 0.5 + (b - a).orthogonal() * ARROW_BEND
		var curve := PackedVector2Array()
		for i in ARROW_POINTS + 1:
			var t: float = float(i) / float(ARROW_POINTS)
			curve.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
		var hd: Vector2 = (b - curve[curve.size() - 2]).normalized()
		var head := PackedVector2Array([b - hd * ARROW_HEAD + hd.orthogonal() * ARROW_HEAD * 0.6, b, b - hd * ARROW_HEAD - hd.orthogonal() * ARROW_HEAD * 0.6])
		_pencil.stroke("advance_arrow", [curve, head] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN)
		var rr: float = br * BMapSiteBadge.HOVER_SCALE + ARROW_RING_GAP
		_pencil.circle("advance_ring", bc, Vector2(rr, rr), GreasePencilMark.Ink.PLAN)
	_pencil.end()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or gs == null or gs.c.adv.is_empty():
		return
	if k.keycode == KEY_G and go_why().is_empty():
		intent.emit("advance:yes")
		accept_event()
	elif k.keycode == KEY_S:
		intent.emit("advance:no")
		accept_event()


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
	_stop_px = []
	if gs.city != null:
		_layout_city()
	else:
		cam = null
		if _tex != null:
			_tex.visible = false
		_layout_sites()
	_place_advance()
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
	_anchors.clear()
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
	var reserve: float = BMapSiteBadge.STEM_REST + BMapSiteBadge.DISC_R
	fr.position.y += reserve
	fr.size.y -= reserve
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
		_anchors[id] = c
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
	if marks3d != null:
		var mk: Dictionary = CityMapMarks.marks_for(gs, places, route)
		if not gs.c.rctx.is_empty() and gs.raid != null and not gs.raid.route_banner().is_empty():
			mk["stops"] = [] as Array[Dictionary]  # critic r1 (city 4): the raid's stops are the raid look's 2D mark set (stop_marks)
		marks3d.show_marks(mk, ground, cam.ortho / maxf(vs.x, 1.0))  # art lane B (B-106)
		if marks3d.cfg.zr_mm_route_screen:
			_route_px = PackedVector2Array()  # art lane B (B-106): the route at the 3D stop rings' height, drawn in screen space
			for p in marks3d.route_world:
				var q: Vector2 = cam.project(p)
				if q != Vector2.INF:
					_route_px.append(q - off)
		if marks3d.cfg.zr_mm_stops_screen:
			for st: Dictionary in marks3d.stop_rings:  # art lane B (B-106): the stop rings over the roofs, in screen space
				var parts: Array[PackedVector2Array] = []
				for part: PackedVector3Array in st["parts"]:
					var pp := PackedVector2Array()
					for p in part:
						var q: Vector2 = cam.project(p)
						if q != Vector2.INF:
							pp.append(q - off)
					parts.append(pp)
				_stop_px.append({"role": st["role"], "parts": parts})
	_sync_badges()
	_layout_stop_marks(places, ground)
	_place_plate()


## Critic r1 (city 4): the called raid on the map in the raid look's own mark set (A-161 / B-108, RaidStopMarksLayer):
## the stops of the rules' route banner at review (TARGET current, THEN to come, END . HQ with the heart), their rings
## and chips crisp in the corp's and our inks, and the route dotted with its arrowheads. No raid called: none.
func _layout_stop_marks(places: Dictionary, ground: Callable) -> void:
	var b: Dictionary = gs.raid.route_banner() if gs.raid != null and not gs.c.rctx.is_empty() else {}
	if b.is_empty() or cam == null:
		if stop_marks != null and is_instance_valid(stop_marks):
			stop_marks.queue_free()
		stop_marks = null
		return
	if stop_marks == null or not is_instance_valid(stop_marks):
		stop_marks = RaidStopMarksLayer.new()
		_sites.add_child(stop_marks)
		_sites.move_child(stop_marks, -1)
	stop_marks.position = Vector2.ZERO
	stop_marks.size = _sites.size
	stop_marks.board = Rect2(-_sites.position, _vs())
	var cfg: CityConfig = CityView3D.CONFIG
	var bpp: float = cam.ortho / maxf(_vs().x, 1.0)
	var lift: float = CityStopSeam.stop_lift(cfg)
	var off: Vector2 = _sites.position
	var st: Array[Dictionary] = RaidStopMarks.stops(b, BRaidView.STEP_BRIEF, false)
	for s in st:
		var key: String = BMapSiteBadge.HOME if bool(s["hq"]) else String(s["id"])
		var cell: Rect2i = (places[key]["cell"] as Rect2i) if places.has(key) else Rect2i()
		var p: Vector2 = Vector2.INF
		var parts: Array[PackedVector2Array] = []
		var r_px: float = 0.0
		if cell.has_area():
			var m: Dictionary = RaidStopMarks.project_stop(cfg, cam, cell, ground, lift, bpp, String(s["role"]), String(s["state"]), off)
			p = m["c"]
			parts = m["parts"]
			r_px = float(m["r_px"])
		var anchor: Vector2 = p
		if bool(s["hq"]) and _rects.has(BMapSiteBadge.HOME):
			# our HQ's heart is its own badge on the map (BMapSiteBadge), not drawn twice; END . HQ hangs over that badge
			anchor = (_rects[BMapSiteBadge.HOME] as Rect2).get_center()
			r_px = (_rects[BMapSiteBadge.HOME] as Rect2).size.y * 0.5
		s.merge({"c": p, "parts": parts, "r_px": r_px, "on": p != Vector2.INF, "anchor": anchor, "hq": false}, true)
	var legs: Array[Dictionary] = []
	var whole: PackedVector2Array = route_lots()
	if whole.size() > 1:
		legs.append({"pts": _clear_of_home(RaidStopMarks.project_lots(cfg, cam, whole, ground, lift, off)), "off": false})
	else:
		for lg in RaidStopMarks.legs(st):
			var a: Array = RaidStopMarks.station(gs.c, String(st[int(lg["from"])]["id"]))
			var z: Array = RaidStopMarks.station(gs.c, String(st[int(lg["to"])]["id"]))
			if a.is_empty() or z.is_empty():
				continue
			legs.append({"pts": RaidStopMarks.project_lots(cfg, cam, gs.city.route_polyline([a, z]), ground, lift, off), "off": bool(lg["off"])})
	stop_marks.stops = st
	stop_marks.legs = legs
	stop_marks.queue_redraw()


## The route's points with the ends that run under our HQ's badge (disc and chip) dropped, so the dots stop at its rim.
func _clear_of_home(pts: PackedVector2Array) -> PackedVector2Array:
	var b: BMapSiteBadge = _badges.get(BMapSiteBadge.HOME)
	if b == null or not _rects.has(BMapSiteBadge.HOME):
		return pts
	var box: Rect2 = BMapSiteBadge.footprint(b.collapsed, b.chip)
	box.position += (_rects[BMapSiteBadge.HOME] as Rect2).get_center()
	var out := PackedVector2Array(pts)
	while out.size() > 2 and box.has_point(out[out.size() - 1]):
		out.remove_at(out.size() - 1)
	while out.size() > 2 and box.has_point(out[0]):
		out.remove_at(0)
	return out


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
		set_hover_site(site_at((e as InputEventMouseMotion).position))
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
	if _plate_head != null:
		_plate_head.text = String(s.get("name", "")).to_upper()
	if s.is_empty():
		_info.text = "" if _plate != null else tr("Hover a site.")
		return
	var occ: PackedStringArray = []
	for o in gs.occupants(hover_site):
		occ.append(o.cs)
	var line: String = "%s   %s   T%d   %s" % [String(s["name"]), String(s["kind"]) if s["kind"] != null else "",
		int(s["tier"]), BWords.site_state_word(gs.site_state(s))]
	if _plate != null:
		line = "%s . T%d   %s" % [String(s["kind"]) if s["kind"] != null else tr("CORP HQ"), int(s["tier"]), BWords.site_state_word(gs.site_state(s)).to_upper()]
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
		if not _badges.is_empty():
			return  # critic r1 (city 1): the sites are badges on stalks (BMapSiteBadge), not boxes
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
	_draw_hover_lot()
	_draw_stems()
	if marks3d != null:
		if stop_marks == null:
			_draw_route()  # art lane B (B-106): the links and buildings are 3D light in the city (CityMapMarks); the route stays 2D
		return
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
	_draw_route()


## Critic r1 (city 2): the hovered site's lot washed in its badge's ring ink, its edge drawn.
func _draw_hover_lot() -> void:
	var fp: PackedVector2Array = _feet.get(hover_site, PackedVector2Array())
	if fp.size() < 3 or not _badges.has(hover_site):
		return
	var ink: Color = BMapSiteBadge.ring_ink((_badges[hover_site] as BMapSiteBadge).state)
	var loop: PackedVector2Array = fp.duplicate()
	loop.append(fp[0])
	for g in Geometry2D.offset_polygon(fp, HOVER_WASH_GROW, Geometry2D.JOIN_ROUND):
		_sites.draw_colored_polygon(g, Color(ink, HOVER_WASH_ALPHA))
	_sites.draw_polyline(loop, ink, HOVER_EDGE_W)


## Critic r1 (city 1): each badge's stalk from its building up to the disc (an ink backing under a pale line), its foot dot.
func _draw_stems() -> void:
	var ids: Array = _badges.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var a: Vector2 = _anchors.get(id, Vector2.INF)
		var r: Rect2 = _rects.get(id, Rect2())
		if a == Vector2.INF or not r.has_area():
			continue
		var top := Vector2(r.get_center().x, r.end.y)
		var ink: Color = BMapSiteBadge.ring_ink((_badges[id] as BMapSiteBadge).state) if String(id) != BMapSiteBadge.HOME else Palette.CELL_PINK
		_sites.draw_line(a, top, Palette.INK, STEM_BACK_W)
		_sites.draw_line(a, top, ink, STEM_W)
		_sites.draw_circle(a, STEM_FOOT_R + 1.0, Palette.INK)
		_sites.draw_circle(a, STEM_FOOT_R, ink)


## The called raid's route: the red line with its source dot and its head at our HQ.
func _draw_route() -> void:
	if _route_px.size() > 1:
		_sites.draw_polyline(_route_px, Color(PENCIL_RED, 0.35), 9.0)
		_sites.draw_polyline(_route_px, PENCIL_RED, 4.0)
		var a: Vector2 = _route_px[_route_px.size() - 2]
		var b: Vector2 = _route_px[_route_px.size() - 1]
		var d: Vector2 = (b - a).normalized() if a != b else Vector2.RIGHT
		_sites.draw_colored_polygon(PackedVector2Array([b + d * 12.0, b - d * 6.0 + d.orthogonal() * 9.0, b - d * 6.0 - d.orthogonal() * 9.0]), PENCIL_RED)
		_sites.draw_circle(_route_px[0], 7.0, PENCIL_RED)
	if _stop_px.is_empty():
		return
	var mc: CityConfig = marks3d.cfg if marks3d != null else CityView3D.CONFIG
	for st: Dictionary in _stop_px:
		var col: Color = CityMapMarks.stop_colour(String(st["role"]))
		for pp: PackedVector2Array in st["parts"]:
			if pp.size() > 1:
				_sites.draw_polyline(pp, Color(col, mc.zr_mm_stop_halo_alpha), mc.zr_mm_stop_halo_px)
				_sites.draw_polyline(pp, col, mc.zr_mm_stop_line_px)


func _draw_box(r: Rect2, title: String, sub: String, col: Color, font: Font, hot: bool) -> void:
	var t_y: float = r.size.y * 0.36
	_sites.draw_rect(r, Color(col, 0.85))
	_sites.draw_rect(r, PENCIL_YELLOW if hot else INK, false, 3.0 if hot else 1.0)
	_sites.draw_string(font, r.position + Vector2(8, t_y), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.LABEL), INK)
	_sites.draw_string(font, r.position + Vector2(8, t_y * 2.0), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.CAPTION), INK)
