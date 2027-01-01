extends SceneTree
## Holds the game's raid against the browser's, move by move, for as many raids as wanted. First write what the browser
## says: `node tools/raid_b/raid_record.js <folder> --campaigns 1-20 --alone 1-20` (--slice as in that file), then
## `godot --headless --path . -s tools/raid_b/compare_raid.gd -- <folder>`.


func _init() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var judge := RaidBJudge.new()
	judge.clock = Time.get_ticks_usec
	var began := Time.get_ticks_msec()
	var raids := 0
	for name in DirAccess.get_files_at(folder):
		var from := Time.get_ticks_msec()
		var moves := judge.moves
		var stopping := judge.stopping
		judge.play(folder.path_join(name))
		raids += 1
		printerr("%s: %d moves, %.1f s, %.1f of them for what RUN stops for" % [name, judge.moves - moves, (Time.get_ticks_msec() - from) / 1000.0, (judge.stopping - stopping) / 1000.0])
	for l in judge.wrong.slice(0, 30):
		print(l)
	print("%d raids, %d moves, %d raids differ; a look ahead takes %.1f ms on average, %.0f at most; %.0f s in all" % [
		raids, judge.moves, judge.wrong.size(), judge.looking / maxi(1, judge.looks), judge.slowest, (Time.get_ticks_msec() - began) / 1000.0])
	print("what RUN stops for takes %.0f ms on average, %.0f at most (%d times)" % [judge.stopping / maxi(1, judge.stopped), judge.longest, judge.stopped])
	if judge.drawn_frames:
		print("a frame of the board takes %.0f ms on average, %.0f at most (%d frames)" % [judge.drawing / judge.drawn_frames, judge.longest_frame, judge.drawn_frames])
	quit(1 if judge.wrong.size() > 0 else 0)
