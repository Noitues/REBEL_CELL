class_name RaidBoardMastCards
extends Control
## The traps the RADIO MAST gives for the DMZ, in hand: a small card with a mast for each that is left. Which trap one is, whoever lays it chooses, so
## no kind is on them. A new one comes in from `from`, the marker of its mast.

const CARD := Vector2(40, 52)
const RADIUS := 6
const BORDER := 3
const FAN := 0.09
const MAST := 11.0

## So many are left.
var left := 0
var look: RaidBoardLookData
var _since := INF  # seconds since the new ones set out
var _new := 0
var _back := 0
var _from := Vector2.ZERO
var _takes := 0.3
var _apart := 0.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "MastCards"
	custom_minimum_size = RaidBoardCard.SIZE
	visible = false


## So many are left now.
func set_left(n: int) -> void:
	left = n
	visible = n > 0
	_since = INF
	queue_redraw()


## The last `n` are not there yet.
func keep_back(n: int) -> void:
	_back = n
	queue_redraw()


## The last `n` come from `from` (px of the window) `after` seconds from now, `apart` one after another, and take `takes` each.
func bring(n: int, from: Vector2, after: float, takes: float, apart: float) -> void:
	_new = mini(n, left)
	_from = from
	_since = -after
	_takes = takes
	_apart = apart
	queue_redraw()


## True while one is on its way.
func coming() -> bool:
	return _since < _takes + _apart * maxi(0, _new - 1)


func advance(delta: float) -> void:
	if coming():
		_since += delta
		queue_redraw()


func _draw() -> void:
	var gap := minf(CARD.x * 0.9, (size.x - CARD.x) / maxf(1.0, left - 1.0))
	for i in left - _back:
		var off := i - (left - 1) * 0.5
		var at := size * 0.5 + Vector2(off * gap, absf(off) * 2.0)
		var turn := off * FAN
		var big := 1.0
		if coming() and i >= left - _new:
			var s := clampf((_since - _apart * (i - left + _new)) / _takes, 0.0, 1.0)
			if s <= 0.0:
				continue
			var went := 1.0 - (1.0 - s) * (1.0 - s)
			at = (_from - global_position).lerp(at, went)
			turn += (1.0 - went) * 0.8
			big = lerpf(0.5, 1.0, went) + 0.18 * sin(PI * s)
		_card(at, turn, big)
	draw_set_transform(Vector2.ZERO)


func _card(at: Vector2, turn: float, big: float) -> void:
	draw_set_transform(at, turn, Vector2.ONE * big)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(RADIUS)
	sb.bg_color = Palette.VINYL_INK
	sb.set_border_width_all(BORDER)
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	draw_style_box(sb, Rect2(-CARD * 0.5, CARD))
	draw_rect(Rect2(-CARD * 0.5 + Vector2(BORDER, 8), Vector2(CARD.x - BORDER * 2, CARD.y - 16)), look.border)
	RaidBoardGlyphs.site(self, "RADIO", Vector2.ZERO, MAST, Palette.VINYL_INK)
