extends Control
## Where the way down ends, at every place of the city: one picture each and one sheet of all.
##   ... street_sheet.tscn -- --out=<dir> [--stretch=0..2] [--seed=7] [--sites=0,4,12] [--high=900]

const COLUMNS := 4
const SMALL := Vector2i(960, 540)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	var campaign := CityLabCampaign.new()
	var world := World.of_session()
	world.lend(self)
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	var sites: Array = campaign.sites.keys()
	if arg.has("sites"):
		sites = Array((arg["sites"] as String).split(",")).map(func(s: String) -> int: return int(s))
	sites = sites.filter(func(id: int) -> bool: return id != CityViewModel.HOME)
	IdSort.sort_ids(sites)
	var sheet := Image.create(SMALL.x * COLUMNS, SMALL.y * ceili(sites.size() / float(COLUMNS)), false, Image.FORMAT_RGB8)
	for i in sites.size():
		world.prepare_street(sites[i], int(arg.get("seed", "7")), {}, int(arg.get("stretch", "0")))
		while not world.has_street(sites[i], int(arg.get("stretch", "0"))):
			await get_tree().process_frame
		var pose := world.first_pose()
		if arg.has("high"):  # so many metres across, on the way down
			pose = WorldPose.new(pose.target, pose.yaw, 32.0, float(arg["high"]) * world.look.metre, 45.0)
		world.show_from(pose)
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, SMALL), Vector2i(i % COLUMNS, i / COLUMNS) * SMALL)
		print("SHEET ", i, " ", sites[i], " ", campaign.sites[sites[i]]["name"])
	sheet.save_jpg((arg["out"] as String).path_join("streets.jpg"), 0.9)
	get_tree().quit()
