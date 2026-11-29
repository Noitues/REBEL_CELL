class_name NbTabSlide
extends RefCounted
## DOCK2: the layout and drop math of the index-tab dock (look only: no state, no nodes). Two overlapping index tabs (ROSTER, ARCHIVE)
## hang from the top edge at the top right of every screen, as if the notebook were off screen turned sideways and only the tabs of its
## bottom-right corner peeked in. A press drops the notebook from that corner and rotates it upright into the open comp book (close =
## reverse). Pure functions of (slot, progress, hover, screen size): the same every frame, testable without a window. The v1 stacking
## and avoid-rect API (`stack_top`, `fits`, `reserve_px`, `mirrored`) stays so callers can be deleted later; it no longer does anything.

## The tabs (slot order left to right): host id, word, key hint, colour. ROSTER = R, ARCHIVE = V (V replaces A and Tab). No red.
const TABS: Array[Dictionary] = [
	{"id": &"roster", "word": "ROSTER", "key": "R", "color": Palette.NET_CYAN},
	{"id": &"archive", "word": "ARCHIVE", "key": "V", "color": Palette.CELL_PINK},
]
## How far a tab's coloured head hangs below the top edge parked, and how much further a hovered tab is pulled out (px; the pale stem
## shows in that pull). A tab is TAB_W wide and PEEK + HOVER_PULL tall; the rest of it is above the screen.
const PEEK := 104.0
const HOVER_PULL := 40.0
const TAB_W := 168.0
const TAB_SIZE := Vector2(TAB_W, PEEK + HOVER_PULL)
## The second tab overlaps the first by this many px; the gap from the screen's right edge to the last tab's right edge.
const TAB_OVERLAP := 40.0
const RIGHT_MARGIN := 56.0
## Angled shoulders of the head (px cut off the free end's corners), the stem's inset from the head's sides.
const SHOULDER := 22.0
const STEM_INSET := 14.0
## The open book as a share of the screen height (its width follows `BOOK_ASPECT`, w / h), and its margin from the screen's right/bottom.
const BOOK_H_K := 0.78
const BOOK_ASPECT := 0.72
const BOOK_MARGIN := Vector2(40.0, 56.0)
## The notebook's turn while parked, in degrees (clockwise): sideways, its body up and to the right of the corner, off screen.
const PARK_ROT_DEG := 90.0
## The tab's look: key letter px, word px, the die-cut sticker's tilt and padding.
const KEY_PX := 50
const LABEL_PX := 21
const STICKER_TILT_DEG := -3.0
const STICKER_PAD := 9.0
## Legacy v1 constants (the strip a host used to keep free); v2 keeps no strip.
const RESERVE_GAP := 0.0
const TAB_GAP := 0.0
const RIDE_OVERLAP := 0.0


## Ease-out-cubic of `t` in 0..1.
static func ease_out(t: float) -> float:
	var u: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


## Ease-in-out-cubic of `t` in 0..1.
static func ease_io(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) / 2.0


## The book's size on a screen `screen` px.
static func book_size(screen: Vector2) -> Vector2:
	var h: float = screen.y * BOOK_H_K
	return Vector2(roundf(h * BOOK_ASPECT), roundf(h))


## The book's rect when fully open (`t` = 1). The game passes its real opened rect to `book_pose` instead.
static func book_rest(screen: Vector2) -> Rect2:
	var sz: Vector2 = book_size(screen)
	return Rect2(Vector2(screen.x - sz.x - BOOK_MARGIN.x, (screen.y - sz.y) * 0.5), sz)


## The fixed anchor: the top-right corner point the parked notebook's bottom-right corner sits on (above the middle of the tab pair).
static func anchor(screen: Vector2) -> Vector2:
	var span: float = TAB_W * float(TABS.size()) - TAB_OVERLAP * float(TABS.size() - 1)
	return Vector2(screen.x - RIGHT_MARGIN - span * 0.5, 0.0)


## The notebook's pose at drop progress `t` (0 = parked off screen at the corner, 1 = open and upright), for the book that ends in `rest`
## (default `book_rest`). {"pivot": the book's bottom-right corner on screen, "rot": clockwise radians about it, "size": the book's size}.
## The book is drawn at pivot - size, rotated by `rot` about the pivot. It falls (the corner drops) and turns upright (rot to 0).
static func book_pose(screen: Vector2, t: float, rest: Rect2 = Rect2()) -> Dictionary:
	var r: Rect2 = rest if rest.size.x > 0.0 else book_rest(screen)
	var a: Vector2 = anchor(screen)
	var k: float = clampf(t, 0.0, 1.0)
	var drop: float = ease_io(k)
	var turn: float = ease_out(k)
	return {
		"pivot": Vector2(lerpf(a.x, r.end.x, turn), lerpf(a.y, r.end.y, drop)),
		"rot": deg_to_rad(PARK_ROT_DEG) * (1.0 - turn),
		"size": r.size,
	}


## The four corners of the book at `t` in screen px (top-left, top-right, bottom-right, bottom-left of the upright book, turned).
static func book_corners(screen: Vector2, t: float, rest: Rect2 = Rect2()) -> Array[Vector2]:
	var p: Dictionary = book_pose(screen, t, rest)
	var piv: Vector2 = p["pivot"]
	var sz: Vector2 = p["size"]
	var rot: float = p["rot"]
	var out: Array[Vector2] = []
	for off in [Vector2(-sz.x, -sz.y), Vector2(0.0, -sz.y), Vector2.ZERO, Vector2(-sz.x, 0.0)]:
		out.append(piv + (off as Vector2).rotated(rot))
	return out


## The book's unturned rect at `t` (its bottom-right corner at the pose's pivot); at t = 1 it is `rest`.
static func book_rect(screen: Vector2, t: float, rest: Rect2 = Rect2()) -> Rect2:
	var p: Dictionary = book_pose(screen, t, rest)
	var sz: Vector2 = p["size"]
	return Rect2((p["pivot"] as Vector2) - sz, sz)


## The tab `slot`'s rect (it spans above the screen's top edge): parked it hangs `PEEK` px into the screen, hovered `PEEK + HOVER_PULL`.
## The second tab overlaps the first. `t`, `avoid` are v1 arguments and are ignored: the tabs never move for a screen or an open book.
static func tab_rect(slot: int, screen: Vector2, _t: float = 0.0, hover: bool = false, _avoid: Array[Rect2] = []) -> Rect2:
	var n: int = TABS.size()
	var x: float = screen.x - RIGHT_MARGIN - TAB_W - float(n - 1 - slot) * (TAB_W - TAB_OVERLAP)
	var hang: float = PEEK + (HOVER_PULL if hover else 0.0)
	return Rect2(Vector2(x, hang - TAB_SIZE.y), TAB_SIZE)


## The part of tab `slot` that shows on screen: what the dock takes of the top bar.
static func visible_rect(slot: int, screen: Vector2, hover: bool = false) -> Rect2:
	return tab_rect(slot, screen, 0.0, hover).intersection(Rect2(Vector2.ZERO, screen))


## The rect both parked tabs take on screen together.
static func dock_rect(screen: Vector2) -> Rect2:
	return visible_rect(0, screen).merge(visible_rect(TABS.size() - 1, screen))


## v1 compatibility: the tab stays where it is parked while its book is open (the book drops from the corner instead).
static func tab_riding(slot: int, screen: Vector2, _book_x: float = 0.0, _avoid: Array[Rect2] = []) -> Rect2:
	return tab_rect(slot, screen)


## v1 compatibility: the stack no longer moves for HUD panels.
static func stack_top(_screen: Vector2, _avoid: Array[Rect2] = []) -> float:
	return 0.0


## v1 compatibility: the dock always fits (it keeps to the empty top right).
static func fits(_screen: Vector2, _avoid: Array[Rect2]) -> bool:
	return true


## v1 compatibility: no strip is kept free any more.
static func reserve_px() -> float:
	return 0.0
