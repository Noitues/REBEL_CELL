class_name LevelChoiceLook
extends RootChoiceLook
## Look of a level that is given (docs/storyboards/transitions/G1_level.md), over that of a choice at our HQ. Seconds, and px of a 1280 x 720 screen.

@export_group("Level")
## The photo of the map turns into the one of the page over this share of the way.
@export var print_over := Vector2(0.1, 0.5)
## How the photo hangs on the page (degrees).
@export var tilt := 2.5
## The chosen talent flies so long from its offer to its place, and is so much larger halfway.
@export var throw := 0.16
@export var lift := 1.25
## After the blow of the large talent its small ones follow, so long after it and so far apart; each lights its place for `blink`.
@export var small_at := 0.16
@export var small_apart := 0.09
@export var blink := 0.05
## Then the level under the face: when, and the place that lights up (px of the page).
@export var tick_at := 0.42
## The notes not taken slide off one after the other, the lowest first, so far apart, and are gone when the new page is there: the page is never bare.
@export var slide_apart := 0.09
@export var tick_box := Rect2(334, 148, 112, 32)
## How long the new page is left to be read before the photo goes home.
@export var read := 0.45
