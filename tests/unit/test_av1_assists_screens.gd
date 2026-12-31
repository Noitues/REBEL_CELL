extends GutTest
## AV1 (designer 2026-12-01): the bench assists on the FIGHT screen (BFightAssistPanel: name, class, line with riders, uses left, one button
## per target, dimmed with the reason, hover forecast = TakeoverAssist.forecast, move assist:OID@WEDGE), the implant carrier lines
## (BCarrierLine) and the raid talent panels' place. The view's own driver plays an assist in a fight.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400

var K: TakeoverContent = null


func before_all() -> void:
	K = TakeoverContent.shared()


func after_each() -> void:
	BView.free_buried()


## A campaign at its first fight with the assist2 lever on (two operatives: a runner and a bench).
func _fight_gs() -> BCampaignSession:
	var gs := TakeoverCampaign.new_campaign(SEED)
	gs.apply_levers({"assist2": 1})
	var bench: BOperativeState = null
	for n in MAX_MOVES:
		if bench == null and gs.c.crew.size() == 1:  # a bench: one more operative joins the cell before the fight starts
			bench = BOperativeState.from_digest({"id": 77, "cs": "T-77", "cls": "GUNNER", "lv": 1, "deck": []})
			gs.c.crew.append(bench)
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return gs


func _view(gs: BCampaignSession) -> Control:
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


func test_the_panel_rows_are_the_rules_and_the_words_cover_every_refusal() -> void:
	var gs: BCampaignSession = _fight_gs()
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT)
	var s: TakeoverState = gs.ss.fs.s
	var rows: Array = BFightAssistPanel.data(s)
	assert_gt(rows.size(), 0, "a bench operative offers an assist")
	for r in rows:
		var a: Dictionary = TakeoverAssist.info(s, int(r["oid"]))
		assert_eq(r["targets"], TakeoverAssist.targets(s, int(r["oid"])))
		assert_eq(r["why"], TakeoverAssist.why(s, a))
		assert_eq(r["left"], TakeoverAssist.left(s, a))
		assert_ne(String(r["line"]), "", "one short line for the class")
	for code in [TakeoverAssist.WHY_USED, TakeoverAssist.WHY_NOT_PLAY, TakeoverAssist.WHY_OVER, TakeoverAssist.WHY_NO_TARGET]:
		assert_ne(BFightAssistPanel.why_text(code), "", "worded: " + code)


func test_the_hover_forecast_is_the_result_of_the_move() -> void:
	var gs: BCampaignSession = _fight_gs()
	var s: TakeoverState = gs.ss.fs.s
	var row: Dictionary = {}
	for r in BFightAssistPanel.data(s):
		if (r["targets"] as Array).size() > 0:
			row = r
			break
	assert_false(row.is_empty(), "an assist with a target")
	var oid: int = int(row["oid"])
	var i: int = int((row["targets"] as Array)[0])
	var f: Dictionary = TakeoverAssist.forecast(s, gs.ss.fs.C, oid, i)
	var line: String = BFightAssistPanel.forecast_line(s, gs.ss.fs.C, oid, i)
	assert_ne(line, "")
	var t: TakeoverSession = TakeoverSession.make(s.copy(), gs.ss.fs.C)
	assert_true(t.assist(oid, i))
	assert_eq(TakeoverForecast.board_of(t.s), TakeoverForecast.board_of((f["state"] as TakeoverState)), "preview == result")


func test_the_fight_view_shows_the_panel_and_the_button_plays_the_assist() -> void:
	var gs: BCampaignSession = _fight_gs()
	var v: Control = _view(gs)
	var panel: BFightAssistPanel = v.find_child("AssistList", true, false) as BFightAssistPanel
	assert_not_null(panel, "the Bench assists panel is on the fight screen")
	if panel == null:
		return
	var btn: Button = null
	for b in panel.find_children("Assist_*", "Button", true, false):
		btn = b
		break
	assert_not_null(btn, "one button per target")
	var moves: Array[String] = []
	v.connect("intent", func(m: String) -> void: moves.append(m))
	btn.pressed.emit()
	assert_eq(moves.size(), 1)
	assert_true(String(moves[0]).begins_with("assist:"), moves[0])
	var s: TakeoverState = gs.ss.fs.s
	var used0: int = 0
	for k in s.as_u:
		used0 += int(s.as_u[k])
	assert_true(bool(gs.move(moves[0])["ok"]), "the session accepts the view's move")
	var used1: int = 0
	for k in gs.ss.fs.s.as_u:
		used1 += int(gs.ss.fs.s.as_u[k])
	assert_eq(used1, used0 + 1, "the move spent one use")
	v.call("refresh", gs)
	var again: BFightAssistPanel = v.find_child("AssistList", true, false) as BFightAssistPanel
	assert_not_null(again)
	if again != null:
		var spent: Label = again.find_child("AssistWhy_*", true, false) as Label
		assert_not_null(spent, "a used-up assist is dimmed with its reason")


func test_no_bench_no_panel() -> void:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_true(BFightAssistPanel.data(gs.ss.fs.s).is_empty(), "lever off: no assists, no panel")


func test_carrier_lines_name_the_carrier_only_when_carriers_are_recorded() -> void:
	var gs := TakeoverCampaign.new_campaign(2)
	gs.c.crew.append(BOperativeState.from_digest({"id": 5, "cs": "T-5", "cls": "GUNNER", "lv": 1, "deck": []}))
	gs.c.crew.append(BOperativeState.from_digest({"id": 6, "cs": "T-6", "cls": "FIXER", "lv": 1, "deck": []}))
	gs.c.imps.append("zz_test")
	assert_eq(BCarrierLine.owned(gs, "zz_test"), "" if not BCarrierLine.on(gs) else BCarrierLine.owned(gs, "zz_test"))
	gs.c.imp_own["zz_test"] = gs.c.crew[1].id
	assert_true(BCarrierLine.on(gs))
	assert_true(BCarrierLine.owned(gs, "zz_test").contains(gs.c.crew[1].cs), "the owned chip names its carrier")
	assert_true(BCarrierLine.carries(gs, gs.c.crew[1].id, func(k: String) -> String: return k).contains("zz_test"))
	assert_eq(BCarrierLine.carries(gs, gs.c.crew[0].id, func(k: String) -> String: return k), "", "the other operative carries none")
	assert_ne(BCarrierLine.offered(gs), "", "an offered implant names who would carry it")


func test_the_hq_picker_panel_stays_clear_of_the_crew_slots_at_1280() -> void:
	var gs := TakeoverCampaign.new_campaign(2)
	gs.move("op:" + gs.cr.op_classes[0])
	gs.move("op:" + gs.cr.op_classes[1])
	gs.move("start")
	gs.c.w2 = 1
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "CQB"
	(w["seg"] as Array)[0] = TalentWheel2.HOLSTER
	(gs.c.crew[0] as BOperativeState).wheel = w
	gs.c.root_dmg = [1, 3]
	gs.c.mend_q = 1
	var screen: BHqScreen = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(gs)
	for i in 4:
		await get_tree().process_frame
	var p: Control = screen.buttons.get("wheel2_pickers") as Control
	assert_not_null(p, "the picks panel stands")
	if p == null:
		return
	var pr: Rect2 = p.get_global_rect()
	var plates: Array[Rect2] = []
	for nm in ["CREW", "WORKSHOP", "BUILD", "BUILD_R", "SERVICES", "REPAIR"]:
		var f: HqTiltFrame = screen._frame_of(nm)
		if f != null:
			plates.append(f.get_global_rect())
	assert_gt(plates.size(), 0)
	for r in plates:
		assert_false(pr.intersects(r), "the picks panel %s stays off the plate %s" % [str(pr), str(r)])
	for b in screen.find_children("Crew_*", "Button", true, false):
		var r: Rect2 = (b as Control).get_global_rect()
		assert_false(pr.intersects(r), "the picks panel %s does not cover %s %s" % [str(pr), b.name, str(r)])
