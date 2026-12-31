extends "res://tools/b_capture/critic_world_capture.gd"
## RV5 (A-211 tools deliverable): the plate-parity check for the raid planning board. Drives the real game (BGame) to the
## v5 plates' state (story8 seed 2: the rs1b compact raid, stop 1/3, TARGET C2, SOLACE raid 1, lanes A / B) through the
## view's own flow, captures the acceptance frames and checks them against the v5 plates and the recipe:
##   plan_rest.png, plan_place.png (MINE held), ping_mid.png, transition_mid.png, ping/ping_NN.png (one ping),
##   sbs_rest.png / sbs_place.png (game | plate side by side), diff_rest.png / diff_place.png (|game - plate| x 3),
##   parity.json + parity.md: per-element checks
##     - wire falloff: the city picture's wire value by ground distance from the stop (lots) vs RaidHoloLook.fade_at;
##     - stop outline hues: pixels near each stop colour (count, mean hue error);
##     - cell hues: the cell fill at each legal cell's centre vs RaidHoloLook cell_free / cell_held;
##     - marks on roofs: every map mark's ground point (pins, legs, lanes, chips, cells) tested against the building
##       footprints (0 = every mark on the road);
##     - duplicate labels: each fact's shown count (stop names on the map, CORE, IN HAND, FREE CELLS, STASHED, lane
##       chips), duplicates summed (0 = each fact once);
##   frame time: the city viewport's GPU time and the frame's CPU time at the planning pose, board off / on / on + ping.
## Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/raid/holo_parity_capture.tscn -- --out=<dir> [--plates=<dir of the v5 plates>]

const PLATES := "D:/rc_tmp/critic/alts/raid_a207"
## The plates per marks style (v6g / v6gP: the v5 board rendered from the game's own exported city, 2082 x 1080 = the
## game's 1.93 picture at the 1080 scale; capture at --resolution 2082x1080 so the diff lines up). `--plate_set=v5` etc.
## picks another set.
const PLATE_SETS := {"glow": "v6g", "pencil": "v6gP"}
## The transition shot: frames into the move (30 fps; RaidNoirStageLook holo_s 1.5 s = 45 frames).
const TRANSITION_AT := 22
## The ping sequence: seconds into the cycle, from, to, step (one ping out to RaidHoloLook ping_reach_lots).
const PING_FROM := 0.0
const PING_STEP := 0.2
const PING_MID_T := 1.4
## The rest frame's ping clock: past the ping's reach (no wave on the plate frame).
const REST_PING_T := 5.5
## Frame-time A/B: frames measured per case after `PERF_WARM` warm-up frames.
const PERF_FRAMES := 90
const PERF_WARM := 20
## Wire falloff probe: ground-distance bins (lots) and the top share of a bin's luminance read as its wire value.
const FALL_BINS := 8
const FALL_BIN_LOTS := 2.0
const FALL_TOP := 0.04
## Hue checks: a pixel counts toward a stop colour when its hue is within HUE_TOL degrees and saturation over SAT_MIN.
const HUE_TOL := 12.0
const SAT_MIN := 0.35
const DIFF_GAIN := 3.0
## The quality bar (A-211): stop and cell colours within CIE76 DE_MAX, the wire falloff within FALL_TOL of the recipe
## curve (normalised), no mark on a roof, no duplicate label. Cells are read on a CELL_GRID square grid over their inner
## CELL_INNER share.
const DE_MAX := 6.0
const FALL_TOL := 0.10
const CELL_GRID := 7
const CELL_INNER := 0.8
## The HUD's top bar and the tray (shares of the frame height) are left out of the picture probes.
const HUD_TOP := 0.16
const HUD_BOTTOM := 0.8

var _plates: String = PLATES
var _set: String = ""
var _own_look: bool = false


func _plate_set() -> String:
	return _set if _set != "" else String(PLATE_SETS.get(RaidHoloLook.shared().marks_style, "v6g"))
var _report: Dictionary = {}


## `--size=WxH`: the frame size (the base's is 1920 x 1080). The v6g plates are the game's 1.93 picture at the 1080 scale
## (2082 x 1080); a screen too narrow for that runs the same aspect smaller (1851 x 960: the same 1388 x 720 canvas) and
## the comparison scales it up to the plate.
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			var wh: PackedStringArray = a.trim_prefix("--size=").split("x")
			if wh.size() == 2:
				_size = Vector2i(int(wh[0]), int(wh[1]))
	super._ready()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plates="):
			_plates = a.trim_prefix("--plates=")
		elif a.begins_with("--plate_set="):
			_set = a.trim_prefix("--plate_set=")
		elif a.begins_with("--marks="):
			# glow | pencil: the run's marks style (a working copy of the look; the shipped .tres is not touched)
			var wl: RaidHoloLook = (load(RaidHoloLook.CONFIG_PATH) as RaidHoloLook).duplicate()
			wl.marks_style = a.trim_prefix("--marks=")
			RaidHoloLook.use_for_tools(wl)
			_own_look = true
	# a working copy of the look always (the shipped resource is read-only; the falloff check flips `body_lit`)
	if not _own_look:
		RaidHoloLook.use_for_tools((load(RaidHoloLook.CONFIG_PATH) as RaidHoloLook).duplicate())
	await _frames(3)
	await _settle_size()
	DirAccess.make_dir_recursive_absolute(_out.path_join("ping"))
	var g: BCampaignSession = _rs1b_session(2)
	game.gs = g
	await _rs1b_show()
	var v: BRaidView = _raid_view()
	if v == null or not v.rv5_on():
		print("HOLOPARITY missing: the raid view is not on the v5 board (rv5_on false)")
		_finish(1)
		return
	v.rv5_ping_hold = true
	v.rv5_ping_t = REST_PING_T
	_press("Primary")
	await _frames(TRANSITION_AT)
	await _save("transition_mid")
	await _rs1b_show()
	v = _raid_view()
	v.rv5_ping_hold = true
	v.rv5_ping_t = REST_PING_T
	await _frames(10)
	await _save("plan_rest")
	_report["rest"] = await _checks(v, "plan_rest")
	_side_by_side("plan_rest", "raid_03_view_%s.png" % _plate_set(), "rest")
	# MINE in hand over one of its free legal cells (the view's own hold / hover seams, as a drag)
	var mine: String = ""
	var slot: int = -1
	for pc in v.model.pieces():
		if String(pc["key"]).to_upper() == "MINE" and int(pc["at"]) < 0:
			mine = String(pc["id"])
			for c in v.model.slots(mine):
				if v.model.piece_at(int(c)) == "":
					slot = int(c)
					break
			break
	if mine != "" and slot >= 0:
		v.pointer_seam = v.board.position + v.board.centers[slot]
		v.hold(mine)
		v.board.set_hover(slot)
		await _frames(20)
		await _save("plan_place")
		_report["place"] = await _checks(v, "plan_place")
		_side_by_side("plan_place", "raid_04_place_%s.png" % _plate_set(), "place")
		v.board.set_hover(-1)
		v.hold("")
		v.pointer_seam = Vector2(INF, INF)
		await _frames(5)
	else:
		print("HOLOPARITY missing plan_place (no free MINE)")
	# one ping, frame by frame (the clock held and stepped)
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var t: float = PING_FROM
	var i: int = 0
	var to: float = hl.ping_reach_lots / hl.ping_lots_s + PING_STEP
	while t <= to:
		v.rv5_ping_t = t
		await _frames(2)
		await _save("ping/ping_%02d" % i)
		t += PING_STEP
		i += 1
	v.rv5_ping_t = PING_MID_T
	await _frames(3)
	await _save("ping_mid")
	_report["perf"] = await _perf(v)
	_report["outlines"] = v._city.holo_outline_count() if v._city != null else -1
	_finish(0)


func _finish(code: int) -> void:
	var f := FileAccess.open(_out.path_join("parity.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_report, "  "))
	f.close()
	var md := FileAccess.open(_out.path_join("parity.md"), FileAccess.WRITE)
	md.store_string(_markdown())
	md.close()
	print("HOLOPARITY done %s" % _out)
	await _frames(5)
	get_tree().quit(code)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != _size:
		img.resize(_size.x, _size.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join(name + ".png"))
	print("HOLOPARITY shot %s" % name)


## Game | plate side by side (each at half size) and |game - plate| x DIFF_GAIN.
func _side_by_side(shot: String, plate: String, tag: String) -> void:
	var a: Image = Image.load_from_file(_out.path_join(shot + ".png"))
	var b: Image = Image.load_from_file(_plates.path_join(plate))
	if a == null or b == null:
		print("HOLOPARITY no plate %s" % _plates.path_join(plate))
		return
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	# the plates are the game's picture aspect at the 1080 scale (v6g: 2082 x 1080); a window the screen clamps (run at
	# the same aspect, e.g. 1920 x 995) is scaled to the plate's size, saved as <shot>_plate.png, and compared there
	if a.get_size() != b.get_size():
		print("HOLOPARITY %s %s scaled to the plate's %s" % [shot, str(a.get_size()), str(b.get_size())])
		a.resize(b.get_width(), b.get_height(), Image.INTERPOLATE_LANCZOS)
		a.save_png(_out.path_join(shot + "_plate.png"))
	var hs := Vector2i(b.get_width() / 2, b.get_height() / 2)
	a.resize(hs.x, hs.y, Image.INTERPOLATE_BILINEAR)
	b.resize(hs.x, hs.y, Image.INTERPOLATE_BILINEAR)
	var sbs := Image.create(hs.x * 2, hs.y, false, Image.FORMAT_RGB8)
	sbs.blit_rect(a, Rect2i(Vector2i.ZERO, hs), Vector2i.ZERO)
	sbs.blit_rect(b, Rect2i(Vector2i.ZERO, hs), Vector2i(hs.x, 0))
	sbs.save_png(_out.path_join("sbs_%s.png" % tag))
	var d := Image.create(hs.x, hs.y, false, Image.FORMAT_RGB8)
	var tot: float = 0.0
	for y in hs.y:
		for x in hs.x:
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			var dc := Color(absf(ca.r - cb.r), absf(ca.g - cb.g), absf(ca.b - cb.b))
			tot += (dc.r + dc.g + dc.b) / 3.0
			d.set_pixel(x, y, Color(minf(1.0, dc.r * DIFF_GAIN), minf(1.0, dc.g * DIFF_GAIN), minf(1.0, dc.b * DIFF_GAIN)))
	d.save_png(_out.path_join("diff_%s.png" % tag))
	_report["diff_%s_mean" % tag] = tot / float(hs.x * hs.y)


## The per-element checks on the view as shown (`shot` names the frame).
func _checks(v: BRaidView, shot: String) -> Dictionary:
	var out: Dictionary = {"shot": shot}
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var cfg: CityConfig = CityView3D.CONFIG
	var cam: CityIsoCamera = v.get("_seated")
	out["camera"] = {"pitch": cam.pitch_deg, "yaw": cam.yaw_deg, "ortho_bu": cam.ortho, "ortho_lots": cam.ortho / cfg.lot_bu,
		"perspective": cam.perspective()}
	# the bare board: the frame with the 2D marks hidden (the legs share the outlines' hues)
	# (by alpha: the held chip is re-shown every frame on the v5 board, BRaidView._follow_held, and read as wire in the
	# falloff's top share; PG5c)
	var hid: Array[CanvasItem] = []
	var hid_a: Array[float] = []
	var pic0: TextureRect = v.city_picture()
	for ci: Node in v.get_children():
		if ci is CanvasItem and ci != pic0 and (ci as CanvasItem).visible:
			hid.append(ci)
			hid_a.append((ci as CanvasItem).modulate.a)
			(ci as CanvasItem).modulate.a = 0.0
	# the wire's falloff is read with the lit body off (`body_lit`, round 2): the body's own fill and speckle rise toward
	# the stop too and would read as wire; every other check sees the frame as shipped
	var wire_img: Image = null
	if hl.body_lit:
		hl.body_lit = false
		await _frames(3)
		await RenderingServer.frame_post_draw
		wire_img = get_viewport().get_texture().get_image()
		wire_img.save_png(_out.path_join(shot + "_bare_wire.png"))
		hl.body_lit = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	var bare: Image = get_viewport().get_texture().get_image()
	bare.save_png(_out.path_join(shot + "_bare.png"))
	if wire_img == null:
		wire_img = bare
	for i2 in hid.size():
		hid[i2].modulate.a = hid_a[i2]
	await _frames(3)
	var focus: Vector3 = v._city.ground_world(v.target_lot())
	var pic: TextureRect = v.city_picture()
	# the camera's px are the board's local px (BRaidStage.centers projects through it): board -> canvas -> frame image
	var to_img: Transform2D = _to_image(v.board, bare)
	out["wire_falloff"] = _falloff(wire_img, to_img, cam, focus, cfg.lot_bu, hl)
	# pencil: the outlines are the kit's wax inks (not the plates' stop colours): not checked against the plates
	out["outline_colours"] = _outline_de(bare, hl) if not hl.pencil() else {"marks_style": "pencil (wax inks, not checked)"}
	out["outline_instances"] = v._city.holo_outline_count()
	out["cell_colours"] = await _cell_de(v, hl, bare)
	out["marks_on_roofs"] = _marks_on_roofs(v, cfg)
	out["labels"] = _labels(v)
	return out


## The wire value by ground distance: per bin, the mean of the brightest FALL_TOP of the city picture's pixels whose
## ground point (the ray to the stop's ground height) lies in it, normalised to the first bin, against fade_at / fade_at(0).
func _falloff(img: Image, to_img: Transform2D, cam: CityIsoCamera, focus: Vector3, lot: float, hl: RaidHoloLook) -> Dictionary:
	var bins: Array = []
	for b in FALL_BINS:
		bins.append([])
	var sz: Vector2i = img.get_size()
	var c2: CityIsoCamera = cam.copy()
	var from_img: Transform2D = to_img.affine_inverse()
	for y in range(int(sz.y * HUD_TOP), int(sz.y * HUD_BOTTOM), 3):
		for x in range(0, sz.x, 3):
			var w: Vector3 = c2.unproject(from_img * Vector2(x, y), focus.y)
			var d: float = Vector2(w.x - focus.x, w.z - focus.z).length() / lot
			var bi: int = int(d / FALL_BIN_LOTS)
			if bi >= FALL_BINS:
				continue
			(bins[bi] as Array).append(img.get_pixel(x, y).get_luminance())
	var got := PackedFloat32Array()
	for b2: Array in bins:
		var arr: Array = b2.duplicate()
		IdSort.sort_ids(arr)
		var n: int = maxi(1, int(arr.size() * FALL_TOP))
		var s: float = 0.0
		for j in n:
			s += arr[arr.size() - 1 - j] if arr.size() > j else 0.0
		got.append(s / float(n))
	var rows: Array = []
	var err: float = 0.0
	for k in FALL_BINS:
		var dl: float = (k + 0.5) * FALL_BIN_LOTS
		var want: float = hl.fade_at(dl) / hl.fade_at(0.5 * FALL_BIN_LOTS)
		var have: float = got[k] / maxf(got[0], 0.0001)
		err = maxf(err, absf(have - want))
		rows.append({"lots": dl, "want": snappedf(want, 0.001), "have": snappedf(have, 0.001)})
	return {"bins": rows, "max_err": snappedf(err, 0.001), "pass": err <= FALL_TOL}


## Every map mark's ground point against the building footprints (RaidHoloKeep.poly_dist == 0 = on a building).
func _marks_on_roofs(v: BRaidView, cfg: CityConfig) -> Dictionary:
	var marks: Array = []
	for s: Dictionary in v.rv5_stops():
		var a: Vector3 = s["at"]
		marks.append({"what": "pin %s" % s["id"], "at": Vector2(a.x, a.z)})
	for lg: Dictionary in v.get("_holo_rt").get("legs", []):
		var kd: String = String(lg.get("kind", ""))
		if not ["target", "then", "end"].has(kd):
			continue
		var lots: PackedVector2Array = lg["lots"]
		for i in lots.size():
			var w: Vector3 = CityIsoCamera.lot_to_world(cfg, lots[i])
			marks.append({"what": "leg %s %d" % [kd, i], "at": Vector2(w.x, w.z)})
	var cw: PackedVector2Array = v.rv5_cells_world()
	for j in cw.size():
		marks.append({"what": "cell %d" % j, "at": cw[j]})
	var prisms: Array[Dictionary] = v._city.model.prisms
	var on: Array = []
	for m: Dictionary in marks:
		var p: Vector2 = m["at"]
		for n in prisms.size():
			var poly: PackedVector2Array = prisms[n]["poly"]
			if poly.size() > 2 and Geometry2D.is_point_in_polygon(p, poly):
				on.append("%s on prism %d (key %s)" % [m["what"], n, str(prisms[n].get("key", ""))])
				break
	return {"marks": marks.size(), "on_roofs": on.size(), "which": on, "pass": on.is_empty()}


## Each fact's shown count: HUD labels and buttons (visible text under the view) plus the board's drawn marks.
func _labels(v: BRaidView) -> Dictionary:
	var texts: PackedStringArray = []
	for n: Node in v.find_children("*", "", true, false):
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		if n is Label:
			texts.append((n as Label).text.to_upper())
		elif n is Button:
			texts.append((n as Button).text.to_upper())
	var tags: RaidNoirTags = v.get("_noir_tags")
	var map_tags: int = tags.placed.size() if tags != null and not tags.rv5 else 0
	var core_pips: int = 0 if v.board.rv5 or v.board.holo_core.is_empty() else 1
	var big_ghost: int = 1 if v.board.ghost_shown() and not v.board.rv5 else 0
	var joined: String = " | ".join(texts)
	var facts: Dictionary = {
		"stop names on the map": map_tags,
		"CORE (HUD chip + pips bar)": joined.count("CORE") + core_pips,
		"IN HAND (tray) + big drag ghost": joined.count("IN HAND") + big_ghost,
		"FREE CELLS": joined.count("FREE CELLS") + (1 if v.board.holo_free_at != Vector2.INF and v.board.model.planning() else 0),
		"STASHED plates": joined.count("STASHED"),
	}
	for bd: Dictionary in v.board.holo_badges:
		var key: String = "lane chip %s" % bd["letter"]
		facts[key] = int(facts.get(key, 0)) + 1
	var dup: int = 0
	for k in facts:
		if k == "stop names on the map":
			dup += int(facts[k])
		else:
			dup += maxi(0, int(facts[k]) - 1)
	return {"facts": facts, "duplicates": dup, "pass": dup == 0}


## Frame time at the planning pose: board off (share 0), on (1, no ping), on with the ping mid-sweep. The city viewport's
## GPU time and the frame's CPU + GPU (RenderingServer measured times), averaged over PERF_FRAMES.
func _perf(v: BRaidView) -> Dictionary:
	var out: Dictionary = {}
	var city_rid: RID = v._city.get_viewport_rid()
	var main_rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(city_rid, true)
	RenderingServer.viewport_set_measure_render_time(main_rid, true)
	var cases: Array = [["off", 0.0, false], ["holo", 1.0, false], ["holo_ping", 1.0, true]]
	for cs: Array in cases:
		v.rv5_k_override = float(cs[1])
		v.rv5_ping_t = PING_MID_T if bool(cs[2]) else REST_PING_T
		await _frames(PERF_WARM)
		var gpu_city: float = 0.0
		var gpu_main: float = 0.0
		var cpu: float = 0.0
		for i in PERF_FRAMES:
			await RenderingServer.frame_post_draw
			gpu_city += RenderingServer.viewport_get_measured_render_time_gpu(city_rid)
			gpu_main += RenderingServer.viewport_get_measured_render_time_gpu(main_rid)
			cpu += RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(city_rid) \
				+ RenderingServer.viewport_get_measured_render_time_cpu(main_rid)
		out[cs[0]] = {"city_gpu_ms": snappedf(gpu_city / PERF_FRAMES, 0.01), "main_gpu_ms": snappedf(gpu_main / PERF_FRAMES, 0.01),
			"render_cpu_ms": snappedf(cpu / PERF_FRAMES, 0.01)}
	v.rv5_k_override = -1.0
	return out


## Board-local px to frame-image px: the board's canvas transform, then the window's stretch (the image is the window).
func _to_image(b: Control, img: Image) -> Transform2D:
	var k: Vector2 = Vector2(img.get_size()) / get_viewport().get_visible_rect().size
	return Transform2D(0.0, k, 0.0, Vector2.ZERO) * b.get_global_transform_with_canvas()


## CIE Lab (D65) of display colour `c` (sRGB).
static func _lab(c: Color) -> Vector3:
	var lin := func(u: float) -> float:
		return u / 12.92 if u <= 0.04045 else pow((u + 0.055) / 1.055, 2.4)
	var r: float = lin.call(c.r)
	var g: float = lin.call(c.g)
	var b: float = lin.call(c.b)
	var x: float = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	var y: float = 0.2126 * r + 0.7152 * g + 0.0722 * b
	var z: float = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	var f := func(t: float) -> float:
		return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var fx: float = f.call(x)
	var fy: float = f.call(y)
	var fz: float = f.call(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


## CIE76 colour difference.
static func _de(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


## Each stop colour's outline pixels in the bare frame (hue within HUE_TOL, saturated): their brightest tenth's mean
## colour against the stop colour (CIE76), and the count.
func _outline_de(img: Image, hl: RaidHoloLook) -> Dictionary:
	var out: Dictionary = {}
	var want: Dictionary = {"target": hl.target, "then": hl.then, "end": hl.end}
	var got: Dictionary = {}
	for k in want:
		got[k] = []
	var sz: Vector2i = img.get_size()
	for y in range(int(sz.y * HUD_TOP), int(sz.y * HUD_BOTTOM), 2):
		for x in range(0, sz.x, 2):
			var c: Color = img.get_pixel(x, y)
			if c.s < SAT_MIN or c.v < 0.3:
				continue
			for k2 in want:
				if _hue_d(c.h, (want[k2] as Color).h) < HUE_TOL:
					(got[k2] as Array).append(c)
	for k3 in want:
		var arr: Array = got[k3]
		arr.sort_custom(func(p: Color, q: Color) -> bool: return p.v > q.v)
		var n: int = maxi(1, arr.size() / 10)
		var mean := Color(0, 0, 0)
		for i in mini(n, arr.size()):
			mean += arr[i]
		mean = mean / float(n) if not arr.is_empty() else Color(0, 0, 0)
		var de: float = _de(Color(mean.r, mean.g, mean.b), want[k3]) if not arr.is_empty() else INF
		out[k3] = {"px": arr.size() * 4, "delta_e": snappedf(de, 0.1), "pass": de <= DE_MAX}
	return out


## Each legal cell's median colour over its inner square (the full frame) against its state's fill over the table plate
## (CIE76, at cell_fill_a since A-218): warm white free, held_fill() for the held item's legal cells, warm white x
## cell_other_k for the rest; an occupied cell is skipped (no fill).
func _cell_de(v: BRaidView, hl: RaidHoloLook, under: Image = null) -> Dictionary:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var b: BRaidBoard = v.board
	var lit: Dictionary = {}
	if b.held != "":
		for c in b.model.slots(b.held):
			lit[int(c)] = true
	var xf: Transform2D = _to_image(b, img)
	var rows: Array = []
	var errs: Array = []
	var ids: Array = RaidHoloDraw.legal_cells(b).keys()
	IdSort.sort_ids(ids)
	for c2 in ids:
		var ci: int = int(c2)
		if ci < 0 or ci >= b.centers.size() or b.cell_state(ci) == BRaidBoard.CELL_TAKEN:
			continue
		var ink: Color = hl.cell_ink(b.held != "", lit.has(ci))
		# A-218: the cell is a faint fill inside its edges (cell_fill_a x the ink's strength)
		var fill: Color = Color(ink, hl.cell_fill_a * ink.a)
		var state: String = "free"
		if b.held != "":
			state = "held_legal" if lit.has(ci) else "dim"
		var want: Color = hl.plate.lerp(Color(fill.r, fill.g, fill.b), fill.a)
		# round 2: the cell is a 2D fill over the board, so the expected colour is the fill over what is under it in the
		# bare frame (the lit body raises the board; the cell's own colour is what is checked)
		var wr: Array = []
		var wg: Array = []
		var wb: Array = []
		var rs: Array = []
		var gs2: Array = []
		var bs: Array = []
		var poly: PackedVector2Array = b.polys[ci]
		for iy in CELL_GRID:
			for ix in CELL_GRID:
				var u: float = (ix + 0.5) / CELL_GRID
				var w: float = (iy + 0.5) / CELL_GRID
				var q: Vector2 = poly[0].lerp(poly[1], u).lerp(poly[3].lerp(poly[2], u), w)
				q = b.centers[ci] + (q - b.centers[ci]) * hl.cell_inset * CELL_INNER
				var pp: Vector2 = xf * q
				if Rect2(Vector2.ZERO, Vector2(img.get_size())).has_point(pp):
					var px: Color = img.get_pixelv(Vector2i(pp))
					rs.append(px.r)
					gs2.append(px.g)
					bs.append(px.b)
					if under != null and Rect2(Vector2.ZERO, Vector2(under.get_size())).has_point(pp):
						var ex: Color = under.get_pixelv(Vector2i(pp)).lerp(Color(fill.r, fill.g, fill.b), fill.a)
						wr.append(ex.r)
						wg.append(ex.g)
						wb.append(ex.b)
		if rs.is_empty():
			continue
		IdSort.sort_ids(rs)
		IdSort.sort_ids(gs2)
		IdSort.sort_ids(bs)
		var med := Color(rs[rs.size() / 2], gs2[gs2.size() / 2], bs[bs.size() / 2])
		if not wr.is_empty():
			IdSort.sort_ids(wr)
			IdSort.sort_ids(wg)
			IdSort.sort_ids(wb)
			want = Color(wr[wr.size() / 2], wg[wg.size() / 2], wb[wb.size() / 2])
		var de: float = _de(med, want)
		errs.append(de)
		rows.append({"cell": ci, "state": state, "median_rgb": med.to_html(false), "want_rgb": want.to_html(false), "delta_e": snappedf(de, 0.1)})
	IdSort.sort_ids(errs)
	var medde: float = float(errs[errs.size() / 2]) if not errs.is_empty() else INF
	return {"cells": rows, "median_delta_e": snappedf(medde, 0.1), "pass": medde <= DE_MAX}


static func _hue_d(a: float, b: float) -> float:
	var d: float = absf(a - b) * 360.0
	return minf(d, 360.0 - d)


func _markdown() -> String:
	var s: String = "# RV5 holo parity (%s, marks %s)\n\n" % [Time.get_datetime_string_from_system(), RaidHoloLook.shared().marks_style]
	for k in ["rest", "place"]:
		if not _report.has(k):
			continue
		var r: Dictionary = _report[k]
		s += "## %s\n" % String(r["shot"])
		s += "- camera: %s\n" % JSON.stringify(r["camera"])
		if r.has("wire_falloff"):
			s += "- wire falloff max error vs the recipe curve (<= %s): %s pass %s (%s)\n" % [str(FALL_TOL), str(r["wire_falloff"]["max_err"]), str(r["wire_falloff"]["pass"]), JSON.stringify(r["wire_falloff"]["bins"])]
			s += "- stop outline colours (CIE76 <= %s): %s\n" % [str(DE_MAX), JSON.stringify(r["outline_colours"])]
		s += "- cell colours: median CIE76 %s (pass %s) %s\n" % [str(r["cell_colours"]["median_delta_e"]), str(r["cell_colours"]["pass"]), JSON.stringify(r["cell_colours"]["cells"])]
		s += "- marks on roofs: %d of %d %s\n" % [int(r["marks_on_roofs"]["on_roofs"]), int(r["marks_on_roofs"]["marks"]), JSON.stringify(r["marks_on_roofs"]["which"])]
		s += "- duplicate labels: %d %s\n\n" % [int(r["labels"]["duplicates"]), JSON.stringify(r["labels"]["facts"])]
	for k2 in ["diff_rest_mean", "diff_place_mean", "outlines"]:
		if _report.has(k2):
			s += "- %s: %s\n" % [k2, str(_report[k2])]
	if _report.has("perf"):
		s += "- frame time: %s\n" % JSON.stringify(_report["perf"])
	return s
