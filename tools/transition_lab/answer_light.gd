class_name AnswerLight
extends RefCounted
## Lab: teaches the city view's stage a front of power and a district that stays lit when the rest goes dark. It takes the city view's own
## shaders as they are and only asks other functions for a spot's state, so whatever that group changes is seen here too.

const INCLUDE := "#include \"city_view.gdshaderinc\""
const FRONT := "#include \"res://tools/transition_lab/answer_front.gdshaderinc\""
## Who asks for a spot's power, and what is added to a street and to the foot of a wall while the front passes.
const HOUSE := "house.xy"
const HOT := {"road": "an_hot(at.xz) * step(abs(UV.y), 0.8)", "mass": "an_hot(at.xz) * 0.22 * step(up, 14.0)", "soil": "an_hot(at.xz) * 0.12"}
## Into how many equal shares of its ground a district is cut for the front, and every how many px of the map it is measured.
const SHARES := 20
const EVERY := 4

var _stage: CityViewGround
var _look: CityNewsLookData
var _map: Image
var _from := 0.0
var _step := 0.0
## How far (metres) from its site each share of a district's ground ends, by id.
var _reach: Dictionary[int, PackedFloat32Array] = {}


## For `stage`, already open on `map` (see `CityViewGround.open`).
func _init(stage: CityViewGround, map: Texture2D, from: float, to: float, look: CityNewsLookData) -> void:
	_stage = stage
	_look = look
	_map = map.get_image()
	_from = from
	_step = (to - from) / _map.get_width()
	for m in stage._mats:
		var kind: String = CityViewGround.SHADERS.find_key(m.shader)
		assert(m.shader.code.contains(INCLUDE), "the city view's light moved")
		var at := HOUSE if kind == "mass" else "at.xz"
		var s := Shader.new()
		s.code = m.shader.code.replace(INCLUDE, FRONT).replace("cv_state(", "an_house(" if kind == "mass" else "an_state(") \
			.replace("all_dark *", "an_dark(%s) *" % at).replace("ALBEDO = col", "ALBEDO = (col + %s)" % HOT[kind])
		m.shader = s
	for key: StringName in [&"front_bright", &"front_hot", &"front_late"]:
		stage._all(key, look.get(key))
	stage._all(&"front_cluster", look.front_cluster * stage.look.metre)


## `share` (0 to 1) of the way of district `id`'s front is done, the ground nearest to its site first; id 0 = no front, share 0 = only the
## block at its site is lit. By ground
## and not by distance: a few far blocks would make it run past all that is seen in the first frames. While it runs the city view's own
## front of that district rests (`CityViewGround.set_front`).
func set_front(id: int, share: float) -> void:
	_stage._all(&"front_id", id)
	if id != 0:
		var k := _stage.look.metre
		var p := _stage.at(id) * k
		var behind := _look.front_wide * (1.5 + _look.front_late)  # so that the last houses are lit at the end
		_stage._all(&"front", Vector4(p.x, p.y, (reach(id, share) + behind * share if share > 0.0 else -10.0 * _look.front_wide) * k, _look.front_wide * k))


## The front's district is lit this far (metres) round its site from the start.
func set_seed(metres: float) -> void:
	_stage._all(&"front_seed", metres * _stage.look.metre)


## District `id` stays as it is when all else goes dark (0: none).
func keep(id: int) -> void:
	_stage._all(&"keep_id", id)


## How far from its site (metres) the front of district `id` stands when `share` of its ground is lit.
func reach(id: int, share: float) -> float:
	if not _reach.has(id):
		var all := PackedFloat32Array()
		for y in range(0, _map.get_height(), EVERY):
			for x in range(0, _map.get_width(), EVERY):
				if roundi(_map.get_pixel(x, y).r * 255.0) == id:
					all.append(_stage.at(id).distance_to(Vector2(x, y) * _step + Vector2.ONE * _from))
		all.sort()
		var found := PackedFloat32Array([0.0])
		for i in range(1, SHARES + 1):
			found.append(all[(all.size() - 1) * i / SHARES] if not all.is_empty() else 0.0)
		_reach[id] = found
	var cuts := _reach[id]
	var k := clampf(share, 0.0, 1.0) * SHARES
	var low := mini(int(k), SHARES - 1)
	return lerpf(cuts[low], cuts[low + 1], k - low)


## `map` with ground only where houses stand: a road is lit by the houses beside it, so one that leads away from them stays dark.
static func built(map: Texture2D, city: RaidBoardCity, from: float, to: float, beside: float) -> ImageTexture:
	var whole := map.get_image()
	whole.convert(Image.FORMAT_L8)
	var k := whole.get_width() / (to - from)
	var mask := Image.create_empty(whole.get_width(), whole.get_height(), false, Image.FORMAT_LA8)
	for b: PackedVector2Array in city.footprints:
		var box := PencilShapes.bounds(b).grow(beside)
		mask.fill_rect(Rect2i(Rect2((box.position - Vector2.ONE * from) * k, box.size * k)), Color.WHITE)
	var out := Image.create_empty(whole.get_width(), whole.get_height(), false, Image.FORMAT_L8)
	out.blit_rect_mask(whole, mask, Rect2i(Vector2i.ZERO, whole.get_size()), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)
