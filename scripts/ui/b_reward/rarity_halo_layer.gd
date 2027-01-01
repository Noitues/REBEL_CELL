class_name RarityHaloLayer
extends Control
## RAR4: the page layer of a sticker's rarity halo (RarityHalo). A child of the sticker drawn BEHIND its art: the halo stays put when the
## sticker lifts (the sticker's own StickerFx draws the lifted art above it), puffs on the slam and fades with the dissolve. View only.

var tier: String = ""
var card_id: String = ""
## The sticker box the halo is sized by (the sticker's rect; a loot face: its silhouette's bbox), centred on this control's centre.
var box: Vector2 = Vector2.ZERO
## The share of its picture's width that the spray fills.
const SPRAYED := 0.9
## Slot cap A: distance to the neighbour's midline on each side in page px (< 0 = no neighbour, free).
var cap_left: float = -1.0
var cap_right: float = -1.0
var _fx: StickerFx = null
var _last := Vector2(-1.0, -1.0)


## Sets the halo of `p_tier` for `p_id` (no halo for a tier without one) sized by `p_box`.
func setup(p_tier: String, p_id: String, p_box: Vector2) -> RarityHaloLayer:
	name = "RarityHalo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tier = p_tier
	card_id = p_id
	box = p_box
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = RarityHalo.has_halo(tier)
	set_process(false)
	return self


## Follows the sticker's StickerFx (its slam and dissolve).
func follow(fx: StickerFx) -> void:
	_fx = fx
	set_process(fx != null and visible)


func set_box(p_box: Vector2) -> void:
	box = p_box
	queue_redraw()


## Slot cap A (see RarityHalo.cap_factor).
func set_cap(left: float, right: float) -> void:
	cap_left = left
	cap_right = right
	queue_redraw()


## The halo's current pose (scale, alpha), a pure function of the sticker's StickerFxState.
func current_pose() -> Dictionary:
	return RarityHalo.pose(_fx.state) if _fx != null else {"scale": 1.0, "alpha": 1.0}


func _process(_delta: float) -> void:
	var p: Dictionary = current_pose()
	var now := Vector2(float(p["scale"]), float(p["alpha"]))
	if not now.is_equal_approx(_last):
		_last = now
		queue_redraw()


## The size of its picture: narrower beside a neighbour (cut at the middle between two it had straight edges).
func spray_size() -> Vector2:
	var sz: Vector2 = RarityHalo.canvas_px(box)
	for room: float in [cap_left, cap_right]:
		if room >= 0.0:
			sz.x = minf(sz.x, room * 2.0 / SPRAYED)
	return sz


func _draw() -> void:
	if not visible or box.x <= 0.0:
		return
	var tex: Texture2D = RarityHalo.texture(tier, card_id, box)
	if tex == null:
		return
	var p: Dictionary = current_pose()
	var sz := spray_size()
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * float(p["scale"]))
	var tint: Color = Palette.NO_TINT
	tint.a = float(p["alpha"])
	draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
