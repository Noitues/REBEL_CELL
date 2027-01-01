extends Control
## One campaign played with the mouse alone (`MousePlayer`); see tools/playtest/play_by_mouse.py, which starts it.
##   -- --seed=1 --steps=400 --out=<folder> [--from=title|map|netrun|raid|end|...] [--helped=0.85] [--brisk=1] [--everywhere=1] [--pictures=1] [--campaigns=2] [--seam=<one of MouseSeam.ALL, or whole>] [--save=<a save to go on from>]

const DIR := "user://by_mouse"

var game := BGame.new()
var player := MousePlayer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var headless := DisplayServer.get_name() == "headless"
	if headless:  # the same places and ways, only without a picture
		Motion.force_live = true
		TitleCity.forced = true
		RunWorld.forced = true
		BCityPage.forced = true
		FirstNight.forced = true
		PracticeFlight.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(at):
		DirAccess.remove_absolute(at.path_join(f))
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	var seed := int(args.get("seed", "1"))
	var from := String(args.get("from", "title"))
	if args.has("save"):
		from = "save"
		if args.has("seam") and MouseSeam.of(String(args["seam"])).has("no_evidence"):  # its raids were fought so
			MouseSeam.no_evidence()
		DirAccess.copy_absolute(String(args["save"]), ProjectSettings.globalize_path(game.slots.path_of(1)))
	elif args.has("seam"):
		player.seam = MouseSeam.of(String(args["seam"]))
		if player.seam.has("no_evidence"):
			MouseSeam.no_evidence()
		if String(player.seam["from"]) != "title":
			from = "seam"
			_lay(MouseSeam.campaign(String(args["seam"])))
	elif from != "title":
		_put(seed, from, int(args.get("lose-boss", "0")))
	player.game = game
	player.rng.seed = seed
	player.steps_most = int(args.get("steps", "400"))
	player.campaigns = int(args.get("campaigns", "1"))
	player.everywhere = args.has("everywhere") or player.seam.has("everywhere")
	player.pictures = args.has("pictures")
	player.brisk = args.has("brisk")
	player.helped = String(args.get("helped", str(player.helped))).to_float()
	player.out = String(args.get("out", ""))
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if from != "title":
		player.first = (game.view as BTitleView).verbs[BTitleView.VERB_BREACH]
	add_child(player)
	await player.play()
	var told := {"seed": seed, "from": from, "steps": player.step, "moves": player.moves, "seconds": roundi(player.clock), "been": player.been, "back": player.back, "ends": player.ends, "answers": player.answers, "findings": player.findings}
	if player.out != "":
		var file := FileAccess.open(player.out.path_join("played.json"), FileAccess.WRITE)
		file.store_string(JSON.stringify(told, "\t"))
		file.close()
	for key: String in player.answers:
		if player.answers[key][1] > 1 and player.answers[key][1] == player.answers[key][0]:
			print("NO ANSWER %s: pressed %d times" % [key, player.answers[key][0]])
	if player.everywhere:
		print("LEFT FROM %s" % JSON.stringify(player.pages))
	print("PLAYED %s" % JSON.stringify({"steps": player.step, "moves": player.moves, "been": player.been, "ends": player.ends, "found": player.findings.size()}))
	get_tree().quit()


## A campaign its pilot has played to `where` lies in the first slot: a state to jump to (its own seed), or the first time the campaign stands on that screen.
func _put(seed: int, where: String, lose_boss: int) -> void:
	var gs: BCampaignSession
	if where in BJumpDriver.STATES:
		gs = BJumpDriver.reach(where)
	else:
		var bot := BCampaignBot.new()
		bot.enable()
		bot.lose_boss = lose_boss
		bot.gs = BCampaignSession.new_campaign(seed)
		for i in BJumpDriver.MAX_MOVES:
			if bot.gs.c.screen == where:
				break
			bot.gs.move(bot.next_move(""))
		gs = bot.gs
	assert(gs != null and gs.c.screen != BCampaignState.SCREEN_END, "no running campaign stands at %s" % where)
	_lay(gs)


func _lay(gs: BCampaignSession) -> void:
	BSaveFile.write_atomic(game.slots.path_of(1), BCampaignSave.to_text(BCampaignSave.save(gs)))
