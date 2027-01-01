class_name CityHand
extends Control
## The hand at the lower left: the people who can be sent, or what the market sells, in the same places. It also carries every photo
## that is not in it: on its way, beside the place picked, at the place they hold.

const CREW := "CREW"
const MARKET := "MARKET"
## How far below its place a card waits that is not in the hand (px).
const UNDER := 170.0

var look: CityViewLookData
var moves: CityMoves
var marks: CityViewSigns
var model: CityViewModel
var choice: CityViewChoice
var photos: Array[CityHandPhoto] = []
var goods: Array[CityGood] = []
## A small photo at the place where somebody is posted, one for each of the crew, seen while they are in the hand.
var pins: Array[CityHandPhoto] = []
## Who hangs from the pointer, where, and how fast it goes (px a second).
var held := CityViewChoice.NOBODY
var pointer := Vector2.ZERO
var speed := 0.0
## The card pointed at in the hand, and the photo pointed at on the map.
var hot := -1
var hot_posted := -1
var refused := -1
var money := 0
## The hand is always the people: what is bought is bought elsewhere, and only the credits stand here. Else two words turn it over, CREW and MARKET.
var only_people := false
## With `only_people`: the page's doors stand over the photos, the credits behind them; without doors the credits begin the row.
var doors := false:
	set(on):
		doors = on
		queue_redraw()
## What to do, said to somebody who has never done it ("": nothing).
var hint := ""
## What the run that is told now has changed of it: it stands over the number, so many of its lines higher.
const EARNED_UP := 1.25
var earned := 0
var _stand: Array[String] = []
var _from: Array[Vector4] = []
var _flights: Array[Dictionary] = []


func _init(p_marks: CityViewSigns, p_moves: CityMoves, p_choice: CityViewChoice) -> void:
	marks = p_marks
	look = marks.look
	moves = p_moves
	choice = p_choice
	name = "Hand"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Takes `p_model`'s people and goods; somebody new was bought as `bought` (or came by themselves).
func deal(p_model: CityViewModel, bought: Dictionary = {}) -> void:
	var old := photos.size() if model != null else -1
	model = p_model
	while photos.size() > model.crew.size():
		var p: CityHandPhoto = photos.pop_back()
		p.queue_free()
		_stand.pop_back()
		_from.pop_back()
	for i in model.crew.size():
		if i < photos.size():
			photos[i].person = model.crew[i]
			continue
		var p := CityHandPhoto.new(model.crew[i], look)
		p.name = "Photo%d" % i
		add_child(p)
		photos.append(p)
		_stand.append("")
		_from.append(_hand_at(maxi(model.in_hand().find(i), 0)))
		if old >= 0 and not bought.is_empty():  # the card itself turns over and is a face
			var k := model.goods.find_custom(func(g: Dictionary) -> bool: return g["do"] == bought["do"])
			_from[i] = _hand_at(maxi(k, 0))
			moves.put("turn%d" % i, 0.0)
			moves.go("turn%d" % i, 1.0, look.buy_seconds)
			p.back = bought
		else:
			moves.put("turn%d" % i, 1.0)
	while goods.size() < model.goods.size():
		var g := CityGood.new(look)
		add_child(g)
		goods.append(g)
	for k in goods.size():
		goods[k].visible = k < model.goods.size()
		if goods[k].visible:
			goods[k].good = model.goods[k]
			goods[k].poor = int(model.goods[k]["price"]) > model.money
			goods[k].shut = goods[k].poor or not model.goods[k].get("can", true)


## Where each one's photo lies on the screen, by name: its middle, its width (px) and its turn (degrees).
func seats() -> Dictionary[String, Vector4]:
	var out: Dictionary[String, Vector4] = {}
	for p in photos:
		if p.is_visible_in_tree() and p.modulate.a > 0.0:
			var t := p.get_global_transform()
			var mid := t * (p.size * 0.5)
			out[String(p.person["sign"]).to_upper()] = Vector4(mid.x, mid.y, p.size.x * t.get_scale().x, rad_to_deg(t.get_rotation()))
	return out


## Good `kind` flies to screen px `to`; `then` is called as it lands.
func fly_good(kind: String, to: Vector2, then: Callable) -> void:
	var k := model.goods.find_custom(func(g: Dictionary) -> bool: return g["do"] == kind)
	if k < 0 or moves.instant:
		then.call()
		return
	var g := CityGood.new(look)
	g.good = model.goods[k]
	g.lit = true
	add_child(g)
	var key := "buy%d" % g.get_instance_id()
	moves.put(key, 0.0)
	moves.go(key, 1.0, look.buy_seconds)
	_flights.append({"node": g, "from": goods[k].position + g.size * 0.5, "to": to, "key": key, "then": then})


## The hand changes from people to goods or back.
func swap() -> void:
	for i in maxi(photos.size(), goods.size()):
		var late := i * look.swap_step
		var goes := "p" if choice.market else "g"
		var comes := "g" if choice.market else "p"
		moves.go("%s%d" % [goes, i], 0.0, look.swap_out, late)
		moves.go("%s%d" % [comes, i], 1.0, look.swap_in.y - look.swap_in.x, look.swap_in.x + late)
	moves.go("tab", 1.0 if choice.market else 0.0, look.swap_out)


## The first deal: no motion.
func settle() -> void:
	for i in 12:
		moves.put("p%d" % i, 0.0 if choice.market else 1.0)
		moves.put("g%d" % i, 1.0 if choice.market else 0.0)
	moves.put("tab", 1.0 if choice.market else 0.0)


## Puts everything where it belongs now, and starts the way of who is somewhere new.
func arrange() -> void:
	var in_hand := model.in_hand()
	for i in photos.size():
		var p := photos[i]
		var slot := in_hand.find(i)
		var where := "hand"
		if i == held:
			where = "held"
		elif int(model.crew[i].get("site", CityViewModel.NOWHERE)) != CityViewModel.NOWHERE:
			where = "post%d" % int(model.crew[i]["site"])
		elif i == choice.person and choice.site != CityViewModel.NOWHERE:
			where = "sent%d" % choice.site
		elif i == choice.person:
			where = "up"
		if where != _stand[i]:
			var first := _stand[i] == "" and p.back.is_empty()
			if _stand[i] != "":
				_from[i] = Vector4(p.position.x + p.size.x * 0.5, p.position.y + p.size.y * 0.5, p.scale.y, p.rotation_degrees)
			_stand[i] = where
			var key := "fly%d" % i
			moves.put(key, 1.0 if first or where == "held" else 0.0)
			if not first and where != "held":
				var far := look.fly_seconds + look.take_seconds if where.begins_with("sent") else look.home_seconds
				moves.go(key, 1.0, far)
				if where.begins_with("sent"):
					moves.put("land%d" % i, 1.0)
					moves.go("land%d" % i, 0.0, look.land_seconds, far)
		var goal := _goal(i, slot, where)
		var share := moves.at("fly%d" % i, 1.0)
		var now := _from[i].lerp(goal, share)
		if where.begins_with("sent") or where == "hand" or where == "up":  # a flat arc
			now.y -= sin(share * PI) * minf(46.0, Vector2(_from[i].x - goal.x, _from[i].y - goal.y).length() * 0.12)
		now.z *= 1.0 + 0.08 * moves.at("land%d" % i)
		if refused == i:
			now.x += _shake()
		var turn := moves.at("turn%d" % i, 1.0)
		if turn >= 0.5:
			p.back = {}
		p.stand(Vector2(now.x, now.y), now.z, now.w, 1.0 if turn >= 1.0 else maxf(absf(cos(turn * PI)), 0.03))
		p.lit = i == held or i == choice.person
		p.posted = where.begins_with("post")
		p.hot = i == hot_posted
		var home := _post_of(i)
		p.post = String(model.sites[home]["kind"]) if home != CityViewModel.NOWHERE and not p.posted else ""
		p.z_index = 2 if i == held else (1 if p.lit or p.hot else 0)
		p.visible = where != "hand" or moves.at("p%d" % slot) > 0.0
		p.queue_redraw()
	_pin()
	for k in goods.size():
		var g := goods[k]
		var up := moves.at("g%d" % k)
		g.visible = k < model.goods.size() and up > 0.0
		g.lit = choice.market and k == hot and not g.shut
		g.position = look.hand_at + Vector2(k * look.hand_step + (_shake() if refused == 100 + k else 0.0), UNDER * (1.0 - up) - (look.lift if g.lit else 0.0))
		g.queue_redraw()
	for f in _flights.duplicate():
		var share := moves.at(f["key"])
		var n: CityGood = f["node"]
		n.position = (f["from"] as Vector2).lerp(f["to"], share) - n.size * 0.5
		n.scale = Vector2.ONE * lerpf(1.0, 0.25, share)
		if share >= 1.0:
			_flights.erase(f)
			n.queue_free()
			(f["then"] as Callable).call()
	queue_redraw()


## The hand is seen by `k`, and the small photos on the map with it.
func fade(k: float) -> void:
	self_modulate.a = k
	for p in pins:
		p.modulate.a = k


## Where person `i` is posted; who is down has no post.
func _post_of(i: int) -> int:
	return CityViewModel.NOWHERE if model.crew[i].get("lost", false) else model.post_of(i)


## Who is posted where: at the place, those of one place side by side.
func _pin() -> void:
	while pins.size() < photos.size():
		var n := CityHandPhoto.new(model.crew[pins.size()], look)
		n.name = "Pin%d" % pins.size()
		add_child(n)
		move_child(n, 0)
		pins.append(n)
	var beside := {}
	for i in pins.size():
		var at := _post_of(i) if i < photos.size() else CityViewModel.NOWHERE
		pins[i].visible = at != CityViewModel.NOWHERE and _stand[i] in ["hand", "up"]
		if not pins[i].visible:
			continue
		var k := int(beside.get(at, 0))
		beside[at] = k + 1
		pins[i].person = photos[i].person
		pins[i].modulate.a = self_modulate.a
		var to := marks.px(at) + beside_name(at, look.pin_at + Vector2(k * look.card_size.x * look.pin_scale, 0))
		pins[i].stand(to, look.pin_scale, -4.0 if k % 2 == 0 else 3.0)
		pins[i].queue_redraw()


## Where a photo hangs at place `site` whose usual spot is `at` from its sign: on the sign's other side where a deeper site has its name beside it. A name wins.
func beside_name(site: int, at: Vector2) -> Vector2:
	return Vector2(-at.x, at.y) if model != null and model.free.has(site) else at


## The small photos stay at their places while somebody else moves the camera, seen by `k`; at the places `without` there are none any more.
func pin(k: float, without: Array[int] = []) -> void:
	_pin()
	for i in pins.size():
		pins[i].modulate.a = k
		if pins[i].visible and _post_of(i) in without:
			pins[i].hide()


func _shake() -> float:
	var left := moves.at("shake")
	return sin(left * TAU * 3.0) * 7.0 * left


## x, y of the middle, size and tilt of slot `slot`.
func _hand_at(slot: int) -> Vector4:
	var c := look.hand_at + look.card_size * 0.5 + Vector2(slot * look.hand_step, 0)
	return Vector4(c.x, c.y, 1.0, [-2.5, 1.5, -1.0, 2.0][slot % 4])


func _goal(i: int, slot: int, where: String) -> Vector4:
	if where == "held":
		return Vector4(pointer.x, pointer.y + look.card_size.y * 0.3, 1.0, clampf(look.tilt_deg + speed * 0.001 * look.drag_tilt.x, -look.drag_tilt.y, look.drag_tilt.y))
	if where.begins_with("sent"):
		var at := marks.px(choice.site) + look.sent_at
		return Vector4(at.x, at.y, lerpf(look.sent_scale, look.sent_scale_far, moves.at("far")), look.tilt_deg)
	if where.begins_with("post"):
		var site := int(model.crew[i]["site"])
		var at := marks.px(site) + beside_name(site, look.posted_at)
		at.x = maxf(at.x, look.card_size.x * look.posted_scale * 0.5 + 12.0)  # who is locked where is never cut by the edge
		return Vector4(at.x, at.y, look.posted_scale, 3.0 if site % 2 == 0 else -3.0)
	var home := _hand_at(slot)
	home.y += UNDER * (1.0 - moves.at("p%d" % slot, 1.0))
	home.y -= _raised(i, slot, where)
	return home


func _raised(i: int, slot: int, where: String) -> float:
	if where == "up" or (slot == hot and not choice.market and not model.crew[i].get("lost", false)):
		return look.lift
	return look.lift * 0.5 if hinting() else look.ask_lift * moves.at("ask")


## How far photo `i` is raised out of its row now (px), because it is pointed at or somebody is asked for.
func raised(i: int) -> float:
	return _raised(i, model.in_hand().find(i), _stand[i]) if _stand[i] in ["hand", "up"] else 0.0


## The card of the hand at px `p`: its slot, or -1.
func slot_at(p: Vector2) -> int:
	var many := model.goods.size() if choice.market else model.in_hand().size()
	for s in many:
		if Rect2(look.hand_at + Vector2(s * look.hand_step, -look.lift), look.card_size + Vector2(0, look.lift + 20.0)).has_point(p):
			return s
	return -1


## Whose photo stands on the map at px `p` (locked, or just sent there), or -1.
func photo_at(p: Vector2) -> int:
	for i in range(photos.size() - 1, -1, -1):
		if (_stand[i].begins_with("post") or _stand[i].begins_with("sent")) and photos[i].area().has_point(p):
			return i
	return -1


## The word at px `p`: 0 CREW, 1 MARKET, -1 none.
func tab_at(p: Vector2) -> int:
	if only_people:
		return -1
	for k in 2:
		if _tab(k).grow(6.0).has_point(p):
			return k
	return -1


func _tab(k: int) -> Rect2:
	var font := Palette.display()
	var first := font.get_string_size(CREW, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tabs_px).x
	var wide := first if k == 0 else font.get_string_size(String(MARKET), HORIZONTAL_ALIGNMENT_LEFT, -1, look.tabs_px).x
	return Rect2(look.tabs_at + Vector2(0.0 if k == 0 else first + 24.0, 0), Vector2(wide, look.tabs_px + 9.0))


## Where the row over the hand ends: right edge, middle.
func row_end() -> Vector2:
	var wide := Palette.display().get_string_size("$%d" % money, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tabs_px).x
	if only_people:  # the page's own doors stand in the row, the credits beside them
		return Vector2(_purse_at().x + wide, look.doors_at.y)
	var last := _tab(1)
	return Vector2(last.end.x + 28.0 + wide, last.get_center().y)


func _draw() -> void:
	if model == null:
		return
	if only_people:
		_credits(_purse_at())
	else:
		_words()
	var in_hand := model.in_hand()
	if hinting():
		_hint(look.hand_at + Vector2((in_hand.size() - 1) * look.hand_step + look.card_size.x, 0) + look.hint_at)
	for s in in_hand.size():  # where somebody was taken from
		var i := in_hand[s]
		if not choice.market and (i == held or (i == choice.person and choice.site != CityViewModel.NOWHERE)):
			_slot(Rect2(look.hand_at + Vector2(s * look.hand_step, 0), look.card_size), model.crew[i]["sign"])


## CREW and MARKET, a line under the one that is up, and the credits.
func _words() -> void:
	var on := moves.at("tab")
	var room := _tab(0).merge(_tab(1)).grow_individual(10, 6, 10, 6)
	room.size.x += 18.0 + _wide()
	draw_rect(room, Color(Palette.VINYL_EXTRUDE, 0.85))
	for k in 2:
		var r := _tab(k)
		CityViewSigns.words(self, [CREW, String(MARKET)][k], r.position + Vector2(0, look.tabs_px + 1.0), look.tabs_px, Palette.TEXT_HI if (k == 1) == choice.market else Palette.TEXT_LO)
	var line := Rect2(_tab(0).position.lerp(_tab(1).position, on), Vector2(lerpf(_tab(0).size.x, _tab(1).size.x, on), 3))
	draw_rect(Rect2(line.position + Vector2(0, look.tabs_px + 6.0), line.size), Palette.CELL_PINK)
	_credits(_tab(1).end + Vector2(18, -8))


func _purse_at() -> Vector2:
	return look.credits_at if doors else Vector2(look.doors_at.x, look.credits_at.y)


func _wide() -> float:
	return Palette.display().get_string_size("$%d" % money, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tabs_px).x


## The credits, and over them what just came or went: beside them hang the answers of a run.
func _credits(at: Vector2) -> void:
	CityViewSigns.words(self, "$%d" % money, at, look.tabs_px, Palette.CELL_ACID)
	if earned != 0:
		CityViewSigns.words(self, "%s$%d" % ["+" if earned > 0 else "-", absi(earned)], at - Vector2(0, look.tabs_px * EARNED_UP), look.tabs_px, Palette.STICKER_SAFE)


## Nobody is chosen yet, and somebody has to be told that this is how it goes.
func hinting() -> bool:
	return hint != "" and not choice.market and choice.person == CityViewChoice.NOBODY and held == CityViewChoice.NOBODY and not model.at_hand().is_empty() \
			and model.raid.is_empty() and not model.places().is_empty()


## The line of the hint, whose writing belongs at `at`, as `CityHintLine` lays it between the coins where they are now.
func hint_line(at: Vector2) -> PackedVector2Array:
	var wide := Palette.hand().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, look.hint_px).x
	var goals: Array[Vector2] = []
	for id in model.places():
		if choice.site in [CityViewModel.NOWHERE, id]:  # to the one that is chosen, once there is one
			goals.append(marks.spot(id))
	return CityHintLine.lay(at, wide, goals, marks.coins(), look.coin, marks.names(), marks.never_crossed())


## The line in marker beside the photos, underlined, with an arrow to a place. While the camera moves there is none: the coins are still on their way.
func _hint(at: Vector2) -> void:
	if moves.at("cam", 1.0) < 1.0:
		return
	var line := hint_line(at)
	if line.is_empty():
		return
	draw_string_outline(Palette.hand(), line[0], hint, HORIZONTAL_ALIGNMENT_LEFT, -1, look.hint_px, 8, Palette.VINYL_EXTRUDE)
	draw_string(Palette.hand(), line[0], hint, HORIZONTAL_ALIGNMENT_LEFT, -1, look.hint_px, Palette.STICKER_SAFE)
	var bend := line.slice(1)
	var tip := bend[-1]
	var back := (bend[-2] - tip).normalized() * 19.0
	for w: Array in [[9.0, Palette.VINYL_EXTRUDE], [4.0, Palette.STICKER_SAFE]]:
		draw_polyline(bend, w[1], w[0], true)
		draw_polyline(PackedVector2Array([tip + back.rotated(0.6), tip, tip + back.rotated(-0.6)]), w[1], w[0], true)


func _slot(r: Rect2, sign_name: String) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(c[i], c[(i + 1) % 4], Color(Palette.TEXT_LO, 0.55), 2.0, 7.0)
	draw_string(Palette.hand(), Vector2(r.position.x, r.end.y - 9.0), sign_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, look.text_name, Palette.TEXT_LO)
