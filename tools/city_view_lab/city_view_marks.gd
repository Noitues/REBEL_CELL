class_name CityViewMarks
extends Control
## Lab: what is drawn over the city itself: the sites, the light on those that can be taken, HQs, names.

const COIN := 20.0
const OURS := 12.0
const HQ := 17.0
const INKED := 3.0
## Room their tower needs above its foot (px).
const TOWER := 80.0
## Site ids of the two HQs in `districts.json`.
const HOME := 1
const THEIRS := 12

var stage: CityViewStage
var state: Dictionary = {}
## Where a raid would set out from (px), or nowhere.
var start := Vector2.INF


func _init(p_stage: CityViewStage) -> void:
	stage = p_stage
	name = "Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(p_state: Dictionary) -> void:
	state = p_state
	queue_redraw()


func _draw() -> void:
	if state.is_empty():
		return
	var picked := int(state.get("picked", 0))
	var foot := stage.pixel(stage.at(THEIRS))
	_tower(foot, bool(state.get("open", false)))
	if not state.get("open", false):
		_words("SOLACE HQ", foot + Vector2(20, -2), 13, Palette.TEXT_LO)
	for id: int in state["free"]:
		if state.get("beams", true):
			_beam(stage.pixel(stage.at(id)), id == picked)
	if state.has("hot"):
		draw_arc(stage.pixel(stage.at(int(state["hot"]))), COIN + 9.0, 0, TAU, 40, Palette.PENCIL_PLAN, 3.0, true)
	for id: int in state["ours"]:
		if id != HOME:
			_coin(id, stage.pixel(stage.at(id)), OURS, Palette.CELL_ACID)
	_home(stage.pixel(stage.at(HOME)))
	if start != Vector2.INF:
		RaidBoardGlyphs.unit(self, "TROOPER", start, 15.0, Palette.PENCIL_THREAT)
	for id: int in state["free"]:
		if id == THEIRS:
			_words("SOLACE HQ", stage.pixel(stage.at(id)) + Vector2(COIN + 8.0, 0), 22, Palette.PENCIL_PLAN)
			continue
		if picked != 0 and id != picked:
			_coin(id, stage.pixel(stage.at(id)), COIN * 0.8, Palette.PENCIL_PLAN.darkened(0.35))
		else:
			_coin(id, stage.pixel(stage.at(id)), COIN, Palette.PENCIL_PLAN)
		if picked == 0 or state.get("names", false):
			_name(id, stage.pixel(stage.at(id)) + Vector2(COIN + 10.0, 2.0))
			_words("TIER %d" % int(state["free"][id]), stage.pixel(stage.at(id)) + Vector2(COIN + 10.0, 18.0), 13, Palette.PENCIL_PLAN)
	for id: int in state.get("marked", []):  # the site they will come for
		_name(id, stage.pixel(stage.at(id)) + Vector2(OURS + 30.0, -10.0))
	for id: int in state.get("gone", []):  # it was ours: no power, no colour
		_coin(id, stage.pixel(stage.at(id)), OURS, Palette.DISABLED)
		var c := stage.pixel(stage.at(id))
		draw_line(c + Vector2(-17, 14), c + Vector2(17, -14), Palette.VINYL_EXTRUDE, 8.0, true)
		draw_line(c + Vector2(-17, 14), c + Vector2(17, -14), Palette.PENCIL_THREAT, 4.5, true)
	if picked != 0:
		if state.has("gives_at"):
			_gives(picked, stage.pixel(stage.at(picked)) + (state["gives_at"] as Vector2))


## A disc with the site's glyph.
func _coin(id: int, at: Vector2, r: float, fill: Color) -> void:
	draw_circle(at + Vector2(0, 3), r + INKED + 1.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(at, r + INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, r, fill, true, -1.0, true)
	RaidBoardGlyphs.site(self, stage.site(id)["kind"], at, r * 0.62, Palette.VINYL_INK)


func _name(id: int, at: Vector2) -> void:
	_words(stage.site(id)["name"], at, 17, Palette.TEXT_HI)


func _words(text: String, at: Vector2, px: int, color: Color) -> void:
	draw_string_outline(Palette.display(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Palette.VINYL_EXTRUDE)
	draw_string(Palette.display(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## What the picked site gives, as signs: the place's own power, a level for who goes, their boss weaker. Words on hover.
func _gives(id: int, at: Vector2) -> void:
	var font := Palette.display()
	draw_string_outline(font, at + Vector2(-66, 9), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 7, Palette.VINYL_EXTRUDE)
	draw_string(font, at + Vector2(-66, 9), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Palette.CELL_ACID)
	for i in 3:  # no frames: framed, they were taken for buttons
		var c := at + Vector2((i - 1) * 38.0 + 4.0, 0)
		draw_circle(c, 17.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
		if i == 0:
			RaidBoardGlyphs.site(self, stage.site(id)["kind"], c, 10.0, Palette.CELL_ACID)
		elif i == 1:
			for y: float in [-3.0, 6.0]:
				draw_polyline(PackedVector2Array([c + Vector2(-8, y + 3), c + Vector2(0, y - 5), c + Vector2(8, y + 3)]), Palette.CELL_ACID, 4.0, true)
		else:  # their tower, going down
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 11), c + Vector2(-7, -11), c + Vector2(0, -11), c + Vector2(3, 11)]), Palette.PENCIL_THREAT)
			draw_line(c + Vector2(9, -9), c + Vector2(9, 4), Palette.TEXT_HI, 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(4, 2), c + Vector2(14, 2), c + Vector2(9, 10)]), Palette.TEXT_HI)


## Our HQ: a pink house, its health as blocks under it.
func _home(at: Vector2) -> void:
	draw_circle(at + Vector2(0, 3), HQ + INKED + 1.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(at, HQ + INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, HQ, Palette.CELL_PINK, true, -1.0, true)
	RaidBoardGlyphs.site(self, "HQ", at, HQ * 0.62, Palette.VINYL_INK)
	var most := 10  # a tenth of its health each
	for i in most:
		var box := Rect2(at + Vector2((i - most * 0.5) * 7.0 + 1.0, HQ + 9.0), Vector2(5, 8))
		draw_rect(box.grow(2.0), Palette.VINYL_EXTRUDE)
		draw_rect(box, Palette.CELL_PINK if i < int(state.get("hq", most)) else Palette.VINYL_EXTRUDE)
		if i >= int(state.get("hq", most)):
			draw_rect(box, Palette.PENCIL_THREAT, false, 1.5)


## Their HQ: a dark tower with a red crown; a gate stands open in it when it can be stormed.
func _tower(at: Vector2, open: bool) -> void:
	var k := 1.0 if open else 0.8
	var body := PackedVector2Array([at + Vector2(-17, 6) * k, at + Vector2(-11, -66) * k, at + Vector2(11, -66) * k, at + Vector2(17, 6) * k])
	draw_colored_polygon(body, Color("#1b0b12"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(2, 6) * k, at + Vector2(2, -66) * k, at + Vector2(11, -66) * k, at + Vector2(17, 6) * k]), Color("#0e060b"))
	for i in 5:
		draw_line(at + Vector2(-11.0 - i, -58.0 + i * 12.0) * k, at + Vector2(-1.0, -58.0 + i * 12.0) * k, Color(Palette.PENCIL_THREAT, 0.85 if open else 0.45), 2.0)
	draw_polyline(body, Palette.VINYL_EXTRUDE, 2.0, true)
	draw_rect(Rect2(at + Vector2(-13, -72) * k, Vector2(26, 7) * k), Palette.PENCIL_THREAT)
	draw_line(at + Vector2(0, -72) * k, at + Vector2(0, -90) * k, Palette.PENCIL_THREAT, 2.0)


## The light a place stands in, from above: two hard bands.
func _beam(at: Vector2, strong: bool) -> void:
	for q: Vector3 in [Vector3(40, 22, 0.2), Vector3(24, 12, 0.24)]:
		var c := Color(1.0, 0.93, 0.66, q.z * (1.6 if strong else 1.0))
		draw_polygon(PackedVector2Array([at + Vector2(-q.x, 0), at + Vector2(-q.y, -190), at + Vector2(q.y, -190), at + Vector2(q.x, 0)]), PackedColorArray([c, Color(c, 0.0), Color(c, 0.0), c]))
