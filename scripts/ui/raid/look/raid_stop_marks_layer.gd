class_name RaidStopMarksLayer
extends Control
## Art lane B, batch 4 (B-107 raid plates a-f, A-159 item a): the raid route's stops drawn over the raid city in
## screen space (CityMapMarks' B-106 approach: the rings are world circles floating over the roofs, projected, so no
## building hides them). Per stop: its ring by state (TARGET corp-red crosshair, THEN white dashed, END our pink with
## the heart badge, FELL / taken a struck crosshair, HELD lime with a tick, called off grey), a lost site's corp glow
## and its label chip (TARGET / THEN / END . HQ, or the stamped FELL / HELD); the dotted route stop to stop with its
## arrowheads, greyed past a hold. A stop off the board pins its label to the board's edge with a pointer. The stamped
## labels land with the look's motion entry; MotionSkip lands them at once. The pencil on the city ("retake: tier
## easier" beside a lost site, the falls-back arrow from a fallen stop to our HQ with "<CS> falls back") is the kit's wax:
## this layer only places it (`pencil_words`, `falls_back_strokes`) and RaidLookSkin lays it on the screen's pencil layer
## (test_b1b_wax_pencil). View only: RaidLookSkin fills `stops` / `legs` / `falls` (Call Down).

const NODE_NAME := "RaidStopMarks"
## Label word ids (RaidStopMarks.label) -> the words drawn.
const WORDS: Dictionary = {"target": "TARGET", "then": "THEN", "end": "END . HQ", "fell": "FELL", "held": "HELD"}
## The heart badge's sides and the heart's points round its outline.
const BADGE_SIDES := 6
const HEART_POINTS := 20
const HEART_UNITS := 16.0
## Critic r3: the seed of every grease-pencil stop ring's hand loop (the skin's wax and this layer's drop shadow share it).
const RING_SEED := 1
## The HELD tick's points as shares of the ring's radius.
const TICK: Array[Vector2] = [Vector2(-0.45, 0.0), Vector2(-0.1, 0.4), Vector2(0.55, -0.45)]

var look: RaidLook = RaidLook.shared()
## The board's rect in this layer's px (off-board stops pin to its edge).
var board: Rect2 = Rect2()
## RaidStopMarks.stops entries, each with {c (Vector2, INF = not projected), parts, r_px, on (on the board), anchor}.
var stops: Array[Dictionary] = []
## Route legs: [{pts: PackedVector2Array (screen), off}].
var legs: Array[Dictionary] = []
## Critic r1 (city 04): boxes (layer px) the route's dots and arrow keep out of (a badge and its chip on the map).
var keep_out: Array[Rect2] = []
## Critic r1 (city 04, C3): boxes (layer px) the stop chips keep clear of (the map's beacon chips under them).
var chip_avoid: Array[Rect2] = []
## Critic r2 raid (B5): the later stops' faint slot previews: [{lot: PackedVector2Array (the lot's quad), slots:
## Array[PackedVector2Array]}] (RaidStopMarks.previews / preview_slots).
var previews: Array[Dictionary] = []
## True when the host lays the planned stops' grease-pencil rings (`pencil_rings`; the raid skin): their crisp rings are
## then not drawn. The city map's raid preview lays no pencil and keeps its crisp rings.
var pencil_rings_on: bool = false
## Critic r3 (no geometry over information): the box (layer px) the stop fought's pencil ring must enclose, its slot
## diamonds on the board in the plan step (no area = none); the ring grows round it, clear of its wax and shadow.
var ring_clear: Rect2 = Rect2()
## Critic r4 (judge raid_ig3 fix 3, B5): the plan step names the stop fought and the next stop on their chips
## ("TARGET A3", "THEN C1"), and lays the round's lane counts at the target board's lane entries: [{at (layer px, the
## lane's entry cell), out (unit direction away from the board's centre), letter, units: [{k, n}]}] (the intel's own
## counts, never a forecast); `corp_id` draws the units' icons.
var name_stops: bool = false
var lanes: Array[Dictionary] = []
var corp_id: StringName = &""
## RS1b (A-188): the off-map ends, [{kind ("corp" / "home"), from, to}] (layer px; RaidLookSkin._edge_ends): a dotted
## path from the end stop to the window's edge and the HQ's glyph parked at `to` (the corp's hexagon in its ink with the
## corp's name, or our pink heart badge).
var ends: Array[Dictionary] = []
## RS1b pass 2: the reserved screen rects (layer px; RaidLookSkin.reserved_rects) the stop chips and the parked glyphs
## keep clear of.
var reserved: Array[Rect2] = []
## RS1b pass 5: where the reserved rects come from (RaidLookSkin.reserved_rects), read again at every draw so the view's
## nodes built after the layout (the moments' CORE chip, the carried chip) are kept clear too.
var reserved_src: Callable = Callable()
## RS1b pass 2: the stops are on a compact graph: the stop fought keeps its ring, the others are smaller pen circles
## kept `stop_ring_gap_px` apart (pencil_rings).
var compact_rings: bool = false
## RS1b pass 12: a piece is held (the lane chips' leaders hide under the drag card).
var drag_on: bool = false
## RS1b pass 12 (judge raid_ig15: "anchor the HQ heart to its post column"): where our HQ's heart sits at the HQ stop
## fought (this layer's px: the board's core cell, the column's foot); INF = the stop's own centre.
var hq_anchor: Vector2 = Vector2.INF
## RS1b pass 7: the corp routes' entries on the board [{at, letter}] (RaidLookSkin._entries); on a compact plan those
## without a lane chip get their badge here, outside the stop fought's ring.
var entries: Array[Dictionary] = []
## Falls-back arrows: [{from: Vector2, to: Vector2, cs}].
var falls: Array[Dictionary] = []
## The corp's ink (a lost site's glow).
var corp_ink: Color = Palette.CORP_SOLACE
## The stamped labels' landing (0 = not yet, 1 = at rest); animated by `land_in`.
var land: float = 1.0:
	set(v):
		land = v
		queue_redraw()
var _tw: Tween = null
## A-196: the noir side version is on (RaidLook.noir; the skin sets it): the route's dashes are left to RaidNoirLayer.
var noir: bool = false
## A-196: the off-map ends' paths as last drawn (layer px), for RaidNoirLayer's ribbons.
var end_paths: Array[PackedVector2Array] = []
## A-196: where the off-map ends' glyphs were last parked (layer px), for RaidNoirLayer's ring stacks.
var end_glyphs: Array[Vector2] = []
## A-196 integration: the stops lie on the noir stage (BRaidView.noir_stage_on; the skin sets it), whose lit node
## buildings, sigils and legs mark them in 3D: no pencil rings, halos, glows or later-stop previews here; the chips,
## lane chips, entry badges and edge glyphs stay.
var stage: bool = false


func _init() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MotionSkip.register_passive(self)  # ANIM-R6 D7: the stamped labels land with any press that ends a motion


## Lands the stamped labels (FELL / HELD) with the look's motion entry; at rest at once when the motion does not play.
func land_in() -> void:
	land = 0.0
	_tw = Motion.run(look.stop_land_motion, self, ^"land", 1.0)


## MotionSkip: the labels are landing.
func motion_running() -> bool:
	return _tw != null and _tw.is_valid() and _tw.is_running()


## MotionSkip: the labels at rest.
func complete_motion() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	land = 1.0


## The label anchor of stop `i` (layer px: over its ring, or on the board's edge when it is off the board); INF when
## there is no stop `i`.
func anchor(i: int) -> Vector2:
	return Vector2(stops[i]["anchor"]) if i >= 0 and i < stops.size() else Vector2.INF


func _draw() -> void:
	if reserved_src.is_valid():
		reserved = reserved_src.call()
		# RS1b pass 6: the lane chips keep clear of the rects read now
		var he: Dictionary = hero_ellipse()
		if not he.is_empty():
			place_lanes(he)
	for s in (stops if not stage else []):
		if bool(s["on"]) and String(s["state"]) == RaidStopMarks.TAKEN:
			draw_circle(s["c"], float(s["r_px"]) * look.stop_glow_share, Color(corp_ink, look.stop_glow_alpha))
		elif bool(s["on"]) and bool(s["hq"]) and String(s["state"]) == RaidStopMarks.CUR:
			var hq_ink: Color = look.stop_inks.get(RaidStopMarks.CUR, Palette.HARM)
			if look.hq_rim_on:
				_hq_rim(s, s["c"], float(s["r_px"]), hq_ink)
			else:
				draw_circle(s["c"], float(s["r_px"]) * look.stop_glow_share, Color(hq_ink, look.stop_glow_alpha))
	for pv in (previews if not stage else []):
		_preview(pv)
	# A-196 (noir): RaidNoirLayer draws the route as ribbons; this layer keeps the stops, chips and glyphs
	var dashes_on: bool = not (noir and look.noir_hide_dashes)
	if dashes_on:
		for lg in legs:
			_leg(lg["pts"], String(lg.get("style", RaidStopMarks.STYLE_OFF if bool(lg["off"]) else RaidStopMarks.STYLE_APPROACH)))
	var spots: Array[Dictionary] = end_spots(label_centres())
	var hero: Dictionary = hero_ellipse()
	end_paths = []
	end_glyphs = []
	for e in spots:
		# the corp's path runs in from its HQ to the TARGET; ours runs out from END . HQ home
		var a: Vector2 = e["to"] if String(e["kind"]) == "corp" else e["from"]
		var b: Vector2 = e["from"] if String(e["kind"]) == "corp" else e["to"]
		# RS1b pass 5: an end's path keeps outside the stop fought's ring too
		var ep: PackedVector2Array = clean_route(PackedVector2Array([a, b]), hero)
		end_paths.append(ep)
		end_glyphs.append(e["to"])
		if dashes_on:
			_leg(ep, RaidStopMarks.STYLE_APPROACH, look.edge_corp_path_alpha if compact_plan() and String(e["kind"]) == "corp" else 1.0)
	if not stage:
		_ring_halos()
		for s in stops:
			if bool(s["on"]):
				_ring(s)
	var at: Array[Vector2] = label_centres()
	if compact_rings:
		_leaders(at)
	for i in stops.size():
		if chip_shown(stops[i]):
			_label(stops[i], at[i])
	for ln in lanes:
		_lane_chip(ln)
	_entry_badges()
	for e in spots:
		_edge_glyph(e)


## RS1b pass 2: a leader line from each stop chip moved off its ring (not touching the ring's box) to the ring.
func _leaders(at: Array[Vector2]) -> void:
	var boxes: Dictionary = ring_boxes()
	for i in stops.size():
		var s: Dictionary = stops[i]
		if not bool(s["on"]) or not chip_shown(s):
			continue
		var own: Rect2 = boxes.get("ring_%s" % String(s["id"]), Rect2(Vector2(s["anchor"]), Vector2.ZERO))
		var sz: Vector2 = label_size(s)
		var chip := Rect2(at[i] - sz * 0.5, sz)
		if chip.grow(look.stop_chip_gap * 2.0).intersects(own):
			continue
		var to: Vector2 = own.get_center()
		var d: Vector2 = (to - at[i]).normalized()
		var p0: Vector2 = RaidStopMarksLayer.ray_to_edge(at[i], d, chip)
		var p1: Vector2 = to - d * minf(own.size.x, own.size.y) * 0.5
		if p0.distance_to(p1) < 2.0:
			continue
		draw_line(p0, p1, Palette.INK, look.stop_chip_leader_w_px + 2.0)
		draw_line(p0, p1, Palette.TEXT_HI, look.stop_chip_leader_w_px)
		draw_circle(p1, look.stop_chip_leader_w_px * 1.6, Palette.TEXT_HI)


## RS1b pass 2: where each off-map end parks (layer px), given the stop chips' centres `chips` (label_centres):
## [{kind, from, to, chip: Rect2}]. The first choice is where the end's direction meets the free window's inset edge;
## otherwise the nearest spot along that inset edge (in `edge_end_slide_px` steps) whose glyph and chip keep clear of
## the reserved rects, the stop chips, the rings and the other end. None clear: the spot that overlaps them least.
func end_spots(chips: Array[Vector2]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var inner: Rect2 = board.grow(-look.edge_end_inset_px)
	if ends.is_empty() or inner.size.x < 2.0 or inner.size.y < 2.0:
		return out
	var taken: Array[Rect2] = reserved.duplicate()
	for i in mini(chips.size(), stops.size()):
		if not chip_shown(stops[i]):
			continue
		var sz: Vector2 = label_size(stops[i])
		taken.append(Rect2(chips[i] - sz * 0.5, sz))
	# RS1b pass 5: and the round's lane chips at the board's entries
	for ln in lanes:
		taken.append(lane_chip_rect(ln))
	var boxes: Dictionary = ring_boxes()
	for kb in boxes:
		taken.append(boxes[kb])
	# RS1b pass 3: and every stop's own mark (a parked glyph never sits on a stop's badge)
	for s in stops:
		if bool(s["on"]):
			var rr: Vector2 = Vector2.ONE * maxf(float(s["r_px"]), look.edge_end_glyph_px)
			taken.append(Rect2(Vector2(s["anchor"]) - rr, rr * 2.0))
	var perim: Array[Vector2] = _perimeter(inner, look.edge_end_slide_px)
	var gr: Vector2 = Vector2.ONE * look.edge_end_glyph_px
	for e in ends:
		var from: Vector2 = e["from"]
		var first: Vector2 = RaidStopMarksLayer.ray_to_edge(from, Vector2(e["dir"]), inner)
		var cands: Array[Vector2] = perim.duplicate()
		cands.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(first) < q.distance_squared_to(first))
		cands.push_front(first)
		var pick: Dictionary = {}
		# RS1b pass 3: none clear: the spot whose glyph and chip overlap the least (first in nearness order on a tie)
		var best: Dictionary = {}
		var best_cost: float = INF
		for c in cands:
			var spot: Dictionary = {"kind": e["kind"], "from": from, "to": c}
			# RS1b pass 6: without its word chip a glyph's own box stands in for it
			var chip: Rect2 = edge_chip_rect(spot, edge_chip_size(spot)) if look.edge_end_chip_on else Rect2(c - gr, gr * 2.0)
			spot["chip"] = chip
			if not board.encloses(chip):
				continue
			var cost: float = _overlap(Rect2(c - gr, gr * 2.0).grow(look.stop_chip_gap), taken) + _overlap(chip.grow(look.stop_chip_gap), taken)
			if cost <= 0.0:
				pick = spot
				break
			if cost < best_cost:
				best_cost = cost
				best = spot
		if pick.is_empty():
			pick = best
		if pick.is_empty():
			pick = {"kind": e["kind"], "from": from, "to": first}
			pick["chip"] = edge_chip_rect(pick, edge_chip_size(pick)) if look.edge_end_chip_on else Rect2(first - gr, gr * 2.0)
		taken.append(Rect2(Vector2(pick["to"]) - gr, gr * 2.0))
		taken.append(pick["chip"])
		out.append(pick)
	return out


## RS1b pass 3: the total area (px^2) where `r` overlaps `rects`. Pure.
static func _overlap(r: Rect2, rects: Array[Rect2]) -> float:
	var sum: float = 0.0
	for q in rects:
		sum += r.intersection(q).get_area()
	return sum


## Points every `step` px round rect `r`'s edge (clockwise from its top left).
static func _perimeter(r: Rect2, step: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var n: int = maxi(1, int(a.distance_to(b) / maxf(step, 1.0)))
		for i in n:
			out.append(a.lerp(b, float(i) / float(n)))
	return out


## The words of an end's chip.
func edge_chip_word(e: Dictionary) -> String:
	if String(e["kind"]) != "corp":
		return look.edge_end_home_word
	return (String(corp_id).to_upper() + " " + look.edge_end_corp_word) if corp_id != &"" else look.edge_end_corp_word


## The size of an end's chip (px).
func edge_chip_size(e: Dictionary) -> Vector2:
	var f: Font = Palette.display()
	return Vector2(f.get_string_size(edge_chip_word(e), HORIZONTAL_ALIGNMENT_LEFT, -1, look.stop_chip_px).x, f.get_height(look.stop_chip_px)) + look.stop_chip_pad * 2.0


## Where the ray from `p` along unit `d` leaves rect `r` (`p` inside it); `p` when `d` is zero.
static func ray_to_edge(p: Vector2, d: Vector2, r: Rect2) -> Vector2:
	var t: float = INF
	if d.x > 0.0:
		t = minf(t, (r.end.x - p.x) / d.x)
	elif d.x < 0.0:
		t = minf(t, (r.position.x - p.x) / d.x)
	if d.y > 0.0:
		t = minf(t, (r.end.y - p.y) / d.y)
	elif d.y < 0.0:
		t = minf(t, (r.position.y - p.y) / d.y)
	return p if t == INF else p + d * maxf(t, 0.0)


## RS1b: where an end's chip of size `sz` sits: beside its glyph, square to the path (along the window's edge, clear of
## the path and the stops it leaves from), on the side that keeps it inside the board and farther from every stop.
func edge_chip_rect(e: Dictionary, sz: Vector2) -> Rect2:
	var c: Vector2 = e["to"]
	var d: Vector2 = (c - Vector2(e["from"])).normalized() if Vector2(e["from"]) != c else Vector2.DOWN
	var best: Rect2 = Rect2()
	var best_k: float = -INF
	for side in [d.orthogonal(), -d.orthogonal()]:
		var reach: float = look.edge_end_glyph_px + look.stop_chip_lift + absf(side.x) * sz.x * 0.5 + absf(side.y) * sz.y * 0.5
		var r := Rect2(c + side * reach - sz * 0.5, sz)
		var k: float = INF
		for st in stops:
			if Vector2(st["anchor"]) != Vector2.INF:
				k = minf(k, r.get_center().distance_to(st["anchor"]))
		if board.encloses(r):
			k += 100000.0
		if k > best_k:
			best_k = k
			best = r
	return best


## RS1b: an off-map end's parked glyph at its path's edge end, with its chip on the side away from the edge.
func _edge_glyph(e: Dictionary) -> void:
	var c: Vector2 = e["to"]
	var corp: bool = String(e["kind"]) == "corp"
	if corp:
		var r: float = look.edge_end_glyph_px
		var hexa := PackedVector2Array()
		for k in BADGE_SIDES:
			hexa.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(k) / BADGE_SIDES) * r)
		for edge in Geometry2D.offset_polygon(hexa, look.stop_line_px * 0.6, Geometry2D.JOIN_ROUND):
			draw_colored_polygon(edge, Palette.INK)
		# RS1b pass 7 (raid_ig10): the corp's hex dimmed on a compact plan, so the ring and the cells read first
		var dk: float = look.intel_dim if compact_plan() else 0.0
		draw_colored_polygon(hexa, corp_ink.darkened(dk))
		draw_arc(c, r * 0.45, 0.0, TAU, 24, Palette.TEXT_HI.darkened(dk), look.stop_line_px)
	else:
		# RS1b pass 6: our heart badge drawn at the parked glyph's size
		var k: float = minf(1.0, look.edge_end_glyph_px / maxf(1.0, look.hq_badge_px))
		draw_set_transform(c, 0.0, Vector2(k, k))
		_badge(Vector2.ZERO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not look.edge_end_chip_on:
		return
	var word: String = edge_chip_word(e)
	var f: Font = Palette.display()
	var px: int = look.stop_chip_px
	var rr: Rect2 = e["chip"] if e.has("chip") else edge_chip_rect(e, edge_chip_size(e))
	draw_rect(rr.grow(2.0), Palette.INK)
	draw_rect(rr, corp_ink if corp else Palette.CELL_PINK)
	draw_string(f, Vector2(rr.position.x + look.stop_chip_pad.x, rr.end.y - look.stop_chip_pad.y - f.get_descent(px) * 0.5), word,
		HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.TEXT_HI if not corp else Palette.INK)


## RS1b pass 8 (judge raid_ig11): the HQ stop fought's local rim: bands from `hq_rim_in` to `hq_rim_out` of its ring
## (the pencil ring's ground ellipse when it has one, else a circle of radius `r` round `c`) in `ink`, `hq_rim_alpha` at
## the ring fading to none outside; the city inside the ring is left unwashed.
func _hq_rim(s: Dictionary, c: Vector2, r: float, ink: Color) -> void:
	var a := Vector2(r, 0.0)
	var b := Vector2(0.0, r)
	for rg in pencil_rings():
		if String(rg["key"]) == "ring_%s" % String(s["id"]):
			c = rg["c"]
			a = rg["a"]
			b = rg["b"]
	var n: int = maxi(1, look.hq_rim_steps)
	var seg: int = 96
	var span: float = look.hq_rim_out - look.hq_rim_in
	var w: float = maxf(a.length(), b.length()) * span / float(n)
	for i in n:
		var k: float = look.hq_rim_in + span * (float(i) + 0.5) / float(n)
		var pts := PackedVector2Array()
		for j in seg + 1:
			var t: float = TAU * float(j) / float(seg)
			pts.append(c + (a * cos(t) + b * sin(t)) * k)
		draw_polyline(pts, Color(ink, look.hq_rim_alpha * (1.0 - float(i) / float(n))), w * (1.0 + look.hq_rim_overlap), false)


## Critic r3 (judge raid_ig2: "THEN C1 and END . HQ rings are thin"): a dark drop shadow under each grease-pencil
## ring, the same hand loop (RING_SEED) wider than the wax by `pencil_ring_halo_px` and moved by its offset, so the
## rings hold over the busy city.
func _ring_halos() -> void:
	for rg in pencil_rings():
		var pts: PackedVector2Array = Transform2D(0.0, look.pencil_ring_halo_offset) * PackedVector2Array(rg["pts"])
		if pts.size() > 1:
			var halo: float = look.pencil_ring_cur_halo_px if bool(rg["cur"]) and compact_rings else look.pencil_ring_halo_px
			draw_polyline(pts, Color(Palette.INK, look.pencil_ring_halo_alpha),
				GreasePencilMark.stroke_width(bool(rg["hero"])) * float(rg.get("w_k", 1.0)) + halo)


func _ring(s: Dictionary) -> void:
	var st: String = String(s["state"])
	var ink: Color = look.stop_inks.get(st, Palette.TEXT_HI)
	# critic r2 raid (B5): a stop still in the corp's plan is ringed in grease pencil (RaidLookSkin lays it, pencil_rings);
	# its crisp ring is not drawn twice
	var crisp: bool = not pencil_rings_on or ring_ink(s) < 0
	for pp: PackedVector2Array in s["parts"]:
		if crisp and pp.size() > 1:
			draw_polyline(pp, Color(ink, look.stop_halo_alpha), look.stop_halo_px)
			draw_polyline(pp, ink, look.stop_line_px)
	var c: Vector2 = s["c"]
	var r: float = float(s["r_px"])
	if st == RaidStopMarks.HELD:
		var pts := PackedVector2Array()
		for t in TICK:
			pts.append(c + t * r)
		draw_polyline(pts, Palette.INK, look.stop_halo_px)
		draw_polyline(pts, ink, look.stop_line_px * 1.5)
	if bool(s["hq"]):
		var hc: Vector2 = hq_anchor if String(s.get("state", "")) == RaidStopMarks.CUR and hq_anchor != Vector2.INF else (ground_centre(s) if look.pencil_ring_on_ground else c)
		_badge(hc)


## Critic r5: stop `s`'s ground lot centre (its mark's centre when it has no ground lot).
static func ground_centre(s: Dictionary) -> Vector2:
	var g: Variant = s.get("ground")
	if g is PackedVector2Array and (g as PackedVector2Array).size() == 4:
		return ground_axes(g)[0]
	return s["c"]


## Our HQ's badge: a pink hexagon with a white heart (the plates' END . HQ).
func _badge(c: Vector2) -> void:
	var r: float = look.hq_badge_px
	var hexa := PackedVector2Array()
	for k in BADGE_SIDES:
		hexa.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(k) / BADGE_SIDES) * r)
	var edge: Array = Geometry2D.offset_polygon(hexa, look.stop_line_px * 0.6, Geometry2D.JOIN_ROUND)
	for e in edge:
		draw_colored_polygon(e, Palette.TEXT_HI)
	draw_colored_polygon(hexa, Palette.CELL_PINK)
	var heart := PackedVector2Array()
	var u: float = r * 0.55 / HEART_UNITS
	for i in HEART_POINTS:
		var t: float = TAU * float(i) / float(HEART_POINTS)
		heart.append(c + Vector2(HEART_UNITS * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * u)
	draw_colored_polygon(heart, Palette.TEXT_HI)


## True when layer point `p` lies in a `keep_out` box (grown by a dot).
func kept_out(p: Vector2) -> bool:
	for r in keep_out:
		if r.grow(look.route_dot_px + 1.5).has_point(p):
			return true
	return false


## `alpha` (RS1b pass 6) fades the whole leg (the corp's end path on a compact plan).
func _leg(pts: PackedVector2Array, style: String, alpha: float = 1.0) -> void:
	if style != RaidStopMarks.STYLE_APPROACH:
		# critic r2 raid (B5): a travelled leg dim dashes, a called-off one grey dashes; no head
		var ink2: Color = look.route_off_ink if style == RaidStopMarks.STYLE_OFF else Color(look.route_dot_ink, look.route_passed_alpha)
		var dash: Array[PackedVector2Array] = dashes(pts, look.route_dash_px, look.route_gap_px)
		for d in dash:
			if board.has_point(d[0]) and not kept_out(d[0]):
				draw_polyline(d, Color(look.route_dot_edge, ink2.a * alpha), look.route_dash_w_px + 2.0)
				draw_polyline(d, Color(ink2, ink2.a * alpha), look.route_dash_w_px)
		return
	var ink: Color = Color(look.route_dot_ink, look.route_dot_ink.a * alpha)
	var edge_ink: Color = Color(look.route_dot_edge, look.route_dot_edge.a * alpha)
	if look.route_dashed:
		_dashed_leg(pts, ink, edge_ink)
		return
	var ds: Array[Dictionary] = RaidStopMarks.dots(pts, look.route_step_px)
	var big: int = clampi(int(ds.size() * look.route_arrow_at), 0, ds.size() - 1) if ds.size() >= 3 else -1
	for i in ds.size():
		var d: Dictionary = ds[i]
		if i == big or not board.has_point(d["p"]) or kept_out(d["p"]):
			continue
		# critic r7 (judge: the route survives busy backgrounds): every route_chevron_every-th dot a small arrowhead
		if look.route_chevron_px > 0.0 and look.route_chevron_every > 0 and i % look.route_chevron_every == look.route_chevron_every - 1:
			_head(d["p"], d["d"], look.route_chevron_px, ink, edge_ink)
			continue
		draw_circle(d["p"], look.route_dot_px + look.route_dot_edge_px, edge_ink)
		draw_circle(d["p"], look.route_dot_px, ink)
	if big >= 0 and board.has_point(ds[big]["p"]) and not kept_out(ds[big]["p"]):
		_head(ds[big]["p"], ds[big]["d"], look.route_arrow_px, ink, edge_ink)


## RS1b pass 7 (judge raid_ig10: "a thinner dashed path with chevrons, explicit end pins, not the chunky dot chain"):
## the leg as `route_line_px` dashes over a dark edge, a chevron every `route_chevron_step_px` along it pointing the
## way, and a pin at its end.
func _dashed_leg(pts: PackedVector2Array, ink: Color, edge_ink: Color) -> void:
	if pts.size() < 2:
		return
	for d in dashes(pts, look.route_dash_px, look.route_gap_px):
		if board.has_point(d[0]) and not kept_out(d[0]):
			draw_polyline(d, edge_ink, look.route_line_px + look.route_dot_edge_px * 2.0)
			draw_polyline(d, ink, look.route_line_px)
	var ds: Array[Dictionary] = RaidStopMarks.dots(pts, look.route_chevron_step_px)
	for i in range(1, ds.size()):
		if board.has_point(ds[i]["p"]) and not kept_out(ds[i]["p"]):
			_head(ds[i]["p"], ds[i]["d"], look.route_chevron_px, ink, edge_ink)
	var end: Vector2 = pts[pts.size() - 1]
	if board.has_point(end):
		draw_circle(end, look.route_pin_px + look.route_dot_edge_px, edge_ink)
		draw_circle(end, look.route_pin_px, ink)


## Critic r7: a route arrowhead at `p` pointing along `dv`, `h` px, in `ink` over the route's dark edge.
## `edge_ink` Palette.CLEAR (the default) = the route's dark edge.
func _head(p: Vector2, dv: Vector2, h: float, ink: Color, edge_ink: Color = Palette.CLEAR) -> void:
	if edge_ink == Palette.CLEAR:
		edge_ink = look.route_dot_edge
	var tri := PackedVector2Array([p + dv * h, p - dv * h * 0.6 + dv.orthogonal() * h * 0.8, p - dv * h * 0.6 - dv.orthogonal() * h * 0.8])
	for e in Geometry2D.offset_polygon(tri, look.route_dot_edge_px, Geometry2D.JOIN_ROUND):
		draw_colored_polygon(e, edge_ink)
	draw_colored_polygon(tri, ink)


## Polyline `pts` cut into dashes `dash` px long with `gap` px between them (screen px).
static func dashes(pts: PackedVector2Array, dash: float, gap: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if pts.size() < 2 or dash <= 0.0:
		return out
	var on: bool = true
	var left: float = dash
	var cur := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var seg: float = a.distance_to(b)
		var t: float = 0.0
		while seg - t > left:
			t += left
			var q: Vector2 = a.lerp(b, t / seg)
			if on:
				cur.append(q)
				out.append(cur)
			cur = PackedVector2Array([q])
			on = not on
			left = dash if on else gap
		left -= seg - t
		if on:
			cur.append(b)
	if on and cur.size() > 1:
		out.append(cur)
	return out


## A later stop's faint preview: its lot's outline and the slot squares on it (never lit, never counted).
func _preview(pv: Dictionary) -> void:
	var lot: PackedVector2Array = pv["lot"]
	if lot.size() > 2:
		var loop: PackedVector2Array = lot.duplicate()
		loop.append(lot[0])
		draw_polyline(loop, Color(look.stop_inks.get(RaidStopMarks.NEXT, Palette.TEXT_HI), look.preview_lot_alpha), look.preview_line_px)
	for q: PackedVector2Array in pv["slots"]:
		var ring: PackedVector2Array = q.duplicate()
		ring.append(q[0])
		draw_polyline(ring, Color(BRaidLook.GRID, look.preview_slot_alpha), look.preview_line_px)


## Critic r2 raid (B5): the grease-pencil rings RaidLookSkin lays: [{key, c, radii, ink}] for each stop on the board
## still in the corp's plan (RaidStopMarks.pencil_ink), round its crisp ring's bounds.
func pencil_rings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in stops:
		var ink: int = ring_ink(s)
		if not pencil_rings_on or stage or ink < 0 or not bool(s["on"]):
			continue
		var c: Vector2 = s["c"]
		var half := Vector2(float(s["r_px"]), float(s["r_px"]))
		var parts: Array = s["parts"]
		var bb := Rect2()
		var any: bool = false
		for part in parts:
			for q in part:
				bb = bb.expand(q) if any else Rect2(q, Vector2.ZERO)
				any = true
		if any and bb.size.x > 2.0 and bb.size.y > 2.0:
			# every part (a dashed ring is many dashes; the TARGET's hairs reach a little out)
			half = bb.size * 0.5
			c = bb.get_center()
		var radii: Vector2 = half * look.pencil_ring_k
		if String(s["state"]) == RaidStopMarks.CUR and ring_clear.has_area():
			radii = enclose(c, radii, ring_clear, GreasePencilMark.stroke_width(look.pencil_ring_hero) * 0.5 + look.pencil_ring_halo_px)
		# critic r4 (judge raid_ig3: "a cleaner ring, not a hand-drawn scribble"): one confident loop, a short tail
		var pts: PackedVector2Array = PencilShapes.hand_circle(c, radii, RING_SEED, look.pencil_ring_turns, 0.0, look.pencil_ring_tail)
		# critic r5 (judge raid_ig4: "the stop rings float over the noise"): on the stop's ground lot, the loop is the lot's
		# inscribed ellipse in ground perspective (its two half edges as the axes), at least as wide as the ring was
		var g: Variant = s.get("ground")
		var a := Vector2(radii.x, 0.0)
		var b := Vector2(0.0, radii.y)
		var small: bool = compact_rings and String(s["state"]) != RaidStopMarks.CUR
		if look.pencil_ring_on_ground and g is PackedVector2Array and (g as PackedVector2Array).size() == 4:
			var ax: Array[Vector2] = ground_axes(g)
			var gc: Vector2 = ax[0]
			var hw := Vector2(Vector2(ax[1].x, ax[2].x).length(), Vector2(ax[1].y, ax[2].y).length())
			# RS1b pass 2: a stop not fought on a compact graph is a smaller pen circle on its footprint
			var k: float = look.stop_ring_small_k if small else maxf(look.pencil_ring_ground_k, radii.x / maxf(hw.x, 1.0))
			var cur: bool = String(s["state"]) == RaidStopMarks.CUR
			var edge_pad: float = GreasePencilMark.stroke_width(look.pencil_ring_hero) * 0.5 + look.pencil_ring_halo_px
			if cur and compact_rings and ring_clear.has_area():
				# RS1b pass 3: the stop fought's ring hugs its placement board, centred on it
				gc = ring_clear.get_center()
				k = ring_k(gc, ax[1], ax[2], ring_clear, edge_pad + look.hero_ring_pad_px)
			elif cur and ring_clear.has_area():
				k = maxf(k, ring_k(gc, ax[1], ax[2], ring_clear, edge_pad))
			if cur and compact_rings:
				# RS1b pass 3: and keeps clear of the reserved rects (the stop banner, CORE, crew stickers ...)
				k = clear_k(gc, ax[1], ax[2], k, edge_pad)
			pts = Transform2D(ax[1] * k, ax[2] * k, gc) * PencilShapes.hand_circle(Vector2.ZERO, Vector2.ONE, RING_SEED, look.pencil_ring_turns, 0.0, look.pencil_ring_tail)
			c = gc
			radii = hw * k
			a = ax[1] * k
			b = ax[2] * k
		# critic r6 (judge: B5's later stops read at a glance): THEN and END . HQ in a thicker wax (RaidLook pencil_ring_later_w_k)
		var w_k: float = look.pencil_ring_later_w_k if String(s["state"]) in [RaidStopMarks.NEXT, RaidStopMarks.HQ_END] else 1.0
		# RS1b pass 8 (judge raid_ig11): the stop fought's ring is a thin accent framing its cells
		if String(s["state"]) == RaidStopMarks.CUR and compact_rings:
			w_k = look.pencil_ring_cur_w_k
		out.append({"key": "ring_%s" % String(s["id"]), "c": c, "radii": radii, "ink": ink, "hero": look.pencil_ring_hero, "pts": pts,
			"w_k": w_k, "a": a, "b": b, "cur": String(s["state"]) == RaidStopMarks.CUR})
	if compact_rings:
		_space_rings(out)
	return out


## RS1b pass 2: shrinks every ring but the stop fought's so it keeps `stop_ring_gap_px` clear of that ring and of the
## rings before it (route order), never below `stop_ring_min_px` across; the shrunk ring is drawn round the same centre.
func _space_rings(rings: Array[Dictionary]) -> void:
	if rings.is_empty():
		return
	var hero: int = rings.find_custom(func(r: Dictionary) -> bool: return bool(r["cur"]))
	if hero < 0:
		hero = 0
	var order: Array[int] = [hero]
	for i in rings.size():
		if i != hero:
			order.append(i)
	for oi in range(1, order.size()):
		var ri: Dictionary = rings[order[oi]]
		var k: float = 1.0
		for oj in oi:
			var rj: Dictionary = rings[order[oj]]
			var d: Vector2 = Vector2(rj["c"]) - Vector2(ri["c"])
			if d.length() < 1.0:
				continue
			var u: Vector2 = d.normalized()
			k = minf(k, (d.length() - radial(rj, -u) - look.stop_ring_gap_px) / maxf(radial(ri, u), 1.0))
		var minor: float = minf(Vector2(ri["a"]).length(), Vector2(ri["b"]).length())
		k = clampf(k, minf(1.0, look.stop_ring_min_px * 0.5 / maxf(minor, 1.0)), 1.0)
		if k < 1.0:
			var c: Vector2 = ri["c"]
			var src: PackedVector2Array = ri["pts"]
			var pts := PackedVector2Array()
			for q in src:
				pts.append(c + (q - c) * k)
			ri["pts"] = pts
			ri["a"] = Vector2(ri["a"]) * k
			ri["b"] = Vector2(ri["b"]) * k
			ri["radii"] = Vector2(ri["radii"]) * k


## RS1b pass 5 (raid_ig8: "one clean route path, no loops, the ellipse hugs the site"): the stop fought's ring as an
## ellipse {c, a, b} grown by its wax and `route_ring_clear_px`, the line the route keeps outside; {} off a compact plan.
func hero_ellipse() -> Dictionary:
	if not compact_plan():
		return {}
	for rg in pencil_rings():
		if not bool(rg["cur"]):
			continue
		var a: Vector2 = rg["a"]
		var b: Vector2 = rg["b"]
		if a.length() < 1.0 or b.length() < 1.0:
			return {}
		var pad: float = GreasePencilMark.stroke_width(bool(rg["hero"])) * 0.5 * float(rg.get("w_k", 1.0)) + look.pencil_ring_halo_px + look.route_ring_clear_px
		return {"c": Vector2(rg["c"]), "a": a * ((a.length() + pad) / a.length()), "b": b * ((b.length() + pad) / b.length())}
	return {}


## RS1b pass 5: the route legs cleaned on a compact plan (Call Down from RaidLookSkin.layout_stops, once the rings are
## known): each leg keeps outside the stop fought's ring (route_round) and has no loops (unloop).
func clean_legs() -> void:
	var e: Dictionary = hero_ellipse()
	if e.is_empty():
		return
	for lg in legs:
		lg["pts"] = clean_route(lg["pts"], e)
	place_lanes(e)


## RS1b pass 6 (raid_ig9: "A/B pins outside the ring"): each lane chip sits just outside the stop fought's ring (`e`),
## out from the ring's centre toward its entry, or the nearest direction round the ring (in `lane_chip_ring_turn_deg`
## steps either way) where it also keeps clear of the reserved rects, the window's edge and the chips laid before it;
## a leader joins it to its entry. None clear: its first place.
func place_lanes(e: Dictionary) -> void:
	var c: Vector2 = e["c"]
	var inv: Transform2D = Transform2D(Vector2(e["a"]), Vector2(e["b"]), Vector2.ZERO).affine_inverse()
	var taken: Array[Rect2] = reserved.duplicate()
	for ln in lanes:
		ln.erase("pos")
		var sz: Vector2 = lane_chip_size(ln)
		var d0: Vector2 = Vector2(ln["at"]) - c
		d0 = d0.normalized() if d0.length() > 0.5 else Vector2(ln["out"])
		var first: Variant = null
		var pick: Variant = null
		var turns: int = maxi(0, int(180.0 / maxf(1.0, look.lane_chip_ring_turn_deg)))
		for t in turns * 2 + 1:
			var ang: float = deg_to_rad(look.lane_chip_ring_turn_deg) * float((t + 1) >> 1) * (1.0 if t % 2 == 1 else -1.0)
			var d: Vector2 = d0.rotated(ang)
			var at: Vector2 = c + d * radial({"a": e["a"], "b": e["b"]}, d)
			for k in look.lane_chip_ring_steps:
				if not rect_in_ellipse(Rect2(at - sz * 0.5, sz).grow(look.stop_chip_gap), c, inv):
					break
				at += d * look.lane_chip_ring_step_px
			var r := Rect2(at - sz * 0.5, sz)
			if first == null:
				first = at
			if board.encloses(r) and not _hits(r.grow(look.stop_chip_gap), taken):
				pick = at
				break
		ln["pos"] = pick if pick != null else first
		taken.append(lane_chip_rect(ln))


## RS1b pass 7 (judge raid_ig10: "A/B badges outside the ring" at the HQ stop): on a compact plan each corp entry with no
## lane chip of its letter gets its badge just outside the stop fought's ring, out from the ring's centre toward the
## entry, on a leader to it.
func _entry_badges() -> void:
	var e: Dictionary = hero_ellipse()
	if e.is_empty():
		return
	var have: Dictionary = {}
	for ln in lanes:
		have[String(ln["letter"])] = true
	var c: Vector2 = e["c"]
	var f: Font = Palette.display()
	var r: float = look.entry_badge_px
	for en in entries:
		if have.has(String(en["letter"])):
			continue
		var at: Vector2 = en["at"]
		var d: Vector2 = (at - c).normalized() if at.distance_to(c) > 0.5 else Vector2.UP
		var p: Vector2 = c + d * (radial({"a": e["a"], "b": e["b"]}, d) + r + look.stop_chip_gap)
		draw_line(at, p, Palette.INK, look.lane_chip_leader_px + 2.0)
		draw_line(at, p, BRaidLook.ROUTE, look.lane_chip_leader_px)
		draw_circle(p, r + 2.0, Palette.INK)
		draw_circle(p, r, BRaidLook.ROUTE)
		# RS1b pass 12: an arrow from the badge in toward the ring
		var tip: Vector2 = p - d * (r + look.entry_arrow_px + 4.0)
		var side: Vector2 = d.orthogonal() * look.entry_arrow_px * 0.6
		var base: Vector2 = p - d * (r + 4.0)
		draw_colored_polygon(PackedVector2Array([base + side * 1.3, base - side * 1.3, tip - d * 2.0]), Palette.INK)
		draw_colored_polygon(PackedVector2Array([base + side, base - side, tip]), BRaidLook.ROUTE)
		var t: String = String(en["letter"])
		var tw: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.lane_chip_px).x
		draw_string(f, p + Vector2(-tw * 0.5, f.get_ascent(look.lane_chip_px) * 0.5 - 1.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.lane_chip_px, Palette.INK)


## RS1b pass 6: whether any of rect `r`'s corners, edge middles or centre lies inside the ellipse centred `c` whose
## basis inverse is `inv`. Pure.
static func rect_in_ellipse(r: Rect2, c: Vector2, inv: Transform2D) -> bool:
	for f in [Vector2(0, 0), Vector2(0.5, 0), Vector2(1, 0), Vector2(1, 0.5), Vector2(1, 1), Vector2(0.5, 1), Vector2(0, 1), Vector2(0, 0.5), Vector2(0.5, 0.5)]:
		if inv.basis_xform(r.position + r.size * Vector2(f) - c).length() < 1.0:
			return true
	return false


## RS1b pass 5: polyline `pts` resampled every `route_resample_px`, kept outside ellipse `e` and unlooped.
func clean_route(pts: PackedVector2Array, e: Dictionary) -> PackedVector2Array:
	if e.is_empty() or pts.size() < 2:
		return pts
	var q: PackedVector2Array = resample(pts, look.route_resample_px)
	var u: PackedVector2Array = unloop(route_round(q, e["c"], e["a"], e["b"], look.route_resample_px))
	# the street walk's jogs straightened (never back into the ring: a simplified point inside it keeps the dense line)
	var sm: PackedVector2Array = simplify(u, look.route_simplify_px)
	var inv: Transform2D = Transform2D(Vector2(e["a"]), Vector2(e["b"]), Vector2.ZERO).affine_inverse()
	for p in resample(sm, look.route_resample_px):
		if inv.basis_xform(p - Vector2(e["c"])).length() < 0.98:
			return u
	return sm


## Polyline `pts` with a point at least every `step` px along it (its own points kept). Pure.
static func resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.is_empty():
		return out
	out.append(pts[0])
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var n: int = maxi(1, int(ceil(a.distance_to(b) / maxf(step, 1.0))))
		for k in range(1, n + 1):
			out.append(a.lerp(b, float(k) / float(n)))
	return out


## Polyline `pts` (dense) kept outside the ellipse c + a cos t + b sin t: a run inside it is replaced by the ellipse's
## shorter arc from where the line goes in to where it comes out (points every `step` px); a line that starts inside
## starts where it leaves, one that ends inside ends where it goes in; wholly inside: empty. Pure.
static func route_round(pts: PackedVector2Array, c: Vector2, a: Vector2, b: Vector2, step: float) -> PackedVector2Array:
	var basis := Transform2D(a, b, Vector2.ZERO)
	if absf(basis.determinant()) < 0.0001:
		return pts
	var inv: Transform2D = basis.affine_inverse()
	var inside := func(p: Vector2) -> bool: return inv.basis_xform(p - c).length() < 1.0
	var cross := func(o: Vector2, i: Vector2) -> Vector2:
		var lo: Vector2 = o
		var hi: Vector2 = i
		for _k in 16:
			var m: Vector2 = (lo + hi) * 0.5
			if inside.call(m):
				hi = m
			else:
				lo = m
		return lo
	var out := PackedVector2Array()
	var n: int = pts.size()
	var i: int = 0
	if bool(inside.call(pts[0])):
		while i < n and bool(inside.call(pts[i])):
			i += 1
		if i >= n:
			return out
		out.append(cross.call(pts[i], pts[i - 1]))
	while i < n:
		var p: Vector2 = pts[i]
		if not bool(inside.call(p)):
			out.append(p)
			i += 1
			continue
		var entry: Vector2 = cross.call(pts[i - 1], p)
		var k: int = i
		while k < n and bool(inside.call(pts[k])):
			k += 1
		out.append(entry)
		if k >= n:
			return out
		var exit: Vector2 = cross.call(pts[k], pts[k - 1])
		var q0: Vector2 = inv.basis_xform(entry - c)
		var q1: Vector2 = inv.basis_xform(exit - c)
		var t0: float = atan2(q0.y, q0.x)
		var dt: float = wrapf(atan2(q1.y, q1.x) - t0, -PI, PI)
		var m: int = maxi(1, int(ceil(absf(dt) * maxf(a.length(), b.length()) / maxf(step, 1.0))))
		for j in range(1, m):
			var t: float = t0 + dt * float(j) / float(m)
			out.append(c + a * cos(t) + b * sin(t))
		out.append(exit)
		i = k
	return out


## Polyline `pts` simplified (Douglas-Peucker): every point dropped that lies within `eps` px of the line kept. Pure.
static func simplify(pts: PackedVector2Array, eps: float) -> PackedVector2Array:
	if pts.size() < 3 or eps <= 0.0:
		return pts
	var keep: Array[bool] = []
	keep.resize(pts.size())
	keep.fill(false)
	keep[0] = true
	keep[pts.size() - 1] = true
	var stack: Array[Vector2i] = [Vector2i(0, pts.size() - 1)]
	while not stack.is_empty():
		var se: Vector2i = stack.pop_back()
		var far: float = 0.0
		var at: int = -1
		for i in range(se.x + 1, se.y):
			var d: float = pts[i].distance_to(Geometry2D.get_closest_point_to_segment(pts[i], pts[se.x], pts[se.y]))
			if d > far:
				far = d
				at = i
		if at >= 0 and far > eps:
			keep[at] = true
			stack.append(Vector2i(se.x, at))
			stack.append(Vector2i(at, se.y))
	var out := PackedVector2Array()
	for i in pts.size():
		if keep[i]:
			out.append(pts[i])
	return out


## Polyline `pts` with every loop cut out: where a later segment crosses an earlier one, the points between go and the
## line runs through the crossing. Pure.
static func unloop(pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	var i: int = 0
	while i < out.size() - 3:
		var cut: bool = false
		for j in range(out.size() - 2, i + 1, -1):
			var x: Variant = Geometry2D.segment_intersects_segment(out[i], out[i + 1], out[j], out[j + 1])
			if x != null:
				var nw := PackedVector2Array()
				for q in i + 1:
					nw.append(out[q])
				nw.append(x)
				for q in range(j + 1, out.size()):
					nw.append(out[q])
				out = nw
				cut = true
				break
		if not cut:
			i += 1
	return out


## RS1b pass 3: scale `k` of the ellipse c + a cos t + b sin t shrunk by `hero_ring_shrink` steps until its stroke
## (`pad` px either side) keeps clear of every reserved rect, never below `stop_ring_min_px` across its smaller axis.
func clear_k(c: Vector2, a: Vector2, b: Vector2, k: float, pad: float) -> float:
	var floor_k: float = minf(k, look.stop_ring_min_px * 0.5 / maxf(1.0, minf(a.length(), b.length())))
	var step: float = clampf(look.hero_ring_shrink, 0.5, 0.99)
	var kk: float = k
	while kk > floor_k and ellipse_hits(c, a * kk, b * kk, pad, reserved):
		kk *= step
	return maxf(kk, floor_k)


## RS1b pass 3: whether the ellipse c + a cos t + b sin t, its stroke `pad` px either side, touches any of `rects`.
## Pure.
static func ellipse_hits(c: Vector2, a: Vector2, b: Vector2, pad: float, rects: Array[Rect2]) -> bool:
	const N := 64
	for i in N:
		var t: float = TAU * float(i) / float(N)
		var p: Vector2 = c + a * cos(t) + b * sin(t)
		for r in rects:
			if r.grow(pad).has_point(p):
				return true
	return false


## RS1b pass 2: how far ring `r`'s ellipse (c + a cos t + b sin t) reaches from its centre along unit `u` (px).
static func radial(r: Dictionary, u: Vector2) -> float:
	var basis := Transform2D(Vector2(r["a"]), Vector2(r["b"]), Vector2.ZERO)
	if absf(basis.determinant()) < 0.0001:
		return 0.0
	var q: Vector2 = basis.affine_inverse().basis_xform(u)
	return 1.0 / maxf(q.length(), 0.0001)


## RS1b pass 2: every ring's box (layer px, its wax and shadow included), by ring key.
func ring_boxes() -> Dictionary:
	var out: Dictionary = {}
	for rg in pencil_rings():
		var bb := Rect2(Vector2(rg["c"]), Vector2.ZERO)
		for q: Vector2 in rg["pts"]:
			bb = bb.expand(q)
		out[String(rg["key"])] = bb.grow(GreasePencilMark.stroke_width(bool(rg["hero"])) * 0.5 * float(rg.get("w_k", 1.0)) + look.pencil_ring_halo_px)
	return out


## Critic r5: ground lot quad `g` (four corners in order round it) as [centre, half edge a, half edge b]: the axes of
## its inscribed ellipse in the camera's perspective. Pure.
static func ground_axes(g: PackedVector2Array) -> Array[Vector2]:
	var c: Vector2 = (g[0] + g[1] + g[2] + g[3]) * 0.25
	return [c, (g[1] - g[0] + g[2] - g[3]) * 0.25, (g[3] - g[0] + g[2] - g[1]) * 0.25]


## Critic r5: the scale of the ellipse c + a cos t + b sin t that holds every corner of `box` with `pad` px to spare
## (1 = the inscribed ellipse). Pure.
static func ring_k(c: Vector2, a: Vector2, b: Vector2, box: Rect2, pad: float) -> float:
	var inv: Transform2D = Transform2D(a, b, c).affine_inverse()
	var k: float = 0.0
	for q in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		k = maxf(k, (inv * Vector2(q)).length())
	return k + pad / maxf(1.0, minf(a.length(), b.length()))


## Critic r3: radii `radii` round `c` grown (same shape) so the ellipse holds every corner of `box` with `pad` px to
## spare inside its stroke. Pure.
static func enclose(c: Vector2, radii: Vector2, box: Rect2, pad: float) -> Vector2:
	var k: float = 1.0
	var r := Vector2(maxf(radii.x - pad, 1.0), maxf(radii.y - pad, 1.0))
	for q in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		var d: Vector2 = (Vector2(q) - c) / r
		k = maxf(k, d.length())
	return radii if k <= 1.0 else r * k + Vector2(pad, pad)


## The falls-back arrow of `falls` entry `f` (layer px, in writing order): the shaft from the fallen stop to our HQ,
## bent to one side, then the head's two flicks. Laid by RaidLookSkin in the kit's wax.
func falls_back_strokes(f: Dictionary) -> Array[PackedVector2Array]:
	var a: Vector2 = f["from"]
	var b: Vector2 = f["to"]
	var mid: Vector2 = _falls_mid(a, b)
	var d: Vector2 = (b - mid).normalized() if b != mid else Vector2.RIGHT
	var h: float = look.falls_back_head_px
	return [PackedVector2Array([a, mid, b]), PackedVector2Array([b - d * h + d.orthogonal() * h * 0.6, b, b - d * h - d.orthogonal() * h * 0.6])]


func _falls_mid(a: Vector2, b: Vector2) -> Vector2:
	return (a + b) * 0.5 + (b - a).orthogonal() * look.falls_back_bend


## The pencil words on the city (layer px): [{key, text, c (the word's centre)}]: "retake: tier easier" left of each lost
## site's ring, "<CS> falls back" beside each falls-back arrow's bend. Laid by RaidLookSkin in the kit's wax.
func pencil_words() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var px: int = look.map_pencil_px
	for s in stops:
		if bool(s["on"]) and String(s["state"]) == RaidStopMarks.TAKEN:
			var word: String = tr("retake: tier easier")
			var half: float = PencilSet.word_size(word, px).x * 0.5
			out.append({"key": "retake_%s" % String(s["id"]), "text": word,
				"c": Vector2(s["c"]) - Vector2(float(s["r_px"]) + look.stop_chip_lift + half, 0.0)})  # left of the ring
	for i in falls.size():
		var f: Dictionary = falls[i]
		var a: Vector2 = f["from"]
		var b: Vector2 = f["to"]
		var word: String = tr("%s falls back") % String(f["cs"])
		var half: float = PencilSet.word_size(word, px).x * 0.5
		var side: Vector2 = (b - a).orthogonal().normalized() if b != a else Vector2.RIGHT
		out.append({"key": "falls_%d" % i, "text": word, "c": _falls_mid(a, b) + side * (half + look.stop_chip_lift)})
	return out


## The size of stop `s`'s label chip (its word at the chip px plus padding).
func label_size(s: Dictionary) -> Vector2:
	var word: String = label_word(s)
	var f: Font = Palette.display()
	return Vector2(f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.stop_chip_px).x, f.get_ascent(look.stop_chip_px)) + look.stop_chip_pad * 2.0


## Critic r1 (raid_08 / raid_10): every stop's chip centre, laid in route order so no chip overlaps an earlier one or
## an earlier stop's mark (its ring, and the site sticker the moments put on it: `stop_mark_keep` round its anchor) or a
## wax word of the layer's.
## A chip that would overlap moves to the first clear spot of a fixed list: sideways by `stop_chip_gap` steps (right,
## then left, `stop_chip_nudge_steps` each), then under its ring; every spot kept inside the board (the free window).
## No clear spot: it keeps its place.
func label_centres() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var taken: Array[Rect2] = chip_avoid.duplicate()
	# RS1b pass 2: the reserved screen rects (banner, CORE, work order, crew stickers ...) and, on a compact graph, every
	# stop's ring are kept clear too
	taken.append_array(reserved)
	var boxes: Dictionary = ring_boxes() if compact_rings else {}
	for kb in boxes:
		taken.append(boxes[kb])
	# the wax words laid beside the stops ("retake: tier easier", "<CS> falls back") are kept clear too
	for w in pencil_words():
		var ws: Vector2 = PencilSet.word_size(String(w["text"]), look.map_pencil_px)
		taken.append(Rect2(Vector2(w["c"]) - ws * 0.5, ws))
	# critic r3: the stop fought's slot diamonds and the ring grown round them are kept clear (its chip goes beside or
	# above the ring)
	var ring_box: Rect2 = _cur_ring_box()
	if ring_box.has_area():
		taken.append(ring_box)
	for ln in lanes:
		taken.append(lane_chip_rect(ln).grow(look.stop_chip_gap * 0.5))
	for s in stops:
		if not chip_shown(s):
			# RS1b pass 5: a stop without a chip on the compact plan keeps only its mark clear
			out.append(Vector2(s["anchor"]))
			if bool(s["on"]):
				taken.append(Rect2(Vector2(s["anchor"]) - look.stop_mark_keep, look.stop_mark_keep * 2.0))
			continue
		var sz: Vector2 = label_size(s)
		var base: Vector2 = label_centre(s, sz)
		var pick: Vector2 = base
		if bool(s["on"]):
			var at: Vector2 = s["anchor"]
			var cands: Array[Vector2] = [base]
			if ring_box.has_area() and String(s["state"]) == RaidStopMarks.CUR:
				cands.append(Vector2(ring_box.end.x + look.stop_chip_gap + sz.x * 0.5, ring_box.get_center().y))
				cands.append(Vector2(ring_box.get_center().x, ring_box.position.y - look.stop_chip_gap - sz.y * 0.5))
				cands.append(Vector2(ring_box.position.x - look.stop_chip_gap - sz.x * 0.5, ring_box.get_center().y))
			for k in range(1, look.stop_chip_nudge_steps + 1):
				var dx: float = (sz.x + look.stop_chip_gap) * 0.5 * float(k)
				cands.append(base + Vector2(dx, 0.0))
				cands.append(base - Vector2(dx, 0.0))
			cands.append(at + Vector2(0.0, float(s["r_px"]) + look.stop_chip_lift + sz.y * 0.5))
			if compact_rings:
				# RS1b pass 2: round its own ring's box first, then outward rings of 8 spots (a leader line joins them)
				var own: Rect2 = boxes.get("ring_%s" % String(s["id"]), Rect2(at, Vector2.ZERO))
				var oc: Vector2 = own.get_center()
				var reach: Vector2 = own.size * 0.5 + sz * 0.5 + Vector2.ONE * look.stop_chip_gap
				for step in look.stop_chip_leader_steps + 1:
					for q in 8:
						var dv: Vector2 = Vector2.from_angle(-PI * 0.5 + TAU * float(q) / 8.0)
						cands.append(oc + Vector2(dv.x * reach.x, dv.y * reach.y) + dv * look.stop_chip_leader_step_px * float(step))
			var g: Rect2 = board.grow_individual(-sz.x * 0.5, -sz.y * 0.5, -sz.x * 0.5, -sz.y * 0.5)
			for c in cands:
				var q := Vector2(clampf(c.x, g.position.x, maxf(g.position.x, g.end.x)), clampf(c.y, g.position.y, maxf(g.position.y, g.end.y)))
				if not _hits(Rect2(q - sz * 0.5, sz).grow(look.stop_chip_gap * 0.5), taken):
					pick = q
					break
			taken.append(Rect2(at - look.stop_mark_keep, look.stop_mark_keep * 2.0))
		# critic r1 (reward_13 FIELD SUPPLY): every chip ends inside the board (the free window), its fallback place too
		var gb: Rect2 = board.grow_individual(-sz.x * 0.5, -sz.y * 0.5, -sz.x * 0.5, -sz.y * 0.5)
		pick = Vector2(clampf(pick.x, gb.position.x, maxf(gb.position.x, gb.end.x)), clampf(pick.y, gb.position.y, maxf(gb.position.y, gb.end.y)))
		taken.append(Rect2(pick - sz * 0.5, sz).grow(look.stop_chip_gap * 0.5))
		out.append(pick)
	return out


## Critic r3: the box of the stop fought's pencil ring when it is grown round its slot diamonds (`ring_clear`), its wax
## and shadow included; no area otherwise.
func _cur_ring_box() -> Rect2:
	if not ring_clear.has_area():
		return Rect2()
	for s in stops:
		if String(s["state"]) != RaidStopMarks.CUR:
			continue
		for rg in pencil_rings():
			if String(rg["key"]) == "ring_%s" % String(s["id"]):
				var bb := Rect2(Vector2(rg["c"]), Vector2.ZERO)
				for q: Vector2 in rg["pts"]:
					bb = bb.expand(q)
				return bb.grow(GreasePencilMark.stroke_width(bool(rg["hero"])) * 0.5 + look.pencil_ring_halo_px)
	return Rect2()


## Critic r4: lane chip `ln`'s rect (layer px): the letter then one icon and "xN" per unit kind, its near edge
## `lane_chip_out_px` out from the lane's entry along `out`.
func lane_chip_rect(ln: Dictionary) -> Rect2:
	var sz: Vector2 = lane_chip_size(ln)
	var out: Vector2 = ln["out"]
	if ln.get("pos") is Vector2:
		return Rect2(Vector2(ln["pos"]) - sz * 0.5, sz)
	var c: Vector2 = Vector2(ln["at"]) + out * (look.lane_chip_out_px + (absf(out.x) * sz.x + absf(out.y) * sz.y) * 0.5)
	return Rect2(c - sz * 0.5, sz)


## The size of lane chip `ln` (its letter, then per unit kind an icon and "xN", padded).
func lane_chip_size(ln: Dictionary) -> Vector2:
	var f: Font = Palette.display()
	var px: int = look.lane_chip_px
	var w: float = f.get_string_size(String(ln["letter"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	for u in ln["units"]:
		w += look.lane_chip_gap + look.lane_chip_icon_r * 2.0 * look.lane_chip_icon_ring_k + f.get_string_size("x%d" % int(u["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Vector2(w, maxf(f.get_ascent(px), look.lane_chip_icon_r * 2.0)) + look.lane_chip_pad * 2.0


func _lane_chip(ln: Dictionary) -> void:
	var r: Rect2 = lane_chip_rect(ln)
	var f: Font = Palette.display()
	var px: int = look.lane_chip_px
	# critic r7 (judge: anchor the chips to their entry roads): a short leader from the lane's entry to the chip's near edge
	var at: Vector2 = ln["at"]
	var to: Vector2 = Vector2(clampf(at.x, r.position.x, r.end.x), clampf(at.y, r.position.y, r.end.y))
	if look.lane_chip_leader_px > 0.0 and at.distance_to(to) > 1.0 and not drag_on:
		draw_line(at, to, Palette.INK, look.lane_chip_leader_px + 2.0)
		draw_line(at, to, look.lane_chip_edge, look.lane_chip_leader_px)
		draw_circle(at, look.lane_chip_entry_r + 1.5, Palette.INK)
		draw_circle(at, look.lane_chip_entry_r, look.lane_chip_edge)
	draw_rect(r.grow(1.5), look.lane_chip_edge)
	draw_rect(r, look.lane_chip_fill)
	var base: float = r.get_center().y + f.get_ascent(px) * 0.5 - f.get_descent(px) * 0.5
	var x: float = r.position.x + look.lane_chip_pad.x
	draw_string(f, Vector2(x, base), String(ln["letter"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, look.lane_chip_letter)
	x += f.get_string_size(String(ln["letter"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	for u in ln["units"]:
		# RS1b pass 8 (judge raid_ig11: "A / B letters half covered by their icon box"): the icon's ring keeps clear
		var half: float = look.lane_chip_icon_r * look.lane_chip_icon_ring_k
		x += look.lane_chip_gap
		RaidVehicle.draw(self, Vector2(x + half, r.get_center().y), look.lane_chip_icon_r,
			RaidLookMarks.unit_type(look, String(u["k"])), corp_id)
		x += half * 2.0
		var t: String = "x%d" % int(u["n"])
		draw_string(f, Vector2(x, base), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, look.lane_chip_ink)
		x += f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


static func _hits(r: Rect2, taken: Array[Rect2]) -> bool:
	for t in taken:
		if r.intersects(t):
			return true
	return false


## RS1b pass 5 (raid_ig8: "cut map labels to TARGET, next stop, HOME"): the plan step of a compact raid.
func compact_plan() -> bool:
	return compact_rings and name_stops


## RS1b pass 5: whether stop `s` carries a chip. On a compact raid's plan only the stop fought (TARGET) and the next
## stop still to come that is not our HQ (THEN) do: our HQ's END . HQ chip goes (the parked OUR HQ glyph says it), and
## so do the fallen stops' and the later stops' chips. Elsewhere every stop does.
func chip_shown(s: Dictionary) -> bool:
	if not compact_plan():
		# CO2 (A-210, no duplicate labels): in the plan step the stop banner's ribbon names TARGET / THEN / END HQ, so a
		# non-compact plan's map drops its role chips too (as the compact case below); the stamped FELL / HELD stay
		if name_stops and look.route_ribbon_on:
			return RaidStopMarks.label(s) in [RaidStopMarks.FELL, RaidStopMarks.HELD]
		return true
	# RS1b pass 8 (judge raid_ig11): the stop banner's ribbon names TARGET / THEN / END HQ; the map carries no second set
	if look.route_ribbon_on:
		return false
	if bool(s["hq"]):
		return false
	var st: String = String(s["state"])
	if st == RaidStopMarks.CUR:
		return true
	if st != RaidStopMarks.NEXT:
		return false
	for o in stops:
		if String(o["state"]) == RaidStopMarks.NEXT and not bool(o["hq"]):
			return int(o["i"]) == int(s["i"])
	return false


## RS1b pass 5: stop `s`'s pencil ink (RaidStopMarks.pencil_ink); on a compact raid's plan the stop fought takes the
## TARGET's ink whatever its place on the route (at stop 2 the stop fought is the route's THEN).
func ring_ink(s: Dictionary) -> int:
	var ink: int = RaidStopMarks.pencil_ink(s)
	if ink >= 0 and compact_plan() and String(s["state"]) == RaidStopMarks.CUR:
		return GreasePencilMark.Ink.THREAT
	return ink


## Stop `s`'s chip word: its role or state word; in the plan step (`name_stops`) the stop fought and the stops still
## to come (not our HQ) carry their site id after it, as B5's "TARGET A3" / "THEN C1".
func label_word(s: Dictionary) -> String:
	if compact_plan():
		# RS1b pass 5: the stop fought is the TARGET (named); the next stop is THEN alone (the banner names it)
		if String(s["state"]) == RaidStopMarks.CUR:
			return tr(String(WORDS[RaidStopMarks.TARGET])) + " " + String(s["id"])
		return tr(String(WORDS[RaidStopMarks.THEN]))
	var id: String = RaidStopMarks.label(s)
	var word: String = tr(String(WORDS.get(id, id.to_upper())))
	if name_stops and not bool(s["hq"]) and String(s["state"]) in [RaidStopMarks.CUR, RaidStopMarks.NEXT]:
		word += " " + String(s["id"])
	return word


func _label(s: Dictionary, top: Vector2) -> void:
	var id: String = RaidStopMarks.TARGET if compact_plan() and String(s["state"]) == RaidStopMarks.CUR else RaidStopMarks.label(s)
	var word: String = label_word(s)
	var f: Font = Palette.display()
	var px: int = look.stop_chip_px
	var tw: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var sz: Vector2 = label_size(s)
	var on: bool = bool(s["on"])
	var stamped: bool = id == RaidStopMarks.FELL or id == RaidStopMarks.HELD
	var k: float = (1.0 + (1.0 - land) * 0.6) if stamped else 1.0
	if stamped and land <= 0.0:
		return
	var off: bool = String(s["state"]) == RaidStopMarks.CALLED_OFF
	draw_set_transform(top, 0.0, Vector2(k, k))
	var r := Rect2(-sz * 0.5, sz)
	draw_rect(r.grow(2.0), Palette.INK)
	draw_rect(r, look.route_off_ink if off else look.stop_chip_fills.get(id, Palette.TEXT_HI))
	draw_string(f, Vector2(-tw * 0.5, sz.y * 0.5 - look.stop_chip_pad.y - f.get_descent(px) * 0.5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		Palette.INK if off else look.stop_chip_inks.get(id, Palette.INK))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not on:
		_pointer(top, sz, s["c"])


## Where stop `s`'s label chip of size `sz` sits (layer px): over its ring, or under it when over would reach into the
## top band build's banner and verdicts take (`stop_label_top_clear`); an off-board stop's pin kept inside the board.
func label_centre(s: Dictionary, sz: Vector2) -> Vector2:
	var at: Vector2 = s["anchor"]
	var lift: float = float(s["r_px"]) + look.stop_chip_lift + sz.y * 0.5
	if bool(s["on"]):
		var over: Vector2 = at - Vector2(0.0, lift)
		# SC4c: never down into the bottom strip (the chip lifts to stay `stop_label_bottom_clear` over the window's foot)
		over.y = minf(over.y, board.end.y - look.stop_label_bottom_clear - sz.y * 0.5)
		if over.y - sz.y * 0.5 >= board.position.y + look.stop_label_top_clear:
			return over
		return at + Vector2(float(s["r_px"]) + look.stop_chip_lift + sz.x * 0.5, 0.0)  # beside the ring, clear of the banner
	var g: Rect2 = board.grow_individual(-sz.x * 0.5, -sz.y * 0.5, -sz.x * 0.5, -sz.y * 0.5)
	return Vector2(clampf(at.x, g.position.x, g.end.x), clampf(at.y, g.position.y, g.end.y))


## The pointer from an edge-pinned label toward its stop (`to`: where it projects; INF = nowhere on this camera).
func _pointer(at: Vector2, sz: Vector2, to: Vector2) -> void:
	if to == Vector2.INF:
		return
	var d: Vector2 = (to - at).normalized() if to != at else Vector2.DOWN
	var base: Vector2 = at + d * (sz.length() * 0.5)
	var h: float = look.stop_pointer_px
	draw_colored_polygon(PackedVector2Array([base + d * h, base + d.orthogonal() * h * 0.6, base - d.orthogonal() * h * 0.6]), look.route_dot_ink)

