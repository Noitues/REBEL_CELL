class_name TideRaidGrade
extends RefCounted
## Round 43: when the city view wears the raid-mode grade. A view rule only: it reads the flow's phase and changes no state. The grade
## (CityView3D.set_raid_grade, numbers in TideLookData `raid_grade_*`) is on while the raid is forecast, revealed, answered and played
## out, so the cyan forecast path and the tide marks lead; it is off at the plan (the whole city is read there) and in the aftermath
## (the result is read on the city at full look).

## The flow phases (TideRaidFlow.Phase) under the grade.
const PHASES: Array[int] = [TideRaidFlow.Phase.FORECAST, TideRaidFlow.Phase.REVEAL, TideRaidFlow.Phase.RESPONSE, TideRaidFlow.Phase.PLAYOUT]


## True when the grade is on in `phase`.
static func active(phase: int) -> bool:
	return PHASES.has(phase)


## Sets the grade on `view` for the flow's `phase` (nothing when the view is null).
static func apply(view: CityView3D, phase: int, look: TideLookData, immediate: bool = false) -> void:
	if view != null:
		view.set_raid_grade(active(phase), look, immediate)


## The city classes the post pass tells apart by the roughness tag the materials write (buildings and decks 0.5 and up, neon 0.42, water 0.15 / river 0.24, everything else ground).
enum Cls { BUILDING, NEON, GROUND, WATER }


## The (brightness, saturation) multipliers of class `cls` at blend `k` (0 = untouched, 1 = the look's full grade): the CPU mirror of city_post's raid grade.
static func factors(look: TideLookData, cls: int, k: float) -> Vector2:
	var f := look.raid_grade_ground
	match cls:
		Cls.BUILDING:
			f = look.raid_grade_building
		Cls.NEON:
			f = look.raid_grade_neon
		Cls.WATER:
			f = look.raid_grade_water
	return Vector2.ONE.lerp(f, clampf(k, 0.0, 1.0))


## A display colour `c` of class `cls` under the grade at blend `k` (CPU mirror of the post pass: desaturate toward the luma, then dim).
static func graded(c: Color, cls: int, look: TideLookData, k: float) -> Color:
	var f := factors(look, cls, k)
	var grey := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	var out := Color(grey, grey, grey).lerp(Color(c.r, c.g, c.b), f.y)
	return Color(out.r * f.x, out.g * f.x, out.b * f.x, c.a)
