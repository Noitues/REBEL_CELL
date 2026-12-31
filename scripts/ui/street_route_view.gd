class_name StreetRouteView
extends Control
## NA-23: the street netrun route page. The city seen at street level (`RouteRig`: the netrun camera, the route's rooms, the 7.1
## occlusion), the grease-pencil overlay (`StreetRouteOverlay`), the hover power cut (a 2D grade with a branch mask, 9.4) and the
## input: number keys select an option, Z flips OVERVIEW / DECISION, Enter confirms, Esc lets go of a hover / selection, then
## leaves OVERVIEW, then asks for the pause menu; the mouse hovers (HOVER lights the node's tag and cuts power to the rest) and a
## click selects, with an explicit confirm. Signal Up: it only emits what the player chose; the screen enters the node.
## Headless and under reduce effects every camera move and ease lands at once.

## The pointer is over node `id` ("" = none).
signal node_hovered(id: String)
## An option was selected (click or number key).
signal node_selected(id: String)
## The selected option was confirmed (Enter, the confirm button of the host, `confirm()`).
signal node_confirmed(id: String)
## Esc with nothing left to back out of: the host opens the pause menu.
signal pause_requested
## The base view (OVERVIEW / DECISION) or HOVER changed.
signal view_changed(view: int)
## The rig finished drawing the city.
signal ready_to_show

var rig: RouteRig = null
var overlay: StreetRouteOverlay = null
var data: StreetRouteData = null
## The Bloom look last put on the street ({} before the first call; strength 0 when off).
var bloom: Dictionary = {}
## OVERVIEW or DECISION (`StreetRouteRules.View`); HOVER is derived (`current_view`).
var base_view: int = StreetRouteRules.View.DECISION
## The node under the pointer ("" = none) and the selected option ("" = none).
var hover_id := ""
var selected_id := ""
## id -> the tag shown on hover (the screen fills it: kind word, Heat). Empty = the kind word.
var tag_text: Callable = Callable()

var _state: Dictionary = {"current": "", "visited": [], "options": []}
var _hit: Control = null
var _toggle_dec: Button = null
var _toggle_box: Control = null
var _toggle_ov: Button = null
var _mask_img: Image = null
var _mask_tex: ImageTexture = null
var _hover_k := 0.0
var _hover_to := 0.0
var _hover_from := 0.0
var _hover_t := 1.0
var _hover_dur := 0.0
var _branch: Array = []
var _last_focus := ""
var _dec_state: Dictionary = {}
var _lit_all := false
## NA-25: true while the entry sequence (`EntryCover`) drives the camera and the overlay; the view takes no input then.
var entry_active := false
var _entry_occ_on := true
## NA-25b: the rooms stay open through the entry (the Grid / Route zoom reuses the dive; only the REVEAL builds the rooms up).
var _entry_rooms_open := false
## A way into a room or out of it (`RoomPassage`) drives the camera, the grade and the pencil; the view keeps its state and, on the way
## out, its keys.
var passage_active := false
var _pass_room := ""
var _pass_in := false
var _pass_street: NetrunPose = null
var _pass_inside: NetrunPose = null


## Builds the view for `p_data`; call once, after adding to the tree. `current` / `visited` / `options` are the run's position.
func setup(p_data: StreetRouteData, model: CityModel, current: String, visited: Array, options: Array) -> void:
	data = p_data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rig = _make_rig()
	rig.name = "Rig"
	add_child(rig)
	rig.setup(data, model)
	rig.prepared.connect(func() -> void: ready_to_show.emit())
	overlay = StreetRouteOverlay.new()
	overlay.name = "Overlay"
	add_child(overlay)
	overlay.bind(rig, data)
	_hit = Control.new()
	_hit.name = "Hit"
	_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_hit.gui_input.connect(_on_hit_input)
	_hit.mouse_exited.connect(_on_mouse_exit)
	add_child(_hit)
	_build_toggle()
	var ms := float(StreetRouteConfigData.shipped().hover["mask_scale"])
	_mask_img = Image.create(maxi(2, int(size.x * ms)), maxi(2, int(size.y * ms)), false, Image.FORMAT_L8)
	_mask_tex = ImageTexture.create_from_image(_mask_img)
	_apply_grade_uniforms()
	resized.connect(_on_resized)
	set_run_state(current, visited, options, false)
	_on_resized()


## The ground the route stands on.
func _make_rig() -> RouteRig:
	return RouteRig.new()


func _cfg() -> StreetRouteConfigData:
	return StreetRouteConfigData.shipped()


func _instant() -> bool:
	return DisplayServer.get_name() == "headless" or Settings.reduce_effects


func _build_toggle() -> void:
	var box := HBoxContainer.new()
	box.name = "ViewToggle"
	_toggle_box = box
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -300.0
	box.offset_top = -52.0
	box.offset_right = -24.0
	box.offset_bottom = -12.0
	add_child(box)
	_toggle_dec = _toggle_word("DECISION")
	_toggle_dec.name = "ToggleDecision"
	_toggle_dec.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # the text is translated once, here
	_toggle_dec.toggle_mode = true
	_toggle_dec.pressed.connect(set_base_view.bind(StreetRouteRules.View.DECISION))
	box.add_child(_toggle_dec)
	_toggle_ov = _toggle_word("OVERVIEW")
	_toggle_ov.name = "ToggleOverview"
	_toggle_ov.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_toggle_ov.tooltip_auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_toggle_ov.toggle_mode = true
	_toggle_ov.tooltip_text = tr("Z flips between OVERVIEW and DECISION.")
	_toggle_ov.pressed.connect(set_base_view.bind(StreetRouteRules.View.OVERVIEW))
	box.add_child(_toggle_ov)
	_sync_toggle()


func _toggle_word(_word: String) -> Button:
	var b := Button.new()
	b.text = _word
	return b


func _sync_toggle() -> void:
	if _toggle_dec == null:
		return
	_toggle_dec.set_pressed_no_signal(base_view == StreetRouteRules.View.DECISION)
	_toggle_ov.set_pressed_no_signal(base_view == StreetRouteRules.View.OVERVIEW)


## The part of a screen of `on` px that the page's windows leave free.
static func usable_of(on: Vector2) -> Rect2:
	var f := StreetRouteConfigData.shipped().frame
	var kk := on.y / float(f["ref_h"])
	return Rect2(Vector2(float(f["left_px"]) * kk, float(f["top_px"]) * kk),
		Vector2(on.x - (float(f["left_px"]) + float(f["right_px"])) * kk, on.y - (float(f["top_px"]) + float(f["bottom_px"])) * kk))


func _on_resized() -> void:
	if rig == null:
		return
	overlay.usable = usable_of(size)
	overlay.mark_dirty()
	var ms := float(_cfg().hover["mask_scale"])
	var want := Vector2i(maxi(2, int(size.x * ms)), maxi(2, int(size.y * ms)))
	if _mask_img != null and Vector2i(_mask_img.get_size()) != want:
		_mask_img = Image.create(want.x, want.y, false, Image.FORMAT_L8)
		_mask_tex = ImageTexture.create_from_image(_mask_img)
		_apply_grade_uniforms()


func _apply_grade_uniforms() -> void:
	var g := rig.grade()
	var h: Dictionary = _cfg().hover
	g.set_shader_parameter(&"mask", _mask_tex)
	g.set_shader_parameter(&"k", _hover_k)
	g.set_shader_parameter(&"cut_level", float(h["cut_level"]))
	g.set_shader_parameter(&"cut_desat", float(h["cut_desat"]))
	g.set_shader_parameter(&"branch_boost", _branch_boost())
	if _mask_img != null:
		g.set_shader_parameter(&"mask_texel", Vector2(1.0 / float(_mask_img.get_width()), 1.0 / float(_mask_img.get_height())))
		var ms := float(h["mask_scale"])
		g.set_shader_parameter(&"blur", float(h["blur_px"]) * ms / 1.0)


## How much brighter the hovered branch is than its own light.
func _branch_boost() -> float:
	return float(_cfg().hover["branch_boost"])


# --- State ------------------------------------------------------------------------------------

## The run's position changed (a node was walked): the DECISION on the new current, a clean selection.
func set_run_state(current: String, visited: Array, options: Array, animate: bool = true) -> void:
	_state = {"current": current, "visited": visited.duplicate(), "options": options.duplicate()}
	overlay.state = _state
	selected_id = selected_id if options.has(selected_id) else ""
	hover_id = hover_id if hover_id == "" or data.rooms().has(hover_id) else ""
	_dec_state = data.decision_state(current, options)
	_refresh_tags()
	_refresh(animate, rig.t_step_seconds())


## LOOK Solace Bloom A (A-096; look only): the Bloom's look on the street, read from the run's `BloomState` `b` (a disabled Bloom, so any
## other corporation, gives the off look). Called after each node entry and fight end. Returns the look it set.
func set_bloom(b: BloomState, campaign_cfg: CampaignConfigData) -> Dictionary:
	bloom = BloomLook.from_state(b, BloomLook.street_layout(data.derive), campaign_cfg)
	if rig != null and rig.view != null:
		rig.view.set_bloom(bloom)
	return bloom


## The current run position `{current, visited, options}`.
func run_state() -> Dictionary:
	return _state


## The node the view shows in detail: the pointer's, else the selected option ("" = none).
func focus_id() -> String:
	return hover_id if hover_id != "" else selected_id


## OVERVIEW, DECISION or HOVER (`StreetRouteRules.View`).
func current_view() -> int:
	var f := focus_id()
	return StreetRouteRules.view_for(base_view, f != "" and (_state["options"] as Array).has(f))


## Sets the base view (the toggle, Z): moves the camera over `rig.t_zoom`.
func set_base_view(v: int) -> void:
	if v == base_view:
		_sync_toggle()
		return
	base_view = v
	_sync_toggle()
	_refresh(true, rig.t_zoom_seconds())
	view_changed.emit(current_view())


## Selects option `id` (a click, a number key); ignored for a node that is not an option.
func select(id: String) -> void:
	if not (_state["options"] as Array).has(id):
		return
	selected_id = id
	overlay.selected = id
	_refresh(true, rig.t_hover_in_seconds())
	node_selected.emit(id)


## Confirms the selected option (Enter, the host's confirm button).
func confirm() -> void:
	if selected_id != "" and (_state["options"] as Array).has(selected_id):
		var id := selected_id  # who hears it first may clear the choice; the next still has to hear what it was
		node_confirmed.emit(id)


## The legend hover lights the whole graph (D7).
func set_lit_all(on: bool) -> void:
	_lit_all = on
	overlay.lit_all = on
	overlay.mark_dirty()


# --- Camera and look --------------------------------------------------------------------------

func _refresh_tags() -> void:
	var t: Dictionary = {}
	for id: String in data.rooms().keys():
		if tag_text.is_valid():
			t[id] = String(tag_text.call(id))
		else:
			t[id] = CityMapOverlay.kind_word(overlay.kind_name(id))
	overlay.tags = t


func _target_state() -> Dictionary:
	var f := focus_id()
	if base_view == StreetRouteRules.View.OVERVIEW:
		return data.overview_state()
	if f != "" and (_state["options"] as Array).has(f):
		return data.hover_state(_dec_state, f)
	return _dec_state


## The camera pose, the occlusion and the grade for the current view.
func _refresh(animate: bool, seconds: float) -> void:
	var st := _target_state()
	var f := focus_id()
	if not passage_active:
		_move(st, seconds if animate else 0.0)
	rig.set_occlusion(st["rec"])
	_branch = StreetRouteRules.branch_of(data.run_graph, f) if f != "" else []
	var cur := String(_state["current"])
	if cur != "" and f != "" and not _branch.has(cur):
		_branch.append(cur)
	overlay.focus = f
	overlay.branch = _branch
	overlay.selected = selected_id
	overlay.mark_dirty()
	if not passage_active:
		_set_hover_target(1.0 if f != "" else 0.0)
	_sync_energies()
	if f != _last_focus:
		_last_focus = f
		node_hovered.emit(hover_id)


## The camera goes to state `st`.
func _move(st: Dictionary, seconds: float) -> void:
	rig.move_to(st["pose"], seconds)


func _sync_energies() -> void:
	for id: String in rig.room_ids():
		rig.set_room_open(id, true)
		rig.set_room_energy(id, _room_energy(id))
		rig.set_room_walked(id, float(_cfg().rooms["walked_k"]) if is_walked(id) else 0.0)
		rig.set_room_door(id, 1.0 if is_walked(id) else 0.0)  # a won fight leaves its door open


## True for a room the run has been through (the lime ring's rule); it keeps a lime light, so the run's way reads in the street.
func is_walked(id: String) -> bool:
	return (_state["visited"] as Array).has(id)


## The energy room `id` rests at: lit for the options, the hovered branch and the current room, else idle.
func _room_energy(id: String) -> float:
	var rc: Dictionary = _cfg().rooms
	var options: Array = _state["options"]
	var on: bool = options.has(id) or _branch.has(id) or id == String(_state["current"])
	if on:
		return float(rc["energy_lit"]) * float(_cfg().hover["type_glow"])
	return float(rc["energy_walked"]) if is_walked(id) else float(rc["energy_idle"])


func _set_hover_target(to: float) -> void:
	if is_equal_approx(to, _hover_to) and _hover_t >= 1.0:
		return
	_hover_from = _hover_k
	_hover_to = to
	var rg := NetrunArtConfigData.shipped().rig
	_hover_dur = float(rg["t_hover_in"]) if to > _hover_k else float(rg["t_hover_out"])
	_hover_t = 0.0
	if _instant():
		_hover_k = to
		_hover_t = 1.0
		_push_grade()


func _process(delta: float) -> void:
	if rig == null:
		return
	if _hover_t < 1.0:
		_hover_t = minf(1.0, _hover_t + delta / maxf(_hover_dur, 0.001))
		_hover_k = lerpf(_hover_from, _hover_to, NetrunCameraRig.ease(_hover_t))
		_push_grade()
	elif _hover_k > 0.0 or _hover_to > 0.0:
		_update_mask()
	elif rig.moving():
		pass


func _push_grade() -> void:
	rig.grade().set_shader_parameter(&"k", _hover_k)
	_update_mask()


## The branch's room boxes (and the current room's), grown by `hover.grow_px`, on the mask (white = lit).
func _update_mask() -> void:
	if _hover_k <= 0.0 and _hover_to <= 0.0:
		return
	_mask_img.fill(Palette.INK.darkened(1.0))
	var ms := float(_cfg().hover["mask_scale"])
	var grow := float(_cfg().hover["grow_px"]) * size.y / float(_cfg().frame["ref_h"])
	for id: Variant in _branch:
		var box := rig.room_box_px(String(id)).grow(grow)
		if box.size == Vector2.ZERO:
			if passage_active and String(id) == _pass_room:
				_mask_img.fill(Palette.NO_TINT)  # its window is behind the camera: we stand in it
			continue
		var r := Rect2i(Vector2i((box.position * ms).floor()), Vector2i((box.size * ms).ceil()))
		_mask_img.fill_rect(r.intersection(Rect2i(Vector2i.ZERO, _mask_img.get_size())), Palette.NO_TINT)
	_mask_tex.update(_mask_img)


# --- Input ------------------------------------------------------------------------------------

func _on_hit_input(ev: InputEvent) -> void:
	if entry_active:
		return
	if ev is InputEventMouseMotion:
		var id := overlay.node_at((ev as InputEventMouseMotion).position)
		_set_hover(id)
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var id := overlay.node_at(mb.position)
			if id != "":
				if (_state["options"] as Array).has(id):
					select(id)
				accept_event()


func _on_mouse_exit() -> void:
	_set_hover("")


func _set_hover(id: String) -> void:
	if id == hover_id:
		return
	hover_id = id
	_refresh(true, rig.t_hover_in_seconds() if focus_id() != "" else rig.t_hover_out_seconds())


func _unhandled_key_input(event: InputEvent) -> void:
	if entry_active or not is_visible_in_tree() or not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	var opt := StreetRouteRules.option_for_key(k.keycode, _state["options"])
	if opt != "":
		select(opt)
		get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_Z:
			set_base_view(StreetRouteRules.toggled(base_view))
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			if selected_id != "":
				confirm()
				get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			_escape(true)


## What Esc does (`StreetRouteRules.esc_action`); `consume` marks the key handled when the view used it.
func _escape(consume: bool = false) -> int:
	var act := StreetRouteRules.esc_action(base_view, focus_id() != "")
	match act:
		StreetRouteRules.Esc.CLEAR_FOCUS:
			selected_id = ""
			hover_id = ""
			_refresh(true, rig.t_hover_out_seconds())
			node_selected.emit("")
		StreetRouteRules.Esc.BACK_TO_DECISION:
			set_base_view(StreetRouteRules.View.DECISION)
		StreetRouteRules.Esc.PAUSE:
			pause_requested.emit()
			return act
	if consume and is_inside_tree():
		get_viewport().set_input_as_handled()
	return act


## Test and host entry: the Esc rule without a key event.
func press_escape() -> int:
	return _escape(false)


# --- Rooms: the way in, the way out (storyboard group "rooms") -------------------------------------

## Starts a way into `room` (`way_in`) from what the camera shows now, or out of it to the decision of the run's position. On the way
## in the view takes no input; on the way out its keys work from the first frame (`RoomPassage` ends the passage first).
## `stand` with a `ring`: the camera stands where a fight needs it (`RoomPath.before_ring`). A way out starts where the way in ended.
func passage_begin(room: String, way_in: bool, stand: Dictionary = {}) -> void:
	passage_active = true
	if way_in:
		stand_in_light(1.0)
	_pass_room = room
	_pass_in = way_in
	rig.keep_clear(room)
	rig.complete_move()
	_keep_street_stand(way_in)
	if way_in or _stood_in != room:
		_find_inside(stand)
	_pass_depth = float(StreetRoomKit.frame_of(data.rooms()[room]).get("depth", 0.0))
	_find_hidden()
	entry_active = way_in
	if _hit != null:
		_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _toggle_box != null:
		_toggle_box.visible = false
	_hover_t = 1.0
	if not way_in:
		hover_id = ""
		selected_id = ""
		_stand_inside()
		rig.set_room_props(room, 1.0)
		rig.set_room_door(room, 1.0)


## The street's end of the passage: what the camera shows now, or the decision it goes back to.
func _keep_street_stand(way_in: bool) -> void:
	_pass_street = rig.pose if way_in else _dec_state["pose"]


## The camera stands in the passage's room.
func _stand_inside() -> void:
	rig.set_pose(_pass_inside)


## The room a passage goes to or comes from ("" = none).
func passage_room() -> String:
	return _pass_room if passage_active else ""


## Houses stand between the street and the passage's room; its depth (BU).
var _pass_hidden := false
var _pass_depth := 0.0


## The camera at share `u` of the way in (0 = the street, 1 = in the room's window, the whole room before us).
func passage_camera(u: float) -> void:
	if _pass_street == null:
		return
	var cm: Dictionary = _cfg().passages["common"]
	var p := RoomPath.at(_pass_street, _pass_inside, u, float(cm["lead"]))
	# Houses that stand before the room's window are cut away as the camera sets off; it never flies through a wall.
	rig.set_near_cut(maxf(0.0, p.dist - _pass_depth - float(cm["cut_before"])) * smoothstep(0.0, float(cm["cut_from"]), u) if _pass_hidden else 0.0)
	rig.set_pose(p)


## Where the back wall of the passage's room is on the screen now (px).
func passage_wall() -> Rect2:
	var r: Dictionary = data.rooms()[_pass_room]
	var out := Rect2(Vector2.INF, Vector2.ZERO)
	for q: Array in r["back"]:
		var p := rig.to_screen([q[0], q[1], float(q[2]) + float(r.get("ground_z", 0.0))])
		out = Rect2(p, Vector2.ZERO) if not out.position.is_finite() else out.expand(p)
	return out


## The street without power by `k` round the passage's room (the hover's grade; 0 = the whole street lit).
func passage_power(k: float) -> void:
	_hover_k = k
	_hover_to = k
	_hover_from = k
	_hover_t = 1.0
	_branch = [_pass_room]
	_push_grade()


## How much of the street's power is gone now, whoever took it (a room under the pointer too).
func power_cut_now() -> float:
	return _hover_k


## How far the street round the passage's room is without power now.
func passage_power_now() -> float:
	return _hover_k if _pass_room != "" else 0.0


## The passage's room in `k` times the light `passage_light` gave it, over what a room may have else. Only a hall of the World can.
func passage_shine(_k: float) -> void:
	pass


## The room we leave is ours by `k`.
func passage_ours(k: float) -> void:
	rig.set_room_walked(_pass_room, float(_cfg().rooms["walked_k"]) * k)


## The passage's room answers: `k` times its resting light.
func passage_light(k: float) -> void:
	rig.set_room_energy(_pass_room, _room_energy(_pass_room) * k)


## The rooms of the passage's building go on from the ground up as `k` runs 0..1, one floor a step (the rack's building wakes up).
func passage_floors(k: float) -> void:
	var rooms := data.rooms()
	var bld: Variant = rooms[_pass_room]["bld"]
	var stack: Array = rooms.keys().filter(func(id: String) -> bool: return rooms[id]["bld"] == bld)
	stack.sort_custom(func(a: String, b: String) -> bool:
		var za := float(StreetRoomKit.frame_of(rooms[a]).get("z0", 0.0))
		var zb := float(StreetRoomKit.frame_of(rooms[b]).get("z0", 0.0))
		return za < zb if za != zb else a < b)
	var on := ceili(k * stack.size())
	_branch = [_pass_room] + stack.slice(0, on)
	_push_grade()
	for i in stack.size():
		if stack[i] != _pass_room:
			rig.set_room_energy(stack[i], _room_energy(_pass_room) * float(_cfg().passages["common"]["floor_gain"]) if i < on and passage_active else _room_energy(stack[i]))


## The pencil: `share` of it there, the links to the next rooms written by `link`, their stickers and numbers at scale `pop`.
func passage_marks(share: float, link: float, pop: float) -> void:
	overlay.modulate.a = share
	overlay.next_k = link
	overlay.next_pop = pop
	overlay.mark_dirty()


## A way out has the street page behind it now: the camera goes to THIS decision (until then the view only knew the last one).
func passage_find_street() -> void:
	_keep_street_stand(false)
	if _stood_in != _pass_room:
		_find_inside({})
	_find_hidden()


## The room the camera stands in ("" = on the street).
var _stood_in := ""


## Where the camera stands in the passage's room.
func _find_inside(stand: Dictionary) -> void:
	var cm: Dictionary = _cfg().passages["common"]
	var room: Dictionary = data.rooms()[_pass_room]
	var aspect := size.x / maxf(size.y, 1.0)
	if stand.has("ring"):
		_pass_inside = RoomPath.before_ring(room, _pass_street, aspect, float(cm["ring"]["wall"]), float(cm["ring"]["mid_y"]))
	else:
		_pass_inside = RoomPath.inside(room, _pass_street, aspect, float(cm["margin"]), float(cm["deep"]))


## The fight in this room is won: the room turns ours in two steps, then the lock gives and both leaves slide into the wall
## (`room_won`; at once without motion). It stays so. Nothing of it waits for a press, and nothing has to wait for it.
func win_room() -> void:
	if _stood_in == "":
		return
	if _win_tween != null:
		_win_tween.kill()
	if not Motion.live(&"room_won"):
		_show_won(1.0)
		return
	MotionSkip.register_passive(self)
	_win_tween = create_tween()
	_win_tween.tween_method(_show_won, 0.0, 1.0, Motion.seconds(&"room_won"))


var _win_tween: Tween = null


## MotionSkip: the door is opening.
func motion_running() -> bool:
	return _win_tween != null and _win_tween.is_running()


## A press something else takes opens it at once.
func complete_motion() -> void:
	if motion_running():
		_win_tween.kill()
		_show_won(1.0)


## How light the picture is behind a page or a fight (1: as it is).
func stand_in_light(level: float) -> void:
	modulate = Color(level, level, level)


## That, as it is now.
func light_now() -> float:
	return modulate.r


## The room at share `u` of being won.
func _show_won(u: float) -> void:
	var look: Dictionary = _cfg().passages["common"]["won"]
	var steps: Array = look["light"]
	var k := 0.0 if u < float(steps[0]) else (0.5 if u < float(steps[1]) else 1.0)
	rig.set_room_walked(_stood_in, float(_cfg().rooms["walked_k"]) * k)
	var level := lerpf(float(_cfg().passages["in_fight"]["still_level"]), float(look["level"]), k)
	stand_in_light(level)
	passage_pool(1.0 - k)
	var open: Array = look["door"]
	rig.set_room_door(_stood_in, smoothstep(0.0, 1.0, clampf(inverse_lerp(float(open[0]), float(open[1]), u), 0.0, 1.0)))


## The dark behind a fight's ring: a pool in the middle of the picture, `k` of it there (0 = none); the room's edges keep their light
## and all of it gives up part of its colour.
func passage_pool(k: float) -> void:
	if _pass_room != "":
		rig.set_room_drain(_pass_room, k * float(_cfg().passages["common"]["ring"]["drain"]))
	if _pool == null:
		if k <= 0.0:
			return
		_pool = _make_pool()
	var look: Dictionary = _cfg().passages["common"]["ring"]
	var r := float(look["radius"]) * size.y
	_pool.size = Vector2(r, r) * 2.0
	_pool.position = Vector2(size.x * 0.5 - r, size.y * float(look["mid_y"]) - r)
	_pool.visible = k > 0.0
	_pool.modulate.a = k


## How much of that pool is there now.
func passage_pool_now() -> float:
	return _pool.modulate.a if _pool != null and _pool.visible else 0.0


var _pool: TextureRect = null


func _make_pool() -> TextureRect:
	var look: Dictionary = _cfg().passages["common"]["ring"]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, float(look["full"]), 1.0])
	g.colors = PackedColorArray([Color(Palette.NIGHT_SKY, float(look["dark"])), Color(Palette.NIGHT_SKY, float(look["dark"])), Color(Palette.NIGHT_SKY, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var out := TextureRect.new()
	out.name = "RingPool"
	out.texture = tex
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(out)
	move_child(out, rig.get_index() + 1)
	return out


## Whether houses stand between this passage's camera and its room.
func _find_hidden() -> void:
	_pass_hidden = RoomPath.is_hidden(data.rooms()[_pass_room], data.city["buildings"], _pass_street, _pass_inside, float(_cfg().passages["common"]["lead"]))


## Ends a passage: out, the decision with everything on it; in, the camera rests in the room and the view waits for its next call.
func passage_end() -> void:
	if not passage_active:
		return
	passage_camera(1.0 if _pass_in else 0.0)
	if _pass_in:
		passage_active = false
		_stood_in = _pass_room
		return
	passage_end_street()


## The street page's own state: the camera on the decision, every room whole, the pencil, the power and the keys back.
func passage_end_street() -> void:
	passage_active = false
	entry_active = false
	_stood_in = ""
	rig.set_near_cut(0.0)
	rig.keep_clear("")
	passage_pool(0.0)
	stand_in_light(1.0)
	for id: String in rig.room_ids():
		rig.set_room_props(id, 1.0)
	if _hit != null:
		_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	if _toggle_box != null:
		_toggle_box.visible = true
	passage_marks(1.0, 1.0, 1.0)
	_hover_k = 0.0
	_hover_to = 0.0
	_push_grade()
	_refresh(false, 0.0)


## Puts the view to sleep behind a page (hidden, not drawn, no input; it keeps the city, the camera and its picture), or wakes it.
## Nothing is built again when it wakes: that is what it is kept for.
func set_asleep(on: bool) -> void:
	visible = not on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if rig != null and rig.view != null:
		rig.view.covered = on
		# Nobody sees it: it gives most of its picture memory back.
		rig.set_render_share(float(_cfg().passages["common"]["asleep_px"]) if on else 1.0)


## Awake again as the street page with no way out played: the decision of the run's position, whole, with its keys.
func wake_on_street() -> void:
	passage_active = true
	passage_end_street()


## Awake and on show behind a page (`level` = its share of light), taking no input: the room itself is the page's place.
func stand_behind(level: float) -> void:
	entry_active = true
	overlay.modulate.a = 0.0
	if _hit != null:
		_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _toggle_box != null:
		_toggle_box.visible = false
	stand_in_light(level)


## The street as a picture (the run's end stands on it): no toggle, no presses on rooms.
func set_picture_only(on: bool) -> void:
	if _toggle_box != null:
		_toggle_box.visible = not on
	if _hit != null:
		_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP


# --- Entry sequence (NA-25) -------------------------------------------------------------------

## Starts the entry: the view locks its input, shows the OVERVIEW toggle state, and the rooms and overlay go dark (the dive's
## first frame is the HQ page). `EntryCover` drives the `entry_*` calls below and ends with `entry_end`.
func entry_begin(rooms_open: bool = false) -> void:
	entry_active = true
	_entry_rooms_open = rooms_open
	if _toggle_box != null:
		_toggle_box.visible = false
	if _hit != null:
		_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_id = ""
	selected_id = ""
	base_view = StreetRouteRules.View.OVERVIEW
	_sync_toggle()
	overlay.intro = true
	overlay.reveal_s = -1.0
	overlay.mark_s = -1.0
	overlay.reveal_total = Motion.seconds(&"entry_reveal")
	overlay.focus = ""
	overlay.branch = []
	overlay.selected = ""
	_entry_occlusion(false)
	_entry_rooms(func(_layer: int) -> float: return 0.0)
	overlay.mark_dirty()


## The dive at `u` (0 = the HQ page, 1 = the street OVERVIEW; PIPELINE_SPEC 6.3). Without an HQ pose the camera holds the OVERVIEW.
func entry_dive(u: float) -> void:
	overlay.intro = true
	_entry_from_hq(u, data.overview_state())
	overlay.reveal_s = -1.0
	overlay.mark_s = -1.0
	_entry_occlusion(false)
	_entry_rooms(func(_layer: int) -> float: return 0.0)
	overlay.mark_dirty()


func _entry_stand(st: Dictionary) -> void:
	rig.set_pose(st["pose"])


func _entry_between(a: Dictionary, b: Dictionary, u: float) -> void:
	rig.set_pose((a["pose"] as NetrunPose).mix(b["pose"], NetrunCameraRig.ease(u)))


func _entry_from_hq(u: float, to: Dictionary) -> void:
	var hq := data.hq_pose()
	rig.set_pose(NetrunCameraRig.dive_pose(u, hq, to["pose"]) if hq != null else to["pose"])


func _toggle_from_hq(u: float, to: Dictionary) -> void:
	var hq := data.hq_pose()
	if hq == null:
		_entry_stand(to)
	else:
		rig.set_pose(hq.mix(to["pose"], NetrunCameraRig.ease(u)))


## REVEAL, `s` seconds in (of `total`): links write on and the rooms come up layer by layer.
func entry_reveal(s: float, total: float) -> void:
	overlay.intro = true
	_entry_stand(data.overview_state())
	_entry_occlusion(true)
	overlay.reveal_s = s
	overlay.reveal_total = total
	overlay.mark_s = -1.0
	var layers := int(data.run_graph["layers"])
	_entry_rooms(func(layer: int) -> float: return EntryBeats.up_k(layer, layers, total, s))
	overlay.mark_dirty()


## MARK, `s` seconds in: the route is drawn whole, the markers come in.
func entry_mark(s: float) -> void:
	overlay.intro = true
	_entry_stand(data.overview_state())
	_entry_occlusion(true)
	overlay.reveal_s = overlay.reveal_total
	overlay.mark_s = s
	_entry_rooms(func(_layer: int) -> float: return 1.0)
	overlay.mark_dirty()


## ZOOM at `u` (0 = OVERVIEW, 1 = DECISION): the camera eases between the two; the toggle flips at the midpoint.
func entry_zoom(u: float) -> void:
	var dec: Dictionary = _dec_state
	overlay.intro = false
	overlay.reveal_s = overlay.reveal_total
	overlay.mark_s = Motion.seconds(&"entry_mark")
	_entry_occlusion(true)
	_entry_between(data.overview_state(), dec, u)
	var to_dec := u >= 0.5
	var want := StreetRouteRules.View.DECISION if to_dec else StreetRouteRules.View.OVERVIEW
	if want != base_view:
		base_view = want
		_sync_toggle()
		rig.set_occlusion(dec["rec"] if to_dec else data.overview_state()["rec"])
	_entry_rooms(func(_layer: int) -> float: return 1.0)
	overlay.mark_dirty()


## NA-25b: the Grid / Route toggle's one camera ease at `u` (0 = the Grid's framing, the HQ page pose, 1 = the street DECISION): rooms
## open, the street's occlusion on, the overlay whole. Without an HQ pose the camera holds the DECISION.
func entry_toggle(u: float) -> void:
	var dec: Dictionary = _dec_state
	overlay.intro = false
	overlay.reveal_s = overlay.reveal_total
	overlay.mark_s = Motion.seconds(&"entry_mark")
	_entry_occlusion(true)
	_toggle_from_hq(u, dec)
	var want := StreetRouteRules.View.DECISION
	if want != base_view:
		base_view = want
		_sync_toggle()
		rig.set_occlusion(dec["rec"])
	_entry_rooms(func(_layer: int) -> float: return 1.0)
	overlay.mark_dirty()


## The end state of beat 7 (CHOOSE): DECISION on the current room, input back, the overlay whole. The same whether the beats played
## or were skipped.
func entry_end() -> void:
	entry_active = false
	_entry_rooms_open = false
	if _toggle_box != null:
		_toggle_box.visible = true
	if _hit != null:
		_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_entry_occ_on = true
	overlay.intro = false
	overlay.reveal_s = -1.0
	overlay.mark_s = -1.0
	base_view = StreetRouteRules.View.DECISION
	_sync_toggle()
	_refresh(false, 0.0)
	overlay.mark_dirty()


## The street's occlusion on (the OVERVIEW's cones, from REVEAL on) or off (the HQ page's full-height city, during the dive).
func _entry_occlusion(on: bool) -> void:
	if on == _entry_occ_on:
		return
	_entry_occ_on = on
	rig.set_occlusion(data.overview_state()["rec"] if on else {"occlusion": {"buildings": []}})


## Rooms at `up_of(layer)` of their resting energy. A room at 0 is closed: its building shows the closed facade (windows and wash),
## never a black box; between 0 and 1 the facade dissolves into the cutaway room (NA-25b; the timeline's `k`, so a skip, a scrub and the
## jack-out reverse land on the same state); under reduce effects it is open or closed, never between.
func _entry_rooms(up_of: Callable) -> void:
	for id: String in rig.room_ids():
		var k := 1.0 if _entry_rooms_open else float(up_of.call(StreetRouteRules.layer_of(data.run_graph, id)))
		if Settings.reduce_effects:
			rig.set_room_open(id, k > 0.0)
		else:
			rig.set_room_dissolve(id, k)
		rig.set_room_energy(id, _room_energy(id) * k)
