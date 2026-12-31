class_name RaidBoardRadio
extends RaidBoardPart
## The RADIO MAST (board site_powers, shot 10): as a planning starts its marker answers (RaidBoardSites) and the traps it gives for the DMZ slide into
## the hand (RaidBoardMastCards); one that is laid keeps a little mast at its corner. Nothing waits for it. The frame says how many are left
## (`extras.radio.left`) and which traps were laid with them (`free` of a trap); one that says neither has none of it. Numbers: above.tres.

const RADIO := "RADIO"
## The little mast at a trap, in radii of its sticker: where, how large its plate and the sign on it.
const AT := Vector2(0.85, -0.85)
const PLATE := 0.52
const SIGN := 0.34

var cards: RaidBoardMastCards
var _now: Dictionary = {}
var _opens := 0  # so many come in once the opening of the raid is over
var _was_opening := false


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_now = {}
	_wait_for(0)


## So many traps of the mast are left in frame `f`.
static func left_in(f: Dictionary) -> int:
	var it: Variant = RaidBoardHands.extra(f, "radio")
	return int(it["left"]) if it is Dictionary else 0


## Whether planning starts with frame `now`, after `before`.
static func starts(before: Dictionary, now: Dictionary) -> bool:
	return now["phase"] == "plan" and (before.is_empty() or before["phase"] != "plan" or int(before["round"]) != int(now["round"]))


## The masts of ours that somebody is at in frame `f` (places in the raid's `sites`).
static func masts(model: RaidBoardModel, f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in (model.data["sites"] as Array).size():
		if model.data["sites"][i]["kind"] == RADIO and RaidBoardModel.who_at(f, i) != "":
			out.append(i)
	return out


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_now = now
	if cards == null or not is_instance_valid(cards) or cards.get_parent() != view._extra:
		cards = RaidBoardMastCards.new(view.look)
		view._extra.add_child(cards)
		view._explain(cards, String(view.model.book.of("sites", RADIO).get("name", "")), String(view.model.book.of("sites", RADIO).get("says", "")))
	var had := left_in(before) if not before.is_empty() else 0
	cards.set_left(left_in(now) if now["phase"] == "plan" else 0)  # they are laid while a round is planned, and only then in the way
	_wait_for(0)
	if not starts(before, now) or cards.left <= had or Settings.reduce_motion:
		return
	if before.is_empty():
		_wait_for(cards.left)
	elif not jump:
		_bring(cards.left - had)


## `n` cards are kept back until the opening is over.
func _wait_for(n: int) -> void:
	_opens = n
	_was_opening = false
	if cards != null and is_instance_valid(cards):
		cards.keep_back(n)


func _opening() -> bool:
	return view.marks.parts.any(func(p: RaidBoardPart) -> bool: return p is RaidBoardOpening and (p as RaidBoardOpening).plays())


func _bring(n: int) -> void:
	var from := masts(view.model, _now)
	if from.is_empty():
		return
	var s: Dictionary = view.model.data["sites"][from[0]]
	cards.bring(n, view.stage.pixel(Vector2(s["x"], s["y"])), view.look.beat_seconds, _n(&"MAST_FLIES"), _n(&"MAST_APART"))


func advance(delta: float) -> void:
	if cards == null or not is_instance_valid(cards):
		return
	if _opens > 0:
		var opening := _opening()
		if _was_opening and not opening:
			for i in masts(view.model, _now):
				view.marks.site_beat(i)
			var n := _opens
			_wait_for(0)
			_bring(n)
			opening = false
		_was_opening = opening
	cards.advance(delta)


## The board stands without an opening: they lie there.
func arrived(phase: StringName) -> void:
	if phase == RaidBoardPart.PLAN and not _was_opening and not _opening():
		_wait_for(0)


func finishes() -> void:
	_wait_for(0)
	if cards != null and is_instance_valid(cards):
		cards.set_left(cards.left)


func draws(layer: StringName, on: Control) -> void:
	if layer != &"over" or _now.is_empty() or view.stage.near() >= 0.5:
		return
	var r := view.look.trap_px * view.marks.k()
	for t: Dictionary in _now["traps"]:
		if not t.get("free", false):
			continue
		var at := view.stage.pixel(view.model.corners[int(t["corner"])]) + AT * r
		var plate := Rect2(at - Vector2.ONE * r * PLATE, Vector2.ONE * r * PLATE * 2.0)
		on.draw_rect(plate.grow(r * 0.1), Palette.STICKER_DIE_CUT)
		on.draw_rect(plate, view.look.border)
		RaidBoardGlyphs.site(on, RADIO, at, r * SIGN, Palette.VINYL_INK)
