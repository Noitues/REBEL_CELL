class_name FwHandLayout
extends RefCounted
## Where the cards of a hand stand, in the 1920 x 1080 frame. Up to five stand as the designer's plate has them. More take the whole way from ENERGY to
## SEND IT, wear their cost and arrow close to the picture (`FwCardView`, close) and are a step smaller from seven on, so that no card's cost,
## picture or name lies under another's.

const CARD_PX := 150.0
const PLATE_X := 690.0
const PLATE_STEP := 152
const PLATE_MOST := 5
## The whole way.
const WIDE := Vector2(672.0, 1470.0)
## From so many on they are close; then a card and the next one's stand so far apart, as a share of the card.
const CLOSE_FROM := 6
const CLOSE_STEP := 0.72

## The first card's left, from one card to the next, a card's size (px), and whether its cost and arrow are close.
var x := PLATE_X
var step := PLATE_STEP
var px := int(CARD_PX)
var close := false


## The places of a hand of `n`.
static func of(n: int) -> FwHandLayout:
	var l := FwHandLayout.new()
	if n <= PLATE_MOST:
		return l
	var wide := WIDE.y - WIDE.x
	l.x = WIDE.x
	l.close = n >= CLOSE_FROM
	if l.close:
		l.px = mini(l.px, floori(wide / (1.0 + (n - 1) * CLOSE_STEP)))
	l.step = floori((wide - l.px) / (n - 1))
	return l
