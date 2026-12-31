class_name HqChestOrder
extends HqLeaf
## WAR CHEST, second leaf: every weapon the workshop can order on a post-it, the picked one with its stars and price on the right. It comes with the
## next raid.

var key := ""
var star := 1


func title() -> String:
	return "ORDER"


func lay(left: Control, right: Control) -> void:
	var keys := weapons()
	var od: Dictionary = gs.c.up["order"] if gs.c.up.get("order") is Dictionary else {}
	if not od.is_empty():
		key = String(od["k"])
		star = int(od["st"])
	elif not keys.has(key):
		key = keys[0] if not keys.is_empty() else ""
	_head(left, "PICK A WEAPON", LOOK.chest_head)
	var n := 0
	for k in keys:
		var at := LOOK.notes_at + Vector2(n % LOOK.notes_across, n / LOOK.notes_across) * LOOK.note_step
		if k == key:
			_mark(left, Rect2(at, LOOK.note).grow(LOOK.note_mark))
		var tilt := LOOK.piece_turns[n % LOOK.piece_turns.size()] * 0.4
		var note := NotebookPieces.post_it(_noted(_weapon(k)), LOOK.note, n, tilt, LOOK.note_px)
		note.position = at
		left.add_child(note)
		_pickable(left, Rect2(at, LOOK.note), "" if od.is_empty() else BHqWhy.text(gs.ws_why("order", k)), _pick.bind(k), "Weapon_" + k)
		n += 1
	if key != "":
		_picked(right, od)


func _picked(right: Control, od: Dictionary) -> void:
	_head(right, "ON ORDER" if not od.is_empty() else "ORDER", LOOK.chest_head)
	var w: BWeaponData = gs.RK.weapons[key]
	var note := NotebookPieces.post_it("%s\n%s" % [w.display_name.to_upper(), w.text], LOOK.big_note, weapons().find(key), -1.5, LOOK.name_px)
	note.name = "Picked"
	note.position = Vector2((right.size.x - LOOK.big_note.x) * 0.5, LOOK.chest_top)
	right.add_child(note)
	var y := LOOK.chest_top + LOOK.big_note.y + LOOK.buy.y
	for s in range(1, gs.K.lv("orderStarMax") + 1):
		var x := right.size.x * float(s) / float(gs.K.lv("orderStarMax") + 1)
		var r := Rect2(Vector2(x, y) - LOOK.star_box * 0.5, LOOK.star_box)
		if s == star:
			_mark(right, r)
		var l := _pen(right, "★".repeat(s), Vector2.ZERO, LOOK.head_px)
		l.position = r.position + (r.size - l.size) * 0.5
		_pickable(right, r, "", _stars.bind(s) if od.is_empty() else func() -> void: pass, "Star_%d" % s)
	y += LOOK.star_box.y + LOOK.buy.y * 0.5
	var move := "%s:%d" % [key, star]
	_press(right, "ORDER", "ws:order:" + move, Vector2(right.size.x * 0.5, y), gs.ws_why("order", move), gs.ws_order_cost(star, true))
	var when := _pen(right, "Comes with the next raid", Vector2.ZERO, LOOK.rule_px)
	when.position = Vector2((right.size.x - when.size.x) * 0.5, y + LOOK.buy.y * 0.7)


## What can be ordered now, by name.
func weapons() -> PackedStringArray:
	var out: Array[String] = []
	for k: String in gs.RK.weapons:
		if gs.orderable(k):
			out.append(k)
	out.sort_custom(func(a: String, b: String) -> bool: return [_weapon(a), a] < [_weapon(b), b])
	return PackedStringArray(out)


func _pick(k: String) -> void:
	if gs.c.up.get("order") is Dictionary and not (gs.c.up["order"] as Dictionary).is_empty():
		return
	key = k
	changed.emit()


func _stars(s: int) -> void:
	star = s
	changed.emit()
