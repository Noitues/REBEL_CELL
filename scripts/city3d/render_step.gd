class_name RenderStep
extends RefCounted
## PERF5g: draws a set of SubViewports one frame in `n` while a room's board covers them (the fight, the reward over the street).
## The picture between stays the last render (as when a view is covered). All its viewports draw on the same frame, so the layers
## of one picture stay together. `n` of 1 puts every viewport back on UPDATE_ALWAYS. `n` of FROZEN (designer 2026-11-24: "Ok if
## it doesnt update") draws once when applied and then holds that picture.

## A step that draws once and then holds the picture.
const FROZEN := 0

var _vps: Array[SubViewport] = []
var _n: int = 1
var _start: int = 0


## The frame a stepped viewport draws on (one phase for every user, so the layers of a picture agree).
static func draws_now(n: int) -> bool:
	return draws(n, Engine.get_frames_drawn(), Engine.get_frames_drawn())


## True when a viewport stepped by `n` from frame `start` draws on frame `frame`: FROZEN draws on `start` only, 1 or less
## (but not FROZEN) every frame, otherwise one frame in `n`.
static func draws(n: int, start: int, frame: int) -> bool:
	if n == FROZEN:
		return frame == start
	return n <= 1 or frame % n == 0


## Steps every UPDATE_ALWAYS SubViewport at or under `root` (itself too) one frame in `n`; null root: none.
func apply(root: Node, n: int) -> void:
	n = maxi(n, FROZEN)
	if n == _n:
		return
	release()
	_n = n
	_start = Engine.get_frames_drawn()
	if n == 1 or root == null:
		return
	var found: Array[Node] = root.find_children("*", "SubViewport", true, false)
	if root is SubViewport:
		found.append(root)
	for f: Node in found:
		var sv := f as SubViewport
		if sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			_vps.append(sv)
	if not _vps.is_empty():
		RenderingServer.frame_pre_draw.connect(_pre_draw)


## Every stepped viewport back to drawing every frame.
func release() -> void:
	if not _vps.is_empty() and RenderingServer.frame_pre_draw.is_connected(_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_pre_draw)
	for sv: SubViewport in _vps:
		if is_instance_valid(sv):
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vps.clear()
	_n = 1


func _pre_draw() -> void:
	var mode := SubViewport.UPDATE_ONCE if draws(_n, _start, Engine.get_frames_drawn()) else SubViewport.UPDATE_DISABLED
	for sv: SubViewport in _vps:
		if is_instance_valid(sv):
			sv.render_target_update_mode = mode
