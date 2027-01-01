class_name RaidBoardBoxes
extends Node3D
## Containers that are dropped on a street: they fall, bounce once, crack the road and stay. View only; RaidBoardProps says where a street is
## and how a thing lies across it.

const BOX := preload("res://assets/raid/props/container.glb")
const UNDER := preload("res://shaders/raid_board/raid_pool.gdshader")
## So many shadows of what still hangs over the street are there at once.
const SHADES := 2
const SPARKS_ON := 14
const HIT_DUST := 0.18  # where a truck strikes it
const SCRAPES_ON := 0.55  # the light where one comes to lie on machines
## A container's one bounce: seconds, metres.
const HOP := 0.16
const HOP_HIGH := 2.5
## Its shadow lies so far (share of its height) to the lower right once it is down, as the city's do.
const THROWN := 0.16
const LIES := 0.55
## One that bars its street reaches so far past both kerbs (share of half the street), and lies nearly square to it.
const PAST_KERB := 1.12
const BAR_ASKEW := 0.07
## It is turned so far (radians) by the truck that drives into it, and its side is pushed in so deep and so wide (own heights) at this height.
const SHOVED := 0.1
const BULGE := Vector3(0.23, 0.46, 0.36)
## The marks it leaves on the road as it is pushed: how long, how wide (own heights), how dark.
const SCRAPE := Vector2(0.55, 0.05)
const SCRAPES: Array[float] = [-0.6, 0.05, 0.55]
const SCRAPE_DARK := 0.62
## Its roof, that lies to us, is crumpled at its edge over them so deep and so wide (own heights), at these places along it (shares of its length).
const DENTED := Vector2(0.2, 0.26)
const DENTS: Array[float] = [-0.34, 0.14]
## One that comes down on machines strikes them with its low end first and hangs there on them: so high is its middle (own heights), so far it is rolled
## and pitched (radians). Between these seconds after the blow it falls over them, and lies so.
const CAUGHT := Vector3(1.04, -0.56, 0.2)
const LIES_ON := Vector3(0.62, -0.3, 0.3)
## It slides so far on to the big one as it falls (own heights).
const SLIDES_ON := 0.3
const FALLS_OVER := Vector2(0.44, 0.56)
const OVER_DUST := 0.85

## Where what still falls throws its shadow (as `drop_box` and `drop_way` of raid_board.gdshaderinc).
signal drops(boxes: PackedVector4Array, ways: PackedVector4Array)

var look: RaidBoardLookData
## Street -> {node, hook: what it hangs on before it is let go, t: seconds until it is down, less than 0 when it is, shade, bars: it lies across, wreck: of the truck under it}.
var down: Dictionary = {}
var _props: RaidBoardProps
var _model: RaidBoardModel
var _shaded := false
## Seconds from when one is sent for until it is down, the last of them with its shadow opening before it is seen; how much dust it makes (1: as up close).
var takes := 0.0
var _opens := 0.0
var _hangs := 0.0  # on its hook over them, before it falls
var _puff := 1.0
## Whether the containers are looked at from close by: on the map a sign lies in their place (RaidBoardSites).
var seen := true


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	_props = p_props
	name = "Boxes"
	at_leisure()


## The next ones come down as the camera sees them from close by.
func at_leisure() -> void:
	takes = look.drop_seconds
	_opens = look.number(&"DROP_SHADE")
	_hangs = look.number(&"DROP_HANGS")
	_puff = 1.0


## The next ones come down on the map: in `seconds`, the shadow opening for `opens` of them, with `puff` of the dust.
func on_the_map(seconds: float, opens: float, puff: float) -> void:
	takes = seconds
	_opens = opens
	_hangs = 0.0
	_puff = puff


func open(p_model: RaidBoardModel) -> void:
	_model = p_model
	for c in get_children():
		c.queue_free()
	down.clear()


## The containers of frame `f` that are not in the street yet come down, one after another: the first is the one that was dropped.
func show_frame(f: Dictionary, jump: bool) -> void:
	var late := 0
	var there := {}
	for q: float in f["containers"]:
		var e := int(q)
		there[e] = true
		if down.has(e):
			continue
		down[e] = {"spot": RaidBoardDrops.spot(_model, e, look.number(&"DROP_IN")), "node": _container(e), "bars": RaidBoardDrops.bars(_model, e), "way": RaidBoardDrops.way(_model, e, look.number(&"DROP_IN")), "t": 0.0 if jump else takes + look.drop_next * late}
		late += 1
		down[e]["hook"] = RaidBoardHook.new(look)
		add_child(down[e]["hook"])
		if down[e]["bars"]:
			down[e]["wreck"] = RaidBoardWreck.new(look)
			add_child(down[e]["wreck"])
		if jump:
			down[e]["t"] = -RaidBoardWreck.CRASHES - 1.0
			_props.debris.crack(e, _props.world(spot(e)), true)
		_fall(e, 0.0)
	for e: int in down.keys():
		if not there.has(e):
			(down[e]["node"] as Node).queue_free()
			(down[e]["hook"] as Node).queue_free()
			if down[e].has("wreck"):
				(down[e]["wreck"] as Node).queue_free()
			_lift_shade(down[e])
			if down[e].has("scrapes"):
				(down[e]["scrapes"] as Node).queue_free()
			_props.debris.heal(e)
			down.erase(e)
	_shades()


## Where container `e` lies (city metres).
func spot(e: int) -> Vector2:
	return down[e]["spot"]


## City points along the containers that are down or about to touch the road: what lies there makes room.
func ground() -> Array:
	var out: Array = []
	for e: int in down:
		if float(down[e]["t"]) > look.number(&"DROP_PRESSES"):
			continue
		var way := _box_way(e).x
		for i: float in [-0.4, 0.0, 0.4]:
			out.append(spot(e) + Vector2(way.x, way.z) * look.box_size.x * _longer(down[e]) * _props.bulk * i)
		if down[e]["bars"]:  # and the truck in it, from its nose to its tail
			for i: float in [0.35, -0.45]:
				out.append(truck_at(e) + (down[e]["way"] as Vector2) * look.body_high * _props.bulk * i)
	return out


## How container `e` lies: its length to the right in the picture, up, and out to the camera, `eye` the way that looks (world).
func lie(e: int, eye: Vector3) -> Basis:
	var along := _box_way(e).x
	along = Vector3(along.x, 0.0, along.z).normalized()
	var out := along.cross(Vector3.UP)
	if out.dot(eye) > 0.0:
		along = -along
		out = -out
	return Basis(along, Vector3.UP, out)


## Container `e` comes down on machines that stay in sight, `lies` as `lie` says.
func comes_on(e: int, lies: Basis) -> void:
	if down.has(e):
		down[e]["on"] = lies


## Both ends of the container of street `e` (city metres).
func ends(e: int) -> PackedVector2Array:
	var way := _box_way(e).x
	var half := Vector2(way.x, way.z).normalized() * look.box_size.x * _longer(down[e]) * _props.bulk * 0.5
	return PackedVector2Array([spot(e) - half, spot(e) + half])


## Where the truck stands whose back it comes down on (city metres).
func truck_at(e: int) -> Vector2:
	return spot(e) - (down[e]["way"] as Vector2) * RaidBoardWreck.BEHIND * look.body_high * look.low_bulk


## So many times its own length is container `q`: one that bars its street goes from kerb to kerb.
func _longer(q: Dictionary) -> float:
	return maxf(1.0, look.road_half * 2.0 * PAST_KERB / (look.box_size.x * _props.bulk)) if q["bars"] else 1.0


## The same in the world.
func at(e: int) -> Vector3:
	return _props.world(spot(e)) + _props.ahead()


## How high (metres) a container is `t` seconds before it is down: it comes in from above, hangs over them on its hook, and is let go.
func _height(t: float) -> float:
	var falls := look.number(&"DROP_FALLS")
	var over := look.number(&"DROP_OVER")
	if t <= falls:
		var gone := 1.0 - clampf(t / falls, 0.0, 1.0)
		return over * (1.0 - gone * gone)
	return over + (look.drop_high - over) * pow(clampf((t - falls - _hangs) / look.number(&"DROP_COMES"), 0.0, 1.0), 2.0)


## Container `e` comes. First its shadow is there, and grows; it comes through the top of the picture, hangs, falls, bounces once and throws up stones.
func _fall(e: int, delta: float) -> void:
	var q: Dictionary = down[e]
	var was: float = q["t"]
	q["t"] = was - delta
	var t: float = q["t"]
	var up := clampf(t / look.number(&"DROP_FALLS"), 0.0, 1.0)
	var node: Node3D = q["node"]
	var hop := clampf(-t / HOP, 0.0, 1.0)
	node.visible = seen and t < look.number(&"DROP_FALLS") + _hangs + look.number(&"DROP_COMES")
	var tilt := Basis(Vector3(1.0, 0.0, 0.5).normalized(), look.box_tilt * (hop if up <= 0.0 else -0.6 * (1.0 - up)))
	var lies := _box_way(e)
	var shoved := Vector3.ZERO
	if q["bars"]:
		var late := maxf(0.0, -t)
		tilt = Basis.IDENTITY
		hop = 0.0
		var wreck: RaidBoardWreck = q["wreck"]
		wreck.stand(_props.world(truck_at(e)) + _props.ahead(), q["way"], _props.bulk, up <= 0.0)
		wreck.rams(late)
		wreck.dying(0.0 if late < RaidBoardWreck.CRASHES else INF)  # it is dead at the blow
		if _props.low > 0.5:  # on the map it lies as it was meant to
			var way: Vector2 = q["way"]
			var far := RaidBoardWreck.pushes(late)
			shoved = Vector3(way.x, 0.0, way.y) * far * look.body_high * _props.bulk * look.metre
			tilt = Basis(Vector3.UP, SHOVED * far / RaidBoardWreck.pushes(INF))
			_scrape(e, q, far)
		if was > -RaidBoardWreck.RAMS and t <= -RaidBoardWreck.RAMS:
			_struck(e, q, 0.45)
		if was > -RaidBoardWreck.CRASHES and t <= -RaidBoardWreck.CRASHES:
			_struck(e, q, 1.0)
	if q.has("on") and _props.low > 0.5:
		_fall_on(e, q, t, up)
		return
	node.basis = (tilt * lies * Basis.from_scale(Vector3(_longer(q), 1.0, 1.0))).scaled(Vector3.ONE * look.box_size.y * _props.bulk * look.metre)
	node.position = at(e) + Vector3.UP * look.metre * (_height(t) + HOP_HIGH * sin(PI * hop) - look.box_size.y * _props.bulk * look.box_sunk * float(up <= 0.0)) + shoved
	_hang(q, t, up)
	_shade(e, q)
	if was > 0.0 and up <= 0.0:
		var middle := _props.world(spot(e))
		_props.debris.crack(e, middle, false)
		if q["bars"] and _props.low > 0.5:  # behind it: nothing hides who drives into it
			var past := Vector3((q["way"] as Vector2).x, 0.0, (q["way"] as Vector2).y) * _size(q).y
			_props.debris.throw(at(e) + past * 0.7, look.chunks / 2, "BOX", past.normalized())
			_props.debris.dust(at(e) + past, OVER_DUST * 0.4)
			return
		_props.debris.flash(middle, 1.0)
		_props.debris.throw(at(e), look.chunks, "BOX")
		_props.debris.dust(at(e), _puff)
		if _props.low > 0.5:
			_ring(e, q)


## The truck strikes the side of container `q` with `force`: bits burst out to both sides of its nose, and its side is pushed in.
func _struck(e: int, q: Dictionary, force: float) -> void:
	if _props.low < 0.5 or Settings.reduce_effects:
		return
	var high := look.body_high * _props.bulk * look.metre
	var way := Vector3((q["way"] as Vector2).x, 0.0, (q["way"] as Vector2).y)
	var nose := at(e) - way * _size(q).y * 0.5 + Vector3.UP * high * BULGE.z
	var aside := way.cross(Vector3.UP)
	for side: float in [-1.0, 1.0]:
		_props.debris.sparks(nose, int(SPARKS_ON * force), aside * side - way * 0.35, 0.5)
		_props.debris.throw(nose + aside * side * high * 0.3, int(look.chunks * 0.25 * force), "RAM", aside * side)
	if force >= 1.0:
		_props.debris.flash(nose, 1.2)
		_props.debris.dust(Vector3(nose.x, 0.0, nose.z), HIT_DUST)
	q["bulge"] = force


## The side of container `q` as the truck has left it, and the marks on the road where it was pushed `far` own heights.
func _scrape(e: int, q: Dictionary, far: float) -> void:
	var high := look.body_high * _props.bulk * look.metre
	var way := Vector3((q["way"] as Vector2).x, 0.0, (q["way"] as Vector2).y)
	if q.has("bulge"):
		var mat := (q["node"] as MeshInstance3D).material_override as ShaderMaterial
		var on := (q["node"] as Node3D).position - way * _size(q).y * 0.5 + Vector3.UP * high * BULGE.z
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"dents", PackedVector4Array([Vector4(on.x, on.y, on.z, BULGE.y * high), Vector4.ZERO, Vector4.ZERO]))
			var deep := way * BULGE.x * high * float(q["bulge"])
			m.set_shader_parameter(&"dent_ways", PackedVector4Array([Vector4(deep.x, deep.y, deep.z, 0.0), Vector4.ZERO, Vector4.ZERO]))
	if not q.has("scrapes"):
		q["scrapes"] = Node3D.new()
		add_child(q["scrapes"])
		for side in SCRAPES:
			var mark := MeshInstance3D.new()
			mark.mesh = PlaneMesh.new()
			(mark.mesh as PlaneMesh).size = Vector2.ONE
			var dark := StandardMaterial3D.new()
			dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dark.albedo_color = Color(Palette.INK, SCRAPE_DARK)
			dark.render_priority = RaidBoardProps.ORDER - 1
			mark.material_override = dark
			(q["scrapes"] as Node3D).add_child(mark)
	var share := far / RaidBoardWreck.pushes(INF)
	for i in SCRAPES.size():
		var mark := (q["scrapes"] as Node3D).get_child(i) as MeshInstance3D
		var long := SCRAPE.x * share * lerpf(0.7, 1.1, RaidBoardEffects.luck(i + e))
		mark.visible = long > 0.01
		mark.basis = Basis(way.cross(Vector3.UP) * SCRAPE.y * high, Vector3.UP, way * maxf(long, 0.01) * high)
		mark.position = at(e) - way * (_size(q).y * 0.5 + long * high * 0.5 - 0.1 * high) + way.cross(Vector3.UP) * SCRAPES[i] * high


## Container `q` comes down on machines: it strikes with one end, stands steep on them, and falls over them.
func _fall_on(e: int, q: Dictionary, t: float, up: float) -> void:
	var node: Node3D = q["node"]
	var to: Basis = q["on"]
	var high := look.body_high * _props.bulk * look.metre
	var shut := clampf((-t - FALLS_OVER.x) / (FALLS_OVER.y - FALLS_OVER.x), 0.0, 1.0)
	var pose := CAUGHT.lerp(LIES_ON, shut * shut)
	if up > 0.0:
		pose = Vector3(pose.x, pose.y * (1.0 - 0.75 * up), pose.z * (1.0 - up))
	else:
		pose.y -= 0.05 * minf(1.0, -t / FALLS_OVER.x) * (1.0 - shut)  # it gives a little, before it goes
	var big := look.box_size.y * _props.bulk * look.metre
	var own := _box_way(e)
	var turned := to * Basis(Vector3.BACK, pose.y) * Basis(Vector3.RIGHT, pose.z) * (to.inverse() * own)
	node.basis = turned.scaled(Vector3.ONE * big)
	node.position = at(e) + Vector3.UP * (pose.x * high + _height(t) * look.metre) - turned.y.normalized() * big * 0.5 - to.x * SLIDES_ON * high * shut * shut
	_hang(q, t, up)
	_shade(e, q)
	if not q.has("struck") and up <= 0.0:
		q["struck"] = true
		_props.debris.sparks(node.position + to.x * _size(q).x * 0.42, SPARKS_ON, to.z, 1.2)
	if not q.has("scraped") and shut > 0.0:  # its edge scrapes over their armour
		q["scraped"] = true
		var edge := node.position - to.x * _size(q).x * 0.4 + to.z * _size(q).y * 0.5 + Vector3.UP * high * 0.25
		_props.debris.flash(edge + _props.facing.z * high * 1.6 - _props.facing.y * high * 0.5 + to.z * high * 0.2, SCRAPES_ON, look.impact, _props.facing.z)
		_props.debris.sparks(edge, SPARKS_ON, to.z - to.x * 0.4, 0.45)  # one way, all of them
		_props.debris.sparks(edge + to.z * _size(q).y * 0.3, SPARKS_ON / 2, to.z - to.x * 0.4, 0.3)
	if not q.has("fallen") and shut >= 1.0:
		q["fallen"] = true
		var middle := _props.world(spot(e))
		_props.debris.crack(e, middle, false)
		_props.debris.throw(at(e) - to.z * _size(q).y * 0.7, look.chunks / 2, "BOX", -to.z)
		_ring(e, q)
		_dent(q, to)


## It was heavy: dust bursts out from under all its edges.
func _ring(e: int, q: Dictionary) -> void:
	var node: Node3D = q["node"]
	var lies := node.basis.orthonormalized()
	var under := Vector3(node.position.x, _props.world(spot(e)).y, node.position.z)  # where it lies now: it slides off what it hit
	var flat := func(v: Vector3) -> Vector3: return Vector3(v.x, 0.0, v.z).normalized()
	_props.debris.rim(under, flat.call(lies.x) * _size(q).x * 0.5, flat.call(lies.z) * _size(q).y * 0.5)


## Its roof is turned to us: at its near edge it is crumpled where they lie under it, `to` as `lie` says.
func _dent(q: Dictionary, to: Basis) -> void:
	var high := look.body_high * _props.bulk * look.metre
	var node: MeshInstance3D = q["node"]
	var up := node.basis.y.normalized()
	var out := to.x.cross(up).normalized()  # square to its side
	out *= signf(out.dot(to.z))
	var where := PackedVector4Array()
	var ways := PackedVector4Array()
	for share in DENTS:
		var on := node.position + to.x * _size(q).x * share + out * _size(q).y * 0.47 + up * look.box_size.y * _props.bulk * look.metre
		where.append(Vector4(on.x, on.y, on.z, DENTED.y * high))
		var deep := (-up - out * 0.3).normalized() * DENTED.x * high
		ways.append(Vector4(deep.x, deep.y, deep.z, 0.0))
	for m: ShaderMaterial in [node.material_override, (node.material_override as ShaderMaterial).next_pass]:
		m.set_shader_parameter(&"dents", where)
		m.set_shader_parameter(&"dent_ways", ways)


## What container `q` hangs on, until it is let go.
func _hang(q: Dictionary, t: float, up: float) -> void:
	var node: Node3D = q["node"]
	var lies := node.basis.orthonormalized()
	var hook: RaidBoardHook = q["hook"]
	if node.visible and _props.low > 0.5 and not Settings.reduce_motion:
		var half := Vector3(look.box_size.x * _longer(q), look.box_size.y, look.box_size.z) * 0.5 * _props.bulk * look.metre
		hook.hold(node.position + Vector3.UP * half.y * 2.0, lies.x.normalized() * half.x, lies.z.normalized() * half.z, look.number(&"DROP_FALLS") - t if up < 1.0 else -1.0)
	else:
		hook.visible = false


## The shadows of what still falls lie on the street and on all that stands in it: they open before a container is seen (rb_dropped in
## raid_board.gdshaderinc).
func _shades() -> void:
	var boxes := PackedVector4Array()
	var ways := PackedVector4Array()
	for e: int in down:
		var t: float = down[e]["t"]
		var there := 1.0 - clampf((t - look.number(&"DROP_FALLS") - _hangs) / _opens, 0.0, 1.0)
		if (t <= 0.0 and not (down[e].has("on") and not down[e].has("fallen"))) or there <= 0.0 or boxes.size() == SHADES:
			continue
		var half := _size(down[e]) * lerpf(look.number(&"DROP_SHADE_FROM"), 1.0, smoothstep(0.0, 1.0, there)) * 0.5
		var way := _box_way(e).x
		var along := Vector2(way.x, way.z).normalized()
		boxes.append(Vector4(spot(e).x * look.metre, spot(e).y * look.metre, half.x, half.y))
		ways.append(Vector4(along.x, along.y, look.number(&"DROP_DARK") * smoothstep(0.0, 0.3, there), look.number(&"DROP_SOFT") * look.metre))
	if boxes.is_empty() and not _shaded:
		return
	_shaded = not boxes.is_empty()
	while boxes.size() < SHADES:
		boxes.append(Vector4.ZERO)
		ways.append(Vector4.ZERO)
	drops.emit(boxes, ways)


## How long and wide container `q` is on the street (world units).
func _size(q: Dictionary) -> Vector2:
	return Vector2(look.box_size.x * _longer(q), look.box_size.z) * _props.bulk * look.metre


## The shadow of container `q` of street `e` where it stands.
func _shade(e: int, q: Dictionary) -> void:
	if float(q["t"]) > 0.0:
		return
	if not q.has("shade"):
		q["shade"] = _shade_of()
	var shade: MeshInstance3D = q["shade"]
	var way := _box_way(e).x
	var size := _size(q)
	shade.basis = Basis(Vector3.UP, atan2(-way.z, way.x)).scaled(Vector3(size.x, 1.0, size.y))
	shade.position = at(e) + (_props.facing.x * Vector3(1, 0, 1) + _props.facing.z * Vector3(1, 0, 1)).normalized() * look.box_size.y * _props.bulk * look.metre * THROWN


func _shade_of() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	node.mesh = flat
	var mat := ShaderMaterial.new()
	mat.shader = UNDER
	mat.render_priority = RaidBoardProps.ORDER - 1
	mat.set_shader_parameter(&"strength", 0.0)
	mat.set_shader_parameter(&"span", 0.56)
	mat.set_shader_parameter(&"shade", LIES)
	node.material_override = mat
	add_child(node)
	return node


func _lift_shade(q: Dictionary) -> void:
	if q.has("shade"):
		(q["shade"] as Node).queue_free()
		q.erase("shade")


## A steel container that has seen some use. It lies askew over street `e`.
func _container(e: int) -> MeshInstance3D:
	var node := _props.model_of(self, "Container%d" % e, "box", BOX, look.box_size.y)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.75)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.box_paint)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.rust)
	return node


## How it lies: askew, and flat on the street once the camera is down there.
func _box_way(e: int) -> Basis:
	if down.has(e) and down[e]["bars"]:
		var into: Vector2 = down[e]["way"]
		var across := Vector3(-into.y, 0.0, into.x).rotated(Vector3.UP, BAR_ASKEW)
		if across.dot(_props.facing.x) < 0.0:
			across = -across
		return Basis(across, Vector3.UP, across.cross(Vector3.UP))
	return _props.over_street(e) * Basis.from_euler(Vector3(0, look.box_askew * (1.0 if e % 2 == 0 else -1.0), 0.03))


func advance(delta: float) -> void:
	for e: int in down:
		_fall(e, delta)
		if down[e].has("scrapes"):
			(down[e]["scrapes"] as Node3D).visible = _props.low > 0.5
		RaidBoardParts.light_edge((down[e]["node"] as MeshInstance3D).material_override, look.border, _props.low, RaidBoardParts.ROUND, look.box_size.x * look.metre)
	_shades()
