class_name RaidBoardRig
extends RefCounted
## The joints of the raid's unit models: which part hangs on which, and where every part is when the body stands as an act wants it
## (RaidBoardActs) and the feet stay where they are on the street. Pure: the same state and pose give the same places. Models face +z, a
## trooper is 1 high. Parts: tools/art_pipeline/raid/build_raid_units.py. What a pose may say (all 0 when it does not):
##   hip     the body goes this way (its own right, up, ahead)       turn   and bends so (radians); a trooper from the waist up
##   away    it goes this far from where the danger comes            lean   and tips that way
##   tip     all of it with its wheels, as `lean`                    whole  the same, its own way
##   face    it turns to the danger (share)                          look   its head does; head  its head turns so by itself
##   neck    its head is stretched out so far; when it looks somewhere its body turns that way too
##   feet    drawn in under the body (share)                         loose  they are off the street and go with the body (share)
##   lead    its lead foot goes so (x: outwards)                     rear   the other one, or the one behind it across
##   fore    both its front feet go so (x: outwards)
##   others  its two other feet             slide  it is pushed so far from the danger, feet and all
##   retreat the rear foot goes so far from the danger               shield the free arm before the face (share)
##   free    the other hand lets go of the rifle (share) and goes to `hand`, a place on its trunk as it is built (x: its left)
##   gun     the arm with the rifle, or a truck's plough, turns so   whip   the aerial does
##   stands  the feet of a trooper stand where the pose says, not where its walk has them (share)
##   shake   it trembles so much (radians)                           spin   its wheels turn so fast by themselves (radians a second)

## Where the feet (or ankles) of who has legs are, in the order of its legs.
const FEET := {
	"SCOUT": [Vector3(-0.62, 0.0, 0.49), Vector3(0.62, 0.0, 0.49), Vector3(0.62, 0.0, -0.45), Vector3(-0.62, 0.0, -0.45)],
	"TROOPER": [Vector3(-0.225, 0.075, -0.08), Vector3(0.225, 0.075, 0.04)],
	"COMMANDER": [Vector3(0.456, 0.07, 0.646), Vector3(0.74, 0.07, 0.0), Vector3(0.456, 0.07, -0.646), Vector3(-0.456, 0.07, -0.646), Vector3(-0.74, 0.07, 0.0), Vector3(-0.456, 0.07, 0.646)],
}
## Which two feet of it go first; the one across from each is its rear foot.
const LEADS := {"SCOUT": [0, 1], "TROOPER": [0, 1], "COMMANDER": [5, 0]}
const REARS := {"SCOUT": [2, 3], "TROOPER": [1, 0], "COMMANDER": [2, 3]}
## The hand that lets go of the rifle, where it goes before the face, and where its elbow points.
const HAND := Vector3(0.215, 0.755, 0.405)
const GUARD := Vector3(-0.09, 1.24, 0.28)
const ELBOW_OUT := Vector3(1.0, 1.3, 0.2)
const GUARD_TURN := 0.55
const HAND_ELBOW := Vector3(1.0, -0.5, -0.4)
## How far a head turns (radians), and the tremble's beats a second.
const NECK := {"SCOUT": 0.6, "TROOPER": 1.15, "COMMANDER": 0.7}
const SHAKES := 6.5
## The body follows its head so far (share, radians at most).
const TWIST := {"SCOUT": 0.12, "COMMANDER": 0.12, "TROOPER": 0.08}
const TWIST_MOST := 2.0
## A low hull never tips further than this (radians), and always shows the camera its back, with the symbol on it, within so much of straight on.
const LEVEL := {"SCOUT": 0.42}
const SHOWS := 0.76
const NOT_ON_BODY: Array[String] = ["wheel", "leg", "shin", "root"]


## The place of every part of a model of `kind`, by name, and of the whole of it as "root". `rest` = where each part is built (name -> Vector3),
## `s` = its state (RaidBoardPoses), `pose` = what its act wants, `to` = where the danger is (radians from straight ahead), `lead` = which of its
## two front feet goes first (0 or 1), `eye` = where the camera is from it (a direction; none: it does not matter).
static func solve(kind: String, rest: Dictionary, s: Dictionary, pose: Dictionary, to: float = 0.0, lead: int = 0, eye: Vector3 = Vector3.ZERO) -> Dictionary:
	var out := {}
	var off := Vector3(-sin(to), 0.0, -cos(to))  # away from it
	var over := Vector3.UP.cross(off)  # what it tips round
	out["root"] = RaidBoardPoses.root(kind, s) * Transform3D(Basis(over, float(pose.get("tip", 0.0))) * Basis.from_euler(pose.get("whole", Vector3.ZERO)), off * float(pose.get("slide", 0.0)))
	var shift: Vector3 = (pose.get("hip", Vector3.ZERO) as Vector3) + off * float(pose.get("away", 0.0))
	var tremble := float(pose.get("shake", 0.0)) * Vector3(sin(float(s["t"]) * TAU * SHAKES), 0.0, sin(float(s["t"]) * TAU * SHAKES * 0.83 + 1.0))
	var side: float = NECK.get(kind, 0.0)
	var heeds := Basis(Vector3.UP, clampf(to, -TWIST_MOST, TWIST_MOST) * float(TWIST.get(kind, 0.0)) * maxf(0.0, float(pose.get("look", 0.0))))
	var bent := heeds * Basis(over, float(pose.get("lean", 0.0))) * Basis.from_euler((pose.get("turn", Vector3.ZERO) as Vector3) + tremble)
	var waist: Vector3 = rest.get("body", Vector3.ZERO)
	var body := Transform3D(bent, waist + shift) * RaidBoardPoses.part(kind, "body", s)
	if LEVEL.has(kind):
		body.basis = _shown(_kept(body.basis, Vector3.UP, LEVEL[kind]), eye)
	var trunk := body * Transform3D(Basis.IDENTITY, -waist)
	var hips := Transform3D(Basis.IDENTITY, shift) if kind == "TROOPER" else trunk
	for part: String in rest:
		if NOT_ON_BODY.any(func(n: String) -> bool: return part.begins_with(n)):
			continue
		var own := Basis.IDENTITY
		var out_by := Vector3.ZERO
		match part:
			"head":
				var h: Vector3 = pose.get("head", Vector3.ZERO)
				own = Basis.from_euler(Vector3(h.x, clampf(clampf(to, -side, side) * float(pose.get("look", 0.0)) + h.y, -side, side), h.z))
				out_by = own.z * float(pose.get("neck", 0.0))
			"arm", "ram":
				own = Basis.from_euler(pose.get("gun", Vector3.ZERO))
			"aerial":
				own = Basis.from_euler(pose.get("whip", Vector3.ZERO))
		out[part] = trunk * _put(rest[part], Transform3D(own, out_by) * RaidBoardPoses.part(kind, part, s))
	for part: String in rest:
		if part.begins_with("wheel"):
			out[part] = _put(rest[part], RaidBoardPoses.part(kind, part, s))
	if rest.has("fore"):
		_free_arm(out, trunk, rest, s, pose, to)
	if FEET.has(kind):
		_legs(out, kind, hips, rest, s, pose, off, lead)
	return out


## `b` turned so far that its up is within `most` of `way`.
static func _kept(b: Basis, way: Vector3, most: float) -> Basis:
	var far := b.y.angle_to(way)
	if far <= most:
		return b
	return Basis(b.y.cross(way).normalized(), far - most) * b


static func _shown(b: Basis, eye: Vector3) -> Basis:
	return b if eye == Vector3.ZERO else _kept(b, eye.normalized(), SHOWS)


static func _put(at: Vector3, moved: Transform3D) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at) * moved


## The arm that steadies the rifle, or is thrown up before the face.
static func _free_arm(out: Dictionary, trunk: Transform3D, rest: Dictionary, s: Dictionary, pose: Dictionary, to: float) -> void:
	var up := smoothstep(0.0, 1.0, float(pose.get("shield", 0.0)))
	var on_gun := trunk * _put(rest["arm"], RaidBoardPoses.part("TROOPER", "arm", s)) * Transform3D(Basis.IDENTITY, -(rest["arm"] as Vector3))
	var shoulder: Vector3 = rest["upper"]
	var elbow: Vector3 = rest["fore"]
	var neck: Vector3 = rest["head"]
	var round_head := Basis(Vector3.UP, clampf(to, -1.0, 1.0) * GUARD_TURN)
	var face := trunk * (neck + round_head * (GUARD - neck))
	var from := on_gun * shoulder
	var goal := (on_gun * HAND).lerp(face, up)
	var pole := (on_gun.basis * _bow(shoulder, elbow, HAND)).lerp(trunk.basis * ELBOW_OUT.normalized(), up)
	var free := smoothstep(0.0, 1.0, float(pose.get("free", 0.0)))
	if free > 0.0:
		goal = goal.lerp(trunk * (pose.get("hand", HAND) as Vector3), free)
		pole = pole.lerp(trunk.basis * HAND_ELBOW.normalized(), free)
	var two := _bend([shoulder, elbow, HAND], from, goal, pole)
	out["upper"] = two[0]
	out["fore"] = two[1]


static func _legs(out: Dictionary, kind: String, hips: Transform3D, rest: Dictionary, s: Dictionary, pose: Dictionary, off: Vector3, lead: int) -> void:
	var feet: Array = FEET[kind]
	var loose := float(pose.get("loose", 0.0))
	var act := maxf(maxf(s.get("act", 0.0), s.get("plays", 0.0)), float(pose.get("stands", 0.0)))
	for i in feet.size():
		var thigh := "leg%d" % i
		var shin := "shin%d" % i
		if not rest.has(shin):
			continue
		var hip: Vector3 = rest[thigh]
		var knee: Vector3 = rest[shin]
		var foot: Vector3 = feet[i]
		var stands := foot.lerp(Vector3(hip.x, foot.y, hip.z), float(pose.get("feet", 0.0)))
		var side := Vector3(signf(foot.x), 1.0, 1.0)
		if i == int(LEADS[kind][lead]):
			stands += (pose.get("lead", Vector3.ZERO) as Vector3) * side
		if (LEADS[kind] as Array).has(i):
			stands += (pose.get("fore", Vector3.ZERO) as Vector3) * side
		if i == int(REARS[kind][lead]):
			stands += (pose.get("rear", Vector3.ZERO) as Vector3) * side + off * float(pose.get("retreat", 0.0))
		if feet.size() == 4 and i != int(LEADS[kind][lead]) and i != int(REARS[kind][lead]):
			stands += (pose.get("others", Vector3.ZERO) as Vector3) * side
		stands += RaidBoardPoses.stride(kind, i, s)
		var goal := stands.lerp(hips * stands, loose)
		var pole := Vector3.BACK if kind == "TROOPER" else hips.basis * _bow(hip, knee, foot)
		var two := _bend([hip, knee, foot], hips * hip, goal, pole)
		if kind == "TROOPER" and act < 1.0:  # he walks from the hip; an act takes his feet
			var a := RaidBoardPoses.part(kind, thigh, s).basis
			var b := a * RaidBoardPoses.part(kind, shin, s).basis
			a = Basis(a.get_rotation_quaternion().slerp((two[0] as Transform3D).basis.get_rotation_quaternion(), act))
			b = Basis(b.get_rotation_quaternion().slerp((two[1] as Transform3D).basis.get_rotation_quaternion(), act))
			two = [Transform3D(a, hips * hip), Transform3D(b, hips * hip + a * (knee - hip))]
		out[thigh] = two[0]
		out[shin] = two[1]


## Which way the middle joint of `a`, `b`, `c` stands out from the line between its ends.
static func _bow(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var line := (c - a).normalized()
	return ((b - a) - line * (b - a).dot(line)).normalized()


## A limb of two bones, built as `built` (joint, middle joint, end), that begins at `from` and reaches for `goal`, its middle joint out to `pole`: the
## places of its two parts.
static func _bend(built: Array[Vector3], from: Vector3, goal: Vector3, pole: Vector3) -> Array:
	var a := built[0].distance_to(built[1])
	var b := built[1].distance_to(built[2])
	var way := goal - from
	var far := clampf(way.length(), absf(a - b) + 0.01, (a + b) * 0.995)
	var line := way.normalized() if way.length_squared() > 1e-8 else Vector3.DOWN
	var out := pole - line * pole.dot(line)
	out = out.normalized() if out.length_squared() > 1e-8 else line.cross(Vector3.RIGHT).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var middle := from + line * along + out * sqrt(maxf(0.0, a * a - along * along))
	var end := from + line * far
	var was := _bow(built[0], built[1], built[2])
	return [Transform3D(_frame(middle - from, out) * _frame(built[1] - built[0], was).inverse(), from),
		Transform3D(_frame(end - middle, out) * _frame(built[2] - built[1], was).inverse(), middle)]


static func _frame(along: Vector3, out: Vector3) -> Basis:
	var x := along.normalized()
	var z := x.cross(out).normalized()
	return Basis(x, z.cross(x), z)
