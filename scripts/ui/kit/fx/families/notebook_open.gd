class_name FxNotebookOpen
extends FxFamilyPlayer
## FX2 family 17, notebook_open (batch E): a composition book (ROSTER, ARCHIVE, the Slap Stack) opens or closes like a
## real one. Designer spec (2026-11-28, build DECISIONS 2.4): parked at the bottom of the screen (a thin band of marble,
## then mostly the title box), selecting it slides it up (more of the cover shows), it parks, then flips open; close
## plays the same backwards (the book slides back down to its park). The player draws the whole book from stills the
## caller gives (the ClosedNotebook's cover, the open spread's two pages, as PageFlip takes a still) and the caller
## shows the real open (or parked) book when it ends or is skipped. Two Beats in a row (slide, flip), so its length
## cap is BEATS x the Beat's (ANIMATION_PHILOSOPHY breaks table: "the book's slide and its flip are two actions").
## Options (content/config/fx/families/notebook_open.tres):
##   A splay: the cover swings on its spine toward the eye (its free edge grows in perspective), over to the left, and
##     lies flat: its inside is the left page; two pages splayed side by side. Smooth expo hinge, its shadow sweeping
##     the right page.
##   B fold back: the cover swings open and on round behind the book (a composition book folded on itself); the book
##     glides to the centre: one page (the right-hand page of the splay) shows.
##   C snap splay: the cover is flicked open on a spring, bounces once on the desk, and the first pages fan after it
##     (part `riffle`) before the spread lies still; crumbs puff out of the spine as it lands (part `crumbs`).
## Phases: anticipation = the slide up (reach_px), impact = park hold (part `park`'s length) then the flip, settle =
## the landing. ctx: seed, cover (Texture2D), page_l / page_r (Texture2D), park (Rect2, host px: the parked book),
## spread (Rect2, host px: the open two-page spread), close (bool), budget (s).

const PATH := "res://content/config/fx/families/notebook_open.tres"
## The open is a slide then a flip: two Beats.
const BEATS := 2
## The cover's strips (a textured quad drawn as strips so its perspective holds) and its perspective (the free edge's
## height grows by this share at 90 degrees).
const STRIPS := 12
const PERSPECTIVE := 0.16
## The cover's shade at edge-on (it darkens as it turns away from the lamp) and its lifted shadow on the page.
const EDGE_SHADE := 0.45
const SHADOW_ALPHA := 0.35
## C: how far past flat the spring may throw the cover before the desk bounces it back (radians).
const C_BOUNCE_MAX := 0.35
## C: how far the crumbs fall (px) by the end of their puff.
const CRUMB_FALL_PX := 18.0

static var _opts: FxFamilyOptions = null

var _cover: Texture2D = null
var _page_l: Texture2D = null
var _page_r: Texture2D = null
var _park: Rect2 = Rect2()
var _spread: Rect2 = Rect2()


## The family's options (loaded once; `use_options` swaps in a lab's duplicate).
static func options() -> FxFamilyOptions:
	if _opts == null:
		_opts = load(PATH) as FxFamilyOptions
	return _opts


## Uses `o` instead of the file (null: back to the file).
static func use_options(o: FxFamilyOptions) -> void:
	_opts = o


## The book at real time `at` of option `o` (variant `v`, timeline `tl`, park rect `park`, spread `spread`; `close`
## runs it backwards): {book (Rect2: the right-hand page / the closed book), angle (cover, radians: 0 closed, PI flat to
## the left, TAU folded behind), sheets (Array of angles of the riffled pages), crumbs (0..1, C's puff), phase}. Pure.
static func pose(o: FxEventData, v: StringName, tl: Dictionary, at: float, park: Rect2, spread: Rect2, close: bool = false) -> Dictionary:
	var total_s: float = float(tl[&"total"])
	var tt: float = clampf(total_s - at if close else at, 0.0, total_s)
	var half := Rect2(spread.position + Vector2(spread.size.x * 0.5, 0.0), Vector2(spread.size.x * 0.5, spread.size.y))
	var slid := Rect2(park.position - Vector2(0.0, o.reach_px if o != null else 0.0), park.size)
	var out: Dictionary = {"book": park, "angle": 0.0, "sheets": [], "crumbs": 0.0, "phase": 0}
	if o == null or total_s <= 0.0:
		return out
	var end_book: Rect2 = half
	if v == &"B":
		end_book = Rect2(spread.get_center() - half.size * 0.5, half.size)
	var end_angle: float = TAU if v == &"B" else PI
	if tt >= total_s:
		out["book"] = end_book
		out["angle"] = end_angle
		out["phase"] = 3
		return out
	var ph: Array = phase_at(tl, tt)
	var i: int = ph[0]
	var u: float = ph[1]
	out["phase"] = i
	if i == 0:
		out["book"] = _lerp_rect(park, slid, eased(u, o.anticipation_trans, o.anticipation_ease))
		return out
	var park_d: FxEffectData = FxFamilyOptions.part(o, &"park")
	var imp: float = float(tl[&"imp"])
	var natural_imp: float = maxf(o.impact_ms, 0.001)
	var park_s: float = clampf((park_d.length_ms if park_d != null else 0.0) / natural_imp, 0.0, 0.9) * imp
	var since: float = tt - phase_start(tl, 2)
	if i == 1 or (i == 2 and since < park_s):
		out["book"] = slid
		return out
	var fu: float = clampf((since - park_s) / maxf(imp - park_s, 0.001), 0.0, 1.0) if i == 2 else 1.0
	var e: float = eased(fu, o.impact_trans, o.impact_ease)
	out["book"] = _lerp_rect(slid, end_book, clampf(e, 0.0, 1.0))
	var su: float = u if i == 3 else 0.0
	match v:
		&"A":
			out["angle"] = PI * minf(e, 1.0)
		&"B":
			out["angle"] = TAU * minf(e, 1.0)
		&"C":
			# the spring throws it past flat; the desk turns that back into a bounce, which the settle damps out
			var a: float = PI * e
			if i == 3:
				a = PI + C_BOUNCE_MAX * sin(su * PI) * (1.0 - su)
			if a > PI:
				a = PI - minf(a - PI, C_BOUNCE_MAX)
			out["angle"] = a
			var r: FxEffectData = FxFamilyOptions.part(o, &"riffle")
			var sheets: Array = []
			if r != null:
				for k in r.count:
					var lag: float = r.start * float(k + 1)
					var ku: float = clampf((fu - lag) / maxf(1.0 - lag, 0.001), 0.0, 1.0) if i == 2 else 1.0
					var ka: float = PI * eased(ku, Tween.TRANS_CUBIC, Tween.EASE_OUT)
					sheets.append(ka)
			out["sheets"] = sheets
			out["crumbs"] = su if i == 3 else 0.0
	return out


static func _lerp_rect(a: Rect2, b: Rect2, w: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, w), a.size.lerp(b.size, w))


## Plays variant `v` (empty: the config's) on `host`, or returns null when motion does not play (reduce effects,
## headless, the budget entry switched off, no cover still): the caller shows the end state.
static func play(host: Control, ctx: Dictionary, v: StringName = &"", own_input: bool = false) -> FxNotebookOpen:
	var set_: FxFamilyOptions = options()
	var vv: StringName = set_.variant if v == &"" else v
	var o: FxEventData = set_.option(vv)
	if o == null or not (ctx.get("cover") is Texture2D) or not Motion.live(o.budget_motion):
		return null
	var tl: Dictionary = timeline(o, float(ctx.get("budget", -1.0)), BEATS)
	if float(tl[&"total"]) <= 0.0:
		return null
	var p := FxNotebookOpen.new()
	p.name = "FxNotebookOpen"
	p.own_input = own_input
	p.begin(o, vv, ctx, host, tl)
	return p


func _setup() -> void:
	_cover = ctx.get("cover") as Texture2D
	_page_l = ctx.get("page_l") as Texture2D
	_page_r = ctx.get("page_r") as Texture2D
	_park = ctx.get("park", Rect2(Vector2.ZERO, _cover.get_size())) as Rect2
	_spread = ctx.get("spread", Rect2(_park.position - Vector2(_park.size.x, 0.0), Vector2(_park.size.x * 2.0, _park.size.y))) as Rect2


func _draw() -> void:
	if _done or opt == null:
		return
	var p: Dictionary = pose(opt, variant, times, t, _park, _spread, bool(ctx.get("close", false)))
	var book: Rect2 = p["book"]
	var ang: float = p["angle"]
	var opening: bool = int(p["phase"]) >= 2 or ang > 0.0
	# the pages under the cover (once it lifts): the right-hand page, the left one only where it lies (A / C)
	if opening:
		_page(book, _page_r, Palette.NO_TINT)
	# B: past half a turn the cover goes round behind the book (drawn under nothing: it is hidden by the page)
	if variant == &"B" and ang > PI * 1.5:
		return
	if ang < PI * 0.5 or ang > PI * 1.5:
		if opening and ang > 0.0:
			_shadow(book, ang)
		_quad(book, ang, _cover, false)
	else:
		_quad(book, ang, _page_l if variant != &"B" else null, true)
	var sheets: Array = p["sheets"]
	for k in sheets.size():
		var sa: float = float(sheets[k])
		# a fanned page shows while it stands up off the right-hand page; past upright it joins the left (the page's own ink)
		if sa > 0.02 and sa < PI * 0.5:
			_quad(book.grow(-2.0 * (k + 1)), sa, null, false)
	_crumbs(book, float(p["crumbs"]))


func _page(r: Rect2, tex: Texture2D, mod: Color) -> void:
	if tex != null:
		draw_texture_rect(tex, r, false, mod)
	else:
		draw_rect(r, NotebookLook.shared().paper)


## The lifted cover's shadow on the right-hand page: the cover's footprint, narrowing as it stands up.
func _shadow(book: Rect2, ang: float) -> void:
	var w: float = book.size.x * absf(cos(ang)) + book.size.x * 0.12 * sin(ang)
	var a: float = SHADOW_ALPHA * sin(ang)
	draw_rect(Rect2(book.position + Vector2(0.0, 4.0), Vector2(minf(w + 10.0, book.size.x), book.size.y)), Color(Palette.SHADOW, a * 0.6))


## The cover (or a sheet) of `book` turned `ang` about its spine (the book's left edge): strips of `tex` (null: plain
## paper with its rules), its free edge grown by the perspective, shaded as it turns; `back`: the inside face (mirrored).
func _quad(book: Rect2, ang: float, tex: Texture2D, back: bool) -> void:
	var x0: float = book.position.x
	var w: float = book.size.x
	var cy: float = book.get_center().y
	var h: float = book.size.y
	var shade: float = 1.0 - EDGE_SHADE * (1.0 - absf(cos(ang)))
	var look: NotebookLook = NotebookLook.shared()
	for s in STRIPS:
		var u0: float = float(s) / STRIPS
		var u1: float = float(s + 1) / STRIPS
		var xa: float = x0 + u0 * w * cos(ang)
		var xb: float = x0 + u1 * w * cos(ang)
		var fa: float = 1.0 + PERSPECTIVE * u0 * sin(ang)
		var fb: float = 1.0 + PERSPECTIVE * u1 * sin(ang)
		var pts := PackedVector2Array([Vector2(xa, cy - h * 0.5 * fa), Vector2(xb, cy - h * 0.5 * fb),
			Vector2(xb, cy + h * 0.5 * fb), Vector2(xa, cy + h * 0.5 * fa)])
		var col := Color(shade, shade, shade, 1.0)
		if tex != null:
			var ta: float = 1.0 - u0 if back else u0
			var tb: float = 1.0 - u1 if back else u1
			var uvs := PackedVector2Array([Vector2(ta, 0.0), Vector2(tb, 0.0), Vector2(tb, 1.0), Vector2(ta, 1.0)])
			draw_polygon(pts, PackedColorArray([col, col, col, col]), uvs, tex)
		else:
			var pc: Color = Color(look.paper.r * shade, look.paper.g * shade, look.paper.b * shade, 1.0)
			draw_colored_polygon(pts, pc)
	# the free edge catches the light
	var xe: float = x0 + w * cos(ang)
	var fe: float = 1.0 + PERSPECTIVE * sin(ang)
	draw_line(Vector2(xe, cy - h * 0.5 * fe), Vector2(xe, cy + h * 0.5 * fe), Color(Palette.PAPER, 0.35 * shade), 1.5)


## C: eraser crumbs and paper dust puffed out of the spine as the spread lands (`u` 0..1 through the settle).
func _crumbs(book: Rect2, u: float) -> void:
	var d: FxEffectData = FxFamilyOptions.part(opt, &"crumbs")
	if d == null or u <= 0.0 or u >= 1.0:
		return
	var sd: int = seed_n()
	var e: float = 1.0 - pow(1.0 - u, 3.0)
	for k in mini(d.count, tier.debris_max):
		var y: float = book.position.y + book.size.y * (0.1 + 0.8 * FxKit.h(sd, 90 + k))
		var dir: Vector2 = Vector2.from_angle(-PI * 0.5 + (FxKit.h(sd, 100 + k) - 0.5) * deg_to_rad(d.cone_deg))
		if FxKit.h(sd, 110 + k) < 0.5:
			dir = Vector2(-absf(dir.x) - 0.3, dir.y).normalized()
		else:
			dir = Vector2(absf(dir.x) + 0.3, dir.y).normalized()
		var p: Vector2 = Vector2(book.position.x, y) + dir * d.spread_px * (0.4 + 0.6 * FxKit.h(sd, 120 + k)) * e + Vector2(0.0, CRUMB_FALL_PX * u * u)
		var s: float = d.size_px * (0.5 + FxKit.h(sd, 130 + k))
		draw_rect(Rect2(p, Vector2(s, s * 0.8)), Color(d.color if k % 3 else d.color_2, 1.0 - u))
