class_name BMapSiteBadge
extends Control
## Critic loop r1 (city item 1, screens_b107 advance_choice.png): one site of the Campaign B map drawn as the plate's
## round enamel badge on a stalk. A navy disc holds the site kind's pictogram (the glyph atlas). Its ring shows the
## state: locked is a dark ring and a dimmed pictogram with a small padlock; open is an amber ring; claimed is a lime
## ring with a tick; taken is corp red. A tier chip ("T2") hangs under the disc unless `collapsed`. Our HQ is the
## pink hexagon with the white heart (raid_a_review_route "END . HQ") and an "OUR HQ" chip. The stalk is drawn by the
## site layer (it starts at the building). `declutter` lays every badge without collisions (pure, deterministic). Hover
## grows the badge (`HOVER_SCALE`). View only: BMapView sets the fields (Call Down) and reads no game state from here.

## Our HQ's badge id (BMapView's "_home").
const HOME := "_home"
## States (BCampaignSession.site_state words).
const ST_LOCKED := "locked"
const ST_OPEN := "open"
const ST_CLAIMED := "claimed"
const ST_TAKEN := "taken"
## Tokens (canvas px at the 1280 x 720 base; art re-values them here).
const DISC_R := 20.0
const DISC_R_COLLAPSED := 15.0
const RING_W := 3.5
const RIM_W := 1.5
const GLYPH_BOX := 22.0
const GLYPH_BOX_COLLAPSED := 16.0
const LOCK_BOX := 12.0
const CHIP_PX := UiTheme.CAPTION
const CHIP_PAD := Vector2(5, 1)
const CHIP_GAP := 2.0
const HOVER_SCALE := 1.15
## Hover: a halo ring this far outside the rim, this wide, in the state ink.
const HOT_GAP := 3.0
const HOT_W := 3.0
const ARC_POINTS := 40
const LOCKED_GLYPH := Color(Palette.TEXT_LO, 0.85)
const TICK: Array[Vector2] = [Vector2(-0.4, 0.0), Vector2(-0.1, 0.32), Vector2(0.45, -0.38)]
const HEX_SIDES := 6
const HEART_POINTS := 20
const HEART_UNITS := 16.0
## Declutter: the stalk's rest length (px from the building to the disc's centre), the nudge step and the most it grows.
const STEM_REST := 34.0
const STEM_STEP := 8.0
const STEM_MAX := 74.0
## The site kind (BCampaignSession asset keys) -> its pictogram (glyph atlas name); the Corp HQ (kind null) the stamp.
const GLYPH_OF := {"TURRET": &"fw_tracer", "RELAY": &"fw_shunt", "NODE": &"hub_hive_core", "SPAWNER": &"hub_swarm_core",
	"CACHE": &"fw_skimmer", "FIREWALL": &"slice_defrag"}
const GLYPH_CORP := &"hub_compliance_lock"
const GLYPH_LOCK := &"state_locked"

var site_id: String = ""
var kind: String = ""
var state: String = ST_LOCKED
var tier: int = 0
## The chip under the disc ("T2"; our HQ "OUR HQ  20/20"); hidden when collapsed.
var chip: String = ""
var collapsed: bool = false
var hot: bool = false:
	set(v):
		hot = v
		_fit()
var _glyph: GlyphIcon = null
var _lock: GlyphIcon = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Fills the badge (Call Down from BMapView): the site, its kind, state, tier and chip words, and whether it is collapsed.
func setup(p_id: String, p_kind: String, p_state: String, p_tier: int, p_chip: String, p_collapsed: bool) -> void:
	site_id = p_id
	name = "SiteBadge_" + p_id
	kind = p_kind
	state = p_state
	tier = p_tier
	chip = p_chip
	collapsed = p_collapsed
	if _glyph == null and p_id != HOME:
		_glyph = GlyphIcon.new()
		add_child(_glyph)
	if _glyph != null:
		_glyph.glyph = glyph_of(p_kind)
		_glyph.fill = LOCKED_GLYPH if p_state == ST_LOCKED else Palette.GLYPH_FILL
	if p_state == ST_LOCKED and p_id != HOME and _lock == null:
		_lock = GlyphIcon.make(GLYPH_LOCK, LOCK_BOX)
		add_child(_lock)
	_fit()


## The pictogram of site kind `k` ("" = the Corp HQ's stamp).
static func glyph_of(k: String) -> StringName:
	return GLYPH_OF.get(k, GLYPH_CORP)


## The disc's radius for a badge (collapsed or not), before hover.
static func radius(p_collapsed: bool) -> float:
	return DISC_R_COLLAPSED if p_collapsed else DISC_R


## The chip's size for words `t` at the chip px.
static func chip_size(t: String) -> Vector2:
	if t == "":
		return Vector2.ZERO
	var f: Font = Palette.display()
	return Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(CHIP_PX)).x, f.get_ascent(UiTheme.font_px(CHIP_PX))) + CHIP_PAD * 2.0


## The screen box a badge takes with its disc's centre at the origin (disc, and the chip under it when shown).
static func footprint(p_collapsed: bool, p_chip: String) -> Rect2:
	var r: float = radius(p_collapsed)
	var box := Rect2(Vector2(-r, -r), Vector2(r, r) * 2.0)
	if not p_collapsed and p_chip != "":
		var cs: Vector2 = chip_size(p_chip)
		box = box.merge(Rect2(Vector2(-cs.x * 0.5, r + CHIP_GAP), cs))
	return box


## Deterministic declutter (critic r0 city 2): `anchors` maps site id -> the building's screen point, `chips` id -> chip
## words. In id order (IdSort) each badge stands STEM_REST above its building; while its box hits a badge laid before it
## the stalk grows by STEM_STEP up to STEM_MAX; still hitting, the badge collapses (no chip, smaller disc) and tries
## again; still hitting, it keeps the collapsed rest place. Returns id -> {c: the disc's centre, collapsed}.
static func declutter(anchors: Dictionary, chips: Dictionary) -> Dictionary:
	var ids: Array = anchors.keys()
	IdSort.sort_ids(ids)
	var placed: Array[Rect2] = []
	var out: Dictionary = {}
	for id in ids:
		var a: Vector2 = anchors[id]
		var done: bool = false
		for col in [false, true]:
			var fp: Rect2 = footprint(col, String(chips.get(id, "")))
			var lift: float = STEM_REST
			while lift <= STEM_MAX:
				var box := Rect2(fp.position + a - Vector2(0.0, lift), fp.size)
				if not _hits(box, placed):
					out[id] = {"c": a - Vector2(0.0, lift), "collapsed": col}
					placed.append(box)
					done = true
					break
				lift += STEM_STEP
			if done:
				break
		if not done:
			var fp2: Rect2 = footprint(true, "")
			out[id] = {"c": a - Vector2(0.0, STEM_REST), "collapsed": true}
			placed.append(Rect2(fp2.position + a - Vector2(0.0, STEM_REST), fp2.size))
	return out


static func _hits(box: Rect2, placed: Array[Rect2]) -> bool:
	for r in placed:
		if box.intersects(r):
			return true
	return false


## The ring's ink for state `st`.
static func ring_ink(st: String) -> Color:
	match st:
		ST_OPEN:
			return Palette.CRT_AMBER
		ST_CLAIMED:
			return Palette.CELL_ACID
		ST_TAKEN:
			return Palette.PENCIL_THREAT
	return Palette.TEXT_LO


## The disc's radius drawn now (hover grows it).
func shown_radius() -> float:
	return radius(collapsed) * (HOVER_SCALE if hot else 1.0)


## The badge's box around its disc centre (this control is centred on the disc: position = centre - size / 2).
func _fit() -> void:
	var k: float = HOVER_SCALE if hot else 1.0
	var fp: Rect2 = footprint(collapsed, chip)
	var half: float = maxf(maxf(absf(fp.position.x), fp.end.x), maxf(absf(fp.position.y), fp.end.y)) * k
	size = Vector2(half, half) * 2.0
	pivot_offset = size * 0.5
	var gb: float = (GLYPH_BOX_COLLAPSED if collapsed else GLYPH_BOX) * k
	if _glyph != null:
		_glyph.box_px = gb
		_glyph.position = size * 0.5 - GlyphIcon.cell_size_for(gb) * 0.5
	if _lock != null:
		_lock.visible = state == ST_LOCKED
		var r: float = shown_radius()
		_lock.position = size * 0.5 + Vector2(r, r) * 0.62 - GlyphIcon.cell_size_for(LOCK_BOX) * 0.5
	queue_redraw()


## Puts the badge with its disc's centre at `c` (parent px).
func place_at(c: Vector2) -> void:
	position = c - size * 0.5


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = shown_radius()
	if hot and site_id != HOME:
		draw_arc(c, r + RIM_W + HOT_GAP + HOT_W * 0.5, 0.0, TAU, ARC_POINTS, Palette.INK, HOT_W + RIM_W * 2.0, true)
		draw_arc(c, r + RIM_W + HOT_GAP + HOT_W * 0.5, 0.0, TAU, ARC_POINTS, ring_ink(state), HOT_W, true)
	if site_id == HOME:
		draw_heart_badge(self, c, r)
	else:
		var ink: Color = ring_ink(state)
		draw_circle(c + Vector2(0.0, RIM_W * 1.5), r + RIM_W, Palette.SHADOW)
		draw_circle(c, r + RIM_W, Palette.INK)
		draw_circle(c, r, Palette.NET_BG_INNER)
		draw_arc(c, r - RING_W * 0.5, 0.0, TAU, ARC_POINTS, ink, RING_W, true)
		if state == ST_CLAIMED:
			var pts := PackedVector2Array()
			for t in TICK:
				pts.append(c + Vector2(r, r) * 0.55 + t * r * 0.6)
			draw_circle(c + Vector2(r, r) * 0.55, r * 0.36, Palette.INK)
			draw_polyline(pts, Palette.CELL_ACID, RING_W * 0.8)
	if collapsed or chip == "":
		return
	var f: Font = Palette.display()
	var px: int = UiTheme.font_px(CHIP_PX)
	var cs: Vector2 = chip_size(chip)
	var cr := Rect2(c + Vector2(-cs.x * 0.5, r + CHIP_GAP), cs)
	draw_rect(cr.grow(RIM_W), Palette.INK)
	draw_rect(cr, Palette.TEXT_HI if site_id == HOME else Palette.NET_BG_INNER)
	draw_string(f, Vector2(cr.position.x + CHIP_PAD.x, cr.end.y - CHIP_PAD.y - f.get_descent(px) * 0.5), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		Palette.INK if site_id == HOME else Palette.TEXT_HI)


## Our HQ's badge on canvas item `ci` at `c`, radius `r`: a pink hexagon with an ink rim and a white heart.
static func draw_heart_badge(ci: CanvasItem, c: Vector2, r: float) -> void:
	var hexa := PackedVector2Array()
	for k in HEX_SIDES:
		hexa.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(k) / HEX_SIDES) * r)
	for e in Geometry2D.offset_polygon(hexa, RIM_W * 1.5, Geometry2D.JOIN_ROUND):
		ci.draw_colored_polygon(e, Palette.INK)
	ci.draw_colored_polygon(hexa, Palette.CELL_PINK)
	var heart := PackedVector2Array()
	var u: float = r * 0.55 / HEART_UNITS
	for i in HEART_POINTS:
		var t: float = TAU * float(i) / float(HEART_POINTS)
		heart.append(c + Vector2(HEART_UNITS * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * u)
	ci.draw_colored_polygon(heart, Palette.TEXT_HI)
