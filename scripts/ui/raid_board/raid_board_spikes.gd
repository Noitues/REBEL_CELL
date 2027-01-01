class_name RaidBoardSpikes
extends RefCounted
## ROAD SPIKES: a strip of steel teeth that snaps open across the street under whoever stands there. On the map the teeth stand out to both sides of
## the symbol; down in the street it is a strip of its own, from kerb to kerb.

const ORDER := 4
## Teeth beside a symbol: how many on each side, where they begin, how wide and high one is (radii), how far down their foot is.
const TEETH := 3
const FROM := 1.1
const TOOTH := Vector2(0.42, 0.95)
const FOOT := 0.85
## So much lighter than the steel of a gate: they are small.
const LIT := 0.45
## The strip on the road: its teeth, how high they are and how deep the strip is (shares of the road's half).
const ROW := 9
const HIGH := 0.34
const DEEP := 0.22

var _look: RaidBoardLookData
var _strips: Dictionary = {}  # corner -> Node3D
var _mesh: Mesh


func _init(p_look: RaidBoardLookData) -> void:
	_look = p_look


## The teeth at symbol `at` (px, `r` its radius), `open` (0 to 1) of them out; `white`: they have just snapped.
static func teeth(ci: CanvasItem, at: Vector2, r: float, open: float, white: bool, steel: Color, k: float) -> void:
	var foot := at.y + r * FOOT
	for side: float in [-1.0, 1.0]:
		var a := at.x + side * r * (FROM - 0.35)
		var b := at.x + side * r * (FROM + TOOTH.x * TEETH * open)
		ci.draw_line(Vector2(a, foot), Vector2(b, foot), Palette.VINYL_EXTRUDE, 5.0 * k)
		for i in TEETH:
			var x := at.x + side * r * (FROM + TOOTH.x * (i + 0.5) * open)
			var tip := Vector2(x + side * r * 0.12, foot - r * TOOTH.y * open)
			var ring := PackedVector2Array([Vector2(x - r * TOOTH.x * 0.5, foot), tip, Vector2(x + r * TOOTH.x * 0.5, foot)])
			if open > 0.05:
				RaidBoardGlyphs.outline(ci, ring, Palette.VINYL_EXTRUDE, 2.5 * k)
				ci.draw_colored_polygon(ring, Palette.STICKER_DIE_CUT if white else steel.lightened(LIT))


## The strips lie at `places` (corner -> {at: city point, way: how the street runs there}) under `root`; `open` corner -> 0 to 1.
func lay(root: Node3D, props: RaidBoardProps, places: Dictionary, open: Dictionary) -> void:
	for n: int in _strips.keys():
		if not places.has(n):
			(_strips[n] as Node).queue_free()
			_strips.erase(n)
	for n: int in places:
		if not _strips.has(n):
			var node := MeshInstance3D.new()
			node.name = "Spikes%d" % n
			var half := _look.road_half * _look.metre
			if _mesh == null:
				_mesh = _strip(half)
			node.mesh = _mesh
			node.material_override = RaidBoardParts.skin(half, ORDER)
			(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.6)
			root.add_child(node)
			_strips[n] = node
		var strip: Node3D = _strips[n]
		var way: Vector2 = places[n]["way"]
		var along := Vector3(way.x, 0, way.y)
		strip.basis = Basis(along.cross(Vector3.UP), Vector3.UP, -along).scaled_local(Vector3(1.0, maxf(0.02, float(open.get(n, 1.0))), 1.0))
		strip.position = props.world(places[n]["at"])


func clear() -> void:
	for n: Node in _strips.values():
		n.queue_free()
	_strips.clear()


## How many lie there.
func lying() -> int:
	return _strips.size()


func _strip(half: float) -> Mesh:
	var parts := RaidBoardParts.new(half)
	parts.box(Vector3(0, 0.03, 0), Vector3(2.0, 0.06, DEEP), _look.steel.darkened(0.45))
	var wide := 2.0 / ROW
	for i in ROW:
		var x := -1.0 + wide * (i + 0.5)
		parts.plate(PackedVector2Array([Vector2(-wide * 0.36, 0.0), Vector2(wide * 0.36, 0.0), Vector2(wide * 0.08, HIGH)]), DEEP * 0.4, Transform3D(Basis.IDENTITY, Vector3(x, 0.06, 0)), _look.steel)
	return parts.commit()
