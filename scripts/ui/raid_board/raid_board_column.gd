class_name RaidBoardColumn
extends Control
## The raid's column as the intercepted order lists it: one row per group, a mark per unit; the group on the way is
## inked, a unit that is out is struck through in red pencil.

const ROW := 24.0
const MARK := 6.5
const GAP := 17.0
const NUMBER := 22.0
## Seconds the pencil takes over one unit.
const STROKE := 0.16

## A row the player knows nothing of is blacked out: how high the bar is.
const BAR := 15.0

var look: RaidBoardLookData
var _units: Array = []
var _round := 0
var _wax: PencilSet
var _known: Array = []  # the groups that can be read; empty: all
var _ink := 1.0  # how far the row of this round is inked
var _ink_takes := 0.0  # seconds; 0: it stays as it is
var _bars: Dictionary = {}  # group -> how far (0 to 1) its bar has slid off
var _bar_takes := 0.0
var _out: Dictionary = {}  # unit id -> seconds until its stroke is done


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Column"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wax = PencilSet.under(self)


## Shows `units` (the frame's) in round `round_now`; who went out only now is struck through after `wait` seconds (0: is so already).
func show_units(units: Array, round_now: int, wait: float = 0.0) -> void:
	var before := _out
	_out = {}
	for u: Dictionary in units:
		if u["out"]:
			_out[int(u["id"])] = float(before.get(int(u["id"]), wait + STROKE)) if wait > 0.0 else 0.0
	_units = units
	_round = round_now
	var most := 0
	for u: Dictionary in units:
		most = maxi(most, int(u["group"]))
	custom_minimum_size = Vector2(150, ROW * (most + 1))
	queue_redraw()


## The stroke through unit `id` is drawn now, though the frame says it is out already.
func strike_out(id: int) -> void:
	_out[id] = STROKE
	queue_redraw()


## The groups the player knows of (empty: all); the rows of the others are blacked out. `keep`: a bar that is on stays until `unbar`.
func show_known(groups: Array, keep: bool = false) -> void:
	for g: float in groups:
		if not keep:
			_bars.erase(int(g))
		elif not _known.has(g) and not _known.is_empty():
			_bars[int(g)] = 0.0
	_known = groups
	queue_redraw()


## The row of this round is as it was before it: it waits for `ink`.
func hold_ink() -> void:
	_ink = 0.0
	_ink_takes = 0.0
	queue_redraw()


## Inks the row of this round, from its left, in `seconds` (0: at once).
func ink(seconds: float) -> void:
	_ink_takes = seconds
	if seconds <= 0.0:
		_ink = 1.0
	queue_redraw()


## The bars slide off the rows that can be read now, in `seconds` (0: at once).
func unbar(seconds: float) -> void:
	_bar_takes = seconds
	if seconds <= 0.0:
		_bars.clear()
	queue_redraw()


## Whether the row of group `g` is blacked out, or still partly.
func is_barred(g: int) -> bool:
	return _bars.has(g) or not _known.is_empty() and not _known.has(float(g))


func _process(delta: float) -> void:
	if _ink_takes > 0.0 and _ink < 1.0:
		_ink = minf(1.0, _ink + delta / _ink_takes)
		queue_redraw()
	if _bar_takes > 0.0 and not _bars.is_empty():
		for g: int in _bars.keys():
			_bars[g] = float(_bars[g]) + delta / _bar_takes
			if float(_bars[g]) >= 1.0:
				_bars.erase(g)
		queue_redraw()
	for id: int in _out:
		if float(_out[id]) > 0.0:
			_out[id] = maxf(0.0, float(_out[id]) - delta)
			queue_redraw()


## How much of the stroke through unit `id` is drawn (0 to 1).
func stroke(id: int) -> float:
	return 1.0 - clampf(float(_out[id]) / STROKE, 0.0, 1.0) if _out.has(id) else 0.0


func _draw() -> void:
	var strikes := {}  # unit id -> the middle of its mark
	var at := {}
	var counts := {}
	var barred := _bars.duplicate()
	for u: Dictionary in _units:
		counts[int(u["group"])] = int(counts.get(int(u["group"]), 0)) + 1
	var font := Palette.paper_bold()
	var px := UiTheme.font_px(UiTheme.LABEL)
	for u: Dictionary in _units:
		var g := int(u["group"])
		if not at.has(g):
			at[g] = NUMBER
			draw_string(font, Vector2(0, ROW * g + ROW * 0.68), str(g + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK if g < _round or (g == _round and _ink > 0.0) else Palette.PAPER_INK_SOFT)
		if is_barred(g) and not _bars.has(g):
			barred[g] = 0.0
			continue
		var struck := stroke(int(u["id"]))
		var p := Vector2(at[g] + MARK, ROW * (g + 0.5))
		at[g] += minf(GAP, (size.x - NUMBER - MARK) / counts[g])
		var ring := RaidBoardGlyphs.unit_shape(u["kind"], p, MARK)
		if g < _round or (g == _round and p.x - NUMBER <= (size.x - NUMBER) * _ink and _ink > 0.0):
			draw_colored_polygon(ring, Palette.INK if struck < 1.0 else Color(Palette.INK, 0.35))
		else:
			RaidBoardGlyphs.outline(self, ring, Palette.PAPER_INK_SOFT, 2.0)
		if struck > 0.0:
			strikes[int(u["id"])] = p
	for g: int in barred:
		var off := (size.x - NUMBER) * smoothstep(0.0, 1.0, float(barred[g]))
		draw_rect(Rect2(NUMBER + off, ROW * (g + 0.5) - BAR * 0.5, size.x - NUMBER - off, BAR), Palette.INK)
	_strike.call_deferred(strikes)


## Lays the red strokes through the marks of who is out, as far as each is drawn.
func _strike(strikes: Dictionary) -> void:
	_wax.begin()
	for id: int in strikes:
		var p: Vector2 = strikes[id]
		_wax.stroke("out%d" % id, [PackedVector2Array([p + Vector2(-MARK, MARK) * 1.2, p, p + Vector2(MARK, -MARK) * 1.2])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, stroke(id), 0.0, false, id)
	_wax.end()
