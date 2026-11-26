class_name NotebookCoverArt
extends RefCounted
## PNA1 NB1 / NB2: the sticker-bombed cover of a closed notebook (designer references nb_ref_1 / nb_ref_2): spray blobs, then three
## layers of overlapping neon graffiti words (several sizes, angles and faces, each word once before any repeats) with drips,
## and bigger die-cut stickers (white edge, a StatIcon in a neon fill), laid on the black cover in a seeded, jittered grid that
## keeps clear of the label and inside its rounded corners. Same seed and size = same cover (a hash of the seed, no RNG).
## View only; every knob is NotebookLook "Sticker cover".

const STYLE_ROSTER := 0
const STYLE_ARCHIVE := 1
const ICONS_ROSTER: Array[StringName] = [StatIcon.OPERATIVE, StatIcon.CREW, StatIcon.RAIDS, StatIcon.HEAT, StatIcon.ICE, StatIcon.HP, StatIcon.ELITE, StatIcon.FIGHT]
const ICONS_ARCHIVE: Array[StringName] = [StatIcon.CARDS, StatIcon.FIRMWARE, StatIcon.TERMINAL, StatIcon.CODEX, StatIcon.ARMORY, StatIcon.DAEMON, StatIcon.SHOP, StatIcon.SCHEMATICS]
const EDGE := 0.12
const OUTLINE := 0.22
const DRIP_W := 0.12
const DRIP_LEN := 1.2
const TURN_DEG := 18.0
const KEEP_CLEAR := 4.0
## The layers: word size against the base for each, the big stickers' count and size (multiples of the base word size), the spray
## blobs' count, radius (share of the cover's width) and alpha, the scuffs on the worn edge.
const LAYER_K: Array[float] = [1.35, 0.95, 0.65]
const BIG_STICKERS := 7
const BIG_K := 3.0
const BLOBS := 9
const BLOB_R := 0.16
const BLOB_A := 0.2
const SCUFFS := 14
const SCUFF_LEN := 7.0


## The graffiti words of a style (the game's own words; translated).
static func words(style: int) -> PackedStringArray:
	var raw: Array[String] = []
	if style == STYLE_ARCHIVE:
		raw = ["DECK", "CHIP", "ICE", "DATA", "SPIKE", "NET", "LOG", "STICKER", "IMPLANT", "TALENT", "WEAPON", "TRACE", "CODE", "VAULT"]
	else:
		raw = ["CREW", "RAID", "HEAT", "CELL", "TRACE", "NEON", "RUN", "GHOST", "BREAKER", "RIGGER", "WRECKER", "STREET", "HQ", "RIOT"]
	var out := PackedStringArray()
	for w in raw:
		out.append(TranslationServer.translate(w))
	return out


## True when `p` lies inside the rounded rectangle `r` (corner radius `rad`).
static func inside(r: Rect2, rad: float, p: Vector2) -> bool:
	if not r.has_point(p):
		return false
	var cx: float = clampf(p.x, r.position.x + rad, r.end.x - rad)
	var cy: float = clampf(p.y, r.position.y + rad, r.end.y - rad)
	return p.distance_to(Vector2(cx, cy)) <= rad


## Draws the bombing into `body` (the cover without its spine) on `ci`, keeping clear of `label`. `rad` is the cover's outer corner
## radius (the right corners are round; the left side is the spine).
static func draw(ci: CanvasItem, body: Rect2, seed: int, style: int, look: NotebookLook, label: Rect2, rad: float = 0.0) -> void:
	var ws: PackedStringArray = words(style)
	var icons: Array[StringName] = ICONS_ARCHIVE if style == STYLE_ARCHIVE else ICONS_ROSTER
	var inks: Array[Color] = look.cover_inks
	if inks.is_empty():
		return
	var clear: Rect2 = label.grow(KEEP_CLEAR)
	var fonts: Array[Font] = [Palette.marker(), Palette.hand(), Palette.display()]
	# spray blobs under everything: soft neon clouds so no part of the cover is plain black
	for b in BLOBS:
		var kb: int = seed * 71 + b * 13
		var c := body.position + Vector2((NotebookInk.jitter(kb, 1) * 0.5 + 0.5) * body.size.x, (NotebookInk.jitter(kb, 2) * 0.5 + 0.5) * body.size.y)
		var ink: Color = inks[b % inks.size()]
		for ring in 4:
			ci.draw_circle(c, body.size.x * BLOB_R * (1.0 - ring * 0.22), Color(ink, BLOB_A * 0.5))
	var i: int = 0
	var base: float = maxf(8.0, body.size.y * look.cover_scrawl_share)
	for layer in LAYER_K.size():
		var px: float = base * LAYER_K[layer]
		var cell := Vector2(px * 3.0, px * 1.7)
		var cols: int = maxi(1, floori(body.size.x / cell.x))
		var rows: int = maxi(1, floori(body.size.y / cell.y))
		var cw: float = body.size.x / cols
		var ch: float = body.size.y / rows
		var shift := Vector2(cw, ch) * (0.35 * layer)
		for gy in rows:
			for gx in cols:
				var key: int = seed * 131 + i * 17
				var c: Vector2 = body.position + shift + Vector2((gx + 0.5) * cw, (gy + 0.5) * ch) \
					+ Vector2(NotebookInk.jitter(key, 2) * cw * 0.3, NotebookInk.jitter(key, 3) * ch * 0.3)
				var rot: float = deg_to_rad(NotebookInk.jitter(key, 4) * TURN_DEG)
				var ink: Color = inks[(absi(seed) + i * 3 + gy + layer) % inks.size()]
				var f: Font = fonts[(i + layer) % fonts.size()]
				var word: String = ws[(i * 3 + layer * 5 + absi(seed)) % ws.size()]
				i += 1
				var w: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
				var box := Rect2(c - Vector2(w, px) * 0.5, Vector2(w, px))
				if clear.intersects(box) or not _fits(body, rad, box):
					continue
				_scrawl(ci, f, c, word, px, rot, ink, look, key)
	# the big die-cut stickers over the words
	for s in BIG_STICKERS:
		var ks: int = seed * 97 + s * 29
		var sz: float = base * BIG_K * (0.8 + 0.4 * (NotebookInk.jitter(ks, 1) * 0.5 + 0.5))
		var c2 := body.position + Vector2((NotebookInk.jitter(ks, 2) * 0.5 + 0.5) * body.size.x, (NotebookInk.jitter(ks, 3) * 0.5 + 0.5) * body.size.y)
		var sr := Rect2(c2 - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
		if clear.intersects(sr) or not _fits(body, rad, sr):
			continue
		_sticker(ci, c2, sz, deg_to_rad(NotebookInk.jitter(ks, 4) * TURN_DEG), inks[(s + 1) % inks.size()], icons[(s + absi(seed)) % icons.size()])
	# the worn edge: short light scuffs along the outer edges
	for k in SCUFFS:
		var kk: int = seed * 53 + k * 7
		var t: float = NotebookInk.jitter(kk, 1) * 0.5 + 0.5
		var p: Vector2 = Vector2(body.end.x - 1.0, body.position.y + rad + t * (body.size.y - rad * 2.0)) if k % 2 == 0 \
			else Vector2(body.position.x + rad + t * (body.size.x - rad * 2.0), body.end.y - 1.0)
		var d: Vector2 = Vector2(0.0, SCUFF_LEN) if k % 2 == 0 else Vector2(SCUFF_LEN, 0.0)
		ci.draw_line(p, p - d, Color(Palette.PAPER, 0.35), 1.2, true)


static func _fits(body: Rect2, rad: float, box: Rect2) -> bool:
	var r: Rect2 = body.grow(-2.0)
	for p in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		if not inside(r, rad, p):
			return false
	return true


## One neon word with a dark outline, turned `rot`, and a drip or two off its letters.
static func _scrawl(ci: CanvasItem, font: Font, c: Vector2, word: String, px: float, rot: float, ink: Color, look: NotebookLook, key: int) -> void:
	var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	ci.draw_set_transform(c, rot, Vector2.ONE)
	var base := Vector2(-w * 0.5, px * 0.36)
	ci.draw_string_outline(font, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px), maxi(2, roundi(px * OUTLINE)), Palette.INK)
	ci.draw_string(font, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px), ink)
	for d in 2:
		if (NotebookInk.jitter(key, 5 + d) * 0.5 + 0.5) < look.cover_drip_share:
			var dx: float = base.x + w * (0.1 + 0.8 * (NotebookInk.jitter(key, 8 + d) * 0.5 + 0.5))
			var len: float = px * DRIP_LEN * (0.4 + 0.6 * (NotebookInk.jitter(key, 11 + d) * 0.5 + 0.5))
			var y0: float = base.y + px * 0.05
			ci.draw_line(Vector2(dx, y0), Vector2(dx, y0 + len), ink, maxf(1.0, px * DRIP_W), true)
			ci.draw_circle(Vector2(dx, y0 + len), maxf(1.2, px * DRIP_W * 0.85), ink)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## One die-cut sticker: a white rounded edge, a neon fill, a dark pictogram.
static func _sticker(ci: CanvasItem, c: Vector2, s: float, rot: float, ink: Color, kind: StringName) -> void:
	ci.draw_set_transform(c, rot, Vector2.ONE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.STICKER_DIE_CUT
	sb.set_corner_radius_all(maxi(2, roundi(s * 0.22)))
	sb.shadow_color = Color(Palette.SHADOW, 0.5)
	sb.shadow_size = maxi(1, roundi(s * 0.06))
	ci.draw_style_box(sb, Rect2(Vector2(-s, -s) * 0.5, Vector2(s, s)))
	var e: float = s * EDGE
	var fill := StyleBoxFlat.new()
	fill.bg_color = ink
	fill.set_corner_radius_all(maxi(2, roundi(s * 0.16)))
	ci.draw_style_box(fill, Rect2(Vector2(-s, -s) * 0.5 + Vector2(e, e), Vector2(s, s) - Vector2(e, e) * 2.0))
	StatIcon.draw(ci, Vector2.ZERO, s * 0.28, kind, Palette.INK)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
