class_name FwSenditHitArt
extends RefCounted
## KVG1: the hit art of the SEND IT playback, built from PAINT_RECIPE 3.3 / 3.4 with the port's own seeds (FwRng8, keyed by the
## step), never the kit stills and never the global RNG. Pure geometry: the player draws it. Our hits are spray: an irregular paint
## blob, a splat cluster of discs and a drip. Corp hits are clean: a thin white wedge outline, flash ring and scan arc, and the flake
## and white sparks a corp hit knocks off our wedge. Same key = same shapes.

const BLOB_POINTS := 30
const BLOB_R := 22.0
const BLOB_BIG_SHARE := 0.12
const BLOB_BIG_K := Vector2(1.18, 0.25)      ## a big point is 1.18 .. 1.43 of the radius
const BLOB_SMALL_K := Vector2(0.95, 0.08)    ## the rest are .95 .. 1.03
const CLUSTER_RAD := 58.0
const CLUSTER_N := 24
const SPLAT_PAD_PX := Vector2(6.0, 14.0)     ## the drip hangs from here, off the hit point
const FLAKE_POLY: Array[Vector2] = [Vector2(-11, -7), Vector2(9, -10), Vector2(12, 5), Vector2(-2, 11), Vector2(-12, 4)]
const FLAKE_V := Vector2(60.0, 30.0)         ## horizontal spread, vertical base (px/s); up is negative
const FLAKE_UP := -40.0
const FLAKE_GRAVITY := 140.0
const FLAKE_SPIN_DEG := 360.0
const FLAKE_S := 0.55
const FLAKE_SPARKS := 4
const FLAKE_SPARK_STEP := 1.57
const FLAKE_SPARK_BASE := 0.6
const FLAKE_SPARK_R := Vector2(8.0, 14.0)
const FLAKE_SPARK_REACH := 120.0
const FLAKE_SPARK_S := 0.1
const DIM_ALPHA := 0.52                      ## sendit_lighting dim rule: .52 on the wedges the beat does not involve
const DIM_IN_OUT := Vector2(0.08, 0.16)
const GLOW_DISCS := 10


## The deterministic stream of one hit: keyed by the step's wedge and start time and the target wedge.
static func rng_for(st: Dictionary, target: int, tag: String) -> FwRng8:
	return FwRng8.keyed("kvg1|%s|%d|%d|%d" % [tag, int(st.get("wedge", -1)), roundi(float(st.get("t0", 0.0)) * 1000.0), target])


## An irregular closed blob about the origin (blobD): BLOB_POINTS points, a few of them pushed far out.
static func blob(rng: FwRng8, r: float = BLOB_R) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in BLOB_POINTS:
		var big: bool = rng.next() < BLOB_BIG_SHARE
		var k: float = (BLOB_BIG_K.x + rng.next() * BLOB_BIG_K.y) if big else (BLOB_SMALL_K.x + rng.next() * BLOB_SMALL_K.y)
		var a: float = TAU * float(i) / float(BLOB_POINTS)
		out.append(Vector2(cos(a), sin(a)) * r * k)
	return out


## splatWV(0, 0, rad, hues, n): n discs {pos, r, col, a} (recipe 3.1).
static func cluster(rng: FwRng8, hues: Array, rad: float = CLUSTER_RAD, n: int = CLUSTER_N) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		var a: float = rng.next() * TAU
		var d: float = rad * (0.3 + rng.next() * rng.next() * 1.4)
		var r: float = 0.8 + rng.next() * rng.next() * 5.0
		var col: Color = Color(str(hues[int(rng.next() * 4.0) % hues.size()]))
		out.append({"pos": Vector2(cos(a), sin(a)) * d, "r": r, "col": col, "a": 0.6 + rng.next() * 0.4})
	return out


## The flake a corp hit knocks off our wedge, u seconds after contact: {pos, rot, alpha} relative to the hit point.
static func flake(rng: FwRng8, u: float) -> Dictionary:
	var vx: float = (rng.next() - 0.5) * FLAKE_V.x
	var vy: float = FLAKE_UP - rng.next() * FLAKE_V.y
	var spin: float = (rng.next() - 0.5) * FLAKE_SPIN_DEG
	var fu: float = clampf(u / FLAKE_S, 0.0, 1.0)
	return {"pos": Vector2(vx * u, vy * u + 0.5 * FLAKE_GRAVITY * u * u), "rot": deg_to_rad(spin * fu), "alpha": 1.0 - fu}


## The four white sparks of a corp hit, u seconds after contact: [{from, to}] relative to the hit point (empty after FLAKE_SPARK_S).
static func hit_sparks(rng: FwRng8, u: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if u < 0.0 or u >= FLAKE_SPARK_S:
		return out
	for i in FLAKE_SPARKS:
		var a: float = rng.next() * FLAKE_SPARK_STEP + FLAKE_SPARK_BASE + FLAKE_SPARK_STEP * float(i)
		var d: Vector2 = Vector2.from_angle(a)
		out.append({"from": d * FLAKE_SPARK_R.x, "to": d * (FLAKE_SPARK_R.y + u * FLAKE_SPARK_REACH)})
	return out


## The dim on the wedges a beat does not involve: .52 rising and falling over the beat's window. 0 outside it.
static func dim_k(t: float, a: float, b: float) -> float:
	return DIM_ALPHA * FwSenditTimeline.env(t, a, b, DIM_IN_OUT.x, DIM_IN_OUT.y)


## One soft glow as concentric discs (centre last): [{r, a}] summing to about `gain` at the centre.
static func glow_discs(reach: float, gain: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in GLOW_DISCS:
		var f: float = float(s) / float(GLOW_DISCS)
		out.append({"r": lerpf(reach, reach * 0.12, f), "a": gain * exp(-f * f * 3.0) / float(GLOW_DISCS)})
	return out


## The four spray hues of a wedge type (the kit's dv8_spray_hues).
static func hues(type_: String) -> Array:
	return FwKit.v(["wheel", "dv8_spray_hues", type_], ["#ffffff", "#ffffff", "#ffffff", "#ffffff"])
