extends SceneTree
## Records `tests/fixtures/saves/before_card_changes.json`: a campaign in the middle of a four-wedge fight with one of the changed powers in play, which has
## met an elite on its first street. It was made by the code from before FwCardChangesData; made again by today's it would be a save of today.
## godot --headless --path . -s tools/fw_lab/before_changes_save.gd -- <file>

const DRIVER := "res://tests/helpers/b_flow_driver.gd"
const POWERS: Array[String] = ["AMPLIFIER", "CAPACITOR", "CARRIER", "DEADLINE", "DEEPSCAN", "INCUBATE", "MOMENTUM", "SIDEEFFECT"]
const SEEDS := 200
const MOST_MOVES := 1500


func _initialize() -> void:
	await process_frame
	var driver: GDScript = load(DRIVER)
	for n in range(1, SEEDS + 1):
		var gs := BCampaignSession.new_campaign(n)
		var elite := false
		for i in MOST_MOVES:
			var m: String = driver.next_move(gs)
			if m == "" or gs.c.screen == BCampaignState.SCREEN_END:
				break
			if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.ss.fw != null:
				var s := gs.ss.fw.state
				elite = elite or gs.streets_started == 1 and gs.ss.fw.integ_start > 0 and gs.c.street.node(gs.c.street.cur).is_elite()
				for h in s.hand.size():
					if POWERS.has(s.hand[h]) and FwPlay.cost_of(s, gs.ss.fw.content, s.hand[h]) <= s.energy:
						m = FwStreetAdapter.play_move(h, FwStreetAdapter.NO_SLOT)
				if elite and s.turn > 1 and POWERS.any(func(k: String) -> bool: return s.powers.has(k)):
					var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
					f.store_string(BCampaignSave.to_text(BCampaignSave.save(gs)))
					print("campaign %d, %d moves, %s" % [n, gs.inputs.size(), s.powers])
					quit()
					return
			gs.move(m)
	print("none found")
	quit()
