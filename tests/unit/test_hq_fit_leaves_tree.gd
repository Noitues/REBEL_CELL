extends GutTest
## PERF1 (BOT2 finding): the HQ's map fit runs on later frames. A scene switch that takes the HQ out of the tree
## mid-fit must not make a pass call get_tree() on a node that left it (32 errors in BOT2's runs).

const HQ := "res://scenes/hq/hq_scene.tscn"
const SCREEN := Vector2(1280, 720)


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_hq_fit_leaves"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.new_campaign(1)


func after_each() -> void:
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _hq() -> Array:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(HQ).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return [holder, scene]


## The scene leaves the tree (still alive) while a fit pass is queued: the pass drops out, the fit is no longer pending.
func test_fit_pass_after_leaving_the_tree_is_a_no_op() -> void:
	var pair := _hq()
	var holder: Control = pair[0]
	var scene: Control = pair[1]
	await _frames(1)  # the first fit pass is queued, not finished
	holder.remove_child(scene)
	assert_false(scene.is_inside_tree(), "the HQ is out of the tree")
	scene.fit_hq_map()  # the queued pass, resumed on a node outside the tree: no get_tree() error
	assert_false(scene._hq_fit_pending, "no fit is waiting on a scene that left")
	assert_eq(scene._hq_fit_passes, 0)
	await _frames(3)  # frames go by without the scene
	scene.free()


## The scene is freed mid-fit: the frames after it run clean.
func test_freeing_the_hq_mid_fit_runs_clean() -> void:
	var pair := _hq()
	var scene: Control = pair[1]
	await _frames(2)
	scene.free()
	await _frames(6)
	assert_true(true, "six frames after the HQ was freed raised nothing")
