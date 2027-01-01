extends Control
## Lab for HQ as a table of notebooks (docs/storyboards/HQ_TABLE.md): a campaign on the map, the table over it, one book opened and put back.
##   bash tools/cloud/render.sh out.avi 30 res://tools/hq_table/hq_table_lab.tscn -- [--book=0..3, -1: none] [--leaf=0..2] [--crew=CLASS,CLASS] [--open: one person] [--stay]

const SEED := 2
const READ_S := 1.4

var table: HqTable


func _ready() -> void:
	var place := 1
	var stay := false
	var leaf := 0
	var crew := ""
	var open := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--book="):
			place = int(a.trim_prefix("--book="))
		if a.begins_with("--leaf="):
			leaf = int(a.trim_prefix("--leaf="))
		open = open or a == "--open"
		if a.begins_with("--crew="):
			crew = a.trim_prefix("--crew=")
		stay = stay or a == "--stay"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var g := BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	var d := BJumpDriver.new()
	BJumpDriver.enable()
	d.gs = g
	while g.c.screen != BCampaignState.SCREEN_MAP:
		g.move(d.next_move(BJumpDriver.HQ_READY))
	g.c.doc = {0: "b_cell_doctrine_discipline", 1: "b_cell_doctrine_ghost", 2: "b_cell_doctrine_hardline", 3: "b_cell_doctrine_leak"}
	g.c.hq_hp -= 2
	g.c.root_dmg = [3, 12] as Array[int]
	g.c.doc_runs = 5
	g.c.credits = 200
	g.c.levels = 1
	for i in range(1, 4):
		g.c.sites[i]["state"] = "claimed"
	g.c.safety_net = false
	var used := {}
	for cls in crew.split(",", false):
		var o := g.add_op(cls, g.roll_op(cls, used, g.c.crew.size() + 40))
		o.keep = [{"k": g.c.crew[0].starters[0], "st": 3}]
	g.cell_step()
	table = HqTable.new()
	add_child(table)
	table.setup(g)
	table.intent.connect(func(m: String) -> void: table.show_result(m, g.move(m)))
	await _wait(READ_S)
	print("TABLE from frame %d" % Engine.get_process_frames())
	if place < 0:
		get_tree().quit()
		return
	table.pick(place)
	while table.moving():
		await get_tree().process_frame
	if table.page is HqLeavesPage:
		if place == HqTable.CHEST:
			((table.page as HqLeavesPage).leaves[2] as HqChestArmory).index = 0
		(table.page as HqLeavesPage).turn(leaf)
		if open:
			(table.page as HqRosterPage).roster.open_op(g.c.crew[0].id)
		await _wait(READ_S)
		g.c.credits -= 18
		table.refresh()
	await _wait(READ_S)
	if not stay:
		table.put_back()
		await _wait(READ_S)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
