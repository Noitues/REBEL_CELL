class_name NetrunLotFrame
extends RefCounted
## PZ2 S0 (designer 2026-11-28: the netrun IS the real 3D city street at netrun polish): the frame between the netrun
## diorama's stage metres (NetrunModuleKit / NetrunDioramaBridge: x along the street, read left to right by a viewer facing
## the frontage; y up from grade; z out of the facade toward the street, 0 on the facade, the cut at dims.cut_z) and the city
## world in BU (CityView3D, 1 BU = fr_m_per_bu m). Stage x 0 is the left end of the run's frontage (the run's first or last
## lot, whichever is on the viewer's left), on the facade line, at the run's curb grade. A uniform scale and a rotation: no
## mirror (the viewer's right is look x up). Pure.

## The world point (BU) of stage (0, 0, 0).
var origin: Vector3 = Vector3.ZERO
## World x/z unit of stage +x (the right of a viewer looking at the frontage).
var x_axis: Vector2 = Vector2.RIGHT
## World x/z unit toward the frontage (stage -z).
var look: Vector2 = Vector2(0.0, -1.0)
## World x/z unit of the run's dir (its first lot to its last).
var head: Vector2 = Vector2.RIGHT
## Metres per BU.
var mpb: float = 1.667
## The run's frontage length (m) from stage x 0.
var length_m: float = 0.0
## True when stage x runs along the run's dir (the first lot is on the left).
var forward: bool = true
## The run line's point at x_along_bu 0 (the first lot's centre, world x/z) and the run's lot size (BU).
var c0: Vector2 = Vector2.ZERO
var lot_bu: float = 36.355


## The frame of street run `run` (BCityMap.street_run: cells, dir, frontage_side), its facade `facade_bu` BU from the run's
## lot centres toward the frontage (NAN: half a lot, the lot line), at grade `grade_bu` (NAN: the mean of the run's curb
## grades, section.grade_bu; 0 without them), reaching `pad_lots` lots past each end of the run (the rooms the city seats
## by the run's ends). null for an empty run.
static func of_run(cfg: CityConfig, run: Dictionary, facade_bu: float = NAN, grade_bu: float = NAN, pad_lots: int = 0) -> NetrunLotFrame:
	var cells: Array = run.get("cells", [])
	if cells.is_empty():
		return null
	var f := NetrunLotFrame.new()
	var dir: Vector2i = run["dir"]
	var side: int = int(run.get("frontage_side", 1))
	var lk := Vector2(Vector2i(-dir.y, dir.x) * side)
	var a: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(cells[0]) + Vector2(0.5, 0.5))
	var hb: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(cells[0]) + Vector2(0.5, 0.5) + Vector2(dir)) - a
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(cells[0]) + Vector2(0.5, 0.5) + lk) - a
	f.head = Vector2(hb.x, hb.z).normalized()
	f.look = Vector2(lw.x, lw.z).normalized()
	f.x_axis = Vector2(-f.look.y, f.look.x)
	f.mpb = maxf(cfg.fr_m_per_bu, 0.001)
	f.lot_bu = cfg.lot_bu
	f.c0 = Vector2(a.x, a.z)
	f.forward = f.x_axis.dot(f.head) >= 0.0
	var n: int = cells.size()
	var pad: float = float(maxi(pad_lots, 0)) * cfg.lot_bu
	var t_left: float = -cfg.lot_bu * 0.5 - pad if f.forward else (float(n) - 0.5) * cfg.lot_bu + pad
	f.length_m = (float(n) * cfg.lot_bu + pad * 2.0) * f.mpb
	var fb: float = cfg.lot_bu * 0.5 if is_nan(facade_bu) else facade_bu
	var g: float = grade_bu
	if is_nan(g):
		var gr: PackedFloat32Array = (run.get("section", {}) as Dictionary).get("grade_bu", PackedFloat32Array())
		g = 0.0
		for v in gr:
			g += v
		g = g / float(gr.size()) if gr.size() > 0 else 0.0
	var o2: Vector2 = f.c0 + f.head * t_left + f.look * fb
	f.origin = Vector3(o2.x, g, o2.y)
	return f


## The world point (BU) of stage point `p` (m).
func to_world(p: Vector3) -> Vector3:
	var w2: Vector2 = Vector2(origin.x, origin.z) + x_axis * (p.x / mpb) - look * (p.z / mpb)
	return Vector3(w2.x, origin.y + p.y / mpb, w2.y)


## The stage point (m) of world point `w` (BU).
func to_stage(w: Vector3) -> Vector3:
	var d := Vector2(w.x - origin.x, w.z - origin.z)
	return Vector3(d.dot(x_axis) * mpb, (w.y - origin.y) * mpb, -d.dot(look) * mpb)


## The stage x (m) of a point `x_along_bu` BU along the run from its first lot's centre (BCityMap.street_run's x_along_bu).
func along_x(x_along_bu: float) -> float:
	var p: Vector2 = c0 + head * x_along_bu
	return to_stage(Vector3(p.x, origin.y, p.y)).x


## The stage x span (m, x0 < x1) of the run's lots `i0` to `i1` (inclusive, run order: 0 is the run's first lot).
func lots_x(i0: int, i1: int) -> Vector2:
	var xa: float = along_x((float(i0) - 0.5) * lot_bu)
	var xb: float = along_x((float(i1) + 0.5) * lot_bu)
	return Vector2(minf(xa, xb), maxf(xa, xb))


## The node transform that puts stage content (m) into the world (BU): a rotation, the 1 / mpb scale, the origin.
func xform() -> Transform3D:
	var k: float = 1.0 / mpb
	var bx := Vector3(x_axis.x, 0.0, x_axis.y) * k
	var by := Vector3.UP * k
	var bz := Vector3(-look.x, 0.0, -look.y) * k
	return Transform3D(Basis(bx, by, bz), origin)
