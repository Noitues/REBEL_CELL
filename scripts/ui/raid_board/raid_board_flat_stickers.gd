class_name RaidBoardFlatStickers
extends Node3D
## The traps' stickers as they lie on the road, for the camera down in the street: whoever comes stands over them. The same print as on the
## map (RaidBoardGlyphs), laid flat in the city. View only.

const PRINT_PX := 256
## The sticker's radius is this share of its print's side: its border and shadow need room.
const FILLS := 0.36
## Over the road and the foam that covers it, under whoever stands on it (metres; draw order).
const HIGH := 1.7
const ORDER := 4
## That of a CAR FIRE lies so far before its car (metres), not under it.
const BY_CAR := 21.0

var look: RaidBoardLookData
## Corner -> {key, draw: Callable(on, at, r)}: the sticker there is not whole, and drawn like this.
var own: Dictionary = {}
## None of them is seen: something plays that they would lie before.
var away := false
## While the camera is at an event only the stickers of these corners are seen, and those a part has a hand in (`own`); empty: all of them.
var only: Array[int] = []
var _prints: Dictionary = {}  # kind and whether it rests -> SubViewport
var _lie: Dictionary = {}  # corner -> {node, mat, key}
var _glints: Dictionary = {}  # corner -> seconds it still glints


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "FlatStickers"


func clear() -> void:
	for q: Dictionary in _lie.values():
		(q["node"] as Node).queue_free()
	_lie.clear()
	_glints.clear()
	away = false
	only.clear()


## Lays the stickers of `traps` (a frame's) on the road at `corners` (city metres), dimmer where one of `stands` stands on it; none while `near` is less than a half: then they stand on the map.
func lay(traps: Array, corners: PackedVector2Array, stands: Array, near: float) -> void:
	visible = near >= 0.5 and not away
	if not visible:
		return
	var there := {}
	for t: Dictionary in traps:
		var n := int(t["corner"])
		there[n] = true
		var key := "%s%d%s" % [t["kind"], int(int(t["cool"]) > 0), (own.get(n, {}) as Dictionary).get("key", "")]
		if _lie.has(n) and _lie[n]["key"] == key:
			continue
		if _lie.has(n):
			(_lie[n]["node"] as Node).queue_free()
		_lie[n] = _put(t["kind"], int(t["cool"]) > 0, key, corners[n], (own.get(n, {}) as Dictionary).get("draw", Callable()))
	for n: int in _lie:
		(_lie[n]["node"] as Node3D).visible = only.is_empty() or only.has(n) or own.has(n) or _glints.has(n)
		var trodden := stands.any(func(p: Vector2) -> bool: return p.distance_to(corners[n]) < look.flat_sticker * 2.0)
		var light := look.flat_light if trodden else 1.0
		if _glints.has(n):
			light += look.glint * sin(maxf(0.0, float(_glints[n])) / look.glint_seconds * PI)
		(_lie[n]["mat"] as StandardMaterial3D).albedo_color = Color(Palette.NO_TINT * light, 1.0)
	for n: int in _lie.keys():
		if not there.has(n):
			(_lie[n]["node"] as Node).queue_free()
			_lie.erase(n)


## The light runs over the sticker at corner `n` once.
func glint(n: int) -> void:
	if not Settings.reduce_motion and not Settings.reduce_effects:
		_glints[n] = look.glint_seconds


func _process(delta: float) -> void:
	for n: int in _glints.keys():
		_glints[n] = float(_glints[n]) - delta
		if float(_glints[n]) <= 0.0:
			_glints.erase(n)


func _put(kind: String, rests: bool, key: String, at: Vector2, drawn: Callable) -> Dictionary:
	var node := MeshInstance3D.new()
	var card := PlaneMesh.new()
	card.size = Vector2.ONE * look.flat_sticker / FILLS * look.metre
	node.mesh = card
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _print(kind, rests, key, drawn).get_texture()
	mat.no_depth_test = true
	mat.render_priority = ORDER
	node.material_override = mat
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var right := Vector3(sin(yaw), 0.0, cos(yaw))
	if kind == "FIRE":
		at += Vector2(-cos(yaw), sin(yaw)) * BY_CAR
	node.transform = Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)) * Basis(Vector3.UP, look.flat_turn), Vector3(at.x, HIGH, at.y) * look.metre)
	add_child(node)
	return {"node": node, "mat": mat, "key": key}


## The print of a sticker, made once.
func _print(kind: String, rests: bool, key: String, drawn: Callable) -> SubViewport:
	if _prints.has(key):
		return _prints[key]
	var out := SubViewport.new()
	out.size = Vector2i.ONE * PRINT_PX
	out.transparent_bg = true
	out.disable_3d = true
	out.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ink := Control.new()
	ink.size = Vector2.ONE * PRINT_PX
	ink.draw.connect(func() -> void:
		if drawn.is_valid():
			drawn.call(ink, Vector2.ONE * PRINT_PX * 0.5, PRINT_PX * FILLS)
			return
		RaidBoardGlyphs.trap_sticker(ink, kind, Vector2.ONE * PRINT_PX * 0.5, PRINT_PX * FILLS, Palette.DISABLED if rests else look.trap_color(kind)))
	out.add_child(ink)
	add_child(out)
	_prints[key] = out
	return out
