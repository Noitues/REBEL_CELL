extends GutTest
## W0 TEACH (plan 2 B-TEACH follow-ups): Next stays readable at the pulse's low point (v2 port S10: the wheel
## combat scene's tutorial-box layout test is gone).

## Lowest alpha Next may dip to (the entry's amplitude is that alpha).
const MIN_PULSE_ALPHA := 0.75

var _settings: Dictionary = {}


func before_all() -> void:
	_settings = Settings.snapshot()


func after_all() -> void:
	Settings.restore(_settings)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_next_never_dips_below_a_readable_alpha() -> void:
	assert_gte(Motion.amplitude(&"tutorial_next_pulse"), MIN_PULSE_ALPHA, "the pulse's low point stays readable")
