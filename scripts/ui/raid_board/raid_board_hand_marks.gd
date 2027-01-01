class_name RaidBoardHandMarks
extends RefCounted
## How a piece in hand looks, and one that can still be taken off: drawing only, in px. RaidBoardPlacing says what is where.

## The shadow of a bar in hand lies so far off (shares of its length), its tilt (radians).
const SHADOW := Vector2(0.06, 0.2)
const TILT := -0.1
## How long the edges of a raised corner of a bar are (shares of its length) at a curl of 1, and the white edge round a bar (px).
const FOLD := 1.5
const EDGE := 5.0


## Roadblock in hand at `at`, `lift` (0 down to 1) over the street.
static func bar(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, stripes: int, color: Color, lift: float, k: float) -> void:
	var way := dir.rotated(TILT * lift)
	var a := way.orthogonal() * length * 0.5
	var t := way * length * RaidBoardWallMarks.DEEP
	var under := at + SHADOW * length * lift
	ci.draw_colored_polygon(PackedVector2Array([under - a - t, under + a - t, under + a + t, under - a + t]), Color(Palette.VINYL_EXTRUDE, 0.6))
	RaidBoardWallMarks.bar(ci, at, way, length, stripes, stripes, color, k)


## A raised corner smaller than this (px) is not drawn: it would have no area.
const SEEN := 1.0


## The raised corner of a roadblock that lies at `at` across a street along `dir`: `curl` (0 to 1) of it stands up.
static func fold(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, curl: float, k: float) -> void:
	var far := length * FOLD * curl
	if far < SEEN:
		return
	var along := dir.orthogonal()
	if along.x < 0.0:
		along = -along
	var down := dir if dir.y >= 0.0 else -dir
	var tip := at + along * (length * 0.5 + EDGE * k * 0.5) + down * (length * RaidBoardWallMarks.DEEP + EDGE * k * 0.5)
	var a := tip - along * far
	var b := tip - down * far
	ci.draw_colored_polygon(PackedVector2Array([tip + along * k, a, b]), Palette.VINYL_EXTRUDE)
	var over := a + b - tip
	ci.draw_colored_polygon(PackedVector2Array([over, a, b]), Palette.PAPER_ALT.darkened(0.3))
	ci.draw_line(a, b, Palette.STICKER_DIE_CUT, 1.5 * k, true)
