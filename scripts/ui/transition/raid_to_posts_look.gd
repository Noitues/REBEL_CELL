class_name RaidToPostsLook
extends Resource
## Times of "to the posts": the city tips until it is the raid's table (`content/config/raid_to_posts_look.tres`; docs/storyboards/transitions/F2_city_to_posts.md).
## Seconds from its start: from, to. Read-only.

## The camera's way from the slant to the raid's own stand; then it is dead still until all of it ends.
@export var tilt: float = 1.1
@export var ends: float = 1.5
## The raid's light runs out from the site (metres it gets to), slow at first by `bend`.
@export var light: Vector2 = Vector2(0.05, 0.85)
@export var reach: float = 9000.0
@export var bend: float = 2.2
## Their stroke lies down into the streets; what stands in the streets comes up.
@export var line: Vector2 = Vector2(0.1, 0.9)
@export var things: Vector2 = Vector2(0.8, 1.05)
## The photos drop into their coins; the Heat line lifts out (px); the city's coins go when the raid's own marks come.
@export var photos: Vector2 = Vector2(0.0, 0.14)
@export var heat: Vector2 = Vector2(0.0, 0.25)
@export var heat_lift: float = 80.0
@export var coins: Vector2 = Vector2(0.45, 0.8)
@export var board: Vector2 = Vector2(1.1, 1.4)


## Problems with the numbers (empty when valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["light", "line", "things", "photos", "heat", "coins", "board"]:
		var v: Vector2 = get(key)
		if v.y <= v.x or v.y > ends:
			errors.append("To the posts: %s must end after it starts and before all ends." % key)
	if tilt <= 0.0 or tilt > ends or reach <= 0.0 or bend <= 0.0:
		errors.append("To the posts: tilt, reach and bend must be above 0, and the camera must stand before all ends.")
	return errors
