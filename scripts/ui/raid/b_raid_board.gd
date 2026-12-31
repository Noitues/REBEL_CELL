class_name BRaidBoard
extends Control
## Raid board (S8c placeholder marks over the 3D city at raid zoom; art seam `RaidBoard`, art's look code replaces
## the marks under `scripts/ui/raid/look/`). Draws from what the view hands in, never changes state:
## the faint cell grid, the corp routes (red pencil) with their entries, HQ / core, the sites; the posts (class
## color), the slots of a held piece (cyan corner brackets, lit), the dock radius, docked pieces (tag on a role pad,
## tether to the post), placed devices; the hovered cell (yellow brackets + the piece's reach when legal, a red struck
## circle + the rules' short word when refused); hovering a piece or a post shows its reach. Playback: the frame's
## units, shots (tracers from the slot), kills (X, with who did it) and chain callouts.

## A cell was pressed (left: place / pick, right: drop the held piece).
signal cell_pressed(cell: int, button: int)
## The hovered cell changed (-1 = none).
signal hover_changed(cell: int)

## SC4c: a lit slot's amber fill and hatch (alpha of the wash and of each line, lines + 1 stripes).
const LIT_FILL := 0.28
const LIT_LINE := 0.7
const LIT_HATCH := 5
## RS1b pass 9: a placement cell's three states.
const CELL_VALID := "valid"
const CELL_HOVER := "hover"
const CELL_TAKEN := "taken"
var gs: BCampaignSession = null
var model: BRaidPlaceModel = null
## The raid state drawn (the raid, or the briefing's preview of it).
var rs: BRaidState = null
var centers := PackedVector2Array()
var polys: Array[PackedVector2Array] = []
## The held piece ("" = none) and the hovered cell (-1 = none): view selections, not game state.
var held: String = ""
var hover: int = -1
## Playback: the round record and the frame shown ({} = planning).
var ev: Dictionary = {}
var frame: Dictionary = {}
## Dim the board (the aftermath).
var dim: bool = false
## The raid look (scripts/ui/raid/look, RaidLookSkin) draws the posts as beacons and the playback frame: skip the
## placeholder marks for those (the routes, sites, slots and hover stay here).
var look_on: bool = false
## Critic r1 (raid 1): the raid look's numbers for the plate-scale planning marks, and the last mouse point over the
## board (the held sticker rides it; INF = the mouse is off the board, the sticker sits on the hovered cell).
var look: RaidLook = RaidLook.shared()
## RS1b pass 7 (Call Down from RaidLookSkin): false = the corp routes' entry badges are drawn by the stop layer.
var entry_badges_on: bool = true
## A-196 raid noir stage: the board lies on the noir stage (BRaidView.noir_stage_on): no faint grid, no corp pencil
## routes or darkening; the placement cells are thin holo cells (RaidNoirStageLook cell_*) that brighten on hover and
## fill when selected or taken. Picking is unchanged (the same polys).
var noir: bool = false
var noir_look: RaidNoirStageLook = RaidNoirStageLook.shared()
## A-196 int14: the cells (index -> true) the noir stage draws at rest (open street); set by the view.
var noir_street: Dictionary = {}
## A-203 holoboard (RaidHoloDraw; set by the view): on the holoboard, its tactical layer's share shown (0..1), the
## core's projected hex prism {base, top, inner}, the lane mouths' badges [{at, letter, n}] and the FREE CELLS chip's
## corner (INF = none).
var holo: bool = false
var holo_k: float = 0.0
var holo_core: Dictionary = {}
var holo_badges: Array[Dictionary] = []
var holo_free_at: Vector2 = Vector2.INF
## RC1: the FREE CELLS chip's rect as last drawn (board px; empty when none), so the view's wax keeps off it as it
## keeps off the HUD's plates.
var holo_free_rect: Rect2 = Rect2()
## RV5 (A-211, set by the view): the v5 planning board's marks: flat cells, no hover hatch, ghost, snap ring or held
## counter (the held item's legal cells carry placement; the tray shows IN HAND).
var rv5: bool = false
## RV5 marks_style "pencil": the lane chips and the crew post are stickers (RaidHoloPencil), not drawn here.
var rv5_pencil: bool = false
## The holo layer's own marks this draw (board px: the core, its pips, the pieces, the badges, the post labels).
var holo_blocked: Array[Rect2] = []
## B5 (sweep 5, HOUSE 3.8: plain boxes on the playback): the holo layer's lane mouth chips and crew post labels as kit
## word stickers (RaidHoloDraw asks for them while the board draws; made after the draw).
var words: RaidWordStickers = null
var _mouse: Vector2 = Vector2.INF
var _pencil: PencilSet = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_input_board)
	mouse_exited.connect(_on_mouse_exited)


## Sets the hovered cell (the view and the tests call it like the mouse does).
func set_hover(c: int) -> void:
	if c == hover:
		return
	hover = c
	hover_changed.emit(c)
	queue_redraw()


func _input_board(e: InputEvent) -> void:
	var mm := e as InputEventMouseMotion
	if mm != null:
		_mouse = mm.position
		set_hover(BRaidStage.cell_at(polys, mm.position))
		if held != "":
			queue_redraw()
		return
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
		var c: int = BRaidStage.cell_at(polys, mb.position)
		set_hover(c)
		cell_pressed.emit(c, mb.button_index)
		accept_event()


## The screen center of cell `c` (art seam: pieces stand here).
func cell_center(c: int) -> Vector2:
	return centers[c] if c >= 0 and c < centers.size() else Vector2.ZERO


## The cells' mean half size (px; the slot diamonds and the look read it).
func cell_px() -> float:
	return _cell_px()


func _cell_px() -> float:
	if polys.is_empty():
		return 24.0
	var p: PackedVector2Array = polys[0]
	return maxf(8.0, (p[0].distance_to(p[2]) + p[1].distance_to(p[3])) * 0.25)


func _draw() -> void:
	if words == null:
		words = RaidWordStickers.new()
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(words)
	words.begin()
	_draw_board()
	words.end()


func _draw_board() -> void:
	if gs == null or rs == null or model == null or centers.is_empty():
		return
	var s: BRaidState = rs
	var g: RaidGrid = s.grid
	var font: Font = get_theme_default_font()
	var px: float = _cell_px()
	var fs: int = UiTheme.font_px(UiTheme.CAPTION)
	# RS1b pass 10 (judge raid_ig13: "darken the city under the stop ring so the cells pop")
	if look_on and model.planning() and frame.is_empty() and look.ring_darken_alpha > 0.0 and not hq_stop() and not noir:
		_darken_under_board()
	# Faint cell grid, the street cells a little stronger.
	for cl in (g.cells if not noir else []):
		var poly: PackedVector2Array = polys[cl.id]
		if cl.road:
			draw_colored_polygon(poly, Color(BRaidLook.GRID, 0.10))
		var ring := poly.duplicate()
		ring.append(poly[0])
		draw_polyline(ring, Color(BRaidLook.GRID, 0.16 if cl.road else 0.07), 1.0)
	# Corp routes (red pencil), entry badge with the route letter.
	for p in (g.paths if not noir else []):
		var pts := PackedVector2Array()
		for c in p.cells:
			pts.append(centers[c])
		draw_polyline(pts, Color(BRaidLook.ROUTE, 0.85), maxf(2.0, px * 0.12), true)
		# RS1b pass 7: on a compact plan the stop layer draws the entry badges outside the stop fought's ring
		if not pts.is_empty() and entry_badges_on:
			draw_circle(pts[0], px * 0.32, BRaidLook.ROUTE)
			_text(font, pts[0], char(65 + p.id), fs, Palette.INK)
	# Sites and the HQ / core (not on the noir stage: its node buildings and tags carry them).
	for st in (g.sites if not noir else []):
		var sc: Vector2 = centers[int(st["cell"])]
		draw_rect(Rect2(sc - Vector2(px, px) * 0.45, Vector2(px, px) * 0.9), Palette.NOTE_PAPER, false, 2.0)
		_text(font, sc + Vector2(0, -px * 0.6), String(st["id"]), fs, Palette.NOTE_PAPER)
	if g.hq >= 0 and g.hq < centers.size() and not noir:
		var hc: Vector2 = centers[g.hq]
		draw_circle(hc, px * 0.42, Color(Palette.CELL_PINK, 0.85))
		# RS1b pass 10 (judge raid_ig13: "label the pink blob"): it is the site's core, where the corp's units go
		if look_on and not hq_stop():  # at our HQ the core is the HQ heart, already marked
			_badge(font, hc + Vector2(0, px * 0.42 + fs * 0.9), tr("CORE"), fs, Palette.CELL_PINK)
		# RS1b pass 6 (judge raid_ig9: "CORE readout duplicated"): the count goes while the view's CORE chip shows it
		if not core_count_shown_elsewhere():
			_text(font, hc, "%d/%d" % [int(s.d["core"]), s.lv.core], fs, Palette.INK)
	if noir and not holo:
		_draw_noir_tactics(font, px)
	_draw_slots(px)
	_draw_pieces(font, px, fs)
	_draw_replace(font, px, fs)
	if frame.is_empty():
		_draw_strikes(font, px, fs)
	if noir and holo:
		RaidHoloDraw.tactics(self, font)
	if not frame.is_empty():
		if not look_on:
			_draw_frame(font, px, fs)
	else:
		_draw_hover(font, px, fs)
	_draw_held()
	if dim:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.NIGHT_SKY, look.after_dim_alpha))
	_lay_pencil.call_deferred()


## RS1b pass 6: whether the view shows this raid's core count in its CORE chip (RaidLook core_count_dedupe), so the
## site's own counter is not drawn twice.
func core_count_shown_elsewhere() -> bool:
	if not look.core_count_dedupe or get_parent() == null:
		return false
	var chip: Control = get_parent().find_child("CoreChip", true, false) as Control
	return chip != null and chip.is_visible_in_tree()


func _draw_slots(px: float) -> void:
	if not model.planning() or not frame.is_empty():
		return
	if noir:
		if holo:
			RaidHoloDraw.cells(self)
		else:
			_draw_noir_cells()
		return
	var lit: Dictionary = {}
	if held != "":
		for c in model.slots(held):
			lit[c] = true
		# RS1b pass 8 (judge raid_ig11: "dim the invalid cells"): every cell the held piece may not take goes darker
		if look_on and look.held_dim_alpha > 0.0:
			for cl in rs.grid.cells:
				if not lit.has(cl.id):
					draw_colored_polygon(polys[cl.id], Color(Palette.NIGHT_SKY, look.held_dim_alpha))
		var rad: Dictionary = model.radius(held)
		if not rad.is_empty() and model.radius_limits(held):
			_dash_square(int(rad["center"]), int(rad["r"]), BRaidLook.class_color(gs.cr.op_classes, _held_cls()))
	# Every post's slots as corner brackets; the held piece's slots lit.
	var seen: Dictionary = {}
	for pc in model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON:
			continue
		for c in model.slots(String(pc["id"])):
			seen[c] = true
	for c in lit:
		seen[c] = true
	if look_on and look.plaza_on and hq_stop():
		_plaza(seen.keys(), px)
	for c in seen:
		var on: bool = lit.has(c)
		if look_on and not on:
			_slot_diamond(int(c), px)
			continue
		if on and look_on:
			# critic r1 (raid 1, r8_place): the held piece's slots are lit cyan cells at full value
			# RS1b pass 7 (judge raid_ig10: "never the flat quads"): an outlined cell with its glow and ground decal
			if look.slot_outlined:
				_outlined_cell(polys[c], centers[c], look.target_slot_ink, 1.0, true, cell_state(int(c)))  # RS1b pass 9: not the pale grid glass
				continue
			var ring: PackedVector2Array = polys[c].duplicate()
			ring.append(polys[c][0])
			draw_colored_polygon(polys[c], Color(BRaidLook.GRID, look.slot_fill_alpha))
			draw_polyline(ring, Palette.INK, look.slot_edge_px + 2.0)
			draw_polyline(ring, BRaidLook.GRID, look.slot_edge_px)
			continue
		if on:
			# SC4c: the held piece's slots are lit amber with a hatch (the plates' orange hatch), not a faint wash
			draw_colored_polygon(polys[c], Color(Palette.CRT_AMBER, LIT_FILL))
			var pl: PackedVector2Array = polys[c]
			for h in range(1, LIT_HATCH):
				var t: float = float(h) / float(LIT_HATCH)
				draw_line(pl[0].lerp(pl[1], t), pl[3].lerp(pl[2], t), Color(Palette.CRT_AMBER, LIT_LINE), 1.5)
		_brackets(int(c), Color(BRaidLook.GRID, 0.95 if on else 0.45), 2.0 if on else 1.0)
		if on and model.piece_at(int(c)) != "" and model.piece_at(int(c)) != held and not model.replaces_support(held, int(c)):
			draw_circle(centers[c] + Vector2(px * 0.4, -px * 0.4), px * 0.1, BRaidLook.BAD)


## A-196 raid noir stage: every post's slots (and the held piece's legal cells) as thin holo cells on the stage: an
## inset outline with a soft glow and corner pips; hovered = a white fill and a thicker line; selected (the held
## piece's own cell) or taken = filled in the taken ink; while a piece is held, the cells it may not take are dim.
## A-196 blend: the planning view's tactical layer in the noir language (RaidNoirStageLook Tactical): the stop's zone
## as a soft glowing outline round the board, the corp's lanes with their A/B entry badges, the core marker, the
## crew posts and their weapons' tethers.
func _draw_noir_tactics(font: Font, px: float) -> void:
	var nl: RaidNoirStageLook = noir_look
	var g: RaidGrid = rs.grid
	var pts := PackedVector2Array()
	for pq: PackedVector2Array in polys:
		pts.append_array(pq)
	var hull: PackedVector2Array = Geometry2D.convex_hull(pts)
	if hull.size() > 2:
		draw_polyline(hull, Color(nl.zone_ink, nl.zone_glow_alpha), nl.zone_glow_px, true)
		draw_polyline(hull, Color(nl.zone_ink, nl.zone_line_alpha), nl.zone_line_px, true)
	var bf: Font = Palette.display()
	for p in g.paths:
		var lp := PackedVector2Array()
		for c in p.cells:
			lp.append(centers[c])
		if lp.size() < 2:
			continue
		draw_polyline(lp, Color(nl.lane_ink, nl.lane_glow_alpha), nl.lane_glow_px, true)
		draw_polyline(lp, Color(nl.lane_ink, nl.lane_alpha), nl.lane_px, true)
		if true:  # the stage always marks the corp's entries (its A / B lanes)
			draw_circle(lp[0], nl.badge_lane_r, Color(Palette.NOIR_SKY, 0.9))
			draw_arc(lp[0], nl.badge_lane_r, 0.0, TAU, 28, nl.lane_ink, 2.0, true)
			var ch: String = char(65 + p.id)
			var cw: float = bf.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, nl.badge_px).x
			draw_string(bf, lp[0] + Vector2(-cw * 0.5, nl.badge_px * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, nl.badge_px, nl.lane_ink)
	if g.hq >= 0 and g.hq < centers.size():
		var hc: Vector2 = centers[g.hq]
		var cr: float = px * nl.core_r_k
		draw_circle(hc, cr * 1.8, Color(nl.core_ink, nl.core_glow_alpha * 0.4))
		draw_arc(hc, cr, 0.0, TAU, 32, nl.core_ink, 2.0, true)
		draw_arc(hc, cr * 0.55, 0.0, TAU, 24, Color(nl.core_ink, 0.7), 1.5, true)
		var t: String = "%s %d/%d" % [tr("CORE"), int(rs.d["core"]), rs.lv.core]
		var tw: float = bf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, nl.badge_px).x
		_noir_plate(bf, hc + Vector2(-tw * 0.5, -cr - nl.badge_px * 0.6), t, nl.badge_px, nl.core_ink)
	var post_at: Dictionary = {}
	for po in model.posts():
		var pc0: int = int(po["cell"])
		if pc0 < 0 or pc0 >= centers.size():
			continue
		post_at[int(po["oid"])] = pc0
		var c: Vector2 = centers[pc0]
		var d := PackedVector2Array([c + Vector2(0, -nl.post_r), c + Vector2(nl.post_r, 0), c + Vector2(0, nl.post_r), c + Vector2(-nl.post_r, 0), c + Vector2(0, -nl.post_r)])
		draw_colored_polygon(d.slice(0, 4), Color(Palette.NOIR_SKY, 0.85))
		draw_polyline(d, nl.post_ink, 2.0, true)
		var cs: String = String(po.get("cs", "")).to_upper()
		_noir_plate(bf, c + Vector2(nl.post_r + 4.0, -nl.post_r - nl.post_label_px * 0.6), "%s %s" % [cs, tr("POST")], nl.post_label_px, nl.post_ink)
	for pc in model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON and int(pc["at"]) >= 0 and post_at.has(int(pc["owner"])):
			draw_dashed_line(centers[post_at[int(pc["owner"])]], centers[int(pc["at"])], Color(nl.post_ink, nl.tether_alpha), 1.5, 6.0)


## A small label `t` on a dark plate (baseline at `at`), so it reads over the cells and the city.
func _noir_plate(f: Font, at: Vector2, t: String, px: int, ink: Color) -> void:
	var w: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_rect(Rect2(at + Vector2(-4.0, -px * 0.95), Vector2(w + 8.0, px * 1.3)), Color(Palette.NOIR_SKY, noir_look.tag_fill_alpha))
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _draw_noir_cells() -> void:
	var nl: RaidNoirStageLook = noir_look
	var lit: Dictionary = {}
	if held != "":
		for c in model.slots(held):
			lit[c] = true
	var seen: Dictionary = {}
	for pc in model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON:
			continue
		for c in model.slots(String(pc["id"])):
			seen[c] = true
	for c in lit:
		seen[c] = true
	var held_at: int = int(model.piece(held).get("at", -1)) if held != "" else -1
	var ids: Array = seen.keys()
	IdSort.sort_ids(ids)
	for c in ids:
		var ci: int = int(c)
		if ci < 0 or ci >= polys.size():
			continue
		var a: float = 1.0 if held == "" or lit.has(ci) else nl.cell_dim_alpha
		var state: String = cell_state(ci)
		if not noir_street.has(ci) and not lit.has(ci) and state != CELL_TAKEN and ci != held_at:
			continue
		var poly := PackedVector2Array()
		for q in polys[ci]:
			poly.append(centers[ci] + (q - centers[ci]) * nl.cell_inset_k)
		var ring: PackedVector2Array = poly.duplicate()
		ring.append(poly[0])
		var ink: Color = nl.cell_ink
		var line: float = nl.cell_line_px
		var fill: float = nl.cell_fill_alpha
		if state == CELL_TAKEN or ci == held_at:
			ink = nl.cell_taken_ink
			fill = nl.cell_taken_alpha
		elif state == CELL_HOVER and lit.has(ci) or (state == CELL_HOVER and held == ""):
			ink = nl.cell_hover_ink
			fill = nl.cell_hover_alpha
			line = nl.cell_hover_line_px
		draw_colored_polygon(poly, Color(Palette.NOIR_SKY, nl.cell_contact_alpha * a))
		draw_colored_polygon(poly, Color(ink, fill * a))
		draw_polyline(ring, Color(ink, nl.cell_glow_alpha * a), line + nl.cell_glow_px, true)
		draw_polyline(ring, Color(ink, nl.cell_line_alpha * a), line, true)
		for q2 in poly:
			draw_circle(q2, nl.cell_pip_px, Color(ink, a))


## Critic r3 (B5's diamonds): slot `c` (not lit) as a filled diamond: the cell's iso diamond grown round its centre to
## RaidLook target_slot_min_px half size (capped at target_slot_grow_max), the slot ink with an ink edge; faint while a
## piece is held (that piece may not go there).
func _slot_diamond(c: int, px: float) -> void:
	var d: PackedVector2Array = slot_poly(polys[c], centers[c], px, look.target_slot_min_px, look.target_slot_grow_max)
	var a: float = look.target_slot_alpha if held == "" else look.target_slot_held_alpha
	if look.slot_outlined:
		# RS1b pass 7 (judge raid_ig10: "flat saturated green quads are the brightest thing on screen"): the slot is an
		# outlined diamond with a faint inner glow over a dark ground decal, the green only in its outline and glow
		# RS1b pass 8: while a piece is held, a slot it may not take keeps no fill tint (dimmed, not lit)
		_outlined_cell(d, centers[c], look.target_slot_ink, a, held == "", cell_state(c))
		return
	draw_colored_polygon(d, Color(look.target_slot_ink, a))
	var ring: PackedVector2Array = d.duplicate()
	ring.append(d[0])
	draw_polyline(ring, Color(Palette.INK, a), look.slot_edge_px)


## RS1b pass 7: cell `poly` (round `centre`) as a world decal: a dark ground decal under it (RaidLook slot_decal_*),
## `slot_glow_steps` inner outlines in `ink` fading inward (the glow), and its outline in `ink` over an ink edge; all at
## `a` of their alpha.
func _outlined_cell(poly: PackedVector2Array, centre: Vector2, ink: Color, a: float, tint: bool = true, state: String = CELL_VALID) -> void:
	draw_colored_polygon(poly, Color(look.slot_decal_ink, look.slot_decal_alpha * a))
	# RS1b pass 11 (judge raid_ig14: "a raised, lit tile, not flat translucent green"; at the HQ stop "readable
	# individual cells with depth"): each cell is a tile inset from its neighbours (cell_inset_k), lifted cell_depth_px
	# on dark side faces, its top a little lighter or darker per cell (cell_vary) with a light bevel on its upper edges
	if look.cell_raised:
		var vary: float = look.cell_vary * (fposmod(sin(centre.dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0) * 2.0 - 1.0)
		ink = ink.lightened(vary) if vary > 0.0 else ink.darkened(-vary)
		var top := PackedVector2Array()
		var lift := Vector2(0.0, -look.cell_depth_px)
		for q in poly:
			top.append(centre + (q - centre) * look.cell_inset_k + lift)
		for i in top.size():
			var p0: Vector2 = top[i]
			var p1: Vector2 = top[(i + 1) % top.size()]
			if (p0.y + p1.y) * 0.5 > centre.y + lift.y:  # a lower edge: its side face drops to the ground
				draw_colored_polygon(PackedVector2Array([p0, p1, p1 - lift, p0 - lift]),
					Color(ink.darkened(look.cell_side_dark), minf(1.0, look.cell_side_alpha * a)))
		poly = top
		centre = centre + lift
	# RS1b pass 9 (judge raid_ig12: "a stronger fill, top-face shading and three clear states"): the fill in the cell's
	# ink, lighter at the top corner and darker at the bottom (a lit top face); hovered = brighter and a thicker rim;
	# occupied = a darker, quieter fill under its piece
	var fill_a: float = look.slot_tint_alpha
	var face: Color = ink
	var rim_px: float = look.slot_outline_px
	var halo_k: float = 1.0
	match state:
		CELL_HOVER:
			face = ink.lightened(look.cell_hover_lift)
			fill_a = look.cell_hover_alpha
			rim_px += look.cell_hover_rim_px
			halo_k = 1.6
		CELL_TAKEN:
			face = ink.darkened(look.cell_taken_dark)
			fill_a = look.cell_taken_alpha
			halo_k = 0.0
	if tint and fill_a > 0.0:
		draw_polygon(poly, top_face_colors(poly, centre, Color(face, fill_a * a), look.cell_face_shade))
	var n: int = maxi(0, look.slot_glow_steps)
	for i in n:
		var k: float = 1.0 - look.slot_glow_inset * float(i + 1) / float(maxi(1, n))
		var g := PackedVector2Array()
		for q in poly:
			g.append(centre + (q - centre) * k)
		g.append(g[0])
		draw_polyline(g, Color(ink, look.slot_glow_alpha * a * (1.0 - float(i) / float(maxi(1, n)))), look.slot_glow_px, true)
	var ring: PackedVector2Array = poly.duplicate()
	ring.append(poly[0])
	if look.slot_halo_px > 0.0 and halo_k > 0.0:
		draw_polyline(ring, Color(ink, minf(1.0, look.slot_halo_alpha * halo_k) * a), rim_px + look.slot_halo_px, true)
	draw_polyline(ring, Color(Palette.INK, a), rim_px + 2.0, true)
	draw_polyline(ring, Color(look.cell_taken_rim, a) if state == CELL_TAKEN else Color(face if state == CELL_HOVER else ink, a), rim_px, true)
	if look.cell_raised and look.cell_bevel_alpha > 0.0:
		for i in poly.size():
			var p0: Vector2 = poly[i]
			var p1: Vector2 = poly[(i + 1) % poly.size()]
			if (p0.y + p1.y) * 0.5 < centre.y:  # the upper edges catch the light
				draw_line(centre + (p0 - centre) * 0.9, centre + (p1 - centre) * 0.9, Color(Palette.WHITE_HOT, look.cell_bevel_alpha * a), 1.5, true)


## RS1b pass 9: the vertex colours of a top-lit face over `poly` (round `centre`): `col` lightened by `shade` at its
## topmost corner, darkened by `shade` at its lowest, in between by height. Pure.
static func top_face_colors(poly: PackedVector2Array, centre: Vector2, col: Color, shade: float) -> PackedColorArray:
	var lo: float = INF
	var hi: float = -INF
	for q in poly:
		lo = minf(lo, q.y)
		hi = maxf(hi, q.y)
	var out := PackedColorArray()
	for q in poly:
		var t: float = (q.y - lo) / maxf(hi - lo, 0.001)
		var c: Color = col.lightened(shade * (1.0 - 2.0 * t)) if t < 0.5 else col.darkened(shade * (2.0 * t - 1.0))
		c.a = col.a
		out.append(c)
	return out


## RS1b pass 9: the state slot `c` is drawn in: occupied (a piece on it), hovered, or empty and valid.
func cell_state(c: int) -> String:
	if model != null and model.piece_at(c) != "" and model.piece_at(c) != held:
		return CELL_TAKEN
	if c == hover:
		return CELL_HOVER
	return CELL_VALID


## RS1b pass 10: a soft dark ellipse round the board's cells (their bounds grown by RaidLook ring_darken_k), in
## ring_darken_steps bands up to ring_darken_alpha at the middle, so the city under the stop ring sits back.
func _darken_under_board() -> void:
	var bb := Rect2(centers[0], Vector2.ZERO)
	for p in polys:
		for q in p:
			bb = bb.expand(q)
	var c: Vector2 = bb.get_center()
	var half: Vector2 = bb.size * 0.5 * look.ring_darken_k
	var n: int = maxi(1, look.ring_darken_steps)
	for i in n:
		var k: float = 1.0 - float(i) / float(n)
		var pts := PackedVector2Array()
		for j in 64:
			var t: float = TAU * float(j) / 64.0
			pts.append(c + Vector2(cos(t) * half.x, sin(t) * half.y) * k)
		draw_colored_polygon(pts, Color(Palette.NIGHT_SKY, look.ring_darken_alpha / float(n)))


## RS1b pass 9 (judge raid_ig12: "at the HQ stop the cells float as a zig-zag ribbon over the buildings; seat them on
## the ground or a cleared plaza"): the convex hull of `cells`' polygons grown by RaidLook plaza_grow cells, filled as a
## dark paved plaza with a drop shadow and an ink kerb, so the cells sit on it instead of on the rooftops.
func _plaza(cells: Array, px: float) -> void:
	var pts := PackedVector2Array()
	for c in cells:
		pts.append_array(polys[int(c)])
	if pts.size() < 3:
		return
	var hull: PackedVector2Array = Geometry2D.convex_hull(pts)
	var grown: Array = Geometry2D.offset_polygon(hull, px * look.plaza_grow, Geometry2D.JOIN_ROUND)
	for g in grown:
		var poly: PackedVector2Array = g
		draw_colored_polygon(Transform2D(0.0, look.held_shadow * 2.0) * poly, Color(Palette.SHADOW, look.plaza_shadow_alpha))
		draw_colored_polygon(poly, Color(look.plaza_ink, look.plaza_alpha))
		var ring: PackedVector2Array = poly.duplicate()
		ring.append(poly[0])
		draw_polyline(ring, Palette.INK, 3.0, true)
		draw_polyline(ring, Color(BRaidLook.GRID, look.plaza_kerb_alpha), 1.5, true)


## RS1b pass 9: whether the stop fought is our HQ (the route banner's hq_stop).
func hq_stop() -> bool:
	if gs == null or gs.raid == null:
		return false
	return gs.raid.at_hq_stop()


## Cell polygon `poly` grown round `centre` so its half size `px` reaches `min_px`, at most `grow_max` times. Pure.
static func slot_poly(poly: PackedVector2Array, centre: Vector2, px: float, min_px: float, grow_max: float) -> PackedVector2Array:
	var k: float = clampf(min_px / maxf(px, 0.001), 1.0, maxf(1.0, grow_max))
	var out := PackedVector2Array()
	for q in poly:
		out.append(centre + (q - centre) * k)
	return out


## Critic r3 / r4 (B5's "REACH 2"): the held weapon's range `rng` over its hatched reach `cells`: a chip in the reach ink
## centred just above the reach's top edge (r4: clear of the TARGET chip at the ring's right).
func _reach_label(font: Font, cells: Array[int], rng: int, fs: int) -> void:
	if cells.is_empty() or rng <= 0:
		return
	var bb := Rect2(centers[cells[0]], Vector2.ZERO)
	for c in cells:
		for q in polys[c]:
			bb = bb.expand(q)
	var t: String = "%s %d" % [tr("REACH"), rng]
	var at := Vector2(bb.get_center().x, bb.position.y - look.reach_label_gap - fs * 0.7)
	_badge(font, at, t, fs, look.reach_ink)


## SC2 (raid rule v50, art `raid_marks.png` REPLACE SUPPORT tile): while a defender's weapon is held, every slot a
## supporter's weapon holds that the held weapon may take is lit amber with an ink edge and reads "replace support".
func _draw_replace(font: Font, px: float, fs: int) -> void:
	if held == "" or not model.planning() or not frame.is_empty():
		return
	for c in model.slots(held):
		if not model.replaces_support(held, int(c)):
			continue
		draw_colored_polygon(polys[c], Color(Palette.CRT_AMBER, 0.35))
		var ring: PackedVector2Array = polys[c].duplicate()
		ring.append(polys[c][0])
		draw_polyline(ring, Palette.INK, 3.0)
		draw_polyline(ring, Palette.CRT_AMBER, 1.5)
		_chip(font, centers[c] + Vector2(0, -px * 0.75), BWords.replace_support().to_upper(), fs)


## The hover's pop-back preview: a dashed amber arrow from the supporter's docked weapon on `c` to its owner's post.
func _pop_back(c: int, px: float) -> void:
	var owner: int = int(model.piece(model.piece_at(c)).get("owner", -1))
	for po in model.posts():
		if int(po["oid"]) == owner and int(po["cell"]) >= 0:
			var a: Vector2 = centers[c]
			var b: Vector2 = centers[int(po["cell"])]
			_dash_line(a, b, Palette.CRT_AMBER)
			var d: Vector2 = (b - a).normalized() if a != b else Vector2.RIGHT
			draw_colored_polygon(PackedVector2Array([b, b - d * px * 0.3 + d.orthogonal() * px * 0.16, b - d * px * 0.3 - d.orthogonal() * px * 0.16]), Palette.CRT_AMBER)
	draw_arc(centers[c], px * 0.55, 0.0, TAU, 32, BRaidLook.PLAN, 2.5)


## The amber REPLACE SUPPORT chip (ink edge, ink word).
func _chip(font: Font, at: Vector2, t: String, fs: int) -> void:
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(at - Vector2(w * 0.5 + 5, fs * 0.75), Vector2(w + 10, fs * 1.5))
	draw_rect(r.grow(1.5), Palette.INK)
	draw_rect(r, Palette.CRT_AMBER)
	_text(font, at, t, fs, Palette.INK)


func _held_cls() -> String:
	var p: Dictionary = model.piece(held)
	for po in model.posts():
		if int(po["oid"]) == int(p.get("owner", -2)):
			return String(po["cls"])
	return ""


func _draw_pieces(font: Font, px: float, fs: int) -> void:
	var post_at: Dictionary = {}
	for po in model.posts():
		if int(po["cell"]) >= 0:
			post_at[int(po["oid"])] = int(po["cell"])
	for pc in model.pieces():
		var at: int = int(pc["at"])
		if at < 0:
			continue
		var c: Vector2 = centers[at]
		# A-196 integration: on the noir stage a placed piece is its glyph in its filled holo cell
		if noir:
			if String(pc["id"]) != held:
				var gid: String = BHqLook.glyph_id(look, gs.RK, String(pc["key"]), String(pc["kind"]) == BRaidPlaceModel.DEVICE)
				if gid != "" and RaidGlyphs.has(look, gid):
					# A-203: a close city view keeps the glyph at a device box's size
					RaidGlyphs.draw(self, look, gid, c, minf(px * noir_look.cell_glyph_k, noir_look.box_device_px * 0.8 * size.y / 1000.0 if holo else INF), noir_look.cell_taken_ink)
			continue
		match String(pc["kind"]):
			BRaidPlaceModel.WEAPON:
				if post_at.has(int(pc["owner"])):
					_dash_line(centers[post_at[int(pc["owner"])]], c, Color(BRaidLook.weapon_color(gs.RK, String(pc["key"])), 0.8))
				if look_on:
					if String(pc["id"]) != held:
						_standing_token(c, px, BRaidLook.weapon_color(gs.RK, String(pc["key"])), gear_of(pc), "")
					continue
				var r := Rect2(c - Vector2(px * 0.5, px * 0.22), Vector2(px, px * 0.44))
				draw_rect(r.grow(2.0), BRaidLook.weapon_color(gs.RK, String(pc["key"])))
				draw_rect(r, Palette.PAPER)
				_text(font, c, BRaidLook.weapon_tag(gs.RK, String(pc["key"]), int(pc["st"])), fs, Palette.INK)
			BRaidPlaceModel.DEVICE:
				# RS1b pass 11 (judge raid_ig14 missed the barricade under Ursa's beacon): on a post's cell the token sits
				# toward the cell's front corner, clear of the beacon's foot
				var dc: Vector2 = c + (Vector2(0.0, px * look.device_on_post_drop) if post_at.values().has(at) else Vector2.ZERO)
				if look_on and BHqLook.glyph_id(look, gs.RK, String(pc["key"]), true) != "":
					_standing_token(dc, px, Palette.CRT_AMBER, {}, String(pc["key"]))
					continue
				if look_on and _device_token(dc, px, String(pc["key"])):
					continue
				draw_rect(Rect2(c - Vector2(px, px) * 0.25, Vector2(px, px) * 0.5), Palette.CRT_AMBER)
				_text(font, c, String(pc["key"]).left(1), fs, Palette.INK)
	if look_on:
		return
	var dimmed: bool = held != ""
	for po in model.posts():
		if int(po["cell"]) < 0:
			continue
		var pc2: Vector2 = centers[int(po["cell"])]
		var col: Color = BRaidLook.class_color(gs.cr.op_classes, String(po["cls"]))
		draw_circle(pc2 + Vector2(0, -px * 0.3), px * 0.34, Color(col, 0.42 if dimmed else 1.0))
		_text(font, pc2 + Vector2(0, -px * 0.3), String(po["cs"]).left(3).to_upper(), fs, Palette.INK)


## RS1b pass 12 (judge raid_ig15: "a standing token with its icon and frame, not a small white tag"): a placed piece
## on the cell at `c`: its shadow on the cell, a stand token_stand_k cells tall, and on it a framed plate
## (token_plate_k cells) rimmed in `col` with the weapon's glyph (`gear`) or the device's (`dev_key`).
func _standing_token(c: Vector2, px: float, col: Color, gear: Dictionary, dev_key: String) -> void:
	var cp: float = _cell_px()
	var sz: Vector2 = look.token_plate_k * cp * 2.0
	var top: Vector2 = c - Vector2(0.0, look.token_stand_k * cp * 2.0)
	var sh := PackedVector2Array()
	for j in 24:
		var t: float = TAU * float(j) / 24.0
		sh.append(c + Vector2(cos(t) * sz.x * 0.4, sin(t) * sz.x * 0.2))
	draw_colored_polygon(sh, Color(Palette.SHADOW, 0.55))
	draw_line(c, top, Palette.INK, 6.0, true)
	draw_line(c, top, col, 3.0, true)
	var r := Rect2(top - Vector2(sz.x * 0.5, sz.y), sz)
	draw_rect(Rect2(r.position + look.held_shadow * 0.5, r.size), Color(Palette.SHADOW, 0.5))
	draw_rect(r.grow(2.0), Palette.INK)
	draw_rect(r, Palette.NIGHT_SKY)
	draw_rect(r, col, false, 2.5)
	var mid: Vector2 = r.get_center()
	if not gear.is_empty():
		var k: float = minf(sz.x / look.gear_size.x, sz.y / look.gear_size.y) * 0.8
		RaidCrewLook.draw_gear_tag(self, look, DefaceLook.shared(), mid, gear, 1.0, k)
	else:
		RaidGlyphs.draw(self, look, BHqLook.glyph_id(look, gs.RK, dev_key, true), mid, minf(sz.x, sz.y) * 0.8, col)


## RS1b pass 9 (judge raid_ig12: "placed devices as icon tokens at cell scale, not a tiny lettered square"): device
## `key` on the cell at `c` as a disc in the device colour (the shelf's amber) with an ink rim and its glyph in ink,
## RaidLook device_token_k of the cell across. False when the device has no glyph (the lettered square stays).
func _device_token(c: Vector2, px: float, key: String) -> bool:
	var gid: String = BHqLook.glyph_id(look, gs.RK, key, true)
	if gid == "" or not RaidGlyphs.has(look, gid):
		return false
	var r: float = px * look.device_token_k * 0.5
	draw_circle(c + look.held_shadow * 0.5, r + 2.0, Color(Palette.SHADOW, 0.6))
	draw_circle(c, r + 2.0, Palette.INK)
	draw_circle(c, r, Palette.CRT_AMBER)
	draw_arc(c, r * 0.86, 0.0, TAU, 32, Color(Palette.INK, 0.35), 1.5, true)
	RaidGlyphs.draw(self, look, gid, c, r * 1.25, Palette.INK)
	return true


func _draw_hover(font: Font, px: float, fs: int) -> void:
	if hover < 0 or hover >= centers.size():
		return
	if held != "" and rv5:
		return
	if held != "":
		var why: Dictionary = model.why(held, hover)
		# RS1b pass 7 (judge raid_ig10: "valid / invalid tint; the ghost must not hide its cell"): the target cell tinted
		if look_on and look.drop_tint_alpha > 0.0:
			draw_colored_polygon(polys[hover], Color(look.drop_ok_ink if why.is_empty() else BRaidLook.BAD, look.drop_tint_alpha))
		if why.is_empty():
			if look_on:
				var act: Dictionary = model.act_of(held, hover)
				var rc: Array[int] = model.reach_cells(act)
				_hatch(rc, look.reach_ink)
				_reach_label(font, rc, int(act.get("rng", 0)), fs)
				if look.cell_hover_line_px > 0.0:  # RS1b pass 12: the target cell over the hatch, solid fill and outline
					var hp: PackedVector2Array = polys[hover]
					draw_colored_polygon(hp, Color(look.target_slot_ink.lightened(look.cell_hover_lift), look.drop_tint_alpha * 2.0))
					var hr: PackedVector2Array = hp.duplicate()
					hr.append(hp[0])
					draw_polyline(hr, Palette.INK, look.cell_hover_line_px + 2.0, true)
					draw_polyline(hr, Palette.WHITE_HOT, look.cell_hover_line_px, true)
				_ghost(px)
			else:
				_reach(model.reach_cells(model.act_of(held, hover)), BRaidLook.PLAN)
			if not (look_on and look.ghost_card_snap and ghost_shown()):  # RS1b pass 11: the card is the highlight
				_brackets(hover, BRaidLook.PLAN, 3.0)
			if model.replaces_support(held, hover):
				_pop_back(hover, px)
		else:
			var c: Vector2 = centers[hover]
			draw_arc(c, px * 0.4, 0.0, TAU, 24, BRaidLook.BAD, 3.0)
			draw_line(c + Vector2(-px, px) * 0.28, c + Vector2(px, -px) * 0.28, BRaidLook.BAD, 3.0)
			var sh: String = String(why.get("short", ""))
			if sh != "":
				_badge(font, c + Vector2(0, -px * 0.75), tr(sh), fs, BRaidLook.BAD)
		return
	# Ranges per piece on hover: a docked piece, or a post (all its docked pieces).
	var pid: String = model.piece_at(hover)
	if pid != "":
		var dr: Dictionary = model.device_reach(pid)  # PTT2: a placed device's reach, its RELAY extra included
		if not dr.is_empty():
			_reach(model.reach_cells(dr), BRaidLook.PLAN)
			if int(dr["relay"]) > 0:
				_badge(font, centers[hover] + Vector2(0, -px * 0.9), tr("RELAY +%d REACH") % int(dr["relay"]), fs, Palette.CELL_ACID)
			return
		_reach(model.reach_cells(model.act_of(pid)), BRaidLook.weapon_color(gs.RK, String(model.piece(pid)["key"])))
		return
	for po in model.posts():
		if int(po["cell"]) == hover:
			for pc in model.pieces():
				if int(pc["owner"]) == int(po["oid"]):
					_reach(model.reach_cells(model.act_of(String(pc["id"]))), BRaidLook.class_color(gs.cr.op_classes, String(po["cls"])))


## RS1b pass 7: the held weapon as a see-through silhouette snapped over the hovered cell (lifted RaidLook
## `ghost_lift_k` cell sizes so the cell stays in view) on a thin tether to its centre.
func _ghost(px: float) -> void:
	if not ghost_shown():
		return
	var c: Vector2 = centers[hover]
	if look.ghost_card_on:
		_ghost_card(c, px)
		return
	var k: float = tag_k() * look.held_grow * look.ghost_scale
	var h: Vector2 = look.gear_size * 0.5 * k
	var at: Vector2 = c - Vector2(0.0, px * look.ghost_lift_k + h.y)
	draw_line(c, at + Vector2(0.0, h.y), Color(look.drop_ok_ink, look.ghost_alpha), 2.0, true)
	RaidCrewLook.draw_gear_tag(self, look, DefaceLook.shared(), at, gear_of(model.piece(held)), look.ghost_alpha, k)


## RS1b pass 8 (judge raid_ig11, B5's drag card): the held weapon as an item card lifted over cell centre `c` on a
## tether: its glyph, its name and its REACH from that cell (ghost_card_*; placing is free, so no price).
func _ghost_card(c: Vector2, px: float) -> void:
	var pc: Dictionary = model.piece(held)
	var line: String = ghost_reach_line()
	var sz: Vector2 = look.ghost_card_size
	if line == "":
		sz.y *= look.ghost_card_one_line_k
	# RS1b pass 9 (judge raid_ig12: "attach the drag card to the cursor"): the card's bottom centre rides the pointer
	# (held_at), `ghost_card_cursor_gap` px over it; the tether runs from the hovered cell to the card
	# RS1b pass 10 (judge raid_ig13, B5: "the full card silhouette over the cell, with the REACH hatch"): a see-through
	# silhouette of the card on the hovered cell (the hatch is drawn under it), the live card riding the pointer
	# RS1b pass 11 (judge raid_ig14: "one highlight per drag"): with ghost_card_snap the card is lifted right over the
	# hovered cell (ghost_snap_lift_px) with its shadow on the cell, solid; no silhouette, tether, ring or brackets
	var at: Vector2
	var a: float = look.ghost_alpha
	if look.ghost_card_snap:
		a = 1.0
		at = c - Vector2(0.0, look.ghost_snap_lift_px + sz.y * 0.5)  # its pointer's tip on the cell centre
		var sh := PackedVector2Array()
		for j in 32:
			var t: float = TAU * float(j) / 32.0
			sh.append(c + Vector2(cos(t) * sz.x * 0.42, sin(t) * sz.y * 0.28))
		draw_colored_polygon(sh, Color(Palette.SHADOW, look.ghost_snap_shadow_alpha))
	else:
		var sil := Rect2(c - sz * 0.5, sz)
		draw_rect(sil, Color(look.drop_ok_ink, look.ghost_silhouette_alpha))
		draw_rect(sil, Color(look.drop_ok_ink, look.ghost_silhouette_alpha * 2.5), false, 2.0)
		var sk: float = tag_k() * look.ghost_card_glyph_k
		RaidCrewLook.draw_gear_tag(self, look, DefaceLook.shared(), c, gear_of(pc), look.ghost_silhouette_alpha * 2.0, sk)
		var cur: Vector2 = held_at()
		if cur == Vector2.INF:
			cur = c - Vector2(0.0, px * look.ghost_lift_k + sz.y * 0.5)
		at = cur - Vector2(0.0, look.ghost_card_cursor_gap + sz.y * 0.5)
	var r := Rect2(at - sz * 0.5, sz)
	if look.ghost_card_snap:
		draw_rect(Rect2(r.position + look.held_shadow, r.size), Color(Palette.SHADOW, 0.6))
		var pw: float = look.ghost_snap_lift_px * 0.9
		var tip := PackedVector2Array([Vector2(c.x - pw, r.end.y - 1.0), Vector2(c.x + pw, r.end.y - 1.0), c])
		draw_colored_polygon(tip, Palette.INK)
		draw_colored_polygon(PackedVector2Array([tip[0] + Vector2(2.5, 0), tip[1] - Vector2(2.5, 0), c - Vector2(0, 3.5)]), look.drop_ok_ink)
	else:
		draw_line(c, Vector2(clampf(c.x, r.position.x, r.end.x), r.end.y), Color(look.drop_ok_ink, a), 2.0, true)
	draw_rect(r.grow(2.0), Color(Palette.INK, a))
	draw_rect(r, Color(Palette.NIGHT_SKY, 0.92 * a))
	draw_rect(r, Color(look.drop_ok_ink, a), false, 2.0)
	var k: float = tag_k() * look.ghost_card_glyph_k
	var gh: Vector2 = look.gear_size * 0.5 * k
	RaidCrewLook.draw_gear_tag(self, look, DefaceLook.shared(), r.position + Vector2(8.0 + gh.x, sz.y * 0.5), gear_of(pc), a, k)
	var f: Font = Palette.display()
	var x0: float = r.position.x + 16.0 + gh.x * 2.0
	var room: float = r.end.x - 8.0 - x0
	var nm: String = ghost_name(pc)
	var npx: int = BRaidShelf.fit_px(nm, f, look.ghost_card_name_px, room)
	var name_y: float = r.position.y + (sz.y * 0.42 if line != "" else sz.y * 0.5 + f.get_ascent(npx) * 0.4)
	draw_string(f, Vector2(x0, name_y), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, Color(Palette.TEXT_HI, a))
	if line == "":
		return
	var lpx: int = BRaidShelf.fit_px(line, Palette.mono(), look.ghost_card_line_px, room)
	draw_string(Palette.mono(), Vector2(x0, r.position.y + sz.y * 0.78), line, HORIZONTAL_ALIGNMENT_LEFT, -1, lpx, Color(look.drop_ok_ink, a))


## The drag card's name: the held weapon's display name, upper case.
func ghost_name(pc: Dictionary) -> String:
	var res: Resource = gs.RK.weapons.get(String(pc.get("key", "")))
	return (TextDb.t(res, "display_name") if res != null else String(pc.get("key", ""))).to_upper()


## The drag card's second line: the held weapon's REACH from the hovered cell ("" when it has none).
func ghost_reach_line() -> String:
	var rng: int = int(model.act_of(held, hover).get("rng", 0))
	return "%s %d" % [tr("REACH"), rng] if rng > 0 else ""


## RS1b pass 7: whether the board draws the held weapon's ghost now (a weapon held over a cell it may take, the look
## on); the view then hides its pointer sticker.
func ghost_shown() -> bool:
	if not look_on or not look.ghost_on or held == "" or model == null or not model.planning():
		return false
	if hover < 0 or hover >= centers.size():
		return false
	return String(model.piece(held).get("kind", "")) == BRaidPlaceModel.WEAPON and model.why(held, hover).is_empty()


func _on_mouse_exited() -> void:
	_mouse = Vector2.INF
	set_hover(-1)


## Critic r1 (raid 1, r8_place): the reach of a legal snap at plate scale, each cell filled and hatched in `col`
## with an edge.
func _hatch(cells: Array[int], col: Color) -> void:
	for c in cells:
		var p: PackedVector2Array = polys[c]
		draw_colored_polygon(p, Color(col, look.reach_fill_alpha))
		var n: int = maxi(1, int(p[0].distance_to(p[1]) / look.reach_hatch_step))
		for i in range(1, n):
			var t: float = float(i) / float(n)
			draw_line(p[0].lerp(p[1], t), p[3].lerp(p[2], t), Color(col, look.reach_hatch_alpha), 1.5, true)
		var ring: PackedVector2Array = p.duplicate()
		ring.append(p[0])
		draw_polyline(ring, col, 1.5)


## The gear-tag entry ({glyph, abbr, st}) of piece `pc` (RaidCrewLook.draw_gear_tag).
func gear_of(pc: Dictionary) -> Dictionary:
	var key: String = String(pc.get("key", ""))
	return {"glyph": RaidLookMarks.weapon_glyph(look, gs.RK, key), "abbr": RaidLookMarks.weapon_abbr(gs.RK, key), "st": maxi(1, int(pc.get("st", 1)))}


## The board's gear-tag scale: the roster's tag times `piece_tag_k`, never under `piece_tag_min_h` px tall.
func tag_k() -> float:
	return maxf(look.piece_tag_k, look.piece_tag_min_h / maxf(1.0, look.gear_size.y))


## Where the held sticker sits (INF = nowhere): by the mouse, else by the hovered cell.
func held_at() -> Vector2:
	if held == "" or model == null or not model.planning() or not frame.is_empty():
		return Vector2.INF
	if String(model.piece(held).get("kind", "")) != BRaidPlaceModel.WEAPON:
		return Vector2.INF
	if _mouse != Vector2.INF:
		return _mouse + look.held_lift
	if hover >= 0 and hover < centers.size():
		return centers[hover] + look.held_lift
	return Vector2.INF


## The held piece's free slots and all its slots (the n/N counter).
func slot_count() -> Vector2i:
	if held == "" or model == null:
		return Vector2i.ZERO
	var all: Array[int] = model.slots(held)
	var free: int = 0
	for c in all:
		if model.piece_at(c) == "" or model.piece_at(c) == held:
			free += 1
	return Vector2i(free, all.size())


## Critic r1 (raid 1, r8_place): the held weapon as its sticker by the cursor (drop shadow, tilt) with the n/N slot
## counter chip under it.
func _draw_held() -> void:
	var at: Vector2 = held_at()
	if at == Vector2.INF or not look_on or rv5:
		return
	var g: Dictionary = gear_of(model.piece(held))
	var k: float = tag_k() * look.held_grow
	var h: Vector2 = look.gear_size * 0.5 * k
	if look.board_held_sticker:  # SC4c's view draws the held sticker (HeldSticker); the board keeps the n/N counter
		draw_set_transform(at + look.held_shadow, deg_to_rad(look.held_piece_tilt_deg), Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]), Palette.SHADOW)
		draw_set_transform(at, deg_to_rad(look.held_piece_tilt_deg), Vector2.ONE)
		RaidCrewLook.draw_gear_tag(self, look, DefaceLook.shared(), Vector2.ZERO, g, 1.0, k)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var n: Vector2i = slot_count()
	var f: Font = Palette.display()
	# RS1b pass 10 (judge raid_ig13: "7/8 is unclear"): the counter names what it counts, the held piece's free cells
	var t: String = tr("FREE CELLS %d/%d") % [n.x, n.y]
	var tw: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.counter_px).x
	var pad: float = look.counter_pad
	var box := Rect2(at + Vector2(-tw * 0.5 - pad, h.y + pad), Vector2(tw + pad * 2.0, f.get_height(look.counter_px)))
	# RS1b pass 9 (judge raid_ig12: "anchor the 7/8 counter to the hovered cell"): over a cell the counter sits on it
	if hover >= 0 and hover < centers.size():
		box.position = centers[hover] + Vector2(-box.size.x * 0.5, _cell_px() * look.counter_cell_drop - box.size.y * 0.5)
	draw_rect(box.grow(1.5), Palette.INK)
	draw_rect(box, BRaidLook.GRID)
	draw_string(f, Vector2(box.position.x + pad, box.position.y + f.get_ascent(look.counter_px)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.counter_px, Palette.INK)


## Critic r1 (raid 1): the wax snap ring round the hovered legal slot while a weapon is held (the kit's pencil).
func _lay_pencil() -> void:
	if not look_on or not is_inside_tree():
		return
	if _pencil == null:
		_pencil = PencilSet.under(self)
	_pencil.begin()
	if held != "" and not rv5 and hover >= 0 and hover < centers.size() and frame.is_empty() and model != null and model.planning() \
			and model.why(held, hover).is_empty() and not (look.ghost_card_snap and ghost_shown()):
		var b: Rect2 = PencilShapes.bounds(polys[hover])
		_pencil.circle("snap", centers[hover], b.size * 0.5 * look.snap_ring_share, GreasePencilMark.Ink.PLAN)
	_pencil.end()


## The cells a piece reaches, hatched in `col` (also the art seam's `reach` layer).
func _reach(cells: Array[int], col: Color) -> void:
	for c in cells:
		draw_colored_polygon(polys[c], Color(col, 0.16))
		var p: PackedVector2Array = polys[c]
		draw_line(p[0].lerp(p[1], 0.5), p[3].lerp(p[2], 0.5), Color(col, 0.35), 1.0)


func _draw_frame(font: Font, px: float, fs: int) -> void:
	var t: int = int(frame.get("t", 0))
	_draw_walls(font, px, fs)
	for u in RaidLookMarks.pack_leads(frame.get("units", [])):
		var c: int = int(u.get("cell", -1))
		if c < 0 or c >= centers.size():
			continue
		var col: Color = BRaidLook.unit_color(gs.RK, String(u["k"]))
		var off := Vector2(float(int(u["id"]) % 3 - 1), float(int(u["id"]) / 3 % 3 - 1)) * px * 0.18
		draw_circle(centers[c] + off, px * 0.2, col)
		_text(font, centers[c] + off, String(u["k"]), fs, Palette.INK)
	for p in frame.get("pops", []):
		if p.get("from") == null:
			continue
		draw_line(centers[int(p["from"])], centers[int(p["cell"])], Color(Palette.WHITE_HOT, 0.8), 2.0, true)
		_text(font, centers[int(p["cell"])] + Vector2(px * 0.3, -px * 0.3), "-%d" % int(p["d"]), fs, Palette.WHITE_HOT)
	for k in ev.get("kills", []):
		if not RaidLookMarks.on_tick(k, t):  # PTT2: a tick-0 (QUICK DRAW) kill lands in the tick-1 frame
			continue
		var kc: Vector2 = centers[int(k["cell"])]
		draw_line(kc + Vector2(-px, -px) * 0.3, kc + Vector2(px, px) * 0.3, BRaidLook.BAD, 3.0)
		draw_line(kc + Vector2(-px, px) * 0.3, kc + Vector2(px, -px) * 0.3, BRaidLook.BAD, 3.0)
		_badge(font, kc + Vector2(0, px * 0.7), String(k.get("by", k.get("how", ""))), fs, BRaidLook.BAD)
	for cl in frame.get("calls", []):
		if cl.get("cell") == null:
			continue
		_badge(font, centers[int(cl["cell"])] + Vector2(0, -px * 0.9), "%s x%d" % [String(cl["nm"]), int(cl.get("n", 1))], fs, Palette.CELL_ACID)
	for f in frame.get("fired", []):  # PTT2 / RV1: the CHAIN RUNNER (a kill bought one more shot) and OVERRIDE (a jammed unit took extra) procs on their post
		if RaidLookMarks.NOTICE_PROCS.has(String(f.get("id", ""))) and f.get("cell") != null and int(f["cell"]) < centers.size():
			_badge(font, centers[int(f["cell"])] + Vector2(0, -px * 1.4), String(f["id"]), fs, Palette.CELL_ACID)
	_draw_snipes(font, px, fs, t)


## The frame's barricades (`frame.walls`: cell, hp now; the round record's `walls` give hp0): a bar across the road
## cell, its fill the hp left, "hp/hp0" on it; a broken wall (hp 0) is a struck grey bar.
func _draw_walls(font: Font, px: float, fs: int) -> void:
	var hp0: Dictionary = {}
	for w in ev.get("walls", []):
		hp0[int(w["cell"])] = int(w.get("hp0", 0))
	var floors: Dictionary = {}  # PTT2 (wheel2 FORTIFIER): the walls that stop at a floor this round
	if rs != null and gs != null and gs.c.w2 != 0:
		var wc: Array = []
		for w in frame.get("walls", []):
			wc.append(int(w["cell"]))
		floors = BRaidTalentPanels.fort_floors(rs, gs.RK, wc)
	for w in frame.get("walls", []):
		var c: int = int(w["cell"])
		if c < 0 or c >= polys.size():
			continue
		var hp: int = int(w["hp"])
		var full: int = maxi(hp, int(hp0.get(c, hp)))
		var p: PackedVector2Array = polys[c]
		var a: Vector2 = p[0].lerp(p[3], 0.5)
		var b: Vector2 = p[1].lerp(p[2], 0.5)
		var col: Color = BRaidLook.WALL if hp > 0 else Color(BRaidLook.GRID, 0.5)
		draw_line(a, b, Color(Palette.NIGHT_SKY, 0.9), maxf(6.0, px * 0.34))
		if hp > 0 and full > 0:
			draw_line(a, a.lerp(b, float(hp) / float(full)), col, maxf(4.0, px * 0.26))
		else:
			draw_line(a + Vector2(0, -px * 0.15), b + Vector2(0, px * 0.15), BRaidLook.BAD, 2.0)
		var wt: String = "%d/%d" % [hp, full]
		if hp > 0 and floors.has(c):
			wt += "  %s %d" % [tr("FLOOR"), int(floors[c])]
		_badge(font, (a + b) * 0.5 + Vector2(0, px * 0.42), wt, fs, col)


## The round's snipes on tick `t` (`ev.snipes`: the shooter "Name #id", what it hit "CS+CS" or "DECOY@B4", the
## suppression dealt "n/n"): a dashed red line from the shooter to each post (or decoy) hit, "-n" at the target.
func _draw_snipes(font: Font, px: float, fs: int, t: int) -> void:
	var at_unit: Dictionary = {}
	for u in frame.get("units", []):
		at_unit[int(u["id"])] = int(u.get("cell", -1))
	var post_cell: Dictionary = {}
	for po in model.posts():
		post_cell[String(po["cs"])] = int(po["cell"])
	for sn in ev.get("snipes", []):
		if int(sn.get("t", -1)) != t:
			continue
		var from: int = int(at_unit.get(String(sn["u"]).get_slice("#", 1).to_int(), -1))
		var hits: PackedStringArray = String(sn["at"]).split("+")
		var sups: PackedStringArray = String(sn.get("sup", "")).split("/")
		for i in hits.size():
			var to: int = -1
			if hits[i].begins_with("DECOY@"):
				to = RaidLayout.cell_ref(hits[i].trim_prefix("DECOY@"), rs.grid.w)
			else:
				to = int(post_cell.get(hits[i], -1))
			if to < 0 or to >= centers.size():
				continue
			if from >= 0 and from < centers.size():
				draw_dashed_line(centers[from], centers[to], BRaidLook.BAD, 2.0, 5.0)
			draw_arc(centers[to], px * 0.46, 0.0, TAU, 20, BRaidLook.BAD, 2.0)
			var lbl: String = "-%s" % sups[i] if i < sups.size() and sups[i] != "" else "x"
			_badge(font, centers[to] + Vector2(px * 0.5, px * 0.5), lbl, fs, BRaidLook.BAD)


## SY33 (C6b): a pending Strike Marker charge (RaidState d["orb"], kept across a round end) drawn on its marked cell in the planning
## step: the dashed amber ring round the cell and the cells the strike will also hit, and "STRIKE n" (n = ticks left). Never red (reserved).
func _draw_strikes(font: Font, px: float, fs: int) -> void:
	for c in (rs.d.get("orb", []) as Array):
		var cell: int = int(c["cell"])
		if cell < 0 or cell >= polys.size():
			continue
		_dash_square(cell, int(c["rad"]), Palette.CRT_AMBER)
		_brackets(cell, Palette.CRT_AMBER, 2.0)
		_badge(font, centers[cell] + Vector2(0, -px * (0.62 + float(c["rad"]))), tr("STRIKE %d") % int(c["left"]), fs, Palette.CRT_AMBER)


func _brackets(c: int, col: Color, w: float) -> void:
	var p: PackedVector2Array = polys[c]
	for i in 4:
		var a: Vector2 = p[i]
		draw_line(a, a.lerp(p[(i + 1) % 4], 0.3), col, w)
		draw_line(a, a.lerp(p[(i + 3) % 4], 0.3), col, w)


func _dash_square(center: int, r: int, col: Color) -> void:
	var g: RaidGrid = rs.grid
	var cl: RaidGrid.Cell = g.cells[center]
	var x0: int = clampi(cl.x - r, 0, g.w - 1)
	var x1: int = clampi(cl.x + r, 0, g.w - 1)
	var y0: int = clampi(cl.y - r, 0, g.h - 1)
	var y1: int = clampi(cl.y + r, 0, g.h - 1)
	var corners: Array[Vector2] = [polys[y0 * g.w + x0][0], polys[y0 * g.w + x1][1], polys[y1 * g.w + x1][2], polys[y1 * g.w + x0][3]]
	for i in 4:
		_dash_line(corners[i], corners[(i + 1) % 4], col)


func _dash_line(a: Vector2, b: Vector2, col: Color) -> void:
	draw_dashed_line(a, b, col, 2.0, 6.0)


func _text(font: Font, at: Vector2, t: String, fs: int, col: Color) -> void:
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, at + Vector2(-w * 0.5, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _badge(font: Font, at: Vector2, t: String, fs: int, col: Color) -> void:
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(at - Vector2(w * 0.5 + 4, fs * 0.7), Vector2(w + 8, fs * 1.4))
	draw_rect(r, Color(Palette.NIGHT_SKY, 0.85))
	draw_rect(r, col, false, 1.5)
	_text(font, at, t, fs, col)
