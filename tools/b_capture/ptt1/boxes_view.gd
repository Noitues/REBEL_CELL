extends Control
## PTT1 option (a): talent boxes in columns (a column = one level-up pick) joined by grease-pen lines. Picking one greys the others in
## its column and every box no longer reachable. The links are HYPOTHETICAL (each box leads to two boxes of the next column).

const COLS := 4
const ROWS := 3
const BOX := Vector2(104.0, 58.0)
const TOP := 96.0
const PAD_X := 14.0
const BENCH_PX := 13
const BENCH_PAD := Vector2(4.0, 2.0)

var look: NotebookLook = NotebookLook.shared()
## leaves[col][row] -> leaf dict.
var leaves: Array = []
## picks[col] = the row taken in that column (-1 = none yet).
var picks: Array[int] = [-1, -1, -1, -1]
## A hypothetical combo: [[col, row], [col, row]] and its label ("" = none).
var combo: Array = []
var combo_label: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The rows a box on `row` leads to in the next column (hypothetical).
static func leads(row: int) -> Array[int]:
	return [row, (row + 1) % ROWS]


## Per box state: "taken", "open" (a pick can be made here now), "later" (reachable, its column not reached yet), "grey".
func state_of(col: int, row: int) -> String:
	var reach: Array[int] = [0, 1, 2]
	for c in col:
		if picks[c] >= 0:
			reach = leads(picks[c])
		else:
			var nx: Array[int] = []
			for r in reach:
				for l in leads(r):
					if not nx.has(l):
						nx.append(l)
			reach = nx
	if picks[col] >= 0:
		return "taken" if picks[col] == row else "grey"
	if not reach.has(row):
		return "grey"
	var first_open: int = picks.find(-1)
	return "open" if col == first_open else "later"


func _col_x(c: int) -> float:
	var w: float = size.x - PAD_X * 2.0
	return PAD_X + (w - BOX.x) * float(c) / float(COLS - 1)


func _row_y(r: int) -> float:
	var h: float = size.y - TOP - 150.0
	return TOP + (h - BOX.y) * float(r) / float(ROWS - 1)


func _rect(c: int, r: int) -> Rect2:
	return Rect2(Vector2(_col_x(c), _row_y(r)), BOX)


func _draw() -> void:
	var hand: Font = Palette.hand()
	var inks: Array[Color] = look.cover_inks
	var grey := Color(look.grey_pen, 0.55)
	draw_string(Palette.marker(), Vector2(PAD_X, 40.0), "TALENTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, NotebookPieces.PEN)
	for c in COLS:
		var hx: float = _col_x(c)
		draw_string(hand, Vector2(hx + 6.0, TOP - 16.0), "PICK %d" % (c + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, look.grey_pen)
		NotebookInk.underline(self, hx + 4.0, hx + BOX.x - 6.0, TOP - 10.0, grey, 1.6, c * 7, look)
	# lines first, boxes over them
	for c in COLS - 1:
		for r in ROWS:
			for l in leads(r):
				var a: Rect2 = _rect(c, r)
				var b: Rect2 = _rect(c + 1, l)
				var taken_link: bool = picks[c] == r and picks[c + 1] == l
				var live: bool = picks[c] == r and picks[c + 1] < 0
				var dead: bool = state_of(c, r) == "grey" or state_of(c + 1, l) == "grey"
				var ink: Color = grey
				var px: float = 1.3
				if taken_link:
					ink = inks[(c + 1) % inks.size()].darkened(0.1)
					px = look.trace_px
				elif live:
					ink = Color(inks[(c + 1) % inks.size()], 0.8)
					px = 2.0
				elif dead:
					ink = Color(grey, 0.35)
				var p0 := Vector2(a.end.x, a.get_center().y)
				var p1 := Vector2(b.position.x, b.get_center().y)
				NotebookInk.stroke(self, p0, p1, ink, px, c * 31 + r * 5 + l, look)
				if taken_link:
					NotebookInk.stroke(self, p0, p1, Color(ink, 0.6), px * 0.6, c * 31 + r * 5 + l + 9, look)
	for c in COLS:
		for r in ROWS:
			_box(c, r, hand, inks)
	if combo.size() == 2:
		var ra: Rect2 = _rect(int(combo[0][0]), int(combo[0][1]))
		var rb: Rect2 = _rect(int(combo[1][0]), int(combo[1][1]))
		var mid: Vector2 = (ra.get_center() + rb.get_center()) * 0.5
		var cy: Color = Palette.NET_CYAN
		NotebookInk.hand_box(self, ra.grow(5.0), cy, 3.0, 91, look)
		NotebookInk.hand_box(self, rb.grow(5.0), cy, 3.0, 92, look)
		var tw: float = hand.get_string_size(combo_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
		var lr := Rect2(Vector2(mid.x - tw * 0.5, size.y - 104.0), Vector2(tw, 26.0))
		draw_rect(lr, cy)
		draw_string(hand, lr.position + Vector2(8.0, 19.0), combo_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, NotebookPieces.PEN)
		NotebookInk.arrow(self, ra.get_center() + Vector2(0.0, ra.size.y * 0.5 + 6.0), lr.position + Vector2(tw * 0.3, 0.0), 0.2, cy, 2.4, 9.0)
		NotebookInk.arrow(self, rb.get_center() + Vector2(0.0, rb.size.y * 0.5 + 6.0), lr.position + Vector2(tw * 0.7, 0.0), -0.2, cy, 2.4, 9.0)


func _box(c: int, r: int, hand: Font, inks: Array[Color]) -> void:
	var leaf: Dictionary = leaves[c][r]
	var rc: Rect2 = _rect(c, r)
	var st: String = state_of(c, r)
	var ink: Color = inks[(c + r) % inks.size()].darkened(0.1)
	var seed: int = c * 17 + r * 5
	draw_rect(Rect2(rc.position + Vector2(2.0, 3.0), rc.size), Color(NotebookPieces.PEN, 0.12 if st != "grey" else 0.04))
	draw_rect(rc, Color(Palette.PAPER, 0.95 if st != "grey" else 0.5))
	if st == "taken":
		draw_rect(rc.grow(-3.0), look.highlight_inks[(c + r) % look.highlight_inks.size()])
	var col: Color = NotebookPieces.PEN if st == "taken" or st == "open" else (Color(NotebookPieces.PEN, 0.7) if st == "later" else Color(look.grey_pen, 0.7))
	NotebookInk.hand_box(self, rc, ink if st != "grey" else Color(look.grey_pen, 0.5), look.trace_px if st == "taken" else 1.6, seed, look)
	if st == "open":
		NotebookInk.hand_box(self, rc.grow(4.0), Palette.CELL_ACID, 2.0, seed + 3, look)
	var nm: String = leaf["name"]
	var px: int = 14
	var words: PackedStringArray = nm.split(" ", false)
	var lines: PackedStringArray = PackedStringArray([nm])
	if words.size() > 1 and hand.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > rc.size.x - 10.0:
		lines = PackedStringArray([words[0], " ".join(words.slice(1))])
	for ln in lines:
		while hand.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > rc.size.x - 10.0 and px > 8:
			px -= 1
	var y0: float = rc.get_center().y + px * 0.36 - (px * 0.55 if lines.size() > 1 else 0.0)
	for i in lines.size():
		draw_string(hand, Vector2(rc.position.x + 5.0, y0 + i * (px + 1.0)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, rc.size.x - 10.0, px, col)
	if st == "grey":  # a pen strike across the box that can no longer be taken
		NotebookInk.stroke(self, rc.position + Vector2(4.0, 4.0), rc.end - Vector2(4.0, 4.0), Color(look.grey_pen, 0.6), 1.5, seed + 5, look)
	if bool(leaf["bench"]):
		var bw := "BENCH"
		var bs: Vector2 = Palette.display().get_string_size(bw, HORIZONTAL_ALIGNMENT_LEFT, -1, BENCH_PX) + BENCH_PAD * 2.0
		var br := Rect2(Vector2(rc.end.x - bs.x * 0.7, rc.position.y - bs.y * 0.6), bs)
		var a: float = 0.5 if st == "grey" else 1.0
		draw_rect(br, Color(NotebookPieces.PEN, a))
		draw_rect(br.grow(-1.5), Color(Palette.CRT_AMBER, a))
		draw_string(Palette.display(), Vector2(br.position.x + BENCH_PAD.x, br.end.y - BENCH_PAD.y - 1.0), bw, HORIZONTAL_ALIGNMENT_LEFT, -1, BENCH_PX, Color(NotebookPieces.PEN, a))
