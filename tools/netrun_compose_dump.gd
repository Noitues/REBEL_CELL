extends SceneTree
## Netrun FASTPATH rev 2 (R1, debug): composes a NetrunKitCompose input JSON (default the E7 fixture) headless and writes
## the result in the proof's recorded form (proof_layout.json: size, bg, calls, entries; y shifted by the input's
## proof_grade_y so it overlays the proof), for placement-data diffs and the replay capture (--layout=).
##   godot --headless --path . -s tools/netrun_compose_dump.gd -- --in=<json> --out=<json>

const CONFIG_PATH := "res://content/config/city_config.tres"


func _init() -> void:
	var inp_path := "res://tests/fixtures/netrun/e7_street_input.json"
	var out_path := "user://netrun_compose.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			inp_path = a.trim_prefix("--in=")
		elif a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	var inp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(inp_path)) as Dictionary
	var cfg: CityConfig = load(CONFIG_PATH) as CityConfig
	var kit: NetrunKitDef = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	var res: Dictionary = NetrunKitCompose.make(inp, kit, cfg, int(inp.get("city_seed", 0)))
	var dy: int = int(inp.get("proof_grade_y", 0))
	var ents: Array = []
	for e: Dictionary in res["entries"]:
		ents.append(shift(e, dy))
	var cs: Array = []
	for c: Dictionary in res["calls"]:
		cs.append(shift(c, dy))
	var sz: Vector2 = res["size"]
	var out: Dictionary = {"version": 1, "generator": "NetrunKitCompose", "size": [int(sz.x), int(sz.y)],
		"bg": [14, 10, 24, 255], "downscale": [1920, 1080, "lanczos"], "calls": cs, "entries": ents,
		"missed": Array(res["missed"])}
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("NRCOMPOSE entries=%d calls=%d missed=%d -> %s" % [ents.size(), cs.size(), (res["missed"] as PackedStringArray).size(), out_path])
	quit(0)


## `d` with its y fields (y, y_bottom, y_top, the glow rect's y) moved down by `dy` (to the proof's frame).
static func shift(d: Dictionary, dy: int) -> Dictionary:
	var o: Dictionary = d.duplicate(true)
	for k: String in ["y", "y_bottom", "y_top"]:
		if o.has(k) and o[k] != null:
			o[k] = o[k] + dy
	if o.get("glow_rect", null) != null:
		var gr: Array = o["glow_rect"]
		gr[1] = int(gr[1]) + dy
	return o
