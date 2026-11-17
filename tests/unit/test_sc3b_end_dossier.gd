extends GutTest
## SC3b flow test (CP-001.1): the T11 campaign-loss dossier (HQ integrity 0; art-pass `screens_b107/loss_printout.png`,
## the folder). A campaign lost at our HQ mounts the end screen as the dossier: the CAMPAIGN SUMMARY rows come from
## the run record (losses in red), the sample log marks the crew ON SITE and the lost DECEASED, the survey photo strikes
## the lost network (every held site and our HQ) on the live map's layout, FILED and TARGET ACQUIRED are the stamps,
## the Heat line has a mark per raid, and the footer's MAIN MENU / NEW CAMPAIGN emit the end flow's signals and fit
## 1280 x 720. Another way to lose keeps the old folder.

const SCENE := "res://scenes/b/b_end.tscn"
const VIEW := Vector2(1280, 720)
## Frames to let the off-screen map lay out (bounded; headless lays out on the first).
const FRAMES_MAX := 10


func after_each() -> void:
	BView.free_buried()


func _mount(g: BCampaignSession) -> BEndScreen:
	var s := (load(SCENE) as PackedScene).instantiate() as BEndScreen
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	holder.add_child(s)
	s.setup(g)
	return s


## A campaign lost at our HQ: one site held, one taken back, a runner lost, one raid held and one overrun.
func _lost_at_hq() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(5)
	# the test stands in for the rules' end of a campaign (BCampaignRaid.after_done sets these at HQ integrity 0)
	g.c.screen = BCampaignState.SCREEN_END
	g.c.result = "lost"
	g.c.end_kind = "hq"
	g.c.hq_hp = 0
	g.c.heat = 61
	g.c.lost_ops.append("ZED")
	var held: Array[String] = []
	for st in g.c.sites:
		if String(st["id"]) == BCampaignState.HQ:
			continue
		if held.size() == 0:
			st["state"] = "claimed"
		elif held.size() == 1:
			st["state"] = "taken"
		else:
			break
		held.append(String(st["id"]))
	g.c.raids.append({"grade": BCampaignRaid.GRADE_HELD, "heat": 25, "hqDmg": 0})
	g.c.raids.append({"grade": BCampaignRaid.GRADE_OVERRUN, "heat": 50, "hqDmg": g.c.hq_max})
	return g


func _row(s: BEndScreen, caption: String) -> Array:
	for r in s.facts:
		if String(r[0]) == tr(caption):
			return r
	return []


func test_the_hq_loss_is_the_dossier() -> void:
	var g := _lost_at_hq()
	var s := _mount(g)
	assert_true(s.dossier, "HQ integrity 0: the T11 dossier")
	assert_not_null(s.photo, "the survey photo of the raid city")
	assert_null(s.slip, "the dossier has no routing slip")
	assert_eq(s.stamp.text, tr("TARGET ACQUIRED"))
	assert_eq(s.slip_stamp.text, tr("FILED"))
	# the summary from the run record
	assert_eq(String(_row(s, "SITES CLAIMED")[1]), "2", "held + taken back")
	assert_true(String(_row(s, "SITES LOST")[1]).begins_with("1"), "one taken back")
	assert_eq(String(_row(s, "RUNNERS LOST")[1]), "1")
	assert_eq(String(_row(s, "RAIDS HELD")[1]), "1")
	assert_eq(String(_row(s, "RAIDS LOST")[1]), "1")
	assert_eq(String(_row(s, "FINAL HEAT")[1]), "61")
	assert_eq(String(_row(s, "HQ INTEGRITY")[1]), "0 / %d" % g.c.hq_max)
	assert_eq(s.memo_values.size(), s.facts.size(), "one memo row per fact")
	for r in s.facts:
		var l: Label = s.memo_values[String(r[0])]
		assert_eq(l.text, String(r[1]), "memo shows %s" % r[0])
		var want: Color = s.look.red if bool(r[2]) else s.look.ink
		assert_eq(l.get_theme_color("font_color"), want, "%s in %s" % [r[0], "red" if bool(r[2]) else "ink"])
	assert_eq(s.heat_trace.marks.size(), 2, "the Heat line marks each raid")
	# the sample log
	var last: Dictionary = s.op_log.rows[s.op_log.rows.size() - 1]
	assert_eq(String(last["status"]), tr("DECEASED"), "the lost runner is DECEASED")
	assert_true(bool(last["lost"]))
	for r in s.op_log.rows.slice(0, g.c.crew.size()):
		assert_true(String(r["status"]).begins_with(tr("ON SITE (%s)").left(7)), "crew ON SITE: %s" % r["status"])
	# the photo strikes the lost network on the live map's layout
	var n: int = 0
	while not s.photo.developed() and n < FRAMES_MAX:
		await get_tree().process_frame
		n += 1
	var crossed: Dictionary = {}
	for m in s.photo.marks():
		if String(m["kind"]) == "cross":
			crossed[String(m["key"])] = true
	assert_true(crossed.has("x:_home"), "our HQ is crossed out")
	assert_eq(crossed.size(), s.photo.lost_ids().size(), "every held site and the HQ crossed: %s" % [crossed.keys()])
	# the footer
	assert_eq(s.buttons.keys().size(), 2, "MAIN MENU and NEW CAMPAIGN only")
	var view := Rect2(Vector2.ZERO, VIEW)
	for k in ["new", "close"]:
		assert_true(view.encloses((s.buttons[k] as Button).get_global_rect()), "%s inside the screen" % k)
	assert_true(view.encloses(s.photo.get_global_rect()), "the photo inside the screen")
	watch_signals(s)
	(s.buttons["new"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(s, "new_campaign", [g.c.seed + 1])
	(s.buttons["close"] as Button).pressed.emit()
	assert_signal_emitted(s, "closed")


func test_other_losses_keep_the_folder() -> void:
	var g := _lost_at_hq()
	g.c.end_kind = "cell"
	var s := _mount(g)
	assert_false(s.dossier, "no runner left: the old folder")
	assert_not_null(s.slip, "with its routing slip")
