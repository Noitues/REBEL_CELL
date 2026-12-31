class_name RaidOverLook
extends Resource
## Times and sizes of "the raid is over: back to the city" (`content/config/raid_over_look.tres`; docs/storyboards/transitions/F6_raid_over.md). Times are
## seconds from its start: from, to. px are of a 1280x720 screen. Read-only.

@export_group("Camera")
## Down beside the site; still while it goes dark; back to the whole city: seconds of the three.
@export var down: float = 0.65
@export var still: float = 0.6
@export var back: float = 0.85
## From the street of the raided house: so much longer on the way out, and all that follows is so much later. What stood in the street and its asphalt go when the
## camera is so high (share of the way).
@export var up: float = 0.75
@export_range(0.0, 1.0) var up_things: float = 0.5
## Beside the site: where it is on the screen, and metres across.
@export var near_px: Vector2 = Vector2(660, 390)
@export var near_wide: float = 5000.0

@export_group("Papers")
## Their report is put away: down; the panels over the nearest edge, so many px beyond it.
@export var papers: Vector2 = Vector2(0.0, 0.25)
@export var clear: float = 40.0

@export_group("City")
## The blueprint fades; what stood in the streets sinks; the raid's light runs back to the site (metres it starts from).
@export var plan: Vector2 = Vector2(0.0, 0.4)
@export var things: Vector2 = Vector2(0.0, 0.3)
@export var light: Vector2 = Vector2(0.0, 0.65)
@export var reach: float = 9000.0
## The lost quarter goes dark, the outer streets first; who was taken goes out with it, at this share of the way.
@export var dies: Vector2 = Vector2(0.7, 1.25)
@export_range(0.0, 1.0) var taken_at: float = 0.6
## What has gone dark shows how it burned: the scar comes, and the smoke over it.
@export var scar: Vector2 = Vector2(1.25, 1.9)
## The city's hush lifts.
@export var lifts: Vector2 = Vector2(2.0, 2.4)

@export_group("Marks")
## The Heat line comes; our HQ's bars break.
@export var heat: Vector2 = Vector2(1.75, 2.0)
@export var bars: Vector2 = Vector2(1.9, 2.2)
## Photos come out of their coins; they walk home, each `next` after the one before, on an arc so many px high.
@export var photos: Vector2 = Vector2(0.53, 0.65)
@export var home: Vector2 = Vector2(2.1, 2.5)
@export var next: float = 0.1
@export var arc: float = 40.0
## The city is the player's again: this long after the last one is home.
@export var ends_after: float = 0.1
## From the campaign's second raid on all of it runs so many times as fast.
@export var pace_again: float = 1.75
## Our pencil on the place: half the cross, the loop's radii.
@export var cross: float = 24.0
@export var loop: Vector2 = Vector2(44, 34)


## Problems with the numbers (empty when valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["papers", "plan", "things", "light", "dies", "scar", "lifts", "heat", "bars", "photos", "home"]:
		var v: Vector2 = get(key)
		if v.y <= v.x:
			errors.append("Raid over: %s must end after it starts." % key)
	if scar.x < dies.y or scar.y > home.y:
		errors.append("Raid over: the scar comes when the quarter is dark, and before all ends.")
	if minf(minf(down, still), minf(back, near_wide)) <= 0.0:
		errors.append("Raid over: down, still, back and near_wide must be above 0.")
	if pace_again < 1.0:
		errors.append("Raid over: a later raid must not take longer than the first (pace_again).")
	if up < 0.0:
		errors.append("Raid over: up must not be below 0.")
	if light.y > dies.x or dies.y > down + still:
		errors.append("Raid over: the raid's light must be gone before the quarter dies, and it dies while the camera is still.")
	return errors
