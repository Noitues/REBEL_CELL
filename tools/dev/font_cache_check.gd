extends SceneTree
## PERF1: prints, for every style-guide face, the glyph sizes its imported font carries and how many glyphs each holds (the
## import pre-render bakes the printable set, so play generates none):  godot --headless --path . -s tools/dev/font_cache_check.gd


func _initialize() -> void:
	for path in ["res://assets/fonts/RcWax-Regular.ttf", "res://assets/fonts/PermanentMarker-Regular.ttf", "res://assets/fonts/Anton-Regular.ttf",
			"res://assets/fonts/ShareTechMono-Regular.ttf", "res://assets/fonts/IBMPlexSansCondensed-Regular.ttf",
			"res://assets/fonts/IBMPlexSansCondensed-Medium.ttf", "res://assets/fonts/CourierPrime-Regular.ttf", "res://assets/fonts/CourierPrime-Bold.ttf"]:
		var f := load(path) as FontFile
		var parts := PackedStringArray()
		for sz in f.get_size_cache_list(0):
			parts.append("%s:%d" % [str(sz), f.get_glyph_list(0, sz).size()])
		var t0 := Time.get_ticks_usec()
		f.get_string_size("QUICK brown fox 0123", HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		print("FONTCACHE %s %s shape=%.1f ms" % [path.get_file(), ", ".join(parts), (Time.get_ticks_usec() - t0) / 1000.0])
	quit(0)
