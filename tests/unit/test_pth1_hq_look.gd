extends GutTest
## PTH1 (designer 2026-11-25, HQ look): the city services are stickers with a red pen price and a pen checkmark when
## done, the DOSSIER lists every kind of content from the data (sorted by id), the code rain's knobs reach the shader.

const SCENE := "res://scenes/b/b_hq.tscn"


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	g.c.credits = 9999
	g.c.safety_net = false
	return g


func test_city_services_are_stickers_with_pen_price_or_check() -> void:
	var g := _session()
	var screen := (load(SCENE) as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(g)
	var heat: Control = screen.find_child("Service_heat", true, false) as Control
	assert_not_null(heat.find_child("Sticker", true, false), "a service is a sticker, not a text row")
	assert_null(heat.find_child("Pill", true, false), "no price pill")
	var pen: Control = heat.find_child("ServicePen", true, false) as Control
	assert_not_null(pen.find_child(BCostPen.NODE_NAME, true, false), "its price is pen beside it")
	var net: Control = screen.find_child("Service_net", true, false) as Control
	assert_null(net.find_child("ServiceReady", true, false), "not ready yet: no check")
	g.c.safety_net = true
	screen.refresh()
	net = screen.find_child("Service_net", true, false) as Control
	assert_not_null(net.find_child("ServiceReady", true, false), "READY is a pen checkmark")
	BView.free_buried()


func test_dossier_lists_every_kind_from_the_data() -> void:
	var g := _session()
	var d := BDossierScreen.new()
	add_child_autofree(d)
	d.setup(g)
	for k in BDossierScreen.KINDS:
		assert_gt(d.entries(k).size(), 0, "%s has entries" % k)
	assert_eq(d.entries(BDossierScreen.KIND_WEAPONS).size(), g.RK.weapons.size(), "every weapon")
	assert_eq(d.entries(BDossierScreen.KIND_TALENTS).size(), g.RK.talents.size() + _kit_only(g), "every talent (M11HQ: plus the wheel-kit talents no raid file carries)")
	assert_eq(d.entries(BDossierScreen.KIND_IMPLANTS).size(), g.K.implants.size(), "every implant")
	assert_eq(d.entries(BDossierScreen.KIND_OPERATIVES).size(), g.K.classes.size(), "classes")
	assert_eq(d.entries(BDossierScreen.KIND_TRAITS).size(), g.RK.traits.size(), "traits")
	assert_eq(d.entries(BDossierScreen.KIND_WEAPONS), d.entries(BDossierScreen.KIND_WEAPONS), "a pure read")
	assert_true(d.show_kind(BDossierScreen.KIND_STICKERS))
	assert_false(d.show_kind("nope"))
	assert_eq(d.kind, BDossierScreen.KIND_STICKERS)
	assert_not_null(d.find_child("Entry_0", true, false), "the book is laid with its first entry")
	BView.free_buried()


func test_rain_knobs_reach_the_shader() -> void:
	var look := HqPlatterLook.shared()
	var names: Array[String] = []
	for u in HqPlatter.SHADER.get_shader_uniform_list():
		names.append(String(u["name"]))
	for k in look.shader_params():
		assert_true(names.has(String(k)), "the look's %s is a shader uniform" % k)
	assert_true(look.shader_params().has("rain_speed_max"))


func _kit_only(g: BCampaignSession) -> int:
	var have: Dictionary = {}
	for id in g.RK.talents:
		have[PerkArt.key_of(String(id))] = true
	var n: int = 0
	for key in TalentWheelLook.talents():
		if not have.has(key):
			n += 1
	return n
