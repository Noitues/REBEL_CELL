class_name FxMomentOutcome
extends FxPlayer
## FX2 family 18, moment_outcome (batch E): a Moment (combat loss, raid HELD / LOST, level up, heat band up, campaign
## end). The only screen-wide family (Moment = VfxTier T4), and once per screen (designer 5A): a second Moment asked of
## the same host is refused (`play` returns null, the caller shows its end state) until the screen is new
## (`clear_screen`). The word is the screen's (already translated, `ctx.word`) in its owner's colour (`ctx.color`: ours
## acid, the loss magenta, a corp's its colour); the screen's own result shows under it the whole time (information
## first) and the Moment clears itself fast at its end (a leave eases in). The look (FX3 final; the spray-stencil and poster-slam options B / C were cut, ids moment_outcome B / C) is the ink
## stamp with the spray stencil's texture: a rubber stamp the size of the screen's middle comes down (its shadow
## tightening), thunks (hit-stop, the big shake) and the word lands WHOLE at once (never spelled in) in its rough frame,
## its print uneven (offset passes), with overspray speckle round it (part `edge`), a blob on some letters' caps (part
## `blob`) and drips running down from the letters (part `drip`); ink flies out to the edges (part `spray`) and a thin
## band of the owner's colour lies along the screen's edges (part `soak`; no full-screen wash). Everything clears
## together in the leave at the end, so the map is clear after the event's last frame (1.0 s for the outcome Moments).
## Events (content/config/fx/families/moment_outcome.tres, FxFamilyData): combat_loss, raid_held, raid_lost, level_up,
## campaign_end; part `owner` holds the event's default colour (the caller's `ctx.color` wins: a corp's colour).
## ctx: seed, word, color, at (the centre, host px; default the host's centre), shake, budget (s).
## FX5 round 1 (#130, #131): raid_held and raid_lost are the corp's voice (STILL AT LARGE / TARGET CAPTURED, the caller's
## words), printed as its holo stamp (part `holo`) in the corp's colour; the Moment's structure is the same.

const PATH := "res://content/config/fx/families/moment_outcome.tres"
## The host meta that marks a screen that has had its Moment.
const ONCE_META := &"fx_moment_outcome_played"
## The share of the play the Moment takes to clear itself at its end.
const LEAVE_SHARE := 0.14
## The word's size: a share of the host's height (display face), and its frame's padding (share of the size).
const WORD_H_K := 0.2
const FRAME_PAD_K := 0.35
## The stamp's travel (scale at the start of its fall).
const A_FROM_SCALE := 1.6
## The print's extra passes (px offsets): uneven coverage at the word's edge.
const STENCIL_PASSES: Array[Vector2] = [Vector2(-1.5, 0.0), Vector2(1.5, 1.0), Vector2(0.0, -1.5)]
## FX5 holo print: its glitch steps per second (drawn on twos at 30 fps).
const HOLO_STEP_FPS := 15.0

static var _opts: FxFamilyData = null

var _word: String = ""
var _col: Color = Palette.CELL_ACID
var _at: Vector2 = Vector2.ZERO


## The family's config (loaded once; `use_options` swaps in a lab's duplicate).
static func options() -> FxFamilyData:
	if _opts == null:
		_opts = load(PATH) as FxFamilyData
	return _opts


## Uses `o` instead of the file (null: back to the file).
static func use_options(o: FxFamilyData) -> void:
	_opts = o


## The colour of event `o`'s Moment: the caller's `ctx.color` (its owner: a corp's colour), else the event's `owner` part.
static func color_of(o: FxEventData, ctx: Dictionary = {}) -> Color:
	if ctx.has("color"):
		return ctx["color"] as Color
	var d: FxEffectData = FxFamilyData.part(o, &"owner")
	return d.color if d != null else Palette.CELL_ACID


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
	var since: float = at - FxFamPrims.phase_start(tl, 1)
	return FxFamPrims.shake_of(seed, o.shake_px, o.shake_hz, o.shake_decay, since, tr_.shake_settle_ms / FxKit.MS, tr_.shake_cap_px())


## The pieces option `o` throws (each part's count held to its tier's debris cap): {kind: count}. Pure.
static func debris(o: FxEventData) -> Dictionary:
	var tr_: FxTierData = FxKit.config().tier(o.tier)
	var out: Dictionary = {}
	for d in o.effects:
		out[d.kind] = mini(d.count, tr_.debris_max)
	return out


## Plays event `ev` (empty: the family's default) on `host`, or returns null when motion does not play (reduce effects,
## headless, the budget entry switched off, or `host` has had its Moment): the caller shows the end state.
static func play(host: Control, ctx: Dictionary, ev: StringName = &"", own_input: bool = false) -> FxMomentOutcome:
	var o: FxEventData = options().event_or_default(ev)
	if o == null or played_on(host):
		return null
	host.set_meta(ONCE_META, true)  # the screen has had its Moment even when it shows only its end state
	if not Motion.live(o.budget_motion):
		return null
	var p := FxMomentOutcome.new()
	p.name = "FxMomentOutcome"
	p.own_input = own_input
	if not p.begin(o, ctx, host):
		p.free()
		return null
	return p


func _setup() -> void:
	_word = String(ctx.get("word", ""))
	_col = color_of(opt, ctx)
	_at = ctx.get("at", size * 0.5) as Vector2
	if not ctx.has("at"):
		_at = (get_parent() as Control).size * 0.5


func shake_offset(at: float) -> Vector2:
	return shake_for(opt, times, seed_n(), at)


## 0..1 through the leave at the end (the Moment clears itself, easing in).
func _leave() -> float:
	var l0: float = total() * (1.0 - LEAVE_SHARE)
	var u: float = clampf((t - l0) / maxf(total() * LEAVE_SHARE, 0.001), 0.0, 1.0)
	return u * u


func _draw() -> void:
	if _done or opt == null:
		return
	var sd: int = seed_n()
	var ph: Array = FxFamPrims.phase_at(times, t)
	var i: int = ph[0]
	var u: float = ph[1]
	var a: float = 1.0 - _leave()
	var px: int = _font_px()
	var rot: float = (FxKit.h(sd, 1) - 0.5) * 0.12
	if i == 0:
		var e: float = FxFamPrims.eased(u, opt.anticipation_trans, opt.anticipation_ease)
		# the stamp's shadow tightens as it comes down; the word is not inked yet
		var r: Rect2 = _frame(px, lerpf(A_FROM_SCALE, 1.0, e))
		draw_rect(r.grow(px * 0.2 * (1.0 - e)), Color(Palette.SHADOW, 0.25 + 0.35 * e))
		return
	var soak: FxEffectData = FxFamilyData.part(opt, &"soak")
	if soak != null:
		var su: float = clampf((t - FxFamPrims.phase_start(times, 2)) / maxf(float(times[&"imp"]) + float(times[&"set"]), 0.001), 0.0, 1.0)
		_edge_band(Color(_col, soak.color.a * FxFamPrims.eased(su, Tween.TRANS_EXPO, Tween.EASE_OUT) * a), soak.size_px)
	var sp: FxEffectData = FxFamilyData.part(opt, &"spray")
	if sp != null:
		var su2: float = clampf((t - FxFamPrims.phase_start(times, 1)) / maxf(float(times[&"hit"]) + float(times[&"imp"]), 0.001), 0.0, 1.0)
		_spray_ring(sp, su2, sd, mini(sp.count, tier.debris_max), a)
	var ink := Color(_col, a)
	var holo: FxEffectData = FxFamilyData.part(opt, &"holo")
	if holo != null:
		_holo_print(holo, px, rot, sd, a, i, u)
		return
	_rough_frame(_frame(px, 1.0), ink, sd, maxf(4.0, px * 0.08))
	_stencil_print(px, rot, sd, a, i, u)


## FX5 (#130, #131): the corp's holo print (part `holo`: the raid outcome Moments are the corporation speaking): the
## frame and word in the corp's colour with NET_CYAN / CELL_PINK ghosts `size_px` apart at the contact, closing to a
## pixel through the settle; `count` torn bands of the word jump sideways on the drawn steps of the hit (none once it
## settles); scanlines every `spread_px` across the frame. No spray-paint edge, blobs or drips (those are the cell's).
func _holo_print(d: FxEffectData, px: int, rot: float, sd: int, a: float, i: int, u: float) -> void:
	var settle: float = u if i == 3 else 0.0
	var split: float = lerpf(d.size_px, 1.0, settle) if i >= 2 else d.size_px * 1.5
	var step: int = int(t * HOLO_STEP_FPS)
	var tear: float = 0.0 if i == 3 else (FxKit.h(sd, 1000 + step) - 0.5) * px * 0.6
	var fr: Rect2 = _frame(px, 1.0)
	var ga: float = 0.5 * a * clampf(split / maxf(1.0, d.size_px), 0.15, 1.0)  # the ghosts fade as the split closes
	var lw: float = maxf(4.0, px * 0.08)
	_rough_frame(Rect2(fr.position - Vector2(split, 0.0), fr.size), Color(Palette.NET_CYAN, ga), sd, lw)
	_rough_frame(Rect2(fr.position + Vector2(split, 0.0), fr.size), Color(Palette.CELL_PINK, ga), sd, lw)
	_rough_frame(fr, Color(_col, a), sd, lw)
	_word_at(_at + Vector2(tear - split, 0.0), px, Color(Palette.NET_CYAN, ga), rot)
	_word_at(_at + Vector2(tear + split, 0.0), px, Color(Palette.CELL_PINK, ga), rot)
	_word_at(_at + Vector2(tear, 0.0), px, Color(_col, a), rot)
	if i < 3:
		# torn bands: thin strips of the frame's height shifted sideways in the corp's colour (stepped)
		for k in d.count:
			var y: float = fr.position.y + fr.size.y * FxKit.h(sd, 1100 + k + step * 7)
			var dx: float = (FxKit.h(sd, 1200 + k + step * 7) - 0.5) * px
			draw_rect(Rect2(Vector2(fr.position.x + dx, y), Vector2(fr.size.x, maxf(2.0, px * 0.05))), Color(_col, 0.6 * a))
	var y2: float = fr.position.y
	while y2 < fr.end.y:
		draw_line(Vector2(fr.position.x, y2), Vector2(fr.end.x, y2), Color(Palette.NIGHT_STREET, 0.3 * a), 1.0)
		y2 += maxf(2.0, d.spread_px)


func _font_px() -> int:
	return maxi(8, roundi(size.y * WORD_H_K))


func _word_at(c: Vector2, px: int, col: Color, rot: float = 0.0) -> Rect2:
	var font: Font = Palette.display()
	var w: float = font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_set_transform(c, rot, Vector2.ONE)
	draw_string(font, Vector2(-w * 0.5, px * 0.36), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return Rect2(c - Vector2(w, px) * 0.5, Vector2(w, px))


func _frame(px: int, sc: float) -> Rect2:
	var w: float = Palette.display().get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pad: float = px * FRAME_PAD_K
	var r := Rect2(_at - Vector2(w * 0.5 + pad, px * 0.5 + pad), Vector2(w + pad * 2.0, px + pad * 2.0))
	return Rect2(_at + (r.position - _at) * sc, r.size * sc)


## The word as the stamp prints it, whole at once, with a stencil-spray edge: offset passes (uneven coverage),
## overspray speckle, a blob on the cap of some letters and drips that run down through the settle.
func _stencil_print(px: int, rot: float, sd: int, a: float, i: int, u: float) -> void:
	var r: Rect2 = _word_at(_at, px, Color(_col, 0.0), rot)
	for k in STENCIL_PASSES.size():
		_word_at(_at + STENCIL_PASSES[k], px, Color(_col, (0.8 if k == 0 else 0.4) * a), rot)
	_word_at(_at, px, Color(_col, a), rot)
	var n: int = maxi(_word.length(), 1)
	var cw: float = r.size.x / n
	var ed: FxEffectData = FxFamilyData.part(opt, &"edge")
	if ed != null:
		var box: Rect2 = r.grow(px * 0.22)
		for k in mini(ed.count, tier.debris_max):
			var p := Vector2(box.position.x + box.size.x * FxKit.h(sd, 600 + k), box.position.y + box.size.y * FxKit.h(sd, 700 + k))
			draw_circle(p, ed.size_px * (0.3 + FxKit.h(sd, 800 + k)), Color(_col, 0.75 * a))
	var bl: FxEffectData = FxFamilyData.part(opt, &"blob")
	if bl != null:
		for k in mini(bl.count, n):
			var c: int = int(FxKit.h(sd, 850 + k) * n)
			var cp := Vector2(r.position.x + cw * (c + 0.5), _at.y - px * 0.34)
			draw_circle(cp, bl.size_px * (0.6 + 0.6 * FxKit.h(sd, 880 + k)), Color(_col, a))
	var dr: FxEffectData = FxFamilyData.part(opt, &"drip")
	if dr != null and i == 3:
		for k in mini(dr.count, tier.debris_max):
			var x: float = r.position.x + r.size.x * FxKit.h(sd, 900 + k)
			var len_: float = dr.spread_px * (0.4 + 0.6 * FxKit.h(sd, 950 + k)) * FxFamPrims.eased(u, Tween.TRANS_QUAD, Tween.EASE_OUT)
			var y0: float = _at.y + px * 0.3
			draw_line(Vector2(x, y0), Vector2(x, y0 + len_), Color(_col, a), dr.size_px)
			draw_circle(Vector2(x, y0 + len_), dr.size_px * 0.8, Color(_col, a))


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


## The owner's colour as a thin band along the four edges (fainter toward the centre).
func _edge_band(col: Color, band: float) -> void:
	var bands: int = 6
	for k in bands:
		var g: float = band * float(k) / bands
		var c := Color(col, col.a * (1.0 - float(k) / bands) / bands * 2.0)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, g + 1.0)), c)
		draw_rect(Rect2(Vector2(0.0, size.y - g - 1.0), Vector2(size.x, g + 1.0)), c)
		draw_rect(Rect2(Vector2.ZERO, Vector2(g + 1.0, size.y)), c)
		draw_rect(Rect2(Vector2(size.x - g - 1.0, 0.0), Vector2(g + 1.0, size.y)), c)
