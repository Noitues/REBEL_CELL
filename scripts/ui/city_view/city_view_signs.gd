class_name CityViewSigns
extends Control
## What is drawn over the city itself: the places, the light on those that can be taken, both HQs, their names, what the picked place gives.

## Where a place is drawn that lies behind the eye, down in the street: off the screen.
const BEHIND := Vector2.ONE * -1e4
const INKED := 3.0
const TIER := "TIER %d"
const THEIR_HQ := "SOLACE HQ"
const LOST := "LOST"
## Under the name of an open place that a raid has taken from us.
const WAS_OURS := "WAS OURS"
const NOTE_GAP := 8.0
const GIFTS := {"level": "LEVEL UP", "upgrade": "UPGRADE", "boss": "BOSS LOSES"}

var stage: CityViewGround
var look: CityViewLookData
var model: CityViewModel
var moves: CityMoves
var picked := CityViewModel.NOWHERE
## The place under the pointer (or nearest to a photo in the air), and the one a raid would come for.
var hot := CityViewModel.NOWHERE
var hit := CityViewModel.NOWHERE
## The other places that raid wants, and those of them all whose name stands over the ring: their way comes from below.
var also: Array[int] = []
var over: Array[int] = []
## The place it is asked about whether its runner stays: its name stands there as long.
var asked := CityViewModel.NOWHERE
## The place without a lamp under the pointer (`CityViewModel.far`).
var hot_far := CityViewModel.NOWHERE
## Where the signs of what the picked place gives stand from its coin.
var gives_at := Vector2.ZERO
## The stickers over the hand, HQ and MARKET with the credits (px): no line is written under them.
var doors := Rect2()
## Our HQ's coin and health are left out: another group shows the house itself on its way (G2).
var hq_away := false
## The place whose name on its sticker is just peeling off.
var leaving := CityViewModel.NOWHERE
## Where the photo of who is locked at a place stands: place -> px. From where to where a locked photo's dashes go (empty: none).
var posts: Dictionary = {}
var why := PackedVector2Array()
## A photo is in the air.
var held := false
## Places that can be taken but are not shown yet (the first night lights them one after another).
var veiled: Array[int] = []
## Places whose lamp would go out by what is pointed at (MOVE IN): shown as they would be.
var loses: Array[int] = []:
	set(v):
		loses = v
		queue_redraw()
## HQ health as shown: a tenth that was bought is still in the air.
var health := 10
## Our HQ shows red now (`CityView._flicker`).
var home_red := false


func _init(p_stage: CityViewGround, p_moves: CityMoves) -> void:
	stage = p_stage
	look = stage.look
	moves = p_moves
	name = "Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where place `id` is on the screen.
func px(id: int) -> Vector2:
	var at := stage.pixel(stage.at(id))
	return at if at.is_finite() else BEHIND


## Where the disc of place `id` hangs: beside the foot of their tower when that can be taken, off our HQ while it burns, else on the place itself.
func spot(id: int) -> Vector2:
	return px(id) + (look.finale_at if id == CityViewModel.THEIRS and (model.finale() or id in far()) else look.home_lift if id == CityViewModel.HOME and hurt() else Vector2.ZERO)


## How large our HQ's disc is.
func _home_disc() -> float:
	return look.home_coin if hurt() else look.coin_home


## Our HQ is nearly down.
func hurt() -> bool:
	return health <= look.home_low


## Where every coin on the map hangs, whoever's it is (px).
func coins() -> Array[Vector2]:
	var out: Array[Vector2] = [spot(CityViewModel.HOME)]
	for id: int in model.places() + model.ours + model.gone + far():
		out.append(spot(id))
	return out


## What is written beside the coins, about (px).
func names() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id: int in model.places() + model.gone:
		var wide := Palette.display().get_string_size(String(model.sites[id]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x
		out.append(Rect2(spot(id) + Vector2(look.coin, -20.0), Vector2(wide + 14.0, 62.0 if model.was_ours(id) else 44.0)))
	return out


## All a raid would come for, as far as it is shown.
func wanted() -> Array[int]:
	var out: Array[int] = []
	if hit != CityViewModel.NOWHERE:
		out.append_array(also)
		out.append(hit)
	return out


## The foot of the middle of the name of place `id`, which they want: under the ring, or `above` it (px).
func name_foot(id: int, above: bool = false) -> Vector2:
	return spot(id) + (look.wanted_over if above else look.wanted_at + Vector2(0, look.wanted_home if id == CityViewModel.HOME else 0.0))


## Whether a way of the raid at hand comes into `r` (px).
func _raid_in(r: Rect2) -> bool:
	return model.raid_shows() and CityViewModel.wanted(model.raid).any(func(q: Dictionary) -> bool:
		return RaidLine.meets([PackedVector2Array(Array(q.get("way", PackedVector2Array())).map(func(p: Vector2) -> Vector2: return stage.pixel(p)))], r))


## The name that stands under place `id` (px).
func name_under(id: int) -> Rect2:
	var wide := Palette.display().get_string_size(String(model.sites[id]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x
	return Rect2(name_foot(id) - Vector2(wide * 0.5, look.text_name), Vector2(wide, look.text_name + 4.0))


## What no line may go over besides the coins: our HQ's health, and the picked place's name and what it gives (px).
func never_crossed() -> Array[Rect2]:
	var home := spot(CityViewModel.HOME)
	var bar := Vector2(10.0 * (look.home_bar.x + look.home_gap), look.home_bar.y)
	var out: Array[Rect2] = [Rect2(home + Vector2(-bar.x * 0.5, _home_disc() + 10.0), bar)]
	if picked != CityViewModel.NOWHERE:
		var wide := (model.free[picked]["gives"] as Array).size() * look.gives_gap
		out.append(Rect2(px(picked) + gives_at - Vector2(wide * 0.5, 22), Vector2(wide, 60)))
		out.append(Rect2(px(picked) + look.name_at + Vector2(-20, -8), Vector2(150, 34)))
	return out


## The place at screen px `p` that can be taken, within `reach` px (NOWHERE: none).
func free_at(p: Vector2, reach: float) -> int:
	return _nearest(model.places(), p, reach)


## Any other place at `p`.
func other_at(p: Vector2, reach: float) -> int:
	var rest := model.ours.duplicate()
	if not model.free.has(CityViewModel.THEIRS):
		rest.append(CityViewModel.THEIRS)
	return _nearest(rest, p, reach)


## The places that are open but too far for everybody, by id: none while a raid is at hand.
func far() -> Array[int]:
	return model.out_of_reach()


## The one of them at `p`.
func far_at(p: Vector2, reach: float) -> int:
	return _nearest(far(), p, reach)


func _nearest(ids: Array[int], p: Vector2, reach: float) -> int:
	var best := CityViewModel.NOWHERE
	var far := reach
	for id in ids:
		var d := minf(px(id).distance_to(p), spot(id).distance_to(p))
		if d < far:
			far = d
			best = id
	return best


func _draw() -> void:
	if model == null:
		return
	_border()
	if (not model.open or CityViewModel.THEIRS in far()) and picked == CityViewModel.NOWHERE:  # else a picked place's own name may stand there
		words(self, String(THEIR_HQ), px(CityViewModel.THEIRS) + Vector2(24, -2), look.text_big, Palette.TEXT_HI)
	for id in model.places():
		if id in loses:
			continue
		if id != CityViewModel.THEIRS:  # their tower is a light itself
			_beam(px(id), moves.at("lamp%d" % id) * _here(id))
	for id: int in posts:  # which place a photo belongs to
		draw_line(px(id), posts[id], Palette.VINYL_EXTRUDE, 9.0, true)
		draw_line(px(id), posts[id], Palette.STICKER_DIE_CUT, 4.0, true)
	for id in model.ours:
		if id != CityViewModel.HOME and px(id).y > look.heat_bar.end.y + 34.0:  # the Heat line stays clear
			_coin(id, px(id), look.coin_ours * (1.0 + (look.call_grows * moves.at("alarm") if id in wanted() else 0.0)), Palette.CELL_ACID)
	if not hq_away:
		_home(spot(CityViewModel.HOME), px(CityViewModel.HOME))
	for id in far():  # open, and nobody can go there from where they stand: quieter, and what is missing when it is pointed at
		_far(id, id == hot_far and picked == CityViewModel.NOWHERE)
	for id in model.places():
		var c := spot(id)
		if _here(id) <= 0.0:
			continue
		if id in loses:
			_coin(id, c, look.coin_ours, Palette.DISABLED)
			continue
		if id == CityViewModel.THEIRS:
			for r: float in [look.finale_light.x, look.finale_light.y]:
				draw_circle(px(id), r, Color(Palette.STICKER_SAFE, look.finale_light.z * _here(id)), true, -1.0, true)
		if id != picked and id == hot:
			draw_arc(c, (look.finale_coin if id == CityViewModel.THEIRS else look.coin) + 9.0, 0, TAU, 40, Palette.STICKER_SAFE, 3.0, true)
		var back := picked != CityViewModel.NOWHERE and id != picked
		if id in model.ours:  # it stays ours: the next site there is only a ring round our sign
			_next_ring(c, _here(id), back and id != hot)
		else:
			_coin(id, c, (look.finale_coin if id == CityViewModel.THEIRS else look.coin) * (0.8 if back else 1.0) * _here(id) * (1.0 + look.call_grows * moves.at("call%d" % id)), Palette.STICKER_SAFE.darkened(0.35 if back and id != hot else 0.0), look.free_edge)
		if held and id == hot and id != picked:  # the photo hides what is beside the coin
			words(self, String(model.sites[id]["name"]), c + Vector2(0, -look.coin - 22.0), look.text_big, Palette.STICKER_SAFE, true)
		elif (picked == CityViewModel.NOWHERE and id != leaving) or (id == hot and id != picked):
			if _here(id) >= 1.0:
				_label(id, c)
	for id in wanted():  # what they would come for
		if id != picked:
			words(self, String(model.sites[id]["name"]), name_foot(id, id in over), look.text_name, Palette.TEXT_HI, true)
	if asked != CityViewModel.NOWHERE and asked != hit:
		words(self, String(model.sites[asked]["name"]), px(asked) + look.wanted_at, look.text_name, Palette.TEXT_HI, true)
	for id in model.gone:  # it was ours: no power, no colour
		var c := px(id)
		if not model.can_take(id) or _here(id) <= 0.0:
			_coin(id, c, look.coin_ours, Palette.SIGN_RED.darkened(0.45))  # the view crosses it out in pencil
			if picked == CityViewModel.NOWHERE:
				var from := c + Vector2(look.coin_ours + 12.0, 0)
				var wide := name_under(id).size.x
				var left := _raid_in(Rect2(from - Vector2(0, look.text_name), Vector2(wide, look.text_name + 24.0)))  # where they start from there
				if left:
					from.x = c.x - look.coin_ours - 12.0 - wide
				words(self, String(model.sites[id]["name"]), from, look.text_name, Palette.TEXT_HI)
				words(self, LOST, from + Vector2(0, 20.0), look.text_name, Palette.SIGN_RED)
	if picked != CityViewModel.NOWHERE:
		_gives(px(picked) + gives_at + (_aside() * moves.at("aside") if gives_at == look.gives_at else Vector2.ZERO))


## How far the signs under the coin go to the left, so that they are never under the photo.
func _aside() -> Vector2:
	var many := (model.free[picked]["gives"] as Array).size()
	return look.gives_aside - Vector2(maxi(many - 2, 0) * 0.5 * look.gives_gap, 0)


## Finds the signs of the picked place a spot that hides no other place, with the camera where it stands now: under the coin, else
## left of it, else over its name.
func settle_gives() -> void:
	gives_at = look.gives_at
	if picked == CityViewModel.NOWHERE:
		return
	var wide := (model.free[picked]["gives"] as Array).size() * look.gives_gap
	for at: Vector2 in [look.gives_at, Vector2(-look.coin - 24.0 - wide * 0.5, 0), Vector2(0, look.name_at.y - 62.0)]:
		var room := Rect2(px(picked) + at - Vector2(wide * 0.5, 22), Vector2(wide, 60))
		if at == look.gives_at:  # and where it stands once somebody is sent
			room = room.merge(Rect2(room.position + _aside(), room.size))
		var free := room.position.x > 8.0 and room.position.y > 80.0
		for id: int in model.ours + model.places() + model.gone:
			free = free and (id == picked or not room.grow(look.coin).has_point(px(id)))
		if free:
			gives_at = at
			return


## Name and tier of a place that can be taken.
## How far place `id`, which can be taken, has come up (`CityView.raise_lamps`).
func _here(id: int) -> float:
	if id in veiled:
		return 0.0
	return moves.at("come%d" % id, 1.0)


func _label(id: int, c: Vector2) -> void:
	if id == CityViewModel.THEIRS:
		var wide := Palette.display().get_string_size(THEIR_HQ, HORIZONTAL_ALIGNMENT_LEFT, -1, look.finale_text).x
		words(self, THEIR_HQ, c + Vector2(look.finale_coin + 14.0 if look.finale_at.x > 0.0 else -look.finale_coin - 14.0 - wide, look.finale_text * 0.36), look.finale_text, Palette.STICKER_SAFE)
		return
	words(self, String(model.sites[id]["name"]), c + Vector2(look.coin + 10.0, 2.0), look.text_name, Palette.TEXT_HI)
	words(self, String(TIER) % int(model.free[id]["tier"]), c + Vector2(look.coin + 10.0, 21.0), look.text_name, Palette.STICKER_SAFE)
	if model.was_ours(id):
		words(self, WAS_OURS, c + Vector2(look.coin + 10.0, 37.0), look.text_small, Palette.TEXT_HI)
	if model.free[id].has("power"):  # known from the start: which power of the boss it takes
		CityPowerSign.paint(self, int(model.free[id]["power"]), c + Vector2(look.coin + 76.0, 14.0), 8.0)


## An open place nobody reaches from where they stand: a hollow thin ring with its sign, round our own sign where a deeper site of ours is meant; `told`: with
## its name, its tier and the place of ours it is reached from.
func _far(id: int, told: bool) -> void:
	var at := spot(id)
	if not _seen(at):
		return
	var lost := id in model.gone  # it has its own sign
	if not lost:
		var ink := Color(Palette.STICKER_SAFE, look.far_ring.w if told else look.far_ring.z)
		var r := look.coin_ours + INKED + look.next_ring.x if id in model.ours else look.far_ring.x
		draw_arc(at, r, 0, TAU, 48, Color(Palette.VINYL_EXTRUDE, ink.a), look.far_ring.y + 2.5, true)
		draw_arc(at, r, 0, TAU, 48, ink, look.far_ring.y, true)
		if id == CityViewModel.THEIRS:
			_helix(at, r * 0.6, ink)
		elif not id in model.ours:
			RaidBoardGlyphs.site(self, model.sites[id]["kind"], at, r * 0.55, ink)
	if not told:
		return
	if id == CityViewModel.THEIRS:  # its name is there already
		words(self, model.far[id], px(id) + Vector2(24, 16), look.text_name, Palette.STICKER_SAFE)
		return
	var from := at + (Vector2(look.coin_ours + 12.0, 0.0) if lost else Vector2(look.coin + 10.0, 2.0))
	if not lost:
		words(self, String(model.sites[id]["name"]), from, look.text_name, Palette.TEXT_HI)
		words(self, TIER % int(model.beyond.get(id, {}).get("tier", 1)), from + Vector2(0, 19), look.text_name, Palette.STICKER_SAFE)
	words(self, model.far[id], from + Vector2(0, 37.0 if lost else 36.0), look.text_small, Palette.STICKER_SAFE)


## The line to the place nobody reaches that is pointed at, from the place of ours that is next to it: round every sign (px; empty: none).
func far_way() -> PackedVector2Array:
	var via := int((model.beyond.get(hot_far, {}) as Dictionary).get("via", CityViewModel.NOWHERE)) if model != null and hot_far in far() and picked == CityViewModel.NOWHERE else CityViewModel.NOWHERE
	if via == CityViewModel.NOWHERE or via == hot_far:
		return PackedVector2Array()
	return CityHintLine.between(spot(via), spot(hot_far), coins(), look.coin, names())


## True when a sign at `at` can be on the screen. Too far off it a polygon cannot be told from a line, and the engine complains.
func _seen(at: Vector2) -> bool:
	return get_viewport_rect().grow(look.lamp_reach).has_point(at)


## A disc with the place's sign.
func _coin(id: int, at: Vector2, r: float, fill: Color, edge: float = 0.0) -> void:
	if r < 2.0 or not _seen(at):  # it only begins to come up: its sign has no area yet
		return
	draw_circle(at + Vector2(0, 3), r + INKED + edge + 1.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(at, r + INKED + edge, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, r, fill, true, -1.0, true)
	if id == CityViewModel.THEIRS:
		_helix(at, r * 0.68, Palette.VINYL_INK)
	else:
		RaidBoardGlyphs.site(self, model.sites[id]["kind"], at, r * 0.62, Palette.VINYL_INK)


## The sign of THE GENOME CORE: two strands that cross, and the bridges between them.
func _helix(at: Vector2, r: float, ink: Color) -> void:
	var wide := maxf(2.0, r * 0.17)
	var strands: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	for i in 17:
		var y := lerpf(-r, r, i / 16.0)
		var x := sin(i / 16.0 * TAU) * r * 0.5
		strands[0].append(at + Vector2(x, y))
		strands[1].append(at + Vector2(-x, y))
	for y: float in [-0.66, -0.34, 0.34, 0.66]:
		var x := absf(sin((y + 1.0) * 0.5 * TAU)) * r * 0.5
		draw_line(at + Vector2(-x, y * r), at + Vector2(x, y * r), ink, wide * 0.7, true)
	for s in strands:
		draw_polyline(s, ink, wide, true)


## A deeper site can be taken at a place of ours, `at`: it has come up by `share`, and is `dim` while another one is picked.
func _next_ring(at: Vector2, share: float, dim: bool) -> void:
	var r := (look.coin_ours + INKED + look.next_ring.x) * lerpf(1.6, 1.0, share)
	var ink := Palette.STICKER_SAFE.darkened(0.35 if dim else 0.0)
	ink.a = share
	draw_arc(at, r, 0, TAU, 48, Color(Palette.VINYL_EXTRUDE, share), look.next_ring.y + 2.5, true)
	draw_arc(at, r, 0, TAU, 48, ink, look.next_ring.y, true)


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
	for i in gives.size():
		var share := moves.at("gift%d" % i)
		if share <= 0.0:
			continue
		var c := at + Vector2((i - (gives.size() - 1) * 0.5) * look.gives_gap, 10.0 * (1.0 - share))
		var kind := String(gives[i])
		draw_circle(c, 19.0 * lerpf(1.25, 1.0, share), Palette.STICKER_DIE_CUT, true, -1.0, true)
		draw_circle(c, 16.5 * lerpf(1.25, 1.0, share), Palette.CELL_ACID, true, -1.0, true)
		var word := String(GIFTS.get(kind, model.sites[picked].get("gives", "")))
		words(self, word, c + Vector2(0, 32), look.text_small, Palette.CELL_ACID, true)
		match kind:
			"place":
				RaidBoardGlyphs.site(self, model.sites[picked]["kind"], c, 10.0, Palette.VINYL_INK)
			"level":
				for y: float in [-3.0, 6.0]:
					draw_polyline(PackedVector2Array([c + Vector2(-8, y + 3), c + Vector2(0, y - 5), c + Vector2(8, y + 3)]), Palette.VINYL_INK, 4.0, true)
			"upgrade":
				draw_line(c + Vector2(0, -10), c + Vector2(0, 10), Palette.VINYL_INK, 5.0)
				draw_line(c + Vector2(-10, 0), c + Vector2(10, 0), Palette.VINYL_INK, 5.0)
			"boss":
				CityPowerSign.paint(self, int(model.free[picked]["power"]), c, 13.0, true)
	var note := String(model.sites[picked].get("note", ""))
	if note != "" and moves.at("gift0") >= 1.0:  # by hand, under the row, as long as such a place was never ours
		var room := note_room(note, at)
		var from := Vector2(room.position.x, room.end.y)
		draw_string_outline(Palette.hand(), from, note, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name, 7, Palette.VINYL_EXTRUDE)
		draw_string(Palette.hand(), from, note, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name, Palette.STICKER_SAFE)


## Where the line under the signs at `at` is written (px): in their middle, or right of the stickers over the hand where it would lie under them.
func note_room(note: String, at: Vector2) -> Rect2:
	var wide := Palette.hand().get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x
	var out := Rect2(at + Vector2(-wide * 0.5, 32.0 + look.text_name * 0.5), Vector2(wide, look.text_name))
	if out.grow(NOTE_GAP).intersects(doors):
		out.position.x = doors.end.x + NOTE_GAP
	return out


## Our HQ: a pink house, its health as blocks under it.
func _home(at: Vector2, foot: Vector2) -> void:
	if not _seen(at):
		return
	if at != foot:  # a leash to the house it is off
		draw_line(at, foot, Palette.VINYL_EXTRUDE, 6.0, true)
		draw_line(at, foot, Palette.STICKER_DIE_CUT, 2.5, true)
	at = at.round()  # the bars are too small for half pixels
	var gain := moves.at("gain")
	var r := _home_disc()
	if gain > 0.0:  # something arrived
		draw_arc(at, r + 8.0 + 26.0 * (1.0 - gain), 0, TAU, 48, Color(Palette.CELL_PINK, gain), 4.0, true)
	draw_circle(at + Vector2(0, 3), r + INKED + 1.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(at, r + INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	var tint := Palette.SIGN_RED if home_red else Palette.CELL_PINK
	draw_circle(at, r, tint, true, -1.0, true)
	RaidBoardGlyphs.site(self, "HQ", at, r * 0.62, Palette.VINYL_INK)
	var most := 10
	for i in most:
		var box := Rect2(at + Vector2((i - most * 0.5) * (look.home_bar.x + look.home_gap) + look.home_gap * 0.5, r + 10.0), look.home_bar)
		draw_rect(box.grow(2.0), Palette.VINYL_EXTRUDE)
		var full := i < health
		draw_rect(box, tint.lerp(Palette.TEXT_HI, gain if i == health - 1 else 0.0) if full else Palette.VINYL_EXTRUDE)
		if not full:
			draw_rect(box, Palette.SIGN_RED, false, 1.5)


## One thin line of our light round all that is ours: on the map only, in the street half of it would lie behind the eye.
func _border() -> void:
	if stage.map_share <= 0.0:
		return
	var seen := get_viewport_rect().grow(look.lamp_reach)
	var ids: Array[int] = []
	ids.assign(model.ours.filter(stage.is_run_out))  # it closes round a new place once our light is all over it
	if model.newest() in ids:
		for line in stage.outline.around([model.newest()] as Array[int]):
			var round_it := PackedVector2Array(Array(line).map(func(p: Vector2) -> Vector2: return stage.pixel(p)))
			if Array(round_it).all(func(p: Vector2) -> bool: return p.is_finite()):
				draw_polyline(round_it, Color(Palette.STICKER_SAFE.lerp(Palette.STICKER_DIE_CUT, 0.6), look.fresh_line.y * stage.map_share), look.fresh_line.x, true)
	for line in stage.outline.around(ids):
		var on := PackedVector2Array()
		for p in line:
			var at := stage.pixel(p)
			if not at.is_finite():
				return
			on.append(at)
		if seen.intersects(PencilShapes.bounds(on)):
			draw_polyline(on, Color(Palette.CELL_ACID, look.our_line_glow * stage.map_share), look.our_line.y, true)
			draw_polyline(on, Color(Palette.CELL_ACID, stage.map_share), look.our_line.x, true)


## The light a place stands in, from above: two hard bands.
func _beam(at: Vector2, strength: float) -> void:
	if strength <= 0.0 or not _seen(at):
		return
	for q: Vector3 in [Vector3(40, 22, 0.2), Vector3(24, 12, 0.24)]:
		var c := Color(Palette.STICKER_SAFE.lightened(0.45), q.z * strength)
		draw_polygon(PackedVector2Array([at + Vector2(-q.x, 0), at + Vector2(-q.y, -190), at + Vector2(q.y, -190), at + Vector2(q.x, 0)]), PackedColorArray([c, Color(c, 0.0), Color(c, 0.0), c]))
