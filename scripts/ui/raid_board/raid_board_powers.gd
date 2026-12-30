class_name RaidBoardPowers
extends RaidBoardPart
## Somebody of ours did that (board crew_powers): their light answers first, from its foot to its top, then the piece moves. The FIXER sets a sprung
## trap again: the spanner turns, a fresh sticker slaps over the print, the badge flies home. The GUNNER moves a roadblock: RaidBoardRams drives it.
## Joined after RaidBoardPosting, which has the lights. Its numbers are in content/config/raid_shots/hand.tres.

const AGAIN_DID := "again"
const MOVED := "moved"
## The badge: where it sits on the print, how big it is (radii of the trap); the teeth of light as it catches, and how far they fly (px).
const BADGE_AT := Vector2(0.85, 0.85)
const BADGE := Vector2(0.75, 0.62)
const SPARKS := 5
const SPARK_FAR := 22.0
const PRINT := 0.55

var _t := INF  # seconds since they set about it
var _who := ""
var _corner := -1
var _others: Array = []  # what else could have been set again: [corner, kind]


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	_t = INF
	_who = ""
	_corner = -1
	_others = []


func takes(what: StringName) -> bool:
	return what == AGAIN


## Who did `act` in frame `f` ("": the frame does not say).
static func by(f: Dictionary, act: String) -> String:
	var l: Variant = f.get("by")
	for q: Dictionary in l if l is Array else []:
		if q["act"] == act:
			return q["who"]
	return ""


func shows(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_rest()
	if jump or before.is_empty() or not frame["did"] in [AGAIN_DID, MOVED]:
		return
	_flash(by(frame, frame["did"]))
	if frame["did"] != AGAIN_DID or Settings.reduce_motion:
		return
	for q: Array in RaidBoardHands.again(before):
		if _is_back(before, frame, int(q[0])):
			_corner = int(q[0])
		else:
			_others.append(q)
	if _corner >= 0:
		_t = 0.0
		_who = by(frame, AGAIN_DID)


## Whether the trap on corner `n` is ready in `now` and was not in `before`.
static func _is_back(before: Dictionary, now: Dictionary, n: int) -> bool:
	var ready := func(f: Dictionary) -> bool:
		return (f["traps"] as Array).any(func(t: Dictionary) -> bool: return int(t["corner"]) == n and int(t["cool"]) == 0)
	return ready.call(now) and not ready.call(before)


func _flash(who: String) -> void:
	for p in view._parts:
		if p is RaidBoardPosting and who != "":
			(p as RaidBoardPosting).flash(who)


## The sticker comes when the spanner has turned.
func waits(_before: Dictionary, _frame: Dictionary) -> Dictionary:
	return {"all": _n(&"POWER_FLASH") + _n(&"BADGE_TURN")} if _t < INF else {}


func shown(_before: Dictionary, _frame: Dictionary, _jump: bool) -> void:
	if _t < INF:
		_t = maxf(_t, _n(&"POWER_FLASH") + _n(&"BADGE_TURN"))
		view.marks._slaps[_corner] = 0.0


func pressed() -> bool:
	if _t < INF:
		view.land()
		_rest()
	return false


func finishes() -> void:
	_rest()


func advance(delta: float) -> void:
	_t += delta
	if _t < INF and _t >= _n(&"POWER_FLASH") + _n(&"BADGE_TURN") + view.look.slap_seconds + _n(&"BADGE_HOME"):
		_rest()


func draws(layer: StringName, on: Control) -> void:
	if layer != &"over" or view.marks.frame().is_empty() or view.stage.near() >= 0.95:
		return
	var marks := view.marks
	var r := view.look.trap_px * marks.k()
	if _t == INF:
		for q: Array in RaidBoardHands.again(marks.frame()):
			_print(on, int(q[0]), q[1], r, 1.0)
			_badge(on, marks._at(int(q[0])) + BADGE_AT * r, r, 0.0, 1.0)
		return
	var turned := clampf((_t - _n(&"POWER_FLASH")) / _n(&"BADGE_TURN"), 0.0, 1.0)
	turned = turned * turned * (3.0 - 2.0 * turned)
	var landed := _t >= _n(&"POWER_FLASH") + _n(&"BADGE_TURN")
	var gone := clampf((_t - _n(&"POWER_FLASH") * 0.5) / _n(&"BADGE_OFF"), 0.0, 1.0)
	for q: Array in _others:  # one use: the others go
		if gone < 1.0:
			_print(on, int(q[0]), q[1], r, 1.0 - gone)
			_badge(on, marks._at(int(q[0])) + BADGE_AT * r + Vector2(0.3, -1.0) * r * gone, r * (1.0 - 0.4 * gone), gone * 0.8, 1.0 - gone)
	var at := marks._at(_corner) + BADGE_AT * r
	if not landed:
		_print(on, _corner, marks.kind_at(_corner), r, 1.0)
		on.draw_arc(marks._at(_corner), r * 1.35, -PI * 0.5, -PI * 0.5 + TAU * turned, 30, view.look.border, 3.0 * marks.k(), true)  # its rim closes
	var home := clampf((_t - _n(&"POWER_FLASH") - _n(&"BADGE_TURN") - view.look.slap_seconds) / _n(&"BADGE_HOME"), 0.0, 1.0)
	home = home * home
	var to := _light_of(_who)
	_badge(on, at.lerp(to if to != Vector2.INF else at, home), r * (1.0 - 0.45 * home), turned * PI * 0.5, 1.0 if to != Vector2.INF else 1.0 - home)
	var spark := (_t - _n(&"POWER_FLASH") - _n(&"BADGE_TURN")) / _n(&"BADGE_TURN")
	if spark > 0.0 and spark < 1.0:
		for i in SPARKS:
			var way := Vector2.RIGHT.rotated(TAU * i / SPARKS + 0.4)
			var far := at + way * (r * BADGE.x + SPARK_FAR * marks.k() * spark)
			on.draw_line(far, far + way * 9.0 * marks.k() * (1.0 - spark), Palette.RESIST_GOLD, 3.0 * marks.k(), true)


## What the sprung trap left on the street.
func _print(on: Control, n: int, kind: String, r: float, alpha: float) -> void:
	if view.marks.kind_at(n) == "":
		RaidBoardGlyphs.trap_sticker(on, kind, view.marks._at(n), r, Palette.DISABLED, 0.0, 0.0, PRINT * alpha)


func _badge(on: Control, at: Vector2, r: float, turn: float, alpha: float) -> void:
	on.draw_circle(at, r * BADGE.x, Color(Palette.STICKER_DIE_CUT, alpha), true, -1.0, true)
	on.draw_circle(at, r * BADGE.y, Color(view.look.border, alpha), true, -1.0, true)
	on.draw_set_transform(at, turn)
	RaidBoardGlyphs.solid(on, "FIXER", Vector2.ZERO, r * 0.5, Color(Palette.VINYL_INK, alpha))
	on.draw_set_transform(Vector2.ZERO)


## Where the light of `who` is on the screen.
func _light_of(who: String) -> Vector2:
	for p in view._parts:
		if p is RaidBoardPosting:
			return (p as RaidBoardPosting).light_of(who)
	return Vector2.INF
