extends GutTest
## N3D merge into port-campaign-b (build 2026-11-19): the layered 3D netrun diorama sits behind CityConfig.zr_n3d_on, which
## ships OFF. Off, the street view never builds the 3D layer (NetrunN3dStage and its NetrunLayerStack): the netrun street
## is the 2D kit stage as before. A tool may force it on (NetrunN3dStage.override_on) without touching the loaded config.

const VIEW := preload("res://scripts/ui/b/b_street_view.gd")


func after_each() -> void:
	NetrunN3dStage.override_on = -1


func test_shipped_config_keeps_the_3d_layer_off() -> void:
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	assert_false(cfg.zr_n3d_on, "zr_n3d_on ships off")
	assert_false(CityConfig.new().zr_n3d_on, "the script default is off too")
	assert_eq(NetrunN3dStage.override_on, -1, "no override outside the capture tools")
	assert_false(NetrunN3dStage.enabled(cfg), "off by the shipped config")


func test_default_view_never_builds_the_3d_stage() -> void:
	var v: Node = VIEW.new()
	assert_false(bool(v.call("n3d_on")), "the view's 3D switch is off with the shipped config")
	var kit: bool = bool(v.call("kit_on"))
	var s: GDScript = VIEW.stage_script(kit, bool(v.call("n3d_on")))
	assert_ne(s, NetrunN3dStage, "the view builds no 3D diorama stage")
	assert_eq(s, NetrunKitStage if kit else NetrunSectionStage, "the 2D stage as before")
	v.free()


func test_stage_choice_and_override() -> void:
	assert_eq(VIEW.stage_script(true, true), NetrunN3dStage, "kit and flag on: the diorama")
	assert_eq(VIEW.stage_script(true, false), NetrunKitStage, "flag off: the 2D kit")
	assert_eq(VIEW.stage_script(false, true), NetrunSectionStage, "no kit: the flag alone builds nothing 3D")
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	NetrunN3dStage.override_on = 1
	assert_true(NetrunN3dStage.enabled(cfg), "a capture tool can force it on")
	assert_false(cfg.zr_n3d_on, "the loaded config is unchanged")
	NetrunN3dStage.override_on = 0
	assert_false(NetrunN3dStage.enabled(cfg), "and off")
