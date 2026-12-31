class_name CampaignFile
extends Control
## The cell's file on the building a campaign is against, opened for the first time: the manila folder of the campaign slots, large, with a photo of the
## Genome Core taped in and a ring of red grease pencil round one of its windows, whose end runs off the paper to that part of the tower behind. It only
## draws.

var _photo := load("res://assets/ui/menus/file/core_photo.png") as Texture2D  # no preload: this file hangs on an autoload, and a fresh checkout reads scripts before pictures
const EMBLEM: Texture2D = preload("res://assets/campaign_end/emblem_solace.png")
const WHOSE := "SOLACE"
## The folder and the tab on it (px at 1280 x 720, from the folder's corner), and how the tab is cut.
const FOLDER := Vector2(700.0, 640.0)
const TAB := Rect2(96.0, -44.0, 310.0, 46.0)
const TAB_CUT := 20.0
const WORD_AT := Vector2(26.0, 33.0)
const WORD_PX := 30
const FOLD := 14.0
const EDGE := Color(Palette.END_MANILA_EDGE, 0.7)
## The sheet under the photo, the photo's paper, its rim and its foot; how they lie (degrees).
const SHEET := Rect2(120.0, 34.0, 500.0, 470.0)
const SHEET_TILT := 2.2
const CARD := Rect2(96.0, 48.0, 424.0, 440.0)
const CARD_TILT := -2.6
const RIM := 16.0
const LINES := 28.0
const LINE_INK := Color(Palette.COST_PEN_COBALT, 0.16)
const TAPE := Vector2(104.0, 30.0)
const TAPE_IN := 0.22
const TAPE_TILT := 5.0
## Their sign, stamped on the folder.
const EMBLEM_AT := Rect2(628.0, 40.0, 62.0, 62.0)
const EMBLEM_INK := Color(Palette.MANILA_FIELD_INK, 0.5)
## The ring round the window, and the stroke from it to `aim`: [share of the way, px beside the straight line]; a short tick ends it there.
const RING_AT := Vector2(274.0, 192.0)
const RING := Vector2(48.0, 40.0)
const STROKE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.17, -20.0), Vector2(0.34, -9.0), Vector2(0.52, -26.0), Vector2(0.7, -12.0), Vector2(0.86, -17.0), Vector2(1.0, 0.0)]
const TICK := Vector2(5.0, 15.0)
## Between two of these the hand goes in a bow (share of the way) with so many points.
const BOW := 0.3
const STEPS := 9
const RING_SEED := 12
const STROKE_SEED := 5

## The cell's stamp once the campaign runs: its middle, how wide, how it lies, and from how much larger it comes down.
const STAMP: Texture2D = preload("res://assets/ui/menus/stamps/cell_stamp_active.png")
const STAMP_AT := Vector2(566.0, 300.0)
const STAMP_WIDE := 250.0
const STAMP_TILT := -9.0
const STAMP_FROM := 1.9

## What a file has that lies about: a crease over a corner, the ring of a cup, and where the edges are worn [0 the top,
## 1 the right side; from, to (share of it)].
const CREASE: Array[Vector2] = [Vector2(604.0, 0.0), Vector2(654.0, 66.0), Vector2(700.0, 116.0)]
const CREASE_LIGHT := Color(Palette.PAPER, 0.5)
const CUP_AT := Vector2(632.0, 318.0)
const CUP := 58.0
const CUP_INK := Color(Palette.KRAFT_FIBRE, 0.34)
const CUP_ARCS: Array[Vector3] = [Vector3(-0.3, 5.5, 5.0), Vector3(0.6, 2.4, 9.0), Vector3(4.2, 5.4, 8.0)]
const WORN: Array[Vector3] = [Vector3(0, 0.62, 0.71), Vector3(0, 0.9, 1.0), Vector3(1, 0.0, 0.07), Vector3(1, 0.24, 0.33), Vector3(1, 0.6, 0.72)]
const WORN_DEEP := 5.0
const WORN_INK := Color(Palette.PAPER, 0.62)
const WORN_STEP := 7.0

## Where the stroke ends (the file's px): the part of the tower that is ringed in the photo. The page knows it.
var aim := Vector2(972.0, 164.0):
	set(v):
		aim = v
		_write()
## 0 nothing of the pencil, 1 all of it.
var drawn := 1.0:
	set(v):
		drawn = v
		_write()
## 0 the folder is empty, 1 the photo and its sheet lie on it: they come down from a little larger.
const LAID_FROM := 1.12
var laid := 1.0:
	set(v):
		laid = v
		_inside.modulate.a = v
		_inside.scale = Vector2.ONE * lerpf(LAID_FROM, 1.0, v * v)
## 0 not stamped, 1 the stamp is on the paper.
var stamped := 0.0:
	set(v):
		stamped = v
		_stamp.visible = v > 0.0
		_stamp.modulate.a = v
		_stamp.scale = Vector2.ONE * lerpf(STAMP_FROM, 1.0, v * v)
var _pencil: PencilSet
var _stamp := TextureRect.new()
var _inside := Control.new()


func _init() -> void:
	name = "File"
	size = FOLDER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inside.name = "Inside"
	_inside.size = FOLDER  # without a size nothing drawn on it is shown
	_inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inside.pivot_offset = CARD.get_center()
	_inside.draw.connect(_draw_inside)
	add_child(_inside)
	_stamp.name = "Stamp"
	_stamp.texture = STAMP
	_stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp.size = Vector2(STAMP_WIDE, STAMP_WIDE * STAMP.get_height() / STAMP.get_width())
	_stamp.pivot_offset = _stamp.size * 0.5
	_stamp.position = STAMP_AT - _stamp.size * 0.5
	_stamp.rotation_degrees = STAMP_TILT
	_stamp.hide()


func _ready() -> void:
	_pencil = PencilSet.under(self)
	add_child(_stamp)
	_write()


## The ring first, then the stroke out of it.
func _write() -> void:
	if _pencil == null:
		return
	_pencil.begin()
	if drawn > 0.0:
		_pencil.circle("ring", RING_AT, RING, GreasePencilMark.Ink.THREAT, RING_SEED, minf(1.0, drawn * 2.0))
	if drawn > 0.5:
		var line := PackedVector2Array()
		var from := RING_AT + Vector2(RING.x, 0.0)
		var beside := (aim - from).orthogonal().normalized() * -1.0
		var at: Array[Vector2] = []
		for p in STROKE:
			at.append(from.lerp(aim, p.x) + beside * p.y)
		for i in at.size() - 1:
			var into := (at[i + 1] - at[maxi(0, i - 1)]) * BOW
			var out := (at[mini(at.size() - 1, i + 2)] - at[i]) * BOW
			for k in STEPS:
				line.append(at[i].bezier_interpolate(at[i] + into, at[i + 1] - out, at[i + 1], float(k) / (STEPS - 1)))
		_pencil.stroke("stroke", [line, PackedVector2Array([aim - TICK, aim + TICK])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, drawn * 2.0 - 1.0, 0.0, false, STROKE_SEED)
	_pencil.end()


func _draw() -> void:
	var tall := get_viewport_rect().size.y
	var all := Rect2(Vector2.ZERO, FOLDER)
	PaperLie.draw_contact_shadow(self, all, tall)
	var stock := SlotFile.manila()
	var tab := PackedVector2Array([Vector2(TAB.position.x, 2.0), Vector2(TAB.position.x + TAB_CUT * 0.5, TAB.position.y), Vector2(TAB.end.x - TAB_CUT, TAB.position.y), Vector2(TAB.end.x, 2.0)])
	var uv := PackedVector2Array()
	for p in tab:
		uv.append((p - TAB.position) / stock.get_size())
	draw_colored_polygon(tab, Palette.NO_TINT, uv, stock)
	draw_polyline(tab, EDGE, 1.5, true)
	draw_texture_rect_region(stock, all, Rect2(Vector2.ZERO, FOLDER.min(stock.get_size())))
	draw_rect(all, EDGE, false, 1.5)
	draw_line(Vector2(0.0, FOLD), Vector2(FOLDER.x, FOLD), EDGE, 1.0)
	draw_string(Palette.mono(), TAB.position + WORD_AT, WHOSE, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_PX, PaperInk.text(Palette.MANILA_INK))
	draw_texture_rect(EMBLEM, EMBLEM_AT, false, EMBLEM_INK)
	_draw_use()


## It has lain about for years.
func _draw_use() -> void:
	for a in CUP_ARCS:
		draw_arc(CUP_AT, CUP, a.x, a.y, 40, CUP_INK, a.z, true)
	draw_polyline(PackedVector2Array(CREASE), EDGE, 1.5, true)
	draw_polyline(Transform2D(0.0, Vector2(-1.5, 1.5)) * PackedVector2Array(CREASE), CREASE_LIGHT, 1.5, true)
	for w in WORN:
		var a := Vector2(FOLDER.x * w.y, 0.0) if w.x == 0.0 else Vector2(FOLDER.x, FOLDER.y * w.y)
		var b := Vector2(FOLDER.x * w.z, 0.0) if w.x == 0.0 else Vector2(FOLDER.x, FOLDER.y * w.z)
		var inward := Vector2.DOWN if w.x == 0.0 else Vector2.LEFT
		var many := maxi(3, int(a.distance_to(b) / WORN_STEP))
		var edge := PackedVector2Array([a])
		for i in range(1, many):
			var deep := sin(PI * i / many) * (0.65 + 0.35 * sin(i * 2.7 + w.y * 20.0))
			edge.append(a.lerp(b, float(i) / many) + inward * WORN_DEEP * deep)
		edge.append(b)
		draw_colored_polygon(edge, WORN_INK)


## The sheet, and the photo taped over it.
func _draw_inside() -> void:
	var tall := get_viewport_rect().size.y
	_lay(SHEET, SHEET_TILT)
	_inside.draw_rect(Rect2(Vector2.ZERO, SHEET.size), Palette.PAPER)
	var y := LINES
	while y < SHEET.size.y:
		_inside.draw_line(Vector2(0.0, y), Vector2(SHEET.size.x, y), LINE_INK, 1.0)
		y += LINES
	_lay(CARD, CARD_TILT)
	PaperLie.draw_contact_shadow(_inside, Rect2(Vector2.ZERO, CARD.size), tall)
	_inside.draw_rect(Rect2(Vector2.ZERO, CARD.size), Palette.STICKER_DIE_CUT)
	var wide := CARD.size.x - 2.0 * RIM
	_inside.draw_texture_rect(_photo, Rect2(RIM, RIM, wide, wide * _photo.get_height() / _photo.get_width()), false)
	for at: float in [TAPE_IN, 1.0 - TAPE_IN]:
		_inside.draw_set_transform_matrix(Transform2D(deg_to_rad(CARD_TILT), CARD.position) * Transform2D(deg_to_rad(TAPE_TILT * signf(0.5 - at)), Vector2(CARD.size.x * at, 0.0)))
		_inside.draw_rect(Rect2(-TAPE * 0.5, TAPE), NotebookLook.shared().photo_tape)
	_inside.draw_set_transform(Vector2.ZERO)


func _lay(r: Rect2, tilt: float) -> void:
	_inside.draw_set_transform(r.position, deg_to_rad(tilt))
