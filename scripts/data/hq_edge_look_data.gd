class_name HqEdgeLookData
extends Resource
## Times and sizes of the three sequences round their HQ (storyboards H1, H3, H6). Every beat is (start, end) in seconds from the
## sequence's first frame; sizes are px on the 1280x720 screen.

## The pairs that are a place or a size, not a time.
const PLACES: Array[String] = ["photo", "rider_at", "hero", "hero_at", "hero_wall", "overthrown_at", "verb_at", "report_at", "crew_at", "case_closed_at", "folder_at", "buttons_at"]

@export_group("H1: to their HQ, the first time")
@export var line_types := Vector2(0.0, 0.5)
@export var line_goes := Vector2(0.9, 1.1)
@export var way_in := Vector2(0.15, 2.6)
## When the look up begins, how long it takes to the first board, from one board to the next, and back to the whole tower.
@export var up_at: float = 3.1
@export var up_first: float = 0.4
@export var up_step: float = 0.24
@export var up_back: float = 0.45
## How long it halts at a board that is out, and at one that still burns.
@export var halt_out: float = 0.34
@export var halt_red: float = 0.14
## How much brighter a burning board flares as we pass (1: not at all), and for how long.
@export var flare: float = 1.9
@export var flare_seconds: float = 0.3
@export var strike_seconds: float = 0.2
## A board narrower than this (px) shows no strike: from the city it would be a blot.
@export var strike_least: float = 12.0
## The whole tower stands so long before we go to the gate; the way there; the photo slaps on after it; then the street may open.
@export var count_seconds: float = 0.7
@export var gate_seconds: float = 0.5
@export var slap_seconds: float = 0.2
@export var end_hold: float = 0.35

@export_group("H1: again")
@export var again_in := Vector2(0.1, 1.5)
@export var fallen_at: float = 1.5
@export var fallen_step: float = 0.1
@export var again_slap: float = 2.05
@export var again_end: float = 2.6

@export_group("H3: won")
@export var hero_out := Vector2(0.1, 0.65)
## The papers and cards before the ring fall as bits; then the ring breaks along the door's middle and the leaves run apart.
@export var fight_falls := Vector2(0.4, 1.15)
@export var leaves := Vector2(0.85, 1.4)
## From the tower's top down to the street, behind the dark.
@export var way_down := Vector2(1.65, 3.6)
@export var boards_out: float = 1.7
@export var board_step: float = 0.3
@export var gate_out: float = 3.2
## How much darker the whole picture is while nobody holds the tower.
@export var nothing_dark: float = 0.4
@export var ours_gate := Vector2(4.3, 4.6)
@export var ours_climb := Vector2(4.5, 6.05)
@export var street_ours := Vector2(4.55, 6.2)
@export var roof_at: float = 6.15
@export var hero_slap := Vector2(6.3, 6.5)
@export var taken_slap := Vector2(6.65, 6.83)
@export var taken_peel := Vector2(7.25, 7.5)
@export var way_out := Vector2(7.3, 9.2)
@export var front := Vector2(9.35, 11.8)
@export var row_at := Vector2(11.95, 13.5)
## At most so long between two photos of the row.
@export var row_step: float = 0.12
@export var overthrown := Vector2(13.9, 14.1)
@export var verb := Vector2(14.8, 15.0)

@export_group("H6: the case file")
@export var words_go := Vector2(0.0, 0.35)
## The papers leave the tower from the first second on, for so long; one falls so long at the least.
@export var snow_from: float = 0.05
@export var snow_leaves: float = 1.3
## Every seventh leaves up to so late: at rest a few still come down.
@export var snow_tail: float = 7.0
@export var snow_falls: float = 1.15
@export var sheet_lands := Vector2(1.5, 2.1)
@export var sticker_slap := Vector2(2.25, 2.43)
@export var rest_lands := Vector2(2.7, 2.95)
@export var won_buttons := Vector2(3.0, 3.2)
@export var folder_drops := Vector2(0.4, 0.85)
## Today's cover, stamp and notes, in this time.
@export var folder_plays := Vector2(0.9, 2.2)
@export var lost_buttons := Vector2(2.2, 2.4)
## So long a flat line of dust runs from under the folder.
@export var dust_seconds: float = 0.3

@export_group("Sizes")
@export var photo := Vector2(104, 132)
@export var rider_at := Vector2(92, 610)
@export var hero := Vector2(132, 168)
@export var hero_at := Vector2(250, 330)
@export var hero_wall := Vector2(420, 420)
@export var line_px: int = 26
@export var word_px: float = 56.0
@export var overthrown_px: float = 84.0
@export var overthrown_at := Vector2(985, 432)
@export var verb_px: float = 44.0
## A name under a photo, against the photo's height.
@export var name_share: float = 0.155
@export var verb_at := Vector2(1130, 648)
@export var row_left: float = 42.0
@export var row_right: float = 800.0
@export var row_foot: float = 684.0
## A slap starts so much larger; a landing knocks the picture so many px for so long.
@export var drop_from: float = 1.5
@export var knock_px: float = 5.0
@export var knock_seconds: float = 0.22
## Bits the fight falls apart into (px).
@export var bit_px: float = 13.0
## Metres: how far theirs is out at once, and how far our light runs over the whole city.
@export var all_out: float = 99999.0
@export var street_far: float = 1250.0
@export var city_far: float = 11000.0
## H6: how many papers fall; the report's place, width and turn; the two sheets beside it; the folder's place; the buttons' right lower corner.
@export var sheets: int = 950
@export var report_at := Vector2(828, 350)
@export var report_wide: float = 432.0
@export var report_turn: float = 7.0
@export var crew_at := Vector2(228, 66)
@export var crew_wide: float = 380.0
## The story's sheet lies under the crew's, so far below its edge; the story shows at most so high, then it scrolls.
@export var story_under: float = 6.0
@export var story_high: float = 250.0
## How dark the city goes under the sheets.
@export var under_sheets: float = 0.2
@export var case_closed_at := Vector2(880, 432)
@export var folder_at := Vector2(58, 34)
@export var folder_wide: float = 1130.0
@export var buttons_at := Vector2(1244, 694)


## When the cover lies open and their stamp comes down (seconds).
func stamp_seen() -> float:
	return lerpf(folder_plays.x, folder_plays.y, 0.55)


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for p in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = get(p["name"])
		if v is Vector2 and not p["name"] in PLACES and (v as Vector2).y <= (v as Vector2).x:
			out.append("%s: must end after it starts" % p["name"])
		elif v is float and float(v) <= 0.0:
			out.append("%s: must be more than 0" % p["name"])
	return out
