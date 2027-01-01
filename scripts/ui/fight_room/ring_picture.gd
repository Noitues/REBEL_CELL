class_name RingPicture
extends SubViewport
## The ring of the fight screen as a picture, as large as its square, with nothing round it: what hangs on a room's door while no fight screen shows it.

const PX := 750


## What is made ahead takes at least one piece in a picture, and more until this is used up (ms): more when a picture takes long anyway, or it would come late.
const TIME_MS := Vector2(8.0, 20.0)
const SHARE := 0.15

var _ring: FwWheelView = null


## `wheel`: a `FwWheelView` model. `named`: what its layers are kept under (`FwKit`); two different rings under one name take each other's away.
static func of(wheel: Dictionary, named: String) -> RingPicture:
	var out := _empty(wheel)
	out._ring.build_model(wheel, named)
	return out


## The same picture, made under `host` piece after piece while others are shown; it stands under `host` when it is whole. Null: `host` went meanwhile, or
## `wanted` said that nobody waits for it any more.
static func bit_by_bit(wheel: Dictionary, named: String, host: Node, wanted: Callable) -> RingPicture:
	var out := _empty(wheel)
	out._ring.begin_model(wheel, named)
	var tree := host.get_tree()
	FwWedgeStore.ahead([wheel])
	var left := true
	while left:
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree() or not (wanted.is_valid() and wanted.call()):
			out.free()
			return null
		var until := until_us(host)
		while left and Time.get_ticks_usec() < until and not out._ring.waits_for_paint():
			left = out._ring.next_piece()
	out._ring.visible = DisplayServer.get_name() == "headless"  # its numbers are sprayed first
	host.add_child(out)
	while not out._ring.visible:
		await tree.process_frame
		if not is_instance_valid(out):
			return null
		if not is_instance_valid(host) or not (wanted.is_valid() and wanted.call()):
			out.queue_free()
			return null
		out._ring.visible = out._ring.is_sprayed()
	return out


## Until when pieces may be made in this picture (us).
static func until_us(node: Node) -> int:
	return Time.get_ticks_usec() + int(clampf(node.get_process_delta_time() * 1000.0 * SHARE, TIME_MS.x, TIME_MS.y) * 1000.0)


static func _empty(wheel: Dictionary) -> RingPicture:
	var out := RingPicture.new()
	out.size = Vector2i(PX, PX)
	out.transparent_bg = true
	out.disable_3d = true
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ring := FwWheelView.new()
	ring.clear = true
	out.add_child(ring)
	out._ring = ring
	var g: Dictionary = wheel["geometry"]
	var k := PX * 0.5 / float(g["R1"])
	ring.scale = Vector2(k, k)
	ring.position = Vector2(PX, PX) * 0.5 - Vector2(float(g["cx"]), float(g["cy"])) * k
	return out
