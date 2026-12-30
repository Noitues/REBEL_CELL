class_name NotebookKit
extends RefCounted
## Draws the pieces of the notebook from NotebookLook: cover, ruled pages, titles, post-its, tape, torn sprayed paper, chips. Stand-ins until
## the art kit is here; the pages only call these.

static var look: NotebookLook = load("res://content/config/notebook_look.tres")

const WORDS_PX := 15
const NAME_PX := 18
const TITLE_PX := 32
const TAPE := Vector2(58, 18)
## The swipe of highlighter round a title: how far it reaches past the letters.
const SWIPE := Vector2(11, 7)
## Torn paper: from one bend of its edge to the next, how far it goes in and out, and the white that shows (px at 100 px of size).
const TEAR_STEP := 7.0
const TEAR := 1.7
const TORN_EDGE := 3.2
const DOTS := 16
const HALO_RINGS := 6
const HALO_DOTS := 34
## The scrap a sticker of /root or a talent is, against its half height.
const SCRAP := [Vector2(-0.98, -0.92), Vector2(-0.4, -1.0), Vector2(0.2, -0.97), Vector2(0.98, -0.88), Vector2(0.52, 0.98), Vector2(-0.5, 0.95)]


## The half of the open book under a page's things; `inside`: the inside of the cover instead of ruled paper.
static func ground(on: CanvasItem, left: bool, inside: bool = false) -> void:
	var b := look.book
	var half := Rect2(b.position if left else Vector2(look.spine(), b.position.y), Vector2(b.size.x * 0.5, b.size.y))
	on.draw_rect(Rect2(half.position + Vector2(-6 if left else 0, 8), half.size + Vector2(6, 8)), Palette.SHADOW)
	marble(on, half)
	if not inside:
		_paper(on, look.sheet(left), left)
	on.draw_rect(Rect2(look.spine() - (look.gutter * 0.5 if left else 0.0), b.position.y, look.gutter * 0.5, b.size.y), Palette.VINYL_INK)


static func _paper(on: CanvasItem, r: Rect2, left: bool) -> void:
	if look.page != null:
		on.draw_texture_rect(look.page, Rect2(r.position + Vector2(0.0 if left else r.size.x, 0.0), Vector2(r.size.x if left else -r.size.x, r.size.y)), false)
		return
	on.draw_rect(r, look.paper)
	var y := r.position.y + look.rule_first
	while y < r.end.y - 4.0:
		on.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), look.line, 1.0)
		y += look.rule_step
	var x := r.end.x - look.margin_line if left else r.position.x + look.margin_line
	on.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), look.margin, 1.0)
	var in_x := r.end.x if left else r.position.x
	var out_x := in_x - look.gutter_shade if left else in_x + look.gutter_shade
	var dark := Palette.SHADOW
	var clear := dark
	clear.a = 0.0
	on.draw_polygon(PackedVector2Array([Vector2(in_x, r.position.y), Vector2(out_x, r.position.y), Vector2(out_x, r.end.y), Vector2(in_x, r.end.y)]), PackedColorArray([dark, clear, clear, dark]))


## The marbled board in `r`.
static func marble(on: CanvasItem, r: Rect2) -> void:
	on.draw_rect(r, Palette.VINYL_INK)
	if look.marble != null:
		polygon(on, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), look.marble, look.marble_scale)


## `ring` filled with a tiled picture at `s` times its size, times `tint`.
static func polygon(on: CanvasItem, ring: PackedVector2Array, picture: Texture2D, s: float, tint: Color = Palette.NO_TINT) -> void:
	var uv := PackedVector2Array()
	for p in ring:
		uv.append(p / (picture.get_size() * s))
	on.draw_colored_polygon(ring, tint, uv, picture)


## The front of the shut book in `r`, with the cell's name on its label.
static func cover(on: CanvasItem, r: Rect2) -> void:
	on.draw_rect(Rect2(r.position + Vector2(8, 12), r.size), Palette.SHADOW)
	marble(on, r)
	on.draw_rect(Rect2(r.position, Vector2(18, r.size.y)), Palette.VINYL_INK)
	var label := Rect2(r.position + Vector2(r.size.x * 0.25, r.size.y * 0.2), Vector2(r.size.x * 0.52, 104))
	on.draw_rect(label.grow(4), Palette.VINYL_INK)
	on.draw_rect(label, look.paper)
	pen(on, "REBEL_CELL", label.get_center() + Vector2(0, 13), 36, look.pen, 0.5)


# --- words ---------------------------------------------------------------------------------------

## A title by hand on a swipe of highlighter. Returns its width.
static func title(on: CanvasItem, words: String, at: Vector2, px: int = TITLE_PX) -> float:
	var w := Palette.hand().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var up := px * 0.86
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-SWIPE.x, -up + 2), at + Vector2(w + SWIPE.x, -up - 3), at + Vector2(w + SWIPE.x - 3, SWIPE.y), at + Vector2(-SWIPE.x + 2, SWIPE.y - 2)]), look.highlighter)
	pen(on, words, at, px)
	return w


## Words by hand; `share` 0.5 stands them on the middle, 1 on the right. Returns their width.
static func pen(on: CanvasItem, words: String, at: Vector2, px: int, ink: Color = look.pen, share: float = 0.0) -> float:
	var f := Palette.hand()
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	on.draw_string(f, at - Vector2(w * share, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	return w


## The same, smaller until they fit `room`.
static func pen_fit(on: CanvasItem, words: String, at: Vector2, room: float, px: int, ink: Color = look.pen, share: float = 0.0) -> float:
	var p := px
	while p > WORDS_PX - 2 and Palette.hand().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x > room:
		p -= 1
	return pen(on, words, at, p, ink, share)


## A few lines to read, in type.
static func read(on: CanvasItem, words: String, at: Vector2, wide: float, most: int = -1, px: int = WORDS_PX) -> void:
	on.draw_multiline_string(Palette.body_medium(), at, cut(words, wide, most, px), HORIZONTAL_ALIGNMENT_LEFT, wide, px, most, look.ink)


## `words` as far as `most` lines hold them; the rest is on asking.
static func cut(words: String, wide: float, most: int, px: int) -> String:
	var f := Palette.body_medium()
	var high := f.get_height(px) * (most + 0.5)
	var parts := words.split(" ")
	var out := words
	while most > 0 and parts.size() > 1 and f.get_multiline_string_size(out, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y > high:
		parts.resize(parts.size() - 1)
		out = " ".join(parts).trim_suffix(",") + " ..."
	return out


# --- paper ---------------------------------------------------------------------------------------

## A post-it in `r`, turned by `tilt` degrees, number `n` of its row, with tape; `head` by hand and `words` in type from `pad` on.
static func note(on: CanvasItem, r: Rect2, n: int, tilt: float, head: String, words: String, pad: Vector2 = Vector2(12, 26)) -> void:
	on.draw_set_transform(r.get_center(), deg_to_rad(tilt))
	var b := Rect2(-r.size * 0.5, r.size)
	on.draw_rect(Rect2(b.position + Vector2(3, 5), b.size), Palette.SHADOW)
	var tint := look.post_its[n % look.post_its.size()]
	if look.post_it != null:
		on.draw_texture_rect(look.post_it, b, false, tint)
	else:
		on.draw_rect(b, tint)
	pen_fit(on, head, b.position + pad, b.size.x - pad.x - 8.0, NAME_PX)
	if words != "":
		read(on, words, b.position + pad + Vector2(0, WORDS_PX + 5), b.size.x - pad.x - 8.0, _lines(r, pad))
	on.draw_set_transform(Vector2.ZERO)


static func _lines(r: Rect2, pad: Vector2) -> int:
	return maxi(1, floori((r.size.y - pad.y - 6.0) / (WORDS_PX * 1.3)))


## What of `words` a note in `r` shows.
static func shown(words: String, r: Rect2, pad: Vector2) -> String:
	return cut(words, r.size.x - pad.x - 8.0, _lines(r, pad), WORDS_PX)


## A strip of cream tape with its middle at `at`.
static func tape(on: CanvasItem, at: Vector2, tilt: float) -> void:
	on.draw_set_transform(at, deg_to_rad(tilt))
	var b := Rect2(-TAPE * 0.5, TAPE)
	if look.tape_strip != null:
		on.draw_texture_rect(look.tape_strip, b, false)
	else:
		on.draw_rect(b, look.tape)
	on.draw_set_transform(Vector2.ZERO)


## A number between 0 and 1 that is always the same for `i` and `of`.
static func same(i: int, of: int) -> float:
	return fposmod(sin(i * 12.9898 + of * 78.233) * 43758.5453, 1.0)


## `ring` torn out of paper and sprayed in `tone`; `k` is its size against 100 px. Not `alive`: washed out.
static func torn(on: CanvasItem, ring: PackedVector2Array, tone: Color, k: float, n: int, alive: bool = true) -> void:
	var edge := PackedVector2Array()
	var c := Vector2.ZERO
	for p in ring:
		c += p / ring.size()
	var step := maxf(2.0, TEAR_STEP * k)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var parts := maxi(1, floori(a.distance_to(b) / step))
		for j in parts:
			var p := a.lerp(b, float(j) / parts)
			edge.append(p + (p - c).normalized() * (same(edge.size(), n) - 0.5) * 2.0 * TEAR * k)
	var white := PackedVector2Array()
	for p in edge:
		white.append(p + (p - c).normalized() * TORN_EDGE * k)
	on.draw_colored_polygon(white, look.paper)
	paint(on, edge, tone, k, n, alive)


## `ring` sprayed: grain, and drops of it that are lighter and darker.
static func paint(on: CanvasItem, ring: PackedVector2Array, tone: Color, k: float, n: int, alive: bool = true) -> void:
	var ink := tone if alive else Palette.DISABLED
	if look.spray != null:
		polygon(on, ring, look.spray, 1.0, ink)
	else:
		on.draw_colored_polygon(ring, ink)
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	for i in DOTS:
		var at := box.position + box.size * Vector2(same(i, n), same(i + 50, n))
		if Geometry2D.is_point_in_polygon(at, ring):
			on.draw_circle(at, (0.8 + 2.6 * same(i + 90, n)) * k, ink.lightened(0.45) if i % 3 > 0 else ink.darkened(0.3), true, -1.0, true)


## A sticker of /root or a talent before it is on its wheel: a wedge of torn, sprayed paper, `r` px from its middle to its edge.
static func scrap(on: CanvasItem, thing: Dictionary, at: Vector2, r: float, alive: bool = true, taped: bool = false) -> void:
	var ring := PackedVector2Array()
	var shade := PackedVector2Array()
	for p: Vector2 in SCRAP:
		ring.append(at + p * r)
		shade.append(at + p * r + Vector2(0.06, 0.1) * r)
	halo(on, StringName(String(thing.get("rarity", ""))), at, Vector2(r, r))
	on.draw_colored_polygon(shade, Palette.SHADOW)
	torn(on, ring, tone(thing["sign"]), r / 50.0, String(thing["sign"].get("id", "")).length(), alive)
	stencil(on, thing, at, r * 0.52)
	if taped:
		tape(on, at + Vector2(-0.8, -0.85) * r, -32.0)
		tape(on, at + Vector2(0.8, -0.82) * r, 28.0)


## The halo of sprayed colour behind a sticker of `rarity` whose half size is `half`; none for a common one.
static func halo(on: CanvasItem, rarity: StringName, at: Vector2, half: Vector2) -> void:
	if not look.halos.has(rarity):
		return
	var ink: Color = look.halos[rarity]
	for i in HALO_RINGS:
		var soft := ink
		soft.a = 0.24
		var box := StyleBoxFlat.new()
		var r := half * lerpf(1.02, look.halo_reach, float(i) / (HALO_RINGS - 1))
		box.bg_color = soft
		box.set_corner_radius_all(roundi(minf(r.x, r.y) * 0.55))
		on.draw_style_box(box, Rect2(at - r, r * 2.0))
	for i in HALO_DOTS:
		var way := Vector2.UP.rotated(TAU * (i + same(i, 21)) / HALO_DOTS)
		on.draw_circle(at + way * half * look.halo_reach * lerpf(1.0, 1.22, same(i, 22)), half.x * lerpf(0.015, 0.045, same(i, 23)), ink, true, -1.0, true)


## A corner that comes off under the pointer: at `at`, `r` px long, toward `out` (a unit vector).
static func peel(on: CanvasItem, at: Vector2, r: float, out: Vector2) -> void:
	var side := out.orthogonal() * r * 0.62
	var tip := at - out * r * 0.55
	on.draw_colored_polygon(PackedVector2Array([at + out * 3.0, at + side, at - side]), Palette.SHADOW)
	on.draw_colored_polygon(PackedVector2Array([tip, at + side, at - side]), Palette.STICKER_DIE_CUT)
	on.draw_line(at + side, at - side, Palette.SHADOW, 1.5, true)


## The spray colour of what `sign_` stands for.
static func tone(sign_: Dictionary) -> Color:
	var id := StringName(String(sign_.get("id", "")))
	match String(sign_.get("of", "")):
		"talent":
			return look.talent_tone(id)
		"root":
			return look.root_tones.get(id, RootSign.tone(id))
	return PanelKit.tone(sign_)


## The black stencil of a sticker, `r` px from its middle to its edge.
static func stencil(on: CanvasItem, thing: Dictionary, at: Vector2, r: float) -> void:
	var sign_: Dictionary = thing["sign"]
	var id := StringName(String(sign_.get("id", "")))
	var of := String(sign_.get("of", ""))
	var picture: Texture2D = look.talent_pictures.get(id) if of == "talent" else look.root_pictures.get(id) if of == "root" else null
	if picture != null:
		on.draw_texture_rect(picture, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false)
	elif of == "root":
		RootSign.draw(on, id, at, r, look.stencil)
	elif of == "talent":
		var px := roundi(r * 1.25)
		PanelKit.say(on, letters(tr_name(thing)), at + Vector2(0, px * 0.38), px, look.stencil, 0.5)
	else:
		PanelKit.sign(on, sign_, at, r * 1.2)


static func tr_name(thing: Dictionary) -> String:
	return TranslationServer.translate(String(thing["name"]))


## The first letters of up to two words: what stands on a sticker whose picture is not here yet.
static func letters(words: String) -> String:
	var parts := words.split(" ", false)
	return parts[0].left(3) if parts[0].length() < 4 else parts[0].left(2) if parts.size() == 1 else parts[0].left(1) + parts[1].left(1)


## An implant: a green chip with its pins and a white picture.
static func chip(on: CanvasItem, thing: Dictionary, at: Vector2, r: float) -> void:
	var id := StringName(String(thing["sign"].get("id", "")))
	var picture: Texture2D = look.implant_pictures.get(id)
	if picture != null:
		on.draw_texture_rect(picture, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false)
		return
	for i in 4:
		var x := (i - 1.5) * r * 0.42
		for q: Rect2 in [Rect2(x - r * 0.09, -r, r * 0.18, r * 2.0), Rect2(-r, x - r * 0.09, r * 2.0, r * 0.18)]:
			on.draw_rect(Rect2(q.position + at, q.size), look.stencil)
	var box := StyleBoxFlat.new()
	box.bg_color = look.chip
	box.border_color = look.stencil
	box.set_border_width_all(maxi(2, roundi(r * 0.09)))
	box.set_corner_radius_all(roundi(r * 0.24))
	on.draw_style_box(box, Rect2(at - Vector2(r, r) * 0.84, Vector2(r, r) * 1.68))
	if String(thing["sign"].get("of", "")) == "daemon":
		DaemonSigil.draw_sigil(on, at, r * 0.6, id)
	else:
		var px := roundi(r * 0.95)
		PanelKit.say(on, letters(tr_name(thing)), at + Vector2(0, px * 0.37), px, Palette.STICKER_DIE_CUT, 0.5)
