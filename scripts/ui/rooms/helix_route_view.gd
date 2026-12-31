class_name HelixRouteView
extends WorldRouteView
## The page of the run at their HQ: `WorldRouteView` on THE GENOME CORE (docs/storyboards/transitions/H1b_the_climb.md). Choice, keys, pencil and power cut are
## the street's own; here is only that the eye goes its own way round the helix and in at a window of it.


## The word at the crown.
const BOSS := "BOSS"

## What the boss still has; empty until somebody tells it (`tell`).
var powers: HelixPowers = null
## Where the boss is fought; there while we go in and are in it.
var last_room: HqLastRoom = null
## The warning while the crown is picked.
var memo: HelixBossMemo = null


func _make_rig() -> RouteRig:
	return HelixRouteRig.new()


func setup(p_data: StreetRouteData, model: CityModel, current: String, visited: Array, options: Array) -> void:
	super(p_data, model, current, visited, options)
	for id: String in climb().rooms():
		if climb().is_crown(id):
			_words.own[id] = BOSS


func set_run_state(current: String, visited: Array, options: Array, animate: bool = true) -> void:
	(rig as HelixRouteRig).on_street = climb().is_low(current)
	super(current, visited, options, animate)


## The campaign's facts of the boss: which of the five powers burn, and what they are called.
func tell(facts: HqFacts) -> void:
	powers.facts = facts
	_refresh(false, 0.0)


func _refresh(animate: bool, seconds: float) -> void:
	super(animate, seconds)
	if powers == null:
		powers = HelixPowers.new(rig as HelixRouteRig)
		overlay.arrow_beside = float(HelixRouteData.helix()["arrow"])
		overlay.behind = (rig as HelixRouteRig).behind_bridge
		overlay.line_share = float(HelixRouteData.helix()["line"])
		overlay.target_left = true
		overlay.target_word = Vector2(HelixRouteData.helix()["target"][0], HelixRouteData.helix()["target"][1])
		overlay.add_sibling(powers)
		powers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(rig as HelixRouteRig).offer(_state["options"])
	var next := -1.0
	for id: String in _state["options"]:
		next = float(data.rooms()[id]["floor"])
	overlay.dots = base_view == StreetRouteRules.View.OVERVIEW
	powers.look_at(next, base_view == StreetRouteRules.View.OVERVIEW)
	_warn(selected_id != "" and climb().is_crown(selected_id) and powers.facts != null)


## The boss's memo beside the crown, or none. While it lies there the names stand on it and not on the Core.
func _warn(on: bool) -> void:
	if on == is_instance_valid(memo):
		return
	powers.names = not on
	if not on:
		memo.go(size)
		memo = null
		return
	memo = HelixBossMemo.new(powers.facts, powers.facts.corp_name, Palette.corp_color(StringName(data.corp_id)))
	add_child(memo)
	memo.come(size)
	memo.go_pressed.connect(confirm)
	memo.back_pressed.connect(_escape)


## The room of the last fight hangs before the crown (group "end": `HqLastRoom`): while the camera goes back into it, its lock shuts between us and the Core.
func _find_inside(stand: Dictionary) -> void:
	_drop_last()
	_warn(false)
	if not climb().is_crown(_pass_room):
		super(stand)
		return
	var world := ground().world
	var before := HqPose.last(HqEdge.LOOK.room_before)
	last_room = HqLastRoom.new(before, null, world.look.metre, size.x / maxf(size.y, 1.0))
	var lit: Dictionary = HelixRouteData.helix()["last"]
	last_room.hall.set_tanks(RoomMaterial.rgb(lit["tanks"]))
	last_room.lock.light_room(RoomMaterial.rgb(lit["room"]), float(lit["times"]))
	world.add_place(last_room)
	last_room.put(1.0, 0.0)
	last_room.visible = false
	_window_stand = HqPose.crown().world_pose(world.look.metre)
	_room_stand = before.world_pose(world.look.metre)


func climb() -> HelixRouteData:
	return data as HelixRouteData


## The lock on the door of the last room while we go in and are in it, else null.
func last_lock() -> RoomLock:
	if not is_instance_valid(last_room):
		return null
	last_room.lock.join(self, _pass_room)
	return last_room.lock


func has_room() -> bool:
	return is_instance_valid(last_room) or super()


## The last room as it is; from now on whoever asks owns it (the end of the campaign plays in it).
func give_last_room() -> HqLastRoom:
	var out := last_room
	last_room = null
	return out


func _drop_last() -> void:
	if is_instance_valid(last_room):
		last_room.queue_free()
	last_room = null


func _exit_tree() -> void:
	_drop_last()


func passage_end_street() -> void:
	super()
	_drop_last()
	powers.visible = true


func _stand_inside() -> void:
	super()
	_shut_last(1.0)
	powers.visible = false


## The last room's lock at share `u` of the way in.
func _shut_last(u: float) -> void:
	if last_room == null or not is_instance_valid(last_room.lock):
		return
	var at := float(HelixRouteData.helix()["window_at"])
	last_room.visible = u >= at
	last_room.put(1.0 - smoothstep(0.0, 1.0, (u - at) / (1.0 - at)), 0.0)


func passage_camera(u: float) -> void:
	if _street_stand == null or _room_stand == null:
		return
	_at = u
	_shut_last(u)
	powers.visible = u <= 0.0
	var from := EyePose.seeing(_street_stand)
	var into := EyePose.seeing(_room_stand)
	if room_now() == null and last_room == null:
		ground().stand_at(from.mix(into, u))
		return
	var at := float(HelixRouteData.helix()["window_at"])
	var window := EyePose.seeing(_window_stand)
	ground().stand_at(from.mix(window, smoothstep(0.0, 1.0, u / at)) if u < at else window.mix(into, (u - at) / (1.0 - at)))
