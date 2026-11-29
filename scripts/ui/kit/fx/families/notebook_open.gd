class_name FxNotebookOpen
extends FxPlayer
## FX2 family 17, notebook_open (batch E): a composition book (ROSTER, ARCHIVE, the Slap Stack) opens or closes like a
## real one. Designer spec (2026-11-28, build DECISIONS 2.4): parked at the bottom of the screen (a thin band of marble,
## then mostly the title box), selecting it slides it up (more of the cover shows), it parks, then flips open; close
## plays the same backwards (the book slides back down to its park). The player draws the whole book from stills the
## caller gives (the ClosedNotebook's cover, the open spread's two pages, as PageFlip takes a still) and the caller
## shows the real open (or parked) book when it ends or is skipped. Two Beats in a row (slide, flip), so its length
## cap is BEATS x the Beat's (ANIMATION_PHILOSOPHY breaks table: "the book's slide and its flip are two actions").
## The look is the splay (FX3 final; the fold-back and snap-splay options B / C were cut, ids notebook_open B / C): the
## cover swings on its spine toward the eye (its free edge grows in perspective), over to the left, and lies flat: its
## inside is the left page; two pages splayed side by side. Smooth expo hinge, its shadow sweeping the right page. Two
## small borrowed touches: the spine's shadow is held for the last frames before the spread lights (part `spine`), and
## the landing settles once (`knock` px) with a few pink flecks off the spine (part `fleck`). No crumbs, no page fan.
## Events (content/config/fx/families/notebook_open.tres, FxFamilyData): the books (roster, slap_stack, archive_door)
## slide up, park, flip. Phases: anticipation = the slide up (reach_px), impact = park hold (part `park`'s length) then
## the flip, settle = the landing. ctx: seed, cover (Texture2D), page_l / page_r (Texture2D), park (Rect2, host px: the
## parked book), spread (Rect2, host px: the open two-page spread), close (bool), budget (s).
## FX5-3 (designer notes #126-#128): a page turn (page_turn, archive_tab, sheet_back) is one Beat on the open, splayed
## spread, LEFT or RIGHT. A left turn (dir -1, forward): the RIGHT page lifts from its free edge, bends, travels over the
## spine to the left and lands, its back the new left page, the new right page under it; a right turn (dir +1, back) is
## the same mirrored (the LEFT page lifts and travels right). The sheet is a grid bent along its width (`turn`): its free
## edge leads while it lifts and trails while it falls, the corner the hand takes leading more, so the sheet curls and
## twists; perspective grows it as it rises, the lamp shades each part by its slope, and its shadow falls on the pages
## under it. ctx for a turn: dir (-1 left / +1 right), old (Texture2D: a still of the screen taken before the book was
## rebuilt), left / right (Rect2, host px: the two page rects), seed. The new spread is the real rebuilt book under the
## player: the sheet's back reads it from the screen (shaders/kit/fx_page_turn.gdshader); impact = the turn, settle =
## the landed page's shadow lifting.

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
## The spine fleck: how far its bits fall (px) by the end of the settle.
const FLECK_FALL_PX := 10.0
## FX5-3 page turn. The sheet's grid: columns across its width, rows down its height.
const TURN_COLS := 20
const TURN_ROWS := 8
## The bend: the free edge leads the spine by this share of the turn while the sheet lifts and trails it by as much as
## it falls (sin of twice the turn); the bottom corner (the one the hand takes) leads this much more than the top.
const TURN_LEAD := 0.3
const TURN_CORNER := 0.45
## Perspective: a part of the sheet `z` px up is drawn (1 + TURN_PERSPECTIVE * z / width) times as tall.
const TURN_PERSPECTIVE := 0.22
## The lamp (up and to the left of the desk: x share per unit up), the light a part facing away keeps, and the back of
## the paper a touch darker than its face.
const LIGHT_X := -0.45
const TURN_AMBIENT := 0.5
const BACK_SHADE := 0.93
## The sheet's shadow on the pages under it: its offset per px of lift (down-right, away from the lamp), its darkness,
## and the lift (share of the width) by which it is fully dark (a sheet lying flat casts none).
const TURN_SHADOW_OFF := Vector2(0.32, 0.1)
const TURN_SHADOW_A := 0.3
const TURN_SHADOW_RISE := 0.06
## The light on the sheet's free edge and the dark on its cut edges (alpha), their width (px).
const TURN_EDGE_LIGHT := 0.55
const TURN_EDGE_DARK := 0.18
const TURN_EDGE_PX := 1.5
## The landed page's shadow line under its free edge, fading through the settle (px wide, alpha).
const LAND_LINE_PX := 6.0
const LAND_LINE_A := 0.22
const TURN_SHADER := preload("res://shaders/kit/fx_page_turn.gdshader")

static var _opts: FxFamilyData = null

var _cover: Texture2D = null
var _page_l: Texture2D = null
var _page_r: Texture2D = null
var _park: Rect2 = Rect2()
var _spread: Rect2 = Rect2()
## A page turn: its direction (-1 left, +1 right), the old screen's still, the page rects, the sheet's layer.
var _turning: bool = false
var _dir: int = -1
var _old: Texture2D = null
var _left: Rect2 = Rect2()
var _right: Rect2 = Rect2()
var _sheet: Control = null


## The family's config (loaded once; `use_options` swaps in a lab's duplicate).
static func options() -> FxFamilyData:
	if _opts == null:
		_opts = load(PATH) as FxFamilyData
	return _opts


## Uses `o` instead of the file (null: back to the file).
static func use_options(o: FxFamilyData) -> void:
	_opts = o


## How many Beats event `o` is: the books slide then flip (BEATS); a page turn (no slide) is one.
static func beats_of(o: FxEventData) -> int:
	return BEATS if o != null and o.anticipation_ms > 0.0 else 1


## The book at real time `at` of event `o` (timeline `tl`, park rect `park`, spread `spread`; `close` runs it
## backwards): {book (Rect2: the right-hand page / the closed book), angle (cover, radians: 0 closed, PI flat to the
## left), spine (0..1: the spine's shadow held just before the spread lights), fleck (0..1 through the landing's spine
## flecks, 0 when none), phase}. Pure.
static func pose(o: FxEventData, tl: Dictionary, at: float, park: Rect2, spread: Rect2, close: bool = false) -> Dictionary:
	var total_s: float = float(tl[&"total"])
	var tt: float = clampf(total_s - at if close else at, 0.0, total_s)
	var half := Rect2(spread.position + Vector2(spread.size.x * 0.5, 0.0), Vector2(spread.size.x * 0.5, spread.size.y))
	var slid := Rect2(park.position - Vector2(0.0, o.reach_px if o != null else 0.0), park.size)
	var out: Dictionary = {"book": park, "angle": 0.0, "spine": 0.0, "fleck": 0.0, "phase": 0}
	if o == null or total_s <= 0.0:
		return out
	if tt >= total_s:
		out["book"] = half
		out["angle"] = PI
		out["phase"] = 3
		return out
	var ph: Array = FxFamPrims.phase_at(tl, tt)
	var i: int = ph[0]
	var u: float = ph[1]
	out["phase"] = i
	if i == 0:
		out["book"] = _lerp_rect(park, slid, FxFamPrims.eased(u, o.anticipation_trans, o.anticipation_ease))
		return out
	var park_d: FxEffectData = FxFamilyData.part(o, &"park")
	var imp: float = float(tl[&"imp"])
	var natural_imp: float = maxf(o.impact_ms, 0.001)
	var park_s: float = clampf((park_d.length_ms if park_d != null else 0.0) / natural_imp, 0.0, 0.9) * imp
	var since: float = tt - FxFamPrims.phase_start(tl, 2)
	if i == 1 or (i == 2 and since < park_s):
		out["book"] = slid
		return out
	var fu: float = clampf((since - park_s) / maxf(imp - park_s, 0.001), 0.0, 1.0) if i == 2 else 1.0
	var e: float = FxFamPrims.eased(fu, o.impact_trans, o.impact_ease)
	var book: Rect2 = _lerp_rect(slid, half, clampf(e, 0.0, 1.0))
	out["angle"] = PI * minf(e, 1.0)
	# the spine's shadow: held for the last `length_ms` of the flip, before the spread lights
	var sp: FxEffectData = FxFamilyData.part(o, &"spine")
	if sp != null and i == 2 and (imp - since) <= sp.length_ms / FxKit.MS:
		out["spine"] = 1.0
	if i == 3:
		# the one small settle: the book sinks `knock` px and comes back
		book.position.y += o.knock * sin(u * PI) * (1.0 - u)
		if FxFamilyData.part(o, &"fleck") != null:
			out["fleck"] = u
	out["book"] = book
	return out


## True when event `o` is a page turn on the open spread (no slide: page_turn, archive_tab, sheet_back).
static func is_turn(o: FxEventData) -> bool:
	return o != null and o.anticipation_ms <= 0.0 and o.reach_px <= 0.0


## The bend of a turning sheet: its angle about the spine (radians: 0 lying on the page it starts on, PI landed on the
## other) at `u` across its width (0 spine, 1 free edge) and `v` down it (0 top, 1 bottom), `e` 0..1 through the turn.
## Pure.
static func bend(e: float, u: float, v: float) -> float:
	var lead: float = TURN_LEAD * (1.0 + TURN_CORNER * (2.0 * v - 1.0))
	return PI * clampf(e + lead * u * sin(TAU * e), 0.0, 1.0)


## The turning sheet at real time `at` of turn event `o` (timeline `tl`) for a page `w` px wide whose spine edge is `gap`
## px from the spine, turning `dir` (-1 left: it starts right of the spine; +1 right): {e (0..1 through the turn), phase,
## land (0..1 through the settle), nodes: TURN_ROWS + 1 rows (top to bottom) of TURN_COLS + 1 Vector3(x px from the
## spine, signed: + right; v 0..1 down the page; z px up off the page), angles: the same grid's bend}. `w_end` /
## `gap_end` (negative: the same): the page it lands on, when the two pages are not the same width (a part of the sheet
## takes the landing page's measure as it turns over, so it lands exactly on that page). Pure.
static func turn(o: FxEventData, tl: Dictionary, at: float, gap: float, w: float, dir: int, w_end: float = -1.0,
		gap_end: float = -1.0) -> Dictionary:
	var total_s: float = float(tl[&"total"])
	var e: float = 1.0
	var land: float = 1.0
	var phase: int = 3
	if o != null and total_s > 0.0 and at < total_s:
		var ph: Array = FxFamPrims.phase_at(tl, clampf(at, 0.0, total_s))
		phase = ph[0]
		if phase <= 2:
			e = clampf(FxFamPrims.eased(float(ph[1]), o.impact_trans, o.impact_ease), 0.0, 1.0) if phase == 2 else 0.0
			land = 0.0
		else:
			land = float(ph[1])
	var side: float = -1.0 if dir > 0 else 1.0  # the side the sheet starts on
	var nodes: Array[PackedVector3Array] = []
	var angles: Array[PackedFloat32Array] = []
	var w1: float = w if w_end < 0.0 else w_end
	var g1: float = gap if gap_end < 0.0 else gap_end
	for r in TURN_ROWS + 1:
		var v: float = float(r) / TURN_ROWS
		var row := PackedVector3Array()
		var ang := PackedFloat32Array()
		var a0: float = bend(e, 0.0, v)
		var g: float = lerpf(gap, g1, (1.0 - cos(a0)) * 0.5)
		var x: float = g * cos(a0)
		var z: float = g * sin(a0)
		row.append(Vector3(side * x, v, z))
		ang.append(a0)
		for k in TURN_COLS:
			var mid: float = bend(e, (k + 0.5) / TURN_COLS, v)
			var step: float = lerpf(w, w1, (1.0 - cos(mid)) * 0.5) / TURN_COLS
			x += step * cos(mid)
			z += step * sin(mid)
			row.append(Vector3(side * x, v, maxf(z, 0.0)))
			ang.append(bend(e, float(k + 1) / TURN_COLS, v))
		nodes.append(row)
		angles.append(ang)
	return {"e": e, "phase": phase, "land": land, "nodes": nodes, "angles": angles}


static func _lerp_rect(a: Rect2, b: Rect2, w: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, w), a.size.lerp(b.size, w))


## Plays event `ev` (empty: the family's default) on `host`, or returns null when motion does not play (reduce effects,
## headless, the budget entry switched off, no cover still): the caller shows the end state.
static func play(host: Control, ctx: Dictionary, ev: StringName = &"", own_input: bool = false) -> FxNotebookOpen:
	var o: FxEventData = options().event_or_default(ev)
	if o == null or not Motion.live(o.budget_motion):
		return null
	# a book needs its cover's still; a page turn its old screen's still
	if not (ctx.get("old" if is_turn(o) else "cover") is Texture2D):
		return null
	var c: Dictionary = ctx.duplicate()
	c["beats"] = beats_of(o)
	var p := FxNotebookOpen.new()
	p.name = "FxNotebookOpen"
	p.own_input = own_input
	if not p.begin(o, c, host):
		p.free()
		return null
	return p


func _setup() -> void:
	if is_turn(opt):
		_setup_turn()
		return
	_cover = ctx.get("cover") as Texture2D
	_page_l = ctx.get("page_l") as Texture2D
	_page_r = ctx.get("page_r") as Texture2D
	_park = ctx.get("park", Rect2(Vector2.ZERO, _cover.get_size())) as Rect2
	_spread = ctx.get("spread", Rect2(_park.position - Vector2(_park.size.x, 0.0), Vector2(_park.size.x * 2.0, _park.size.y))) as Rect2


func _setup_turn() -> void:
	_turning = true
	_dir = -1 if int(ctx.get("dir", -1)) < 0 else 1
	_old = ctx.get("old") as Texture2D
	var sp: Rect2 = ctx.get("spread", Rect2(Vector2.ZERO, size)) as Rect2
	var half: Vector2 = Vector2(sp.size.x * 0.5, sp.size.y)
	_left = ctx.get("left", Rect2(sp.position, half)) as Rect2
	_right = ctx.get("right", Rect2(sp.position + Vector2(half.x, 0.0), half)) as Rect2
	# the sheet's back reads the rebuilt book from the screen: copy the screen here (the book's own page shaders copied
	# it earlier, before the book was drawn)
	var bb := BackBufferCopy.new()
	bb.name = "ScreenCopy"
	bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(bb)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = TURN_SHADER
	_sheet.material = m
	_sheet.draw.connect(_draw_turn)
	add_child(_sheet)


func _pose() -> void:
	if _sheet != null:
		_sheet.queue_redraw()


func _draw() -> void:
	if _done or opt == null or _turning:
		return
	var p: Dictionary = pose(opt, times, t, _park, _spread, bool(ctx.get("close", false)))
	var book: Rect2 = p["book"]
	var ang: float = p["angle"]
	var opening: bool = int(p["phase"]) >= 2 or ang > 0.0
	# the pages under the cover (once it lifts): the right-hand page, the left one where the cover's inside lies
	if opening:
		_page(book, _page_r, Palette.NO_TINT)
	if ang < PI * 0.5:
		if opening and ang > 0.0:
			_shadow(book, ang)
		_quad(book, ang, _cover, false)
	else:
		_quad(book, ang, _page_l, true)
	_spine(book, float(p["spine"]))
	_flecks(book, float(p["fleck"]))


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


## The spine's shadow, held for the frames before the spread lights.
func _spine(book: Rect2, k: float) -> void:
	var d: FxEffectData = FxFamilyData.part(opt, &"spine")
	if d == null or k <= 0.0:
		return
	draw_rect(Rect2(Vector2(book.position.x - d.size_px * 0.35, book.position.y), Vector2(d.size_px, book.size.y)), Color(Palette.SHADOW, d.color.a * k))


## A few pink flecks off the spine as the spread lands (`u` 0..1 through the settle).
func _flecks(book: Rect2, u: float) -> void:
	var d: FxEffectData = FxFamilyData.part(opt, &"fleck")
	if d == null or u <= 0.0 or u >= 1.0:
		return
	var sd: int = seed_n()
	var e: float = 1.0 - pow(1.0 - u, 3.0)
	for k in mini(d.count, tier.debris_max):
		var y: float = book.position.y + book.size.y * (0.12 + 0.76 * FxKit.h(sd, 90 + k))
		var dir: Vector2 = Vector2.from_angle(-PI * 0.5 + (FxKit.h(sd, 100 + k) - 0.5) * deg_to_rad(d.cone_deg))
		dir.x = -absf(dir.x) - 0.4 if FxKit.h(sd, 110 + k) < 0.5 else absf(dir.x) + 0.4
		var p: Vector2 = Vector2(book.position.x, y) + dir.normalized() * d.spread_px * (0.4 + 0.6 * FxKit.h(sd, 120 + k)) * e + Vector2(0.0, FLECK_FALL_PX * u * u)
		var s: float = d.size_px * (0.6 + FxKit.h(sd, 130 + k) * 0.8)
		draw_rect(Rect2(p, Vector2(s, s * 0.7)), Color(d.color, 1.0 - u))


# --- the page turn (FX5-3) ------------------------------------------------------------------------------------------

## A host point as a screen UV (the still and the screen texture both cover the viewport).
func _suv(at: Vector2) -> Vector2:
	var vs: Vector2 = get_viewport_rect().size
	return (_sheet.get_global_transform_with_canvas() * at) / Vector2(maxf(vs.x, 1.0), maxf(vs.y, 1.0))


## Rect `r` from the old still (the page as it was).
func _old_rect(r: Rect2) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var uvs := PackedVector2Array()
	for q in pts:
		uvs.append(_suv(q))
	var col: Color = Palette.NO_TINT
	_sheet.draw_polygon(pts, PackedColorArray([col, col, col, col]), uvs, _old)


## The light on a part of the sheet bent `a` radians (its visible face's normal against the lamp): 1 lying flat.
func _light(a: float) -> float:
	# the face up at the start has normal (dir * sin a, cos a) in (x, up); the eye sees the face turned up
	var n := Vector2(float(_dir) * sin(a), cos(a))
	if n.y < 0.0:
		n = -n
	var l := Vector2(LIGHT_X, 1.0).normalized()
	var k: float = clampf(n.dot(l) / l.y, 0.0, 1.0)
	return TURN_AMBIENT + (1.0 - TURN_AMBIENT) * k


func _draw_turn() -> void:
	if _done or opt == null:
		return
	var from: Rect2 = _right if _dir < 0 else _left  # the page that turns
	var onto: Rect2 = _left if _dir < 0 else _right  # the page it lands on
	var spine: float = (_left.end.x + _right.position.x) * 0.5
	var gap: float = absf((_right.position.x if _dir < 0 else _left.end.x) - spine)
	var w: float = from.size.x
	var top: float = from.position.y
	var h: float = from.size.y
	var cy: float = top + h * 0.5
	var gap_end: float = absf((_left.end.x if _dir < 0 else _right.position.x) - spine)
	var p: Dictionary = turn(opt, times, t, gap, w, _dir, onto.size.x, gap_end)
	var nodes: Array = p["nodes"]
	var angles: Array = p["angles"]
	# 1. the page the sheet lands on, as it was, until the sheet covers it
	_old_rect(onto)
	# the screen point of each node (perspective: a part up off the page is drawn taller about the page's middle)
	var pts: Array[PackedVector2Array] = []
	for r in nodes.size():
		var line := PackedVector2Array()
		for q in (nodes[r] as PackedVector3Array):
			line.append(Vector2(spine + q.x, cy + (q.y - 0.5) * h * (1.0 + TURN_PERSPECTIVE * q.z / w)))
		pts.append(line)
	# 2. the spine's shade on the page uncovered, deepest while the sheet stands up
	var a_root: float = (angles[TURN_ROWS / 2] as PackedFloat32Array)[0]
	var sd: FxEffectData = FxFamilyData.part(opt, &"spine")
	if sd != null and a_root > 0.0 and a_root < PI:
		var x1: float = spine - float(_dir) * sd.size_px * 3.0
		var dark := Color(Palette.SHADOW, sd.color.a * 0.6 * sin(a_root))
		var clear := Color(Palette.SHADOW, 0.0)
		_sheet.draw_polygon(PackedVector2Array([Vector2(spine, top), Vector2(x1, top), Vector2(x1, top + h), Vector2(spine, top + h)]),
			PackedColorArray([dark, clear, clear, dark]))
	# 3. the sheet's shadow on the pages under it (cast down-right, away from the lamp; none where it lies flat)
	var book_l: float = _left.position.x
	var book_r: float = _right.end.x
	for r in TURN_ROWS:
		for c in TURN_COLS:
			var quad := PackedVector2Array()
			var cols := PackedColorArray()
			for ij in [Vector2i(r, c), Vector2i(r, c + 1), Vector2i(r + 1, c + 1), Vector2i(r + 1, c)]:
				var q: Vector3 = (nodes[ij.x] as PackedVector3Array)[ij.y]
				var at: Vector2 = (pts[ij.x] as PackedVector2Array)[ij.y] + TURN_SHADOW_OFF * q.z
				quad.append(Vector2(clampf(at.x, book_l, book_r), clampf(at.y, top, top + h)))
				var a: float = TURN_SHADOW_A * clampf(q.z / (TURN_SHADOW_RISE * w), 0.0, 1.0) * (1.0 - 0.5 * clampf(q.z / w, 0.0, 1.0))
				cols.append(Color(Palette.SHADOW, a))
			_sheet.draw_primitive(quad, cols, PackedVector2Array())
	# 4. the sheet, its parts drawn from the lowest up; each shows its face (the old page) or its back (the new one)
	var cells: Array = []
	for r in TURN_ROWS:
		var r0: PackedVector3Array = nodes[r]
		var r1: PackedVector3Array = nodes[r + 1]
		for c in TURN_COLS:
			cells.append(Vector3((r0[c].z + r0[c + 1].z + r1[c].z + r1[c + 1].z) * 0.25, r, c))
	# lowest first; ties by row then column (no order left to the sort)
	cells.sort_custom(func(x: Vector3, y: Vector3) -> bool:
		return x.x < y.x or (x.x == y.x and (x.y * TURN_COLS + x.z) < (y.y * TURN_COLS + y.z)))
	for cell in cells:
		var r: int = int(cell.y)
		var c: int = int(cell.z)
		var ar: PackedFloat32Array = angles[r]
		var back: bool = cos((ar[c] + ar[c + 1]) * 0.5) < 0.0
		var quad := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		for ij in [Vector2i(r, c), Vector2i(r, c + 1), Vector2i(r + 1, c + 1), Vector2i(r + 1, c)]:
			quad.append((pts[ij.x] as PackedVector2Array)[ij.y])
			var sh: float = _light((angles[ij.x] as PackedFloat32Array)[ij.y]) * (BACK_SHADE if back else 1.0)
			cols.append(Color(sh, sh, sh, 1.0))
			var u: float = float(ij.y) / TURN_COLS
			var reach: float = gap_end + u * onto.size.x if back else gap + u * w
			var vy: float = top + float(ij.x) / TURN_ROWS * h
			# each face reads only its own page (a page narrower than the sheet never shows the desk or the HUD beside it)
			if back:
				var xb: float = clampf(spine + float(_dir) * reach, onto.position.x, onto.end.x)
				uvs.append(_suv(Vector2(xb, vy)) + Vector2(2.0, 0.0))
			else:
				uvs.append(_suv(Vector2(clampf(spine - float(_dir) * reach, from.position.x, from.end.x), vy)))
		_sheet.draw_primitive(quad, cols, uvs, _old)
	# 5. the paper's edges: the free edge catches the lamp, the cut edges a thin dark line
	var free := PackedVector2Array()
	for r in nodes.size():
		free.append((pts[r] as PackedVector2Array)[TURN_COLS])
	var lift: float = sin(float(p["e"]) * PI)
	if lift > 0.0:
		_sheet.draw_polyline(free, Color(Palette.PAPER, TURN_EDGE_LIGHT * lift), TURN_EDGE_PX, true)
		_sheet.draw_polyline(pts[0], Color(Palette.SHADOW, TURN_EDGE_DARK * lift), TURN_EDGE_PX, true)
		_sheet.draw_polyline(pts[TURN_ROWS], Color(Palette.SHADOW, TURN_EDGE_DARK * lift), TURN_EDGE_PX, true)
	# 6. landed: a thin shadow line under its free edge, lifting through the settle
	var land: float = float(p["land"])
	if int(p["phase"]) == 3 and land < 1.0:
		var xe: float = free[0].x
		var xo: float = xe + float(_dir) * LAND_LINE_PX
		var la := Color(Palette.SHADOW, LAND_LINE_A * (1.0 - land))
		var lc := Color(Palette.SHADOW, 0.0)
		_sheet.draw_polygon(PackedVector2Array([Vector2(xe, top), Vector2(xo, top), Vector2(xo, top + h), Vector2(xe, top + h)]),
			PackedColorArray([la, lc, lc, la]))
