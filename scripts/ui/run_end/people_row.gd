class_name PeopleRow
extends Control
## The crew as a row of photos (storyboard H5): the lost ones crossed out, coming in from both sides to the one that has just
## gone out; or the living ones, whole, who come up to us and are laid face down. A function of the numbers it is given; view only.

## Where the row hangs (its middle, share of the height).
var high := 0.0
## Where the living lay before they come to us, by name: the middle on the screen, the width (px) and the turn (degrees) of each one's photo in the city's
## hand. Who is not in it comes up from below.
var seats: Dictionary[String, Vector4] = {}
var _look: RunEndLookData = null
var _photos: Array[RunnerPhoto] = []
var _new: int = -1


## `people`: `class_id`, `id`, `name` each, the newest last. `lost`: they are crossed out. More than the row holds: the newest.
func setup(people: Array[Dictionary], lost: bool, look: RunEndLookData) -> void:
	name = "PeopleRow"
	_look = look
	high = _look.row_at
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for who in people.slice(maxi(0, people.size() - look.row_most)):
		var p := RunnerPhoto.new(who)
		p.crossed = 1.0 if lost else 0.0
		add_child(p)
		_photos.append(p)
	# The one that has just gone out stands in the middle; the others fill the row to both sides of it.
	if lost and not _photos.is_empty():
		_new = _photos.size() / 2
		_photos.insert(_new, _photos.pop_back())
	resized.connect(_lay)
	_lay()


## How many photos the row shows.
func count() -> int:
	return _photos.size()


## The row fills, 0 .. 1: the others come in one after another, the nearest first; the new one gives them room from `from_at` (its
## middle, share of the height) and full size.
func gather(k: float, from_at: float) -> void:
	for i in _photos.size():
		var rest := _place(i)
		var p := _photos[i]
		if i == _new:
			var e := smoothstep(0.0, 0.45, k)
			_put(p, Vector2(size.x * 0.5, size.y * from_at).lerp(rest, e), lerpf(1.0, _look.row_scale, e), _look.photo_tilt, 1.0)
			continue
		var turn := _turn_of(i)
		var n := maxi(1, _photos.size() - 1)
		var own := clampf((k * (n + 1.0) - turn) / 2.0, 0.0, 1.0)
		var in_k := 1.0 - pow(1.0 - own, 3.0)
		var side := -1.0 if i < _new else 1.0
		_put(p, rest + Vector2(side * _look.row_slide_px * _px() * (1.0 - in_k), 0.0), _look.row_scale, _tilt(i), clampf(own * 4.0, 0.0, 1.0))


## The row falls off the lower edge, 0 .. 1.
func drop(k: float) -> void:
	for i in _photos.size():
		var own := clampf(k * 1.3 - 0.3 * absf(i - _new) / maxf(1.0, _photos.size()), 0.0, 1.0)
		_put(_photos[i], _place(i) + Vector2(0.0, size.y * own * own), _look.row_scale, _tilt(i) * (1.0 + own * 3.0), 1.0)


## The living, by our own hand, one after another from the left: they come up out of the city's hand (`up`, 0 .. 1), are turned face down (`turn`) and
## taken off the table again (`off`).
func ours(up: float, turn: float, off: float) -> void:
	var by := minf(_look.stop_scale, size.x * _look.stop_wide / maxf(1.0, _photos.size() * _look.photo_px.x * _px() * (1.0 + _look.row_gap)))
	for i in _photos.size():
		var p := _photos[i]
		p.turned = smoothstep(0.0, 1.0, _own(turn, i))
		var gone := _own(off, i)
		var way := smoothstep(0.0, 1.0, _own(up, i))
		var under := Vector2(0.0, size.y * (1.0 - high) + p.size.y)
		var to := _place(i, by)
		var seat: Vector4 = seats.get(p.caption.to_upper(), Vector4(to.x, to.y + under.y, by * p.size.x, _tilt(i)))
		_put(p, Vector2(seat.x, seat.y).lerp(to, way) + under * gone * gone, lerpf(seat.z / maxf(1.0, p.size.x), by, way), lerpf(seat.w, _tilt(i), way), 1.0)
		p.scale.x *= maxf(absf(cos(PI * p.turned)), 0.02)


## What photo `i` has of a move that goes along the row, each starting half way through the one before it.
func _own(k: float, i: int) -> float:
	return clampf(k * (1.0 + 0.5 * (_photos.size() - 1)) - 0.5 * i, 0.0, 1.0)


## When photo `i` comes: the nearest to the new one first, left before right.
func _turn_of(i: int) -> float:
	var off := absi(i - _new)
	return float(off * 2 - (2 if i < _new else 1))


func _tilt(i: int) -> float:
	return _look.photo_tilt * 0.4 + _look.row_lean * (RaidBoardEffects.luck(i * 31 + 7) * 2.0 - 1.0)


func _put(p: RunnerPhoto, middle: Vector2, by: float, tilt: float, a: float) -> void:
	p.position = middle - p.size * 0.5
	p.scale = Vector2.ONE * by
	p.rotation_degrees = tilt
	p.modulate.a = a
	p.visible = a > 0.0


func _place(i: int, by: float = _look.row_scale) -> Vector2:
	var step := _look.photo_px.x * _px() * by * (1.0 + _look.row_gap)
	return Vector2(size.x * 0.5 + (float(i) - (_photos.size() - 1) * 0.5) * step, size.y * high)


func _px() -> float:
	return size.y / 1080.0


func _lay() -> void:
	for p in _photos:
		p.size = _look.photo_px * _px()
		p.pivot_offset = p.size * 0.5
