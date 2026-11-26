class_name NotebookCover
extends Control
## NB1.2 / NB1c: the cover layer of a closed ROSTER / ARCHIVE notebook, generated in code (A-202): a portrait
## composition book, black, with a cloth spine down the left edge and a graffiti TAG WALL on the
## front: mostly overlapping tag words and throw-ups in the graffiti face (`GraffitiPaint`: many sizes and angles, flat
## spray, outlined and block forms), spray splats with running drips, glitch / circuit blocks, scribbles and a few boxed
## stamps; die-cut icon stickers are a minority accent (about 10-15 % of the elements). The cover's colours come from a
## lead set picked by the seed (`lead_palette`), so two notebooks read differently at a glance. The label box (white, rounded, neon glow) is left clear:
## nothing is placed inside `label_rect()` and the box itself is drawn when `draw_label` is on.
## Words come from the game's own vocabulary (corporations, the four rigs' classes, GDD terms); never
## a placeholder name or a figure. Same seed + same size = the same cover.
##
## Slot API (the cover art layer of ClosedNotebook / the notebook screens):
## `NotebookCover.new(seed, size)`, then `label_rect()` (local px: the title goes in it),
## `body_rect()` (the front, right of the spine), `elements()` (the layout, for tests).
## View only: it ignores the mouse.

const WORDS: Array[String] = [
	"HALCYON", "MERIDIAN", "ORBITAL", "SOLACE", "REBEL CELL", "NEVER SLEEP", "TRUST NO ONE",
	"GHOST", "BREAKER", "RIGGER", "BOTNET", "FIREWALL", "MAINFRAME", "LOCKDOWN", "KILLZONE",
	"SAPPER", "HEAT", "SURGE", "DEFRAG", "DECOY", "SNIPE", "RELAY", "TURRET", "PORT SCAN",
]
## NB1d: the short words (a filler beside the label).
const SHORT_WORDS: Array[String] = ["GHOST", "HEAT", "SURGE", "DECOY", "SNIPE", "RELAY"]
const STAMPS: Array[String] = ["LOCKDOWN", "HEAT", "FIREWALL", "MAINFRAME", "KILLZONE", "SURGE"]
const NEON: Array[Color] = [
	NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, NbPalette.H_7CFF3A, NbPalette.H_B04DFF, NbPalette.H_FF8A2A, NbPalette.H_FFE85A,
]
## NB1c: the lead colour sets (a lead colour twice, then the accents); an odd seed leads pink / cyan, an even one acid green / orange.
const LEAD_ODD: Array[Color] = [
	NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, NbPalette.H_B04DFF, NbPalette.H_FFE85A,
]
const LEAD_EVEN: Array[Color] = [
	NbPalette.H_7CFF3A, NbPalette.H_FF8A2A, NbPalette.H_7CFF3A, NbPalette.H_FF8A2A, NbPalette.H_FFE85A, NbPalette.H_5CE1FF,
]
## Tag forms by hash share: SPRAY below the first, OUTLINE below the second, else BLOCK.
const TAG_SPRAY_SHARE := 0.4
const TAG_OUTLINE_SHARE := 0.7
const COVER_BLACK := NbPalette.H_0D0B14
const SPINE_BLACK := NbPalette.H_15131B
const SPINE_THREAD := NbPalette.H_2E2B38
const GLOW_CYAN := NbPalette.H_5CE1FF
## The cover at its design size; every size below scales with size.x / DESIGN_W.
const DESIGN_SIZE := Vector2(560.0, 740.0)
const SPINE_K := 0.065
const CORNER_R_K := 0.045
## The label box: share of the front's width and height, and its top.
const LABEL_W_K := 0.76
const LABEL_H_K := 0.27
const LABEL_TOP_K := 0.2
## Element counts at the design size.
const TAGS := 100
const THROWS := 6
const STAMP_COUNT := 3
const SPLATS := 9
const STICKERS := 6
const MINIS := 11
## Upright words packed into the strips the label leaves at its sides.
const SIDE_WORDS := 20
const SCRIBBLES := 6
const CIRCUITS := 4
const GLITCHES := 5
const SCUFFS := 40
## Placement tries before an element is dropped, and the keep-clear margin around the label.
const TRIES := 40
const LABEL_MARGIN := 4.0
## The centred label of the build's notebook (NotebookLook cover_label_share) the baked cover leaves clear (the big
## book's taller label simply covers some art).
const BAKED_LABEL_SHARE := Vector2(0.78, 0.3)
## The baked cover is denser (a closed book is shown small): element counts times this.
const BAKED_DENSITY := 1.5
## NB1d: the gap fill. After the plan, the front is walked in cells of FILL_CELL (design px); a cell whose centre no element's ink
## (its box shrunk to FILL_INK) covers gets a small tag, glitch block or splat, so no black shows at the sides or around the label.
const FILL_CELL := 16.0
const FILL_INK := 0.6
## Filler forms by hash share: tag below the first, glitch below the second, else splat; filler tag size (px at design size).
const FILL_TAG_SHARE := 0.62
const FILL_GLITCH_SHARE := 0.84
const FILL_TAG_S := Vector2(12.0, 22.0)

var cover_seed: int = 0:
	set(v):
		cover_seed = v
		_rebuild()
## Baked mode (the cover_art_path slot texture): no spine, no label box drawn, the label keep-out is the notebook
## look's centred label (BAKED_LABEL_SHARE) so the build's own label sits over clear black. Set before the first draw.
var baked: bool = false:
	set(v):
		baked = v
		_rebuild()
var draw_label: bool = true:
	set(v):
		draw_label = v
		queue_redraw()
var _elems: Array[Dictionary] = []


func _init(p_seed: int = 1, p_size: Vector2 = DESIGN_SIZE) -> void:
	name = "NotebookCover"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	NbFontWarm.attach(self)
	cover_seed = p_seed
	resized.connect(_rebuild)


## The front of the book (right of the spine), local px.
func body_rect() -> Rect2:
	var sp: float = 0.0 if baked else size.x * SPINE_K
	return Rect2(sp, 0.0, size.x - sp, size.y)


## The lead colour set for a seed.
static func lead_palette(p_seed: int) -> Array[Color]:
	return LEAD_ODD if p_seed % 2 != 0 else LEAD_EVEN


## The label box (kept clear of art), local px.
func label_rect() -> Rect2:
	return label_for(size, baked)


## The label box of a cover of `p_size`.
static func label_for(p_size: Vector2, p_baked: bool = false) -> Rect2:
	if p_baked:
		var lw: float = p_size.x * BAKED_LABEL_SHARE.x
		var lh: float = p_size.y * BAKED_LABEL_SHARE.y
		return Rect2((p_size.x - lw) * 0.5, (p_size.y - lh) * 0.5, lw, lh)
	var sp: float = p_size.x * SPINE_K
	var bw: float = p_size.x - sp
	var w: float = bw * LABEL_W_K
	return Rect2(sp + (bw - w) * 0.5, p_size.y * LABEL_TOP_K, w, p_size.y * LABEL_H_K)


## The layout: one Dictionary per element (kind, pos, rot, s, col, text, rect (its bounding box), key).
func elements() -> Array[Dictionary]:
	return _elems


## The cover's layout for (seed, size): pure and deterministic; nothing intersects the label box.
static func layout(p_seed: int, p_size: Vector2, p_baked: bool = false) -> Array[Dictionary]:
	var u: float = p_size.x / DESIGN_SIZE.x
	var sp: float = 0.0 if p_baked else p_size.x * SPINE_K
	var front := Rect2(sp + 8.0 * u, 8.0 * u, p_size.x - sp - 16.0 * u, p_size.y - 16.0 * u)
	var keep := label_for(p_size, p_baked).grow(LABEL_MARGIN * u)
	var out: Array[Dictionary] = []
	var key: int = 0
	# back to front: scribbles and circuits under, then tags, splats, stamps, die-cut stickers over
	var plan: Array = [
		[&"circuit", CIRCUITS], [&"glitch", GLITCHES], [&"scribble", SCRIBBLES], [&"throw", THROWS], [&"side", SIDE_WORDS], [&"tag", TAGS],
		[&"splat", SPLATS], [&"stamp", STAMP_COUNT], [&"mini", MINIS], [&"sticker", STICKERS],
	]
	for entry in plan:
		var kind: StringName = entry[0]
		for n in int(float(entry[1]) * (BAKED_DENSITY if p_baked else 1.0)):
			key += 1
			var e := _place(p_seed, key, kind, front, keep, u)
			if not e.is_empty():
				out.append(e)
	_fill_gaps(out, p_seed, key, front, keep, u)
	return out


## NB1d: puts a small element in every cell the layout leaves bare (row by row, so it is deterministic); the label keep-out stays clear.
static func _fill_gaps(out: Array[Dictionary], p_seed: int, key_from: int, front: Rect2, keep: Rect2, u: float) -> void:
	var ink: Array[Rect2] = []
	for e in out:
		var r: Rect2 = e["rect"]
		ink.append(r.grow_individual(-r.size.x * (1.0 - FILL_INK) * 0.5, -r.size.y * (1.0 - FILL_INK) * 0.5, -r.size.x * (1.0 - FILL_INK) * 0.5, -r.size.y * (1.0 - FILL_INK) * 0.5))
	var cell: float = FILL_CELL * u
	var key: int = key_from
	var y: float = front.position.y
	while y < front.end.y - cell * 0.4:
		var x: float = front.position.x
		while x < front.end.x - cell * 0.4:
			var c := Vector2(minf(x + cell * 0.5, front.end.x - cell * 0.3), minf(y + cell * 0.5, front.end.y - cell * 0.3))
			x += cell
			var covered: bool = false
			for r in ink:
				if r.has_point(c):
					covered = true
					break
			if covered:
				continue
			key += 1
			var e: Dictionary = _filler(p_seed, key, c, front, keep, u)
			if not e.is_empty():
				out.append(e)
				var rr: Rect2 = e["rect"]
				ink.append(rr.grow_individual(-rr.size.x * (1.0 - FILL_INK) * 0.5, -rr.size.y * (1.0 - FILL_INK) * 0.5, -rr.size.x * (1.0 - FILL_INK) * 0.5, -rr.size.y * (1.0 - FILL_INK) * 0.5))
		y += cell


## One filler element centred at `c`; empty when it would touch the label keep-out or leave the front.
static func _filler(p_seed: int, key: int, c: Vector2, front: Rect2, keep: Rect2, u: float, small: bool = false) -> Dictionary:
	var pal: Array[Color] = lead_palette(p_seed)
	var col: Color = pal[NbHash.index(p_seed, key * 13 + 1, pal.size())]
	var col2: Color = pal[NbHash.index(p_seed, key * 13 + 9, pal.size())]
	var pick: float = NbHash.unit(p_seed, key * 13 + 7)
	var kind: StringName = &"tag" if (small or pick < FILL_TAG_SHARE) else (&"glitch" if pick < FILL_GLITCH_SHARE else &"splat")
	var rot: float = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -32.0, 32.0))
	var text: String = ""
	var form: int = int(GraffitiPaint.Style.SPRAY)
	var s: float
	var box: Vector2
	match kind:
		&"tag":
			text = WORDS[NbHash.index(p_seed, key * 13 + 3, WORDS.size())]
			s = NbHash.range_f(p_seed, key * 13 + 4, FILL_TAG_S.x, FILL_TAG_S.y) * u
			box = Vector2(float(text.length()) * s * 0.5 + s * 0.5, s * 1.3)
			var fh: float = NbHash.unit(p_seed, key * 13 + 6)
			form = int(GraffitiPaint.Style.SPRAY) if fh < TAG_SPRAY_SHARE else (int(GraffitiPaint.Style.OUTLINE) if fh < TAG_OUTLINE_SHARE else int(GraffitiPaint.Style.BLOCK))
			if NbHash.unit(p_seed, key * 13 + 8) < 0.5:
				rot = PI * 0.5 + rot * 0.4  # upright words fit the narrow strips at the sides
			if small:  # the retry beside the label: a short word, level, at the smallest size
				text = SHORT_WORDS[NbHash.index(p_seed, key * 13 + 3, SHORT_WORDS.size())]
				s = FILL_TAG_S.x * u * 0.8
				box = Vector2(float(text.length()) * s * 0.5 + s * 0.5, s * 1.3)
				rot = 0.0
		&"glitch":
			s = NbHash.range_f(p_seed, key * 13 + 4, 30.0, 56.0) * u
			box = Vector2(s * 1.6, s * 0.7)
			rot = 0.0
		_:
			s = NbHash.range_f(p_seed, key * 13 + 5, 7.0, 12.0) * u
			box = Vector2(s * 2.4, s * 2.4 + 70.0 * u)
			rot = 0.0
	var half := _half_extent(box, rot)
	var pos := Vector2(clampf(c.x, front.position.x + half.x, front.end.x - half.x), clampf(c.y, front.position.y + half.y, front.end.y - half.y))
	var r := Rect2(pos - half, half * 2.0)
	if r.intersects(keep):
		return {} if small else _filler(p_seed, key, c, front, keep, u, true)
	return {"kind": kind, "pos": pos, "rot": rot, "s": s, "col": col, "col2": col2, "form": form, "text": text, "rect": r, "key": key, "box": box}


static func _half_extent(box: Vector2, rot: float) -> Vector2:
	return Vector2(absf(cos(rot)) * box.x + absf(sin(rot)) * box.y, absf(sin(rot)) * box.x + absf(cos(rot)) * box.y) * 0.5


static func _place(p_seed: int, key: int, kind: StringName, front: Rect2, keep: Rect2, u: float) -> Dictionary:
	var pal: Array[Color] = lead_palette(p_seed)
	var col: Color = pal[NbHash.index(p_seed, key * 13 + 1, pal.size())]
	var col2: Color = pal[NbHash.index(p_seed, key * 13 + 9, pal.size())]
	var form: int = 0
	var rot: float = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -32.0, 32.0))
	var text: String = ""
	var s: float = 0.0
	var box := Vector2.ZERO
	match kind:
		&"tag", &"side":
			text = WORDS[NbHash.index(p_seed, key * 13 + 3, WORDS.size())]
			var big: float = NbHash.unit(p_seed, key * 13 + 4)
			s = (14.0 + big * big * 44.0) * u * (0.62 if kind == &"side" else 1.0)
			box = Vector2(float(text.length()) * s * 0.5 + s * 0.5, s * 1.3)
			var fh: float = NbHash.unit(p_seed, key * 13 + 6)
			form = int(GraffitiPaint.Style.SPRAY) if fh < TAG_SPRAY_SHARE else (int(GraffitiPaint.Style.OUTLINE) if fh < TAG_OUTLINE_SHARE else int(GraffitiPaint.Style.BLOCK))
		&"throw":
			text = WORDS[NbHash.index(p_seed, key * 13 + 3, WORDS.size())]
			s = NbHash.range_f(p_seed, key * 13 + 4, 40.0, 62.0) * u
			box = Vector2(float(text.length()) * s * 0.5 + s * 0.8, s * 1.7)
			rot = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -14.0, 14.0))
		&"glitch":
			s = NbHash.range_f(p_seed, key * 13 + 4, 46.0, 96.0) * u
			box = Vector2(s * 1.6, s * 0.7)
			rot = 0.0
		&"mini":
			s = NbHash.range_f(p_seed, key * 13 + 5, 12.0, 20.0) * u
			box = Vector2(s * 2.2, s * 2.2)
		&"stamp":
			text = STAMPS[NbHash.index(p_seed, key * 13 + 3, STAMPS.size())]
			s = 17.0 * u
			box = Vector2(float(text.length()) * s * 0.62 + 18.0 * u, s * 1.9)
			rot = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -9.0, 9.0))
		&"splat":
			s = NbHash.range_f(p_seed, key * 13 + 5, 10.0, 22.0) * u
			box = Vector2(s * 2.4, s * 2.4 + 70.0 * u)
			rot = 0.0
		&"sticker":
			s = NbHash.range_f(p_seed, key * 13 + 5, 20.0, 30.0) * u
			box = Vector2(s * 2.2, s * 2.2)
		&"scribble":
			s = NbHash.range_f(p_seed, key * 13 + 5, 60.0, 130.0) * u
			box = Vector2(s * 1.4, s * 0.9)
		_:
			s = NbHash.range_f(p_seed, key * 13 + 5, 70.0, 120.0) * u
			box = Vector2(s * 1.6, s * 1.3)
	var half := _half_extent(box, rot)
	var base_rot: float = rot
	var base_half: Vector2 = half
	for t in TRIES:
		rot = base_rot
		half = base_half
		# the first try follows the R2 low-discrepancy sequence (an even spread over the cover), later tries are hashed
		var ux: float = NbHash.unit(p_seed, key * 131 + t * 2)
		var uy: float = NbHash.unit(p_seed, key * 131 + t * 2 + 1)
		if t == 0:
			var o: float = NbHash.unit(p_seed, 7777)
			ux = fposmod(o + float(key) * 0.7548776662, 1.0)
			uy = fposmod(o * 0.5 + float(key) * 0.5698402910, 1.0)
		var px: float = front.position.x + half.x + ux * maxf(front.size.x - half.x * 2.0, 1.0)
		var py: float = front.position.y + half.y + uy * maxf(front.size.y - half.y * 2.0, 1.0)
		if kind == &"side" or t % 2 == 1:
			# every other try looks beside the label (the strips its sides leave), so the whole cover fills, not just top and bottom
			# (words stand upright along it: they are wider than the strip is)
			if kind == &"tag" or kind == &"side":
				rot = (PI * 0.5 if t % 4 == 1 else -PI * 0.5) + NbHash.range_f(p_seed, key * 131 + t, -0.18, 0.18)
				half = _half_extent(box, rot)
				px = front.position.x + half.x + ux * maxf(front.size.x - half.x * 2.0, 1.0)
			py = clampf(keep.position.y + uy * keep.size.y, front.position.y + half.y, front.end.y - half.y)
		var r := Rect2(Vector2(px, py) - half, half * 2.0)
		if r.intersects(keep):
			continue
		var out_kind: StringName = &"tag" if kind == &"side" else kind
		return {"kind": out_kind, "pos": Vector2(px, py), "rot": rot, "s": s, "col": col, "col2": col2, "form": form, "text": text, "rect": r, "key": key, "box": box}
	return {}


func _rebuild() -> void:
	_elems = layout(cover_seed, size, baked)
	queue_redraw()


func _draw() -> void:
	var u: float = size.x / DESIGN_SIZE.x
	var sp: float = 0.0 if baked else size.x * SPINE_K
	var cr: float = size.x * CORNER_R_K
	# the board: black, right corners rounded
	draw_colored_polygon(_rounded_poly(Rect2(Vector2.ZERO, size), 0.0, cr), COVER_BLACK)
	_draw_scuffs(u)
	for e in _elems:
		_draw_element(e, u)
	if draw_label and not baked:
		_draw_label(u)
	if not baked:
		_draw_spine(sp, u)
	# the board's edge: a thin lighter rim so the black cover reads on a dark desk
	var edge := _rounded_poly(Rect2(Vector2.ZERO, size), 0.0, cr)
	edge.append(edge[0])
	draw_polyline(edge, NbPalette.N_1_1_1_0p16, maxf(1.5, 2.0 * u))


func _draw_scuffs(u: float) -> void:
	var front := body_rect()
	for i in int(SCUFFS):
		var p := front.position + Vector2(NbHash.unit(cover_seed, 9000 + i * 3), NbHash.unit(cover_seed, 9001 + i * 3)) * front.size
		var a: float = NbHash.range_f(cover_seed, 9002 + i * 3, 0.0, TAU)
		var l: float = NbHash.range_f(cover_seed, 9500 + i, 6.0, 26.0) * u
		draw_line(p, p + Vector2(cos(a), sin(a)) * l, NbPalette.N_1_1_1_0p07, 1.0)


func _draw_spine(sp: float, u: float) -> void:
	draw_rect(Rect2(0.0, 0.0, sp, size.y), SPINE_BLACK)
	# cloth weave: fine horizontal threads, and the two stitched seams
	var y: float = 0.0
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(sp, y), Color(SPINE_THREAD, 0.5), 1.0)
		y += 3.0 * u
	draw_line(Vector2(sp, 0.0), Vector2(sp, size.y), NbPalette.N_0_0_0_0p8, 3.0 * u)
	draw_line(Vector2(sp - 3.0 * u, 0.0), Vector2(sp - 3.0 * u, size.y), NbPalette.N_1_1_1_0p1, 1.0)
	var sy: float = 14.0 * u
	while sy < size.y:
		draw_line(Vector2(sp * 0.5, sy), Vector2(sp * 0.5, sy + 7.0 * u), Color(SPINE_THREAD, 0.9), 1.5)
		sy += 22.0 * u


func _draw_label(u: float) -> void:
	var r := label_rect()
	var sb := StyleBoxFlat.new()
	sb.bg_color = NbPalette.H_F6F4EE
	sb.set_corner_radius_all(int(20.0 * u))
	sb.border_color = NbPalette.N_0p05_0p05_0p08_1p0
	sb.set_border_width_all(maxi(2, int(3.0 * u)))
	sb.shadow_color = Color(GLOW_CYAN, 0.55)
	sb.shadow_size = int(26.0 * u)
	draw_style_box(sb, r)
	# a pink second glow under the cyan, off to one side
	var sb2 := StyleBoxFlat.new()
	sb2.bg_color = NbPalette.N_0_0_0_0
	sb2.set_corner_radius_all(int(20.0 * u))
	sb2.shadow_color = Color(NEON[0], 0.25)
	sb2.shadow_size = int(14.0 * u)
	sb2.shadow_offset = Vector2(4.0 * u, 5.0 * u)
	draw_style_box(sb2, r)
	draw_style_box(sb, r)


## A rounded rectangle as a polygon; the left corners follow `left_r`, the right ones `right_r`.
static func _rounded_poly(r: Rect2, left_r: float, right_r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps: int = 8
	var corners: Array = [
		[Vector2(r.end.x - right_r, r.position.y + right_r), -PI * 0.5, right_r],
		[Vector2(r.end.x - right_r, r.end.y - right_r), 0.0, right_r],
		[Vector2(r.position.x + left_r, r.end.y - left_r), PI * 0.5, left_r],
		[Vector2(r.position.x + left_r, r.position.y + left_r), PI, left_r],
	]
	for c in corners:
		for i in steps + 1:
			var a: float = float(c[1]) + float(i) / float(steps) * PI * 0.5
			pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * float(c[2]))
	return pts


func _draw_element(e: Dictionary, u: float) -> void:
	var pos: Vector2 = e["pos"]
	var rot: float = e["rot"]
	var s: float = e["s"]
	var col: Color = e["col"]
	var key: int = e["key"]
	draw_set_transform(pos, rot, Vector2.ONE)
	match e["kind"]:
		&"tag", &"throw":
			_draw_tag(e, Transform2D(rot, pos), u)
		&"glitch":
			_draw_glitch(s, col, key)
		&"stamp":
			_draw_stamp(e["text"], s, col, u)
		&"splat":
			_draw_splat(s, col, key, u)
		&"sticker", &"mini":
			_draw_sticker(s, col, key, u)
		&"scribble":
			_draw_scribble(s, col, key, u)
		_:
			_draw_circuit(s, col, key, u)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A tag or throw-up: the word in the graffiti face through `GraffitiPaint` (spray / outlined / block / wildstyle forms), with a
## few running drips in its own colour (black cover: the outline's dark would not show).
func _draw_tag(e: Dictionary, xf: Transform2D, u: float) -> void:
	var text: String = e["text"]
	var s: float = e["s"]
	var col: Color = e["col"]
	var key: int = e["key"]
	var f := GraffitiTitle.face()
	var fs: int = maxi(int(s), 8)
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * GraffitiPaint.OVERLAP_K
	var base := Vector2(-w * 0.5, fs * 0.35)
	var n: int = 0
	if fs >= int(18.0 * u):
		n = 1 + NbHash.index(cover_seed, key * 5 + 1, 3) + (1 if fs >= int(30.0 * u) else 0)
	if e["kind"] == &"throw":
		GraffitiPaint.paint(self, base, text, fs, cover_seed * 131 + key, n + 2, GraffitiPaint.Style.FULL, col, e["col2"], xf, col)
	else:
		GraffitiPaint.paint(self, base, text, fs, cover_seed * 131 + key, n, e["form"] as GraffitiPaint.Style, col.lightened(0.25), col, xf, col)


## A glitch block: offset bars of cyan and pink, like a torn scanline.
func _draw_glitch(s: float, col: Color, key: int) -> void:
	for i in 6:
		var y: float = (float(i) - 3.0) * s * 0.1
		var x0: float = -s * 0.7 + NbHash.range_f(cover_seed, key * 29 + i, -0.3, 0.3) * s
		var w: float = s * NbHash.range_f(cover_seed, key * 29 + 10 + i, 0.4, 1.4)
		var h: float = s * NbHash.range_f(cover_seed, key * 29 + 20 + i, 0.05, 0.12)
		draw_rect(Rect2(x0 + s * 0.07, y + h * 0.4, w, h), Color(NEON[0], 0.55))
		draw_rect(Rect2(x0, y, w, h), Color(GLOW_CYAN, 0.85) if i % 2 == 0 else Color(col, 0.85))


func _draw_stamp(text: String, s: float, col: Color, u: float) -> void:
	var f := Palette.display()
	var fs: int = maxi(int(s), 8)
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(-w * 0.5 - 8.0 * u, -fs * 0.95, w + 16.0 * u, fs * 1.9)
	draw_rect(r, NbPalette.N_0p04_0p03_0p08_0p9)
	draw_rect(r, col, false, maxf(2.0, 2.5 * u))
	draw_string(f, Vector2(-w * 0.5, fs * 0.38), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# tick marks along the lower edge, like a barcode run
	for i in 6:
		var x: float = r.position.x + 6.0 * u + float(i) * (r.size.x - 12.0 * u) / 5.0
		draw_line(Vector2(x, r.end.y - 5.0 * u), Vector2(x, r.end.y - 1.0), col, 1.5)


func _draw_splat(s: float, col: Color, key: int, u: float) -> void:
	draw_circle(Vector2.ZERO, s * 1.45, Color(col, 0.16))
	draw_circle(Vector2.ZERO, s, col)
	draw_circle(Vector2(-s * 0.3, -s * 0.3), s * 0.28, NbPalette.N_1_1_1_0p45)
	for i in 7:
		var a: float = NbHash.range_f(cover_seed, key * 17 + i, 0.0, TAU)
		var d: float = s * NbHash.range_f(cover_seed, key * 17 + 30 + i, 1.3, 2.1)
		draw_circle(Vector2(cos(a), sin(a)) * d, s * NbHash.range_f(cover_seed, key * 17 + 60 + i, 0.07, 0.2), col)
	for i in 2:
		var dx: float = s * NbHash.range_f(cover_seed, key * 17 + 90 + i, -0.6, 0.6)
		var dl: float = NbHash.range_f(cover_seed, key * 17 + 100 + i, 28.0, 64.0) * u
		GraffitiTitle.draw_drip(self, Vector2(dx, 0.0), dl, int(s * 6.0), col)


func _draw_scribble(s: float, col: Color, key: int, u: float) -> void:
	# a spray-can squiggle: a seeded random walk with loops, drawn as a glowing wide line
	var pts := PackedVector2Array()
	var p := Vector2(-s * 0.6, 0.0)
	var a: float = 0.0
	for i in 22:
		pts.append(p)
		a += NbHash.range_f(cover_seed, key * 41 + i, -1.6, 1.6)
		p += Vector2(cos(a) * 0.35, sin(a) * 0.5) * s * 0.18 + Vector2(s * 0.045, 0.0)
	draw_polyline(pts, Color(col, 0.25), maxf(6.0, 9.0 * u), true)
	draw_polyline(pts, col, maxf(2.0, 3.2 * u), true)


func _draw_circuit(s: float, col: Color, key: int, u: float) -> void:
	# a cyan circuit scrap: orthogonal traces ending in pads
	var c: Color = Color(GLOW_CYAN, 0.8) if NbHash.unit(cover_seed, key) > 0.4 else Color(col, 0.8)
	for i in 5:
		var y: float = (float(i) - 2.0) * s * 0.22
		var x0: float = -s * 0.8
		var x1: float = s * NbHash.range_f(cover_seed, key * 7 + i, -0.1, 0.8)
		var jog: float = NbHash.range_f(cover_seed, key * 7 + 20 + i, -0.18, 0.18) * s
		var pts := PackedVector2Array([Vector2(x0, y), Vector2(x1 * 0.5, y), Vector2(x1 * 0.5 + absf(jog) * 0.5, y + jog), Vector2(x1, y + jog)])
		draw_polyline(pts, c, maxf(1.5, 2.0 * u))
		draw_circle(pts[3], maxf(2.5, 3.5 * u), c)
	draw_rect(Rect2(-s * 0.1, -s * 0.2, s * 0.3, s * 0.4), NbPalette.N_0p04_0p03_0p08_1p0, true)
	draw_rect(Rect2(-s * 0.1, -s * 0.2, s * 0.3, s * 0.4), c, false, maxf(1.5, 2.0 * u))


func _draw_sticker(s: float, col: Color, key: int, u: float) -> void:
	var shape: int = key % 5
	var pts := _sticker_poly(shape, s)
	var border: float = maxf(4.0, s * 0.13)
	# drop shadow, the white die-cut border, then the colour field and its glyph
	draw_colored_polygon(_offset_poly(pts, border, Vector2(3.0 * u, 4.0 * u)), NbPalette.N_0_0_0_0p5)
	draw_colored_polygon(_offset_poly(pts, border, Vector2.ZERO), NbPalette.H_F4F1E8)
	draw_colored_polygon(pts, col.darkened(0.15))
	draw_colored_polygon(_offset_poly(pts, -s * 0.12, Vector2.ZERO), col)
	var ink := NbPalette.N_0p05_0p04_0p1_1p0
	match shape:
		0:  # bolt
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.1, -s * 0.55), Vector2(-s * 0.3, s * 0.05), Vector2(-s * 0.02, s * 0.05), Vector2(-s * 0.12, s * 0.55), Vector2(s * 0.3, -s * 0.08), Vector2(s * 0.03, -s * 0.08)]), ink)
		1:  # eye
			draw_colored_polygon(_eye_poly(s * 0.62, s * 0.3), ink)
			draw_circle(Vector2.ZERO, s * 0.17, col)
			draw_circle(Vector2.ZERO, s * 0.08, ink)
		2:  # chevrons
			for i in 3:
				var y: float = (float(i) - 1.0) * s * 0.28
				draw_polyline(PackedVector2Array([Vector2(-s * 0.32, y - s * 0.12), Vector2(0.0, y + s * 0.1), Vector2(s * 0.32, y - s * 0.12)]), ink, maxf(3.0, s * 0.1))
		3:  # power mark
			draw_arc(Vector2.ZERO, s * 0.36, deg_to_rad(-60.0), deg_to_rad(240.0), 24, ink, maxf(3.0, s * 0.1))
			draw_line(Vector2(0.0, -s * 0.5), Vector2(0.0, -s * 0.05), ink, maxf(3.0, s * 0.1))
		_:  # cross-hair
			draw_arc(Vector2.ZERO, s * 0.36, 0.0, TAU, 28, ink, maxf(3.0, s * 0.08))
			draw_line(Vector2(-s * 0.55, 0.0), Vector2(s * 0.55, 0.0), ink, maxf(2.0, s * 0.06))
			draw_line(Vector2(0.0, -s * 0.55), Vector2(0.0, s * 0.55), ink, maxf(2.0, s * 0.06))
	# a gloss streak across the vinyl
	draw_line(Vector2(-s * 0.55, -s * 0.5), Vector2(-s * 0.1, -s * 0.8), NbPalette.N_1_1_1_0p35, maxf(2.0, s * 0.07))


static func _sticker_poly(shape: int, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		0:  # hexagon
			for i in 6:
				var a: float = TAU * float(i) / 6.0 + PI / 6.0
				pts.append(Vector2(cos(a), sin(a)) * s)
		1:  # circle
			for i in 28:
				var a: float = TAU * float(i) / 28.0
				pts.append(Vector2(cos(a), sin(a)) * s)
		2:  # shield
			pts = PackedVector2Array([Vector2(-s, -s * 0.9), Vector2(s, -s * 0.9), Vector2(s, s * 0.1), Vector2(0.0, s * 1.05), Vector2(-s, s * 0.1)])
		3:  # rounded square
			pts = _rounded_poly(Rect2(-s * 0.9, -s * 0.9, s * 1.8, s * 1.8), s * 0.3, s * 0.3)
		_:  # starburst
			for i in 16:
				var a: float = TAU * float(i) / 16.0
				var r: float = s * (1.0 if i % 2 == 0 else 0.78)
				pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


## The polygon pushed outward by `d` px from its centroid (a cheap die-cut border) and moved by `by`.
static func _offset_poly(pts: PackedVector2Array, d: float, by: Vector2) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var out := PackedVector2Array()
	for p in pts:
		var dir: Vector2 = (p - c).normalized()
		out.append(p + dir * d + by)
	return out


static func _eye_poly(w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var t: float = float(i) / 12.0
		pts.append(Vector2(lerpf(-w, w, t), -h * sin(t * PI)))
	for i in range(11, 0, -1):
		var t2: float = float(i) / 12.0
		pts.append(Vector2(lerpf(-w, w, t2), h * sin(t2 * PI)))
	return pts
