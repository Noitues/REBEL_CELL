extends Control
## Plays the edges of group "end" from their start state.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/end_lab.tscn -- --edge=way
## way: only the building, the avenue and the poses, in both lights (the ground everything else stands on).

const LATE: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13]
const TWO_OUT := [true, true, false, false, true]

var stage: EndStage
var campaign := CityLabCampaign.new()
var _rest := Vector3.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "way"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
	stage = EndStage.new(load("res://content/config/city_view_look.tres"))
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	stage.open(TheirHq.clear_ground(CityLabCampaign.city), CityLabCampaign.MAP, campaign.from, campaign.to, size)
	stage.hq = stage.put_hq()
	stage.sharpen()
	campaign.ours.assign(LATE)
	stage.set_places(campaign.model())
	var ground := {}
	for id in range(1, 25):
		ground[id] = Vector4(1, 0, 0, 0) if id in LATE else Vector4(0, 0, 0, 0)
	stage.set_ground(ground)
	stage.set_spots([])
	stage.set_fires([])
	stage.hq.set_gate(1.0)
	stage.hq.set_powers(TWO_OUT)
	_rest = stage.rest(campaign.model())
	stage.stand(_rest)
	await call("_" + edge)
	get_tree().quit()


func _way() -> void:
	await _wait(0.5)
	var start := HqPose.of_slant(stage.camera, stage.look.metre)
	var board := HqPose.board(0)
	await _run(CameraPath.new(start).to(HqPose.face(), 2.4, &"travel").rest(0.5).to(board, 0.4).to(HqPose.board(4), 1.6).to(HqPose.face(), 0.7).rest(0.4)
		.to(HqPose.gate(), 0.8, &"answer").rest(0.6))
	stage.hq.set_powers([])
	stage.hq.set_light(-1, 2000, true)
	stage.set_front(99999, 99999)
	await _run(CameraPath.new(HqPose.gate()).rest(0.7).to(HqPose.face(), 0.8).rest(0.8).to(HqPose.far(), 2.0).rest(1.2))


func _run(path: CameraPath) -> void:
	await CameraRun.start(self, path, stage.stand_before_hq).ended


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
