class_name BHqDamageLook
extends Resource
## Campaign B HQ integrity art (ART_CANDIDATES 3.6, "damage shown to the place"): the look BHqIntegrityArt draws the
## Cell's den with as integrity falls. View-side only, like DefaceLook: read-only content at
## `content/config/b_hq_damage_look.tres`; a view never writes it. The place is the round 42 HQ room (art-pass
## `docs/concepts/round42_hq_room/hq_room.png`, cropped to the NEVER SLEEP neon, the bulb and the rain window:
## `assets/b_hq/hq_room_place.jpg`); every damage mark is drawn over it in the steps below. Positions are shares of the
## art's rect (0..1), so the marks stay on the picture at any size.

const PATH := "res://content/config/b_hq_damage_look.tres"

@export_group("Stages")
## Integrity share (hp / max) at or under which each damage stage starts, highest first: stage n (1-based) is on when
## the share is <= stage_shares[n - 1]. Stage 0 = intact. Every stage keeps the marks of the stages before it.
@export var stage_shares: PackedFloat32Array = PackedFloat32Array()

@export_group("Place")
## The place picture (an existing asset; the stand-in front is drawn when it is missing).
@export var picture_path: String = ""
## Where the neon sign, its second word (the letters that die first), the bulb and the window sit on the picture.
@export var neon_rect: Rect2 = Rect2()
@export var neon_dead_rect: Rect2 = Rect2()
@export var bulb_at: Vector2 = Vector2.ZERO
@export var window_rect: Rect2 = Rect2()

@export_group("Marks")
## Stage 1+: cracks on the glass, star breaks at these points (one more per stage, from the first), arms and reach.
@export var crack_points: PackedVector2Array = PackedVector2Array()
@export var crack_arms: int = 6
@export var crack_reach: float = 0.12
@export var crack_px: float = 1.0
@export var crack_color: Color = Palette.NO_TINT
## Stage 2+: the neon's second word goes dark, sparks at the dead letters and the bulb.
@export var dead_neon: Color = Palette.NO_TINT
@export var spark_color: Color = Palette.NO_TINT
@export var spark_rays: int = 7
@export var spark_reach: float = 0.05
@export var spark_px: float = 1.5
## Stage 3+: tape crossed over the broken panes (pane rects, one more per stage from the third), the tape's width
## (share of the art's height); scorch rings at these points (radius share of the height).
@export var tape_panes: Array[Rect2] = []
@export var tape_share: float = 0.07
@export var tape_color: Color = Palette.NO_TINT
@export var scorch_points: PackedVector2Array = PackedVector2Array()
@export var scorch_share: float = 0.22
@export var scorch_color: Color = Palette.NO_TINT
@export var scorch_rings: int = 5
## Stage 4: the lights die (the whole place dims, the neon goes out, the bulb is dead).
@export var dark_color: Color = Palette.NO_TINT
@export var bulb_dead: Color = Palette.NO_TINT
@export var bulb_share: float = 0.05
## The pencil tally of the stages fallen (grease pencil, threat red): where it starts, the gap between strokes and its
## height (shares of the art's rect); the fifth stroke strikes the four.
@export var tally_at: Vector2 = Vector2.ZERO
@export var tally_gap: float = 0.035
@export var tally_height: float = 0.2
## The frame round the art.
@export var frame_px: float = 2.0

static var _shared: BHqDamageLook = null


## The shared look (loaded once).
static func shared() -> BHqDamageLook:
	if _shared == null:
		_shared = load(PATH) as BHqDamageLook
	return _shared


## The damage stage of integrity `hp` of `hp_max` (0 = intact .. stage_count()). Never goes down as hp falls.
func stage_of(hp: int, hp_max: int) -> int:
	var share: float = clampf(float(hp) / float(maxi(1, hp_max)), 0.0, 1.0)
	var n: int = 0
	for t in stage_shares:
		if share <= t:
			n += 1
	return n


## The number of damage stages after intact.
func stage_count() -> int:
	return stage_shares.size()
