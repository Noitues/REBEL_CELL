class_name HqEdgeLookData
extends Resource
## Times and sizes of the three sequences round their HQ (storyboards H1, H3, H6). Every beat is (start, end) in seconds from the
## sequence's first frame; sizes are px on the 1280x720 screen.

## The pairs that are a place or a size, not a time.
const PLACES: Array[String] = ["photo", "rider_at", "hero", "hero_at", "hero_wall", "overthrown_at", "verb_at", "report_at", "crew_at", "ours_at", "folder_at", "buttons_at", "button_px", "car", "car_speed"]

@export_group("H1: to their HQ, the first time")
@export var line_types := Vector2(0.0, 0.5)
@export var line_goes := Vector2(0.9, 1.1)
@export var way_in := Vector2(0.1, 2.15)
## At which share of the way in it waits when the street is not built yet.
@export var waits: float = 0.35
## At which share of the way in it is over the roofs of their street and goes down into it.
@export var way_over: float = 0.62
## When the look up begins, how long it takes to the lowest length, from one length to the next, and back to the whole Core.
@export var up_at: float = 2.3
@export var up_first: float = 0.3
@export var up_step: float = 0.17
@export var up_back: float = 0.35
## How long it halts at a length that is dark, and at one that still burns.
@export var halt_out: float = 0.32
@export var halt_red: float = 0.1
## How much brighter a burning length flares as we pass (1: not at all), and for how long.
@export var flare: float = 1.9
@export var flare_seconds: float = 0.25
@export var strike_seconds: float = 0.2
## A length narrower than this (px) shows no strike: from the city it would be a blot.
@export var strike_least: float = 12.0
## The whole Core stands so long before we go to the gate; the way there; the photo slaps on after it; then the street may open.
@export var count_seconds: float = 0.4
@export var gate_seconds: float = 0.5
@export var slap_seconds: float = 0.2
@export var end_hold: float = 0.3

@export_group("H1: again")
@export var again_in := Vector2(0.02, 0.85)
@export var fallen_at: float = 0.8
@export var fallen_step: float = 0.08
@export var again_slap: float = 1.1
@export var again_end: float = 1.6

@export_group("H1: from the gate to the first rooms")
## How long the way back along the street is, past every room between them and the gate.
@export var in_seconds: float = 1.2
## At which share of it we are highest, and how high (metres): over every house on the way.
@export var in_over: float = 0.45
@export var in_high: float = 100.0
## The photos by the gate are gone when they are so much smaller.
@export var in_least: float = 0.3

@export_group("H3: won")
@export var hero_out := Vector2(0.1, 0.65)
## The papers and cards before the ring fall as bits; then the ring breaks along the door's middle and the leaves run apart.
@export var fight_falls := Vector2(0.4, 1.15)
@export var leaves := Vector2(0.85, 1.4)
## Out through the open door; it ends where the way down begins.
@export var way_through: float = 1.15
## From the Core's head down to the street, behind the dark.
@export var way_down := Vector2(1.65, 3.6)
@export var lengths_out: float = 1.7
@export var length_step: float = 0.3
@export var gate_out: float = 3.2
## So long until the street's light has drawn back into the Core.
@export var dark_seconds: float = 0.3
## How much darker the whole picture is while nobody holds it.
@export var nothing_dark: float = 0.4
@export var ours_gate := Vector2(4.3, 4.6)
@export var ours_climb := Vector2(4.5, 6.05)
@export var street_ours := Vector2(4.55, 6.2)
## The bridges between the strands, last.
@export var bridges := Vector2(5.9, 6.3)
@export var hero_slap := Vector2(6.3, 6.5)
@export var taken_slap := Vector2(6.65, 6.83)
@export var taken_peel := Vector2(7.75, 8.0)
@export var way_out := Vector2(7.8, 9.7)
@export var front := Vector2(9.75, 11.55)
## The edge of that light: warm as our lamps, not white (linear light).
@export var front_light := Color(0.62, 0.32, 0.08)
@export var row_at := Vector2(11.7, 13.25)
## At most so long between two photos of the row.
@export var row_step: float = 0.12
@export var overthrown := Vector2(13.65, 13.85)
@export var verb := Vector2(14.55, 14.75)

@export_group("H6: the case file")
@export var words_go := Vector2(0.0, 0.35)
## The papers leave the Core from the first second on, for so long; one falls so long at the least.
@export var snow_from: float = 0.05
@export var snow_leaves: float = 1.3
## Every seventh leaves up to so late, and then again and again: at rest a few always come down.
@export var snow_tail: float = 7.0
@export var snow_falls: float = 1.15
@export var sheet_lands := Vector2(1.5, 2.1)
@export var sticker_slap := Vector2(2.25, 2.43)
@export var rest_lands := Vector2(2.95, 3.2)
@export var won_buttons := Vector2(3.25, 3.45)
@export var folder_drops := Vector2(0.4, 0.85)
## Today's cover, stamp and notes, in this time.
@export var folder_plays := Vector2(0.9, 2.2)
@export var lost_buttons := Vector2(2.2, 2.4)
## So long a flat line of dust runs from under the folder.
@export var dust_seconds: float = 0.3
## The cars over the roofs come on, and stay.
@export var cars_come := Vector2(0.6, 2.0)
## So many degrees the wind turns a note on the folder, and a loose sheet.
@export var stir_note: float = 1.6
@export var stir_sheet: float = 0.5

@export_group("Sizes")
## How dark the photo of somebody we lost is (0 to 1).
@export_range(0.0, 1.0) var lost_dim: float = 0.55
## How far the door of the last fight's room is (metres).
@export var room_before: float = 12.0
## Half the width of the cross over a dead length, against the Core's width; the winner's photo hangs in the street at this height (metres).
@export var length_wide: float = 0.5
@export var hero_up: float = 420.0
@export var photo := Vector2(104, 132)
@export var rider_at := Vector2(92, 610)
@export var hero := Vector2(132, 168)
@export var hero_at := Vector2(250, 330)
@export var hero_wall := Vector2(420, 420)
@export var line_px: int = 26
@export var word_px: float = 56.0
@export var overthrown_px: float = 84.0
@export var overthrown_at := Vector2(900, 150)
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
## Metres: how far our light runs down their street, and over the whole city.
@export var street_far: float = 1250.0
@export var city_far: float = 11000.0
## While only sky is behind the Core (seconds) the light of the street goes back to its foot (metres): from there it runs over the city.
@export var to_foot := Vector2(8.42, 8.56)
@export var foot_far: float = 260.0
## H6: how many papers fall; the report's place, width and turn; the two sheets beside it; the folder's place; the buttons' right lower corner.
@export var sheets: int = 950
@export var report_at := Vector2(828, 350)
@export var report_wide: float = 432.0
@export var report_turn: float = 7.0
@export var crew_at := Vector2(228, 84)
@export var crew_wide: float = 380.0
## The story's sheet lies under the crew's, so far below its edge; the story shows at most so high, then it scrolls.
@export var story_under: float = 6.0
@export var story_high: float = 250.0
## How dark the city goes under the sheets.
@export var under_sheets: float = 0.2
## The stamp on their report: how large its letters are, how it leans (degrees). It lies where the sheet is empty.
@export var stamp_px: float = 34.0
@export var stamp_lean: float = 10.0
## Our word on the city, under the Core and between their papers: its middle and the size of its letters.
@export var ours_at := Vector2(500, 432)
@export var ours_px: float = 60.0
@export var folder_at := Vector2(58, 34)
@export var folder_wide: float = 1130.0
@export var buttons_at := Vector2(1090, 698)
## The two verbs under every file: the smaller and the larger one's letters (px), and the room between them.
@export var button_px := Vector2(30, 40)
@export var button_gap: float = 28.0
@export_group("The cars over the roofs")
@export var lanes: int = 22
@export var lane_cars: int = 26
## A lost city has fewer.
@export var lost_cars: float = 0.4
## Metres: a car's streak, long and thick; metres a second.
@export var car := Vector2(34, 4)
@export var car_speed := Vector2(45, 95)
@export var car_light: float = 1.3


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
