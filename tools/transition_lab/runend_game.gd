extends Control
## Films how a run ends inside the real run scene, which reads its own demo flags; this scene only presses CONTINUE and TO THE CITY as a
## player would, and stops. Flags: `--demo-end=completed` (D4), `--demo-end=died` (D3 without a fight), `--demo-combat --demo-end=lose` (D3);
## `--on-world`: the run is played in the World.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/runend_game.tscn -- --demo-combat --demo-end=lose

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const READ := 0.8
## The end picture stands this long before the press, and this much of the way home is filmed (seconds).
const STAND := 1.5
const HOME := 2.5

var _net: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	RunWorld.forced = "--on-world" in OS.get_cmdline_user_args()
	_net = (load(NETRUN) as PackedScene).instantiate() as Control
	add_child(_net)
	_net.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play()


func _play() -> void:
	while _stage() == null:
		await get_tree().process_frame
	print("RUNEND start frame %d" % Engine.get_process_frames())
	var stage := _stage()
	if stage.edge == RunEndStage.DOWN:
		while not stage.waiting():
			await get_tree().process_frame
		await get_tree().create_timer(READ).timeout
		stage.go_on()
	while stage.motion_running() or stage.verb.disabled or not stage.verb.visible:
		await get_tree().process_frame
	await get_tree().create_timer(STAND).timeout
	print("RUNEND press frame %d" % Engine.get_process_frames())
	stage.verb.pressed.emit()
	await get_tree().create_timer(HOME).timeout
	print("RUNEND end frame %d" % Engine.get_process_frames())
	get_tree().quit()


func _stage() -> RunEndStage:
	var stage: Variant = _net.get(&"run_end")
	return stage as RunEndStage if is_instance_valid(stage) else null
