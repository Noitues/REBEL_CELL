class_name EdgeLook
extends Resource
## The look and the waits of the edges between screens (`content/config/edge_look.tres`): the city's night haze, what flies over it, and
## how long a still cover may stay silent. Lengths are px on a 720 px tall screen. The seconds of the moves are in `ui_motion.tres`
## (`edge_out`, `edge_in`). Read-only.

@export_group("Haze")
## The three steps of the haze, thin to full, and how much of the screen each one hides.
@export var haze: PackedColorArray = PackedColorArray([Color("#1c2842"), Color("#111a2d"), Color("#080d1a")])
@export var hides: Vector3 = Vector3(0.55, 0.86, 1.0)
## How far each step stands behind the one before it, and how high its billows are (shares of the screen's height).
@export var step_gap: float = 0.13
@export var billow: float = 0.3
## How long a billow is (px).
@export var billow_px: float = 340.0
## The spray at a step's edge: how far single grains stray (share of the height) and how big one is (px).
@export var spray: float = 0.035
@export var grain_px: float = 1.5
## The grain on the haze itself (share of its brightness) and the ink line along a step's edge (share of the height; its darkness).
@export var grain: float = 0.22
@export var ink_wide: float = 0.007
@export var ink: float = 0.75
## Windows brighter than x go under last and come back first; y is how much later (share of the height).
@export var windows: Vector2 = Vector2(0.55, 0.4)
## The full cover: how far one bank stands above the next, and how far down its lit edge is sprayed (shares of the height).
@export var bank_high: float = 0.17
@export var bank_spray: float = 0.15
## How far the banks still rise while the cover closes (share of the height).
@export var slide: float = 0.35
## The streets' neon at the banks' feet: its colours (never our pink, which is only ours), how strong and how high it glows (px).
@export var neon: PackedColorArray = PackedColorArray([Color("#ff9a3c"), Color("#3fd0d8"), Color("#e0413a"), Color("#8fd14a")])
@export var neon_seen: float = 0.5
@export var neon_high: float = 34.0
## The roofs between the banks: their colour, a house's width, their lowest and highest (px), their windows (px, how many are lit).
@export var roof: Color = Color("#0a1020")
@export var window: Color = Color("#ffd58a")
@export var roof_px: float = 26.0
@export var roof_high: Vector2 = Vector2(16, 92)
@export var window_px: Vector2 = Vector2(5, 7)
@export var window_lit: float = 0.2
## Slivers torn off the banks' edges: how much of an edge has one (0 to 1), how long and how high over it they hang (px).
@export var wisps: float = 0.34
@export var wisp_px: float = 84.0
@export var wisp_high: float = 16.0
## A word said on the way (`EdgePlan.says_on_the_way`), in the middle of the picture (px of a 720 high screen).
@export var said_px: float = 40.0
## The way out of the game never holds the window longer than this (s).
@export var quit_most: float = 0.6
## STILL: how much of the thin step lies over the picture.
@export var still_hides: float = 0.62

@export_group("Carried")
## A picture lifts: its size at the full cover and its hard shadow (px).
@export var lift: float = 1.06
@export var lift_shadow: Vector2 = Vector2(5, 7)
## A place: its light's colour, the hard rings round the block (sizes as shares of the block; how strong each is).
@export var place_light: Color = Color("#f484c0")
@export var place_rings: Vector3 = Vector3(3.2, 2.2, 1.45)
@export var place_rings_seen: Vector3 = Vector3(0.10, 0.2, 0.42)
## The smallest a place's block is drawn (px), so that it can be followed from high up.
@export var place_least: float = 16.0

@export_group("Waits")
## Seconds a still cover may stay without a word, the word's size (px) and its place (shares of the screen).
@export var says_after: float = 1.2
@export var says_px: int = 17
@export var says_at: Vector2 = Vector2(0.5, 0.86)
## Frames the full cover is shown before the scene changes under it, and the fewest the new scene gets.
@export var show_frames: int = 2
## The longest step (s) one frame moves a camera or an edge by: after a stall the move goes on, it does not jump.
@export var longest_step: float = 0.2


## Problems with the numbers (empty when valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if haze.size() != 3:
		errors.append("Edge look: haze needs three steps.")
	if neon.size() != 4:
		errors.append("Edge look: neon needs four colours.")
	if hides.z < 1.0:
		errors.append("Edge look: the last step of the haze must hide the screen (hides.z = 1).")
	if grain_px <= 0.0 or billow_px <= 0.0 or roof_px <= 0.0 or wisps <= 0.0 or wisp_px <= 0.0 or wisp_high <= 0.0 or window_px.x <= 0.0 or window_px.y <= 0.0:
		errors.append("Edge look: grain_px, billow_px, roof_px, window_px and the wisps' numbers must be above 0.")
	if longest_step <= 0.0 or show_frames < 1:
		errors.append("Edge look: longest_step must be above 0 and show_frames at least 1.")
	return errors
