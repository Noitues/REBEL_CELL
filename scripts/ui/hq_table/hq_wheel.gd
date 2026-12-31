class_name HqWheel
extends Control
## The doctrine wheel of /root as it is painted on its book: torn paper wedges with spray and a black stencil on the marble (DV8). It has
## HqTableLook.wheel_places places; each stands for one wedge of the campaign's /root (`wedge_of`). Health is the strip on the desk; a cracked wedge
## shows here because its doctrine is off.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const WEDGE := "res://assets/ui/hq_table/wedge_%s.png"
const MARBLE_SEED := 7
const LINE := 2.0
const RIM := 5.0
const HUB_WORD := "DOCTRINE"
## The light of the free places while a piece is in hand, a share of the one under the pointer.
const FREE_LIGHT := 0.45
## Its width at most, a share of the hub.
const HUB_WIDE := 0.84
const APART := "These two do not work together here"

signal wedge_pressed(wedge: int)
## The pointer is on `wedge` now, -1 for none.
signal pointed(wedge: int)

## Place -> the wedge it stands for.
var wedge_of: Array[int] = []
## Wedge -> doctrine id.
var doc: Dictionary = {}
var dmg: Array[int] = []
var wedges := 0
## Doctrine id -> its painted wedge, loaded before it is drawn.
var _paint: Dictionary = {}
## Wedge pairs with a combo.
var combos: Array = []
## The cracked wedge REPAIR goes to, -1 for none.
var aim := -1:
	set(w):
		aim = w
		queue_redraw()
## The place under the pointer, -1 for none; only while `pickable`.
var hot := -1
## What the free place under the pointer glows in: the paint of the piece in hand. CLEAR: nothing is held.
var brush := Palette.CLEAR:
	set(c):
		brush = c
		queue_redraw()
## Lying open on the paper: its free places are the paper with a dashed pencil line round them, no black marble.
var on_paper := false
var pickable := false:
	set(on):
		pickable = on
		mouse_filter = MOUSE_FILTER_STOP if on else MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if on else CURSOR_ARROW


func _init() -> void:
	name = "Wheel"
	mouse_filter = MOUSE_FILTER_IGNORE
	NbFontWarm.attach(self)
	mouse_exited.connect(_point.bind(-1))


## The wedges the places stand for: those with a doctrine, then the lowest free ones, in the order of the rules' wheel.
static func seats(of: Dictionary, count: int, wedge_count: int) -> Array[int]:
	var out: Array[int] = []
	for w: int in of:
		out.append(w)
	var next := 0
	while out.size() < mini(count, wedge_count):
		if not of.has(next):
			out.append(next)
		next += 1
	out.sort()
	return out


## The painted wedge of a doctrine, pointing up.
static func paint_of(id: String) -> Texture2D:
	return load(WEDGE % HqStickerKit.motif_key(id)) as Texture2D


## Shows the stickers `p_doc`, the cracked wedges and the combos of a /root of `p_wedges` wedges.
func show_state(p_doc: Dictionary, p_dmg: Array[int], p_combos: Array, p_wedges: int) -> void:
	doc = p_doc.duplicate()
	dmg = p_dmg.duplicate()
	combos = p_combos.duplicate(true)
	wedges = p_wedges
	wedge_of = seats(doc, LOOK.wheel_places, wedges)
	for id: String in doc.values():
		_paint[id] = paint_of(id)
	queue_redraw()


## The radius, and the angle between two places.
func radius() -> float:
	return minf(size.x, size.y) * 0.5 - RIM


func span() -> float:
	return TAU / maxi(1, wedge_of.size())


## The direction of place `p` from the middle, in radians; 0 is up.
func turn_of(p: int) -> float:
	return (p + 0.5) * span()


## Whether the places `p` and the next one touch on the rules' wheel too: only then can they make a combo.
func touching(p: int) -> bool:
	return (wedge_of[p] + 1) % maxi(1, wedges) == wedge_of[(p + 1) % wedge_of.size()]


## The place at `at` (this control's px), -1 outside the paint.
func place_at(at: Vector2) -> int:
	var v := at - size * 0.5
	if wedge_of.is_empty() or v.length() > radius() or v.length() < radius() * LOOK.hub:
		return -1
	return floori(fposmod(v.angle() + PI * 0.5, TAU) / span()) % wedge_of.size()


## The edge of place `p` in this control's px.
func outline(p: int) -> PackedVector2Array:
	return HqStickerKit.sector(size * 0.5, radius() * LOOK.hub, radius(), rad_to_deg(turn_of(p)), rad_to_deg(span()), HqStickerKit.W_ARC_STEPS)


## Whether `at` is on the thick line between two places that do not touch in the rules.
func on_gap(at: Vector2) -> bool:
	var v := at - size * 0.5
	if v.length() > radius() or v.length() < radius() * LOOK.hub:
		return false
	for p in wedge_of.size():
		var along := Vector2.UP.rotated((p + 1) * span())
		if not touching(p) and v.dot(along) > 0.0 and absf(v.cross(along)) <= LOOK.line_near:
			return true
	return false


func _get_tooltip(at: Vector2) -> String:
	return APART if on_gap(at) else tooltip_text


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(place_at((event as InputEventMouseMotion).position))
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var p := place_at(click.position)
		if p >= 0:
			accept_event()
			wedge_pressed.emit(wedge_of[p])


func _point(p: int) -> void:
	if p != hot:
		hot = p
		queue_redraw()
		pointed.emit(wedge_of[p] if p >= 0 else -1)


func _draw() -> void:
	var c := size * 0.5
	var r := radius()
	draw_circle(c, r + RIM, LOOK.wheel_paper, true, -1.0, true)
	draw_circle(c, r + RIM * 0.5, LOOK.wheel_ink if not on_paper else LOOK.wheel_paper, true, -1.0, true)
	var ring := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 64:
		var p := Vector2.from_angle(TAU * i / 64.0)
		ring.append(c + p * r)
		uv.append(Vector2(0.5, 0.5) + p * 0.42)
	draw_colored_polygon(ring, LOOK.wheel_marble, uv, NotebookCover.marble_texture(MARBLE_SEED))
	for p in wedge_of.size():
		if on_paper and not doc.has(wedge_of[p]):
			draw_colored_polygon(outline(p), LOOK.wheel_paper)
		if p != hot and pickable and brush.a > 0.0 and not doc.has(wedge_of[p]):  # a piece in hand: where it can go is lit
			draw_colored_polygon(outline(p), Color(brush, LOOK.glow * FREE_LIGHT))
		if p == hot and pickable:
			draw_colored_polygon(outline(p), Color(LOOK.wheel_paper, 0.22) if brush.a == 0.0 else Color(brush, LOOK.glow))
		draw_line(c, c + Vector2.UP.rotated(p * span()) * r, LOOK.wheel_line, LINE if touching(posmod(p - 1, wedge_of.size())) else LINE * 3.0, true)
	for p in wedge_of.size():
		if on_paper and not doc.has(wedge_of[p]) and not dmg.has(wedge_of[p]):
			var edge := outline(p)
			for i in edge.size():
				if i % 2 == 0 or edge[i].distance_to(edge[(i + 1) % edge.size()]) > r * 0.3:
					draw_dashed_line(edge[i], edge[(i + 1) % edge.size()], NotebookLook.shared().grey_pen, 1.6, 6.0, true, true)
		_wedge(p, c, r)
	if wedge_of.has(aim):
		var ring_of := outline(wedge_of.find(aim))
		ring_of.append(ring_of[0])
		draw_polyline(ring_of, LOOK.wheel_paper, LINE * 2.0, true)
	for cb: Dictionary in combos:
		_seam(cb["wedges"], c, r)
	_hub(c, r * LOOK.hub)


func _wedge(p: int, c: Vector2, r: float) -> void:
	var w := wedge_of[p]
	var id := String(doc.get(w, ""))
	var off := dmg.has(w)
	if id != "":
		var light := LOOK.cracked_light if off else 1.0
		draw_set_transform(c, turn_of(p), Vector2.ONE * r / LOOK.wedge_radius)
		draw_texture(_paint[id] as Texture2D, -LOOK.wedge_middle, Color(light, light, light))
		draw_set_transform(Vector2.ZERO)
		var m := Vector2.ONE * r * LOOK.stencil
		DoctrineStencil.paint(self, HqStickerKit.motif_key(id), Rect2(c + Vector2.UP.rotated(turn_of(p)) * r * LOOK.stencil_out - m * 0.5, m), Color(LOOK.wheel_ink, 0.94))
	if off:
		_crack(p, c, r)


## A crack through the paint from the rim to the hub, the same every time for a wedge.
func _crack(p: int, c: Vector2, r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + wedge_of[p] * 17
	var line := PackedVector2Array()
	for i in 7:
		var bend := rng.randf_range(-0.28, 0.28) * span()
		line.append(c + Vector2.UP.rotated(turn_of(p) + bend) * r * lerpf(1.0, LOOK.hub, i / 6.0))
	draw_polyline(line, LOOK.wheel_ink, 6.0, true)
	draw_polyline(line, LOOK.wheel_paper, 1.6, true)
	for i: int in [2, 4]:
		var side := line[i] + (line[i] - line[i - 1]).orthogonal() * rng.randf_range(0.5, 0.9) * (1.0 if i == 2 else -1.0)
		draw_line(line[i], side, LOOK.wheel_ink, 4.0, true)
		draw_line(line[i], side, LOOK.wheel_paper, 1.2, true)


## A combo: a bright line on the border its two wedges share.
func _seam(of: Array, c: Vector2, r: float) -> void:
	var p := wedge_of.find(int(of[0]))
	if p < 0:
		return
	var v := Vector2.UP.rotated((p + 1) * span())
	draw_line(c + v * r * LOOK.hub, c + v * r, Color(Palette.NET_CYAN, 0.55), 9.0, true)
	draw_line(c + v * r * LOOK.hub, c + v * r, LOOK.wheel_paper, 4.0, true)


func _hub(c: Vector2, r: float) -> void:
	if on_paper:  # the word in ink on the paper, no disc
		draw_circle(c, r, LOOK.wheel_paper, true, -1.0, true)
		draw_arc(c, r, 0.0, TAU, 48, NotebookLook.shared().grey_pen, 1.6, true)
		_hub_word(c, r, LOOK.wheel_ink)
		return
	var ring := PackedVector2Array()  # on the cover the marble goes through, no disc
	var uv := PackedVector2Array()
	for i in 48:
		var p := Vector2.from_angle(TAU * i / 48.0)
		ring.append(c + p * r)
		uv.append(Vector2(0.5, 0.5) + p * 0.42 * LOOK.hub)
	draw_colored_polygon(ring, LOOK.wheel_marble, uv, NotebookCover.marble_texture(MARBLE_SEED))
	draw_arc(c, r, 0.0, TAU, 48, LOOK.wheel_line, LINE, true)
	_hub_word(c, r, Palette.PAPER)


func _hub_word(c: Vector2, r: float, ink: Color) -> void:
	var px := roundi(LOOK.hub_px * r / LOOK.hub_at)
	var wide := NotebookPieces.graffiti_font().get_string_size(HUB_WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > r * 2.0 * HUB_WIDE:
		px = floori(px * r * 2.0 * HUB_WIDE / wide)
		wide = r * 2.0 * HUB_WIDE
	GraffitiPaint.paint(self, c + Vector2(-wide * 0.5, px * 0.36), HUB_WORD, px, -1, 2, GraffitiPaint.Style.SPRAY, ink, ink)
	draw_set_transform_matrix(Transform2D.IDENTITY)
