class_name CityViewSigns
extends Control
## What is drawn over the city itself: the places, the light on those that can be taken, both HQs, their names, what the picked place gives.

const INKED := 3.0
const TIER := "TIER %d" # TR
const THEIR_HQ := "SOLACE HQ" # TR
const GIFTS := {"level": "LEVEL UP", "upgrade": "UPGRADE", "boss": "BOSS -1"} # TR

var stage: CityViewGround
var look: CityViewLookData
var model: CityViewModel
var moves: CityMoves
var picked := 0
## The place under the pointer (or nearest to a photo in the air), and the one a raid would come for.
var hot := 0
var hit := 0
## Where the signs of what the picked place gives stand from its coin.
var gives_at := Vector2.ZERO
## A photo is in the air.
var held := false
## HQ health as shown: a tenth that was bought is still in the air.
var health := 10


func _init(p_stage: CityViewGround, p_moves: CityMoves) -> void:
	stage = p_stage
	look = stage.look
	moves = p_moves
	name = "Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where place `id` is on the screen.
func px(id: int) -> Vector2:
	return stage.pixel(stage.at(id))


## The place at screen px `p` that can be taken, within `reach` px (0: none).
func free_at(p: Vector2, reach: float) -> int:
	return _nearest(model.places(), p, reach)


## Any other place at `p`.
func other_at(p: Vector2, reach: float) -> int:
	var rest := model.ours.duplicate()
	if not model.free.has(CityViewModel.THEIRS):
		rest.append(CityViewModel.THEIRS)
	return _nearest(rest, p, reach)


func _nearest(ids: Array[int], p: Vector2, reach: float) -> int:
	var best := 0
	var far := reach
	for id in ids:
		var d := px(id).distance_to(p)
		if d < far:
			far = d
			best = id
	return best


func _draw() -> void:
	if model == null:
		return
	_tower(px(CityViewModel.THEIRS), model.open)
	if not model.open:
		words(self, tr(THEIR_HQ), px(CityViewModel.THEIRS) + Vector2(20, -2), look.text_small, Palette.TEXT_LO)
	for id in model.places():
		_beam(px(id), moves.at("lamp%d" % id))
	for id in model.ours:
		if id != CityViewModel.HOME and px(id).y > look.heat_bar.end.y + 34.0:  # the Heat line stays clear
			_coin(id, px(id), look.coin_ours, Palette.CELL_ACID)
	_home(px(CityViewModel.HOME))
	for id in model.places():
		var c := px(id)
		if id != picked and id == hot:
			draw_arc(c, look.coin + 9.0, 0, TAU, 40, Palette.PENCIL_PLAN, 3.0, true)
		if id != CityViewModel.THEIRS:
			var back := picked != 0 and id != picked
			_coin(id, c, look.coin * (0.8 if back else 1.0), Palette.PENCIL_PLAN.darkened(0.35 if back and id != hot else 0.0))
		if held and id == hot and id != picked:  # the photo hides what is beside the coin
			words(self, tr(model.sites[id]["name"]), c + Vector2(0, -look.coin - 22.0), look.text_big, Palette.PENCIL_PLAN, true)
		elif picked == 0 or (id == hot and id != picked):
			_label(id, c)
	if hit != 0:  # what they would come for
		words(self, tr(model.sites[hit]["name"]), px(hit) + Vector2(look.coin_ours + 30.0, -10.0), look.text_name, Palette.TEXT_HI)
	for id in model.gone:  # it was ours: no power, no colour
		var c := px(id)
		if not model.free.has(id):
			_coin(id, c, look.coin_ours, Palette.DISABLED)
		draw_line(c + Vector2(-17, 14), c + Vector2(17, -14), Palette.VINYL_EXTRUDE, 8.0, true)
		draw_line(c + Vector2(-17, 14), c + Vector2(17, -14), Palette.PENCIL_THREAT, 4.5, true)
	if picked != 0:
		_gives(px(picked) + gives_at + look.gives_aside * moves.at("aside") * float(gives_at == look.gives_at))


## Finds the signs of the picked place a spot that hides no other place, with the camera where it stands now: under the coin, else
## left of it, else over its name.
func settle_gives() -> void:
	gives_at = look.gives_at
	if picked == 0:
		return
	var wide := (model.free[picked]["gives"] as Array).size() * look.gives_gap
	for at: Vector2 in [look.gives_at, Vector2(-look.coin - 24.0 - wide * 0.5, 0), Vector2(0, look.name_at.y - 62.0)]:
		var room := Rect2(px(picked) + at - Vector2(wide * 0.5, 22), Vector2(wide, 60))
		var free := room.position.x > 8.0 and room.position.y > 80.0
		for id: int in model.ours + model.places() + model.gone:
			free = free and (id == picked or not room.grow(look.coin_ours).has_point(px(id)))
		if free:
			gives_at = at
			return


## Name and tier of a place that can be taken.
func _label(id: int, c: Vector2) -> void:
	if id == CityViewModel.THEIRS:
		words(self, tr(THEIR_HQ), c + Vector2(look.coin + 8.0, 0), look.text_big, Palette.PENCIL_PLAN)
		return
	words(self, tr(model.sites[id]["name"]), c + Vector2(look.coin + 10.0, 2.0), look.text_name, Palette.TEXT_HI)
	words(self, tr(TIER) % int(model.free[id]["tier"]), c + Vector2(look.coin + 10.0, 18.0), look.text_small, Palette.PENCIL_PLAN)


## A disc with the place's sign.
func _coin(id: int, at: Vector2, r: float, fill: Color) -> void:
	draw_circle(at + Vector2(0, 3), r + INKED + 1.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(at, r + INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, r, fill, true, -1.0, true)
	RaidBoardGlyphs.site(self, model.sites[id]["kind"], at, r * 0.62, Palette.VINYL_INK)


## `text` in the display face with its dark edge, on canvas `ci`; `mid`: `at` is its middle.
static func words(ci: CanvasItem, text: String, at: Vector2, font_px: int, color: Color, mid: bool = false) -> void:
	var font := Palette.display()
	if mid:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x * 0.5
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, 7, Palette.VINYL_EXTRUDE)
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, color)


## What the picked place gives: a sign and a word each.
func _gives(at: Vector2) -> void:
	var gives: Array = model.free[picked]["gives"]
	at.x -= maxi(gives.size() - 2, 0) * 0.5 * look.gives_gap * moves.at("aside")  # never under the photo
	for i in gives.size():
		var share := moves.at("gift%d" % i)
		if share <= 0.0:
			continue
		var c := at + Vector2((i - (gives.size() - 1) * 0.5) * look.gives_gap, 10.0 * (1.0 - share))
		var kind := String(gives[i])
		draw_circle(c, 17.0 * lerpf(1.25, 1.0, share), Palette.VINYL_EXTRUDE, true, -1.0, true)
		var word := tr(String(GIFTS.get(kind, model.sites[picked].get("gives", ""))))
		words(self, word, c + Vector2(0, 32), look.text_small, Palette.PENCIL_THREAT if kind == "boss" else Palette.CELL_ACID, true)
		match kind:
			"place":
				RaidBoardGlyphs.site(self, model.sites[picked]["kind"], c, 10.0, Palette.CELL_ACID)
			"level":
				for y: float in [-3.0, 6.0]:
					draw_polyline(PackedVector2Array([c + Vector2(-8, y + 3), c + Vector2(0, y - 5), c + Vector2(8, y + 3)]), Palette.CELL_ACID, 4.0, true)
			"upgrade":
				draw_line(c + Vector2(0, -10), c + Vector2(0, 10), Palette.CELL_ACID, 5.0)
				draw_line(c + Vector2(-10, 0), c + Vector2(10, 0), Palette.CELL_ACID, 5.0)
			"boss":  # their tower, going down
				draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 11), c + Vector2(-7, -11), c + Vector2(0, -11), c + Vector2(3, 11)]), Palette.PENCIL_THREAT)
				draw_line(c + Vector2(9, -9), c + Vector2(9, 4), Palette.TEXT_HI, 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(4, 2), c + Vector2(14, 2), c + Vector2(9, 10)]), Palette.TEXT_HI)


## Our HQ: a pink house, its health as blocks under it.
func _home(at: Vector2) -> void:
	var gain := moves.at("gain")
	var r := look.coin_home
	if gain > 0.0:  # something arrived
		draw_arc(at, r + 8.0 + 26.0 * (1.0 - gain), 0, TAU, 48, Color(Palette.CELL_PINK, gain), 4.0, true)
	draw_circle(at + Vector2(0, 3), r + INKED + 1.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(at, r + INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, r, Palette.CELL_PINK, true, -1.0, true)
	RaidBoardGlyphs.site(self, "HQ", at, r * 0.62, Palette.VINYL_INK)
	var most := 10
	for i in most:
		var box := Rect2(at + Vector2((i - most * 0.5) * 7.0 + 1.0, r + 9.0), Vector2(5, 8))
		draw_rect(box.grow(2.0), Palette.VINYL_EXTRUDE)
		var full := i < health
		draw_rect(box, Palette.CELL_PINK.lerp(Palette.TEXT_HI, gain if i == health - 1 else 0.0) if full else Palette.VINYL_EXTRUDE)
		if not full:
			draw_rect(box, Palette.PENCIL_THREAT, false, 1.5)


## Their HQ: a dark tower with a red crown, larger and brighter when it can be stormed.
func _tower(at: Vector2, open: bool) -> void:
	var k := 1.0 if open else 0.8
	var body := PackedVector2Array([at + Vector2(-17, 6) * k, at + Vector2(-11, -66) * k, at + Vector2(11, -66) * k, at + Vector2(17, 6) * k])
	draw_colored_polygon(body, Palette.PENCIL_THREAT.darkened(0.9))
	draw_colored_polygon(PackedVector2Array([at + Vector2(2, 6) * k, at + Vector2(2, -66) * k, at + Vector2(11, -66) * k, at + Vector2(17, 6) * k]), Palette.PENCIL_THREAT.darkened(0.95))
	for i in 5:
		draw_line(at + Vector2(-11.0 - i, -58.0 + i * 12.0) * k, at + Vector2(-1.0, -58.0 + i * 12.0) * k, Color(Palette.PENCIL_THREAT, 0.85 if open else 0.45), 2.0)
	draw_polyline(body, Palette.VINYL_EXTRUDE, 2.0, true)
	draw_rect(Rect2(at + Vector2(-13, -72) * k, Vector2(26, 7) * k), Palette.PENCIL_THREAT)
	draw_line(at + Vector2(0, -72) * k, at + Vector2(0, -90) * k, Palette.PENCIL_THREAT, 2.0)


## The light a place stands in, from above: two hard bands.
func _beam(at: Vector2, strength: float) -> void:
	for q: Vector3 in [Vector3(40, 22, 0.2), Vector3(24, 12, 0.24)]:
		var c := Color(Palette.PENCIL_PLAN.lightened(0.45), q.z * strength)
		draw_polygon(PackedVector2Array([at + Vector2(-q.x, 0), at + Vector2(-q.y, -190), at + Vector2(q.y, -190), at + Vector2(q.x, 0)]), PackedColorArray([c, Color(c, 0.0), Color(c, 0.0), c]))
