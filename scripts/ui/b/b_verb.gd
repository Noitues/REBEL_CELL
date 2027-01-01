class_name BVerb
extends RefCounted
## CO2-b5 (round 33 rule 2): the Campaign B verbs as kit stickers, never plain rects. One place that builds a
## VerbSticker for a screen's button (its word already translated) and seats it centered in the old button's slot, so the
## callers keep their positions, names, `move` meta, `pressed` and `disabled`.

## The lettering of a small sticker beside page text (px at 1280 x 720), and the slap-on tilt (degrees).
const SMALL_PX := 13.0
const TILT := -1.5

## ONE HAND (docs/storyboards/ONE_HAND.md): what a button is for says how it looks. ACT: the page's act, at most one per page, pink. CHOOSE: takes
## or picks one of several, yellow. WAY: everything else (go, back, skip, sell, open, the safe answer), white.
enum Use { ACT, CHOOSE, WAY }
const FILLS: Array[int] = [VerbSticker.Fill.PINK, VerbSticker.Fill.YELLOW, VerbSticker.Fill.WHITE]
## The three sizes of letters (66, 45 and 27 px at 1080): the page's act; choosing and going; in a row or on a card.
const ACT_PX := UiTheme.DISPLAY
const PLAIN_PX := UiTheme.HEADING
const ROW_PX := UiTheme.LABEL


## The sticker for `word` by what it is for; `in_row`: it stands in a row or on a card. Lock it with `lock`.
static func button(word: String, use: Use, in_row: bool = false) -> VerbSticker:
	return sticker(word, FILLS[use], ROW_PX if in_row else (ACT_PX if use == Use.ACT else PLAIN_PX))


## Locks `s` for the reason `why` ("$6 SHORT", "CREW FULL"), which lies on a strip under it; "" unlocks it.
static func lock(s: VerbSticker, why: String) -> void:
	s.why = why
	s.disabled = why != ""


## A sticker for `word` with its fill, lettering `px` and `tilt`.
static func sticker(word: String, fill: int = VerbSticker.Fill.WHITE, px: float = SMALL_PX, tilt: float = TILT) -> VerbSticker:
	var s := VerbSticker.new(word, fill, px, tilt)
	s.pre_translated = true
	s.refit()
	return s


## Seats `s` centered in the slot at `at` of `slot` px (the old button's rect).
static func seat(s: Control, at: Vector2, slot: Vector2) -> void:
	s.position = at + (slot - s.size) * 0.5
