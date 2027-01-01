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
const PEEK := 44.0
const HOVER_PULL := 6.0
const TAB_W := 112.0
const TAB_SIZE := Vector2(TAB_W, PEEK + HOVER_PULL)
## The second tab overlaps the first by this many px; the gap from the screen's right edge to the last tab's right edge.
const TAB_OVERLAP := 24.0
const RIGHT_MARGIN := 16.0
## Angled shoulders of the head (px cut off the free end's corners), the stem's inset from the head's sides.
const SHOULDER := 10.0
const STEM_INSET := 6.0
## The open book as a share of the screen height (its width follows `BOOK_ASPECT`, w / h), and its margin from the screen's right/bottom.
const BOOK_H_K := 0.78
const BOOK_ASPECT := 0.72
const BOOK_MARGIN := Vector2(27.0, 37.0)
## DOCK3: the thin marbled edge of the parked notebook that shows above the tabs (px; the tabs sit this much lower), the band of marble
## along the book's right edge, and the gap between the book's corner and the first tab.
const EDGE_PEEK := 6.0
## DOCK3: every size here is in the game's logical frame, 1280 x 720 (project viewport; 1920 x 1080 is that frame scaled 1.5x by the stretch).
## The parked dock sits entirely inside the HUD bar's height (`HudBar.BAND_HEIGHT` = 56): the marbled edge (EDGE_PEEK) plus the tab heads
## (PEEK) fill y 0..50, a hovered tab pulls out to y 56 (the bar's lower edge). It takes the bar's empty right end: the bar keeps
## `dock_reserve()` free there (`HudBar.dock_reserve`), so it covers none of the bar's content.
const TOP_INSET := 0.0
## The unit that turns a 1080p-authored pixel into a logical one (the tab art's small literals use it).
const UNIT := 0.5
const BOOK_PAD := 8.0
## DOCK3: the phases of the open as [start, end] in t (they overlap, so the motion never stops between them): the book drops from the
## corner, turns upright (the tabs turn with it), flips open (the cover swings over its spine).
const DROP_SPAN := Vector2(0.0, 0.5)
const TURN_SPAN := Vector2(0.25, 0.75)
const FLIP_SPAN := Vector2(0.6, 1.0)
## The notebook's turn while parked, in degrees (clockwise): sideways, its body up and to the right of the corner, off screen.
const PARK_ROT_DEG := 90.0
## The tab's look: key letter px, word px, the die-cut sticker's tilt and padding.
const KEY_PX := 30
const LABEL_PX := 13
const STICKER_TILT_DEG := -3.0
const STICKER_PAD := 4.0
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


## The open spread's rect when fully open (`t` = 1). The game passes its real opened rect instead.
static func book_rest(screen: Vector2) -> Rect2:
	var sz: Vector2 = book_size(screen)
	return Rect2(Vector2(screen.x - sz.x - BOOK_MARGIN.x, (screen.y - sz.y) * 0.5), sz)


## The phase progress of `t` over `span` (eased in and out; 0 before the span, 1 after it).
static func phase(t: float, span: Vector2) -> float:
	return ease_io((t - span.x) / (span.y - span.x))


## The fixed anchor: the point the parked notebook's bottom-right corner sits on: just left of the first tab, `EDGE_PEEK` below the top
## edge, so the book's right edge runs along the top of the screen over the tabs and its marbled strip shows above them.
static func anchor(screen: Vector2) -> Vector2:
	var span: float = TAB_W * float(TABS.size()) - TAB_OVERLAP * float(TABS.size() - 1)
	return Vector2(screen.x - RIGHT_MARGIN - span - BOOK_PAD, TOP_INSET + EDGE_PEEK)


## The cover's flip angle at `t`, radians 0 (closed) to PI (open).
static func flip_angle(t: float) -> float:
	return PI * phase(t, FLIP_SPAN)


## The notebook's pose at open progress `t` (0 = parked off screen at the corner, 1 = open and upright), for the closed book that ends
## upright in `rest` (default: the right half of `book_rest`). {"pivot": the book's bottom-right corner on screen, "rot": clockwise radians
## about it, "size": the book's size}. The book is drawn at pivot - size, rotated by `rot` about the pivot. It drops (the corner falls,
## phase 1) and turns upright (rot to 0, phase 2) while the tabs, fixed in its frame, turn with it; the flip (phase 3) is `flip_angle`.
static func book_pose(screen: Vector2, t: float, rest: Rect2 = Rect2()) -> Dictionary:
	var r: Rect2 = rest if rest.size.x > 0.0 else closed_rest(book_rest(screen))
	var a: Vector2 = anchor(screen)
	var drop: float = phase(t, DROP_SPAN)
	var turn: float = phase(t, TURN_SPAN)
	return {
		"pivot": Vector2(lerpf(a.x, r.end.x, turn), lerpf(a.y, r.end.y, drop)),
		"rot": deg_to_rad(PARK_ROT_DEG) * (1.0 - turn),
		"size": r.size,
	}


## The closed book's upright rect for an open spread `spread`: its right half (the spine is the spread's centre line).
static func closed_rest(spread: Rect2) -> Rect2:
	return Rect2(spread.position + Vector2(spread.size.x * 0.5, 0.0), Vector2(spread.size.x * 0.5, spread.size.y))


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
	return Rect2(Vector2(x, TOP_INSET + EDGE_PEEK + hang - TAB_SIZE.y), TAB_SIZE)


## The part of tab `slot` that shows on screen: what the dock takes of the top bar.
static func visible_rect(slot: int, screen: Vector2, hover: bool = false) -> Rect2:
	return tab_rect(slot, screen, 0.0, hover).intersection(Rect2(Vector2(0.0, TOP_INSET), screen - Vector2(0.0, TOP_INSET)))


## The rect both parked tabs take on screen together.
static func dock_rect(screen: Vector2) -> Rect2:
	return visible_rect(0, screen).merge(visible_rect(TABS.size() - 1, screen))


## The marbled edge strip of the parked book on screen (above the tabs, along the bar's lower edge to the screen's right end).
static func edge_rect(screen: Vector2) -> Rect2:
	var x: float = anchor(screen).x
	return Rect2(Vector2(x, TOP_INSET), Vector2(screen.x - x, EDGE_PEEK))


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


## The width at the bar's right end the dock takes (the tab pair, the screen margin and the book's pad): what `HudBar.dock_reserve` keeps free.
static func dock_reserve() -> float:
	return TAB_W * float(TABS.size()) - TAB_OVERLAP * float(TABS.size() - 1) + RIGHT_MARGIN + BOOK_PAD
