class_name NbLinedPaper
extends Control
## NB1.3: a page of lined notebook paper drawn in code: warm white, pale blue rules, a margin rule,
## a soft shade toward the gutter (set `gutter` to the side the spine is on) and a faint paper grain.
## Slot API: `NbLinedPaper.new(size)`; `line_gap` / `gutter` / `show_margin`; `line_y(i)` for text that
## sits on the rules. View only.

const PAPER_COLOR := NbPalette.H_F3F1EA
const RULE_COLOR := NbPalette.H_9DBBE0
const MARGIN_COLOR := NbPalette.H_E58A9A
const GRAIN := 70

enum Gutter { NONE, LEFT, RIGHT }

var line_gap: float = 28.0:
	set(v):
		line_gap = maxf(v, 8.0)
		queue_redraw()
var gutter: Gutter = Gutter.NONE:
	set(v):
		gutter = v
		queue_redraw()
var show_margin: bool = false:
	set(v):
		show_margin = v
		queue_redraw()
var grain_seed: int = 3


func _init(p_size: Vector2 = Vector2(520.0, 700.0)) -> void:
	name = "NbLinedPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size


## The y of rule `i` (0 = the first rule below the header band).
func line_y(i: int) -> float:
	return line_gap * 2.0 + float(i) * line_gap


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER_COLOR)
	for i in GRAIN:
		var p := Vector2(NbHash.unit(grain_seed, i * 2), NbHash.unit(grain_seed, i * 2 + 1)) * size
		draw_rect(Rect2(p, Vector2(2.0, 1.0)), NbPalette.N_0p45_0p4_0p3_0p08)
	var y: float = line_y(0)
	while y < size.y - 4.0:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(RULE_COLOR, 0.85), 1.0)
		y += line_gap
	if show_margin:
		var mx: float = size.x * 0.12 if gutter != Gutter.RIGHT else size.x * 0.88
		draw_line(Vector2(mx, 0.0), Vector2(mx, size.y), Color(MARGIN_COLOR, 0.8), 1.5)
	# the gutter shade
	if gutter != Gutter.NONE:
		var w: float = size.x * 0.1
		var steps: int = 10
		for i in steps:
			var a: float = 0.16 * (1.0 - float(i) / float(steps))
			var x: float = float(i) * w / float(steps)
			if gutter == Gutter.LEFT:
				draw_rect(Rect2(x, 0.0, w / float(steps) + 1.0, size.y), NbPalette.rgba(0.1, 0.08, 0.06, a))
			else:
				draw_rect(Rect2(size.x - x - w / float(steps) - 1.0, 0.0, w / float(steps) + 1.0, size.y), NbPalette.rgba(0.1, 0.08, 0.06, a))
