class_name AnswerStage
extends CityViewStage
## Lab: the city view's stage with a front of power. It takes the city view's own shaders as they are and only asks another
## function for a spot's state, so whatever that group changes is seen here too.

const FRONT := "#include \"res://tools/transition_lab/answer_front.gdshaderinc\""

## Into how many equal shares of its ground a district is cut for the front.
const SHARES := 20

## How far (metres) from its site each share of a district's ground ends, by id.
var _reach: Dictionary[int, PackedFloat32Array] = {}
## What the shaders were told last, and all of it at the last picture: the city is drawn only when something in it changed.
var _told: Dictionary[StringName, Variant] = {}
var _drawn := 0
## How many pictures of the city were drawn, for the report.
var drawings := 0


## As the city view opens; then the shaders learn the front.
func open(screen: Vector2) -> void:
	super.open(screen)
	for m in _mats:
		var s := Shader.new()
		s.code = m.shader.code.replace("#include \"city_view.gdshaderinc\"", FRONT).replace("cv_state(", "an_state(")
		m.shader = s


## `share` (0 to 1) of district `id`'s ground has power, the nearest to its site first; id 0 = no front. By ground and not by
## distance: a few far blocks would make the front run past all that is seen in the first frames.
func set_front(id: int, share: float, look: CityNewsLookData) -> void:
	_all(&"front_id", id)
	if id != 0:
		var p := at(id) * look_metre()
		_all(&"front", Vector4(p.x, p.y, (reach(id, share) + look.front_wide * share) * look_metre(), look.front_wide * look_metre()))
		_all(&"front_bright", look.front_bright)
	shoot()


func _all(key: StringName, value: Variant) -> void:
	if not _told.has(key) or _told[key] != value:
		_told[key] = value
		super._all(key, value)


## Draws the city if anything in it is not as in the last picture.
func shoot() -> void:
	var now := hash([_told, _eye.transform, _eye.size])
	if now != _drawn:
		_drawn = now
		drawings += 1
		super.shoot()


func look_metre() -> float:
	return look.metre


## How far from its site (metres) the front of district `id` stands when `share` of its ground is lit.
func reach(id: int, share: float) -> float:
	if not _reach.has(id):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "districts.json"))
		var map := Image.load_from_file(ProjectSettings.globalize_path(DIR + "districts.png"))
		var step := (float(d["to"]) - float(d["from"])) / map.get_width()
		var all := PackedFloat32Array()
		for y in range(0, map.get_height(), 4):
			for x in range(0, map.get_width(), 4):
				if roundi(map.get_pixel(x, y).r * 255.0) == id:
					all.append(at(id).distance_to(Vector2(x, y) * step + Vector2.ONE * float(d["from"])))
		all.sort()
		var cuts := PackedFloat32Array([0.0])
		for i in range(1, SHARES + 1):
			cuts.append(all[(all.size() - 1) * i / SHARES] if not all.is_empty() else 0.0)
		_reach[id] = cuts
	var cuts := _reach[id]
	var k := clampf(share, 0.0, 1.0) * SHARES
	var low := mini(int(k), SHARES - 1)
	return lerpf(cuts[low], cuts[low + 1], k - low)
