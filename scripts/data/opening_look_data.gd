class_name OpeningLookData
extends Resource
## Look of what opens (docs/storyboards/transitions/G3_new_tier.md): a new tier, and their HQ. Seconds from the start of the news, as
## (from, to); px of a 1280 x 720 screen; metres of the city.

const CONFIG_PATH := "res://content/config/opening_look.tres"

@export_group("A new tier")
## The camera steps back to the new REST; the shut ground wakes from our border; the lamps begin, each `apart` after the one before.
@export var back := Vector2(0.0, 0.6)
@export var wakes := Vector2(0.75, 1.3)
@export var lamps := 1.45
@export var apart := 0.15
@export var lamp := 0.2
@export var word := 2.1
## The same where no new place can be reached yet: nothing lights up that the word would wait for.
@export var word_alone := 0.35
## The word stays so long after the news are told, then goes.
@export var word_stays := 1.0
@export var word_goes := 0.2

@export_group("Their HQ")
@export var hq_back := Vector2(0.0, 0.5)
@export var hq_wakes := Vector2(0.35, 0.8)
@export var hq_lamps := 0.8
@export var hq_apart := 0.1
@export var lean := Vector2(1.5, 2.3)
## The stand before the whole helix: over the roofs of the street that runs at it (metres: east, up, south), the height of it that is looked at,
## and the lens.
@export var lean_eye := Vector3(-3060, 400, 230)
@export var lean_at := 385.0
@export var lean_lens := 71.0
## The rest of the map is gone after this share of the way there, and comes back over the same share.
@export var clears := 0.2
## Its five lengths flare one after the other, from the foot up; each shows the sign and the name of its power.
@export var lengths := 2.1
@export var length_apart := 0.13
@export var flare := 0.22
@export var flares := 2.4
@export var names_off := 150.0
## Then the camera goes on down to the foot, where the gate opens.
@export var down := Vector2(3.15, 3.65)
@export var gate_eye := Vector3(-3146, 78, -580)
@export var gate_at := 52.0
@export var gate_lens := 62.0
@export var gate := Vector2(3.55, 3.95)
## It knocks the picture so far (px) as it splits, for so long.
@export var gate_knock := 5.0
@export var gate_shakes := 0.12
@export var our_lamp := 3.9
@export var hq_word := 4.15
@export var home := Vector2(4.95, 5.6)

@export_group("The word")
## It comes down from so much larger in `slap` and knocks the picture so far; where it stands from the middle of the new places, and over the gate.
@export var slap := 0.1
@export var large := 1.5
@export var knock := 3.0
@export var word_at := Vector2(0, -90)
@export var hq_word_at := Vector2(0, 190)


static func shipped() -> OpeningLookData:
	return load(CONFIG_PATH) as OpeningLookData


## What is wrong with it, by name; empty: nothing.
func validate() -> PackedStringArray:
	var bad := PackedStringArray()
	for beat: StringName in [&"back", &"wakes", &"hq_back", &"hq_wakes", &"lean", &"down", &"gate", &"home"]:
		var span: Vector2 = get(beat)
		if span.x < 0.0 or span.y <= span.x:
			bad.append("%s: does not end after it begins" % beat)
	if lean.y > down.x or down.y > home.x:
		bad.append("lean, down, home: a move begins before the one before it ends")
	for k: StringName in [&"lamp", &"flare", &"slap", &"clears", &"lean_lens", &"gate_lens"]:
		if float(get(k)) <= 0.0:
			bad.append("%s: not above 0" % k)
	return bad
