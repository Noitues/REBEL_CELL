extends SceneTree
## How often the bot takes a site when the most health counts in the fight (`FwSeamConfigData.health_counts`) and when it does not, by class and level.
## Somebody of level N has N - 1 netruns behind them (their fights won by the dev move, the rewards and levels taken as offered); then the same street
## is played twice with the same dice, off and on, by the scripted player of `test_fwb9_street_run.gd`.
##   godot --headless --path . -s tools/fw_lab/health_counts_rates.gd -- --from=1 --to=40 --out=<file>
## One line of JSON for each street in the file: {seed, cls, lv, tier, off: [won, integrity left, full], on: [...]}.

const PILOT := "res://tests/integration/test_fwb9_street_run.gd"
const SEAM := "res://content/config/fw_seam_config.tres"
const LEVELS := 5
const MOST_MOVES := 4000
const PICKS := 3
## Where a talent goes: where there is room, else over the first ones (`TalentWheel2.placement`).
const PLACES: Array[String] = ["", "@034", "@156", "@278"]

var _pilot: GDScript
var _seams: Array[FwSeamConfigData] = []


func _initialize() -> void:
	await process_frame  # the autoloads
	_pilot = load(PILOT)
	for on: bool in [false, true]:
		var seam: FwSeamConfigData = (load(SEAM) as FwSeamConfigData).duplicate()
		seam.health_counts = on
		_seams.append(seam)
	BJumpDriver.enable()
	var told := {}
	for a in OS.get_cmdline_user_args():
		told[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var out := FileAccess.open(told["--out"], FileAccess.WRITE)
	for n in range(int(told["--from"]), int(told["--to"]) + 1):
		var first := BCampaignSession.new_campaign(n)
		for o: BOperativeState in first.c.cand:
			_career(n, o.cls, out)
	quit()


func _career(n: int, cls: String, out: FileAccess) -> void:
	var gs := BCampaignSession.new_campaign(n)
	gs.guided_first = false
	gs.move("op:" + cls)
	gs.move("start")
	for level in range(1, LEVELS + 1):
		var row := {"seed": n, "cls": cls, "lv": gs.c.crew[0].lv}
		row["off"] = _played(gs, n, _seams[0], row)
		gs.fw_seam = _seams[1]
		var same: bool = gs.full_integrity(gs.c.crew[0]) == _seams[1].integrity_scale
		gs.fw_seam = null
		row["on"] = row["off"] if same else _played(gs, n, _seams[1], row)
		out.store_line(JSON.stringify(row))
		out.flush()
		if level == LEVELS or not _past(gs):
			return


## The next street of the campaign `gs`, played by the scripted player in a copy of it.
func _played(gs: BCampaignSession, n: int, seam: FwSeamConfigData, row: Dictionary) -> Array:
	var copy := BCampaignSession.new_campaign(n)
	copy.guided_first = false
	for m: Variant in gs.inputs:
		copy.apply_input(m)
	copy.fw_seam = seam
	var d := BJumpDriver.new()
	d.gs = copy
	var left := {}
	var street: StreetState = null
	for i in MOST_MOVES:
		if copy.c.street != null:
			street = copy.c.street
			left = copy.run_health()
			row["tier"] = street.d_st
		elif street != null:
			break
		if copy.c.screen == BCampaignState.SCREEN_END:
			break
		var m: String = _reward(copy)
		if m == "":
			m = _pilot.call("next_move", d)
		if m == "":
			break
		copy.move(m)
	return [1 if street != null and street.done and not street.dead else 0, left.get("hp", 0), left.get("max", 0)]


## One more netrun behind them, and the level it gives. False when the campaign has come to an end.
func _past(gs: BCampaignSession) -> bool:
	var d := BJumpDriver.new()
	d.gs = gs
	var been := false
	for i in MOST_MOVES:
		if gs.c.street != null:
			been = true
		elif been and gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m := _reward(gs)
		if m == "":
			m = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or gs.c.screen == BCampaignState.SCREEN_END:
			return false
		gs.move(m)
	var o: BOperativeState = gs.c.crew[0]
	var had := o.lv
	for pick in PICKS:
		for place: String in PLACES:
			if o.lv == had:
				gs.move("talent:%d@%d%s" % [o.id, pick, place])
	return o.lv > had


## Takes the first card and the first implant of a reward; "": there is none to take.
func _reward(gs: BCampaignSession) -> String:
	if gs.c.screen != BCampaignState.SCREEN_REWARD:
		return ""
	var o: StreetOfferState = gs.c.offer
	if not o.card_taken and not o.cards.is_empty():
		return "card:" + o.cards[0]
	if not o.imp_taken and not o.imps.is_empty():
		return "imp:" + o.imps[0]
	return ""
