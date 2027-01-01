class_name RaidBoardDebris
extends Node3D
## What a blow throws up: dust that rolls over the street and settles, stones that fly, fall and lie there a while, and the cracks under
## something heavy. After docs/art_reference/raid/gemini_target/effects.jpg. View only, and none of it with reduced motion.

const DUST := preload("res://shaders/raid_board/raid_dust.gdshader")
const RING := preload("res://shaders/raid_board/raid_ring.gdshader")
const CRACK := preload("res://shaders/raid_board/raid_crack.gdshader")
const LUMPS: Array[PackedScene] = [preload("res://assets/raid/props/lump0.glb"), preload("res://assets/raid/props/lump1.glb"), preload("res://assets/raid/props/lump2.glb")]
const SLABS: Array[PackedScene] = [preload("res://assets/raid/props/slab0.glb"), preload("res://assets/raid/props/slab1.glb"), preload("res://assets/raid/props/slab2.glb")]
const BROKEN: Array[PackedScene] = [preload("res://assets/raid/props/broken0.glb"), preload("res://assets/raid/props/broken1.glb"), preload("res://assets/raid/props/broken2.glb")]
## Lengths of a broken roadblock, of all its pieces.
const HALVES := 5
const HALF_FAR := 24.0
## How fast a plate of armour flies on and up (world units a second, at full size).
const PLATE_FAR := 60.0
const PLATE_UP := 190.0
const GRAVITY := 260.0
const ORDER := 5
const CRACK_ORDER := 2
const DUST_ORDER := 12
## Seconds stones lie before they go, and take to go; seconds the street takes to crack.
const LIE := 4.0
## Seconds foam that was flung about is seen.
const FLUNG := 0.8
## And flies so many times as far as a stone.
const FOAM_FAR := 3.0
## Burning bits of it fly farther, and look as foam does so many seconds after fire took it (least, most).
const EMBERS_FAR := 6.5
const EMBER_AGES := Vector2(0.12, 0.36)
const GO := 0.4
const DUST_AT := 0.08
## Dust that is thrown one way is spread so wide (radians).
const DUST_FAN := 2.3
## Dust round something that came down starts so far out (shares of its half): it lies on what it hit, and would hide what is under its edge.
const RIM_OUT := 1.3
## What is left of a roadblock lies this much longer.
const STAY := 4.0
const CRACKING := 0.12
## The light of a landing, seconds.
const FLASHING := 0.5
const FLASH := preload("res://shaders/raid_board/raid_flash.gdshader")
## How much of its speed a stone keeps as it bounces.
const BOUNCE := 0.32
## Broken pieces are lined this much thinner than what they broke off.
const LINE_SHARE := 0.6
const SPLINTERING := 0.3
const SPARK := preload("res://shaders/raid_board/raid_spark.gdshader")
## Seconds the longest spark flies, how wide one is, how far and how high they are thrown (world units, a second; least and most), at full size.
const SPARKING := 0.95
const SPARK_WIDE := 0.24
const SPARK_FAR := Vector2(25.0, 185.0)
const SPARK_UP := Vector2(12.0, 95.0)
## Bends of one's arc.
const SPARK_BENDS := 9
## Metres round it that a single spark lights, and seconds that light takes to go.
const SPARK_LIGHT := 5.0
const SPARK_FADES := 0.28
## Metres round a flash of share 1 that it lights.
const FLASH_LIGHT := 70.0

## Something here shines: round world point `at`, `reach` metres far, for `seconds`.
signal lit(at: Vector3, reach: float, tone: Color, seconds: float)

static var _meshes: Dictionary[PackedScene, Mesh] = {}  # `mesh_of`
var look: RaidBoardLookData
## What things are of their size on the map: smaller down in the street.
var bulk := 1.0
## The blow stays as it is (its light, its sparks): a name stands on it.
var still := false
var _clouds: Array[Dictionary] = []  # {node, mat, t}
var _flashes: Array[Dictionary] = []  # the same
var _showers: Array[Dictionary] = []  # of sparks, the same
var _stones: Array[Dictionary] = []  # {node, v, spin, t, size, rest: where its middle lies, floor: the street, as high as it was thrown from}
var _splashes: Array[RaidBoardSplash] = []
var _cracks: Dictionary = {}  # key -> {node, mat, t}


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Debris"


func clear() -> void:
	for c in get_children():
		c.queue_free()
	_clouds.clear()
	_flashes.clear()
	_showers.clear()
	_stones.clear()
	_splashes.clear()
	_cracks.clear()


## The mesh of a model that is one piece.
static func mesh_of(scene: PackedScene) -> Mesh:
	if not _meshes.has(scene):
		var root := scene.instantiate()
		_meshes[scene] = (root.get_child(0) as MeshInstance3D).mesh
		root.free()
	return _meshes[scene]


## Dust rolls out from world point `at`; `share` = how much of a container's; of another `tone` it is smoke; `along`: it is thrown that way.
func dust(at: Vector3, share: float = 1.0, tone: Color = look.dust_color, along: Vector3 = Vector3.ZERO) -> void:
	_cloud(at, share, tone, Vector3.ZERO, Vector3.ZERO, along)


## Dust bursts out all round something that came down flat at world point `at`, from under its edges: it reaches `long` and `deep` from its middle.
func rim(at: Vector3, long: Vector3, deep: Vector3) -> void:
	_cloud(at, 1.0, look.dust_color, long, deep)


func _cloud(at: Vector3, share: float, tone: Color, long: Vector3, deep: Vector3, along: Vector3 = Vector3.ZERO) -> void:
	var flat := long != Vector3.ZERO
	var wide := look.dust_wide * bulk * share * look.metre * (look.number(&"RIM_WIDE") if flat else 1.0)
	var big := look.dust_wide * bulk * look.metre * sqrt(share) * (look.number(&"RIM_BIG") if flat else 1.0)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	GlLight.fill(mm, roundi(look.dust_clouds * share * (1.6 if flat else 1.0)))
	for i in mm.instance_count:
		var way := Vector2.RIGHT.rotated(TAU * i / mm.instance_count + RaidBoardEffects.luck(i)) * lerpf(0.35, 1.0, sqrt(RaidBoardEffects.luck(i + 50)))
		var from := Vector3(way.x, 0, way.y) * wide * 0.3
		if along != Vector3.ZERO:  # most of it ahead, fanned
			way = Vector2(along.x, along.z).normalized().rotated((RaidBoardEffects.luck(i + 17) - 0.5) * DUST_FAN) * lerpf(0.15, 1.0, RaidBoardEffects.luck(i + 50))
			from = Vector3(way.x, 0, way.y) * wide * 0.3
		if flat:  # on its edge, and away from it
			var on := way / maxf(absf(way.x), absf(way.y))
			from = (long * on.x + deep * on.y) * RIM_OUT
			way = Vector2(from.x, from.z).normalized() * lerpf(0.5, 1.0, RaidBoardEffects.luck(i + 50))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + from))
		mm.set_instance_custom_data(i, Color(way.x, way.y, RaidBoardEffects.luck(i + 90), big * lerpf(0.3, 1.15, pow(RaidBoardEffects.luck(i + 130), 1.5))))
	var mat := ShaderMaterial.new()
	mat.shader = DUST
	mat.render_priority = DUST_ORDER
	mat.set_shader_parameter(&"tone", tone)
	mat.set_shader_parameter(&"wide", wide)
	if flat:
		mat.set_shader_parameter(&"open_mid", 0.0)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	mat.set_shader_parameter(&"age", DUST_AT)
	_clouds.append({"node": node, "mat": mat, "t": DUST_AT * look.dust_seconds})  # it is there with the blow


## A light on the street where something heavy lands or fire takes hold at world point `at`, for a moment. With `to` (the way to the camera, 1 long) it stands
## upright before what it lights.
func flash(at: Vector3, share: float, tone: Color = look.impact, to: Vector3 = Vector3.ZERO) -> void:
	if Settings.reduce_effects:
		return
	var node := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * look.dust_wide * 5.0 * bulk * share * look.metre
	node.mesh = flat
	node.position = at + Vector3.UP * 0.3
	var mat := ShaderMaterial.new()
	mat.shader = FLASH
	mat.render_priority = CRACK_ORDER
	if to != Vector3.ZERO:
		var right := Vector3.UP.cross(to).normalized()
		node.basis = Basis(right, to, right.cross(to))
		mat.render_priority = DUST_ORDER + 1
	mat.set_shader_parameter(&"tone", tone)
	node.material_override = mat
	add_child(node)
	_flashes.append({"node": node, "mat": mat, "t": 0.0})
	lit.emit(at, FLASH_LIGHT * bulk * share, tone, FLASHING)


## Foam is thrown up at world point `at` (on the street), where something runs into it or falls on it `along` (zero: straight down), `share` of a
## machine's height wide and high; it leaps at once, stands `stays` seconds, and as long as the name does, and sinks.
func splash(at: Vector3, share: float, along: Vector3 = Vector3.ZERO, stays: float = look.number(&"SPLASH_STAYS")) -> void:
	if Settings.reduce_effects:
		return
	var crown := RaidBoardSplash.new(look, look.body_high * bulk * look.metre * share, along, stays)
	crown.position = at
	add_child(crown)
	_splashes.append(crown)


## A push of air runs out over the street from world point `at`, `wide` world units far: a ring of dust.
func ring(at: Vector3, wide: float, tone: Color) -> void:
	if Settings.reduce_effects:
		return
	var node := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * wide * 2.0
	node.mesh = flat
	node.position = at + Vector3.UP * 0.35
	var mat := ShaderMaterial.new()
	mat.shader = RING
	mat.render_priority = CRACK_ORDER
	mat.set_shader_parameter(&"tone", tone)
	node.material_override = mat
	add_child(node)
	_flashes.append({"node": node, "mat": mat, "t": 0.0})


## `count` pieces fly from world point `at`, `along` the way of the blow: "WALL" slabs with their steel and stones, "BOX" broken pavement, "RAM" stones only, "FOAM" lumps of it, "EMBERS" the same, burning.
func throw(at: Vector3, count: int, kind: String, along: Vector3 = Vector3.ZERO) -> void:
	for i in count:
		var half := kind == "WALL" and i < HALVES
		var slab := kind in ["WALL", "BOX"] and i % (3 if kind == "WALL" else 2) == 0
		var b := MeshInstance3D.new()
		b.mesh = RaidBoardFoam.ball() if kind in ["FOAM", "EMBERS"] else mesh_of(BROKEN[i % 3] if half else SLABS[(i / 2) % 3])
		var size := look.wall_high * bulk * look.metre * ((0.62 if kind == "WALL" else 0.44) if slab else lerpf(0.1, 0.24, pow(RaidBoardEffects.luck(i + 3), 2.0)) * (0.9 if kind == "FOAM" else 0.7 if kind == "EMBERS" else 1.0))
		if half:
			size = look.wall_high * bulk * look.metre
		if kind in ["FOAM", "EMBERS"]:
			var foam := ShaderMaterial.new()
			foam.shader = RaidBoardFoam.DROP
			foam.render_priority = ORDER
			foam.set_shader_parameter(&"loose", 1.0)
			foam.set_shader_parameter(&"tone", look.foam_body)
			if kind == "EMBERS":
				foam.set_shader_parameter(&"ember", lerpf(EMBER_AGES.x, EMBER_AGES.y, RaidBoardEffects.luck(i + 9)))
			b.material_override = foam
		else:
			b.material_override = _thin(RaidBoardParts.skin(size, ORDER, true), size)
			if not half and not slab:  # a small stone has a thin line
				((b.material_override as ShaderMaterial).next_pass as ShaderMaterial).set_shader_parameter(&"width", look.chip_line)
				b.scale.y *= 0.6
			(b.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.8)
			if half:
				(b.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.6)
			elif not slab:
				(b.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.pavement)
		var way := Vector2.RIGHT.rotated(TAU * i / count + RaidBoardEffects.luck(i))
		if along != Vector3.ZERO:  # ahead of what struck, fanned to both sides
			var turn := (float(i) / maxf(1.0, HALVES - 1.0) - 0.5) * 2.0 if half else (RaidBoardEffects.luck(i + 70) - 0.5) * 2.4
			way = Vector2(along.x, along.z).rotated(turn * 1.15)
		b.position = at + Vector3(way.x, 0.6, way.y) * (2.0 if not kind in ["FOAM", "EMBERS"] else lerpf(1.4, 2.2, RaidBoardEffects.luck(i + 11)))
		b.rotation = Vector3(i * 1.7, i * 2.3, i * 0.9) if not half else Vector3(0.3 * (i % 3), i * 2.3, 0.25 * (i % 2))
		b.scale = Vector3.ONE * size
		add_child(b)
		var far := lerpf(12.0, 34.0, RaidBoardEffects.luck(i + 60)) * (0.6 if slab else 1.0) * lerpf(1.0, bulk * bulk, 0.9) * (0.5 if kind == "RAM" else FOAM_FAR if kind == "FOAM" else EMBERS_FAR if kind == "EMBERS" else 1.0) * (0.75 if along != Vector3.ZERO else 1.0)  # it stays round the place it came from
		if half:  # heavy: a short hop and a slide
			far = HALF_FAR * (1.0 + 0.35 * (i % 2)) * bulk
		_stones.append({"node": b, "v": Vector3(way.x * far, lerpf(26.0, 74.0, RaidBoardEffects.luck(i + 20)) * (0.45 if half else 0.6 if slab else 1.0) * lerpf(1.0, bulk, 0.6), way.y * far), "spin": Vector3(way.y, way.x, 1.0) * lerpf(4.0, 14.0, RaidBoardEffects.luck(i + 5)) * (0.4 if half else 1.0), "t": -STAY if kind == "WALL" else LIE - FLUNG if kind == "FOAM" else LIE - FLUNG * 0.5 if kind == "EMBERS" else 0.0, "size": size, "rest": 0.24 if half else 0.5, "floor": at.y})


## Paint for a piece `size` big: the smaller it is, the thinner its lines.
func _thin(mat: ShaderMaterial, size: float) -> ShaderMaterial:
	var share := clampf(size / (look.wall_high * bulk * look.metre), 0.3, 1.0) * LINE_SHARE
	for m: ShaderMaterial in [mat, mat.next_pass]:
		var key := &"line" if m == mat else &"width"
		m.set_shader_parameter(key, float(m.get_shader_parameter(key)) * share)
	return mat


## A plate of a machine's armour is torn off at world point `at` and flies `along`, turning over: worn ivory, `big` world units; `up`: so many times as high as one that bursts off by itself.
func plate(at: Vector3, along: Vector3, big: float, up: float = 1.0) -> void:
	if Settings.reduce_effects:
		return
	var b := MeshInstance3D.new()
	b.mesh = mesh_of(SLABS[0])
	b.material_override = RaidBoardParts.skin(big, ORDER, true)
	(b.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", Palette.PAPER)
	(b.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.35)
	b.position = at
	b.rotation = Vector3(0.6, 0.4, 0.2)
	b.scale = Vector3(1.0, 0.6, 1.0) * big
	add_child(b)
	_stones.append({"node": b, "v": along * PLATE_FAR * bulk + Vector3.UP * PLATE_UP * up * bulk, "spin": Vector3(5.0, 3.0, 7.0), "t": 0.0, "size": big, "rest": 0.24, "floor": 0.0})


## `count` sparks fly from world point `at`, where something was struck, most of them `along`, and light what stands round it; the less `fan` is the
## closer they fly together (less than 0: as it is usual).
func sparks(at: Vector3, count: int, along: Vector3, fan: float = -1.0) -> void:
	if Settings.reduce_effects or count <= 0:
		return
	var strip := QuadMesh.new()
	strip.size = Vector2.ONE
	strip.subdivide_width = SPARK_BENDS
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = strip
	GlLight.fill(mm, count)
	var spread := fan if fan >= 0.0 else 2.0 if along.is_zero_approx() else 0.75
	for i in count:
		var way := (along + Vector3(RaidBoardEffects.luck(i) - 0.5, 0.0, RaidBoardEffects.luck(i + 31) - 0.5) * spread).normalized()
		var v := way * lerpf(SPARK_FAR.x, SPARK_FAR.y, pow(RaidBoardEffects.luck(i + 7), 2.0)) * bulk + Vector3.UP * lerpf(SPARK_UP.x, SPARK_UP.y, RaidBoardEffects.luck(i + 13)) * bulk
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(v.x, v.y, v.z, RaidBoardEffects.luck(i + 3)))
	var mat := ShaderMaterial.new()
	mat.shader = SPARK
	mat.render_priority = DUST_ORDER + 1
	mat.set_shader_parameter(&"tone", look.lamp)
	mat.set_shader_parameter(&"ember", look.fire)
	mat.set_shader_parameter(&"life", SPARKING)
	mat.set_shader_parameter(&"fall", GRAVITY)
	mat.set_shader_parameter(&"wide", SPARK_WIDE * bulk)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.position = at
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	_showers.append({"node": node, "mat": mat, "t": 0.0})
	lit.emit(at, SPARK_LIGHT * bulk * sqrt(count), look.lamp, SPARK_FADES)


## `count` splinters of a car's windows fly from world point `at`, most of them `along`, turning as they go.
func glass(at: Vector3, count: int, along: Vector3) -> void:
	if Settings.reduce_effects:
		return
	for i in count:
		var b := MeshInstance3D.new()
		var chip := PrismMesh.new()
		chip.size = Vector3(1.2, 1.0, 0.08) * lerpf(0.4, 1.2, RaidBoardEffects.luck(i + 43))
		b.mesh = chip
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Palette.NO_TINT.lerp(look.foam_body, lerpf(0.4, 1.0, RaidBoardEffects.luck(i + 17))) * lerpf(0.35, 1.3, RaidBoardEffects.luck(i + 29))
		mat.render_priority = DUST_ORDER + 1
		b.material_override = mat
		var way := (along + Vector3(RaidBoardEffects.luck(i + 2) - 0.5, 0.0, RaidBoardEffects.luck(i + 37) - 0.5) * 2.6).normalized()
		b.position = at
		add_child(b)
		_stones.append({"node": b, "v": (way * lerpf(20.0, 62.0, RaidBoardEffects.luck(i + 5)) + Vector3.UP * lerpf(26.0, 72.0, RaidBoardEffects.luck(i + 19))) * bulk, "spin": Vector3(way.z, 1.0, way.x) * lerpf(6.0, 16.0, RaidBoardEffects.luck(i + 23)), "t": LIE - SPLINTERING * lerpf(1.2, 2.2, RaidBoardEffects.luck(i + 3)), "size": bulk, "rest": 0.1, "floor": at.y})


## The street is broken at world point `at`, for as long as `key` is not healed; `at_once` without its cracking.
func crack(key: int, at: Vector3, at_once: bool) -> void:
	var card := PlaneMesh.new()
	card.size = Vector2.ONE * look.crack_wide * bulk * look.metre
	var node := MeshInstance3D.new()
	node.mesh = card
	node.position = at + Vector3.UP * 0.2
	node.rotation.y = key * 1.3
	var mat := ShaderMaterial.new()
	mat.shader = CRACK
	mat.render_priority = CRACK_ORDER
	mat.set_shader_parameter(&"seed", float(key % 17))
	mat.set_shader_parameter(&"grown", 1.0 if at_once else 0.0)
	node.material_override = mat
	add_child(node)
	for i in look.plates:  # plates of the street stand up round it
		var b := MeshInstance3D.new()
		b.mesh = mesh_of(SLABS[i % 3])
		var turn := TAU * i / look.plates + RaidBoardEffects.luck(i + key) * 0.4
		var way := Vector2(cos(turn), sin(turn) * 0.75) * look.box_size.x * lerpf(0.52, 0.66, RaidBoardEffects.luck(i + 9)) * bulk * look.metre
		var size := look.box_size.y * bulk * look.metre * lerpf(0.16, 0.72, pow(RaidBoardEffects.luck(i + key + 3), 1.6))
		b.material_override = _thin(RaidBoardParts.skin(size, CRACK_ORDER + 1, true), size)
		b.position = Vector3(way.x, size * 0.12, way.y)
		b.basis = (Basis(Vector3.UP, -turn) * Basis(Vector3.BACK, lerpf(0.25, 0.6, RaidBoardEffects.luck(i + 40))) * Basis(Vector3.RIGHT, PI * 0.5)).scaled(Vector3.ONE * size)
		node.add_child(b)
	_cracks[key] = {"node": node, "mat": mat, "t": CRACKING if at_once else CRACKING * 0.4}


func heal(key: int) -> void:
	if _cracks.has(key):
		(_cracks[key]["node"] as Node).queue_free()
		_cracks.erase(key)


## How fast `q`, which is `age` old (share of its life), goes on: all but still while a name stands on it, unless it was past its height before.
func pace(q: Dictionary, age: float) -> float:
	if not still:
		q.erase("held")
		return 1.0
	if age < look.peak_age:
		q["held"] = true
		return 1.0
	return look.peak_pace if q.has("held") else 1.0


func advance(delta: float) -> void:
	for crown in _splashes.duplicate():
		if not crown.advance(delta, still):
			_splashes.erase(crown)
			crown.queue_free()
	for q in _flashes:
		q["t"] += delta * pace(q, float(q["t"]) / FLASHING)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"age", float(q["t"]) / FLASHING)
		if float(q["t"]) >= FLASHING:
			(q["node"] as Node).queue_free()
	_flashes = _flashes.filter(func(q: Dictionary) -> bool: return float(q["t"]) < FLASHING)
	for q in _showers:
		q["t"] += delta * pace(q, float(q["t"]) / SPARKING)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"age", q["t"])
		if float(q["t"]) >= SPARKING:
			(q["node"] as Node).queue_free()
	_showers = _showers.filter(func(q: Dictionary) -> bool: return float(q["t"]) < SPARKING)
	for q in _clouds:
		q["t"] += delta
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"age", float(q["t"]) / look.dust_seconds)
		if float(q["t"]) >= look.dust_seconds:
			(q["node"] as Node).queue_free()
	_clouds = _clouds.filter(func(q: Dictionary) -> bool: return float(q["t"]) < look.dust_seconds)
	for q: Dictionary in _cracks.values():
		if float(q["t"]) < CRACKING:
			q["t"] += delta
			(q["mat"] as ShaderMaterial).set_shader_parameter(&"grown", clampf(float(q["t"]) / CRACKING, 0.0, 1.0))
	for q in _stones:
		var step := delta
		if q.has("born"):
			step *= pace(q, (float(q["t"]) - float(q["born"])) / (LIE - float(q["born"])))
		q["t"] += step
		var b: Node3D = q["node"]
		var low: float = float(q["size"]) * float(q["rest"]) + float(q["floor"])
		if (q["v"] as Vector3) != Vector3.ZERO:
			q["v"] += Vector3.DOWN * GRAVITY * step
			b.position += q["v"] * step
			b.rotation += q["spin"] * step
			if b.position.y < low and q["v"].y < 0.0:
				b.position.y = low
				q["v"] = Vector3.ZERO if absf(q["v"].y) < 24.0 else Vector3(q["v"].x * 0.5, -q["v"].y * BOUNCE, q["v"].z * 0.5)
				q["spin"] *= 0.4
		b.scale = Vector3.ONE * float(q["size"]) * clampf(1.0 - (float(q["t"]) - LIE) / GO, 0.01, 1.0)
		if float(q["t"]) >= LIE + GO:
			b.queue_free()
	_stones = _stones.filter(func(q: Dictionary) -> bool: return float(q["t"]) < LIE + GO)
