extends GutTest
## LIFE4 (tier fast): which motion groups show in the netrun street's pose and in the title's whole-city pose (designer 2026-11-24, the
## city looks alive everywhere), and that the street cars stop at the netrun section's cut (never over the runner's foreground).

var cfg: CityMotionConfigData
var _reduce_motion: bool = false


func before_all() -> void:
	cfg = CityMotionConfigData.shipped()
	_reduce_motion = Settings.reduce_motion


func after_each() -> void:
	Settings.reduce_motion = _reduce_motion


func _layers(c: CityMotionConfigData) -> CityMotionLayers:
	var layers := CityMotionLayers.new()
	add_child_autofree(layers)
	layers.setup(c, CityMotionSite.grid(), 7)
	return layers


func _off(c: CityMotionConfigData) -> CityMotionConfigData:
	var d := c.duplicate() as CityMotionConfigData  # the loaded resource is never changed
	d.netrun_traffic = false
	d.title_traffic = false
	return d


func test_the_shipped_config_brings_the_traffic_in() -> void:
	assert_true(cfg.netrun_traffic, "netrun street traffic on")
	assert_true(cfg.title_traffic, "title traffic on")


func test_whole_city_pose_keeps_the_street_and_sky_groups() -> void:
	var layers := _layers(cfg)
	layers.whole_pose = true
	for g: StringName in CityMotionLayers.WHOLE_HIDE:
		assert_true((layers.groups[g] as Node3D).visible, "%s shows in the title's whole-city pose" % g)
	var old := _layers(_off(cfg))
	old.whole_pose = true
	for g: StringName in CityMotionLayers.WHOLE_HIDE:
		assert_false((old.groups[g] as Node3D).visible, "%s hides there with the knob off (the LOOK L5 rule)" % g)
	old.whole_pose = false
	assert_true((old.groups[&"sky"] as Node3D).visible, "and comes back")


func test_netrun_view_shows_sky_cars_at_every_tier_unless_the_knob_is_off() -> void:
	Settings.reduce_motion = false
	var layers := _layers(cfg)
	layers.set_view(CityMotionLayers.View.NETRUN)
	layers.set_ortho(cfg.car_far_above * 0.5)  # the transit's own fit: a MEDIUM tier
	assert_true(layers.sky_cars_visible(), "netrun: sky cars")
	var old := _layers(_off(cfg))
	old.set_view(CityMotionLayers.View.NETRUN)
	old.set_ortho(cfg.car_far_above * 0.5)
	assert_false(old.sky_cars_visible(), "knob off: the old netrun rule (none outside the close tier)")
	Settings.reduce_motion = true
	assert_false(layers.sky_cars_visible(), "reduce motion still hides sky cars")


func test_title_sky_cars_show_at_the_title_zoom_once_the_plan_hide_is_lifted() -> void:
	Settings.reduce_motion = false
	var layers := _layers(cfg)
	layers.plan_hide_bu_per_px = 0.15  # CityViewMotion's plan-zoom rule
	layers.set_ortho(2200.0)  # the title's ortho (1.15 BU per px at 1920 wide)
	var tier: int = layers.car_tier
	assert_false(layers._car_mmis[tier].visible, "plan hide drops the sky cars at that zoom")
	layers.set_plan_hide(0.0)
	assert_true(layers._car_mmis[tier].visible, "the title bake lifts it for the cars")
	assert_false(layers._guide_mmi.visible, "the lane guide dots stay hidden")


func test_street_cars_cut_at_the_foreground_line() -> void:
	var layers := _layers(cfg)
	var line := Vector4(10.0, 20.0, 0.0, 1.0)  # frontage point (10, 20), looking toward +z
	layers.set_street_cut(line, 60.0)
	var m: ShaderMaterial = layers._street_mat
	assert_true(bool(m.get_shader_parameter(&"cut_on")), "the cut is on")
	assert_eq(m.get_shader_parameter(&"cut_line"), line)
	assert_eq(float(m.get_shader_parameter(&"cut_bu")), 60.0 * cfg.netrun_cut_scale, "the cut depth is the flatten cut times netrun_cut_scale")
	# the shader's rule is the CityZoomStreet rule (flattened_at): a point 61 BU before the line is cut, 59 is not
	assert_true(CityZoomStreet._flattened_at(line, 60.0, Vector3(10.0, 0.0, -41.0)), "61 BU in front: cut")
	assert_false(CityZoomStreet._flattened_at(line, 60.0, Vector3(10.0, 0.0, -39.0)), "59 BU in front: drawn")
	assert_false(CityZoomStreet._flattened_at(line, 60.0, Vector3(10.0, 0.0, 300.0)), "behind the line: drawn")
	layers.set_street_cut(Vector4.ZERO, 0.0)
	assert_false(bool(m.get_shader_parameter(&"cut_on")), "cleared")
	var code: String = (m.shader as Shader).code
	assert_true(code.contains("dot(p.xz - cut_line.xy, cut_line.zw) < -cut_bu"), "the shader cuts by the same dot product")
