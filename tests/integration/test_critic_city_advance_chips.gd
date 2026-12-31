extends GutTest
## Critic r2 (city_03): at the advance choice the map's beacon chips stay clear of the STAY / GO stickers (their whole
## extent, the subline too), of the STAY > GO wax arrow's band and of the SitePanel. Golden seed 2's first advance.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())


func after_each() -> void:
	BView.free_buried()


func test_chips_keep_clear_of_the_stickers_the_arrow_and_the_panel() -> void:
	var moves: Array = Gen.read_json(GOLDEN.path_join(FILE))["moves"]
	var at: int = moves.find("advance:yes")
	assert_gt(at, 0, "the golden advances")
	game.gs = Golden.replay(FILE, [], at)["session"]
	game.refresh()
	await get_tree().process_frame
	var v: Control = game.view
	var chips: Dictionary = v.get("_chip_rects")
	if chips.is_empty():
		pass_test("no city mode here: no beacon chips")
		return
	var sites: Control = v.get("_sites")
	var block: Array[Rect2] = []
	var band: Array[Rect2] = v.get("_arrow_band")
	block.append_array(band)
	for n in ["Move_advance_no", "Move_advance_yes", "SitePanel"]:
		var c: Control = v.find_child(n, true, false)
		if c != null:
			block.append(Rect2(c.global_position - sites.global_position, c.size if c is BAdvanceSticker else c.get_combined_minimum_size()))
	assert_false(block.is_empty(), "the stickers and the panel are there")
	var ids: Array = chips.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var r: Rect2 = chips[id]
		for b in block:
			assert_false(r.intersects(b), "%s's chip %s clear of %s" % [id, r, b])


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
