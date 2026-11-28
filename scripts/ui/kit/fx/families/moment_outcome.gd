class_name FxMomentOutcome
extends FxFamilyPlayer
## FX2 family 18, moment_outcome (batch E): a Moment (combat loss, raid HELD / LOST, level up, heat band up, campaign
## end). The only screen-wide family (Moment = VfxTier T4), and once per screen (designer 5A): a second Moment asked of
## the same host is refused (`play` returns null, the caller shows its end state) until the screen is new
## (`clear_screen`). The word is the screen's (already translated, `ctx.word`) in its owner's colour (`ctx.color`: ours
## acid, the loss magenta, a corp's its colour); the screen's own result shows under it the whole time (information
## first) and the Moment clears itself fast at its end (a leave eases in). Options (content/config/fx/families/
## moment_outcome.tres):
##   A ink stamp: a rubber stamp the size of the screen's middle comes down (its shadow tightening), thunks (hit-stop,
##     the big shake), ink sprays out to the edges (part `spray`), the word sits in its rough frame and the owner's
##     colour soaks in from the screen's edges (part `soak`); it lifts off.
##   B spray stencil: the screen dims (part `scrim`), the word is sprayed on letter by letter on twos through a stencil
##     (overspray halo, part `spray`), a hit-stop on the last letter, then drips run down from the letters (part `drip`);
##     it wipes off.
##   C poster slam: a paper poster with the word block-printed in the owner's colour slams down from the camera (back-out,
##     hit-stop, the biggest shake), paste splats out of its edges (part `paste`), a corner flaps and lies down again; it
##     tears off upward.
## ctx: seed, word, color, at (the centre, host px; default the host's centre), shake, budget (s).

const PATH := "res://content/config/fx/families/moment_outcome.tres"
## The host meta that marks a screen that has had its Moment.
const ONCE_META := &"fx_moment_outcome_played"
## The share of the play the Moment takes to clear itself at its end.
const LEAVE_SHARE := 0.14
## The word's size: a share of the host's height (display face), and its frame's padding (share of the size).
const WORD_H_K := 0.2
const FRAME_PAD_K := 0.35
## A: the stamp's travel (scale at the start of its fall).
const A_FROM_SCALE := 1.6
## C: the poster's size (share of the host) and the scale it slams down from.
const C_POSTER_K := Vector2(0.62, 0.42)
const C_FROM_SCALE := 1.3
## C: the corner flap (radians at most) over the settle.
const C_FLAP := 0.5
## B: the share of the anticipation the screen dims over before the first letter is sprayed.
const B_LAY_FROM := 0.3
## Pieces fall this far (px) by the end of their life.
const FALL_PX := 40.0

static var _opts: FxFamilyOptions = null

var _word: String = ""
var _col: Color = Palette.CELL_ACID
var _at: Vector2 = Vector2.ZERO


## The family's options (loaded once; `use_options` swaps in a lab's duplicate).
static func options() -> FxFamilyOptions:
	if _opts == null:
		_opts = load(PATH) as FxFamilyOptions
	return _opts


## Uses `o` instead of the file (null: back to the file).
static func use_options(o: FxFamilyOptions) -> void:
	_opts = o


## True when `host` has had its Moment (a second one is refused).
static func played_on(host: Node) -> bool:
	return host != null and host.has_meta(ONCE_META)


## A new screen: `host` may have its Moment again (a view rebuilt for a new screen calls it).
static func clear_screen(host: Node) -> void:
	if host != null and host.has_meta(ONCE_META):
		host.remove_meta(ONCE_META)


## The shake (px) of option `o` at real time `at` of timeline `tl` (seed `seed`): from the contact (the hit-stop's
## start), decaying, held to the tier's cap and cut by its settle time. Pure.
static func shake_for(o: FxEventData, tl: Dictionary, seed: int, at: float) -> Vector2:
	var tr_: FxTierData = FxKit.config().tier(o.tier)
	var since: float = at - phase_start(tl, 1)
	return shake_of(seed, o.shake_px, o.shake_hz, o.shake_decay, since, tr_.shake_settle_ms / FxKit.MS, tr_.shake_cap_px())


## The pieces option `o` throws (each part's count held to its tier's debris cap): {kind: count}. Pure.
static func debris(o: FxEventData) -> Dictionary:
	var tr_: FxTierData = FxKit.config().tier(o.tier)
	var out: Dictionary = {}
	for d in o.effects:
		out[d.kind] = mini(d.count, tr_.debris_max)
	return out


## Plays variant `v` (empty: the config's) on `host`, or returns null when motion does not play (reduce effects,
## headless, the budget entry switched off, or `host` has had its Moment): the caller shows the end state.
static func play(host: Control, ctx: Dictionary, v: StringName = &"", own_input: bool = false) -> FxMomentOutcome:
	var set_: FxFamilyOptions = options()
	var vv: StringName = set_.variant if v == &"" else v
	var o: FxEventData = set_.option(vv)
	if o == null or played_on(host):
		return null
	host.set_meta(ONCE_META, true)  # the screen has had its Moment even when it shows only its end state
	if not Motion.live(o.budget_motion):
		return null
	var tl: Dictionary = timeline(o, float(ctx.get("budget", -1.0)))
	if float(tl[&"total"]) <= 0.0:
		return null
	var p := FxMomentOutcome.new()
	p.name = "FxMomentOutcome"
	p.own_input = own_input
	p.begin(o, vv, ctx, host, tl)
	return p


func _setup() -> void:
	_word = String(ctx.get("word", ""))
	_col = ctx.get("color", Palette.CELL_ACID) as Color
	_at = ctx.get("at", size * 0.5) as Vector2
	if not ctx.has("at"):
		_at = (get_parent() as Control).size * 0.5


func shake_at(at: float) -> Vector2:
	return shake_for(opt, times, seed_n(), at)


## 0..1 through the leave at the end (the Moment clears itself, easing in).
func _leave() -> float:
	var l0: float = total() * (1.0 - LEAVE_SHARE)
	var u: float = clampf((t - l0) / maxf(total() * LEAVE_SHARE, 0.001), 0.0, 1.0)
	return u * u


func _draw() -> void:
	if _done or opt == null:
		return
	match variant:
		&"A":
			_draw_a()
		&"B":
			_draw_b()
		&"C":
			_draw_c()


func _font_px() -> int:
	return maxi(8, roundi(size.y * WORD_H_K))


func _word_at(c: Vector2, px: int, col: Color, rot: float = 0.0, sc: float = 1.0, chars: int = -1) -> Rect2:
	var font: Font = Palette.display()
	var w: float = font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var shown: String = _word if chars < 0 else _word.substr(0, chars)
	draw_set_transform(c, rot, Vector2(sc, sc))
	draw_string(font, Vector2(-w * 0.5, px * 0.36), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return Rect2(c - Vector2(w, px) * 0.5 * sc, Vector2(w, px) * sc)


## A: the stamp comes down, thunks, sprays, soaks, lifts.
func _draw_a() -> void:
	var sd: int = seed_n()
	var ph: Array = phase_at(times, t)
	var i: int = ph[0]
	var u: float = ph[1]
	var leave: float = _leave()
	var px: int = _font_px()
	var rot: float = (FxKit.h(sd, 1) - 0.5) * 0.12
	var a: float = 1.0 - leave
	if i == 0:
		var e: float = eased(u, opt.anticipation_trans, opt.anticipation_ease)
		var sc: float = lerpf(A_FROM_SCALE, 1.0, e)
		# the stamp's shadow tightens as it comes down; the word is not inked yet
		var r: Rect2 = _frame(px, sc)
		draw_rect(r.grow(px * 0.2 * (1.0 - e)), Color(Palette.SHADOW, 0.25 + 0.35 * e))
		return
	var soak: FxEffectData = FxFamilyOptions.part(opt, &"soak")
	if soak != null:
		var su: float = clampf((t - phase_start(times, 2)) / maxf(float(times[&"imp"]) + float(times[&"set"]), 0.001), 0.0, 1.0)
		_vignette(Color(_col, soak.color.a * eased(su, Tween.TRANS_EXPO, Tween.EASE_OUT) * a), soak.size_px)
	if i == 1:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.PAPER, VfxTier.clamp_alpha(VfxTier.T4, 0.35) * (1.0 - u)))
	var sp: FxEffectData = FxFamilyOptions.part(opt, &"spray")
	if sp != null:
		var su2: float = clampf((t - phase_start(times, 1)) / maxf(float(times[&"hit"]) + float(times[&"imp"]), 0.001), 0.0, 1.0)
		var n: int = mini(sp.count, tier.debris_max)
		_spray_ring(sp, su2, sd, n, a)
	var fr: Rect2 = _frame(px, 1.0)
	var ink := Color(_col, a)
	_rough_frame(fr, ink, sd, maxf(4.0, px * 0.08))
	_word_at(_at, px, ink, rot)


func _frame(px: int, sc: float) -> Rect2:
	var w: float = Palette.display().get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pad: float = px * FRAME_PAD_K
	var r := Rect2(_at - Vector2(w * 0.5 + pad, px * 0.5 + pad), Vector2(w + pad * 2.0, px + pad * 2.0))
	return Rect2(_at + (r.position - _at) * sc, r.size * sc)


## A stamp's frame: four inked bars with seeded gaps (the rubber did not take everywhere).
func _rough_frame(r: Rect2, ink: Color, sd: int, w: float) -> void:
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		var a0: Vector2 = corners[k]
		var b0: Vector2 = corners[(k + 1) % 4]
		var segs: int = 6
		for s in segs:
			if FxKit.h(sd, 200 + k * 10 + s) < 0.18:
				continue
			draw_line(a0.lerp(b0, float(s) / segs), a0.lerp(b0, float(s + 1) / segs), ink, w)


## Ink thrown from the stamp out toward the edges: `n` drops, streaking while fast.
func _spray_ring(d: FxEffectData, u: float, sd: int, n: int, a: float) -> void:
	var e: float = 1.0 - pow(1.0 - u, 3.0)
	var reach: float = size.length() * 0.5 * d.spread_px / 100.0
	for k in n:
		var ang: float = FxKit.h(sd, 300 + k) * TAU
		var dist: float = reach * (0.25 + 0.75 * FxKit.h(sd, 400 + k)) * e
		var v: Vector2 = Vector2.from_angle(ang)
		var p: Vector2 = _at + Vector2(v.x * 1.6, v.y) * dist
		var s: float = d.size_px * (0.4 + FxKit.h(sd, 500 + k))
		var col := Color(_col if k % 4 else d.color_2, a)
		if 1.0 - e > 0.2:
			draw_line(p - Vector2(v.x * 1.6, v.y) * dist * 0.25 * (1.0 - e), p, col, s * 0.7)
		draw_circle(p, s * 0.5, col)


## The owner's colour soaking in from the edges (bands, each fainter toward the centre).
func _vignette(col: Color, band: float) -> void:
	var bands: int = 6
	for k in bands:
		var g: float = band * float(k) / bands
		var c := Color(col, col.a * (1.0 - float(k) / bands) / bands * 2.0)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, g + 1.0)), c)
		draw_rect(Rect2(Vector2(0.0, size.y - g - 1.0), Vector2(size.x, g + 1.0)), c)
		draw_rect(Rect2(Vector2.ZERO, Vector2(g + 1.0, size.y)), c)
		draw_rect(Rect2(Vector2(size.x - g - 1.0, 0.0), Vector2(g + 1.0, size.y)), c)


## B: the screen dims, the word is sprayed on letter by letter, holds on the last, drips.
func _draw_b() -> void:
	var sd: int = seed_n()
	var leave: float = _leave()
	var a: float = 1.0 - leave
	var scrim: FxEffectData = FxFamilyOptions.part(opt, &"scrim")
	if scrim != null:
		var su: float = clampf(t / maxf(float(times[&"ant"]) * B_LAY_FROM, 0.001), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(scrim.color, scrim.color.a * su * a))
	var ph: Array = phase_at(times, t)
	var i: int = ph[0]
	var px: int = _font_px()
	var n: int = _word.length()
	# the letters are laid through the anticipation after the dim (on twos); the hit-stop holds on the last one
	var lay0: float = float(times[&"ant"]) * B_LAY_FROM
	var lay_s: float = float(times[&"ant"]) - lay0
	var shown: int = n
	if i == 0:
		if t < lay0:
			return
		shown = clampi(ceili(drawn((t - lay0) / maxf(lay_s, 0.001), lay_s, tier.drawn_fps) * n), 1, n)
	var sp: FxEffectData = FxFamilyOptions.part(opt, &"spray")
	var r: Rect2 = _word_at(_at, px, Color(Palette.INK, 0.0))
	var cw: float = r.size.x / maxf(n, 1)
	if sp != null:
		# the overspray: a soft halo under each laid letter, speckle round it
		for c in shown:
			var cc: Vector2 = Vector2(r.position.x + cw * (c + 0.5), _at.y)
			for g in 3:
				draw_circle(cc, px * (0.45 + 0.12 * g), Color(_col, 0.07 * a))
			for k in mini(sp.count / maxi(n, 1), tier.debris_max):
				var ang: float = FxKit.h(sd, 600 + c * 40 + k) * TAU
				var dist: float = px * (0.35 + 0.5 * FxKit.h(sd, 700 + c * 40 + k))
				draw_circle(cc + Vector2.from_angle(ang) * dist, sp.size_px * (0.3 + FxKit.h(sd, 800 + c * 40 + k)), Color(_col, 0.8 * a))
	_word_at(_at + Vector2(3.0, 4.0), px, Color(Palette.INK, 0.6 * a), 0.0, 1.0, shown)
	_word_at(_at, px, Color(_col, a), 0.0, 1.0, shown)
	var dr: FxEffectData = FxFamilyOptions.part(opt, &"drip")
	if dr != null and i == 3:
		var du: float = ph[1]
		for k in mini(dr.count, tier.debris_max):
			var x: float = r.position.x + r.size.x * FxKit.h(sd, 900 + k)
			var len_: float = dr.spread_px * (0.4 + 0.6 * FxKit.h(sd, 950 + k)) * eased(du, Tween.TRANS_QUAD, Tween.EASE_OUT)
			var y0: float = _at.y + px * 0.3
			draw_line(Vector2(x, y0), Vector2(x, y0 + len_), Color(_col, a), dr.size_px)
			draw_circle(Vector2(x, y0 + len_), dr.size_px * 0.8, Color(_col, a))


## C: the poster slams down, paste splats, a corner flaps, it tears off upward.
func _draw_c() -> void:
	var sd: int = seed_n()
	var ph: Array = phase_at(times, t)
	var i: int = ph[0]
	var u: float = ph[1]
	var leave: float = _leave()
	var ps: Vector2 = size * C_POSTER_K
	var sc: float = 1.0
	if i == 0:
		sc = lerpf(C_FROM_SCALE, 1.0, eased(u, opt.anticipation_trans, opt.anticipation_ease))
	elif i == 3:
		sc = 1.0 + 0.02 * sin(u * PI) * (1.0 - u)
	var rot: float = (FxKit.h(sd, 2) - 0.5) * 0.07
	var lift: float = -leave * (size.y * 0.5 + ps.y)
	var c: Vector2 = _at + Vector2(0.0, lift)
	var r := Rect2(-ps * 0.5 * sc, ps * sc)
	# the poster's shadow (wide while it is in the air)
	var air: float = 1.0 - (eased(u, opt.anticipation_trans, opt.anticipation_ease) if i == 0 else 1.0)
	draw_set_transform(c + Vector2(6.0, 10.0) * (1.0 + air * 3.0), rot, Vector2.ONE)
	draw_rect(r.grow(air * 20.0), Color(Palette.SHADOW, 0.35))
	draw_set_transform(c, rot, Vector2.ONE)
	var paper := Palette.PAPER
	var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	# a corner flaps in the settle: the bottom-right corner folds up and lies down again
	var flap: float = C_FLAP * sin(u * PI) * (1.0 - u) if i == 3 else 0.0
	var fold: float = ps.x * 0.18 * flap / C_FLAP
	if fold > 0.5:
		poly = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y - fold), Vector2(r.end.x - fold, r.end.y), Vector2(r.position.x, r.end.y)])
	draw_colored_polygon(poly, paper)
	var band := Rect2(r.position + Vector2(0.0, r.size.y * 0.18), Vector2(r.size.x, r.size.y * 0.64))
	draw_rect(band, _col)
	if fold > 0.5:
		var flap_poly := PackedVector2Array([Vector2(r.end.x, r.end.y - fold), Vector2(r.end.x - fold, r.end.y - fold), Vector2(r.end.x - fold, r.end.y)])
		draw_colored_polygon(flap_poly, Palette.PAPER_ALT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var px: int = roundi(_font_px() * sc)
	_word_at(c, px, Palette.INK, rot)
	var pd: FxEffectData = FxFamilyOptions.part(opt, &"paste")
	if pd != null and i >= 1:
		var pu: float = clampf((t - phase_start(times, 1)) / maxf(float(times[&"hit"]) + float(times[&"imp"]) + float(times[&"set"]) * 0.5, 0.001), 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - pu, 3.0)
		for k in mini(pd.count, tier.debris_max):
			var side: int = k % 4
			var along: float = FxKit.h(sd, 1000 + k)
			var base: Vector2
			var out_v: Vector2
			match side:
				0:
					base = Vector2(lerpf(r.position.x, r.end.x, along), r.position.y)
					out_v = Vector2.UP
				1:
					base = Vector2(r.end.x, lerpf(r.position.y, r.end.y, along))
					out_v = Vector2.RIGHT
				2:
					base = Vector2(lerpf(r.position.x, r.end.x, along), r.end.y)
					out_v = Vector2.DOWN
				_:
					base = Vector2(r.position.x, lerpf(r.position.y, r.end.y, along))
					out_v = Vector2.LEFT
			var p: Vector2 = c + base.rotated(rot) + out_v.rotated((FxKit.h(sd, 1100 + k) - 0.5)) * pd.spread_px * (0.3 + FxKit.h(sd, 1200 + k)) * e
			p.y += FALL_PX * pu * pu * 0.3
			draw_circle(p, pd.size_px * (0.5 + FxKit.h(sd, 1300 + k)), Color(pd.color, (1.0 - pu) * (1.0 - leave)))
