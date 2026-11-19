class_name RaidNoirTags
extends Control
## A-196 raid noir stage (integration): the noir planning layer's node tags over the stage picture (the N5 concept's
## compact "C2 . TARGET . STASH 0/1"): per node building a short leader from its roof to a glass chip in its role's
## ink, and per crew member stashed there a round badge with their initial and "<CALLSIGN> STASHED". View only: the
## raid view fills `tags` (Call Down) from the stage's node tops projected through the seated camera and the
## campaign's stations; it never changes state.

## [{at: Vector2 (picture px, the roof's centre), text, ink, crew: PackedStringArray (callsigns)}].
## The shared label layout, by path (the class cache is regenerated only by the editor).
const _LabelLayout := preload("res://scripts/ui/raid/noir/raid_label_layout.gd")

var tags: Array[Dictionary] = []
## A-196 blend: the placement cells' bounds (picture px) the tags keep clear of.
var avoid: Array[Rect2] = []
## A-203 pass 4: the rect the chips stay inside (picture px; no area = the whole picture), and the briefing's threat:
## the corp's route from its end to our HQ (picture px), drawn dashed with arrowheads in `threat_ink`.
var safe: Rect2 = Rect2()
var threat: PackedVector2Array = PackedVector2Array()
var threat_ink: Color = Palette.WHITE_HOT
## The tags' rects laid this draw (picture px; the execution overlay keeps clear of them), and the briefing's corp
## plate {at, name, ink} (empty = none).
var placed: Array[Rect2] = []
var corp_plate: Dictionary = {}
## Pass 7: the zone ring on screen (holoboard only): the stop labels lay outside it.
var zone: PackedVector2Array = PackedVector2Array()
## Pass 7: the execution overlay's unit and device boxes (its last draw, in this layer's px): the stop labels keep
## clear of them (the boxes are the fight; a label never covers one).
var live_avoid: Array[Rect2] = []
## Pass 8: the held piece's card on the pointer (Rect2() = none): no label lays under it.
var held_avoid: Rect2 = Rect2()
var look: RaidNoirStageLook = RaidNoirStageLook.shared()
## RV5 (A-211, set by the view): the v5 planning board's marks instead of the tags: the route legs [{pts, ink}] along the
## streets and the stop pins [{at (the road point), mark, ink}], `rv5_pin_px` across, `rv5_lift_px` above the road on a
## thin stem. No map stop tags (the HUD strip names the stops), no rings.
var rv5: bool = false
var rv5_legs: Array = []
var rv5_pins: Array = []
var rv5_pin_px: float = 30.0
var rv5_lift_px: float = 20.0
var rv5_leg_px: float = 3.0
## CO2-b5 (the execution): a stop's words show only on the stop being fought (its tag's `active`) and on the stop the
## pointer is over (within `hover_px` of its marker); the markers stay for every stop.
var focus_only: bool = false
var hover_px: float = 34.0
var _hover_id: String = ""


func _init() -> void:
	name = "RaidNoirTags"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if focus_only and event is InputEventMouseMotion and is_visible_in_tree():
		var h: String = _hovered_id()
		if h != _hover_id:
			_hover_id = h
			queue_redraw()


## The id of the stop whose marker the pointer is within `hover_px` of ("" = none).
func _hovered_id() -> String:
	var m: Vector2 = get_local_mouse_position()
	var best: String = ""
	var bd: float = hover_px
	for t: Dictionary in tags:
		var a: Vector2 = t["at"]
		if a != Vector2.INF and a.distance_to(m) < bd:
			bd = a.distance_to(m)
			best = String(t.get("id", ""))
	return best


## The corp's route to our HQ: dashes over a dark edge, an arrowhead every so often pointing the way.
func _threat() -> void:
	var acc: float = 0.0
	for i in range(1, threat.size()):
		var a: Vector2 = threat[i - 1]
		var b: Vector2 = threat[i]
		if a == Vector2.INF or b == Vector2.INF:
			continue
		var L: float = a.distance_to(b)
		var d: Vector2 = (b - a) / maxf(L, 0.001)
		# pass 7: one continuous dash pattern along the whole path (the phase carries across the joints)
		var t: float = -fmod(acc, 23.0)
		while t < L:
			var t0: float = maxf(t, 0.0)
			var e: float = minf(t + 14.0, L)
			if e > t0:
				draw_line(a + d * t0, a + d * e, Color(Palette.NET_BG_OUTER, 0.85), 9.0)
				draw_line(a + d * t0, a + d * e, threat_ink, 4.5)
			t += 23.0
		acc += L
		if L > 60.0:
			var m: Vector2 = a + d * L * 0.5
			var o: Vector2 = d.orthogonal()
			draw_colored_polygon(PackedVector2Array([m + d * 16.0, m - d * 10.0 + o * 13.0, m - d * 10.0 - o * 13.0]), threat_ink)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var mono: Font = load(Palette.FONT_MONO) as Font
	if mono != null:
		font = mono
	var fs: int = look.tag_px
	if rv5:
		_draw_rv5()
		return
	if threat.size() > 1:
		_threat()
	# A-203 pass 5: one layout pass (RaidLabelLayout): the tags in priority order (the stop fought first, then the
	# others, ids breaking ties) against the zone's marks and the HUD's panels; a tag that cannot be placed is dropped
	var lay: _LabelLayout = _LabelLayout.new()
	lay.setup(safe, avoid)
	lay.keep_out = zone
	lay.taken.append_array(live_avoid)
	if held_avoid.has_area():
		lay.taken.append(held_avoid)
	if not corp_plate.is_empty():
		lay.taken.append(_corp_plate_rect().grow(6.0))
	placed = []
	var order: Array = []
	for t0: Dictionary in tags:
		var tc: Dictionary = t0.duplicate()
		# pass 7: on the briefing the stop markers sit on the dashed raid path itself (the nearest point of it within
		# `marker_snap_px`), so the path and its stops read as one line
		var a0: Vector2 = tc["at"]
		if threat.size() > 1 and a0 != Vector2.INF and not bool(tc.get("held_in", false)):
			var best: Vector2 = a0
			var bd: float = look.marker_snap_px
			for i in range(1, threat.size()):
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(a0, threat[i - 1], threat[i])
				if q.distance_to(a0) < bd:
					bd = q.distance_to(a0)
					best = q
			tc["at"] = best
		order.append(tc)
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a.get("prio", 1))
		var pb: int = int(b.get("prio", 1))
		return pa < pb if pa != pb else String(a.get("id", "")) < String(b.get("id", "")))
	# pass 6: the endpoint markers first (a reticle on the target, a flag on THEN, a heart on our HQ, a cross on a fallen
	# stop) on the path itself; they are never dropped, and the labels lay round them
	var cen := Vector2.ZERO
	var nc: int = 0
	for t: Dictionary in order:
		var at0: Vector2 = t["at"]
		if at0 == Vector2.INF:
			continue
		cen += at0
		nc += 1
		# a stop held at the frame's edge (off screen) keeps its marker there, ringed, pointing the way
		lay.taken.append(_marker(at0, String(t.get("mark", "")), t["ink"]))
		if bool(t.get("held_in", false)):
			draw_arc(at0, look.marker_r + 7.0, 0.0, TAU, 28, Color(t["ink"], 0.6), 1.5, true)
	cen = cen / float(nc) if nc > 0 else safe.get_center()
	for t: Dictionary in order:
		var at: Vector2 = t["at"]
		if at == Vector2.INF:
			continue
		if focus_only and not bool(t.get("active", false)) and String(t.get("id", "")) != _hover_id:
			continue
		var ink: Color = t["ink"]
		var text: String = String(t["text"])
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + look.tag_pad * 2.0
		var crew: PackedStringArray = t.get("crew", PackedStringArray())
		var crew_h: float = crew.size() * (look.badge_r * 2.0 + look.tag_pad)
		var crew_w: float = 0.0
		for cs in crew:
			crew_w = maxf(crew_w, look.badge_r * 2.0 + look.tag_pad * 3.0 + font.get_string_size(tr("%s STASHED") % cs.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, look.badge_px).x)
		var sz := Vector2(maxf(w, crew_w), fs * 1.6 + crew_h + (look.tag_pad if crew.size() > 0 else 0.0))
		# the candidates nearest first, and within a ring the side facing away from the route's centre first, so the
		# stops' labels spread along the route instead of stacking on one side
		var cands: Array[Rect2] = _LabelLayout.around(at, sz, Vector2(absf(look.tag_offset.x) * 0.6, absf(look.tag_offset.y) * 0.6), look.tag_rings, 24.0)
		var away: Vector2 = (at - cen).normalized() if at.distance_to(cen) > 1.0 else Vector2(1.0, -1.0).normalized()
		# pass 8: a label anchors to its own marker; two stops whose markers sit close put their labels on opposite
		# sides (only the half-plane facing away from the nearest other marker is a candidate)
		var pair: bool = false
		var near_d: float = look.marker_pair_px
		for t2: Dictionary in order:
			var o2: Vector2 = t2["at"]
			if String(t2.get("id", "")) != String(t.get("id", "")) and o2 != Vector2.INF and o2.distance_to(at) < near_d and o2.distance_to(at) > 0.5:
				near_d = o2.distance_to(at)
				away = (at - o2).normalized()
				pair = true
		var own: Dictionary = {}
		for ci0 in cands.size():
			if pair and (cands[ci0].get_center() - at).normalized().dot(away) < -0.2:
				continue
			# and the label is its own marker's: no other stop's marker lies nearer to it
			var cq: Rect2 = cands[ci0]
			var od: float = at.distance_to(at.clamp(cq.position, cq.end))
			# pass 9: a leader no longer than `tag_max_lead_px` (a label far from its stop is dropped, not strung out)
			if od > look.tag_max_lead_px:
				continue
			var mine: bool = true
			for t3: Dictionary in order:
				var o3: Vector2 = t3["at"]
				if String(t3.get("id", "")) != String(t.get("id", "")) and o3 != Vector2.INF and o3.distance_to(o3.clamp(cq.position, cq.end)) < od - 4.0:
					mine = false
					break
			if mine:
				own[ci0] = true
		var keyed: Array = []
		for ci in cands.size():
			if not own.has(ci):
				continue
			keyed.append([ci / 6, -(cands[ci].get_center() - at).normalized().dot(away), ci])
		keyed.sort_custom(func(x: Array, y: Array) -> bool:
			if x[0] != y[0]:
				return x[0] < y[0]
			if not is_equal_approx(x[1], y[1]):
				return x[1] < y[1]
			return x[2] < y[2])
		var ordered: Array[Rect2] = []
		for kq in keyed:
			ordered.append(cands[int(kq[2])])
		var box: Rect2 = lay.place(ordered, 6.0)
		if not box.has_area():
			continue
		placed.append(box)
		var r := Rect2(box.position, Vector2(w, fs * 1.6))
		var lead: Vector2 = Vector2(clampf(at.x, r.position.x, r.end.x), r.end.y if at.y > r.end.y else (r.position.y if at.y < r.position.y else r.get_center().y))
		var from: Vector2 = at + (lead - at).normalized() * (look.marker_r + 3.0)
		if at.distance_to(lead) > look.marker_r + 3.0:
			draw_line(from, lead, Color(ink, look.tag_leader_alpha), look.tag_leader_px, true)
		draw_rect(r, Color(Palette.NOIR_SKY, 0.92))
		draw_rect(r, ink, false, look.tag_edge_px)
		draw_string(font, Vector2(r.position.x + look.tag_pad, r.get_center().y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		var by: float = r.end.y + look.badge_r + look.tag_pad
		for cs in crew:
			var bc := Vector2(r.position.x + look.badge_r, by)
			draw_circle(bc, look.badge_r + look.tag_edge_px, Palette.NOIR_NODE_CYAN)
			draw_circle(bc, look.badge_r, Palette.NOIR_SKY)
			var ini: String = cs.left(1).to_upper()
			var iw: float = font.get_string_size(ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, bc + Vector2(-iw * 0.5, fs * 0.36), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.TEXT_HI)
			var word: String = tr("%s STASHED") % cs.to_upper()  # TR
			var ww: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.badge_px).x
			var wr := Rect2(bc + Vector2(look.badge_r + look.tag_pad, -look.badge_px * 0.75), Vector2(ww + look.tag_pad * 2.0, look.badge_px * 1.5))
			draw_rect(wr, Color(Palette.NOIR_SKY, 0.92))
			draw_rect(wr, Palette.NOIR_NODE_CYAN, false, 1.0)
			draw_string(font, Vector2(wr.position.x + look.tag_pad, wr.get_center().y + look.badge_px * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.badge_px, Palette.NOIR_NODE_CYAN)
			by += look.badge_r * 2.0 + look.tag_pad
	if not corp_plate.is_empty():
		_corp_plate(font)


## RV5: the legs (a dark under-stroke, then the stop colour) and the pins (stem from the road point, the marker lifted).
func _draw_rv5() -> void:
	placed = []
	for lg: Dictionary in rv5_legs:
		var pts: PackedVector2Array = lg["pts"]
		draw_polyline(pts, Color(Palette.NOIR_SKY, 0.8), rv5_leg_px + 3.0, true)
		draw_polyline(pts, lg["ink"], rv5_leg_px, true)
	for pn: Dictionary in rv5_pins:
		var at: Vector2 = pn["at"]
		var top: Vector2 = at - Vector2(0.0, rv5_lift_px)
		draw_line(at, top, Color(pn["ink"], 0.9), 1.5, true)
		draw_circle(at, 2.5, pn["ink"])
		placed.append(_marker(top, String(pn["mark"]), pn["ink"], rv5_pin_px * 0.5 - 3.0, false))


## Pass 6: a stop's endpoint marker at `at` on the route (`mark`: target = a reticle, then = a flag, hq = a heart,
## fell = a cross, else a ring), in `ink` on a dark disc; returns the rect it covers.
func _marker(at: Vector2, mark: String, ink: Color, radius: float = -1.0, rings: bool = true) -> Rect2:
	var r: float = look.marker_r if radius <= 0.0 else radius
	draw_circle(at, r + 3.0, Palette.NOIR_SKY)
	draw_arc(at, r + 3.0, 0.0, TAU, 28, ink, 2.0, true)
	match mark:
		RaidStopMarks.TARGET:
			draw_arc(at, r * 0.6, 0.0, TAU, 24, ink, 2.5, true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(at + d * r * 0.25, at + d * r * 0.95, ink, 2.5, true)
		RaidStopMarks.THEN:
			draw_line(at + Vector2(-r * 0.35, r * 0.75), at + Vector2(-r * 0.35, -r * 0.75), ink, 2.5, true)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.35, -r * 0.75), at + Vector2(r * 0.7, -r * 0.4),
				at + Vector2(-r * 0.35, -r * 0.05)]), ink)
		"hq":
			# pass 11: our HQ ringed in the Cell's pink (the route's end, home); RV5: no rings (A-210)
			if rings:
				draw_arc(at, r + 9.0, 0.0, TAU, 32, Palette.CELL_PINK, 3.0, true)
				draw_arc(at, r + 14.0, 0.0, TAU, 32, Color(Palette.CELL_PINK, 0.35), 2.0, true)
			var h: float = r * 0.42
			draw_circle(at + Vector2(-h, -h * 0.5), h, ink)
			draw_circle(at + Vector2(h, -h * 0.5), h, ink)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-h * 1.95, -h * 0.25), at + Vector2(h * 1.95, -h * 0.25),
				at + Vector2(0.0, h * 1.9)]), ink)
		"fell":
			draw_line(at + Vector2(-r, -r) * 0.55, at + Vector2(r, r) * 0.55, ink, 3.0, true)
			draw_line(at + Vector2(r, -r) * 0.55, at + Vector2(-r, r) * 0.55, ink, 3.0, true)
		_:
			draw_arc(at, r * 0.45, 0.0, TAU, 20, ink, 2.5, true)
	var rr: float = r + (16.0 if mark == "hq" and rings else 3.0)
	return Rect2(at - Vector2(rr, rr), Vector2(rr, rr) * 2.0)


const CORP_PX: int = 30
## The corp seal's initial (type px).
const CORP_SEAL_PX: int = 24
const CORP_SEAL_R: float = 20.0


## The rect the briefing's corp billing plate covers.
func _corp_plate_rect() -> Rect2:
	var w: float = Palette.display().get_string_size(String(corp_plate["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, CORP_PX).x
	return Rect2(corp_plate["at"], Vector2(w + CORP_SEAL_R * 2.0 + 30.0, CORP_SEAL_R * 2.0 + 14.0))


## The briefing's corp billing: the raiding corp's seal (its initial in a double ring, the intel card's mark) and its
## name on a plate under the RAID INCOMING sticker.
func _corp_plate(font: Font) -> void:
	var disp: Font = Palette.display()
	var ink: Color = corp_plate["ink"]
	var nm: String = String(corp_plate["name"])
	var px: int = CORP_PX
	var sr: float = CORP_SEAL_R
	var r: Rect2 = _corp_plate_rect()
	draw_rect(r.grow(2.0), Palette.INK)
	draw_rect(r, Color(Palette.NOIR_SKY, 0.95))
	draw_rect(r, ink, false, 2.5)
	var sc := Vector2(r.position.x + 10.0 + sr, r.get_center().y)
	draw_arc(sc, sr, 0.0, TAU, 32, ink, 2.5, true)
	draw_arc(sc, sr * 0.78, 0.0, TAU, 32, ink, 1.2, true)
	var ini: String = nm.left(1)
	var iw: float = disp.get_string_size(ini, HORIZONTAL_ALIGNMENT_LEFT, -1, CORP_SEAL_PX).x
	draw_string(disp, sc + Vector2(-iw * 0.5, 9.0), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, CORP_SEAL_PX, ink)
	draw_string(disp, Vector2(sc.x + sr + 10.0, r.get_center().y + px * 0.36), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
