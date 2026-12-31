class_name BRoomFx
extends Control
## Art lane B (transitions v6 T3 / T4): the 0/1 bits between the netrun room and its screens, an overlay over the game's body,
## view only. T3: bits stream out of the room and draw the ring clockwise from 12 as they land, then the board comes up. T4: only the
## wheel breaks to bits that pour into the room; the reward page blooms from the room; on close it goes back into the room while each
## reward flies as bits to where it lands (the purse, the deck); the loss page rises from the screen bottom as bits and types on.
## Each effect is a job on its own clock (`hold` + `seek` for captures); one press (MotionSkip) lands every job's end state.
## Bits are placed by a hash of their index (no RNG: view only, the same every time). Every time is CityConfig zr_mo_*.

const K_T3 := &"t3"
const K_WHEEL := &"wheel_out"
const K_BLOOM := &"bloom"
## SC3's art seams on the reward screen (docs/handoff/STATE_screens.md SC3).
const SEAM_ROOT := &"page_root"
const SEAM_ALPHA := &"set_page_alpha"
const SEAM_PRINTOUT := &"printout"
const SEAM_REVEAL := &"set_reveal"
const K_CLOSE := &"close"
const K_LOSS := &"loss"
const K_FRONT := &"front"
## PCN2: the room sticker's bits fly to the wheel center (NR13); the reward page rises from the bottom (CB27).
const K_FLY := &"fly"
const K_RISE := &"rise"
## The two glyphs a bit draws.
const GLYPHS: Array[String] = ["0", "1"]
## The share of the wheel's break in which its bits set off (each then flies the rest of it).
const STAGGER_SHARE := 0.5
## The pages' eases (their transition is CityConfig zr_mo_page_trans): the board up, the given-up board out, the bloom, the page
## back into the room, the loss page rising (v6 T3 / T4).
const BOARD_EASE := Tween.EASE_OUT
const WHEEL_EASE := Tween.EASE_IN
const BLOOM_EASE := Tween.EASE_OUT
const CLOSE_EASE := Tween.EASE_IN
const LOSS_EASE := Tween.EASE_OUT
## The bits' curves: pouring into the room (ease-in), flying to the purse and the deck (in-out), each T3 bit's flight to the rim.
const BIT_TRANS := Tween.TRANS_QUAD
const BIT_POUR_EASE := Tween.EASE_IN
const BIT_FLY_EASE := Tween.EASE_IN_OUT
const RING_TRANS := Tween.TRANS_SINE
const RING_EASE := Tween.EASE_IN_OUT
## The jack's room fronts to (or from) bits.
const FRONT_EASE := Tween.EASE_OUT

var cfg: CityConfig = null
## Captures: the clocks stand still (`seek` drives them).
var hold: bool = false
var _jobs: Array[Dictionary] = []
## PCN2: a press landed the jobs (the fight entry then lands its end state at once).
var skipped: bool = false


func _init() -> void:
	name = "RoomFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cfg = CityView3D.CONFIG
	MotionSkip.register(self)


## True while any job plays.
func playing() -> bool:
	return not _jobs.is_empty()


## The kinds of the jobs playing.
func kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for j: Dictionary in _jobs:
		out.append(j["kind"])
	return out


## The longest job's length (1x seconds).
func length() -> float:
	var m: float = 0.0
	for j: Dictionary in _jobs:
		m = maxf(m, float(j["dur"]))
	return m


## Seconds of job kind `k` at 1x.
static func duration(c: CityConfig, k: StringName) -> float:
	match k:
		K_T3:
			return c.zr_mo_t3_s
		K_WHEEL:
			return c.zr_mo_wheel_bits_s
		K_BLOOM:
			return c.zr_mo_bloom_from_s + c.zr_mo_bloom_s
		K_CLOSE:
			return maxf(c.zr_mo_close_s, c.zr_mo_reward_bits_s)
		K_LOSS:
			return c.zr_mo_loss_from_s + c.zr_mo_loss_rise_s + c.zr_mo_loss_type_s
		K_FRONT:
			return c.zr_mo_front_s
		K_FLY:
			return Motion.seconds_live(&"pcn2_bits_fly")
		K_RISE:
			return Motion.seconds_live(&"pcn2_win_rise")
	return 0.0


## T3: bits from the room at `from` (px, this overlay's) build the ring of a wheel at `centre` `radius` px; the board `board`
## (the fight's screen) comes up behind them. `done` when it lands.
func t3(from: Vector2, centre: Vector2, radius: float, board: Control, done: Callable = Callable()) -> void:
	_add(K_T3, {"from": from, "c": centre, "r": radius, "node": board}, done)


## T4: the wheel at `centre` (`r_in`..`r_out` px) breaks to bits that pour into the room at `to`; `board` (the fight's screen, given
## up by the game) fades and is freed at the end.
func wheel_out(centre: Vector2, r_in: float, r_out: float, to: Vector2, board: Control, done: Callable = Callable()) -> void:
	_add(K_WHEEL, {"c": centre, "r0": r_in, "r1": r_out, "to": to, "node": board, "free": true}, done)


## T4 won: the page `page` blooms from the room at `from`. A reward screen with SC3's seams (`page_root()`) blooms its page
## under the frame's scrim, its alpha through `set_page_alpha` (STATE_screens.md SC3 seam 1).
func bloom(from: Vector2, page: Control, done: Callable = Callable()) -> void:
	var d: Dictionary = {"from": from, "node": page, "root": page.has_method(SEAM_ROOT)}
	_alpha(d, 0.0)
	_add(K_BLOOM, d, done)


## T4 close: the page `page` (given up by the game) goes back into the room at `to` and is freed; bits fly from it to each of
## `targets` (px: the purse, the deck), each stream from `sources[i]` when given (the reward item on the page; else the page's
## middle); `done` when it has gone.
func close_page(page: Control, to: Vector2, targets: Array[Vector2], done: Callable = Callable(), sources: Array[Vector2] = []) -> void:
	_add(K_CLOSE, {"to": to, "node": page, "free": true, "targets": targets, "sources": sources}, done)


## PCN2 NR13: the room sticker's bits (the room's px from `from`, asked each frame: the camera moves) fly to the wheel center `to`.
func fly(from: Callable, to: Vector2, done: Callable = Callable()) -> void:
	skipped = false
	_add(K_FLY, {"from_fn": from, "to": to}, done)


## PCN2 CB27: the page `page` rises from the screen bottom (its alpha at once) as bits and settles; `done` when it has.
func rise(page: Control, done: Callable = Callable()) -> void:
	var d: Dictionary = {"node": page, "root": page.has_method(SEAM_ROOT)}
	_alpha(d, 1.0)
	_add(K_RISE, d, done)


## The jack's REVEAL (v6 T1 K9) or its reverse (T5 K3): the front of the room at `at` breaks to bits that scatter (`closing`
## false) or gathers from bits back into the room (`closing` true).
func front(at: Vector2, closing: bool) -> void:
	_add(K_FRONT, {"at": at, "closing": closing}, Callable())


## T4 lost: the loss page `page` rises from the screen bottom as bits and types on.
## With SC3's seams the page under the scrim rises and its printout types in by `set_reveal` (stamp at 1).
func loss_page(page: Control, done: Callable = Callable()) -> void:
	var d: Dictionary = {"node": page, "root": page.has_method(SEAM_ROOT)}
	_alpha(d, 0.0)
	_add(K_LOSS, d, done)


func _add(k: StringName, data: Dictionary, done: Callable) -> void:
	var j: Dictionary = {"kind": k, "t": 0.0, "dur": duration(cfg, k), "data": data, "done": done}
	if not BStreetMotion.animates():
		_end_job(j)
		return
	_jobs.append(j)
	_apply(j)
	queue_redraw()


## Captures: every job at `sec` seconds (1x).
func seek(sec: float) -> void:
	for j: Dictionary in _jobs:
		j["t"] = clampf(sec, 0.0, float(j["dur"]))
		_apply(j)
	queue_redraw()


func _process(delta: float) -> void:
	if _jobs.is_empty() or hold:
		return
	var step: float = delta * maxf(Motion.speed, Motion.SPEED_MIN)
	for j: Dictionary in _jobs.duplicate():
		j["t"] = float(j["t"]) + step
		if float(j["t"]) >= float(j["dur"]):
			_jobs.erase(j)
			_end_job(j)
		else:
			_apply(j)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if playing() and not hold:
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing()


## MotionSkip: a press lands every job's end state.
func complete_motion() -> void:
	skipped = true
	var js: Array[Dictionary] = _jobs.duplicate()
	_jobs.clear()
	for j: Dictionary in js:
		_end_job(j)
	queue_redraw()


func _end_job(j: Dictionary) -> void:
	j["t"] = float(j["dur"])
	_apply(j)
	var n: Control = _node_of(j["data"])
	if n != null:
		if bool((j["data"] as Dictionary).get("free", false)):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.queue_free()
		else:
			_alpha(j["data"], 1.0)
			n.scale = Vector2.ONE
			n.position = Vector2.ZERO
			_reveal(j["data"], n, 1.0)
	var done: Callable = j["done"]
	if done.is_valid():
		done.call()


# ---------------------------------------------------------------- the jobs' nodes

func _apply(j: Dictionary) -> void:
	var d: Dictionary = j["data"]
	var t: float = float(j["t"])
	var n: Control = _node_of(d)
	if n == null:
		return
	var tr: Tween.TransitionType = cfg.zr_mo_page_trans
	match j["kind"]:
		K_T3:
			n.modulate.a = CityZoomMotion.eased((t - cfg.zr_mo_t3_board_from_s) / maxf(cfg.zr_mo_t3_board_s, 0.001), tr, BOARD_EASE)
		K_WHEEL:
			n.modulate.a = 1.0 - CityZoomMotion.eased(t / maxf(float(j["dur"]) * 0.5, 0.001), tr, WHEEL_EASE)
		K_BLOOM:
			var k: float = CityZoomMotion.eased((t - cfg.zr_mo_bloom_from_s) / maxf(cfg.zr_mo_bloom_s, 0.001), tr, BLOOM_EASE)
			_scale_about(n, d["from"], k)
			_alpha(d, k)
		K_CLOSE:
			var k2: float = 1.0 - CityZoomMotion.eased(t / maxf(cfg.zr_mo_close_s, 0.001), tr, CLOSE_EASE)
			_scale_about(n, d["to"], k2)
			n.modulate.a = k2
		K_RISE:
			var rr: float = CityZoomMotion.eased(t / maxf(float(j["dur"]), 0.001), tr, LOSS_EASE)
			n.position = Vector2(0.0, (1.0 - rr) * size.y)
		K_LOSS:
			var r: float = CityZoomMotion.eased((t - cfg.zr_mo_loss_from_s) / maxf(cfg.zr_mo_loss_rise_s, 0.001), tr, LOSS_EASE)
			_alpha(d, 1.0 if r > 0.0 else 0.0)
			n.position = Vector2(0.0, (1.0 - r) * size.y)
			_reveal(d, n, (t - cfg.zr_mo_loss_from_s - cfg.zr_mo_loss_rise_s) / maxf(cfg.zr_mo_loss_type_s, 0.001))


## Scales `n` by `k` about the overlay point `at` (its pivot there).
func _scale_about(n: Control, at: Vector2, k: float) -> void:
	n.pivot_offset = at - n.global_position + global_position
	n.scale = Vector2.ONE * maxf(k, 0.001)


## Types `n`'s labels on: share `k` (0..1) of their characters shown.
static func _type_on(n: Node, k: float) -> void:
	for ch in n.get_children():
		var l := ch as Label
		if l != null:
			l.visible_ratio = clampf(k, 0.0, 1.0)
		_type_on(ch, k)


# ---------------------------------------------------------------- the bits

func _draw() -> void:
	var font: Font = get_theme_default_font()
	var px: int = cfg.zr_mo_bit_px
	for j: Dictionary in _jobs:
		var d: Dictionary = j["data"]
		var t: float = float(j["t"])
		match j["kind"]:
			K_T3:
				_draw_t3(font, px, d, t)
			K_WHEEL:
				var n: int = cfg.zr_mo_bits_n
				var dur: float = float(j["dur"])
				for i in n:
					var a: float = TAU * hash01(i, 1)
					var rr: float = lerpf(float(d["r0"]), float(d["r1"]), hash01(i, 2))
					var p0: Vector2 = (d["c"] as Vector2) + Vector2.from_angle(a) * rr
					var t0: float = hash01(i, 3) * dur * STAGGER_SHARE
					var u: float = CityZoomMotion.eased((t - t0) / maxf(dur * (1.0 - STAGGER_SHARE), 0.001), BIT_TRANS, BIT_POUR_EASE)
					if t >= t0 and u < 1.0:
						_bit(font, px, p0.lerp(d["to"], u), i, Palette.TERMINAL_TEXT, 1.0 - u * 0.5)
			K_BLOOM:
				var k: float = (t - cfg.zr_mo_bloom_from_s) / maxf(cfg.zr_mo_bloom_s, 0.001)
				if k > 0.0 and k < 1.0:
					for i in int(cfg.zr_mo_bits_n * 0.5):
						var dir: Vector2 = Vector2.from_angle(TAU * hash01(i, 4))
						_bit(font, px, (d["from"] as Vector2) + dir * size.y * 0.4 * k * hash01(i, 5), i, Palette.CELL_ACID, 1.0 - k)
			K_CLOSE:
				var tg: Array = d["targets"]
				var kb: float = CityZoomMotion.eased(t / maxf(cfg.zr_mo_reward_bits_s, 0.001), BIT_TRANS, BIT_FLY_EASE)
				if kb < 1.0:
					var src: Array = d.get("sources", [])
					for ti in tg.size():
						var c0: Vector2 = src[ti] if ti < src.size() else size * 0.5
						for i in int(cfg.zr_mo_bits_n * 0.25):
							var jit: Vector2 = Vector2(hash01(i, 6 + ti) - 0.5, hash01(i, 9 + ti) - 0.5) * size.y * 0.25
							var arc: Vector2 = Vector2(0.0, -size.y * 0.15) * sin(kb * PI)
							_bit(font, px, (c0 + jit).lerp(tg[ti], kb) + arc, i, Palette.CELL_ACID, 1.0)
			K_FRONT:
				var kf: float = CityZoomMotion.eased(t / maxf(cfg.zr_mo_front_s, 0.001), BIT_TRANS, FRONT_EASE)
				if kf < 1.0:
					var out: float = 1.0 - kf if bool(d["closing"]) else kf
					for i in cfg.zr_mo_front_bits_n:
						var dir: Vector2 = Vector2.from_angle(TAU * hash01(i, 11))
						var p: Vector2 = (d["at"] as Vector2) + dir * cfg.zr_mo_front_spread_px * out * hash01(i, 12)
						_bit(font, px, p, i, Palette.TERMINAL_TEXT, 1.0 - kf)
			K_FLY:
				# PCN2: the bits leave the room one after another (the first half of the job) and each flies the rest
				var from_p: Vector2 = (d["from_fn"] as Callable).call() if (d["from_fn"] as Callable).is_valid() else size * 0.5
				var dur_f: float = float(j["dur"])
				for i in cfg.zr_mo_bits_n:
					var t1: float = hash01(i, 41) * dur_f * STAGGER_SHARE
					var uf: float = CityZoomMotion.eased((t - t1) / maxf(dur_f * (1.0 - STAGGER_SHARE), 0.001), BIT_TRANS, BIT_FLY_EASE)
					if t >= t1 and uf < 1.0:
						var spread: Vector2 = (Vector2(hash01(i, 42), hash01(i, 43)) - Vector2(0.5, 0.5)) * size.y * 0.12
						_bit(font, px, (from_p + spread).lerp(d["to"], uf), i, Palette.TERMINAL_TEXT, 1.0)
			K_RISE:
				var rs: float = float(j["t"]) / maxf(float(j["dur"]), 0.001)
				if rs > 0.0 and rs < 1.0:
					for i in cfg.zr_mo_bits_n:
						_bit(font, px, Vector2(size.x * hash01(i, 7), size.y * (1.0 - rs * hash01(i, 8))), i, Palette.TERMINAL_TEXT, 1.0 - rs)
			K_LOSS:
				var r: float = (t - cfg.zr_mo_loss_from_s) / maxf(cfg.zr_mo_loss_rise_s, 0.001)
				if r > 0.0 and r < 1.0:
					for i in cfg.zr_mo_bits_n:
						var x: float = size.x * hash01(i, 7)
						var y: float = size.y * (1.0 - r * hash01(i, 8))
						_bit(font, px, Vector2(x, y), i, Palette.TERMINAL_TEXT, 1.0 - r)


## T3: each bit leaves the room at its own time, flies zr_mo_bit_flight_s (ease out of the room, ease in at the rim) and lands on
## the rim clockwise from 12; the ring drawn as far as the bits have landed.
func _draw_t3(font: Font, px: int, d: Dictionary, t: float) -> void:
	var n: int = cfg.zr_mo_bits_n
	var from: Vector2 = d["from"]
	var c: Vector2 = d["c"]
	var r: float = float(d["r"])
	var fl: float = cfg.zr_mo_bit_flight_s
	var span: float = maxf(cfg.zr_mo_t3_bits_to_s - cfg.zr_mo_t3_bits_from_s - fl, 0.001)
	var landed: float = clampf((t - cfg.zr_mo_t3_bits_from_s - fl) / span, 0.0, 1.0)
	if landed > 0.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * landed, maxi(8, int(64.0 * landed)), Palette.TERMINAL_TEXT, float(px) * 0.4, true)
	for i in n:
		var t0: float = cfg.zr_mo_t3_bits_from_s + span * float(i) / maxf(float(n - 1), 1.0)
		var u: float = (t - t0) / maxf(fl, 0.001)
		if u <= 0.0 or u >= 1.0:
			continue
		var to: Vector2 = c + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / float(n)) * r
		var k: float = CityZoomMotion.eased(u, RING_TRANS, RING_EASE)
		_bit(font, px, from.lerp(to, k), i, Palette.TERMINAL_TEXT, 1.0)


func _bit(font: Font, px: int, at: Vector2, i: int, col: Color, a: float) -> void:
	draw_string(font, at - Vector2(px * 0.3, -px * 0.35), GLYPHS[i % GLYPHS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(col, clampf(a, 0.0, 1.0)))


## A share 0..1 from the bit index `i` and a channel `salt` (a fixed hash: the same bits every time; no RNG in a view).
static func hash01(i: int, salt: int) -> float:
	var v: float = sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return v - floor(v)


## A job's node, or null once it has been freed (read as a Variant first: a freed instance must not be typed).
static func _node_of(d: Dictionary) -> Control:
	var v: Variant = d.get("node", null)
	if v == null or not is_instance_valid(v):
		return null
	if bool(d.get("root", false)):
		# SC3: the page under the frame, asked each frame (the screen rebuilds it on a press)
		var p: Variant = (v as Object).call(SEAM_ROOT)
		return p as Control if p != null and is_instance_valid(p) else null
	return v as Control


## The job's page alpha: SC3's `set_page_alpha` when the screen has it, else the node's own.
static func _alpha(d: Dictionary, a: float) -> void:
	var v: Variant = d.get("node", null)
	if v == null or not is_instance_valid(v):
		return
	if bool(d.get("root", false)) and (v as Object).has_method(SEAM_ALPHA):
		(v as Object).call(SEAM_ALPHA, a)
		return
	var n: Control = _node_of(d)
	if n != null:
		n.modulate.a = a


## Types the page on to share `k`: SC3's loss printout by `set_reveal` when the screen has one, else every label of `n`.
static func _reveal(d: Dictionary, n: Control, k: float) -> void:
	var v: Variant = d.get("node", null)
	if bool(d.get("root", false)) and v != null and is_instance_valid(v) and (v as Object).has_method(SEAM_PRINTOUT):
		var pr: Variant = (v as Object).call(SEAM_PRINTOUT)
		if pr != null and is_instance_valid(pr) and (pr as Object).has_method(SEAM_REVEAL):
			(pr as Object).call(SEAM_REVEAL, clampf(k, 0.0, 1.0))
			return
	_type_on(n, k)
