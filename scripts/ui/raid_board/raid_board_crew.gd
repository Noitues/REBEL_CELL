class_name RaidBoardCrew
extends GridContainer
## The crew at the lower left, as the photos they are on the city: on each a sticker with what they are, and one with the site they hold. Before a raid one is
## picked here and set down on a site, unless a raid before binds them to theirs. Who holds the site that is raided lies on top, who has a post elsewhere has turned away, who was taken is crossed out.

## `sign` was picked, to be put on a site.
signal picked(sign: String)
## `sign` was pressed, who is bound to their post (`data["bound"]`: {sign: why}): they cannot be picked.
signal stays(sign: String)

const PHOTO := Vector2(84, 100)
const COLUMNS := 2
const GAP := 6
const FRAME := 5.0
const FOOT := 28.0
## The name keeps so far off the edges of the photo (px).
const NAME_AIR := 3.0
## The stickers, soft squares on a light ground: half their side, and where their middles are from the photo's corners.
const STICKER := 12.0
const STICKER_AT := Vector2(9, 9)
const STICKER_RIM := 2.5
const STICKER_ROUND := 5.0
## Of its class a sticker has so much colour, the rest is paper.
const STICKER_TONE := 0.6
## How askew a photo lies, one after another, and how far who has turned away leans and is down (degrees, px, share of the light).
const TILTS: Array[float] = [-2.0, 1.4, 1.8, -1.2]
const AWAY_TILT := 7.0
const AWAY_LIGHT := 0.6
## Who is picked, or pointed at, comes up so far (px).
const LIFT := 5.0
const SHADE := Vector2(3, 5)
## The prints are dark: they are held against so much light, as on the city.
const PRINT_LIGHT := 1.25

enum Is { FREE, HERE, AWAY, DOWN }

var look: RaidBoardLookData
var rows: Dictionary = {}  # sign -> Button
var _held := ""


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Crew"
	columns = COLUMNS
	add_theme_constant_override("h_separation", GAP)
	add_theme_constant_override("v_separation", GAP)


func open(model: RaidBoardModel) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	rows.clear()
	for q: Dictionary in model.data["crew"]:
		var b := Button.new()
		b.name = "Crew_" + String(q["sign"])
		b.accessibility_name = q["sign"]
		b.flat = true
		b.custom_minimum_size = PHOTO
		for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		b.set_meta("tilt", TILTS[rows.size() % TILTS.size()])
		b.set_meta("bound", bound(model, q["sign"]) != "")
		b.pressed.connect(func() -> void: (stays if b.get_meta("bound") else picked).emit(q["sign"]))
		b.draw.connect(_draw_photo.bind(b, q))
		rows[q["sign"]] = b
		add_child(b)


## What it covers: `COLUMNS` photos side by side.
func covers() -> Vector2:
	var lines := ceili(rows.size() / float(COLUMNS))
	return Vector2(COLUMNS * PHOTO.x + (COLUMNS - 1) * GAP, lines * PHOTO.y + maxi(0, lines - 1) * GAP)


## Who holds what in frame `f`, and who is in hand.
func show_frame(model: RaidBoardModel, f: Dictionary, held: String = "") -> void:
	_held = held
	for sign: String in rows:
		var b: Button = rows[sign]
		var site := -1
		for q: Array in f["posts"]:
			if q[0] == sign:
				site = int(q[1])
		b.disabled = f["phase"] != "crew" and not (b.get_meta("bound") and f["phase"] == "plan")  # who is bound says so at START too
		b.set_meta("kind", model.data["sites"][site]["kind"] if site >= 0 else "")
		b.set_meta("is", stands(model, f, sign, site))
		b.set_meta("awaited", awaited(model, f, sign, site, held))
		b.queue_redraw()


## Why `sign` can go to no other post; "" when they can.
static func bound(model: RaidBoardModel, sign: String) -> String:
	return (model.data.get("bound", {}) as Dictionary).get(sign, "")


## Whether the board waits for `sign` to be put on a post: until then there is no START and no card to take. They carry the sign of a choice, as the
## cards do at START; not while somebody is in hand.
static func awaited(model: RaidBoardModel, f: Dictionary, sign: String, site: int, held: String) -> bool:
	return f["phase"] == "crew" and site < 0 and held == "" and bound(model, sign) == ""


## How `sign` stands to this raid in frame `f`, posted at site `site` (-1: nowhere).
static func stands(model: RaidBoardModel, f: Dictionary, sign: String, site: int) -> Is:
	var result: Dictionary = f["result"]
	if not result.is_empty():
		for q: Dictionary in result.get("people", []):
			if q["who"] == sign and q["gone"]:
				return Is.DOWN
		if result["who"] == sign and (result["gone"] or result["stayed"]):
			return Is.DOWN
	if site < 0:
		return Is.FREE
	for g: Dictionary in model.data["targets"]:
		if g["name"] == model.data["sites"][site]["name"]:
			return Is.HERE
	return Is.FREE if f["phase"] == "crew" and bound(model, sign) == "" else Is.AWAY  # until the posts are settled everybody else may still be sent somewhere else


## How large the name `sign` is written (px): as all are, or as large as it is whole on the foot of the photo.
static func name_px(sign: String) -> int:
	var px := UiTheme.font_px(UiTheme.LABEL)
	while px > 1 and Palette.hand().get_string_size(sign, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > PHOTO.x - FRAME * 2.0 - NAME_AIR * 2.0:
		px -= 1
	return px


func _draw_photo(b: Button, q: Dictionary) -> void:
	var kind := String(b.get_meta("kind", ""))
	var state: Is = b.get_meta("is", Is.FREE)
	var up: bool = _held == q["sign"] or b.is_hovered() and not b.disabled and not b.get_meta("bound")
	var tilt: float = b.get_meta("tilt", 0.0)
	if state == Is.AWAY:
		tilt = AWAY_TILT * (1.0 if tilt > 0.0 else -1.0)
	var light := AWAY_LIGHT if state in [Is.AWAY, Is.DOWN] else 1.0
	var middle := PHOTO * 0.5 - Vector2(0, LIFT if up else 0.0)
	b.draw_set_transform(middle, deg_to_rad(0.0 if up else tilt), Vector2.ONE * (0.92 if state == Is.AWAY else 1.0))
	var all := Rect2(-PHOTO * 0.5, PHOTO).grow_individual(-FRAME, -FRAME, -FRAME, -FRAME)
	b.draw_rect(Rect2(all.position + SHADE * (2.0 if up else 1.0), all.size), Color(Palette.VINYL_EXTRUDE, 0.6))
	b.draw_rect(all, Palette.PAPER.darkened(1.0 - light))
	var pic := Rect2(all.position + Vector2.ONE * 4.0, Vector2(all.size.x - 8.0, all.size.y - FOOT))
	face(b, pic, String(q["cls"]), String(q["sign"]), light)
	var px := name_px(q["sign"])
	b.draw_string(Palette.hand(), Vector2(all.position.x, all.end.y - 4.5), q["sign"], HORIZONTAL_ALIGNMENT_CENTER, all.size.x, px, Palette.INK)
	if state == Is.DOWN:
		PencilSet.show_on(b, PencilSet.cross_strokes(Rect2(pic.position + middle, pic.size)), GreasePencilMark.Ink.THREAT, 7)
		return
	PencilSet.show_on(b, [], GreasePencilMark.Ink.THREAT)
	var tone: Color = Palette.class_accent(look.beacon_hue.get(StringName(q["cls"]), &""))
	_sticker(b, all.position + STICKER_AT, Palette.STICKER_DIE_CUT.lerp(tone.lightened(0.25), STICKER_TONE))
	RaidBoardGlyphs.solid(b, String(q["cls"]), all.position + STICKER_AT, STICKER * 0.68, Palette.VINYL_INK)
	if kind != "":
		var at := Vector2(all.end.x - STICKER_AT.x, all.position.y + STICKER_AT.y)
		_sticker(b, at, look.border if state == Is.HERE else Palette.PAPER)
		RaidBoardGlyphs.site(b, kind, at, STICKER * 0.62, Palette.VINYL_INK)
	elif b.get_meta("awaited", false):
		ChoiceMark.draw(b, Vector2(all.end.x - STICKER_AT.x, all.position.y + STICKER_AT.y), RaidBoardCard.MARK_K)


func _sticker(b: Button, at: Vector2, tone: Color) -> void:
	b.draw_colored_polygon(_soft(at + Vector2(0, 1.5), STICKER), Color(Palette.VINYL_EXTRUDE, 0.6))
	b.draw_colored_polygon(_soft(at, STICKER), Palette.STICKER_DIE_CUT)
	b.draw_colored_polygon(_soft(at, STICKER - STICKER_RIM), tone)


## A square with round corners, `half` its side.
static func _soft(at: Vector2, half: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		for k in 5:
			out.append(at + Vector2.ONE.rotated(TAU * i / 4.0) * (half - STICKER_ROUND) + Vector2.RIGHT.rotated(TAU * i / 4.0 + PI * 0.5 * k / 4.0) * STICKER_ROUND)
	return out


## The face of `sign`, a `cls`, into `pic`: the photo everybody has of them (PersonFace).
static func face(ci: CanvasItem, pic: Rect2, cls: String, sign: String, light: float) -> void:
	var at := PersonFace.photo(StringName(cls), sign)
	if at == null:
		return
	var region := PortraitBust.square_region(at.region)
	region.size.y = minf(region.size.y, region.size.x * pic.size.y / pic.size.x)
	ci.draw_texture_rect_region(at.atlas, pic, region, Color(light * PRINT_LIGHT, light * PRINT_LIGHT, light * PRINT_LIGHT))
