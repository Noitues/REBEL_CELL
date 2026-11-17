class_name AcidHalo
extends ColorRect
## Reward A2: the ONE selection treatment on a notebook page (acid_halo.gdshader): a crisp acid core line on the picked
## thing's outline and a soft acid glow round it, breathing with the look's Motion entry (`halo_motion`; still under
## reduce effects). A page has one; `frame_on(target)` moves it onto the target (any Control on the same parent) or hides
## it (null). It never takes the mouse. Look: NotebookLook. View only.

const SHADER := preload("res://shaders/notebook/acid_halo.gdshader")

var look: NotebookLook = NotebookLook.shared()
## The breath (1 at rest; Motion.loop_pulse drives it toward the entry's amplitude).
var breath: float = 1.0:
	set(v):
		breath = v
		var amp: float = maxf(1.001, Motion.amplitude(look.halo_motion))
		(material as ShaderMaterial).set_shader_parameter(&"pulse", clampf((v - 1.0) / (amp - 1.0), 0.0, 1.0))


func _init() -> void:
	name = "AcidHalo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Palette.NO_TINT
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"pad", look.halo_pad)
	m.set_shader_parameter(&"corner_r", look.halo_corner_r)
	m.set_shader_parameter(&"acid", look.acid)
	m.set_shader_parameter(&"core_px", look.halo_core_px)
	m.set_shader_parameter(&"glow_px", look.halo_glow_px)
	m.set_shader_parameter(&"glow_a", look.halo_glow_a)
	material = m
	visible = false


## Frames `target` (its rect in this halo's parent's space, rotation ignored), or hides the halo when null.
func frame_on(target: Control) -> void:
	if target == null or not is_instance_valid(target):
		visible = false
		Motion.stop(self)
		return
	var r := Rect2(target.position, target.size)
	position = r.position - Vector2.ONE * look.halo_pad
	size = r.size + Vector2.ONE * look.halo_pad * 2.0
	(material as ShaderMaterial).set_shader_parameter(&"rect_size", r.size)
	visible = true
	Motion.loop_pulse(self, ^"breath", look.halo_motion)
