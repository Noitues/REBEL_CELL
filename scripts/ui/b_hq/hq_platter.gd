class_name HqPlatter
extends Control
## The HQ integrity platter (designer 2026-11-17, HQ "Disk Map", concept alt_A2_int_c): a disk of one wedge per point
## of max integrity round the /root hub, a parallel to the fight wheel (its slice screens split by gaps, its segmented
## HP arc as the rim ticks, its hub disc and ring). Intact wedges are lit cyan glass; damaged ones show bit-rot (dead
## sectors, pink glitch flecks, scan tears) and no word; the next wedge REPAIR restores is edged in lime. View only:
## the seam is `show_integrity`; the platter reads nothing else, emits nothing and changes no state. The HUD bar keeps
## its own integrity readout on this screen. Every number is HqPlatterLook's (`content/config/hq_platter_look.tres`);
## every colour a Palette token (no red: red is the designer's). The shader's glitch clock is a TIME-driven ambient
## loop that stops under reduce effects (rc_time); it has no tween, so there is nothing for MotionSkip to complete.

const SHADER := preload("res://shaders/b_hq/hq_platter.gdshader")

## A wedge's state, as drawn.
enum Wedge { INTACT, DAMAGED, NEXT }

var integrity: int = 0
var max_integrity: int = 0
var next_repair: bool = false
var look: HqPlatterLook = HqPlatterLook.shared()
## HQ B9a2 (A-198: the damaged sectors sit on the side facing REPAIR): when set, the damaged arc is drawn centred on
## this compass angle (degrees clockwise from the top) with the next wedge marked in its middle, pointing that way. A
## view-only rotation of the sector layout (the counts are the state's; which damaged wedge is drawn as the next one is
## not a rule). NAN: the look's own start, the next wedge the first damaged one.
var face_deg: float = NAN
## PCW1: a wedge was clicked (Signal Up; the screen decides what it means).
signal wedge_pressed(i: int)
## PCW1: the damage is drawn per wedge (`dmg`, from the state) instead of the first `integrity` intact; `aim` = the marked wedge.
var masked: bool = false
var dmg: Array[int] = []
var aim: int = -1
var pickable: bool = false
## The hub's word (the root partition's name).
var hub_text: String = TextDb.mark("/root")
var _disc: ColorRect = null
var _hub: Label = null
var _mat: ShaderMaterial = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if look != null:
		custom_minimum_size = Vector2(look.min_side, look.min_side)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_disc = ColorRect.new()
	_disc.name = "PlatterDisc"
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.material = _mat
	add_child(_disc)
	_hub = Label.new()
	_hub.name = "PlatterHub"
	_hub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hub.add_theme_font_override(&"font", Palette.display())
	_hub.add_theme_color_override(&"font_color", Palette.CELL_PINK)
	_hub.add_theme_color_override(&"font_outline_color", Palette.TOON_INK)
	TextDb.shown_as_given(_hub)
	add_child(_hub)
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()


## Shows HQ integrity `p_integrity` of `p_max` (one wedge per point of max), and marks the wedge the next REPAIR
## restores when `p_next_repair` is true and the platter is not whole.
func show_integrity(p_integrity: int, p_max: int, p_next_repair: bool) -> void:
	max_integrity = clampi(p_max, 0, look.max_wedges if look != null else p_max)
	integrity = clampi(p_integrity, 0, max_integrity)
	next_repair = p_next_repair
	_apply()


## PCW1: shows the /root damage on its own wedges (`damaged`, indices from the state) with `p_next` (a damaged wedge, -1 = none)
## marked as the one the next REPAIR mends. The counts stay the state's; the layout follows the indices.
func show_wedges(damaged: Array[int], p_max: int, p_next: int) -> void:
	max_integrity = clampi(p_max, 0, look.max_wedges if look != null else p_max)
	dmg = damaged.duplicate()
	integrity = max_integrity - dmg.size()
	aim = p_next if dmg.has(p_next) else -1
	next_repair = aim >= 0
	masked = true
	_apply()


## PCW1: the wedge under `local` (this control's coordinates), -1 = off the ring.
func wedge_at(local: Vector2) -> int:
	var side: float = minf(size.x, size.y)
	var p: Vector2 = local - size * 0.5
	var rho: float = p.length() / maxf(side * 0.5, 1.0)
	if max_integrity <= 0 or (look != null and (rho < look.r_in or rho > look.rim_out)):
		return -1
	var th: float = fposmod(rad_to_deg(atan2(p.x, -p.y)) - start_deg(), 360.0)
	return clampi(int(floor(th / (360.0 / float(max_integrity)))), 0, max_integrity - 1)


func _gui_input(event: InputEvent) -> void:
	if not pickable:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var w: int = wedge_at(mb.position)
		if w >= 0:
			wedge_pressed.emit(w)
			accept_event()


## Call Down (PCW1): wedges answer clicks (`wedge_pressed`).
func set_pickable(on: bool) -> void:
	pickable = on
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


## The wedges drawn (one per point of max integrity).
func wedge_count() -> int:
	return max_integrity


## The intact wedges (the first `integrity`, clockwise from the start).
func intact_count() -> int:
	return integrity


## The wedge the next REPAIR restores (the first damaged one; facing: the damaged arc's middle one), or -1 when none
## is marked.
func next_index() -> int:
	if masked:
		return aim
	if next_repair and integrity < max_integrity:
		if not is_nan(face_deg):
			return integrity + (max_integrity - integrity - 1) / 2
		return integrity
	return -1


## Call Down: draw the damaged arc centred on `deg` (compass degrees; NAN: the look's own layout).
func set_facing(deg: float) -> void:
	face_deg = deg
	_apply()


## Where wedge 0 starts now (degrees clockwise from the top): the look's start, or turned so the damaged arc's middle
## wedge faces `face_deg`.
func start_deg() -> float:
	var base: float = look.start_deg if look != null else 0.0
	var nx: int = next_index()
	if is_nan(face_deg) or nx < 0 or max_integrity <= 0:
		return base
	return fposmod(face_deg - (float(nx) + 0.5) * 360.0 / float(max_integrity), 360.0)


## The centre of wedge `i` (compass degrees, the layout now).
func wedge_deg(i: int) -> float:
	return start_deg() + (float(i) + 0.5) * 360.0 / float(maxi(1, max_integrity))


## Wedge `i`'s state as drawn.
func wedge_state(i: int) -> Wedge:
	if masked:
		return Wedge.INTACT if not dmg.has(i) else (Wedge.NEXT if i == aim else Wedge.DAMAGED)
	if i < integrity:
		return Wedge.INTACT
	if i == next_index():
		return Wedge.NEXT
	return Wedge.DAMAGED


## Every wedge's state, clockwise from the start.
func wedge_states() -> Array[Wedge]:
	var out: Array[Wedge] = []
	for i in wedge_count():
		out.append(wedge_state(i))
	return out


## The seed of wedge `i`'s damage marks (the shader's own: the look's seed plus the index's step). Pure.
func wedge_seed(i: int) -> float:
	return look.mark_seed + float(i) * look.seed_step


## Every word the platter shows.
func texts() -> PackedStringArray:
	return PackedStringArray([_hub.text])


## The shader's parameters now (name -> value).
func shader_params() -> Dictionary:
	var out := {}
	for k in _param_names():
		out[k] = _mat.get_shader_parameter(k)
	return out


func _param_names() -> Array[StringName]:
	var out: Array[StringName] = []
	for u in SHADER.get_shader_uniform_list():
		out.append(StringName(u["name"]))
	return out


func _apply() -> void:
	if look != null:
		var p := look.shader_params()
		for k: String in p:
			_mat.set_shader_parameter(k, p[k])
	_mat.set_shader_parameter(&"start_deg", start_deg())
	_mat.set_shader_parameter(&"n", max_integrity)
	_mat.set_shader_parameter(&"intact", integrity)
	var mask: int = 0
	for i in dmg:
		mask |= 1 << i
	_mat.set_shader_parameter(&"use_mask", masked)
	_mat.set_shader_parameter(&"dmg_mask", mask)
	_mat.set_shader_parameter(&"next", next_index())
	_mat.set_shader_parameter(&"col_base", Palette.NET_BG_OUTER)
	_mat.set_shader_parameter(&"col_glass", Color(PaletteSkins.chrome(Palette.TERMINAL_BG), 1.0))
	_mat.set_shader_parameter(&"col_intact", PaletteSkins.chrome(Palette.NET_CYAN))
	_mat.set_shader_parameter(&"col_dead", Palette.DISABLED)
	_mat.set_shader_parameter(&"col_glitch", Palette.CELL_PINK)
	_mat.set_shader_parameter(&"col_split", Palette.NEON_VIOLET)
	_mat.set_shader_parameter(&"col_next", Palette.CELL_ACID)
	_mat.set_shader_parameter(&"col_hub", Palette.CELL_PINK)
	_mat.set_shader_parameter(&"col_ink", Palette.TOON_INK)
	_hub.text = tr(hub_text)
	_hub.visible = max_integrity > 0
	_fit()


## The disc is the largest centred square; the hub word sits in the hub, sized from the radius.
func _fit() -> void:
	if _disc == null:
		return
	var side: float = minf(size.x, size.y)
	var rect := Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))
	_disc.position = rect.position
	_disc.size = rect.size
	var radius: float = side * 0.5
	_mat.set_shader_parameter(&"px", 2.0 / maxf(side, 1.0))
	_hub.position = rect.position
	_hub.size = rect.size
	if look != null:
		_hub.add_theme_font_size_override(&"font_size", maxi(1, roundi(radius * look.hub_font_share)))
		_hub.add_theme_constant_override(&"outline_size", look.hub_outline_px)
