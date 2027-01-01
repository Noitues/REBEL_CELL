class_name RaidBoardBridge
extends RaidBoardPart
## The bridges of the raid's streets: raised while they walk, the road stands up in two halves with its lamps on, and lies down again two steps
## later. Their marks on the map are here too. Times are in content/config/raid_shots/walls.tres.

const ORDER := 3
## Half of the road that stands up: how long, how wide, how thick (metres on the map), how far it tips (degrees).
const HALF := Vector3(34.0, 3.4, 40.0)
const TIP := 62.0
const LAMP := 2.6
const GAP := 1.5
const DUST := 0.15
const DROPS := 6
## A bridge's glyph (px at 1080p), its beads and how far under it they are.
const GLYPH := 11.0
const BEAD := 5.0
const BEADS_AT := 26.0

var _now: Dictionary = {}
var _spans: Dictionary = {}  # street -> {root, halves: hinges, lamps, up: 0 to 1, from, want, t}
var _concrete: ShaderMaterial
var _light: StandardMaterial3D


func opening(_model: RaidBoardModel) -> void:
	_now = {}
	for q: Dictionary in _spans.values():
		(q["root"] as Node).queue_free()
	_spans.clear()


func takes(what: StringName) -> bool:
	return what == BRIDGES


func shows(_before: Dictionary, now: Dictionary, jump: bool) -> void:
	_now = now
	var still := jump or Settings.reduce_motion
	for f: Dictionary in view.model.data["features"]:
		var e := int(f["street"])
		if f["type"] != "BRIDGE":
			continue
		var want := 1.0 if left(e) > 0 else 0.0
		if want == 0.0 and not _spans.has(e):
			continue
		if not _spans.has(e):
			_build(e)
		var q: Dictionary = _spans[e]
		if want != q["want"]:
			q["want"] = want
			q["from"] = q["up"]
			q["t"] = 0.0
			if want == 1.0 and not still:
				var at := view.stage.props.at_street(e)
				view.stage.props.debris.dust(at, DUST)
				view.stage.props.debris.throw(at, DROPS, "RAM")
		if still:
			q["up"] = want
			q["from"] = want
	_put()


## The steps street `e` is still shut (0: it is not).
func left(e: int) -> int:
	for q: Array in _now.get("closed_streets", []):
		if int(q[0]) == e:
			return int(q[1])
	return 0


func finishes() -> void:
	for q: Dictionary in _spans.values():
		q["up"] = q["want"]
	_put()


func advance(delta: float) -> void:
	if _spans.is_empty():
		return
	for q: Dictionary in _spans.values():
		if q["up"] == q["want"]:
			continue
		q["t"] = float(q["t"]) + delta
		var share := clampf(float(q["t"]) / view.look.number(&"BRIDGE_UP" if q["want"] == 1.0 else &"BRIDGE_DOWN"), 0.0, 1.0)
		q["up"] = lerpf(q["from"], q["want"], 1.0 - pow(1.0 - share, 2.0) if q["want"] == 1.0 else share * share)
	_put()


func _build(e: int) -> void:
	var props := view.stage.props
	var root := Node3D.new()
	root.name = "Bridge%d" % e
	view.stage.works.add_child(root)
	if _light == null:
		_light = StandardMaterial3D.new()
		_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_light.albedo_color = view.look.lamp * 1.6
		_light.render_priority = ORDER + 2
	var metre := view.look.metre
	var halves: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		root.add_child(hinge)
		var parts := RaidBoardParts.new(HALF.x * metre)
		var size := HALF / HALF.x
		parts.box(Vector3(-side * size.x * 0.5, size.y * 0.5, 0), size, view.look.asphalt.lightened(0.18))
		for rim: float in [-1.0, 1.0]:  # its kerbs
			parts.box(Vector3(-side * size.x * 0.5, size.y * 1.1, rim * size.z * 0.46), Vector3(size.x, size.y * 0.7, size.z * 0.08), view.look.stone)
		for i in 3:  # the line along its middle
			parts.box(Vector3(-side * size.x * (0.2 + 0.3 * i), size.y * 1.04, 0), Vector3(size.x * 0.16, size.y * 0.1, size.z * 0.05), view.look.border)
		var node := MeshInstance3D.new()
		node.mesh = parts.commit()
		node.material_override = RaidBoardParts.skin(HALF.x * metre, ORDER)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.7)
		hinge.add_child(node)
		for rim: float in [-1.0, 1.0]:
			var lamp := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radial_segments = 6
			ball.rings = 3
			ball.radius = LAMP * metre
			ball.height = ball.radius * 2.0
			lamp.mesh = ball
			lamp.material_override = _light
			lamp.position = Vector3(-side, size.y * 1.6, rim * size.z * 0.44) * HALF.x * metre
			hinge.add_child(lamp)
		halves.append(hinge)
	var d := view.model.middle(e)[1]
	root.basis = Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(d.x, 0, d.y).cross(Vector3.UP))
	root.position = props.world(view.model.middle(e)[0])
	_spans[e] = {"root": root, "halves": halves, "up": 0.0, "from": 0.0, "want": 0.0, "t": 0.0}


func _put() -> void:
	for q: Dictionary in _spans.values():
		var root: Node3D = q["root"]
		root.visible = float(q["up"]) > 0.001
		var share := view.stage.works.bulk
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var hinge: Node3D = q["halves"][i]
			hinge.scale = Vector3.ONE * share
			hinge.position.x = side * (HALF.x + GAP) * view.look.metre * share
			hinge.rotation.z = -side * deg_to_rad(TIP) * float(q["up"])


## Their glyphs on the map: one that is up has peeled off and counts its steps, one that has been up is crossed out.
func beats(layer: StringName) -> int:  # one that would catch somebody
	return RaidBoardLayer.BEATS if layer == &"pieces" and (_now.get("reaches", []) as Array).any(func(q: Dictionary) -> bool: return q.has("feature")) else RaidBoardLayer.SETTLES


func draws(layer: StringName, on: Control) -> void:
	if layer != &"pieces" or _now.is_empty() or view.stage.near() >= 0.5:
		return
	var k := view.marks.k()
	var features: Array = view.model.data["features"]
	for i in features.size():
		if features[i]["type"] != "BRIDGE":
			continue
		var e := int(features[i]["street"])
		if (_now["containers"] as Array).has(float(e)):
			continue
		var at := view.marks.feature_at(i)
		var up: float = _spans[e]["up"] if _spans.has(e) else 0.0
		var live := (_now["reaches"] as Array).any(func(q: Dictionary) -> bool: return int(q.get("feature", -1)) == i)
		var crowded := up <= 0.0 and view.marks._crowded(at)
		if up < 1.0 and (live or not crowded):
			if live:
				view.marks._armed(at, 14.0 * k)
			var peel := Vector2(0.3, -1.0) * 30.0 * k * up
			on.draw_set_transform(at + peel, up * 0.9, Vector2(1.0, 1.0 - up))
			RaidBoardGlyphs.feature(on, "BRIDGE", Vector2.ZERO, GLYPH * k, view.look.plan_line, up <= 0.0 and (_now["used"] as Array).has(float(i)) or crowded)
			on.draw_set_transform(Vector2.ZERO)
		if up > 0.0:
			var way := (view.stage.pixel(view.model.middle(e)[0] + view.model.middle(e)[1] * 10.0) - at).normalized()
			RaidBoardWallMarks.bridge(on, at, way, view.look.barrier_px * k, up, view.look.stone, view.look.border, view.look.lamp, k)
			var n := left(e)
			for j in n:
				var p := at + Vector2((j - (n - 1) * 0.5) * BEAD * 2.6, BEADS_AT) * k
				on.draw_circle(p, (BEAD + 2.0) * k * up, Palette.VINYL_EXTRUDE, true, -1.0, true)
				on.draw_circle(p, BEAD * k * up, view.look.border, true, -1.0, true)
