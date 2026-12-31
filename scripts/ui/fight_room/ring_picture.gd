class_name RingPicture
extends SubViewport
## The ring of the fight screen as a picture, as large as its square, with nothing round it: what hangs on a room's door while no fight screen shows it.

const PX := 750


## `wheel`: a `FwWheelView` model. `named`: what its layers are kept under (`FwKit`); two different rings under one name take each other's away.
static func of(wheel: Dictionary, named: String) -> RingPicture:
	var out := RingPicture.new()
	out.size = Vector2i(PX, PX)
	out.transparent_bg = true
	out.disable_3d = true
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ring := FwWheelView.new()
	ring.clear = true
	out.add_child(ring)
	ring.build_model(wheel, named)
	var g: Dictionary = wheel["geometry"]
	var k := PX * 0.5 / float(g["R1"])
	ring.scale = Vector2(k, k)
	ring.position = Vector2(PX, PX) * 0.5 - Vector2(float(g["cx"]), float(g["cy"])) * k
	return out
