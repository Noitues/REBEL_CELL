class_name RaidPrint
extends RaidSticker
## ONE HAND (docs/storyboards/ONE_HAND.md): a word that says what happened, no button: a combo's name, the raid's result, PRACTICE. Print, not vinyl:
## one worn ink in a frame (`RubberStamp`), no white rim, no shadow. It comes down and goes like a `RaidSticker`, so whoever places it needs to know nothing else.

## Over the city it lies on a ground of its own, so that it reads before fire and foam alike.
const ON_CITY := Palette.VINYL_INK

## The least ink a spot of it keeps on paper: it has to be read at once.
const ON_PAPER := 0.9
## So much of it took no ink.
const GAPS := 0.2

var stamp: RubberStamp
var _goes: Tween = null


func _init(p_text: String = "", p_ink: Color = Palette.PENCIL_PLAN, p_ground: Color = Palette.AUTO, p_step: int = UiTheme.DISPLAY, p_tilt: float = -5.0) -> void:
	super(p_text, p_step, YELLOW, p_tilt)
	stamp_only()
	vinyl.hide()
	stamp = RubberStamp.new(shown_text(), p_ink, p_step, p_tilt)
	stamp.ground = p_ground
	if p_ground.a > 0.0:
		(stamp.material as ShaderMaterial).set_shader_parameter(&"whole", stamp.size)
	else:
		(stamp.material as ShaderMaterial).set_shader_parameter(&"ink_min", ON_PAPER)
	(stamp.material as ShaderMaterial).set_shader_parameter(&"gaps", GAPS)
	stamp.name = "Print"
	add_child(stamp, false, Node.INTERNAL_MODE_FRONT)
	_fit()


func body_size() -> Vector2:
	return stamp.size if stamp != null else super()


func _place() -> void:
	pivot_offset = size * 0.5
	if stamp != null:
		stamp.position = (size - stamp.size) * 0.5


## It is stamped down (`result_stamp`; at rest at once when motion does not play). Returns the seconds it takes.
func slap() -> float:
	if _goes != null:
		_goes.kill()
	stamp.modulate.a = 1.0
	stamp.slam(&"result_stamp")
	return Motion.seconds_live(&"result_stamp")


## The ink wears off as fast as a sticker peels; then it is hidden.
func peel() -> float:
	var d := Motion.seconds_live(&"sticker_peel")
	if d <= 0.0:
		visible = false
		return 0.0
	_goes = create_tween()
	_goes.tween_property(stamp, ^"modulate:a", 0.0, d)
	_goes.tween_callback(hide)
	return d
