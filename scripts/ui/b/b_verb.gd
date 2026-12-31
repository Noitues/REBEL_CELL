class_name BVerb
extends RefCounted
## CO2-b5 (round 33 rule 2): the Campaign B verbs as kit stickers, never plain rects. One place that builds a
## VerbSticker for a screen's button (its word already translated) and seats it centered in the old button's slot, so the
## callers keep their positions, names, `move` meta, `pressed` and `disabled`.

## The lettering of a small sticker beside page text (px at 1280 x 720), and the slap-on tilt (degrees).
const SMALL_PX := 13.0
const TILT := -1.5


## A sticker for `word` (already translated) with its fill, lettering `px` and `tilt`.
static func sticker(word: String, fill: int = VerbSticker.Fill.WHITE, px: float = SMALL_PX, tilt: float = TILT) -> VerbSticker:
	var s := VerbSticker.new(word, fill, px, tilt)
	s.pre_translated = true
	s.refit()
	return s


## Seats `s` centered in the slot at `at` of `slot` px (the old button's rect).
static func seat(s: Control, at: Vector2, slot: Vector2) -> void:
	s.position = at + (slot - s.size) * 0.5
