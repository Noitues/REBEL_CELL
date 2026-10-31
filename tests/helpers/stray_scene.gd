class_name StrayScene
extends RefCounted
## A netrun test can end with RunManager's deferred change to the Waves fight scene still landing: that scene then stays
## at the root, and its fight (it takes the mouse since V1h) covers the next script's panels. Call `clear` from the
## `before_all` of a script that clicks UI (`await StrayScene.clear(get_tree())`).


## Frees a leftover Waves fight scene (the current scene) and waits one frame; true when one was freed.
static func clear(tree: SceneTree) -> bool:
	var stray := tree.current_scene
	if stray == null or not (stray is WavesScene):
		return false
	stray.queue_free()
	await tree.process_frame
	return true
