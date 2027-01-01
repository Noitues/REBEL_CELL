class_name RaidAtHandLook
extends Resource
## Times and sizes of "the raid is at hand" (`content/config/raid_at_hand_look.tres`; docs/storyboards/transitions/F1_raid_at_hand.md and F7). px are of a
## 1280x720 screen, times seconds from the start of F1: from, to. Read-only.

@export_group("First raid")
## Heat runs into the mark; the knock at it; the city goes dark and its lamps out; the picture makes room for their start.
@export var heat: Vector2 = Vector2(0.0, 0.3)
@export var knock: Vector2 = Vector2(0.3, 0.55)
@export var dark: Vector2 = Vector2(0.3, 0.5)
@export var room: Vector2 = Vector2(0.0, 0.6)
## The dashes fill in; the crosshair closes. Each further target comes `next` later.
@export var line: Vector2 = Vector2(0.75, 1.35)
@export var aim: Vector2 = Vector2(1.35, 1.55)
## Their order lands, its stamp, the verb; all stands.
@export var order: float = 1.7
@export var stamp: float = 2.0
@export var verb: float = 2.5
@export var ends: float = 3.0

@export_group("Later raids")
@export var later_heat: Vector2 = Vector2(0.0, 0.2)
@export var later_knock: Vector2 = Vector2(0.2, 0.4)
@export var later_dark: Vector2 = Vector2(0.2, 0.35)
@export var later_room: Vector2 = Vector2(0.0, 0.45)
@export var later_line: Vector2 = Vector2(0.35, 0.75)
@export var later_aim: Vector2 = Vector2(0.75, 0.9)
@export var later_order: float = 1.05
@export var later_stamp: float = 1.25
@export var later_verb: float = 1.05
@export var later_ends: float = 1.6

@export_group("Every raid")
@export var next: float = 0.3
## Straight from a run (F7): the first time the picture goes near what the run won, it lights up there, then F1 starts and draws back with its `room`.
@export var near: Vector2 = Vector2(0.0, 0.4)
@export var won: Vector2 = Vector2(0.35, 0.85)
@export var won_takes: float = 1.1
## Later: it lights up where it is, seen from the whole city.
@export var later_won: Vector2 = Vector2(0.15, 0.55)
@export var later_won_takes: float = 0.6
## Near it: where it is on the screen (px), and metres across.
@export var near_px: Vector2 = Vector2(660, 390)
@export var near_wide: float = 5000.0
## Something slaps on: seconds, and its size at first.
@export var slap: float = 0.18
@export var slap_from: float = 1.35

@export_group("Marks (px)")
## The line keeps so far from their sign and from the place; a dash and the step to the next; the arrow's head.
@export var clear: Vector2 = Vector2(22, 46)
@export var dash: Vector2 = Vector2(22, 56)
@export var head: float = 46.0
## The line and its head, in widths of the kit's hero stroke: it is the news. Laid into the streets (F2) it is one width, as the board has it.
@export var bold: float = 2.0
## When they want several places each has a thin dashed line instead: dash and step, its head; the last one's crosshair is so much larger.
@export var thin_dash: Vector2 = Vector2(15, 33)
@export var thin_head: float = 22.0
@export var last_cross: float = 1.35
## Its name is so much lower: it is our HQ, and its health is between.
@export var last_name: float = 13.0
@export var start_sign: float = 15.0
## The crosshair, wide and closed; the place's name under it.
@export var cross: Vector2 = Vector2(60, 27)
@export var name_under: float = 54.0
## Or over it, where their line comes from below.
@export var name_over: float = -40.0
@export var name_px: int = 17
@export var name_edge: int = 7
## The ring of the knock grows from, to.
@export var ring: Vector2 = Vector2(18, 68)
## Where their order lies, in the raid too; right edge and middle of the verb.
@export var order_at: Vector2 = Vector2(18, 18)
@export var verb_at: Vector2 = Vector2(1236, 648)
@export var verb_tilt: float = -2.0


## Problems with the numbers (empty when valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["heat", "knock", "dark", "room", "line", "aim", "later_heat", "later_knock", "later_dark", "later_room", "later_line", "later_aim", "won", "later_won", "near"]:
		var v: Vector2 = get(key)
		if v.y <= v.x:
			errors.append("Raid at hand: %s must end after it starts." % key)
	if ends < maxf(verb, stamp) or later_ends < maxf(later_verb, later_stamp):
		errors.append("Raid at hand: it must not end before the verb and the stamp are there.")
	if won_takes < maxf(won.y, near.y) or later_won_takes < later_won.y or near_wide <= 0.0 or bold <= 0.0:
		errors.append("Raid at hand: what was won must be lit before F1 starts; near_wide and bold must be above 0.")
	if dash.y <= dash.x or slap <= 0.0 or next < 0.0:
		errors.append("Raid at hand: dashes need gaps, slap must be above 0, next not below.")
	return errors
