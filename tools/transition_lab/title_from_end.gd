extends "res://tools/transition_lab/end_lab.gd"
## H7: from the last picture of a campaign (group "end", H6) home to the title: `--edge=H7_won|H7_lost`.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/title_from_end.tscn -- --edge=H7_won

var _last: HqCaseFile


func _h7_won() -> void:
	await _h6_won()
	await _home()


func _h7_lost() -> void:
	await _h6_lost()
	await _home()


func _play(e: HqEdge, f: HqFacts) -> void:
	add_child(e)
	e.setup(world, f)
	e.play()
	if e is HqCaseFile:
		_last = e as HqCaseFile
		await _wait(0.3)  # until its sheets lie
		_last.complete_motion.call_deferred()  # H6 itself is another film
	await e.rested


func _home() -> void:
	var city := TitleCity.new()
	var now := world.shown()
	city.world = world
	var leaves := FileLeaves.start(_last, city)
	print("H7 starts from ", now.target, " s: ", leaves.length())
	await leaves.landed
	var row: Array[VerbSticker] = []
	var sign := NeonSign.new()
	add_child(sign)
	sign.position = Vector2(56, 34)
	for w: Array in [["OVERTHROW", VerbSticker.Fill.BLUE, -3.0, 2], ["BREACH", VerbSticker.Fill.PINK, -5.0, 0], ["SIMULATE", VerbSticker.Fill.GLITCH, 3.0, 1]]:
		var s := VerbSticker.new(w[0], w[1], 48, w[2], (w[0] as String).to_lower())
		s.outlined = false
		add_child(s)
		s.position = Vector2(70, 250.0 + 92.0 * (w[3] as int))
		s.disabled = w[0] == "BREACH"
		row.append(s)
	SlappedOn.play(row)
	await _wait(1.5)
