class_name RaidFeedLayer
extends Control
## A-203 execution overlay (raid_drone feed_spec, RaidNoirStageLook "Drone feed"), on the city view (the full feed:
## REC HUD, frame brackets, track key; the picture graded by raid_feed.gdshader) and adapted on the holoboard (the
## boxes, tracers, event pops and verdict without the feed HUD). Everything it shows comes from the round's real
## record (BRaidView frames and the round's `ev`): units boxed per group (corp brackets in the hostile ink, a per-type
## tag "T x7  R", one HP segment per member), tracers with their damage chips, device events only where the sim
## logged them (a pop with no shooter at a device's cell, a barricade's hp reaching 0), and the HELD / LOST beat once
## at the stop's end. View only.

## The shared label layout, by path (the class cache is regenerated only by the editor).
const _LabelLayout := preload("res://scripts/ui/raid/noir/raid_label_layout.gd")

var view: BRaidView = null
## The city feed's share (0 = the holoboard, 1 = the city view's feed).
var feed_k: float = 0.0
var look: RaidNoirStageLook = RaidNoirStageLook.shared()
## The verdict beat: its words ("" = none), the subline, held (true) or lost, and its clock (s since it slammed).
var verdict: String = ""
var verdict_sub: String = ""
var verdict_held: bool = false
var verdict_t: float = 0.0
## Sub-tick progress between this frame and the next (0..1), so units move along their paths while playing.
var tick_u: float = 0.0
## The verdict band's centre y (this layer's px; INF = the default height): over the zone, clear of the core and post.
var verdict_y: float = INF
## The damage chips laid this draw (staggered so they never pile up).
var _chips: Array[Rect2] = []
## The shared label layout for this draw (the tags' and the zone's rects taken first).
var _lay: _LabelLayout = null
## The frame's box plates, laid after all boxes are known (_plate while _plates_open queues them).
var _plates_open: bool = false
var _plates: Array = []
var _boxes: Array[Rect2] = []
## Pass 8: true while the verdict beat shows: only the boxes stay (no tags, plates, tracers, chips or event pops).
var _quiet: bool = false
## Pass 9: the lanes' mouths on screen ({at, dir, letter}), drawn as small chevrons on the city feed.
var lane_marks: Array = []
## A-204: the drone feed's HUD (REC line, brackets, track key) shows (off on the live color city unless
## RaidNoirStageLook live_feed_grade).
var hud_on: bool = true
## The zone's boundary (this layer's px) for the city feed.
var zone_pts: PackedVector2Array = PackedVector2Array()
## B5 (sweep 5, HOUSE 3.8: the T / R / A / C boxes and the plates on leader lines read as plain boxes): the foe tags
## ("T x7  R") and the lane mouths' letters are red vinyl word stickers, our crew's callsigns kraft ones (the planning
## board's crew post), laid by the shared layout with no leader; the foe tokens carry their letter on the token itself.
var words: RaidWordStickers = null
var _plate_seen: Dictionary = {}


func _init() -> void:
	name = "RaidFeedLayer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	words = RaidWordStickers.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(words)


## B5: the UiTheme type step a plate lettered at `px` (1080p px) takes as a sticker: the largest step not over it.
static func step_for(px: float) -> int:
	var st: int = UiTheme.STEPS[0]
	for k in UiTheme.STEPS:
		if float(k) <= px:
			st = k
	return st


func _process(delta: float) -> void:
	if verdict != "":
		verdict_t += delta * Motion.speed
	# the stop tags hide under the beat (no stale label ghosts through it)
	if view != null and is_instance_valid(view) and view._noir_tags != null and is_instance_valid(view._noir_tags):
		view._noir_tags.visible = not beat_on() and view.tags_wanted()
	if is_visible_in_tree():
		queue_redraw()


## Pass 9: the lanes on the city feed: at each lane's mouth a small cyan chevron pair pointing in, and its letter.
func _lane_marks(_mono: Font, s: float) -> void:
	var a: float = feed_k
	var L: float = look.lane_mark_px * s
	var ink: Color = Color(Palette.HARM, a)  # CO2-b5: the foe lane mouths are HARM
	for lm: Dictionary in lane_marks:
		var p: Vector2 = lm["at"]
		var d: Vector2 = lm["dir"]
		var o: Vector2 = d.orthogonal()
		for i in 2:
			var tip: Vector2 = p - d * (L * 1.6 + L * 0.9 * i)
			var arm := PackedVector2Array([tip - d * L * 0.7 + o * L * 0.6, tip, tip - d * L * 0.7 - o * L * 0.6])
			draw_polyline(arm, Color(Palette.NET_BG_OUTER, 0.8 * a), 7.0 * s, true)
			draw_polyline(arm, ink, 3.5 * s, true)
		# B5: the lane's letter is a red vinyl sticker (not over the verdict beat)
		if not beat_on() and a > 0.5:
			words.want("lane_%s" % String(lm["letter"]), String(lm["letter"]), p - d * (L * 4.2), VinylSticker.Fill.RED,
				VinylSticker.Stock.GLOSS, step_for(look.device_tag_px * 1.3))


## The corp units' size factor: `exec_city_unit_k` on the city feed, 1 on the holoboard (eased with the feed).
func _unit_k() -> float:
	return lerpf(1.0, look.exec_city_unit_k, feed_k)


func _s() -> float:
	return size.y / 1080.0 if size.y > 0.0 else 1.0


## True while the HELD / LOST beat shows.
func beat_on() -> bool:
	return visible and verdict != "" and (verdict_t < 2.1 or not Motion.animating())


## The hostile ink: the raiding corp's palette color, or the fixed one (RaidNoirStageLook hostile_corp_color).
func hostile() -> Color:
	var corp_on: bool = view.hostile_corp_on() if view != null else look.hostile_corp_color
	if corp_on and view != null and view.raid_corp() != &"":
		return Palette.corp_color(view.raid_corp())
	return look.hostile_fixed


## Every unit's screen point (this layer's px = the view's): units sharing a cell fan out on a ring (`fan_k` unit
## radii), ids in order; with a next frame, moved `u` of the way to their next cell. {id: Vector2}.
static func unit_points(b: BRaidBoard, frame: Dictionary, next: Dictionary, u: float, r: float, fan_k: float) -> Dictionary:
	var out: Dictionary = {}
	var cur: Dictionary = _fan(b, frame, r, fan_k)
	if next.is_empty() or u <= 0.0:
		return cur
	var nx: Dictionary = _fan(b, next, r, fan_k)
	for id in cur:
		out[id] = (cur[id] as Vector2).lerp(nx.get(id, cur[id]), clampf(u, 0.0, 1.0))
	return out


static func _fan(b: BRaidBoard, frame: Dictionary, r: float, fan_k: float) -> Dictionary:
	var by_cell: Dictionary = {}
	for un in frame.get("units", []):
		var c: int = int(un.get("cell", -1))
		if c < 0 or c >= b.centers.size():
			continue
		if not by_cell.has(c):
			by_cell[c] = []
		(by_cell[c] as Array).append(int(un["id"]))
	var out: Dictionary = {}
	var cells: Array = by_cell.keys()
	IdSort.sort_ids(cells)
	for c in cells:
		var ids: Array = by_cell[c]
		IdSort.sort_ids(ids)
		var n: int = ids.size()
		for i in n:
			var p: Vector2 = b.position + b.centers[c]
			if n > 1:
				var rad: float = maxf(r * fan_k * 1.8 * (1.0 + float(n) / 8.0), b._cell_px() * 0.3)
				p += Vector2.from_angle(TAU * float(i) / float(n) - PI * 0.5) * rad * Vector2(1.0, 0.7)
			out[ids[i]] = p
	return out


func _frame() -> Dictionary:
	return view.board.frame if view != null and view.board != null else {}


func _draw() -> void:
	words.begin()
	_plate_seen.clear()
	_draw_feed()
	words.end()


func _draw_feed() -> void:
	if view == null or view.board == null or not is_instance_valid(view.board):
		return
	var b: BRaidBoard = view.board
	var fr: Dictionary = _frame()
	var s: float = _s()
	var mono: Font = load(Palette.FONT_MONO) as Font
	var disp: Font = Palette.display()
	if mono == null:
		mono = get_theme_default_font()
	if feed_k > 0.0 and not fr.is_empty() and hud_on:
		_hud(mono, s, fr)
	_chips = []
	var blocked: Array[Rect2] = []
	if view._noir_tags != null and is_instance_valid(view._noir_tags) and view._noir_tags.visible:
		for t in view._noir_tags.placed:
			blocked.append(Rect2(t.position + view._noir_tex.position, t.size))
	for t2 in b.holo_blocked:
		blocked.append(Rect2(t2.position + b.position, t2.size))
	_lay = _LabelLayout.new()
	_lay.setup(Rect2(Vector2(0, 90.0 * s), size - Vector2(0, 90.0 * s)), blocked)
	if feed_k > 0.0:
		_zone_core(mono, s, true, false)
		_lane_marks(mono, s)
	_plates = []
	_boxes = []
	_plates_open = true
	_quiet = beat_on()
	if not fr.is_empty():
		_crew(mono, s)
		var frames: Array = view._frames()
		var t: int = view.tick
		var nxt: Dictionary = frames[t + 1] if view.playing and t + 1 < frames.size() else {}
		var r: float = look.exec_unit_px * 0.5 * s * _unit_k()
		var pts: Dictionary = unit_points(b, fr, nxt, tick_u, r, look.fan_k)
		_units(fr, pts, mono, s)
		_devices(fr, frames, t, mono, s)
		_tracers(fr, frames, t, pts, mono, s)
		_events(fr, frames, t, pts, mono, s)
	# pass 11: the core and its health bar over the fight (never covered), laid before the plates
	if feed_k > 0.0:
		_zone_core(mono, s, false, true)
	_plates_open = false
	for bx in _boxes:
		_lay.taken.append(bx)
	# pass 7: hand the boxes to the stop tags (they lay before this layer; one frame behind is fine for labels)
	if view._noir_tags != null and is_instance_valid(view._noir_tags):
		var la: Array[Rect2] = []
		for bx2 in _boxes:
			la.append(Rect2(bx2.position - view._noir_tex.position, bx2.size).grow(4.0))
		if la != view._noir_tags.live_avoid:
			view._noir_tags.live_avoid = la
			view._noir_tags.queue_redraw()
	for pl in _plates:
		_plate(pl[0], pl[1], pl[2], pl[3], pl[4], pl[5], pl[6], pl[7], pl[8], pl[9], pl[10], pl[11])
	if beat_on():
		_verdict(disp, mono, s)


## The feed's HUD: the REC line, STOP / RND / T+, the frame brackets and the track key (each unit letter on screen once).
func _hud(mono: Font, s: float, fr: Dictionary) -> void:
	var a: float = feed_k
	var hp: int = int(look.feed_hud_px * s)
	var on: bool = int(Time.get_ticks_msec() / 1000) % 2 == 0 or not Motion.animating()
	if on:
		draw_circle(Vector2(36.0, 92.0) * s, 6.0 * s, Color(Palette.HARM, a))
	var b: Dictionary = view.gs.raid.route_banner() if view.gs.raid != null else {}
	var st: Array = b.get("stops", [])
	var si: int = int(b.get("stop", 1))
	var node: String = ""
	if si - 1 >= 0 and si - 1 < st.size():
		node = String((st[si - 1] as Dictionary).get("id", "")) if st[si - 1] is Dictionary else str(st[si - 1])
	var corp: String = String(view.raid_corp()).to_upper()
	_hud_text(mono, Vector2(50.0, 98.0) * s, "REC   %s // %s   %s" % [corp, tr("DRONE FEED"), node], hp, Color(Palette.TEXT_HI, a))
	# the one round counter (BRaidView.round_counter: the replayed round of round_plan's total, as the ROUND bar shows)
	var rc: Vector2i = view.round_counter()
	var rt: String = "%s %d/%d   %s %d/%d   T+%02d" % [tr("STOP"), si, st.size(), tr("RND"), rc.x, rc.y, view.tick]
	var rw: float = mono.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, hp).x
	_hud_text(mono, Vector2(1590.0 * s - rw, 98.0 * s), rt, hp, Color(Palette.TEXT_HI, a))
	var br: Vector4 = look.feed_bracket
	var ink := Color(Palette.TEXT_HI, 0.55 * a)
	var x0: float = br.x * s
	var x1: float = size.x - br.x * s
	var y0: float = br.y * s
	var y1: float = br.z * s
	var arm: float = br.w * s
	for c in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
		var sx: float = 1.0 if c.x == x0 else -1.0
		var sy: float = 1.0 if c.y == y0 else -1.0
		draw_line(c, c + Vector2(arm * sx, 0), ink, 2.0)
		draw_line(c, c + Vector2(0, arm * sy), ink, 2.0)
	# the track key: every unit letter on screen, once, with its name
	var seen: Dictionary = {}
	var names: Array = []
	for un in fr.get("units", []):
		var l: String = String(un["k"]).left(1).to_upper()
		if not seen.has(l):
			seen[l] = true
			names.append([l, String(un["k"]).to_upper()])
	IdSort.sort_ids(names)
	var kp: int = int(look.feed_key_px * s)
	var x: float = 30.0 * s
	var y: float = 128.0 * s
	var kt: String = tr("TRACK KEY")
	var kw: float = mono.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, kp).x
	draw_rect(Rect2(Vector2(x, y - kp), Vector2(kw + 10.0 * s, kp * 1.35)), Color(hostile(), a), false, 1.5)
	_hud_text(mono, Vector2(x + 5.0 * s, y), kt, kp, Color(Palette.TEXT_HI, a))
	x += kw + 22.0 * s
	for nm in names:
		draw_rect(Rect2(Vector2(x, y - kp), Vector2(kp * 0.95, kp * 1.35)), Color(hostile(), a))
		_hud_text(mono, Vector2(x + 3.0 * s, y), String(nm[0]), kp, Color(Palette.TEXT_HI, a))
		x += kp + 6.0 * s
		_hud_text(mono, Vector2(x, y), String(nm[1]), kp, Color(Palette.TEXT_HI, a))
		x += mono.get_string_size(String(nm[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, kp).x + 16.0 * s


func _hud_text(mono: Font, at: Vector2, t: String, px: int, ink: Color) -> void:
	draw_string(mono, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _units(fr: Dictionary, pts: Dictionary, mono: Font, s: float) -> void:
	var b: BRaidBoard = view.board
	var k: RaidContent = view.gs.RK
	var lv: BRaidConfigData = b.rs.lv if b.rs != null else null
	var hk: Color = hostile()
	var r: float = look.exec_unit_px * 0.5 * s
	var units: Array = []
	for un in RaidLookMarks.pack_leads(fr.get("units", [])):
		if pts.has(int(un["id"])):
			units.append(un)
	# foes: filled warm-white lettered discs with a dark rim and a thin hostile ring (shape and value, not hue alone)
	var fr_r: float = look.foe_r_px * s * _unit_k()
	var disp: Font = Palette.display()
	for un in units:
		var p: Vector2 = pts[int(un["id"])]
		# pass 11: a crafted token: a slight drop shadow, a dark rim, the hostile ring, the warm-white body with a top
		# light, and the type letter on a small dark glyph plate (our shields' finish)
		draw_circle(p + Vector2(2.0, 3.0) * s, fr_r + 3.0 * s, Color(Palette.SHADOW, 0.45))
		draw_circle(p, fr_r + 3.5 * s, look.tac_plate)
		draw_arc(p, fr_r + 1.0 * s, 0.0, TAU, 28, hk, 3.0 * s, true)
		draw_circle(p, fr_r - 1.0 * s, look.exec_unit)
		draw_arc(p, fr_r - 2.5 * s, PI * 1.15, PI * 1.85, 12, Color(Palette.WHITE_HOT, 0.6), 1.6 * s, true)
		var letter: String = String(un["k"]).left(1).to_upper()
		var fs: int = maxi(10, int(fr_r * 1.15))
		var lw: float = disp.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		# B5: the letter on the token itself (dark on its warm-white body), no glyph box
		draw_string(disp, p + Vector2(-lw * 0.5, fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, look.tac_plate)
		# RV1: one pip per C6 state the unit is in (DISRUPTED, STUNNED, SLOWED, FROZEN, BURNING, CORRUPTED), round the token from its top right
		var rl: RaidLook = RaidLook.shared()
		var pips: Array[Dictionary] = RaidLookMarks.status_pips(rl, String(un.get("st", "")))
		for pi in pips.size():
			var pc: Vector2 = p + Vector2.from_angle(-PI * 0.25 + rl.status_pip_step * pi) * (fr_r + 2.0 * s)
			var pr: float = fr_r * rl.status_pip_share
			draw_circle(pc, pr + 1.5 * s, look.tac_plate)
			draw_circle(pc, pr, pips[pi]["color"])
			var pf: int = maxi(8, int(pr * 1.3))
			var pw: float = disp.get_string_size(String(pips[pi]["letter"]), HORIZONTAL_ALIGNMENT_LEFT, -1, pf).x
			draw_string(disp, pc + Vector2(-pw * 0.5, pf * 0.36), String(pips[pi]["letter"]), HORIZONTAL_ALIGNMENT_LEFT, -1, pf, look.tac_plate)
	# the tracking boxes: markers within box_group_px share one box (single link)
	var gp: float = look.box_group_px * s * _unit_k()  # pass 8: the group radius grows with the units
	var group: Dictionary = {}
	for i in units.size():
		group[i] = i
	for i in units.size():
		for j in range(i + 1, units.size()):
			if (pts[int(units[i]["id"])] as Vector2).distance_to(pts[int(units[j]["id"])]) <= gp:
				var gi: int = _root(group, i)
				var gj: int = _root(group, j)
				if gi != gj:
					group[maxi(gi, gj)] = mini(gi, gj)
	var groups: Dictionary = {}
	for i in units.size():
		var g: int = _root(group, i)
		if not groups.has(g):
			groups[g] = []
		(groups[g] as Array).append(units[i])
	var keys: Array = groups.keys()
	IdSort.sort_ids(keys)
	for g in keys:
		var mem: Array = groups[g]
		var bb := Rect2(pts[int(mem[0]["id"])], Vector2.ZERO)
		for un in mem:
			bb = bb.expand(pts[int(un["id"])])
		bb = bb.grow(look.box_unit_px * 0.5 * s * _unit_k() + look.box_pad_px * s)
		var mn: float = look.box_min_px * s
		if bb.size.x < mn or bb.size.y < mn:
			bb = Rect2(bb.get_center() - Vector2(maxf(bb.size.x, mn), maxf(bb.size.y, mn)) * 0.5, Vector2(maxf(bb.size.x, mn), maxf(bb.size.y, mn)))
		_corp_box(bb, hk, s)
		# the per-type tag: counts most first, ties by key
		var cnt: Dictionary = {}
		for un in mem:
			var l: String = String(un["k"]).left(1).to_upper()
			cnt[l] = int(cnt.get(l, 0)) + 1
		var ls: Array = cnt.keys()
		ls.sort_custom(func(a: String, c: String) -> bool: return int(cnt[a]) > int(cnt[c]) or (int(cnt[a]) == int(cnt[c]) and a < c))
		var parts: PackedStringArray = []
		for l in ls:
			parts.append(l if int(cnt[l]) == 1 else "%s x%d" % [l, int(cnt[l])])
		_plate(disp, bb, "  ".join(parts), look.tac_plate, look.exec_unit, s, false, hk, look.box_tag_px, false, VinylSticker.Fill.RED)
		# one HP segment per member, weakest first
		var hs: Array = []
		for un in mem:
			hs.append([RaidLookMarks.unit_hp(k, lv, String(un["k"]), int(un.get("hp", 0))), int(un["id"])])
		IdSort.sort_ids(hs)
		var hb := Rect2(bb.position + Vector2(0, bb.size.y + 3.0 * s), Vector2(bb.size.x, look.box_hp_h_px * s))
		draw_rect(hb, Palette.NOIR_HP_BACK)
		var gap: float = look.box_hp_gap_px * s
		var sw: float = (hb.size.x - gap * (hs.size() - 1)) / maxf(1.0, float(hs.size()))
		for i in hs.size():
			var f: float = float(hs[i][0])
			draw_rect(Rect2(hb.position + Vector2(i * (sw + gap), 0), Vector2(sw * maxf(f, 0.0), hb.size.y)), Palette.HARM)  # CO2-b5: the foe's bars are HARM, never the GAIN green


static func _root(g: Dictionary, i: int) -> int:
	while int(g[i]) != i:
		i = int(g[i])
	return i


## Corner brackets in the hostile ink over a dark outline, with the scan-glitch slivers on the right edge.
func _corp_box(r: Rect2, ink: Color, s: float) -> void:
	var a: float = look.box_arm_px * s
	var w: float = look.box_line_px * s
	for pass_i in 2:
		var col: Color = Palette.NET_BG_OUTER if pass_i == 0 else ink
		var ww: float = w + (2.0 if pass_i == 0 else 0.0)
		for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var sx: float = 1.0 if c.x == r.position.x else -1.0
			var sy: float = 1.0 if c.y == r.position.y else -1.0
			draw_line(c, c + Vector2(a * sx, 0), col, ww)
			draw_line(c, c + Vector2(0, a * sy), col, ww)
	draw_rect(Rect2(Vector2(r.end.x + 4.0 * s, r.position.y + r.size.y * 0.3), Vector2(3.0, 7.0) * s), ink)
	draw_rect(Rect2(Vector2(r.end.x + 4.0 * s, r.position.y + r.size.y * 0.55), Vector2(3.0, 7.0) * s), ink)


## Ours: a full rounded rectangle with a filled corner square.
func _ours_box(r: Rect2, s: float) -> void:
	var ink: Color = look.device_tag_ink
	draw_rect(r.grow(1.0), Palette.NET_BG_OUTER, false, look.box_line_px * s + 2.0)
	draw_rect(r, ink, false, look.box_line_px * s)
	draw_rect(Rect2(r.position, Vector2(5.0, 5.0) * s), ink)


## A label plate over box `r` (under it when it would cross the HUD band); an `edge` ink frames it.
## B5: `sticker` (a VinylSticker.Fill, -1 = none) lays the plate as a word sticker of that fill on `stock`, sized as the
## sticker is and with no leader; the HUD's glass plates (`hud`) stay the kit's glass chips.
func _plate(mono: Font, r: Rect2, t: String, fill: Color, ink: Color, s: float, below: bool = false, edge: Color = Palette.CLEAR, px: int = 0, hud: bool = false,
		sticker: int = -1, stock: VinylSticker.Stock = VinylSticker.Stock.GLOSS) -> void:
	if _quiet:
		return
	if _plates_open:
		# deferred: every box is reserved first, then the plates are laid (so no plate covers another box)
		_boxes.append(r)
		_plates.append([mono, r, t, fill, ink, s, below, edge, px, hud, sticker, stock])
		return
	var fs: int = int((px if px > 0 else look.box_label_px) * s)
	var h: float = fs * 1.3
	var w: float = mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10.0 * s
	var step: int = step_for(float(px if px > 0 else look.box_label_px))
	if sticker >= 0:
		var bz: Vector2 = RaidWordStickers.body_size(t, step)
		w = bz.x
		h = bz.y
	var y: float = r.position.y - 3.0 * s - h
	if below or y < 90.0 * s:
		y = r.end.y + 3.0 * s + look.box_hp_h_px * s + 4.0 * s
	var pr := Rect2(Vector2(r.position.x, y), Vector2(w, h))
	if _lay != null:
		# the shared layout: above, below, then beside the box; none clear = the label is dropped
		var alt_y: float = r.end.y + 3.0 * s + look.box_hp_h_px * s + 4.0 * s if y < r.position.y else r.position.y - 3.0 * s - h
		var cands: Array[Rect2] = [pr, Rect2(Vector2(r.position.x, alt_y), pr.size), Rect2(Vector2(r.end.x + 6.0 * s, r.position.y), pr.size),
			Rect2(Vector2(r.position.x - w - 6.0 * s, r.position.y), pr.size)]
		# then further out round the box (a lone unit's tag keeps looking before it is dropped)
		cands.append_array(_LabelLayout.around(r.get_center(), pr.size, r.size * 0.5 + Vector2(6.0, 6.0) * s, look.box_tag_rings, 18.0 * s))
		pr = _lay.place(cands, 3.0 * s)
		if not pr.has_area():
			return
		# pass 11: a plate laid away from its box keeps a leader to it (B5: a sticker sits by its box, no leader)
		var bc: Vector2 = r.get_center().clamp(pr.position, pr.end)
		var be: Vector2 = bc.clamp(r.position, r.end)
		if bc.distance_to(be) > 8.0 * s and sticker < 0:
			draw_line(be, bc, Color(fill if hud else (edge if edge.a > 0.0 else fill), 0.8), 1.5 * s, true)
	if sticker >= 0:
		# keyed by its words and their count this draw (two groups tagged "T" are two stickers)
		var n: int = int(_plate_seen.get(t, 0))
		_plate_seen[t] = n + 1
		words.want("plate_%s_%d" % [t, n], t, pr.get_center(), sticker as VinylSticker.Fill, stock, step)
		return
	if hud:
		# pass 8: the HUD's glass plate (edge in `fill`, the dark plate under it)
		draw_style_box(GlassPanel.make(fill, Color(look.tac_plate, 0.95), 2.0), pr)
	else:
		draw_rect(pr, fill)
		if edge.a > 0.0:
			draw_rect(pr, edge, false, 2.0 * s)
	draw_string(mono, Vector2(pr.position.x + 5.0 * s, pr.end.y - h * 0.24), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if hud:
		# pass 9: the device state in readable type: a second pass 1 px over (bold)
		draw_string(mono, Vector2(pr.position.x + 6.0 * s, pr.end.y - h * 0.24), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## Our placed devices in the city feed: an ours box with "{DEVICE} . ARMED" until the device's event fired.
func _devices(fr: Dictionary, frames: Array, t: int, mono: Font, s: float) -> void:
	if feed_k <= 0.0:
		return
	var b: BRaidBoard = view.board
	var fired: Dictionary = {}
	for i in range(0, mini(t + 1, frames.size())):
		for pp in (frames[i] as Dictionary).get("pops", []):
			if pp.get("from") == null:
				fired[int(pp["cell"])] = true
	for pc in b.model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.DEVICE or int(pc["at"]) < 0 or int(pc["at"]) >= b.centers.size():
			continue
		if fired.has(int(pc["at"])):
			continue
		var c: Vector2 = b.position + b.centers[int(pc["at"])]
		var bs: float = look.box_device_px * s
		var r := Rect2(c - Vector2(bs, bs) * 0.5, Vector2(bs, bs))
		_ours_box(r, s)
		# pass 8: a small HUD plate, laid after the units' tags
		_plate(mono, r, "%s · %s" % [String(pc["key"]).to_upper(), tr("ARMED")], look.device_tag_ink, look.device_tag_ink, s, true, Palette.CLEAR, look.device_tag_px, true)


## This tick's shots: a tracer from the shooter's cell to the unit hit (stopping short, with a flare) and its
## damage chip.
func _tracers(fr: Dictionary, frames: Array, t: int, pts: Dictionary, mono: Font, s: float) -> void:
	var b: BRaidBoard = view.board
	var ink: Color = look.exec_tracer.lerp(Palette.CRT_AMBER, feed_k)
	if _quiet:
		return
	# pass 6: every shot hit of this tick and the `chip_hold_ticks` before it (the sim's own pops), newest first: the
	# tracer on this tick only, the ring on the unit hit and its "-n" chip on each (older ones fading)
	for back in range(0, look.chip_hold_ticks + 1):
		var ti: int = t - back
		if ti < 0 or ti >= frames.size():
			break
		var fade: float = 1.0 - float(back) / float(look.chip_hold_ticks + 1)
		for pp in (frames[ti] as Dictionary).get("pops", []):
			if pp.get("from") == null:
				continue
			var fc: int = int(pp["from"])
			if fc < 0 or fc >= b.centers.size():
				continue
			var cell: int = int(pp.get("cell", -1))
			var z0: Vector2 = b.position + b.centers[cell] if cell >= 0 and cell < b.centers.size() else Vector2.INF
			var z: Vector2 = pts.get(int(pp.get("id", -1)), z0)
			if z == Vector2.INF:
				continue
			if back == 0:
				var a: Vector2 = b.position + b.centers[fc]
				var d: Vector2 = (z - a).normalized() if a != z else Vector2.RIGHT
				var e: Vector2 = z - d * 6.0 * s
				# RV1: a weapon with a beam colour (PRISM: red) lights its tracer in it, glow, mid and core
				var bk: String = RaidLookMarks.weapon_key_at(b.model, fc)
				var bc: Color = RaidLookMarks.beam_color(RaidLook.shared(), bk, Palette.CLEAR)
				var lit: bool = bc != Palette.CLEAR
				var core: Color = bc if lit else Palette.NOIR_STRAND_CORE
				draw_line(a, e, Color(bc if lit else ink, 0.3), look.tracer_glow_w * s, true)
				draw_line(a, e, Color(bc if lit else ink, 0.92), look.tracer_mid_w * s, true)
				draw_line(a, e, core, look.tracer_core_w * s, true)
				draw_circle(e, 5.0 * s, core)
			draw_arc(z, look.foe_r_px * s * _unit_k() + look.hit_ring_px * s * (1.0 + back), 0.0, TAU, 24, Color(Palette.HARM, fade), 2.5 * s, true)
			_chip(mono, z + Vector2(14.0, -10.0) * s, "-%d" % int(pp["d"]), s, fade)


## A bold damage chip "-n" on glass with a HARM border, stepped up clear of the chips laid before it.
func _chip(mono: Font, at: Vector2, t: String, s: float, a: float = 1.0) -> void:
	if _quiet:
		return
	var fs: int = int(look.chip_px * s)
	var w: float = mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(at - Vector2(0, fs * 1.1), Vector2(w + 12.0 * s, fs * 1.15))
	# pass 11: through the shared layout first (round the hit, a short leader when moved off it)
	if _lay != null:
		var pr2: Rect2 = _lay.place(_LabelLayout.around(at, r.size, Vector2(4.0, 4.0) * s, 4, 14.0 * s), 2.0 * s)
		if pr2.has_area():
			if pr2.get_center().distance_to(at) > r.size.length():
				draw_line(at, at.clamp(pr2.position, pr2.end), Color(Palette.HARM, 0.7 * a), 1.5 * s, true)
			_chips.append(pr2)
			_chip_draw(mono, pr2, t, fs, s, a)
			return
	for k in 12:
		var hit: bool = false
		for c in _chips:
			if c.intersects(r.grow(2.0)):
				hit = true
				break
		if not hit:
			break
		r.position += Vector2(r.size.x * 0.35, -r.size.y - 3.0 * s)
	_chips.append(r)
	_chip_draw(mono, r, t, fs, s, a)


func _chip_draw(mono: Font, r: Rect2, t: String, fs: int, s: float, a: float) -> void:
	draw_rect(r, Color(Palette.NOIR_PLATE_BG, 0.9 * a))
	draw_rect(r, Color(Palette.HARM, a), false, 2.0 * s)
	draw_string(mono, Vector2(r.position.x + 6.0 * s, r.end.y - fs * 0.22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Palette.TEXT_HI, a))
	draw_string(mono, Vector2(r.position.x + 6.0 * s + 1.0, r.end.y - fs * 0.22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Palette.TEXT_HI, a))


## The device that sits at `cell` in the round's device record (ev.devs), its kind ("" = none).
func _device_at(cell: int) -> String:
	var ev: Variant = view.gs.c.rev
	if not (ev is Dictionary):
		return ""
	for dv in (ev as Dictionary).get("devs", []):
		if int(dv.get("cell", -1)) == cell:
			return String(dv["k"])
	return ""


## The verb the device rule that fired names (the sim's own record: the rule of the device at the pop's cell).
func _verb(k: String) -> String:
	var rk: RaidContent = view.gs.RK
	if rk.device_has(k, "r_dev_mine"):
		return tr("TRIGGERED")
	if rk.device_has(k, "r_dev_shock"):
		return tr("DISCHARGED")
	if rk.device_has(k, "r_dev_tar"):
		return tr("SLOWED")
	return tr("FIRED")


## This tick's device events, only where the sim logged them: a hit with no shooter at a device's cell (the device's
## rule fired: a pulse ring, the event pop and each hit's damage chip), a barricade's hp reaching 0 (BROKEN).
func _events(fr: Dictionary, frames: Array, t: int, pts: Dictionary, mono: Font, s: float) -> void:
	var b: BRaidBoard = view.board
	var by_cell: Dictionary = {}
	for pp in fr.get("pops", []):
		if pp.get("from") != null:
			continue
		var c: int = int(pp["cell"])
		if not by_cell.has(c):
			by_cell[c] = []
		(by_cell[c] as Array).append(pp)
	var ev_cells: Array = []
	for c in by_cell:
		var dk: String = _device_at(int(c))
		if dk != "":
			ev_cells.append([int(c), dk])
	# a splash hit lands on a neighbour cell: the event sits on the device's own cell
	if ev_cells.is_empty() and not by_cell.is_empty():
		var ev: Variant = view.gs.c.rev
		for dv in ((ev as Dictionary).get("devs", []) if ev is Dictionary else []):
			if (dv.get("fx", []) as Array).has("bursts") or (dv.get("fx", []) as Array).has("shocks"):
				ev_cells.append([int(dv["cell"]), String(dv["k"])])
				break
	for e in ev_cells:
		var cell: int = int(e[0])
		if cell < 0 or cell >= b.centers.size():
			continue
		var c: Vector2 = b.position + b.centers[cell]
		var cpx: float = maxf(12.0, b._cell_px())
		var ph: float = fmod(Time.get_ticks_msec() / 1000.0, 0.9) / 0.9 if Motion.animating() else 0.5
		for i in 3:
			var rr: float = cpx * [0.55, 0.85, 1.2][i] * (0.85 + 0.3 * ph)
			draw_arc(c, rr, 0.0, TAU, 40, Color(look.exec_pulse, 0.9 - 0.25 * i), (3.5 - i) * s, true)
		draw_circle(c, cpx * 0.35, Color(look.exec_pulse, 0.35))
		_pop(mono, c, "%s · %s" % [String(e[1]).to_upper(), _verb(String(e[1]))], t, look.event_pop_ink, s)
	for c2 in by_cell:
		for pp in by_cell[c2]:
			var z: Vector2 = pts.get(int(pp.get("id", -1)), b.position + b.centers[int(c2)])
			_chip(mono, z + Vector2(12.0, -12.0) * s, "-%d" % int(pp["d"]), s)
	# a barricade broken this tick
	if t > 0 and t < frames.size():
		var was: Dictionary = {}
		for w in (frames[t - 1] as Dictionary).get("walls", []):
			was[int(w["cell"])] = int(w["hp"])
		for w in fr.get("walls", []):
			if int(w["hp"]) <= 0 and int(was.get(int(w["cell"]), 0)) > 0 and int(w["cell"]) < b.centers.size():
				_pop(mono, b.position + b.centers[int(w["cell"])], "%s · %s" % [tr("BARRICADE"), tr("BROKEN")], t, look.event_pop_loss_ink, s)


## An event pop: two reticle squares on the event, a leader to a glass box with its "EVENT T+tt" tag strip and
## "{DEVICE} . {VERB}".
func _pop(mono: Font, at: Vector2, text: String, t: int, hue: Color, s: float) -> void:
	if _quiet:
		return
	for q in [look.pop_reticle_px.x, look.pop_reticle_px.y]:
		draw_rect(Rect2(at - Vector2(q, q) * 0.5 * s, Vector2(q, q) * s), hue, false, 2.0 * s)
	var o: Vector2 = at + look.pop_offset_px * s
	var fs: int = int(look.pop_text_px * s)
	var ts: int = int(look.pop_tag_px * s)
	var w: float = mono.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0 * s
	var r := Rect2(o, Vector2(w, fs * 1.2 + ts * 1.5))
	draw_line(at + Vector2(look.pop_reticle_px.y, -look.pop_reticle_px.y) * 0.5 * s, Vector2(r.position.x, r.end.y), hue, 2.0 * s)
	draw_rect(r, Color(Palette.NOIR_PLATE_BG, 0.92))
	draw_rect(r, hue, false, 2.0 * s)
	draw_rect(Rect2(r.position, Vector2(r.size.x, ts * 1.4)), hue)
	draw_string(mono, r.position + Vector2(8.0 * s, ts * 1.1), "%s  T+%02d" % [tr("EVENT"), t], HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Palette.INK)
	draw_string(mono, Vector2(r.position.x + 10.0 * s, r.end.y - fs * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.TEXT_HI)


## The city feed's zone boundary (dashed, in the zone ink) and the core as its prism with the pips, as on the board.
func _zone_core(mono: Font, s: float, ring: bool = true, core: bool = true) -> void:
	var a: float = feed_k
	if ring and zone_pts.size() > 2:
		# the HUD's panels: a dash under one is skipped (no stray line through a readout)
		var panels: Array[Rect2] = []
		for ar in view.look_skin().reserved_rects():
			panels.append(ar.grow(6.0 * s))
		for i in zone_pts.size():
			if i % 2 == 0:
				var p0: Vector2 = zone_pts[i]
				var p1: Vector2 = zone_pts[(i + 1) % zone_pts.size()]
				if p0 == Vector2.INF or p1 == Vector2.INF:
					continue
				var under: bool = false
				for pr in panels:
					if pr.has_point(p0) or pr.has_point(p1) or pr.has_point((p0 + p1) * 0.5):
						under = true
						break
				if under:
					continue
				draw_line(p0, p1, Color(Palette.NET_BG_OUTER, 0.7 * a), 6.0 * s)
				draw_line(p0, p1, Color(look.tac_zone, 0.9 * a), 2.6 * s)
	if not core:
		return
	var b: BRaidBoard = view.board
	var ch: Dictionary = b.holo_core
	if ch.is_empty():
		return
	var base: PackedVector2Array = ch["base"]
	var top: PackedVector2Array = ch["top"]
	var o: Vector2 = b.position
	var cc: Color = look.tac_core
	var bp := PackedVector2Array()
	var tp := PackedVector2Array()
	for q in base:
		bp.append(q + o)
	for q in top:
		tp.append(q + o)
	draw_colored_polygon(bp, Color(cc, 0.3 * a))
	for i in bp.size():
		draw_line(bp[i], tp[i], Color(cc.lightened(0.3), 0.9 * a), 1.6 * s, true)
	draw_colored_polygon(tp, Color(cc, 0.5 * a))
	var tl: PackedVector2Array = tp.duplicate()
	tl.append(tp[0])
	draw_polyline(tl, Color(cc.lightened(0.45), a), 2.6 * s, true)
	var bb := Rect2(tp[0], Vector2.ZERO)
	for q in bp + tp:
		bb = bb.expand(q)
	var cmax: int = b.rs.lv.core
	var cnow: int = int(b.rs.d["core"])
	var pw := Vector2(12.0, 8.0) * s
	var gap: float = 3.0 * s
	var row: float = cmax * pw.x + (cmax - 1) * gap
	var p0 := Vector2(bb.get_center().x - row * 0.5, bb.position.y - 16.0 * s)
	var plate := Rect2(p0 - Vector2(8.0, 6.0) * s, Vector2(row + 16.0 * s, pw.y + 12.0 * s))
	# B5: the pips sit on the HUD's kit chip (the CORE chip's glass, edged in the core ink), not a plain box
	draw_style_box(GlassPanel.new(Color(BRaidMoments.GLASS, BRaidMoments.GLASS.a * a), Color(cc, a), false, false), plate)
	for i in cmax:
		var r := Rect2(p0 + Vector2(i * (pw.x + gap), 0.0), pw)
		if i < cnow:
			draw_rect(r, Color(Palette.hp_color(float(cnow) / float(maxi(1, cmax))), a))
		else:
			draw_rect(r, Color(cc, a), false, 1.0)
	if _lay != null:
		_lay.taken.append(plate.grow(4.0))
		_lay.taken.append(bb.grow(4.0))


## Our crew in execution: a cyan rounded shield on each post, its callsign under it (friend by shape, not hue).
func _crew(mono: Font, s: float) -> void:
	var b: BRaidBoard = view.board
	for po in b.model.posts():
		var pc: int = int(po["cell"])
		if pc < 0 or pc >= b.centers.size():
			continue
		var c: Vector2 = b.position + b.centers[pc]
		var r: float = look.foe_r_px * 1.2 * s
		var sh := PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r * 0.3), c + Vector2(0, r * 1.3), c + Vector2(-r, r * 0.3)])
		draw_colored_polygon(sh, look.feed_post_ink)
		var shl: PackedVector2Array = sh.duplicate()
		shl.append(sh[0])
		draw_polyline(shl, Palette.NET_BG_OUTER, 2.0 * s, true)
		draw_circle(c + Vector2(0, -r * 0.3), r * 0.3, Palette.NET_BG_OUTER)
		var cs: String = BRaidView.post_name(po)  # the post's one name (the board's post sticker stands down meanwhile)
		_plate(mono, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), cs, look.feed_post_ink, Palette.INK, s, true, Palette.CLEAR, 0, false,
			VinylSticker.Fill.WHITE, VinylSticker.Stock.KRAFT)


## The HELD / LOST beat: Anton on a band above the zone (clear of the core and post), slammed in (1.6 to 1 over
## 0.14 s), the subline inside the band. LOST is dim (verdict_lost_dim), never a success color.
func _verdict(disp: Font, mono: Font, s: float) -> void:
	# pass 7: the HUD's plate language (the ROUND panel's glass, opaque), sized to the verdict, centred over the zone and
	# moved clear of the HUD's panels and the corp's roster card. A loss reads by value and weight: the word in heavy
	# TEXT_HI on the dark plate with a HARM rule (verdict_lost_dim) or all in the hostile ink (off); a hold in PROTECT (A-220).
	var lost_dim: bool = not verdict_held and look.verdict_lost_dim
	var hue: Color = look.verdict_held_ink if verdict_held else (Palette.HARM if lost_dim else hostile())
	var word_ink: Color = Palette.TEXT_HI if verdict_held or lost_dim else hostile()
	var u: float = clampf(verdict_t / maxf(look.verdict_slam_s, 0.001), 0.0, 1.0) if Motion.animating() else 1.0
	var k: float = lerpf(look.verdict_slam_k, 1.0, u * u) - sin(u * PI) * 0.06
	var fs: int = int(look.verdict_px * s * k)
	var fs0: int = int(look.verdict_px * s)
	var ss: int = int(look.verdict_sub_px * s)
	var w0: float = disp.get_string_size(verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0).x
	var sw: float = mono.get_string_size(verdict_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
	var pad: float = look.verdict_slab_pad_px * s
	var sz := Vector2(maxf(w0, sw) + pad * 2.0, fs0 * 1.05 + ss * 1.6 + pad)
	var cx: float = size.x * 0.5
	var zs := Vector2.ZERO
	var zn: int = 0
	for zp in zone_pts:
		if zp != Vector2.INF:
			zs += zp
			zn += 1
	if zn > 0:
		cx = zs.x / float(zn)
	cx = clampf(cx, sz.x * 0.5 + 16.0 * s, size.x - sz.x * 0.5 - 16.0 * s)
	var y0: float = (verdict_y - sz.y) if verdict_y != INF else size.y * 0.42 - sz.y * 0.5
	var panels: Array[Rect2] = view.look_skin().reserved_rects()
	if view.corp_card != null and is_instance_valid(view.corp_card) and view.corp_card.is_visible_in_tree():
		panels.append((view.get_global_transform().affine_inverse() * view.corp_card.get_global_transform()) * Rect2(Vector2.ZERO, view.corp_card.size))
	var plate := Rect2(Vector2(cx - sz.x * 0.5, y0), sz)
	var best := plate
	for i in 40:
		# 0, +1, -1, +2, -2 ... steps of 16 px round the wanted spot
		var dy: float = 16.0 * s * float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
		var cand := Rect2(Vector2(plate.position.x, clampf(y0 + dy, 96.0 * s, size.y - sz.y - 120.0 * s)), sz)
		var hit: bool = false
		for pr in panels:
			if pr.grow(8.0 * s).intersects(cand):
				hit = true
				break
		if not hit:
			best = cand
			break
	plate = best
	draw_style_box(GlassPanel.make(hue, Color(Palette.NET_BG_OUTER, 1.0)), plate)
	var rp: float = look.verdict_rule_px * s
	draw_rect(Rect2(Vector2(plate.position.x + pad * 0.5, plate.position.y + fs0 * 1.08 + pad * 0.5), Vector2(plate.size.x - pad, rp)), hue)
	var w: float = disp.get_string_size(verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(plate.get_center().x - w * 0.5, plate.position.y + pad * 0.5 + fs0 * 0.86 + (fs - fs0) * 0.4)
	draw_string_outline(disp, at, verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(8.0 * s), Palette.NET_BG_OUTER)
	draw_string(disp, at, verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, word_ink)
	draw_string(mono, Vector2(plate.get_center().x - sw * 0.5, plate.end.y - ss * 0.75), verdict_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Palette.TEXT_HI)
	var fu: float = clampf(verdict_t / maxf(look.verdict_flash_s, 0.001), 0.0, 1.0) if Motion.animating() else 1.0
	if fu < 1.0:
		draw_rect(plate, Color(Palette.TEXT_HI, look.verdict_flash_a * (1.0 - fu)))
