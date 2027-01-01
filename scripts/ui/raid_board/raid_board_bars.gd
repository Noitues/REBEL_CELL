class_name RaidBoardBars
extends RefCounted
## Where roadblocks lie on the picture (`RaidBoardMarks.bar_at`), kept for as long as neither the camera nor the raid changes: the pointer asks for every
## street at every move. A street is worked out when it is first asked for.

## A roadblock that a site covers is tried every so many metres along its street, and lies so far from its ends at least.
const STEP := 12.0
## It keeps so clear (px) of the sign and plate of a site.
const GAP := 14.0
## Where the street is so short that the large sign covers all of it, it lies on its way out of there, so far from the sign's middle (in its ring).
const AT_DOOR := 1.45
## And so much farther out (share of its way from there) than one that lay nearer: two streets one behind the other keep two roadblocks.
const DOOR_APART := 0.6

var _stage: RaidBoardStage
var _look: RaidBoardLookData
var _model: RaidBoardModel
var _k := 0.0
var _told: Array = []  # what the picture was when all this was kept
var _grounds: Array[Array] = []  # of each site: at (px), its reach over that of an ordinary one, and its plate
var _bars: Dictionary[int, Array] = {}
var _boxes: Dictionary[int, Rect2] = {}


## Says what the picture is now, `k`: how large signs are drawn, `grounds`: what each site takes of the picture (`RaidBoardMarks._site_grounds`); what was kept of another one goes.
func on(model: RaidBoardModel, stage: RaidBoardStage, look: RaidBoardLookData, k: float, grounds: Array[Array]) -> void:
	var c := stage.camera
	var told := [c.target, c.yaw_deg, c.pitch_deg, c.roll_deg, c.ortho, c.viewport, c.fov_deg, c.shift_y, k, look.site_px, look.barrier_px, look.metre, grounds]
	if model == _model and stage == _stage and look == _look and told == _told:
		return
	_model = model
	_stage = stage
	_look = look
	_k = k
	_grounds = grounds
	_told = told
	_bars.clear()
	_boxes.clear()


## [where a roadblock lies in street `e` (px), the way its street runs there]. Not to be changed.
func at(e: int) -> Array[Vector2]:
	if not _bars.has(e):
		_bars[e] = _find(e)
		_bars[e].make_read_only()
	return _bars[e]


## The street whose roadblock is nearest to pixel `p` and nearer than `most`, -1: none.
func nearest(p: Vector2, most: float) -> int:
	var best := -1
	var flat := not _stage.camera.perspective()  # else a street may reach behind the eye, where it has no box
	for e in (_model.data["streets"] as Array).size():
		if flat and not _box(e).grow(most).has_point(p):
			continue
		var d := at(e)[0].distance_to(p)
		if d < most:
			most = d
			best = e
	return best


## How far pixel `p` is from the nearest site, a large one, or its plate, as if it were one of the others.
func off_sites(p: Vector2) -> float:
	var out := INF
	for g in _grounds:
		out = minf(out, (g[0] as Vector2).distance_to(p) - float(g[1]))
		var plate: Rect2 = g[2]
		if plate.has_area():
			out = minf(out, p.distance_to(p.clamp(plate.position, plate.end)) + _look.site_px * _k)
	return out


## Where a roadblock lies that would be at `p` (px), its street running `way`, when the large sign at `mid` with its ring `ring` (px) is over it: past that.
static func at_door(p: Vector2, way: Vector2, mid: Vector2, ring: float) -> Vector2:
	var off := p - mid
	if off.length() >= ring * AT_DOOR:
		return p
	return mid + (off.normalized() if off.length() > ring * 0.1 else way) * (ring * AT_DOOR + off.length() * DOOR_APART)


## The part of the picture street `e` lies in.
func _box(e: int) -> Rect2:
	if not _boxes.has(e):
		var line := _model.course(e)
		var box := Rect2(_stage.pixel(_model.middle(e)[0]), Vector2.ZERO)
		for p in line:
			box = box.expand(_stage.pixel(p))
		_boxes[e] = box.grow(1.0)
	return _boxes[e]


func _find(e: int) -> Array[Vector2]:
	var m := _model.middle(e)
	var clear := (_look.site_px + _look.barrier_px * 0.5 + GAP) * _k
	var most := minf(off_sites(_stage.pixel(m[0])), clear)
	if most < clear:
		var line := _model.course(e)
		var middle := m[0]
		var best := 0.0
		for i in range(1, line.size()):
			var steps := maxi(1, ceili(line[i - 1].distance_to(line[i]) / STEP))
			for j in steps + 1:
				var p := line[i - 1].lerp(line[i], float(j) / steps)
				if minf(p.distance_to(line[0]), p.distance_to(line[-1])) < STEP:
					continue
				var off := minf(off_sites(_stage.pixel(p)), clear)
				var d := p.distance_to(middle)
				if off > most or (off == most and d < best):
					most = off
					best = d
					m = [p, line[i - 1].direction_to(line[i])]
	var at := _stage.pixel(m[0])
	var way := (_stage.pixel(m[0] + m[1] * 10.0) - at).normalized()
	for g in _grounds:
		if float(g[1]) > 0.0:
			at = at_door(at, way, g[0], float(g[1]) + _look.site_px * _k)
	return [at, way]
