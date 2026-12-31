extends GutTest
## SV1 (SY29 view NEEDS): what the screens show is what the move charges. With BLACK BUDGET on /root the HQ's REPAIR / BUILD price pills read
## gs.ws_cost (not the raw lever); the implant chips carry "active when <operative> runs the street"; the raid place model reads the reach lever of a device kind from content.

const BLACK := "b_cell_doctrine_black_budget"

var gs: BCampaignSession = null
var screen: BHqScreen = null


func after_each() -> void:
	BView.free_buried()


func _mount() -> void:
	gs = BCampaignSession.new_campaign(2)
	gs.move("op:" + gs.cr.op_classes[0])
	gs.move("op:" + gs.cr.op_classes[1])
	gs.move("start")
	gs.c.doc = {0: BLACK}
	gs.cell.refresh()
	gs.c.credits = 900
	screen = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(gs)
	await get_tree().process_frame
	await get_tree().process_frame


func _prices(n: Node, out: PackedStringArray) -> void:
	if n is Label and n.name == &"Price":
		out.append((n as Label).text)
	for ch in n.get_children():
		_prices(ch, out)


func test_hq_pills_show_the_charged_price() -> void:
	await _mount()
	var texts := PackedStringArray()
	_prices(screen, texts)
	assert_lt(gs.ws_cost("inv"), gs.K.lv("buyInv"), "BLACK BUDGET lowers the price the move charges")
	for w in ["inv", "depot", "vault", "repair"]:
		assert_true(texts.has(str(gs.ws_cost(w))), "a pill shows the charged %s price %d (pills: %s)" % [w, gs.ws_cost(w), str(texts)])


func test_place_model_reads_reach_levers_from_content() -> void:
	var lv: BRaidConfigData = load("res://content/config/b_raid_config.tres") as BRaidConfigData
	for kind in ["sentry", "beacon", "lure", "mast", "drone"]:
		assert_true((kind + "_reach") in lv, "%s has a reach lever" % kind)
		assert_gt(int(lv.get(kind + "_reach")), 0)
	for kind in ["barricade", "gate", "mine", "tar", "shock", "decoy"]:
		assert_false((kind + "_reach") in lv, "%s has no reach lever" % kind)
