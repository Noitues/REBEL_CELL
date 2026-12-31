extends SceneTree
## Headless: builds the city model of seed 7 and prints the lab plan's selection (no rendering). godot --headless --path . -s tools/look_parity/lod_probe.gd


func _initialize() -> void:
	var lab_plan: GDScript = load("res://tools/look_parity/lod_lab_plan.gd")
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var t0 := Time.get_ticks_msec()
	var m := CityModel.build(cfg, 7, cfg.city_rect)
	print("PROBE model built in %d ms prisms=%d" % [Time.get_ticks_msec() - t0, m.prisms.size()])
	lab_plan.call("probe_model", cfg, m)
	quit(0)
