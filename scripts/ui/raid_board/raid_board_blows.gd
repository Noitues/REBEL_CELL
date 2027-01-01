class_name RaidBoardBlows
extends RefCounted
## What a blow does to the machine it hits: the struck place is pushed in and stays so, plates of its armour tear off there and fly on the way of the
## blow, bits of what struck it go the same way, and the body gives way and leans. It lives on by the rules: nothing it needs comes off. Everything
## goes when the camera leaves. Numbers: BLOW_* (content/config/raid_shots/blast.tres). View only.

## As many dents as the shader knows (raid_dent.gdshaderinc).
const DENTS := 3
## Sides of a hull that come so close to a hole (own heights) say which way it opens.
const ROUND_IT := 0.1
## Sparks from the cables of a hole, and how long (seconds) after the shot.
const SPITS := 8
const SPITS_AT := 0.6

var look: RaidBoardLookData
var debris: RaidBoardDebris
var _dents: Dictionary = {}  # unit id -> [{part: of its model, at, way: in that part's space, t, force, burns, out: of its hull there, torn: what hangs out of it or null, spat: its sparks have flown}], the last DENTS
var _gives: Dictionary = {}  # unit id -> {way: city, t, force}


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look


func clear() -> void:
	for all: Array in _dents.values():
		for q: Dictionary in all:
			_drop(q)
	_dents.clear()
	_gives.clear()


## Unit `id`, whose model is `model`, is hit at world point `at` on the way `way` (world), `force` 0 to 1. `gives`: its body goes that way too.
## `flies`: the way what comes off it goes, when that is another: who runs into something loses its plates forward. `burns`: a shot did it, it tears a plate open. `sparks`: not when what it ran into is soft.
func strike(id: int, model: Node3D, at: Vector3, way: Vector3, force: float, gives: bool = true, flies: Vector3 = Vector3.ZERO, burns: bool = false, sparks: bool = true) -> void:
	if Settings.reduce_effects or way.length() < 0.001:
		return
	var along := way.normalized()
	var own := model.global_transform.affine_inverse()
	if not _dents.has(id):
		_dents[id] = []
	var had: Array = _dents[id]
	var hull := _on_hull(model, own * at)
	var part: Node3D = hull["part"]
	had.append({"part": part, "at": hull["at"], "way": (part.global_transform.basis.inverse() * along).normalized(), "t": 0.0 if sparks else look.number(&"BLOW_GLOWS"), "force": force, "burns": burns, "out": hull["out"], "torn": null, "spat": false})
	if burns and debris != null:
		had[-1]["torn"] = RaidBoardTorn.new(look)
		debris.add_child(had[-1]["torn"])
	if had.size() > DENTS:
		_drop(had.pop_front())
	if gives:
		_gives[id] = {"way": Vector2(along.x, along.z).normalized(), "t": 0.0, "force": force}
	if debris == null:
		return
	var off := flies.normalized() if flies != Vector3.ZERO else along
	var high := _high()
	var plates := roundi(look.number(&"BLOW_PLATES") * force)
	for i in plates:
		var turn := (i - (plates - 1) * 0.5) * look.number(&"BLOW_FAN")
		debris.plate(at - along * high * 0.06, off.rotated(Vector3.UP, turn) * look.number(&"BLOW_PLATE_FAR") * lerpf(1.0, 0.7, RaidBoardEffects.luck(id + i)), high * look.number(&"BLOW_PLATE") * lerpf(1.0, 0.65, i / maxf(1.0, plates)), look.number(&"BLOW_PLATE_UP"))
	if sparks:
		debris.sparks(at, int(look.number(&"BLOW_SPARKS") * force), off, look.number(&"BLOW_FAN"))


func _drop(q: Dictionary) -> void:
	if q["torn"] != null:
		(q["torn"] as Node).queue_free()


## Where (world) the last shot went into unit `id`; Vector3.INF when none did.
func hole(id: int) -> Vector3:
	for q: Dictionary in _dents.get(id, []):
		if q["burns"] and is_instance_valid(q["part"]):
			return (q["part"] as Node3D).global_transform * (q["at"] as Vector3)
	return Vector3.INF


## The point of its hull nearest to `p` (in the space of `model`), as {part, at, out: the way out of the hull there, in the space of that part, so that it goes with it as the machine bends}:
## a blow never lands beside it, nor on a leg or a wheel.
static func _on_hull(model: Node3D, p: Vector3) -> Dictionary:
	var best := {"part": model, "at": p, "out": Vector3.BACK}
	var least := INF
	for part in model.get_children():
		if not part is MeshInstance3D or part.name == &"aerial" or RaidBoardRig.NOT_ON_BODY.any(func(n: String) -> bool: return String(part.name).begins_with(n)):
			continue
		for v in (part as MeshInstance3D).mesh.get_faces():
			var far := ((part as MeshInstance3D).transform * v).distance_squared_to(p)
			if far < least:
				least = far
				best = {"part": part, "at": v, "out": Vector3.BACK}
	if best["part"] is MeshInstance3D:  # the sides of it that meet there
		var mesh := (best["part"] as MeshInstance3D).mesh
		var faces := mesh.get_faces()
		var middle := mesh.get_aabb().get_center()
		var out := Vector3.ZERO
		for i in range(0, faces.size(), 3):
			if minf(faces[i].distance_to(best["at"]), minf(faces[i + 1].distance_to(best["at"]), faces[i + 2].distance_to(best["at"]))) < ROUND_IT:
				var n := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i])
				out += n * signf(n.dot((best["at"] as Vector3) - middle))
		if out.length() > 0.0:
			best["out"] = out.normalized()
	return best


## Whether unit `id` shows a dent.
func struck(id: int) -> bool:
	return _dents.has(id)


func advance(delta: float) -> void:
	for all: Array in _dents.values():
		for q: Dictionary in all:
			q["t"] += delta
	for q: Dictionary in _gives.values():
		q["t"] += delta


## How far (city metres) unit `id` has given way.
func given(id: int) -> Vector2:
	if not _gives.has(id):
		return Vector2.ZERO
	var q: Dictionary = _gives[id]
	return q["way"] * look.number(&"BLOW_BACK") * look.body_high * look.low_bulk * float(q["force"]) * _comes(q["t"])


## How it leans on its feet, away from the blow: far at first, then less.
func leans(id: int) -> Basis:
	if not _gives.has(id):
		return Basis.IDENTITY
	var q: Dictionary = _gives[id]
	var way: Vector2 = q["way"]
	var share := _comes(q["t"]) * lerpf(1.0, look.number(&"BLOW_STAYS"), smoothstep(1.0, 3.0, float(q["t"]) / look.number(&"BLOW_TAKES")))
	return Basis(Vector3(way.y, 0.0, -way.x), look.number(&"BLOW_LEAN") * float(q["force"]) * share)


func _comes(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t / look.number(&"BLOW_TAKES"), 0.0, 1.0), 3.0)


## Tells the paint `mat` of unit `id` and its ink where its dents are now, its model standing as `model` does.
func paint(id: int, model: Node3D, mat: ShaderMaterial) -> void:
	if not _dents.has(id) and not mat.has_meta(&"dents"):
		return
	var at := PackedVector4Array()
	var ways := PackedVector4Array()
	for q: Dictionary in _dents.get(id, []):
		var stands := (q["part"] as Node3D).global_transform if is_instance_valid(q["part"]) else model.global_transform
		var p := stands * (q["at"] as Vector3)
		var way := (stands.basis * (q["way"] as Vector3)).normalized() * _high() * look.number(&"BLOW_DEEP") * float(q["force"])
		if q["torn"] != null:
			if not q["spat"] and float(q["t"]) > SPITS_AT:  # the cut cables spit, once
				q["spat"] = true
				debris.sparks(p, SPITS, (stands.basis * (q["out"] as Vector3)).normalized(), look.number(&"BLOW_FAN"))
			(q["torn"] as RaidBoardTorn).sit(p, (stands.basis * (q["out"] as Vector3)).normalized(), _high())
		at.append(Vector4(p.x, p.y, p.z, _high() * look.number(&"BLOW_DENT") * lerpf(0.7, 1.0, q["force"])))
		ways.append(Vector4(way.x, way.y, way.z, 1.0 - smoothstep(0.0, look.number(&"BLOW_GLOWS"), q["t"]) + (2.0 if q["burns"] else 0.0)))
	at.resize(DENTS)
	ways.resize(DENTS)
	for m: ShaderMaterial in [mat, mat.next_pass]:
		m.set_shader_parameter(&"dents", at)
		m.set_shader_parameter(&"dent_ways", ways)
		m.set_shader_parameter(&"burn_wide", look.number(&"BURN_WIDE"))
	if _dents.has(id):
		mat.set_meta(&"dents", true)
	else:
		mat.remove_meta(&"dents")


## A machine's height down in the street (world units).
func _high() -> float:
	return look.body_high * look.low_bulk * look.metre
