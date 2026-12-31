class_name CityBackdropLook
extends Resource
## Parity fix TITLE-01 (designer 2026-10-05, concept round 33 `title_screen.png`): how a
## BlurredCityBackdrop frames and softens the one 3D city behind a menu: the city quality
## tiers that take the 3D city (below them the screen keeps its 2D NeonCity), the fixed camera
## (a corp's HQ landmark at a screen anchor), the tilt-shift blur (a sharp band, soft above and
## below) and the darkening the menu reads over. The darkening numbers are round 33 `title.py`
## `backdrop()`'s, unchanged (art-concepts-r43 dcfdf74). Read-only content: a view never writes it.

## Rec. 709 luma weights (the grade's saturation step; the shader's LUMA).
const LUMA := Vector3(0.2126, 0.7152, 0.0722)

@export_group("Tiers")
## Per city quality tier (CityConfig.tier_for): the 3D city (true) or the 2D fallback (false).
@export var city_tiers: Array[bool] = [false, true, true]
## PERF2 (designer 2026-11-23: "making the title screen city a screen capture image of a built city instead of built in real
## time"): a picture of this look's live city (tools/b_capture/bake_backdrop_city.tscn renders it at BAKE_SIZE), drawn under the
## blur in place of a live CityView3D: no city is built behind the menu. Null: the live city.
@export var baked: Texture2D = null
## PERF3 (designer 2026-11-23: "make the city alive animations a shader maybe, so the title screen stays animated"): the baked
## city's moving lights (its cars, sky lanes, billboards, aviation lights and neon, moved by their own shaders) as a scene the
## backdrop renders in a small viewport of the baked picture's size and adds over the picture (the same bake makes both). Null:
## the picture stays still.
@export var life: PackedScene = null

@export_group("Framing")
## The corp whose HQ stands in the frame when no campaign has been played (round 33: Halcyon).
@export var default_corp: StringName = &"halcyon"
## Ortho width (BU) of the view.
@export var ortho: float = 300.0
## Height (BU) of the HQ point placed at `anchor`.
@export var lift: float = 20.0
## Where the HQ's point lands (share of the view: x from the left, y from the top).
@export var anchor: Vector2 = Vector2(0.86, 0.64)
## The camera's yaw (degrees) for this backdrop; below 0 the city's own (CityConfig.yaw_deg). Designer 2026-11-23: the title
## frames the HQ with more city than park in view, from whichever side shows it.
@export var yaw_deg: float = -1.0

@export_group("Tilt-shift blur")
## Blur radius (px at `ref_height` px of view height; round 33: GaussianBlur 5 at 1080).
@export var blur_px: float = 5.0
@export var ref_height: float = 1080.0
## The sharp band: its centre (share of the height), half height and edge power
## (band = clamp(1 - |v - centre| / half, 0, 1) ^ power).
@export var focus_centre: float = 0.56
@export var focus_half: float = 0.36
@export var focus_power: float = 0.8

@export_group("Darkening")
## The menu side: darkened by `side_dark` at the left edge, fading out by `side_reach` of the
## width, with power `side_power` (round 33: 0.62, 900 / 1920, 1.4).
@export var side_dark: float = 0.62
@export var side_reach: float = 0.46875
@export var side_power: float = 1.4
## The foot: darkened by `foot_dark` at the bottom, from `foot_from` of the height down.
@export var foot_dark: float = 0.35
@export var foot_from: float = 0.82
## Vignette: 1 - strength * (((u - cx) * sx)^2 + ((v - cy) * sy)^2).
@export var vignette: float = 0.35
@export var vignette_centre: Vector2 = Vector2(0.6, 0.5)
@export var vignette_scale: Vector2 = Vector2(1.3, 1.1)
## Overall gain after the darkening.
@export var gain: float = 0.86

@export_group("Grade (this backdrop's own; the city's shared grade is untouched)")
## The city's colour saturated by `grade_saturation` (mixed from its Rec. 709 luma), then per
## channel times `grade_gain` plus `grade_lift` (the haze), the lift grown by
## `haze_out_of_focus` where the view is blurred (lift * (1 + h * (1 - focus))), before the
## darkening. Neutral: saturation 1, gain 1, lift 0, h 0.
@export var grade_saturation: float = 1.0
@export var grade_gain: Color = Color(1, 1, 1)
@export var grade_lift: Color = Color(0, 0, 0)
@export var haze_out_of_focus: float = 0.0

@export_group("Lively city (TITLE-01c: the traffic reads through the blur)")
## Point lights kept through the blur (a bokeh: round 33's out-of-focus lights stay bright
## blobs): where the view is blurred, the brightest blur tap's light above `light_threshold`
## is added back at `light_keep` (0: none). Before the grade.
@export var light_keep: float = 0.0
@export var light_threshold: float = 0.45
## This backdrop's own city motion (a copy of the shipped CityMotionConfigData; the Grid's is
## untouched): sky-lane and street cars `traffic_density` times as dense at the same speed, their
## head dots, lines and streaks `traffic_light_scale` times as big (1, 1: the shipped motion).
@export var traffic_density: float = 1.0
@export var traffic_light_scale: float = 1.0


## True when city quality tier `tier` takes the 3D city and a renderer can draw it.
func city_mode(tier: int, can_render: bool) -> bool:
	return can_render and tier >= 0 and tier < city_tiers.size() and city_tiers[tier]


## The sharp share (0 blurred .. 1 sharp) at view share `uv` (the shader's `band`).
func focus_at(uv: Vector2) -> float:
	return pow(clampf(1.0 - absf(uv.y - focus_centre) / maxf(focus_half, 0.0001), 0.0, 1.0), focus_power)


## The brightness factor the darkening leaves at view share `uv` (the shader's `dark * vig *
## gain`): 1 untouched .. 0 black.
func field_at(uv: Vector2) -> float:
	var side := pow(clampf(1.0 - uv.x / maxf(side_reach, 0.0001), 0.0, 1.0), side_power)
	var foot := clampf((uv.y - foot_from) / maxf(1.0 - foot_from, 0.0001), 0.0, 1.0)
	var dark := 1.0 - side_dark * side - foot_dark * foot
	var d := (uv - vignette_centre) * vignette_scale
	var vig := 1.0 - vignette * (d.x * d.x + d.y * d.y)
	return maxf(dark * vig * gain, 0.0)


## The colour a city pixel `c` shows at view share `uv` after the grade and the darkening
## (the shader's output for that pixel, blur aside).
func shown(p_c: Color, uv: Vector2) -> Color:
	# A flat city: every blur tap is `p_c`, so the brightest tap is `p_c` too.
	var keep := light_keep * (1.0 - focus_at(uv))
	var lit := Color(p_c.r + keep * maxf(p_c.r - light_threshold, 0.0), p_c.g + keep * maxf(p_c.g - light_threshold, 0.0),
		p_c.b + keep * maxf(p_c.b - light_threshold, 0.0))
	var luma := lit.r * LUMA.x + lit.g * LUMA.y + lit.b * LUMA.z
	var c := Color(lerpf(luma, lit.r, grade_saturation), lerpf(luma, lit.g, grade_saturation), lerpf(luma, lit.b, grade_saturation))
	var lift := 1.0 + haze_out_of_focus * (1.0 - focus_at(uv))
	var k := field_at(uv)
	return Color((c.r * grade_gain.r + grade_lift.r * lift) * k, (c.g * grade_gain.g + grade_lift.g * lift) * k,
		(c.b * grade_gain.b + grade_lift.b * lift) * k, 1.0)


## The brightest the backdrop gets behind rect `r` (px) of a view of `size` px: a pure white
## city through the grade and the darkening, the per-channel maximum over a grid of samples
## (edges included).
func worst_behind(r: Rect2, size: Vector2, steps: int = 8) -> Color:
	var best := Color(0, 0, 0, 1)
	for i in steps + 1:
		for j in steps + 1:
			var p := r.position + r.size * Vector2(float(i) / steps, float(j) / steps)
			var c := shown(Color(1, 1, 1), p / size.max(Vector2.ONE))
			best = Color(maxf(best.r, c.r), maxf(best.g, c.g), maxf(best.b, c.b), 1.0)
	return Color(minf(best.r, 1.0), minf(best.g, 1.0), minf(best.b, 1.0), 1.0)
