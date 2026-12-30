extends Control
## Takes the picture behind the rest room's window (`passages.common.hall.at_rest.rest`) from the World itself: the city at night over a street of it.
##   python3 tools/run_windowed.py ... -- --resolution 1280x720 res://tools/transition_lab/window_city_bake.tscn -- --out=<file.png>
##   [--eye=x,y,z] [--at=x,y,z] (metres, y up; the shipped picture: --eye=-1100,190,-500 --at=0,205,0 --lens=40, smoothed by a median of 3) [--lens=<degrees>]. Dev tool.

var world := World.of_session()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {"eye": "-420,46,-60", "at": "0,40,0", "lens": "50", "out": "user://window_city.png"}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	world.lend(self)
	var campaign := CityLabCampaign.new()
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	var eye := _vec(arg["eye"])
	var way := _vec(arg["at"]) - eye
	var lens := float(arg["lens"])
	world.show_from(WorldPose.new(eye * world.look.metre + way * world.look.metre, rad_to_deg(atan2(-way.z, way.x)), rad_to_deg(asin(-way.y / way.length())),
		2.0 * way.length() * tan(deg_to_rad(lens * 0.5)) * world.look.metre, lens))
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(arg["out"]))
	get_tree().quit()


func _vec(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
