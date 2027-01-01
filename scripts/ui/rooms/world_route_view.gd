class_name WorldRouteView
extends StreetRouteView
## The run's street page over the `World` (docs/storyboards/WORLD.md): one camera from room to street to room, no swap. The player's rules (choice, number
## keys, Z, Esc, pencil, arrow, power cut) are `StreetRouteView`'s own; here is only where the camera stands and what a room is.

const TOGGLE_PX := 24.0
const TOGGLE_KEY := "[Z]"
## The house does not stand quite square to the picture: so often is the step beside a page corrected.
const BESIDE_STEPS := 4

var _street_stand: WorldPose = null
var _room_stand: WorldPose = null
var _window_stand: WorldPose = null
var _at := 1.0


var _words: RoomWords = null


func setup(p_data: StreetRouteData, model: CityModel, current: String, visited: Array, options: Array) -> void:
	super(p_data, model, current, visited, options)
	_words = RoomWords.new(overlay)
	overlay.add_child(_words)
	overlay.covers = ground().boards_px
	overlay.signs = ground().signs_px
	node_confirmed.connect(_words.take)
	_offer(options)


func _offer(options: Array) -> void:
	ground().offered = Array(options.map(func(id: Variant) -> String: return String(data.rooms()[id]["bay"])), TYPE_STRING, &"", null)


## Kinds of rooms the player has not been in yet: kind -> a line under their word.
func new_to_player(notes: Dictionary) -> void:
	_words.notes.assign(notes)
	_words.queue_redraw()


## `on`: the sticker of a room that is chosen carries the sign of a choice, which beats until the room is gone into.
func ask_again(on: bool) -> void:
	_words.asks = on


## The rooms say what they are on stickers (`RoomWords`), not on tags.
func _refresh_tags() -> void:
	overlay.tags = {}


## One sticker of the kit in the corner names the other view, its key beside it.
func _toggle_word(word: String) -> Button:
	return VerbSticker.new("STREET" if word == "DECISION" else word, VerbSticker.Fill.WHITE, TOGGLE_PX, -2.0)


func _build_toggle() -> void:
	super()
	var box := _toggle_box as HBoxContainer
	box.alignment = BoxContainer.ALIGNMENT_END
	var key := BRewardLook.text(TOGGLE_KEY, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan())
	key.name = "ToggleKey"
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(key)


func _sync_toggle() -> void:
	super()
	if _toggle_dec != null and _toggle_ov != null:
		_toggle_dec.visible = not _toggle_dec.button_pressed
		_toggle_ov.visible = not _toggle_ov.button_pressed


func _make_rig() -> RouteRig:
	var out := WorldRouteRig.new()
	out.pose_changed.connect(_spread_signs)
	return out


## How far the camera is from the choice to the whole run (0 to 1): the signs and the light of the street go with it.
func _spread_signs() -> void:
	if overlay == null or _dec_state.is_empty() or passage_active:
		return
	var near: float = (_dec_state["stand"] as WorldPose).wide
	var far: float = (data.overview_state()["stand"] as WorldPose).wide
	overlay.spread = smoothstep(0.0, 1.0, inverse_lerp(near, maxf(far, near * 1.05), ground().world.shown().wide))
	ground().over = overlay.spread
	var too: Array[String] = []
	if base_view == StreetRouteRules.View.OVERVIEW:
		for id: String in data.rooms():
			if StreetRouteRules.node_state(data.run_graph, id, _state["current"], _state["visited"], _state["options"]) != StreetRouteRules.STATE_CUT:
				too.append(id)
	ground().shown_too = too


## The rig as what it is.
func ground() -> WorldRouteRig:
	return rig as WorldRouteRig


## Who waits in the plain fights: room -> name, small under its FIGHT.
func name_enemies(names: Dictionary[String, String]) -> void:
	_words.names = names


## The hall the camera is in or on its way to or from; null in the street.
func room_now() -> WorldRoom:
	return ground().hall if is_instance_valid(ground().hall) else null


var _level := 1.0


## In a hall its own material takes the light away, so that the one lit thing of the room keeps it (`RoomStory.HERO`).
func stand_in_light(level: float) -> void:
	_level = level
	var room := room_now()
	if room != null:
		room.set_still(level)
	super(1.0 if room != null else level)


func light_now() -> float:
	return _level


## True while there is a room round the camera or before it: it does not have to go in again.
func has_room() -> bool:
	return room_now() != null


func set_run_state(current: String, visited: Array, options: Array, animate: bool = true) -> void:
	_fit()
	super(current, visited, options, animate)
	ground().asks = not options.is_empty()
	_offer(options)


func _on_resized() -> void:
	super()
	_fit()
	if not _state["options"].is_empty() or _state["current"] != "":
		_dec_state = data.decision_state(_state["current"], _state["options"])
		if not passage_active and _stood_in == "":
			_refresh(false, 0.0)


func _fit() -> void:
	if overlay != null and overlay.usable.size.x > 0.0:
		(data as WorldRouteData).set_picture(size, overlay.usable)


## The Bloom as it grows on the World's street (`WorldBloom`); the same words in the answer as on the old street, `front` in layers of the run.
func set_bloom(b: BloomState, campaign_cfg: CampaignConfigData) -> Dictionary:
	bloom = BloomLook.off()
	if b != null and b.enabled:
		bloom["strength"] = 1.0
		bloom["band"] = int(BloomRules.band_for_gap(BloomRules.gap_milli(b), campaign_cfg))
		bloom["front"] = float(b.front_milli) / 1000.0
	ground().show_bloom(bloom["front"], bloom["band"], bloom["strength"])
	return bloom


func _move(st: Dictionary, seconds: float) -> void:
	ground().go_to(st["stand"], seconds)


func _keep_street_stand(way_in: bool) -> void:
	_street_stand = ground().world.shown() if way_in else _dec_state["stand"]


func _find_inside(stand: Dictionary) -> void:
	if bool(stand.get("stays", false)):
		_room_stand = _beside(_street_stand, Vector2(stand["room_at"]["x"], stand["room_at"]["y"]))
		_window_stand = _room_stand
		return
	var hall := ground().open_hall(_pass_room)
	if hall == null:
		_room_stand = _street_stand
		_window_stand = _street_stand
		return
	var aspect := size.x / maxf(size.y, 1.0)
	hall.show_sign("%s %s" % [ground().data.corp_id, _pass_room], Vector2i((size * get_viewport().get_final_transform().get_scale()).round()))
	_window_stand = hall.window_pose(aspect, float(hall.look["air"]))
	_room_stand = hall.ring_pose(aspect) if stand.has("ring") else hall.whole_pose(aspect)


## The stand in the street that shows what `from` shows, moved along so that the passage's room has its middle at `at` (shares of the picture): the page over the
## street does not hide the window it tells of. The camera is where it was afterwards.
func _beside(from: WorldPose, at: Vector2) -> WorldPose:
	var out := from
	for i in BESIDE_STEPS:
		ground().stand_at(out)
		var off := (room_uv(_pass_room) - at) * size
		var cam := ground().world.camera
		out = WorldPose.new(out.target + (cam.right() * off.x - cam.up() * off.y) * out.wide / size.x, out.yaw, out.pitch, out.wide, out.lens)
	ground().stand_at(from)
	return out


func _stand_inside() -> void:
	_at = 1.0
	ground().stand_at(_room_stand)


func _find_hidden() -> void:
	pass


func passage_shine(k: float) -> void:
	if room_now() != null:
		room_now().set_shine(k)


## The camera at share `u` of the way in: to the window, then straight through it. One way, both ways the same.
func passage_camera(u: float) -> void:
	if _street_stand == null or _room_stand == null:
		return
	_at = u
	ground().inside = smoothstep(0.35, 0.9, u)
	# Without a hall the whole way is from one stand in the street to another.
	ground().stand_at(RoomPath.through(_street_stand, _window_stand, _room_stand, u, float(_cfg().world["window_at"]) if room_now() != null else 1.0))


## Where the middle of `room` is in the World's own picture (0..1 each way): there the event page's CAM looks.
func room_uv(room: String) -> Vector2:
	return rig.room_box_px(room).get_center() / size


## Where the camera is on that way now: 1 in the room, 0 in the street.
func passage_at() -> float:
	return _at


func passage_wall() -> Rect2:
	var hall := room_now()
	if hall == null:
		return Rect2()
	var out := Rect2(Vector2.INF, Vector2.ZERO)
	for p: Vector3 in hall.wall_corners():
		var s := ground().to_screen([p.x, p.y, p.z])
		out = Rect2(s, Vector2.ZERO) if not out.position.is_finite() else out.expand(s)
	return out


func passage_end_street() -> void:
	super()
	ground().close_hall()


## Behind a page that covers the street the World is not drawn.
func set_asleep(on: bool) -> void:
	visible = not on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


# --- GRID VIEW: the camera leaves for the city view (`RunCityLook`) ---------------------------------

var _kept_choice := ""


## The camera goes up to the city from what is seen now: nothing is pointed at and no key works here until `back_from_city`.
func leave_for_city() -> void:
	_kept_choice = selected_id
	selected_id = ""
	hover_id = ""
	_refresh(false, 0.0)
	set_process_unhandled_key_input(false)


## Stickers, pencil, arrow and the two buttons at `share` of themselves.
func fade_signs(share: float) -> void:
	for c: Control in [overlay, _toggle_box]:
		c.modulate.a = share
		c.visible = share > 0.0
	if share > 0.0:
		rig.pose_changed.emit()  # they hang on the houses while the camera goes


## The camera is back at the stand it left: the same choice, with the same room taken.
func back_from_city() -> void:
	fade_signs(1.0)
	set_process_unhandled_key_input(true)
	_refresh(false, 0.0)
	select(_kept_choice)


# --- Entry: the same beats, the World's camera ------------------------------------------------------

func _entry_stand(st: Dictionary) -> void:
	ground().stand_at(st["stand"])


func _entry_between(a: Dictionary, b: Dictionary, u: float) -> void:
	ground().stand_at((a["stand"] as WorldPose).mix(b["stand"], NetrunCameraRig.ease(u)))


func _entry_from_hq(_u: float, to: Dictionary) -> void:
	_entry_stand(to)


## The World's rooms have lamps of their own: the old street's boost would burn them out.
func _branch_boost() -> float:
	return float(StreetRouteConfigData.shipped().world["branch_boost"])
