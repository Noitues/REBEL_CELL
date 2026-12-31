class_name LockLosing
extends LockMove
## The end of a lost fight: what was still ours on the ring becomes theirs from the top down both sides, the room goes dark and the door stays shut
## (`LockTake.lost`, storyboard fight_start_won_lost L1). It stands like that, the hub empty, until its owner takes it away: the runner's photo comes out of the hub
## (`RunEndStage.lay_fight(self, picture(), hub_box())`).

## All of it is theirs.
signal drained

const THEIRS := "lost"
const SHADER := preload("res://shaders/kit/lock_drain.gdshader")

## The hub's share of the ring.
var _hub := 0.0
var _mat := ShaderMaterial.new()


func _init() -> void:
	super()
	name = "LockLosing"
	_mat.shader = SHADER
	material = _mat


func _begin(wheel: Dictionary) -> void:
	var g: Dictionary = wheel["geometry"]
	_hub = float(g["R0"]) / float(g["R1"])
	_mat.set_shader_parameter(&"theirs", ring_of(all_theirs(wheel), THEIRS))
	resized.connect(queue_redraw)
	queue_redraw()


## `wheel` with every wedge theirs, nothing planned on it and nothing in its hub.
static func all_theirs(wheel: Dictionary) -> Dictionary:
	var m := wheel.duplicate(true)
	for w: Dictionary in m["wedges"]:
		w["side"] = "corp"
		w["owner_code"] = "C"
		w["forced"] = false
		w["just_taken"] = false
		w["owner_changed_since_turn_start"] = false
		w["under_needle"] = false
		w["threat"] = false
	m["ours_owned"] = 0
	m["corp_owned"] = (m["wedges"] as Array).size()
	m["reach"] = []
	m["needles"] = []
	m["active_steps"] = []
	m["bare_hub"] = true
	m.erase("forecast")
	return m


## The hub on the screen (global px): where the photo comes from.
func hub_box() -> Rect2:
	var ring := lock.ring_px()
	var r := float(ring["radius"]) * _hub
	return Rect2(get_global_transform() * ((ring["center"] as Vector2) - Vector2(r, r)), Vector2(r, r) * 2.0 * get_global_transform().get_scale())


## The screen as it stands; null without a picture (headless).
func picture() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	return ImageTexture.create_from_image(get_viewport().get_texture().get_image())


func _state(at: float) -> Dictionary:
	return LockTake.lost(_take, at)


func _seconds() -> float:
	return LockTake.lost_seconds(_take)


func _apply() -> void:
	super()
	if is_instance_valid(lock):
		_mat.set_shader_parameter(&"gone", float(lock.state["drain"]))


func _ended() -> void:
	drained.emit()


func _draw() -> void:
	if not is_instance_valid(lock) or lock.face == null:
		return
	var ring := lock.ring_px()
	var r := float(ring["radius"])
	draw_texture_rect(lock.face, Rect2((ring["center"] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false)
