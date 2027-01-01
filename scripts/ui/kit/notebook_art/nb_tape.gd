class_name NbTape
extends Control
## NB1.3: a strip of translucent masking tape: pale kraft, torn zig-zag ends (seeded), faint fibre
## lines and a gloss edge. Paper shows through. Slot API: `NbTape.new(size, seed)`; rotate the control
## to taste. `KIND_DARK` is the black gaffer tape of ref 6. View only.

enum Kind { MASKING, DARK }

const MASKING_COLOR := NbPalette.N_0p86_0p80_0p62_0p62
const DARK_COLOR := NbPalette.N_0p1_0p1_0p12_0p92
const TEETH := 6

var kind: Kind = Kind.MASKING:
	set(v):
		kind = v
		queue_redraw()
var tape_seed: int = 1:
	set(v):
		tape_seed = v
		queue_redraw()


func _init(p_size: Vector2 = Vector2(110.0, 30.0), p_seed: int = 1, p_kind: Kind = Kind.MASKING) -> void:
	name = "NbTape"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	tape_seed = p_seed
	kind = p_kind


## The strip's outline (torn ends), local px. Pure per (seed, size).
func outline() -> PackedVector2Array:
	return outline_for(size, tape_seed)


## The same outline for any (size, seed), without a node.
static func outline_for(p_size: Vector2, p_seed: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var amp: float = p_size.y * 0.16
	for i in TEETH + 1:
		var y: float = p_size.y * float(i) / float(TEETH)
		pts.append(Vector2(NbHash.range_f(p_seed, i, 0.0, amp * 1.4) if i % 2 == 0 else amp * 0.2, y))
	for i in range(TEETH, -1, -1):
		var y2: float = p_size.y * float(i) / float(TEETH)
		pts.append(Vector2(p_size.x - (NbHash.range_f(p_seed, 40 + i, 0.0, amp * 1.4) if i % 2 == 0 else amp * 0.2), y2))
	return pts


func _draw() -> void:
	var col: Color = MASKING_COLOR if kind == Kind.MASKING else DARK_COLOR
	var pts := outline()
	draw_colored_polygon(pts, col)
	var fibre: Color = NbPalette.N_0p5_0p42_0p26_0p18 if kind == Kind.MASKING else NbPalette.N_1_1_1_0p06
	for i in 5:
		var y: float = size.y * (0.15 + 0.18 * float(i))
		draw_line(Vector2(size.x * 0.08, y), Vector2(size.x * 0.92, y + NbHash.range_f(tape_seed, 70 + i, -1.5, 1.5)), fibre, 1.0)
	draw_line(Vector2(size.x * 0.05, 1.5), Vector2(size.x * 0.95, 1.5), NbPalette.rgba(1, 1, 1, 0.3 if kind == Kind.MASKING else 0.1), 1.5)
