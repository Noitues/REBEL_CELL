extends SceneTree
## Holds the game's ground rules against the browser's for as many campaigns as wanted. First write what the browser says,
## then: `node tools/raid_b/ground_fixture.js 1 200 <file>`, `godot --headless --path . -s tools/raid_b/compare_ground.gd -- <file>`.


func _init() -> void:
	var began := Time.get_ticks_msec()
	var check := RaidBGroundCheck.new()
	check.clock = Time.get_ticks_usec
	print("city made in %d ms" % (Time.get_ticks_msec() - began))
	var f := RaidBGroundCheck.read(OS.get_cmdline_user_args()[0])
	var raids := 0
	for c: Dictionary in f["campaigns"]:
		check.campaign(c)
		raids += (c["raids"] as Array).size()
	for l in check.wrong.slice(0, 30):
		print(l.left(400))
	print("%d campaigns, %d raids, %d answers compared, %d differ; streets found in %.0f ms on average, %.0f at most; %.0f s in all" % [
		f["campaigns"].size(), raids, check.asked, check.wrong.size(), check.searching / maxi(1, raids), check.slowest, (Time.get_ticks_msec() - began) / 1000.0])
	quit(1 if check.wrong.size() > 0 else 0)
