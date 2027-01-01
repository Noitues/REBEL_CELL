class_name RaidEndLookData
extends Resource
## The look numbers of how a slow-burn raid ends: the house at the site, the report, the spoils. Art-owned: tune
## `content/config/raid_end_look.tres`, never the views. Lengths are metres of city, times seconds, unless they say otherwise.

@export_group("House")
## A site's house: how wide its front is, how deep it is, how high its shop floor and each floor over it are; how many of those.
@export var site_size: Vector2 = Vector2(46, 30)
@export var site_floor: Vector2 = Vector2(11.5, 10.0)
@export_range(1, 12) var site_floors: int = 2
## The same of the HQ: the tallest house near it.
@export var hq_size: Vector2 = Vector2(48, 36)
@export var hq_floor: Vector2 = Vector2(12.0, 8.4)
@export_range(1, 12) var hq_floors: int = 7
## How wide one bay of a wall is, about: a window each.
@export var bay: float = 11.0
## How far its corners stray from true, so that no line is a ruler's.
@export var wobble: float = 0.16
## Half an ink line on it, and the line round each of its parts.
@export var ink_line: float = 0.1
@export var ink_round: float = 0.2
## It keeps this far from the pavement's edge of every street of the raid.
@export var set_back: float = 0.5
## How far before its front its windows light the wet ground.
@export var light_far: float = 30.0
## The colour of its walls, of its trim, of its iron.
@export var wall: Color = Color("#7d6a70")
@export var wall_hq: Color = Color("#5f6980")
@export var trim: Color = Color("#8d8478")
@export var iron: Color = Color("#3c4048")
## Its lamps: ours, theirs, fire (what shines, before it blooms).
@export var amber: Color = Color("#ffcb70")
@export var cold: Color = Color("#d8f4ff")
@export var flame: Color = Color("#ff9a3a")
## How far (0 to 1) a fire's light on the road goes from `flame` to `amber`.
@export var flame_pale: float = 0.5
## Its flames: how much larger than its window one is (across, up), and how many of its windows have one (0 to 1). Its smoke: how high (metres), how many clouds, their colour.
@export var flame_size: Vector2 = Vector2(3.3, 5.2)
@export var flame_some: float = 0.8
@export var smoke_high: float = 62.0
@export var smoke_clouds: int = 22
@export var smoke_tone: Color = Color("#3b3233")
## The searchers' light out of its door: how strong on the wet street, and how strong and how far (metres) on who stands there.
@export var cold_spill: float = 2.4
@export var cold_on_units: float = 1.5
@export var cold_far: float = 34.0
## Our sign on the HQ.
@export var hq_sign: Color = Color("#ff3d9a")
## Each kind of site: the colour of its neon, and of its awning.
@export var trade: Dictionary = {
	"GARAGE": [Color("#ff7a2e"), Color("#7a3a22")],
	"MARKET": [Color("#8dff4a"), Color("#2f6b46")],
	"RADIO": [Color("#3fd0ff"), Color("#2c4a6b")],
	"FREIGHT": [Color("#ffb02e"), Color("#6b4a22")],
	"HARBOR": [Color("#38e0c0"), Color("#24565e")],
	"POWER": [Color("#ffe04a"), Color("#5e5230")],
	"HQ": [Color("#ff3d9a"), Color("#5a2348")],
}
## What stands about it, by name.
@export var paint: Dictionary = {
	"wash_red": Color("#a34a52"),
	"wash_grey": Color("#8fa3a8"),
	"wash_sand": Color("#c9b48a"),
	"wash_blue": Color("#4a6f86"),
	"bin_green": Color("#35564a"),
	"bin_brown": Color("#6b4a2f"),
	"bin_blue": Color("#3f4a5e"),
	"crate": Color("#5e4632"),
	"crate_top": Color("#7a5a3a"),
	"felt": Color("#4a4650"),
	"tank": Color("#8a5f42"),
	"rust": Color("#b0623a"),
	"rust_top": Color("#9c5636"),
	"container": Color("#2d7f92"),
	"barrel": Color("#c9503a"),
	"barrel_yellow": Color("#d8a23a"),
	"stall": Color("#7fae4a"),
	"insulator": Color("#a8643c"),
	"warning": Color("#ffe04a"),
	"crane": Color("#b8862e"),
	"pole": Color("#5c4636"),
	"slab": Color("#77736e"),
}

@export_group("Ending")
## At the door: how much of the city is in the picture (metres; the HQ), and where across it the house stands (0 to 1).
@export var door_wide: float = 160.0
@export var door_wide_hq: float = 240.0
@export var door_at: float = 0.66
## Round the house everything holds back, so far (metres).
@export var door_quiet: float = 34.0
## Seconds from the camera's landing. Found: the windows turn, how long that takes, the cross, the report.
@export var found_turn: float = 0.2
@export var found_takes: float = 0.6
@export var found_cross: float = 0.9
@export var found_report: float = 1.3
## The HQ: the light climbs, for so long, the report. When none of it is left: its floors go out one by one from the street up and what was in them leaves as
## digits (`hq_falls`, `hq_falling`), our sign burns alone over the black house and goes last (`hq_out`), and it stands so until `hq_over`.
@export var hq_turn: float = 0.4
@export var hq_takes: float = 1.0
@export var hq_report: float = 1.7
@export var hq_out: float = 3.5
@export var hq_falls: float = 1.6
@export var hq_falling: float = 1.2
@export var hq_over: float = 4.7
## The sign blinks once, so long before it goes and so long.
@export var hq_blink := Vector2(0.45, 0.09)
## Meanwhile the quarter round it steps back by this share, so many metres from its middle, and the camera comes closer: so much of its picture is left.
@export_range(0.0, 1.0) var hq_hush: float = 0.8
@export var hq_hush_far: float = 52.0
@export_range(0.5, 1.0) var hq_closer: float = 0.78
## Their machines that are still under way come and stand round it: where (metres along its front and before it), from how far off, when the first
## comes, how long after it the next, and how long one is under way.
@export var hq_round: Array[Vector2] = [Vector2(-20, 20), Vector2(20, 24), Vector2(-46, 12), Vector2(0, 33), Vector2(47, 14), Vector2(-40, 34)]
## So many metres before its front nothing may stand in the way of the eye.
@export var hq_free: float = 16.0
@export var hq_from: float = 130.0
@export var hq_comes: float = 0.3
@export var hq_next: float = 0.22
@export var hq_runs: float = 1.4
## As the HQ falls: how many bursts of digits, from the ground up, and how high one digit is (share of half its width).
@export var hq_rings: int = 9
@export var hq_digit: float = 0.3
## Burned: the windows blow out, how long the fire takes hold, our loop, the report. `burned_lit`: how much of it burns before.
@export var burned_blow: float = 0.3
@export var burned_takes: float = 0.4
@export var burned_loop: float = 1.0
@export var burned_report: float = 1.4
@export var burned_lit: float = 0.12
## Held: our loop, the report.
@export var held_loop: float = 0.3
@export var held_report: float = 0.9
## Somebody stayed, or was caught: first what they still burn, then they go; how long that takes before the rest begins.
@export var person_burns: float = 0.4
@export var person_goes: float = 0.5
@export var person_takes: float = 1.5
## Then all but the catch itself (`person_goes` and `person_burns` keep their time) goes so many times as fast: the camera's way there and back, the rest
## of the scene, their report, the offers. x: the first time, y: when the player has seen a report before
## (the camera's ways and the offers stay at x).
@export var person_pace: Vector2 = Vector2(2.0, 5.0)
## Their light breaks up this far over the roof, this wide (radius), into digits this high (shares of a light's size).
@export var person_up: float = 1.1
@export var person_wide: float = 0.4
@export var person_digit: float = 0.5
## Our loop and their cross on the house (shares of its height on the screen).
@export var end_loop: float = 0.62
@export var end_cross: float = 0.34
## The choice stands this far from the house (px).
@export var choice_gap: float = 36.0

## Burned while they were on their way: when the first comes, how long it runs and from how far (metres), the next so much later, how many
## are seen; then our loop, the report.
@export var late_comes: float = 0.6
@export var late_runs: float = 0.5
@export var late_from: float = 60.0
@export var late_next: float = 0.2
## Houses before the street they run up sink so far round the middle of it (metres).
@export var late_open: float = 40.0
@export var late_seen: int = 3
@export var late_loop: float = 1.5
@export var late_report: float = 1.9
## A place that falls while the last raid goes on, once the camera is over the map: their cross, their stamp on the order, how long that takes, all of it.
@export var fell_cross: float = 0.1
@export var fell_stamp: float = 0.5
@export var fell_lands: float = 0.16
@export var fell_over: float = 0.9
## The board is left: the report down, the panels out, when the blueprint goes and is gone, all of it.
@export var leave_report: float = 0.2
@export var leave_panels: float = 0.35
@export var leave_plan: float = 0.3
@export var leave_planned: float = 0.7
@export var leave_over: float = 0.9
## The border of the blueprint as it goes (metres).
@export var leave_soft: float = 400.0

## The HQ fell, up to the case file: from the door to the map, on to the far stand, from which share of the way up the raid's asphalt is left out, when what stands in the
## streets sinks, the raid's light runs home, our ground goes out, all of it (seconds: from, to).
@export var lost_up: Vector2 = Vector2(0.2, 1.2)
@export var lost_far: Vector2 = Vector2(1.2, 3.4)
@export_range(0.0, 1.0) var lost_road: float = 0.5
@export var lost_things: Vector2 = Vector2(0.8, 1.2)
@export var lost_light: Vector2 = Vector2(1.0, 2.1)
@export var lost_dark: Vector2 = Vector2(1.9, 3.6)
@export var lost_over: float = 3.9

@export_group("Report")
## Their report on the raid (px at 1280 x 720): how wide, how high a row, its label and its value.
@export var report_wide: float = 460.0
@export var report_row: float = 48.0
@export var report_label_px: int = 19
@export var report_value_px: int = 31
## When it does what, in seconds from the paper's start: it is up, the evidence is counted, the HQ's row, how much later the person's, the verdict, a lost upgrade, all is told.
@export var report_up: float = 0.35
@export var report_counted: float = 0.75
@export var report_cost: float = 0.8
@export var report_next_row: float = 0.2
@export var report_verdict: float = 1.3
@export var report_lost: float = 1.5
@export var report_told: float = 1.8
## The paper comes while it is still shown how the raid ended, so that both are over together; never sooner than so long after the camera is there (seconds).
@export var report_soonest: float = 0.2
## How much faster it goes once the player has seen it in a raid before.
@export var report_again: float = 3.0
## How long a row takes to land and from what size it comes; how long the stamp does and from what size; how far the paper jumps under it (px).
@export var report_blow: Vector2 = Vector2(0.12, 1.55)
@export var report_stamp: Vector2 = Vector2(0.12, 2.2)
@export var report_knock: float = 3.0
## The most sheets that fly to the evidence row, and how long one flies.
@export var report_sheets: int = 15
@export var report_flight: float = 0.3
## How much of its light the city loses beside the paper, and how wide the site stays lit (px).
@export var report_dim: float = 0.5
@export var report_lit: float = 230.0
## Air between the paper and the house beside it, and the side of the photo in a person's row (px).
@export var report_air: float = 20.0
@export var report_face: float = 44.0

@export_group("Spoils")
## What may stay: half a sticker's side, the pencil's ring round a place it takes (px), and how many widths apart two at one place lie.
@export var keep_px: float = 36.0
@export var keep_ring: float = 19.0
@export var keep_apart: float = 1.5
## So far beside (their name) and over a site's sign whoever stands there reaches (in the sign's half): no sticker lies on them.
@export var keep_person: Vector2 = Vector2(2.5, 5.0)
## The words under one: how large (px), and how much air is between it and them.
@export var keep_word_px: int = 22
@export var keep_word_air: float = 10.0
## The heading, and the line that says what one does: how large, how wide at most (px).
@export var keep_head_px: int = 46
@export var keep_line_px: int = 15
@export var keep_line_wide: float = 128.0
## How strong the others are while one is pointed at.
@export var keep_rest: float = 0.6
## Seconds: from one sticker to the next, how long one lands, when the first turns over, how long that takes, when all lie there.
@export var keep_deal: float = 0.1
@export var keep_slap: float = 0.12
@export var keep_turn: float = 0.35
@export var keep_flip: float = 0.25
@export var keep_dealt: float = 0.65
## Seconds: the kept one goes flat, its work stands there, the others peel off.
@export var keep_press: float = 0.16
@export var keep_build: float = 0.4
@export var keep_peel: float = 0.3
## After an upgrade is picked: how long what was not picked falls, what was given up falls, how long the sheet rests then, and how long it drops (seconds).
@export var gain_fall: float = 0.2
@export var gain_give: float = 0.2
@export var gain_rest: float = 0.5
@export var gain_drop: float = 0.25
## How much of the raid the upgrade pick takes away (0 to 1): the map stays there behind it.
@export var gain_shade: float = 0.55
## At the door: how long after GET OUT the other choice comes (seconds).
@export var choice_next: float = 0.2


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key: String in ["site_size", "site_floor", "hq_size", "hq_floor"]:
		var v: Vector2 = get(key)
		if v.x <= 0.0 or v.y <= 0.0:
			out.append("%s: must be more than 0" % key)
	if bay <= 0.0:
		out.append("bay: must be more than 0")
	if not (0.0 < report_up and report_up < report_counted and report_counted <= report_cost and report_cost < report_verdict and report_verdict < report_lost and report_lost < report_told):
		out.append("report times are not in order")
	if keep_turn + keep_flip > keep_dealt or keep_flip <= 0.0 or keep_slap <= 0.0:
		out.append("keep times are not in order")
	if found_turn + found_takes > found_cross or found_cross >= found_report or hq_turn + hq_takes > minf(hq_report, hq_falls) or hq_falls + hq_falling > hq_out - hq_blink.x or hq_out >= hq_over or burned_loop >= burned_report or held_loop >= held_report or late_loop >= late_report or fell_cross >= fell_stamp or fell_stamp + fell_lands > fell_over or lost_far.x < lost_up.y or maxf(maxf(lost_far.y, lost_light.y), lost_dark.y) > lost_over or leave_plan >= leave_planned or maxf(leave_panels, leave_planned) > leave_over:
		out.append("ending times are not in order")
	if person_pace.x < 1.0 or person_pace.y < person_pace.x:
		out.append("person_pace")
	if report_again < 1.0:
		out.append("report_again")
	return out
