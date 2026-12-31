class_name PictureQuality
extends RefCounted
## What the player chose for the 3D pictures (`Settings.smooth_edges`, `Settings.picture_3d`), put on a view and kept up with. Only the 3D picture gets
## coarser: the view still hands out as many pixels as before, and the pages over it are drawn apart from it.

## The engine builds the card's programs ahead for this many samples (Godot 4.7: it asks this row, not the view); for any other they are built while the
## picture is drawn, which waits for them.
const FORETOLD := "rendering/anti_aliasing/quality/msaa_3d"
const EDGES: Dictionary[StringName, Viewport.MSAA] = {&"4x": Viewport.MSAA_4X, &"2x": Viewport.MSAA_2X, &"off": Viewport.MSAA_DISABLED}


## `view` is drawn as the settings say, now and whenever they change.
static func follow(view: SubViewport) -> void:
	var seen: WeakRef = weakref(view)
	var put_on := func() -> void:
		if seen.get_ref() != null:
			put(seen.get_ref(), Settings.smooth_edges, Settings.picture_3d)
	put_on.call()
	Settings.changed.connect(put_on)
	view.tree_exiting.connect(func() -> void:
		if Settings.changed.is_connected(put_on):
			Settings.changed.disconnect(put_on))
	view.tree_entered.connect(func() -> void:
		if not Settings.changed.is_connected(put_on):
			put_on.call()
			Settings.changed.connect(put_on))


## `view` is drawn with `edges` and `share` percent of its pixels each way.
static func put(view: SubViewport, edges: StringName, share: StringName) -> void:
	view.msaa_3d = EDGES[edges]
	ProjectSettings.set_setting(FORETOLD, EDGES[edges])  # for this session, nothing is saved
	view.scaling_3d_scale = float(String(share)) * 0.01
