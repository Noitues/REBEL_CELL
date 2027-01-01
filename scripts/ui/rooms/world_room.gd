class_name WorldRoom
extends Node3D
## The hall behind one bay of the run's street in the `World` (storyboard group "rooms", docs/storyboards/transitions/group_rooms.md): what one sees through
## the window and flies into. It stands in its house's own holder, so it has the house's place and scale; every hall has the same size, whatever
## its window. It gives the poses of the camera in it; it never moves the camera and changes no state. Local axes: BU, x along the street, y up, -z into the house.

## The page the rooms' own numbers are written for.
const PAGE := Vector2(1280, 720)

## The hall's shape, `passages.common.hall`.
var look: Dictionary = {}
var kind := ""
var _elite := false
## The hall's mesh with its material (`route_room.gdshader`): the back wall is in it.
var hall: MeshInstance3D = null
var _room: Dictionary = {}
## What makes a room that is not fought in a place of its own (`look.at_rest[kind]`); {} for the others.
var rest: Dictionary = {}
## The shop's sign on its back wall; null in every other room.
var sign: RoomPicture = null
## World's name of its bay, "r<step>_<lane>".
var id := ""
var _mat: ShaderMaterial = null
## The middle of the hall's back wall, local.
var _wall := Vector3.ZERO
## The window, local: its middle, and its size.
var window := Vector3.ZERO
var window_size := Vector2.ZERO
## Where the hall begins behind the wall, local z.
var _front := 0.0
## What stands in it, when it is fought in; without being told it is the first room of a street.
var what: RoomWhat = null
var _stand_in: MeshInstance3D = null  # `show_to`
var _steep := 1.0  # its own thing is seen so far from the middle of the window (share of its half), or so far while one goes in
var _into := 1.0
var _story: MeshInstance3D = null
var _known: MeshInstance3D = null  # what the room is known by; away while its copy stands behind the window
var _world: World = null


## The hall behind bay `id` of `street`, a `p_kind` room of corporation `corp_id`; null when the street has no such bay. It goes when it is freed.
static func behind(street: WorldStreet, p_id: String, p_kind: String, elite: bool, corp_id: String, p_what: RoomWhat = null) -> WorldRoom:
	var bay: MeshInstance3D = street.fronts.rooms.get(p_id) if street != null else null
	if bay == null or not StreetRoomKit.is_kind(p_kind):
		return null
	var out := WorldRoom.new()
	out.name = "Hall_" + p_id
	out.id = p_id
	out.what = p_what
	out._build(bay.mesh.get_aabb(), p_kind, elite, corp_id)
	bay.get_parent().add_child(out)
	return out


## A hall of its own, in no house of a street: a `p_kind` room of `corp_id` that whoever asks for it places. It has no window, and no hole in the World.
static func alone(p_kind: String, elite: bool, corp_id: String) -> WorldRoom:
	var out := WorldRoom.new()
	out.name = "Hall"
	out._build(AABB(Vector3.ONE * -0.5, Vector3.ONE), p_kind, elite, corp_id)
	out._mat.set_shader_parameter(&"window_half", Vector2.ZERO)
	out.get_node(^"Window").free()
	return out


## A hall behind an opening of its own that `p_window` (BU) is the size of, in no house of a street: whoever asks for it places it, the opening's middle in its
## origin, z out of it. From outside only what is seen through the opening is there. `oval`: that shape.
static func at_window(p_window: Vector2, oval: bool, p_kind: String, elite: bool, corp_id: String, p_what: RoomWhat = null) -> WorldRoom:
	var out := WorldRoom.new()
	out.what = p_what
	out.name = "Hall"
	out._build(AABB(Vector3(-p_window.x * 0.5, -p_window.y * 0.5, 0.0), Vector3(p_window.x, p_window.y, 0.0)), p_kind, elite, corp_id)
	out._mat.set_shader_parameter(&"window_oval", oval)
	out.get_node(^"Window").free()
	return out


## A room in THE GENOME CORE: tanks with strands along its side walls, their light (`colour`) from below. The rest of it stays what its kind is.
func set_tanks(colour: Color) -> void:
	if rest.has("shop"):
		return  # nothing of theirs is in it
	_mat.set_shader_parameter(&"tanks", Vector4(colour.r, colour.g, colour.b, 1.0))


func _build(bay: AABB, p_kind: String, elite: bool, corp_id: String) -> void:
	var cfg := StreetRouteConfigData.shipped()
	look = cfg.passages["common"]["hall"]
	kind = p_kind
	if what == null:
		what = RoomWhat.of(kind, elite, 1, 0)
	_elite = elite
	rest = (look["at_rest"] as Dictionary).get(kind, {})
	window = Vector3(bay.get_center().x, bay.get_center().y, bay.end.z)
	window_size = Vector2(bay.size.x, bay.size.y)
	var w := float(look["wide"])
	var h := float(look["high"])
	var d := float(look["deep"])
	# The kit's own axes: plan x, plan y (= -z), height. The hall begins behind the front's skin and has the window in its middle.
	var x := window.x
	var y0 := -bay.position.z + float(look["wall"])
	var z0 := window.y - h * 0.5
	var front := [[x - w * 0.5, y0, z0], [x + w * 0.5, y0, z0], [x + w * 0.5, y0, z0 + h], [x - w * 0.5, y0, z0 + h]]
	var back := front.map(func(p: Array) -> Array: return [p[0], float(p[1]) + d, p[2]])
	_front = -y0
	_wall = Vector3(x, window.y, -(y0 + d))
	var rooms := _kit_look()
	_mat = RoomMaterial.make(kind, elite, corp_id)
	_mat.set_shader_parameter(&"window_mid", window)
	_mat.set_shader_parameter(&"window_half", window_size * 0.5)
	_mat.set_shader_parameter(&"lamp_k", 1.0)
	_mat.set_shader_parameter(&"lamp_at", _wall + Vector3(0, h * float(look["lamp_up"]), 0))
	_mat.set_shader_parameter(&"lamp_rest", float(look["lamp_rest"]))
	_mat.set_shader_parameter(&"lamp_gain", float((look["lamp_gain_of"] as Dictionary).get(kind, look["lamp_gain"])))
	_mat.set_shader_parameter(&"lamp_tint", light_colour())
	_room = {"front": front, "back": back}
	hall = MeshInstance3D.new()
	hall.name = "Hall"
	_furnish()
	_tell()
	set_bare(false)
	hall.material_override = _mat
	hall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hall)
	if rest.has("shop"):
		_shop(rest["shop"])
	var reveal := MeshInstance3D.new()
	reveal.name = "Window"
	reveal.mesh = StreetRoomKit.window_mesh(window.x, -window.z, y0, window.y - window_size.y * 0.5, window_size, float(look["frame"]), rooms)
	reveal.material_override = _mat
	reveal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(reveal)


## For a window one looks into so steeply that only a side wall is seen: what the room is known by stands right behind it too, turned to `eye` (the World's),
## until one sees in from the front (`see_from`). `steep`: `passages.helix.steep`.
func show_to(eye: Vector3, steep: Dictionary) -> void:
	_steep = float(steep["from"])
	_into = float(steep["into"])
	if not is_steep(eye):
		return
	var to := to_local(eye) - window
	var across := Vector2(to.x, to.z).normalized()
	var high := window_size.y * 0.5 * float(steep["high"])
	var wide := minf(window_size.x * across.y * float(steep["wide"]), high * RoomStory.PANE_WIDE)
	var kit := LockKit.new()
	if what != null:
		RoomStory.show_alone(kit, what, wide, high, RoomMaterial.rgb(StreetRouteConfigData.shipped().rooms["prop"]))
	elif RoomWhat.form_of(kind) != &"":
		RoomFoe.draw(kit, RoomWhat.form_of(kind), Vector3.ZERO, wide, high, RoomMaterial.color_of(kind, _elite), RoomStory.HERO)
		kit.lay_over(0, RoomStory.HERO, Vector3.ZERO, wide, high)
	else:
		return
	_stand_in = MeshInstance3D.new()
	_stand_in.name = "StandIn"
	_stand_in.mesh = kit.commit()
	_stand_in.material_override = _mat
	_stand_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back := float(steep["at"]) * float(look["wide"]) * 0.5 / maxf(absf(across.x), 0.01)  # along the way one looks, this share of it to the side wall
	_stand_in.position = window + Vector3(-across.x * back, -window_size.y * 0.5 * float(steep["low"]), -across.y * back)
	_stand_in.rotation.y = atan2(across.x, across.y)
	add_child(_stand_in)
	_stand_in.set_instance_shader_parameter(&"seat", _stand_in.position)
	_swap(true)


## Whether who looks in from `eye` outside does not see through the window what the room is known by: a wall is before it.
func is_steep(eye: Vector3, into := false) -> bool:
	var from := to_local(eye) - window
	if from.z <= 0.0:
		return false
	var at: Array = StreetRouteConfigData.shipped().rooms["lock"]["story"]["key_at"]
	var side := (-1.0 if what.layout == 1 else 1.0) if what != null else -signf(from.x)
	var thing := _wall - window + Vector3(side * float(at[0]) * float(look["wide"]), 0.0, float(at[2]))
	var through := lerpf(from.x, thing.x, from.z / (from.z - thing.z)) / (window_size.x * 0.5)  # where the way to it goes through the window
	return absf(through) > 1.0 or -side * through > (_into if into else _steep)  # past the edge, or near that the eye is on: the wall of the house is thick


## The eye is at `eye` (the World's) now; `into`: on its way into this room.
func see_from(eye: Vector3, into := false) -> void:
	if _stand_in != null:
		_swap(is_steep(eye, into))


func _swap(copied: bool) -> void:
	_stand_in.visible = copied
	if _known != null:
		_known.visible = not copied


## The hall without the things that stand in it (`bare`: the fight's lock brings its own), or with them; while a lock hangs in it it stays bare.
func set_bare(bare: bool) -> void:
	hall.mesh = StreetRoomKit.build_mesh(_room, kind, _elite, RoomMaterial.color_of(kind, _elite), _kit_look(), true, bare or has_lock or _story != null)
	if _story != null:
		_story.visible = not (bare or has_lock)


## What a fight room is: its things, and the one light it is known by (`rooms.lock.story`).
func _tell() -> void:
	if what == null:
		return
	var told: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]
	var size := Vector2(look["wide"], look["high"])
	var kit := LockKit.new()
	var thing := LockKit.new()
	RoomStory.lay(kit, what, size, float(look["props"]), RoomMaterial.rgb(StreetRouteConfigData.shipped().rooms["prop"]), thing)
	_story = MeshInstance3D.new()
	_story.name = "Story"
	_story.mesh = kit.commit()
	_story.material_override = _mat
	_story.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_story.position = _wall + Vector3.DOWN * size.y * 0.5
	add_child(_story)
	_story.set_instance_shader_parameter(&"seat", _story.position)
	_known = MeshInstance3D.new()
	_known.name = "Thing"
	_known.mesh = thing.commit()
	_known.material_override = _mat
	_known.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_story.add_child(_known)
	_known.set_instance_shader_parameter(&"seat", _story.position)
	_mat.set_shader_parameter(&"wall_of", RoomWhat.WALLS[what.what])
	var side := -1.0 if what.layout == 1 else 1.0
	var at: Array = told["key_at"]  # shares of the wall: out from its middle, up; BU off it: the lit thing itself
	_mat.set_shader_parameter(&"key_at", _wall + Vector3(side * float(at[0]) * size.x, float(at[1]) * size.y, float(at[2])))
	_mat.set_shader_parameter(&"key_col", what.key)
	_mat.set_shader_parameter(&"key", Vector3(told["key"][0], told["key"][1], told["key"][2]))
	_mat.set_shader_parameter(&"key_rests", Vector2(told["key_rests"][0], told["key_rests"][1]))
	_mat.set_shader_parameter(&"cool_col", what.cool)
	_mat.set_shader_parameter(&"hero_rests", what.rests)
	_mat.set_shader_parameter(&"cool", Vector2(told["cool"][0], told["cool"][1]))
	_mat.set_shader_parameter(&"tint", what.tint)
	_mat.set_shader_parameter(&"store_fill", what.store)


func _kit_look() -> Dictionary:
	var rooms := StreetRouteConfigData.shipped().rooms.duplicate(true)
	rooms["frame_bu"] = 0.0
	rooms["prop_depth"] = float(look["props"])
	if rest.has("things"):
		rooms["things"] = (rest["things"] as Array).map(_thing)
	return rooms


## The colour of the hall's own light.
func light_colour() -> Color:
	return RoomMaterial.rgb(rest["light"]) if rest.has("light") else (what.key if what != null else RoomMaterial.color_of(kind, _elite))


## How broad the picture is at the back wall in the room's own pose, BU.
func _across() -> float:
	return float(look["wide"]) * float(rest.get("margin", StreetRouteConfigData.shipped().passages["common"]["margin"]))


## `at` (shares of the picture at rest, y down) on the back wall, from its middle, BU.
func _on_wall(at: Vector2) -> Vector2:
	return (at - Vector2(0.5, 0.5)) * Vector2(1.0, -1.0) * _across() * Vector2(1.0, PAGE.y / PAGE.x)


## One thing of `rest.things` ([left, top, right, foot in shares of the picture at rest, how far it stands from the back wall: from, to (BU), what it is
## made of, its colour]) as `StreetRoomKit` builds it.
func _thing(t: Array) -> Array:
	var a := _on_wall(Vector2(t[0], t[3]))
	var b := _on_wall(Vector2(t[2], t[1]))
	var size := Vector2(look["wide"], look["high"])
	var deep := float(look["deep"])
	return [a.x / size.x, b.x / size.x, maxf(0.0, a.y / size.y + 0.5), b.y / size.y + 0.5, 1.0 - float(t[5]) / deep, 1.0 - float(t[4]) / deep,
		StreetRoomKit.Surface[String(t[6]).to_upper()], RoomMaterial.rgb(t[7])]


## Its light, the opening in its back wall and what is written there.
func _furnish() -> void:
	if rest.is_empty():
		return
	var at: Array = rest["light_at"]
	var spot := _on_wall(Vector2(at[0], at[1]))
	_mat.set_shader_parameter(&"hall_wall", _wall.z)
	_mat.set_shader_parameter(&"glow_at", _wall + Vector3(spot.x, spot.y, float(at[2])))
	_mat.set_shader_parameter(&"glow_col", light_colour())
	_mat.set_shader_parameter(&"glow_k", float(rest["light_gain"]))
	_mat.set_shader_parameter(&"glow_reach", float(rest["light_reach"]))
	_mat.set_shader_parameter(&"glow_rest", float(rest["light_rest"]))
	_mat.set_shader_parameter(&"lamp_gain", 0.0)
	_mat.set_shader_parameter(&"mark_k", 0.0)
	if rest.has("ours_at"):
		_mat.set_shader_parameter(&"mark_b_at", Vector2(rest["ours_at"][0], rest["ours_at"][1]))
	if rest.has("opening"):
		_open_wall(rest["opening"])
	if rest.has("word"):
		var w: Dictionary = rest["word"]
		var word := RoomPicture.of_word(String(w["text"]), int(w["step"]), float(w["tilt"]))
		add_child(word)
		var mid := _on_wall(Vector2(w["at"][0], w["at"][1]))
		var wide := float(w["wide"]) * _across()
		_mat.set_shader_parameter(&"note_tex", word.get_texture())
		_mat.set_shader_parameter(&"note", Vector4(mid.x, mid.y, wide, wide * float(word.size.y) / float(word.size.x)))


func _open_wall(o: Dictionary) -> void:
	var a := _on_wall(Vector2(o["at"][0], o["at"][3]))
	var b := _on_wall(Vector2(o["at"][2], o["at"][1]))
	var deep := float(o["deep"])
	_mat.set_shader_parameter(&"gate", Vector4(a.x, a.y, b.x, b.y))
	_mat.set_shader_parameter(&"gate_kind", 2 if o.has("store") else 1)
	_mat.set_shader_parameter(&"gate_bars", Vector2(o["panes"][0], o["panes"][1]))
	_mat.set_shader_parameter(&"gate_wall", float(o["thick"]))
	_mat.set_shader_parameter(&"view_deep", deep)
	_mat.set_shader_parameter(&"view_gain", float(o["gain"]))
	if o.has("store"):
		_mat.set_shader_parameter(&"store_light", RoomMaterial.rgb(o["store"]))
		return
	# The picture behind it fills the page in the room's own pose, so its parts stand where they stood on the page.
	var eye := _across() * 0.5 / tan(deg_to_rad(float(look["lens"]) * 0.5))
	_mat.set_shader_parameter(&"view_half", Vector2(1.0, PAGE.y / PAGE.x) * _across() * 0.5 * (1.0 + deep / eye))
	if o.has("sky"):
		var night := GradientTexture2D.new()
		night.gradient = Gradient.new()
		night.gradient.colors = PackedColorArray([RoomMaterial.rgb(o["sky"][0]), RoomMaterial.rgb(o["sky"][1])])
		night.fill_to = Vector2(0.0, 1.0)
		_mat.set_shader_parameter(&"view_tex", night)
	if o.has("picture"):
		_mat.set_shader_parameter(&"view_tex", load(String(o["picture"])))


## The shop's own things and its sign (`ShopRoom`); nothing of the corporation is on its walls.
func _shop(shop: Dictionary) -> void:
	_mat.set_shader_parameter(&"crest_k", 0.0)
	var second: Dictionary = shop["light"]
	var spot := _on_wall(Vector2(second["at"][0], second["at"][1]))
	_mat.set_shader_parameter(&"glow_b_at", _wall + Vector3(spot.x, spot.y, float(second["at"][2])))
	_mat.set_shader_parameter(&"glow_b_col", RoomMaterial.rgb(shop["pink"]))
	_mat.set_shader_parameter(&"glow_b", Vector2(second["gain"], second["reach"]))
	var things := MeshInstance3D.new()
	things.name = "Shop"
	var size := Vector2(look["wide"], look["high"])
	things.mesh = ShopRoom.mesh(shop, size, _across(), _across() * 0.5 / tan(deg_to_rad(float(look["lens"]) * 0.5)))
	things.material_override = _mat
	things.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	things.position = _wall + Vector3.DOWN * size.y * 0.5
	add_child(things)
	things.set_instance_shader_parameter(&"seat", things.position)


## The shop's sign of visit `key` on its wall, sharp for a picture `pixels` large.
func show_sign(key: String, pixels: Vector2i) -> void:
	if sign != null or not rest.has("shop"):
		return
	var at: Array = rest["shop"]["sign"]  # its left and top on the page, and how high it is
	sign = RoomPicture.of_sign(key, maxi(1, roundi(float(at[2]) * pixels.y / PAGE.y)))
	add_child(sign)
	var a := _on_wall(ShopRoom.share(Vector2(at[0], at[1])))
	var high := a.y - _on_wall(ShopRoom.share(Vector2(at[0], float(at[1]) + float(at[2])))).y
	var wide := high * sign.size.x / sign.size.y
	_mat.set_shader_parameter(&"note_tex", sign.get_texture())
	_mat.set_shader_parameter(&"note", Vector4(a.x + wide * 0.5, a.y - high * 0.5, wide, high))


## Asks `world` for the hole this hall stands in. `World` keeps one; the hall gives it back when it leaves.
func open_in(world: World) -> void:
	_world = world
	world.hall = self
	var box := Transform3D(Basis.IDENTITY, window)
	world.open_bay(id, (global_transform * box).affine_inverse(), Vector4(window_size.x, window_size.y, float(look["wide"]), float(look["high"])) * 0.5,
		Vector3(float(look["before"]), _front - window.z, _wall.z - window.z - float(look["store"])))


## Whether an eye at `at` (world) stands in this hall, `room` clear of its walls: then its walls are all there is to see.
func holds(at: Vector3, room: float) -> bool:
	var p := global_transform.affine_inverse() * at
	var air := room / global_basis.x.length()
	return absf(p.x - _wall.x) < float(look["wide"]) * 0.5 - air and absf(p.y - _wall.y) < float(look["high"]) * 0.5 - air and p.z < _front - air and p.z > _wall.z + air


## The hall as `StreetRoomKit.frame_of` reads a room (plan x, plan y = -z, height; BU): what hangs on its walls is a child of this node.
func room() -> Dictionary:
	return _room


## The pose a fight is played from: square to the back wall, which is `ring.wall` of the picture wide, its middle at `ring.mid_y` of its height.
func ring_pose(aspect: float) -> WorldPose:
	var ring: Dictionary = StreetRouteConfigData.shipped().passages["common"]["ring"]
	var wide := float(look["wide"]) / float(ring["wall"])
	return _square(wide, (0.5 - float(ring["mid_y"])) * wide / aspect)


## The pose of every other room: square to the back wall, all of it in the picture.
func whole_pose(aspect: float) -> WorldPose:
	return _square(minf(_across(), float(look["high"]) * aspect), 0.0)


## The pose before the window, on the way in and out: square to it, all of it in the picture with `air` round it. From there on the way is straight.
func window_pose(aspect: float, air: float) -> WorldPose:
	var wide := maxf(window_size.x, window_size.y * aspect) * air
	return _pose(window, wide)


## `wide` BU across at the back wall, the wall's middle `up` BU above the picture's middle.
func _square(wide: float, up: float) -> WorldPose:
	return _pose(_wall + Vector3.DOWN * up, wide)


func _pose(at: Vector3, wide: float) -> WorldPose:
	var into := (global_basis * Vector3.FORWARD).normalized()
	return WorldPose.new(global_transform * at, rad_to_deg(atan2(-into.z, into.x)), 0.0, wide * global_basis.x.length(), float(look["lens"]))


## The middle of the back wall, local.
func wall_middle() -> Vector3:
	return _wall


## Whether an elite is fought in it.
func is_elite() -> bool:
	return _elite


## The four corners of the back wall, in the world.
func wall_corners() -> PackedVector3Array:
	var h := Vector2(float(look["wide"]), float(look["high"])) * 0.5
	return global_transform * PackedVector3Array([_wall + Vector3(-h.x, -h.y, 0), _wall + Vector3(h.x, -h.y, 0), _wall + Vector3(h.x, h.y, 0), _wall + Vector3(-h.x, h.y, 0)])


## The room stands behind a page or a fight that needs `level` of its light (1: all of it).
func set_still(level: float) -> void:
	_mat.set_shader_parameter(&"still", level)


## The hall's light: `level` of its own (its page dims it), `drain` of its colour out.
func set_light(level: float, drain: float) -> void:
	var shipped := StreetRouteConfigData.shipped()
	_mat.set_shader_parameter(&"energy", minf(float(shipped.rooms["energy_lit"]) * level, float(shipped.world["energy_most"])))
	_mat.set_shader_parameter(&"drain", drain)


## How much stronger than in a street its light is, for a room that is looked at from far off. Call it after `set_light`.
func set_shine(k: float) -> void:
	_mat.set_shader_parameter(&"energy", float(_mat.get_shader_parameter(&"energy")) * k)


## The dark behind a fight's ring, `k` of it.
func set_pool(k: float) -> void:
	_mat.set_shader_parameter(&"pool_k", k)


## The hall stands in the walked rooms' lime by `k`.
func set_walked(k: float) -> void:
	_mat.set_shader_parameter(&"walked_k", k)
	_mat.set_shader_parameter(&"glow_col", light_colour().lerp(RoomMaterial.rgb(StreetRouteConfigData.shipped().rooms["walked_light"]), k))
	_mat.set_shader_parameter(&"lamp_tint", light_colour().lerp(RoomMaterial.rgb(StreetRouteConfigData.shipped().rooms["walked_light"]), k))


## A lock hangs on the door (`RoomLock`): the lock moves it.
var has_lock := false


## A fight room's door stands open by `k` (0 to 1).
func set_door(k: float) -> void:
	if has_lock:
		return
	if kind == RoomMaterial.FIGHT_KIND:
		_mat.set_shader_parameter(&"door_open", clampf(k, 0.0, 1.0) * float(StreetRouteConfigData.shipped().rooms["door_gap"]))


## Our light in the hall goes out by `share`, from `lit` (none: as a room we are in has it); what glows by itself in its walls stays.
func dark(share: float, lit: float = -1.0) -> void:
	_mat.set_shader_parameter(&"energy", lerpf(lit if lit >= 0.0 else float(StreetRouteConfigData.shipped().rooms["energy_lit"]), float(look["dark"]), share))


## The hall's light as it is now, for `dark`.
func light() -> float:
	return float(_mat.get_shader_parameter(&"energy"))


## How far the hall stands in our lime now.
func walked() -> float:
	var k: Variant = _mat.get_shader_parameter(&"walked_k")
	return float(k) if k != null else 0.0


## From where the camera stands in `world` straight back out of the window, then to `to`.
func out_path(world: World, to: WorldPose) -> CameraPath:
	var aspect := world.size.x / maxf(1.0, world.size.y)
	return CameraPath.new(world.shown()).to(window_pose(aspect, float(look["air"])), float(look["out"])).to(to, float(look["on"]))


## The hall goes; until then it stands, whatever the camera does.
func leave() -> void:
	if is_instance_valid(_world):
		_world.open_bay("")
		if _world.hall == self:
			_world.hall = null
	queue_free()
