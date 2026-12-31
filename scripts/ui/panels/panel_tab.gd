class_name PanelTab
extends Control
## One of the stickers at the top edge, cut to its own sign: white cut, black body, colour. Under the pointer a corner peels (StickerFx, by PanelTabs).

## The white cut and the black body round a sign (px).
const RIM := 2.5
const INK := 2.0

var id: StringName
var look: PanelLook
var fx: StickerFx
## Its panel is open.
var lit := false:
	set(on):
		if on != lit:
			lit = on
			_again()
## A choice waits on its panel: the sign for that, small.
var waits := false:
	set(on):
		if on != waits:
			waits = on
			_again()
var _tilt: float


func _init(p_id: StringName, p_look: PanelLook, tilt: float) -> void:
	id = p_id
	name = "Tab_" + p_id
	look = p_look
	_tilt = tilt
	size = look.tab_size
	mouse_filter = MOUSE_FILTER_IGNORE
	fx = StickerFx.wear(self, _put)


func _again() -> void:
	fx.invalidate()
	queue_redraw()


func _draw() -> void:
	_put(self, Vector2.ZERO)


func _put(on: CanvasItem, at: Vector2) -> void:
	_cut(on, _shapes(), at + look.tab_size * Vector2(0.44, 0.42), look.tab_sign * (1.12 if lit else 1.0), _tilt, _hue())
	if waits:
		ChoiceMark.draw(on, at + Vector2(look.tab_size.x - 9.0, 11.0), 0.55)


func _hue() -> Color:
	if lit:
		return Palette.STICKER_SAFE
	return Palette.CELL_PINK if id == &"hq" else Palette.CELL_ACID if id == &"crew" else Palette.STICKER_DIE_CUT


## The sticker of these shapes (units of the sign): the white cut all round, the black body, the colour.
func _cut(on: CanvasItem, shapes: Array[PackedVector2Array], at: Vector2, k: float, tilt: float, hue: Color) -> void:
	var place := Transform2D(deg_to_rad(tilt), at)
	for coat: Array in [[RIM + INK, Palette.SHADOW, Vector2(1.0, 3.0)], [RIM + INK, Palette.STICKER_DIE_CUT, Vector2.ZERO], [INK, Palette.VINYL_EXTRUDE, Vector2.ZERO], [0.0, hue, Vector2.ZERO]]:
		for s in shapes:
			var ring := PackedVector2Array()
			for p in s:
				ring.append(place * (p * k) + (coat[2] as Vector2))
			if coat[0] > 0.0:
				for q in Geometry2D.offset_polygon(ring, coat[0], Geometry2D.JOIN_ROUND):
					on.draw_colored_polygon(q, coat[1])
			else:
				on.draw_colored_polygon(ring, coat[1])


## What the sign is made of: two bars, our house, three heads.
func _shapes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	match id:
		&"pause":
			for x: float in [-0.8, 0.2]:
				out.append(PackedVector2Array([Vector2(x, -0.9), Vector2(x + 0.6, -0.9), Vector2(x + 0.6, 0.9), Vector2(x, 0.9)]))
		&"hq":
			out.append(PackedVector2Array([Vector2(-1.05, 0.0), Vector2(0, -1.0), Vector2(1.05, 0.0), Vector2(0.68, 0.0), Vector2(0.68, 0.9), Vector2(-0.68, 0.9), Vector2(-0.68, 0.0)]))
		&"crew":
			for x: float in [-0.95, 0.95, 0.0]:
				var big := 1.0 if x == 0.0 else 0.8
				var c := Vector2(x, -0.42 if x == 0.0 else -0.2)
				var head := PackedVector2Array()
				var body := PackedVector2Array()
				for q in 16:
					head.append(c + Vector2.from_angle(TAU * q / 16.0) * 0.4 * big)
				for q in 11:
					var a := PI + PI * q / 10.0
					body.append(Vector2(x + cos(a) * 0.66 * big, 0.9 + sin(a) * 0.78 * big))
				out.append_array([head, body])
	return out
