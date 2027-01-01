extends SceneTree
## Records a save of the code as it is now, for `tests/fixtures/raid_b`: a campaign a bot has played until so many raids are behind it. One comes in with
## every batch that changes a rule or a number, so `test_saves_go_on.gd` opens it in all later ones.
##   godot --headless --path . -s tools/raid_b/record_save.gd -- <name of the file> [<campaign> [<raids>]]

const PLAYER := "res://tools/raid_b/campaign_player.gd"
const CITY := "res://scripts/city3d/b_city_source.gd"
const OUT := "res://tests/fixtures/raid_b/%s.json"
const TRIES := 3
const MOST_MOVES := 900


func _initialize() -> void:
	await process_frame  # both need the autoloads
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("record_save: give the file a name")
		quit(1)
		return
	var number := int(args[1]) if args.size() > 1 else 1
	var raids := int(args[2]) if args.size() > 2 else 2
	var player: RefCounted = (load(PLAYER) as GDScript).new()
	player.set("tries", TRIES)
	player.set("buys", true)
	player.call("enable")
	var gs := BCampaignSession.new_campaign(number, null, null, (load(CITY) as GDScript).call("maker"), true)
	player.set("gs", gs)
	for i in MOST_MOVES:
		if gs.c.raids.size() >= raids or gs.c.screen == BCampaignState.SCREEN_END:
			break
		var move: String = player.call("one_move")
		if move == "" or not gs.move(move)["ok"]:
			break
	if gs.c.raids.size() < raids:
		printerr("record_save: campaign %d came to %d raids only (%s)" % [number, gs.c.raids.size(), gs.c.screen])
		quit(1)
		return
	var file := FileAccess.open(OUT % args[0], FileAccess.WRITE)
	file.store_string(BCampaignSave.to_text(BCampaignSave.save(gs)))
	file.close()
	print("%s: campaign %d, %d raids, %d moves" % [args[0], number, gs.c.raids.size(), gs.inputs.size()])
	quit()
