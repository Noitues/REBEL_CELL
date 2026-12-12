class_name StickerFxState
extends RefCounted
## STFX1 (art NF43): the state machine of one sticker, pure (no nodes, no RNG; the shard motion is hash driven in the shader).
## rest -> hover (corner peel, 150 ms out-cubic in, 120 ms back) -> lift (select / drag: 110 ms out-back, scale 1.06, tilt -2.2,
## shadow grows) -> slam (execute / drop: 90 fall + 70 squash + 60 rebound, shake, 9 dust) with the dissolve starting 130 ms in
## (520 ms of shards, ~650 ms total). A disabled sticker never lifts and never peels. A refused drop `refuse()`s: it returns, no
## dissolve. Every number comes from StickerFxCfg (the json). `land()` is MotionSkip's end state: everything settles at once.

enum Phase { REST, HOVER, LIFT, SLAM, DONE }
## The corner of the peel: the value the shader's `corner_sign` takes (-1 top-right, +1 top-left). Never a bottom corner.
const CORNER_TR := -1.0
const CORNER_TL := 1.0

var phase: Phase = Phase.REST
var disabled: bool = false
var reduce_motion: bool = false
var corner: float = CORNER_TR       ## latched on hover enter, held until hover exit
var hovered: bool = false
var focused: bool = false
var lifted: bool = false
var peel: float = 0.0               ## 0..1, what the shader's `peel` takes
var lift_k: float = 0.0             ## 0..1 (out-back may overshoot past 1)
var slam_ms: float = -1.0           ## ms since execute(); < 0 = not slammed
var persistent: bool = false        ## STFX6: a sticker that stays on screen: the slam only (fall, squash, rebound, dust), no dissolve
var q_override: float = -1.0        ## STFX5: >= 0 = a driver (the SEND IT playback) sets the dissolve progress itself
var _peel_from: float = 0.0
var _peel_to: float = 0.0
var _peel_t: float = 1.0            ## ms into the current peel move
var _peel_dur: float = 0.0
var _peel_ease: String = "out_cubic"
var _lift_from: float = 0.0
var _lift_to: float = 0.0
var _lift_t: float = 1.0
var _lift_dur: float = 0.0
var _lift_ease: String = "out_back"
var _fade_ms: float = 0.0           ## reduce_motion's dissolve: a fade of this many ms so far


## Latches the corner from where the cursor entered (`x_frac` = its x over the sticker rect's width, 0..1) and starts the peel.
func hover_enter(x_frac: float) -> void:
	if hovered or phase == Phase.SLAM or phase == Phase.DONE:
		return
	hovered = true
	corner = CORNER_TR if x_frac >= 0.5 else CORNER_TL
	_retarget_peel()


## The cursor left: the peel goes back (120 ms) and the corner unlatches.
func hover_exit() -> void:
	if not hovered:
		return
	hovered = false
	_retarget_peel()


## Keyboard / pad focus: always the top-right corner.
func focus_enter() -> void:
	if focused or phase == Phase.SLAM or phase == Phase.DONE:
		return
	focused = true
	if not hovered:
		corner = CORNER_TR
	_retarget_peel()


func focus_exit() -> void:
	if not focused:
		return
	focused = false
	_retarget_peel()


## Selected / picked up / dragged: lifts (a disabled sticker does not).
func set_lifted(on: bool) -> void:
	if on and disabled:
		return
	if on == lifted or phase == Phase.SLAM or phase == Phase.DONE:
		return
	lifted = on
	var lf: Dictionary = StickerFxCfg.section("lift")
	if on:
		_lift_move(1.0, float(lf.get("in_ms", 110.0)), String(lf.get("in_ease", "out_back")))
		phase = Phase.LIFT
	else:
		_lift_move(0.0, float(lf.get("out_ms", 140.0)), String(lf.get("out_ease", "in_out_quad")))
		phase = Phase.HOVER if (hovered or focused) else Phase.REST
	_retarget_peel()


## A disabled sticker: no lift, no peel (the kit's grey stays).
func set_disabled(on: bool) -> void:
	disabled = on
	if on:
		set_lifted(false)
	_retarget_peel()


## A refused drop or press: the sticker returns to where it was (no slam, no dissolve).
func refuse() -> void:
	set_lifted(false)


## Execute / drop: slam, then the dissolve. Returns false when there is nothing to execute (a disabled sticker).
## `stays` (STFX6): the sticker stays on screen after it is used (title verbs, sticker buttons): the slam only, then rest.
func execute(stays: bool = false) -> bool:
	if disabled or phase == Phase.SLAM or phase == Phase.DONE:
		return false
	persistent = stays
	phase = Phase.SLAM
	slam_ms = 0.0
	_fade_ms = 0.0
	return true


## STFX5: a driver scrubs the run: the slam clock `ms` and the dissolve progress `dissolve_q` (0..1) are given, nothing steps.
func scrub(ms: float, dissolve_q: float) -> void:
	slam_ms = maxf(ms, 0.0)
	q_override = clampf(dissolve_q, 0.0, 1.0)
	phase = Phase.DONE if q_override >= 1.0 else Phase.SLAM


## The sticker's run is over (dissolved): nothing of it is left to draw.
func is_done() -> bool:
	return phase == Phase.DONE


## True while anything moves (the view keeps stepping).
func is_animating() -> bool:
	return phase == Phase.SLAM or _peel_t < _peel_dur or _lift_t < _lift_dur


## True when any part of the fx replaces the sticker's own resting draw.
func is_active() -> bool:
	return phase == Phase.SLAM or phase == Phase.DONE or peel > 0.001 or lift_k > 0.001 or lifted


## MotionSkip: every move lands its end state at once (the slam completes and the sticker is gone).
func land() -> void:
	_peel_t = _peel_dur
	_lift_t = _lift_dur
	peel = _peel_to
	lift_k = _lift_to
	if phase == Phase.SLAM:
		_end_slam()


## The slam's clock ran out: a consumed sticker is done (gone), a persistent one is back at rest.
func _end_slam() -> void:
	if persistent:
		persistent = false
		slam_ms = -1.0
		phase = Phase.REST
	else:
		slam_ms = total_ms()
		phase = Phase.DONE


## Advances `dt_ms` of motion.
func step(dt_ms: float) -> void:
	if _peel_t < _peel_dur:
		_peel_t = minf(_peel_t + dt_ms, _peel_dur)
		var k: float = _peel_t / _peel_dur if _peel_dur > 0.0 else 1.0
		peel = lerpf(_peel_from, _peel_to, StickerFxCfg.ease_by(_peel_ease, k))
	if _lift_t < _lift_dur:
		_lift_t = minf(_lift_t + dt_ms, _lift_dur)
		var k2: float = _lift_t / _lift_dur if _lift_dur > 0.0 else 1.0
		lift_k = lerpf(_lift_from, _lift_to, StickerFxCfg.ease_by(_lift_ease, k2, float(StickerFxCfg.section("lift").get("overshoot", 1.4))))
	if phase == Phase.SLAM:
		slam_ms += dt_ms
		if slam_ms >= total_ms():
			_end_slam()


## Total run of execute(): slam + dissolve (ms); reduce_motion: the 120 ms fade.
func total_ms() -> float:
	if persistent:
		return float(StickerFxCfg.section("slam").get("total_ms", 220.0))
	if reduce_motion:
		return float(StickerFxCfg.section("reduce_motion").get("fade_ms", 120.0))
	return float(StickerFxCfg.section("dissolve").get("total_with_slam_ms", 650.0))


## Dissolve progress q (0..1) from the slam clock; 0 before the dissolve starts.
func q() -> float:
	if (phase != Phase.SLAM and phase != Phase.DONE) or persistent:
		return 0.0
	var d: Dictionary = StickerFxCfg.section("dissolve")
	var t0: float = float(d.get("start_after_fall_ms", 130.0))
	var dur: float = float(d.get("duration_ms", 520.0))
	if q_override >= 0.0:
		return clampf(q_override, 0.0, 1.0)
	if reduce_motion:
		return clampf(slam_ms / total_ms(), 0.0, 1.0)
	return clampf((slam_ms - t0) / dur, 0.0, 1.0)


## The pose now: {scale: Vector2, tilt_deg: float, offset: Vector2 (px), shadow: Dictionary (dx, dy, blur, alpha),
## shake: Vector2 (px), peel: float, corner: float}. Pure function of the state.
func pose() -> Dictionary:
	var lf: Dictionary = StickerFxCfg.section("lift")
	var sl: Dictionary = StickerFxCfg.section("slam")
	var sh: Dictionary = lf.get("shadow", {}) as Dictionary
	var rest: Dictionary = sh.get("rest", {}) as Dictionary
	var lsh: Dictionary = sh.get("lift", {}) as Dictionary
	var k: float = lift_k
	var sc: float = lerpf(1.0, float(lf.get("scale", 1.06)), k)
	var scale := Vector2(sc, sc)
	var tilt: float = float(lf.get("tilt_deg", -2.2)) * k
	var off_a: Array = lf.get("offset_px", [0, -6]) as Array
	var off := Vector2(float(off_a[0]), float(off_a[1])) * k
	if reduce_motion:
		tilt = 0.0
		off = Vector2.ZERO
	var shadow: Dictionary = {}
	for key: String in ["dx", "dy", "blur", "alpha"]:
		shadow[key] = lerpf(float(rest.get(key, 0.0)), float(lsh.get(key, 0.0)), clampf(k, 0.0, 1.5))
	var shake := Vector2.ZERO
	if slam_ms >= 0.0 and not reduce_motion:
		var fall: float = float(sl.get("fall_ms", 90.0))
		var squash: float = float(sl.get("squash_ms", 70.0))
		var reb: float = float(sl.get("rebound_ms", 60.0))
		var sq: Array = sl.get("squash_scale", [1.08, 0.9]) as Array
		var sqv := Vector2(float(sq[0]), float(sq[1]))
		var t: float = slam_ms
		var base_scale: float = lerpf(1.0, float(lf.get("scale", 1.06)), lift_k)
		if t < fall:
			var f: float = StickerFxCfg.ease_by(String(sl.get("fall_ease", "in_quad")), t / fall)
			scale = Vector2.ONE * lerpf(base_scale, 1.0, f)
			tilt = lerpf(float(lf.get("tilt_deg", -2.2)) * lift_k, 0.0, f)
			off = off * (1.0 - f)
			for key: String in ["dx", "dy", "blur", "alpha"]:
				shadow[key] = lerpf(float(shadow[key]), float((sl.get("shadow_impact", {}) as Dictionary).get(key, 0.0)), f)
		else:
			tilt = 0.0
			off = Vector2.ZERO
			shadow = (sl.get("shadow_impact", {}) as Dictionary).duplicate()
			var t2: float = t - fall
			if t2 < squash:
				var f2: float = StickerFxCfg.ease_by(String(sl.get("squash_ease", "out_quad")), t2 / squash)
				scale = Vector2.ONE.lerp(sqv, f2)
			elif t2 < squash + reb:
				var f3: float = StickerFxCfg.ease_by(String(sl.get("rebound_ease", "in_out_quad")), (t2 - squash) / reb)
				scale = sqv.lerp(Vector2.ONE, f3)
			else:
				scale = Vector2.ONE
			var shk: Dictionary = sl.get("shake", {}) as Dictionary
			var decay: float = float(shk.get("decay_ms", 110.0))
			if t2 < decay:
				var ax: Array = shk.get("axis", [1, 0.35]) as Array
				var amp: float = float(shk.get("px", 3.0)) * (1.0 - t2 / decay) * sin(TAU * float(shk.get("hz", 22.0)) * t2 / 1000.0)
				shake = Vector2(float(ax[0]), float(ax[1])) * amp
			var dq: float = q()
			shadow["alpha"] = float(shadow.get("alpha", 0.0)) * (1.0 - clampf(dq / float(StickerFxCfg.section("dissolve").get("shadow_fade_share", 0.3)), 0.0, 1.0))
	return {"scale": scale, "tilt_deg": tilt, "offset": off, "shadow": shadow, "shake": shake, "peel": peel, "corner": corner}


## The dust puffs at slam time `slam_ms` for a sticker rect of `size` (px): an Array of {pos: Vector2 (rect space), radius: float,
## alpha: float}. Hash driven: the same sticker size gives the same puffs.
func dust(size: Vector2) -> Array:
	var out: Array = []
	if slam_ms < 0.0 or reduce_motion:
		return out
	var sl: Dictionary = StickerFxCfg.section("slam")
	var d: Dictionary = sl.get("dust", {}) as Dictionary
	var fall: float = float(sl.get("fall_ms", 90.0))
	var life: float = float(d.get("life_ms", 260.0))
	var t: float = slam_ms - fall
	if t < 0.0 or t > life:
		return out
	var k: float = StickerFxCfg.ease_by(String(d.get("ease", "out_quad")), t / life)
	var n: int = int(d.get("count", 9))
	var rr: Array = d.get("radius_px", [3.0, 9.0]) as Array
	var tr: Array = d.get("travel_px", [14.0, 34.0]) as Array
	for i in n:
		# Along the bottom edge and the lower sides, fanned outward: x spread by index, direction from the hash.
		var fx: float = (float(i) + 0.5) / float(n)
		var start := Vector2(size.x * fx, size.y * (1.0 - 0.15 * absf(fx - 0.5) * 2.0))
		var ang: float = lerpf(-0.2, PI + 0.2, fx) + (StickerFxCfg.hash_ik(i, 11) - 0.5) * 0.5
		var dir := Vector2(-cos(ang), sin(ang))
		var travel: float = lerpf(float(tr[0]), float(tr[1]), StickerFxCfg.hash_ik(i, 12))
		var radius: float = lerpf(float(rr[0]), float(rr[1]), StickerFxCfg.hash_ik(i, 13))
		out.append({"pos": start + dir * travel * k, "radius": radius * (0.6 + 0.4 * k), "alpha": float(d.get("alpha", 0.5)) * (1.0 - k)})
	return out


func _retarget_peel() -> void:
	var pl: Dictionary = StickerFxCfg.section("peel")
	var target: float = 0.0
	if not disabled:
		if lifted:
			target = float(pl.get("drag_peel", 0.12))
		elif hovered or focused:
			target = 0.5 if reduce_motion else 1.0
	else:
		target = float(pl.get("disabled_peel", 0.0))
	if absf(target - _peel_to) < 0.0001 and _peel_t >= _peel_dur:
		return
	_peel_from = peel
	_peel_to = target
	_peel_t = 0.0
	if reduce_motion:
		_peel_dur = 0.0
		peel = target
		return
	var rising: bool = target > peel
	_peel_dur = float(pl.get("hover_in_ms", 150.0)) if rising else float(pl.get("hover_out_ms", 120.0))
	_peel_ease = String(pl.get("hover_in_ease", "out_cubic")) if rising else String(pl.get("hover_out_ease", "in_out_quad"))


func _lift_move(target: float, dur: float, ease_name: String) -> void:
	_lift_from = lift_k
	_lift_to = target
	_lift_t = 0.0
	_lift_dur = 0.0 if reduce_motion else dur
	_lift_ease = ease_name
	if reduce_motion:
		lift_k = target
