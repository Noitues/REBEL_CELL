class_name NotebookCoverArt
extends RefCounted
## PNA1 NB1 / NB2: the sticker-bombed cover of a closed notebook (designer references nb_ref_1 / nb_ref_2): neon graffiti
## words with drips and small die-cut stickers (white edge, a StatIcon in a neon fill) laid on the black cover in a seeded,
## jittered grid that keeps clear of the label. Same seed and size = same cover (no RNG: a hash of the seed). View only;
## every knob is NotebookLook "Sticker cover".

const STYLE_ROSTER := 0
const STYLE_ARCHIVE := 1
## The die-cut sticker's pictograms by style (StatIcon kinds).
const ICONS_ROSTER: Array[StringName] = [StatIcon.OPERATIVE, StatIcon.CREW, StatIcon.RAIDS, StatIcon.HEAT, StatIcon.ICE, StatIcon.HP]
const ICONS_ARCHIVE: Array[StringName] = [StatIcon.CARDS, StatIcon.FIRMWARE, StatIcon.TERMINAL, StatIcon.CODEX, StatIcon.ARMORY, StatIcon.DAEMON]
## The sticker's edge (share of its size), the scrawl outline (px share of the word's px) and the drip's width / length shares.
const EDGE := 0.12
const OUTLINE := 0.22
const DRIP_W := 0.12
const DRIP_LEN := 1.1
const TURN_DEG := 11.0
const KEEP_CLEAR := 5.0
## The bombing's layers and the second layer's size against the first.
const LAYERS := 2
const LAYER_K := 0.75


## The graffiti words of a style (the game's own words; translated).
static func words(style: int) -> PackedStringArray:
	if style == STYLE_ARCHIVE:
		return PackedStringArray([TranslationServer.translate("DECK"), TranslationServer.translate("CHIP"),
			TranslationServer.translate("ICE"), TranslationServer.translate("DATA"), TranslationServer.translate("SPIKE"),
			TranslationServer.translate("NET"), TranslationServer.translate("LOG")])
	return PackedStringArray([TranslationServer.translate("CREW"), TranslationServer.translate("RAID"),
		TranslationServer.translate("HEAT"), TranslationServer.translate("CELL"), TranslationServer.translate("TRACE"),
		TranslationServer.translate("NEON"), TranslationServer.translate("RUN")])


## Draws the bombing into `body` (the cover without its spine) on `ci`, keeping clear of `label`: two layers, the second a
## smaller one on a grid shifted by half a cell, so the cover is covered, not dotted.
static func draw(ci: CanvasItem, body: Rect2, seed: int, style: int, look: NotebookLook, label: Rect2) -> void:
	var ws: PackedStringArray = words(style)
	var icons: Array[StringName] = ICONS_ARCHIVE if style == STYLE_ARCHIVE else ICONS_ROSTER
	var inks: Array[Color] = look.cover_inks
	if inks.is_empty():
		return
	var clear: Rect2 = label.grow(KEEP_CLEAR)
	var font: Font = Palette.marker()
	var i: int = 0
	for layer in LAYERS:
		var px: float = maxf(8.0, body.size.y * look.cover_scrawl_share) * (1.0 if layer == 0 else LAYER_K)
		var cell := Vector2(px * 3.4 / maxf(0.2, look.cover_cell_cols), px * 2.0 / maxf(0.2, look.cover_cell_rows))
		var cols: int = maxi(1, floori(body.size.x / cell.x))
		var rows: int = maxi(1, floori(body.size.y / cell.y))
		var cw: float = body.size.x / cols
		var ch: float = body.size.y / rows
		var shift := Vector2(cw, ch) * 0.5 * layer
		for gy in rows:
			for gx in cols:
				var key: int = seed * 131 + i * 17
				var cellr := Rect2(body.position + shift + Vector2(gx * cw, gy * ch), Vector2(cw, ch))
				var ink: Color = inks[(absi(seed) + i * 3 + gy) % inks.size()]
				var sticker: bool = (NotebookInk.jitter(key, 1) * 0.5 + 0.5) < look.cover_sticker_share
				var c: Vector2 = cellr.get_center() + Vector2(NotebookInk.jitter(key, 2) * cw * 0.18, NotebookInk.jitter(key, 3) * ch * 0.18)
				var rot: float = deg_to_rad(NotebookInk.jitter(key, 4) * TURN_DEG)
				i += 1
				if sticker:
					var s: float = px * look.cover_sticker_k
					var sr := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
					if clear.intersects(sr) or not body.encloses(sr):
						continue
					_sticker(ci, c, s, rot, ink, icons[absi(key) % icons.size()])
				else:
					var word: String = ws[absi(key) % ws.size()]
					var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
					var box := Rect2(c - Vector2(w, px) * 0.5, Vector2(w, px))
					if clear.intersects(box):
						continue
					var shift_x: float = clampf(body.position.x + 3.0 - box.position.x, 0.0, 1e6) - clampf(box.end.x - (body.end.x - 3.0), 0.0, 1e6)
					_scrawl(ci, font, c + Vector2(shift_x, 0.0), word, px, rot, ink, look, key)


## One neon word with a dark outline, turned `rot`, and sometimes a drip off its first letters.
static func _scrawl(ci: CanvasItem, font: Font, c: Vector2, word: String, px: float, rot: float, ink: Color, look: NotebookLook, key: int) -> void:
	var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	ci.draw_set_transform(c, rot, Vector2.ONE)
	var base := Vector2(-w * 0.5, px * 0.36)
	ci.draw_string_outline(font, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px), maxi(2, roundi(px * OUTLINE)), Palette.INK)
	ci.draw_string(font, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px), ink)
	if (NotebookInk.jitter(key, 5) * 0.5 + 0.5) < look.cover_drip_share:
		var dx: float = base.x + w * (0.15 + 0.6 * (NotebookInk.jitter(key, 6) * 0.5 + 0.5))
		var len: float = px * DRIP_LEN * (0.5 + 0.5 * (NotebookInk.jitter(key, 7) * 0.5 + 0.5))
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
	ci.draw_style_box(sb, Rect2(Vector2(-s, -s) * 0.5, Vector2(s, s)))
	var e: float = s * EDGE
	var fill := StyleBoxFlat.new()
	fill.bg_color = ink
	fill.set_corner_radius_all(maxi(2, roundi(s * 0.16)))
	ci.draw_style_box(fill, Rect2(Vector2(-s, -s) * 0.5 + Vector2(e, e), Vector2(s, s) - Vector2(e, e) * 2.0))
	StatIcon.draw(ci, Vector2.ZERO, s * 0.28, kind, Palette.INK)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
