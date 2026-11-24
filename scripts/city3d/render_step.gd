class_name RenderStep
extends RefCounted
## PERF5g: draws a set of SubViewports one frame in `n` while a room's board covers them (the fight, the reward over the street).
## The picture between stays the last render (as when a view is covered). All its viewports draw on the same frame, so the layers
## of one picture stay together. `n` of 1 puts every viewport back on UPDATE_ALWAYS.

var _vps: Array[SubViewport] = []
var _n: int = 1


## The frame a stepped viewport draws on (one phase for every user, so the layers of a picture agree).
static func draws_now(n: int) -> bool:
	return n <= 1 or Engine.get_frames_drawn() % n == 0


## Steps every UPDATE_ALWAYS SubViewport at or under `root` (itself too) one frame in `n`; null root: none.
func apply(root: Node, n: int) -> void:
	n = maxi(n, 1)
	if n == _n:
		return
	release()
	_n = n
	if n <= 1 or root == null:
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
	var mode := SubViewport.UPDATE_ONCE if draws_now(_n) else SubViewport.UPDATE_DISABLED
	for sv: SubViewport in _vps:
		if is_instance_valid(sv):
			sv.render_target_update_mode = mode
