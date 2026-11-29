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
## How far a tab sticks out of the edge parked (the marbled edge of the book included) and how much further it pulls out hovered (px; the
## rest of the tab is off screen). A tab is PEEK + HOVER_PULL wide and TAB_H tall.
const PEEK := 92.0
const HOVER_PULL := 56.0
const TAB_H := 214.0
const TAB_SIZE := Vector2(PEEK + HOVER_PULL, TAB_H)
## A hovered tab lifts this many px (and its shadow grows).
const HOVER_LIFT := 8.0
## The marbled edge of the book that shows behind the tab (px, from the tab's left), and the gap kept clear beside a HUD panel.
const MARBLE_PEEK := 16.0
const RESERVE_GAP := 8.0
## The gap between the two tabs, the preferred top of the stack as a share of the screen height, and the step the free-band scan moves by.
const TAB_GAP := 14.0
const TAB_TOP_K := 0.3
const SCAN_STEP := 12.0
const BOOK_MARGIN := Vector2(40.0, 56.0)
## The open book as a share of the screen height (its width follows `BOOK_ASPECT`, w / h).
const BOOK_H_K := 0.78
const BOOK_ASPECT := 0.72
## How much of the tab overlaps the book's edge when it rides on it.
const RIDE_OVERLAP := 10.0
## The tab's look: corner radius, key letter px, word px, the die-cut sticker's tilt and padding.
const TAB_RADIUS := 18.0
const KEY_PX := 46
const LABEL_PX := 22
const STICKER_TILT_DEG := -3.0
const STICKER_PAD := 9.0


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


## The top y of the two stacked tabs: the preferred spot, else the first free band (scanned downward from the screen's top, `SCAN_STEP`
## px at a time) where the pulled-out stack misses every rect of `avoid` (HUD panels, in screen px). Falls back to the preferred spot.
static func stack_top(screen: Vector2, avoid: Array[Rect2] = []) -> float:
	var pref: float = roundf(screen.y * TAB_TOP_K)
	if avoid.is_empty() or _clear(screen, pref, avoid):
		return pref
	var y: float = 0.0
	while y + stack_h() <= screen.y:
		if _clear(screen, y, avoid):
			return y
		y += SCAN_STEP
	return pref


## The height of the two tabs and their gap.
static func stack_h() -> float:
	return float(TABS.size()) * TAB_H + float(TABS.size() - 1) * TAB_GAP


## True when the dock finds a place clear of the `avoid` rects; false means the host should keep `reserve_px` free at the edge instead.
static func fits(screen: Vector2, avoid: Array[Rect2]) -> bool:
	return avoid.is_empty() or _clear(screen, stack_top(screen, avoid), avoid)


## The strip at the screen's right edge a host keeps free of panels when `fits` is false (the pulled-out tab plus a gap).
static func reserve_px() -> float:
	return PEEK + HOVER_PULL + RESERVE_GAP


static func _clear(screen: Vector2, top: float, avoid: Array[Rect2]) -> bool:
	var foot := Rect2(Vector2(screen.x - TAB_SIZE.x, top), Vector2(TAB_SIZE.x, stack_h()))
	for r in avoid:
		if foot.intersects(r):
			return false
	return true


## The tab `slot`'s rect: parked (`t` 0) it sticks out `PEEK` (+ `HOVER_PULL` and a `HOVER_LIFT` hovered); while its book slides it
## rides on the book's left edge (`t` > 0). The tab of the other slot stays parked (call it with t = 0). `avoid`: see `stack_top`.
static func tab_rect(slot: int, screen: Vector2, t: float = 0.0, hover: bool = false, avoid: Array[Rect2] = []) -> Rect2:
	var y: float = stack_top(screen, avoid) + float(slot) * (TAB_H + TAB_GAP) - (HOVER_LIFT if hover else 0.0)
	var out_px: float = PEEK + (HOVER_PULL if hover else 0.0)
	var parked_x: float = screen.x - out_px
	if t <= 0.0:
		return Rect2(Vector2(parked_x, y), TAB_SIZE)
	return tab_riding(slot, screen, book_rect(screen, t).position.x, avoid)


## The tab `slot` riding the left edge (`book_x`) of its open book, whatever the book's rect (the game's real opened notebook).
static func tab_riding(slot: int, screen: Vector2, book_x: float, avoid: Array[Rect2] = []) -> Rect2:
	var y: float = stack_top(screen, avoid) + float(slot) * (TAB_H + TAB_GAP)
	var parked_x: float = screen.x - PEEK
	return Rect2(Vector2(minf(parked_x, book_x - TAB_SIZE.x + RIDE_OVERLAP), y), TAB_SIZE)
