extends GutTest
## N3D: the layered 3D netrun diorama sits behind CityConfig.zr_n3d_on. Designer A-222.1 (2026-11-20, "switch on 3D"):
## it ships ON, so the netrun street view builds NetrunN3dStage on the kit path. Off (a tool or a config copy), the
## street is the 2D kit stage as before. A tool may force either way (NetrunN3dStage.override_on) without touching the
## loaded config.

const VIEW := preload("res://scripts/ui/b/b_street_view.gd")


func after_each() -> void:
	NetrunN3dStage.override_on = -1


func test_shipped_config_turns_the_3d_layer_on() -> void:
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	assert_true(cfg.zr_n3d_on, "zr_n3d_on ships on (A-222.1)")
	assert_true(CityConfig.new().zr_n3d_on, "the script default is on too")
	assert_eq(NetrunN3dStage.override_on, -1, "no override outside the capture tools")
	assert_true(NetrunN3dStage.enabled(cfg), "on by the shipped config")


func test_default_view_builds_the_3d_stage_on_the_kit_path() -> void:
	var v: Node = VIEW.new()
	var kit: bool = bool(v.call("kit_on"))
	assert_eq(bool(v.call("n3d_on")), kit, "the view's 3D switch follows the shipped flag on the kit path")
	var s: GDScript = VIEW.stage_script(kit, bool(v.call("n3d_on")))
	assert_eq(s, NetrunN3dStage if kit else NetrunSectionStage, "the 3D diorama on the kit path")
	v.free()


func test_stage_choice_and_override() -> void:
	assert_eq(VIEW.stage_script(true, true), NetrunN3dStage, "kit and flag on: the diorama")
	assert_eq(VIEW.stage_script(true, false), NetrunKitStage, "flag off: the 2D kit")
	assert_eq(VIEW.stage_script(false, true), NetrunSectionStage, "no kit: the flag alone builds nothing 3D")
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	NetrunN3dStage.override_on = 0
	assert_false(NetrunN3dStage.enabled(cfg), "a tool can force it off")
	assert_true(cfg.zr_n3d_on, "the loaded config is unchanged")
	NetrunN3dStage.override_on = 1
	assert_true(NetrunN3dStage.enabled(cfg), "and on")
