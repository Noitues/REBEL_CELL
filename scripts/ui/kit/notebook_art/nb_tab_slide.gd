class_name NbTabSlide
extends RefCounted
## DOCK1: the layout and slide math of the index-tab dock (look only: no state, no nodes). Two index tabs (ROSTER, ARCHIVE) stick out of
## the screen's right edge; a press slides the comp book in from off screen and the tab rides on the book's left edge. Pure functions of
## (slot, open progress, hover, screen size), so the layout is the same every frame and testable without a window.

## The tabs (slot order top to bottom): host id, word, key hint, colour. ROSTER = R, ARCHIVE = V (V replaces A and Tab). No red.
const TABS: Array[Dictionary] = [
	{"id": &"roster", "word": "ROSTER", "key": "R", "color": Palette.NET_CYAN},
	{"id": &"archive", "word": "ARCHIVE", "key": "V", "color": Palette.CELL_PINK},
]
## A tab's size (w across the edge, h along it) and how far it sticks out parked / hovered (px; the rest is off screen).
const TAB_SIZE := Vector2(76.0, 190.0)
const PEEK := 46.0
const HOVER_PULL := 34.0
## The gap between the two tabs, the tabs' top as a share of the screen height, and the book's margin to the screen's edges.
const TAB_GAP := 14.0
const TAB_TOP_K := 0.34
const BOOK_MARGIN := Vector2(40.0, 56.0)
## The open book as a share of the screen height (its width follows `BOOK_ASPECT`, w / h).
const BOOK_H_K := 0.78
const BOOK_ASPECT := 0.72
## How much of the tab overlaps the book's edge when it rides on it.
const RIDE_OVERLAP := 10.0
## The tab's look: corner radius, the keycap's size, label px and key px.
const TAB_RADIUS := 10.0
const KEYCAP := 30.0
const LABEL_PX := 24
const KEY_PX := 20


## Ease-out-cubic of `t` in 0..1.
static func ease_out(t: float) -> float:
	var u: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


## The book's size on a screen `screen` px.
static func book_size(screen: Vector2) -> Vector2:
	var h: float = screen.y * BOOK_H_K
	return Vector2(roundf(h * BOOK_ASPECT), roundf(h))


## The book's rect when fully slid in (`t` = 1).
static func book_rest(screen: Vector2) -> Rect2:
	var sz: Vector2 = book_size(screen)
	return Rect2(Vector2(screen.x - sz.x - BOOK_MARGIN.x, (screen.y - sz.y) * 0.5), sz)


## The book's rect at slide progress `t` (0 = fully off the right edge, 1 = in place).
static func book_rect(screen: Vector2, t: float) -> Rect2:
	var r: Rect2 = book_rest(screen)
	r.position.x = lerpf(screen.x, r.position.x, ease_out(t))
	return r


## The tab `slot`'s rect: parked (`t` 0) it sticks out `PEEK` (+ `HOVER_PULL` hovered); while its book slides it rides on the book's left
## edge (`t` > 0). The tab of the other slot stays parked (call it with t = 0).
static func tab_rect(slot: int, screen: Vector2, t: float = 0.0, hover: bool = false) -> Rect2:
	var y: float = screen.y * TAB_TOP_K + float(slot) * (TAB_SIZE.y + TAB_GAP)
	var out_px: float = PEEK + (HOVER_PULL if hover else 0.0)
	var parked_x: float = screen.x - out_px
	if t <= 0.0:
		return Rect2(Vector2(parked_x, y), TAB_SIZE)
	var ride_x: float = book_rect(screen, t).position.x - TAB_SIZE.x + RIDE_OVERLAP
	return Rect2(Vector2(minf(parked_x, ride_x), y), TAB_SIZE)
