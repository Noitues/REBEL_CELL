class_name WavesLookData
extends Resource
## The look numbers of the Shifting Waves fight screen (colors, radii, sizes, font sizes). Placeholders: legible, not art.
## The shipped values live in `content/config/waves_look.tres`; `scripts/ui/waves/` reads them and nothing else restyles
## the screen, so the art-pass session can replace this one resource. Read-only at runtime (rule 3).

## Where the shipped look lives.
const CONFIG_PATH := "res://content/config/waves_look.tres"

# ---- colors
@export var bg: Color = Color(0.055, 0.06, 0.075)
@export var panel: Color = Color(0.09, 0.1, 0.125)
@export var panel_edge: Color = Color(0.25, 0.28, 0.34)
@export var ring_fill: Color = Color(0.12, 0.13, 0.17)
@export var ring_line: Color = Color(0.3, 0.33, 0.4)
@export var sector_line: Color = Color(0.2, 0.22, 0.27)
@export var text: Color = Color(0.9, 0.9, 0.86)
@export var text_dim: Color = Color(0.55, 0.57, 0.62)
@export var accent: Color = Color(0.95, 0.8, 0.3)
@export var good: Color = Color(0.45, 0.85, 0.55)
@export var bad: Color = Color(0.95, 0.3, 0.3)
## Unit bodies are darkened so the red chevrons stand out (GDD 2.12); pink is for unit screens only.
@export var unit_fill: Color = Color(0.3, 0.12, 0.22)
@export var unit_edge: Color = Color(0.85, 0.35, 0.6)
@export var pip_full: Color = Color(0.96, 0.92, 0.78)
@export var pip_empty: Color = Color(0.4, 0.38, 0.36)
@export var chevron: Color = Color(0.95, 0.2, 0.2)
@export var barrier: Color = Color(0.3, 0.85, 0.95)
@export var armor: Color = Color(0.68, 0.72, 0.78)
@export var adjuster_fill: Color = Color(0.35, 0.16, 0.42)
@export var adjuster_edge: Color = Color(0.85, 0.5, 0.95)
@export var slice_burst: Color = Color(0.9, 0.5, 0.2)
@export var slice_shield: Color = Color(0.25, 0.65, 0.9)
@export var slice_turret: Color = Color(0.9, 0.8, 0.3)
@export var slice_repair: Color = Color(0.35, 0.8, 0.45)
@export var slice_broken: Color = Color(0.25, 0.25, 0.28)
@export var hover: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var target: Color = Color(0.4, 1.0, 0.7, 0.9)
@export var land_arc: Color = Color(0.95, 0.25, 0.25, 0.95)
@export var trigger_path: Color = Color(1.0, 0.85, 0.25, 0.95)
@export var scorch: Color = Color(1.0, 0.55, 0.15)
@export var soak_mark: Color = Color(0.4, 0.9, 1.0)
@export var preview_tint: Color = Color(0.4, 0.6, 1.0, 0.18)

# ---- geometry (px, at the 1280 x 720 viewport)
## The tower's radius and each wave ring's width and the gap between rings.
@export var tower_r: float = 70.0
@export var ring_w: float = 40.0
@export var ring_gap: float = 6.0
## Gap between a unit's edge and its sector edge, in radians.
@export var unit_pad: float = 0.025
## Arc samples per sector, pip and chevron sizes.
@export var arc_steps: int = 10
@export var pip_r: float = 4.0
@export var chevron_size: float = 4.0
@export var bezel_w: float = 5.0
@export var diamond_r: float = 5.0

# ---- text
@export var font_small: int = 12
@export var font_normal: int = 15
@export var font_large: int = 22
@export var font_path: String = "res://assets/fonts/IBMPlexSansCondensed-Medium.ttf"
@export var font_mono_path: String = "res://assets/fonts/ShareTechMono-Regular.ttf"


## Error codes of a bad value (empty when valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if tower_r <= 0.0 or ring_w <= 0.0 or ring_gap < 0.0:
		errors.append("waves_look: radii")
	if arc_steps < 2:
		errors.append("waves_look: arc_steps")
	if unit_pad < 0.0 or unit_pad > 0.2:
		errors.append("waves_look: unit_pad")
	if font_small < 6 or font_normal < font_small or font_large < font_normal:
		errors.append("waves_look: font sizes")
	return errors
