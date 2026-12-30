class_name PaperSnow
extends Control
## Their papers over our city (H6, won): they leave every storey of the Core, drift out over the roofs and past us. A function of the
## second it is shown at; the order is drawn from a seed. View only.

const SEED := 6106
## Metres: a sheet's half size (far larger than life, or it could not be seen), and how near and how far from the eye they come down.
const HALF := Vector2(8.0, 11.0)
const NEAR := 70.0
const FAR := 2600.0
const LEAST_PX := 1.7
## Above this half height (px) a sheet bears lines of type.
const TYPED_PX := 14.0

var _sheets: Array[Dictionary] = []
var _cam: CityIsoCamera
var _metre := 0.1
var _t := 0.0
var _look: HqEdgeLookData


## The look's number of sheets from the Core of `world`, whose camera must stand where it will stand.
func setup(world: World, look: HqEdgeLookData) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cam = world.camera
	_metre = world.look.metre
	_look = look
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var eye := HqPose.far().eye
	var ahead := HqPose.far().way
	var side := ahead.cross(Vector3.UP).normalized()
	var high := side.cross(ahead)
	for i in look.sheets:
		var from := Vector3(GenomeCore.SITE.x, rng.randf_range(0.12, 0.95) * world.core.top(), GenomeCore.SITE.y) + side * rng.randf_range(-0.45, 0.45) * world.core.look.wide
		var deep := NEAR * pow(FAR / NEAR, pow(rng.randf(), 0.62))
		var to := eye + (ahead + side * rng.randf_range(-0.72, 0.72) - high * rng.randf_range(0.44, 0.7)) * deep
		_sheets.append({"from": from * _metre, "to": to * _metre, "lift": rng.randf_range(-0.03, 0.17), "at": rng.randf() * look.snow_tail if i % 7 == 0 else pow(rng.randf(), 1.7) * look.snow_leaves,
			"long": look.snow_falls * rng.randf_range(1.0, 1.9), "turn": rng.randf() * TAU, "spin": rng.randf_range(-5.0, 5.0), "tumble": rng.randf_range(3.0, 8.0),
			"sway": rng.randf_range(0.01, 0.06), "deep": deep})
	_sheets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["deep"] > b["deep"])


## When the last sheet is out of the picture (seconds).
func length() -> float:
	return _look.snow_from + _look.snow_tail + _look.snow_falls * 1.9


## Shows the papers `t` seconds in.
func seek(t: float) -> void:
	_t = t - _look.snow_from
	queue_redraw()


func _draw() -> void:
	var share := size / _cam.viewport
	var tall := _cam.viewport.x * share.x * 0.5 / tan(deg_to_rad(HqPose.far().lens) * 0.5)
	var eye := _cam.eye()
	for s in _sheets:
		var k := (_t - float(s["at"])) / float(s["long"])
		if k <= 0.0 or k >= 1.0:
			continue
		# out of the window at once; then its way and its size grow evenly on the screen, so it comes at us
		var from: Vector3 = s["from"]
		var to: Vector3 = s["to"]
		var near := from.distance_to(eye) * pow(to.distance_to(eye) / from.distance_to(eye), k * k * 0.35 + k * 0.65)
		var way := (from - eye).normalized().lerp((to - eye).normalized(), k * k * 0.6 + k * 0.4).normalized()
		way.y += float(s["lift"]) * sin(minf(k * 1.6, 1.0) * PI)
		way += _cam.right() * float(s["sway"]) * sin(k * 9.0 + float(s["turn"]))
		var p := eye + way.normalized() * near
		var far := near / _metre
		var at := _cam.project(p) * share
		var px: float = tall / far
		var turn := float(s["turn"]) + float(s["spin"]) * k
		var flap := cos(k * float(s["tumble"]) * 2.0 + float(s["turn"]) * 3.0)
		var h := Vector2(maxf(HALF.x * px, LEAST_PX), maxf(HALF.y * px, LEAST_PX)) * Vector2(1.0, 0.25 + 0.75 * absf(flap))
		var x := Vector2.from_angle(turn) * h.x
		var y := Vector2.from_angle(turn + PI * 0.5) * h.y
		var lit := Palette.PAPER if flap > 0.0 else Palette.PAPER.darkened(0.38)
		if h.x < 2.5:
			draw_primitive(PackedVector2Array([at - x - y, at + x - y, at + x + y, at - x + y]), PackedColorArray([lit]), PackedVector2Array())
			continue
		var bend := y * 0.24 * signf(flap)
		var edge := PackedVector2Array([at - x - y, at + x - y + bend, at + x + y + bend, at - x + y])
		if h.y > TYPED_PX * 0.6:
			draw_colored_polygon(edge, Palette.INK)
			edge = PackedVector2Array([at - x * 0.96 - y * 0.96, at + x * 0.96 - y * 0.96 + bend, at + x * 0.96 + y * 0.96 + bend, at - x * 0.96 + y * 0.96])
		draw_primitive(PackedVector2Array([edge[0], edge[1], edge[2], edge[3]]), PackedColorArray([lit]), PackedVector2Array())
		draw_primitive(PackedVector2Array([edge[0], (edge[0] + edge[1]) * 0.5, edge[3]]), PackedColorArray([lit.darkened(0.16)]), PackedVector2Array())
		if h.y > TYPED_PX and flap > 0.0:
			for line in 6:
				var v := lerpf(-0.7, 0.6, line / 5.0)
				var end := 0.7 if line % 3 != 2 else 0.1
				draw_line(at - x * 0.7 + y * v + bend * 0.15, at + x * end + y * v + bend * (end + 1.0) * 0.5, Color(Palette.INK, 0.55), maxf(1.0, h.y * 0.05))
