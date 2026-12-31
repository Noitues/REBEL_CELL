class_name RunEndLookData
extends Resource
## How a run ends (storyboards D3 DOWN, D4 TAKEN, H5 NOBODY LEFT): every time and look number of the run-end stage. The shipped
## values live in `content/config/run_end_look.tres`. Read-only at runtime.

## The end of a row's name for every run but the campaign's first: the same beats, more of them at once.
const AGAIN := "_again"
const PATH := "res://content/config/run_end_look.tres"

## Edge id -> part id -> [start, end] in seconds. A part eases from 0 to 1 between the two; `end` is when the edge is at rest.
@export var times: Dictionary = {}

@export_group("The house")
## BU round the house that its signs and facade kits stand out by.
@export var house_pad := 1.6
## BU of its side walls' own depth (never as far as the neighbour).
@export var house_side := 0.12
## One floor (BU): lights change floor by floor.
@export var floor_bu := 1.9
## Our windows: mostly lamp light, one cooler, one pink room.
@export var warm_windows: Array[Color] = []
@export var window_gain := 1.0
@export var trim_gain := 1.0
## What is left of a light that is out, and how strong the last corporate sign burns.
@export var out_share := 0.03
@export var sign_gain := 10.0
## The lamp over our door: colour, energy, reach (BU), how far in front of the wall and over the ground (BU).
@export var door_color := Color.WHITE
@export var door_energy := 17.0
@export var door_range := 26.0
@export var door_out := 4.0
@export var door_up := 3.0
## Our neon: one colour per sign, the tube's thickness and strength, the least and the greatest size of a sign (BU).
@export var neon_colors: Array[Color] = []
@export var neon_tube_bu := 0.3
@export var neon_gain := 4.0
@export var neon_size_bu := Vector2(1.8, 3.6)
## The lit rooms behind the blank street wall: bay and floor (BU), a pane's size, the first pane over the ground, the wall's free
## edge, how far panes stand out, and the share of bays that are lit.
@export var pane_pitch := Vector2(1.15, 1.1)
@export var pane_size := Vector2(0.78, 0.74)
@export var pane_first := 0.9
@export var pane_edge := 0.5
@export var pane_out := 0.14
@export var pane_lit := 0.9
## How far a row of panes climbs to clear a sign (BU).
@export var pane_step := 0.1
## How bright those panes are.
@export var pane_gain := 14.0

## Their boards painted over: the paint, and how far it goes past the board (BU).
@export var board_paint := Color(0.05, 0.03, 0.07)
@export var board_over := 0.12
## How strong light in the air is, its reflection in the wet road, and how far that is pressed together (share of the height).
@export var wet_press := 0.45
@export var air_gain := 0.12
@export var wet_gain := 2.2
## Half the height of the lime line on the roof edge (BU).
@export var roof_line_bu := 0.13
## Our spray-painted mark: its side (BU) and brightness.
@export var mark_bu := 2.7
@export var mark_gain := 2.4
## Our lights come up in so many hard steps; a tube flickers for `catch_s` seconds as its step catches.
@export var steps := 4.0
@export var catch_s := 0.12
## Once their lights are out: how bright the picture is in the dark moment, and at rest (shares), and what is left of the street lamps
## near the house (`near_bu` round it).
@export var taken_dark := 0.4
@export var taken_rest := 0.72
@export var near_lamps := 0.3
## What is left of the other houses' windows: once ours burns, and round their last sign.
@export var rest_windows := 0.45
@export var rest_windows_down := 0.3
## The dark at the left edge while the camera is still far (its strength and width, share of the picture): the near house there is bare.
@export var edge_dark := 0.9
@export var edge_wide := 0.2
@export var near_bu := 26.0

@export_group("The camera")
## The house we took fills this share of the picture's height, its middle here (shares of the picture).
@export var hero_high := 0.61
@export var hero_at := Vector2(0.38, 0.52)
## How far the camera creeps in while the house changes hands (share of its distance).
@export var creep := 0.05

## A lost run: how bright the street is once the fight has fallen away, and at the end (shares of its own brightness).
@export var dark_first := 0.45
@export var dark_last := 0.16

## A lost run: their last sign fills this share of the height, its middle here (shares of the picture); its light on wall and road
## (energy, BU out of the wall), its picture in the wet road (strength, how much longer, how near to the wall: 0 at its foot, 1 mirrored).
@export var sign_high := 0.135
@export var sign_at := Vector2(0.24, 0.21)
## A lamp post nearer to the middle than this (shares of the photo's width) is taken away from under the word. What is left of the
## lamps' glowing heads.
@export var post_clear := 0.55
@export var dead_heads := 0.03
@export var sign_energy := 5.0
@export var sign_lamp_out := 3.0
@export var sign_wet := 1.6
@export var wet_smear := 1.8
@export var wet_near := 0.05

@export_group("In the World")
## Their name on the roof of the house (BU: wide at most, high, over the roof line), its colour, how strong it burns, and what it throws on the front.
@export var name_wide_bu := 6.4
@export var name_least_bu := 3.0
## On a tower's wall it hangs no higher than this (BU): over it is the Heat line.
@export var name_top_bu := 11.4
@export var name_high_bu := 1.9
@export var name_up_bu := 0.35
@export var name_color := Color(0.12, 0.95, 0.58)
@export var name_gain := 2.4
@export var name_shine := 0.9
## So much of a house is looked at from its foot up (BU): a tower's rest goes on over the picture. It fills this share of the picture's height, its
## middle here (shares of the picture), when the run was lost and when it was won.
@export var world_seen_bu := 13.0
@export var world_high := 0.8
## We stopped: the ground of the next campaign comes on in so many seconds.
@export var new_ground: float = 1.4
@export var world_down_at := Vector2(0.22, 0.53)
@export var world_taken_at := Vector2(0.36, 0.53)
## What our door lamp throws on the front we took, and how high it hangs (metres).
@export var world_door_shine := 0.8
@export var world_door_up := 6.0
## How far our windows and neon stand out of the front (BU): farther than its relief.
@export var world_out_bu := 0.75
## The World has no lamps and no picture effects: what is left there of the brightness of our panes and roof line, our tubes, our mark.
@export var world_gain := Vector3(0.1, 0.09, 0.5)

@export_group("The person")
## The photo (px at 1080 lines), its tilt, its gap to the door, the size it drops from.
@export var photo_px := Vector2(250, 310)
@export var photo_tilt := -5.0
@export var photo_gap_px := 70.0
@export var drop_from := 1.35
## The word under the name: lettering step, tilt, how far its middle hangs under the photo's foot (px at 1080).
@export var word_px := 64.0
@export var word_tilt := 3.0
@export var word_under_px := 76.0
## The word falls out of the picture in this long as the camera goes up to the city (s).
@export var word_off_s := 0.4
## A page comes over the street: seconds until photo and word have made room, and how much darker the street is under it.
@export var aside_s := 0.55
## What was taken from it: its size beside the runner's photo and behind it, how much it grows on the way, how far beside the photo it stops (photo widths), how long
## it takes to slip behind it (s).
@export var piece_scale := 0.8
@export var piece_small := 0.45
@export var piece_lift := 0.12
@export var piece_beside := 1.1
@export var tuck_s := 0.35
## By this share of its way it is as low as it gets: down first, then across.
@export var piece_down := 0.6
## Before it comes TAKEN stands alone this long after its last beat (s).
@export var page_after := 0.7
## The same after every run but the campaign's first; its rows of `times` end in `AGAIN`, and the papers come and go in `aside_again_s`, the piece in `tuck_again_s`.
@export var page_after_again := 0.45
@export var aside_again_s := 0.35
@export var tuck_again_s := 0.2
@export_range(0.0, 1.0) var aside_dark := 0.34
## How far a landing knocks the picture (px at 1080) and for how long (s).
@export var knock_px := 4.0
@export var knock_s := 0.12

## A lost runner's photo: where its middle stands (share of the height).
@export var down_photo_at := 0.44
## The bits of the falling fight (px at 1080).
@export var fight_cell_px := 30.0

@export_group("The words round it")
## The verb's room from the lower right corner (px at 1080).
@export var verb_margin_px := Vector2(70, 60)
## The verb pressed: seconds up, seconds down, and its size at the top.
@export var press_lift_s := 0.09
@export var press_slam_s := 0.06
@export var press_grow := 1.14
## What is said while the run ends stands so far down (px of the 1080-line board): under the Heat line.
@export var talk_px := 114.0

@export_group("Nobody left, we stop")
## The row of photos: how many at most, a photo's scale in it, the gap between two (share of a photo), where it stands (share of the
## height), how each leans off the row's tilt (degrees), and how far one comes in (px at 1080).
@export var row_most := 8
@export var row_scale := 0.62
@export var row_gap := 0.16
@export var row_at := 0.4
@export var row_lean := 3.5
@export var row_slide_px := 900.0
## How close over our HQ the camera comes up out of the street (share of the city view's width at rest).
@export var city_close := 0.2
## Where the row of the lost hangs once the city lies under it (share of the height): clear of our ground.
@export var last_row_at := 0.15
## We stop: the photos of the living, their scale where there is room, the share of the width the whole row may take, and where it lies (share of
## the height): over the corporation's ground, not ours.
@export var stop_scale := 0.95
@export_range(0.1, 1.0) var stop_wide := 0.8
@export var stop_row_at := 0.3
## The last house with light: half its width and its height, the radius of its light on the streets (px at 1080) and how strong that is in its middle.
@export var last_house_px := Vector2(10, 17)
@export var last_halo_px := 120.0
@export var last_halo := 0.7

@export_group("Out of the Core")
## Air round the window as the camera is out of it.
@export var core_air: float = 1.6
## How far it falls: to this share of the height, but not under so many metres; and so many metres clear of its strands.
@export var core_low: Vector2 = Vector2(0.6, 60.0)
@export var core_off: float = 60.0
## How far down it looks then (degrees), and its lens.
@export_range(0.0, 89.0) var core_down: float = 27.0
## So far past the Core it looks (degrees): the Core at the side, the city beside it.
@export var core_aside: float = 34.0
@export var core_lens: float = 84.0
## The share of the fall in which it tips over, and how late it gains speed.
@export_range(0.05, 1.0) var core_tips: float = 0.6
@export var core_heavy: float = 1.4
## Out of the last room the camera goes so far: 1 = to its door.
@export var core_through: float = 1.6


static var _shipped: RunEndLookData = null

@export_group("The safety net")
## Photo and word slip so far down (share of the height) and tilt so much (degrees) before the photo is pulled back up; it goes past its place by
## about `pull_over` of that way. The size of the word at rest.
@export var slip_deep := 0.42
@export var slip_tilt := 9.0
@export var pull_over := 0.16
@export var caught_px := 44.0


## The shipped look (loaded once, then cached).
static func shipped() -> RunEndLookData:
	if _shipped == null:
		_shipped = load(PATH) as RunEndLookData
	return _shipped


## How far part `part` of edge `edge` is at `t` seconds: 0 before it, 1 after it (also when the edge has no such part: 0).
func part(edge: StringName, part_id: StringName, t: float) -> float:
	var row: Dictionary = times.get(String(edge), {})
	if not row.has(String(part_id)):
		return 0.0
	var w: Array = row[String(part_id)]
	if t >= float(w[1]):
		return 1.0
	return clampf((t - float(w[0])) / maxf(float(w[1]) - float(w[0]), 0.0001), 0.0, 1.0)


## The row of `edge` for a run that is not the campaign's first: its own when it has one.
func row_again(edge: StringName) -> StringName:
	var again := StringName(String(edge) + AGAIN)
	return again if times.has(String(again)) else edge


## When edge `edge` is at rest (s).
func length(edge: StringName) -> float:
	var out := 0.0
	for w: Array in (times.get(String(edge), {}) as Dictionary).values():
		out = maxf(out, float(w[1]))
	return out


## Problems of this look. Empty when sound.
func validate() -> PackedStringArray:
	var errs := PackedStringArray()
	for edge: String in times:
		for p: String in times[edge]:
			var w: Array = times[edge][p]
			if w.size() != 2 or float(w[1]) < float(w[0]):
				errs.append("times.%s.%s is not [start, end]" % [edge, p])
	if warm_windows.size() != 4:
		errs.append("warm_windows needs 4 colours")
	if neon_colors.is_empty():
		errs.append("neon_colors is empty")
	if core_low.x <= 0.0 or core_low.x > 1.0 or core_low.y < 0.0:
		errs.append("core_low is not (a share of the height, metres)")
	if core_lens <= 0.0 or core_lens >= 180.0:
		errs.append("core_lens is no lens")
	if page_after_again < 0.0 or aside_again_s <= 0.0 or tuck_again_s <= 0.0:
		errs.append("the times of a later run must be longer than 0")
	return errs
