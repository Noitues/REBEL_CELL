class_name PanelLook
extends Resource
## Look of the panels always within reach (docs/storyboards/transitions/group_panels.md). Pixels are those of a 1280 x 720 screen. How
## long they take is in ui_motion.tres (panel_open, panel_switch, panel_close).

@export_group("Tabs")
## The fixed place of the three stickers, proven free in every mode.
@export var tabs_at := Rect2(926, 0, 152, 52)
@export var tab_size := Vector2(48, 50)
@export var tab_gap := 4.0
## How much higher a closed tab hangs than the open one.
@export var tab_lift := 6.0
## Light of the tabs while none is open and the pointer is elsewhere.
@export_range(0.0, 1.0) var tab_rest := 0.86
@export var tab_sign := 11.0
@export var tab_letter := 14

@export_group("Picture behind")
## How dark the still picture is under a panel, and after the first of its two steps.
@export_range(0.0, 1.0) var dim := 0.7
@export_range(0.0, 1.0) var dim_first := 0.36
## The share of the opening at which the first and the second step come, and of the closing at which the light comes back.
@export var dim_steps := Vector2(0.12, 0.34)
@export var light_steps := Vector2(0.42, 0.72)

@export_group("Things")
## A thing starts this far above its place and this much larger.
@export var drop := 26.0
@export var loom := 0.05
## So far it overshoots its place before it lies still (px).
@export var over := 2.0
## The share of the opening over which the first beat and the second beat land.
@export var beat_first := Vector2(0.14, 0.68)
@export var beat_rest := Vector2(0.42, 1.0)
## The share of a switch or of the closing in which the old things are gone.
@export_range(0.0, 1.0) var gone_by := 0.35
## Light of what stands beside the main thing on CREW: the crew below, the lists at the right.
@export_range(0.0, 1.0) var aside := 0.72
