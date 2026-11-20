class_name RaidHoloDraw
extends RefCounted
## A-203 holoboard: the planning layer the board draws on the holoboard (RaidLook noir_mode "holo"), from the
## board's own data (cells, model, raid state) and the view's projections (`BRaidBoard.holo_*`): the legal cells in a
## strong self-lit fill, the core as a lit holo hex prism with its CORE pips, the lane mouths' A xN badges, the crew
## posts (a shield marker, not a dot) with labels kept clear of the pieces, their tethers, and the FREE CELLS chip.
## Numbers from RaidNoirStageLook (Holoboard). View only: draws, never changes state.


## The legal cells: every piece's slots (and the held piece's), the full set; while a piece is held its own legal
## cells lit and the others dim.
static func legal_cells(b: BRaidBoard) -> Dictionary:
	var out: Dictionary = {}
	for pc in b.model.pieces():
		for c in b.model.slots(String(pc["id"])):
			out[int(c)] = true
	if b.held != "":
		for c in b.model.slots(b.held):
			out[int(c)] = true
	return out


## FREE CELLS n/N: the legal cells less the cells a piece or a post takes.
static func free_cells(b: BRaidBoard) -> Vector2i:
	var legal: Dictionary = legal_cells(b)
	var taken: Dictionary = {}
	for pc in b.model.pieces():
		if int(pc["at"]) >= 0:
			taken[int(pc["at"])] = true
	for po in b.model.posts():
		if int(po["cell"]) >= 0:
			taken[int(po["cell"])] = true
	var n: int = 0
	for c in legal:
		if not taken.has(c):
			n += 1
	return Vector2i(n, legal.size())


static func _k(c: Color, k: float) -> Color:
	return Color(c, c.a * k)


static func cells(b: BRaidBoard) -> void:
	var nl: RaidNoirStageLook = b.noir_look
	var k: float = b.holo_k
	if k <= 0.0:
		return
	var lit: Dictionary = {}
	if b.held != "":
		for c in b.model.slots(b.held):
			lit[int(c)] = true
	var held_at: int = int(b.model.piece(b.held).get("at", -1)) if b.held != "" else -1
	var ids: Array = legal_cells(b).keys()
	IdSort.sort_ids(ids)
	if b.rv5:
		_cells_v5(b, ids, lit, held_at, k)
		return
	for c in ids:
		var ci: int = int(c)
		if ci < 0 or ci >= b.polys.size():
			continue
		var a: float = k * (1.0 if b.held == "" or lit.has(ci) else nl.tac_cell_unlit_alpha)
		var state: String = b.cell_state(ci)
		var used: bool = state == BRaidBoard.CELL_TAKEN or ci == held_at
		var poly := PackedVector2Array()
		for q in b.polys[ci]:
			poly.append(b.centers[ci] + (q - b.centers[ci]) * 0.86)
		var ring: PackedVector2Array = poly.duplicate()
		ring.append(poly[0])
		var fill: Color = nl.tac_cell_used if used else nl.tac_cell_fill
		var rim: Color = nl.tac_cell_used if used else nl.tac_cell_line
		var hot: bool = state == BRaidBoard.CELL_HOVER and (lit.has(ci) or b.held == "")
		b.draw_colored_polygon(poly, Color(Palette.NOIR_SKY, 0.55 * a))
		b.draw_colored_polygon(poly, Color(fill, (nl.tac_cell_used_alpha if used else nl.tac_cell_fill_alpha) * a))
		b.draw_colored_polygon(poly, Color(Palette.WHITE_HOT, (0.5 if hot else 0.0) * a))
		b.draw_polyline(ring, Color(rim, 0.3 * a), nl.tac_cell_rim_px + 7.0, true)
		var rh: Color = rim.lightened(0.35)
		b.draw_polyline(ring, Color(rh, a), nl.tac_cell_rim_px * (1.8 if hot else 1.0), true)
		for q2 in poly:
			b.draw_circle(q2, nl.tac_cell_pip_px, Color(Palette.WHITE_HOT, a))
		# self-lit: the cell's own light, a soft inner glow
		var inner := PackedVector2Array()
		for q3 in poly:
			inner.append(b.centers[ci] + (q3 - b.centers[ci]) * 0.55)
		b.draw_colored_polygon(inner, Color(rh, nl.tac_cell_self_lit * 0.35 * a))
		# pass 8: the held piece's own legal cells ringed in the IN HAND yellow
		if b.held != "" and lit.has(ci) and not used:
			b.draw_polyline(ring, Color(Palette.NOTE_YELLOW, 0.9 * k), nl.tac_cell_rim_px * 1.6, true)


## RV5 (A-211) board cells. Free: warm white; with an item held its legal cells the held ink (RaidHoloLook.held_fill: the
## Cell acid in pencil, the v5 gold in glow) and the other cells warm white x cell_other_k; an occupied cell is not drawn.
## A-218 (the user: "no bright glow squares, something more like XCOM"): the legal cells as one grid laid on the
## ground. Each edge is drawn once (cells next to each other share it) as a thin line in the cell colour, brighter
## ticks run in from every corner (`cell_tick_k` of the edge) and a node sits on every corner, so the crossings read
## brightest; the fill is very faint (B5: in the holo wire's tint, RaidHoloLook.cell_fill). A held item lifts its legal
## cells' edges (`cell_held_edge_k`), never the fill.
## Sizes are px at 1080p or shares of an edge, so the grid holds at any cell size (lots per cell). No bloom: plain 2D.
static func _cells_v5(b: BRaidBoard, ids: Array, lit: Dictionary, held_at: int, k: float) -> void:
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var s: float = maxf(b.size.y, 1.0) / 1080.0
	var cells: Array[Dictionary] = []
	for c in ids:
		var ci: int = int(c)
		if ci < 0 or ci >= b.polys.size():
			continue
		if b.cell_state(ci) == BRaidBoard.CELL_TAKEN or ci == held_at:
			continue
		var poly := PackedVector2Array()
		for q in b.polys[ci]:
			poly.append(b.centers[ci] + (q - b.centers[ci]) * hl.cell_inset)
		# rank on a shared edge: the held item's legal cells over the free ones over the dimmed others
		cells.append({"poly": poly, "ink": hl.cell_ink(b.held != "", lit.has(ci)), "rank": 0 if b.held == "" else (2 if lit.has(ci) else 1)})
	for cl in cells:
		var ink: Color = cl["ink"]
		var fc: Color = hl.cell_fill(ink)  # B5: the wire's light, not a warm film (that read as a slab on the dark street)
		b.draw_colored_polygon(cl["poly"], Color(fc, fc.a * k))
	var g: Dictionary = grid_of(cells)
	for e: Dictionary in g["edges"]:
		var a: Vector2 = e["a"]
		var bb: Vector2 = e["b"]
		var ink2: Color = e["ink"]
		var lift: float = hl.cell_held_edge_k if int(e["rank"]) == 2 else 1.0
		b.draw_line(a, bb, Color(ink2, minf(1.0, hl.cell_edge_a * ink2.a * lift) * k), hl.cell_edge_px * s, true)
		var tick: Color = Color(ink2, minf(1.0, hl.cell_tick_a * ink2.a * lift) * k)
		b.draw_line(a, a.lerp(bb, hl.cell_tick_k), tick, hl.cell_tick_px * s, true)
		b.draw_line(bb, bb.lerp(a, hl.cell_tick_k), tick, hl.cell_tick_px * s, true)
	for n: Dictionary in g["nodes"]:
		var ink3: Color = n["ink"]
		var lift2: float = hl.cell_held_edge_k if int(n["rank"]) == 2 else 1.0
		b.draw_circle(n["at"], hl.cell_node_px * s, Color(ink3, minf(1.0, hl.cell_node_a * ink3.a * lift2) * k))


## The cells' grid (A-218): `cells` [{poly, ink, rank}] -> {"edges": [{a, b, ink, rank}], "nodes": [{at, ink, rank}]},
## each edge and corner once (cells next to each other share them; corners meet within half a pixel), taking the ink
## of its highest-ranked cell (the first on a tie). Ordered by corner position (rule 7: never by dictionary order).
static func grid_of(cells: Array[Dictionary]) -> Dictionary:
	var edges: Dictionary = {}
	var nodes: Dictionary = {}
	for cl in cells:
		var poly: PackedVector2Array = cl["poly"]
		var rank: int = int(cl["rank"])
		for i in poly.size():
			var pa: Vector2 = poly[i]
			var pb: Vector2 = poly[(i + 1) % poly.size()]
			var ka: Vector2i = _corner_key(pa)
			var kb: Vector2i = _corner_key(pb)
			var lo: Vector2i = ka if (ka.x < kb.x or (ka.x == kb.x and ka.y <= kb.y)) else kb
			var hi: Vector2i = kb if lo == ka else ka
			var ek := Vector4i(lo.x, lo.y, hi.x, hi.y)
			if not edges.has(ek) or rank > int(edges[ek]["rank"]):
				edges[ek] = {"a": pa, "b": pb, "ink": cl["ink"], "rank": rank}
			if not nodes.has(ka) or rank > int(nodes[ka]["rank"]):
				nodes[ka] = {"at": pa, "ink": cl["ink"], "rank": rank}
	var ek_sorted: Array = edges.keys()
	IdSort.sort_ids(ek_sorted)
	var nk_sorted: Array = nodes.keys()
	IdSort.sort_ids(nk_sorted)
	var out_e: Array[Dictionary] = []
	for ek2 in ek_sorted:
		out_e.append(edges[ek2])
	var out_n: Array[Dictionary] = []
	for nk2 in nk_sorted:
		out_n.append(nodes[nk2])
	return {"edges": out_e, "nodes": out_n}


## A corner's key: its position snapped to the half pixel (neighbouring cells' shared corners meet in one key).
static func _corner_key(q: Vector2) -> Vector2i:
	return Vector2i(roundi(q.x * 2.0), roundi(q.y * 2.0))


static func tactics(b: BRaidBoard, font: Font) -> void:
	var nl: RaidNoirStageLook = b.noir_look
	var k: float = b.holo_k
	if k <= 0.0:
		return
	var bf: Font = Palette.display()
	var mono: Font = load(Palette.FONT_MONO) as Font
	if mono == null:
		mono = font
	# the core: a lit holo hex prism on the zone, its CORE pips over it
	var ch: Dictionary = b.holo_core
	var avoid: Array[Rect2] = []
	if not ch.is_empty():
		var base: PackedVector2Array = ch["base"]
		var top: PackedVector2Array = ch["top"]
		var inner: PackedVector2Array = ch["inner"]
		var cc: Color = nl.tac_core
		# RV5 pencil: the core is a wax hexagon (RaidHoloPencil), not the lit prism
		if not b.rv5_pencil:
			b.draw_colored_polygon(base, _k(Color(cc, 0.22), k))
			var bl: PackedVector2Array = base.duplicate()
			bl.append(base[0])
			b.draw_polyline(bl, _k(Color(cc, 0.3), k), 10.0, true)
			b.draw_polyline(bl, _k(cc, k), 2.0, true)
			for i in base.size():
				b.draw_line(base[i], top[i], _k(Color(cc.lightened(0.3), 0.85), k), 1.6, true)
			b.draw_colored_polygon(top, _k(Color(cc, 0.42), k))
			var tl: PackedVector2Array = top.duplicate()
			tl.append(top[0])
			b.draw_polyline(tl, _k(Color(cc, 0.35), k), 8.0, true)
			b.draw_polyline(tl, _k(cc.lightened(0.45), k), 2.6, true)
			var il: PackedVector2Array = inner.duplicate()
			il.append(inner[0])
			b.draw_polyline(il, _k(Color(Palette.WHITE_HOT, 0.8), k), 1.4, true)
		var bb := Rect2(base[0], Vector2.ZERO)
		for q in base + top:
			bb = bb.expand(q)
		avoid.append(bb.grow(4.0))
		# RV5: no pips bar on the v5 board (the HUD's CORE n/N is the one count)
		if not b.rv5:
			# the pips: core_max cells over the prism, lit = the core left
			var cmax: int = b.rs.lv.core
			var cnow: int = int(b.rs.d["core"])
			var pw := Vector2(12.0, 8.0)
			var gap: float = 3.0
			var row: float = cmax * pw.x + (cmax - 1) * gap
			# A-206: the CORE label leads the pips on their plate (the old view's CORE chip, kept on the overhead plan)
			var ct: String = b.tr("CORE")
			var cfs: int = nl.post_label_px
			var cw: float = bf.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x + 8.0
			var ph: float = maxf(pw.y, cfs * 1.1)
			var p0: Vector2 = Vector2(bb.get_center().x - (row + cw) * 0.5 + cw, bb.position.y - 16.0 - (ph - pw.y))
			var plate := Rect2(p0 - Vector2(8.0 + cw, 6.0 + (ph - pw.y) * 0.5), Vector2(row + cw + 16.0, ph + 12.0))
			# pass 11: the core and its pips are laid first: the plate steps up clear of the crew posts' shields
			var shields: Array[Rect2] = []
			for po0 in b.model.posts():
				var pc1: int = int(po0["cell"])
				if pc1 >= 0 and pc1 < b.centers.size():
					var sr: float = nl.post_r * 1.5
					shields.append(Rect2(b.centers[pc1] - Vector2(sr, sr), Vector2(sr * 2.0, sr * 2.5)).grow(3.0))
			for it in 8:
				var hit: bool = false
				for sh0 in shields:
					if sh0.intersects(plate):
						hit = true
						break
				if not hit:
					break
				plate.position.y -= 10.0
				p0.y -= 10.0
			# B5: the plate is the HUD's kit chip (the CORE chip's glass, edged in the core ink), not a plain box
			b.draw_style_box(GlassPanel.new(_k(BRaidMoments.GLASS, k), _k(cc, k), false, false), plate)
			b.draw_string(bf, Vector2(plate.position.x + 7.0, plate.get_center().y + cfs * 0.36), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, _k(cc.lightened(0.45), k))
			for i in cmax:
				var r := Rect2(p0 + Vector2(i * (pw.x + gap), 0.0), pw)
				if i < cnow:
					b.draw_rect(r, _k(Palette.hp_color(float(cnow) / float(maxi(1, cmax))), k))
				else:
					b.draw_rect(r, _k(cc, k), false, 1.0)
			avoid.append(plate)
	# pieces take their cells: labels keep clear of them
	for pc in b.model.pieces():
		var at: int = int(pc["at"])
		if at >= 0 and at < b.polys.size():
			var pr := Rect2(b.polys[at][0], Vector2.ZERO)
			for q in b.polys[at]:
				pr = pr.expand(q)
			avoid.append(pr)
	# the lane mouths: A xN on a plate where the lane meets the zone
	for lb: Dictionary in b.holo_badges:
		var at2: Vector2 = lb["at"]
		var txt: String = String(lb["letter"]) + ("  x%d" % int(lb["n"]) if int(lb.get("n", 0)) > 0 else "")
		# B5: a red vinyl word sticker (the foe's lane is harm), sized as laid; RV5 lays its own in RaidHoloPencil
		var step: int = RaidFeedLayer.step_for(float(nl.lane_badge_px))
		var bz: Vector2 = RaidWordStickers.body_size(txt, step)
		var r2 := Rect2(at2 - bz * 0.5, bz)
		avoid.append(r2.grow(3.0))
		if b.rv5:
			continue  # RV5 round 2: the chip is a vinyl sticker in both styles (RaidHoloPencil)
		if k > 0.5 and b.words != null:
			b.words.want("lane_%s" % String(lb["letter"]), txt, at2, VinylSticker.Fill.RED, VinylSticker.Stock.GLOSS, step)
	# the crew posts: a shield marker (a diamond inside, A-213), the label on the first side clear of the pieces, the core and badges
	var post_at: Dictionary = {}
	# pass 7: a post label ranks below the core pips and the lit cells: it keeps clear of the cells too, and with no
	# clear side it is dropped (the shield marker stays)
	var cell_av: Array[Rect2] = []
	# RV5: on the v5 board the flat cells are under the labels (the lot-sized cells would leave a post no side)
	for lc in ([] if b.rv5 else legal_cells(b).keys()):
		if int(lc) >= 0 and int(lc) < b.polys.size():
			var cr := Rect2(b.polys[int(lc)][0], Vector2.ZERO)
			for q in b.polys[int(lc)]:
				cr = cr.expand(q)
			cell_av.append(cr.grow(-2.0))
	for po in b.model.posts():
		var pc0: int = int(po["cell"])
		if pc0 < 0 or pc0 >= b.centers.size():
			continue
		post_at[int(po["oid"])] = pc0
		if b.rv5:
			continue  # RV5 round 2: the post is a sticker on its cell in both styles (RaidHoloPencil)
		var c: Vector2 = b.centers[pc0]
		var r: float = nl.post_r * 1.5
		var sh := PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r * 0.25), c + Vector2(0.0, r * 1.25), c + Vector2(-r, r * 0.25)])
		var shl: PackedVector2Array = sh.duplicate()
		shl.append(sh[0])
		b.draw_colored_polygon(sh, _k(Color(nl.tac_plate, 0.92), k))
		b.draw_polyline(shl, _k(Color(nl.post_ink, 0.35), k), 8.0, true)
		b.draw_polyline(shl, _k(nl.post_ink, k), 2.4, true)
		# A-213 (no people in the art): the shield holds a plain diamond, not a head-and-shoulders figure
		var dm: Vector2 = c + Vector2(0.0, -r * 0.1)
		b.draw_colored_polygon(PackedVector2Array([dm + Vector2(0.0, -r * 0.5), dm + Vector2(r * 0.42, 0.0), dm + Vector2(0.0, r * 0.5), dm + Vector2(-r * 0.42, 0.0)]), _k(nl.post_ink, k))
		var cs: String = String(po.get("cs", "")).to_upper()
		var t: String = "%s %s" % [cs, b.tr("POST")]
		# B5: the post's name is a kraft word sticker (the planning board's crew post), sized as laid
		var pstep: int = RaidFeedLayer.step_for(float(nl.post_label_px))
		var pz: Vector2 = RaidWordStickers.body_size(t, pstep)
		var lw: float = pz.x
		var lh: float = pz.y
		var picks: Array[Vector2] = [Vector2(r + 6.0, -r - lh), Vector2(-r - 6.0 - lw, -r - lh), Vector2(r + 6.0, r), Vector2(-r - 6.0 - lw, r),
			Vector2(-lw * 0.5, -r * 2.0 - lh - 6.0), Vector2(-lw * 0.5, r * 1.6 + 6.0)]
		var lr := Rect2()
		for p in picks:
			var cand := Rect2(c + p, Vector2(lw, lh))
			var hit: bool = false
			for a in avoid + cell_av:
				if a.intersects(cand):
					hit = true
					break
			if not hit:
				lr = cand
				break
		if not lr.has_area() and b.rv5:
			lr = Rect2(c + picks[0], Vector2(lw, lh))  # RV5: the post's name is its one mark on the map: always shown
		if not lr.has_area():
			continue
		if k > 0.5 and b.words != null:
			b.words.want("post_%d" % int(po.get("oid", 0)), t, lr.get_center(), VinylSticker.Fill.WHITE, VinylSticker.Stock.KRAFT, pstep)
		avoid.append(lr)
	for pc in b.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON and int(pc["at"]) >= 0 and post_at.has(int(pc["owner"])):
			b.draw_dashed_line(b.centers[post_at[int(pc["owner"])]], b.centers[int(pc["at"])], _k(nl.tac_tether, k), 2.0, 7.0)
	# FREE CELLS n/N, under the view's CORE chip (planning); A-206: stepped down (then right) until clear of the lane
	# badges, the core plate, the pieces and the post labels, and reserved like them
	# B5 (sweep 5: CORE / FREE CELLS read as plain boxes): FREE CELLS is the CORE chip's kit chip (BRaidMoments
	# _stat_chip: the HUD glass edged in the held acid, the word in TEXT_MID at BODY, the count in the acid at TITLE)
	var fr := Rect2()
	var fw0: String = ""
	var fv: String = ""
	var fpw: int = UiTheme.font_px(UiTheme.BODY)
	var fpv: int = UiTheme.font_px(UiTheme.TITLE)
	if b.holo_free_at != Vector2.INF and b.model.planning() and b.frame.is_empty():
		var fc: Vector2i = free_cells(b)
		fw0 = b.tr("FREE CELLS")
		fv = "%d/%d" % [fc.x, fc.y]
		var fw: float = (bf.get_string_size(fw0, HORIZONTAL_ALIGNMENT_LEFT, -1, fpw).x + UiTheme.SP_S
			+ bf.get_string_size(fv, HORIZONTAL_ALIGNMENT_LEFT, -1, fpv).x + BRaidMoments.CHIP_PAD.x * 2.0)
		var fsz := Vector2(fw, fpv * 1.2 + BRaidMoments.CHIP_PAD.y * 2.0)
		fr = Rect2(b.holo_free_at, fsz)
		var placed: bool = false
		for col in 3:
			for rw in 8:
				var cand := Rect2(b.holo_free_at + Vector2(col * (fsz.x + 12.0), rw * (fsz.y + 8.0)), fsz)
				var hit: bool = false
				for a in avoid:
					if a.intersects(cand.grow(4.0)):
						hit = true
						break
				if not hit:
					fr = cand
					placed = true
					break
			if placed:
				break
		avoid.append(fr.grow(2.0))
	# A-203 pass 5: the zone's own marks, which every later label (tags, overlay) keeps clear of
	b.holo_blocked = avoid.duplicate()
	b.holo_free_rect = fr
	if fr.has_area():
		b.draw_style_box(GlassPanel.new(BRaidMoments.GLASS, BRaidMoments.HELD, false, false), fr)
		var base_y: float = fr.get_center().y + fpv * 0.36
		var wx: float = fr.position.x + BRaidMoments.CHIP_PAD.x
		b.draw_string(bf, Vector2(wx, base_y), fw0, HORIZONTAL_ALIGNMENT_LEFT, -1, fpw, Palette.TEXT_MID)
		wx += bf.get_string_size(fw0, HORIZONTAL_ALIGNMENT_LEFT, -1, fpw).x + UiTheme.SP_S
		b.draw_string(bf, Vector2(wx, base_y), fv, HORIZONTAL_ALIGNMENT_LEFT, -1, fpv, BRaidMoments.HELD)
