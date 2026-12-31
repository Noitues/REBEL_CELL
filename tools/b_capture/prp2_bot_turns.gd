extends SceneTree
## PRP2 measurement (CB22): the flow bot (tests/helpers/b_flow_driver fight_move) plays every fixture fight to its end under the
## shipped fight rule or under the legacy one (`--legacy`: only pointed wedges act, once); prints each fight's outcome and turns
## and the totals. Headless: `godot --headless --path . -s res://tools/b_capture/prp2_bot_turns.gd -- [--legacy]`. A measurement
## tool, not a test; it changes nothing.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const MAX_MOVES := 600


func _init() -> void:
	var legacy: bool = OS.get_cmdline_user_args().has("--legacy")
	var C: TakeoverContent = TakeoverContent.shared()
	TakeoverResolver.register()
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	IdSort.sort_ids(keys)
	var won: int = 0
	var won_turns: int = 0
	var all_turns: int = 0
	for f in keys:
		var q := TakeoverFightRequest.from_fixture(rows[f])
		var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, C)
		if legacy:
			cfg.set("all_act", false)
			cfg.set("pointed_acts", 1)
			cfg.set("pointer_mult", 1)
		var ss := TakeoverSession.make(TakeoverSetup.new_fight(cfg, q.seed, q.deck, C), C)
		for n in MAX_MOVES:
			if ss.s.outcome != "":
				break
			if not ss.apply_move(Driver.fight_move(ss)):
				break
		print("fight %s outcome=%s turns=%d" % [String(f).get_file(), ss.s.outcome, ss.s.turn])
		all_turns += ss.s.turn
		if ss.s.outcome == "won":
			won += 1
			won_turns += ss.s.turn
	print("TOTAL fights=%d won=%d turns_in_wins=%d turns_all=%d" % [keys.size(), won, won_turns, all_turns])
	quit()
