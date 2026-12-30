extends Control
## Lab: their HQ from the poses of the boards H1, H3 and H6, one picture each.
##   bash tools/cloud/render.sh <f.avi> 6 res://tools/transition_lab/end_stills.tscn -- --out=<dir> [--shots=a,b]

const LATE: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13]
const DUE := [1, 1, 0, 0, 1]

var stage: EndStage


static func poses() -> Dictionary:
	return {"face": HqPose.face(), "foot": HqPose.gate(), "up": HqPose.new(Vector3(24, 6, 250), Vector3(0, 420, 0), 84.0), "tele": HqPose.board(1),
		"far": HqPose.far()}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var out := "user://end"
	var want := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			want = Array(a.trim_prefix("--shots=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	var campaign := CityLabCampaign.new()
	stage = EndStage.new(load("res://content/config/city_view_look.tres"))
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	stage.open(TheirHq.clear_ground(CityLabCampaign.city), CityLabCampaign.MAP, campaign.from, campaign.to, size)
	print("CITY ", Time.get_ticks_msec() - t)
	t = Time.get_ticks_msec()
	stage.hq = stage.put_hq()
	print("HQ ", Time.get_ticks_msec() - t)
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
	var all := poses()
	stage.stand(stage.rest(campaign.model()))
	var rest := HqPose.of_slant(stage.camera, stage.look.metre)
	for i in 9:
		all["w%d" % i] = rest.mix(HqPose.face(), i / 8.0)
	for pose: String in all:
		for state: String in ["red", "dead", "climb", "won"]:
			var key := pose + "_" + state
			if not want.is_empty() and not key in want:
				continue
			_light(state)
			stage.stand_before_hq(all[pose])
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join(key + ".png"))
	get_tree().quit()


func _light(state: String) -> void:
	stage.hq.set_powers(DUE if state == "red" else [])
	match state:
		"red":
			stage.hq.set_light(9999, -1)
			stage.set_front(0, 0)
		"dead":
			stage.hq.set_light(-1, -1)
			stage.set_front(2600, 0, 0.0)
		"climb":
			stage.hq.set_light(-1, 430)
			stage.set_front(2600, 420, 0.0)
		"won":
			stage.hq.set_light(-1, 2000, true)
			stage.set_front(99999, 1700)
