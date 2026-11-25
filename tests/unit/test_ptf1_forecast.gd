extends GutTest
## PTF1 (designer playtest 2026-11-24, CB14 + CB21): the hover forecast in grease pen. Idle shows nothing; a hovered wedge
## shows its own effects only (and its "#N"); SEND IT's hover shows the order, struck values and the loss / gain hatches; a
## carried sticker shows none (PTH1); a shielded wedge has a wedge-wide overlay. The numbers are TakeoverForecast's.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400


func after_each() -> void:
	BView.free_buried()


func _view() -> Control:
	var gs := BCampaignSession.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


## The keys of the forecast marks now laid (prefix "fh_" / "fs_" / "fo_").
func _fc_keys(v: Control) -> Array[String]:
	v.call("flush_pencil")
	var out: Array[String] = []
	for k in (v.get("_pen") as PencilSet).get("_used").keys():
		var key: String = String(k)
		if key.begins_with("fh_") or key.begins_with("fs_") or key.begins_with("fo_"):
			out.append(key)
	return out


func test_idle_shows_no_forecast() -> void:
	var v: Control = _view()
	v.call("set_hover", -1)
	assert_eq(_fc_keys(v).size(), 0)


func test_a_hovered_wedge_shows_only_its_own_effects() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var fc: Dictionary = v.get("fc")
	var seg: int = -1
	for e in fc["trace"]:
		if int(e["target"]) >= 0:
			seg = int(e["target"])
			break
	if seg < 0:
		pending("no wedge effect in this seed's first turn")
		return
	var want: Array[Dictionary] = DefaceMarks.hover_forecast(fc["trace"], fs.s, fc["state"], seg, fs.C)
	assert_gt(want.size(), 0)
	v.call("set_hover", seg)
	var words: int = 0
	for k in _fc_keys(v):
		assert_false(k.begins_with("fs_"), "no SEND IT marks on a wedge hover")
		if k.begins_with("fh_") and k.ends_with("_w"):
			words += 1
	assert_eq(words, want.size(), "one pen number per effect in or out of the wedge, nothing else")
	for m in want:
		assert_true(["damage", "heal", "def", "other"].has(String(m["cat"])))


func test_the_order_number_is_the_place_among_acting_wedges() -> void:
	var v: Control = _view()
	var fc: Dictionary = v.get("fc")
	var acting: Array[int] = DefaceMarks.acting_order(fc["trace"])
	for k in acting.size():
		assert_eq(DefaceMarks.order_of(fc["trace"], acting[k]), k + 1)
	var fs: TakeoverSession = v.get("fs")
	var f: Dictionary = DefaceMarks.send_forecast(fc["trace"], fs.s, fc["state"])
	assert_eq((f["order"] as Dictionary).size(), acting.size())


func test_send_it_hover_shows_order_strikes_and_hatches() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var fc: Dictionary = v.get("fc")
	var f: Dictionary = DefaceMarks.send_forecast(fc["trace"], fs.s, fc["state"])
	v.call("set_hover", -1)
	v.call("_set_send_hot", true)
	var keys: Array[String] = _fc_keys(v)
	for k in keys:
		assert_false(k.begins_with("fh_"), "no wedge-hover marks on the SEND IT hover")
	assert_eq(keys.filter(func(k: String) -> bool: return k.begins_with("fs_o")).size(), (f["order"] as Dictionary).size())
	assert_eq(keys.filter(func(k: String) -> bool: return k.begins_with("fs_x")).size(), (f["strike"] as Array).size())
	assert_eq(keys.filter(func(k: String) -> bool: return k.begins_with("fs_l")).size(), (f["lose"] as Array).size())
	assert_eq(keys.filter(func(k: String) -> bool: return k.begins_with("fs_g")).size(), (f["gain"] as Array).size())
	v.call("_set_send_hot", false)
	assert_eq(_fc_keys(v).size(), 0, "leaving SEND IT clears it")


func test_send_forecast_names_the_wedges_lost_gained_and_struck() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var t: TakeoverState = fs.s.copy()
	var ours: int = -1
	var corp: int = -1
	for i in t.segs.size():
		if t.segs[i].is_ours() and ours < 0:
			ours = i
		elif not t.segs[i].is_ours() and corp < 0:
			corp = i
	t.segs[ours].owner = TakeoverSegmentState.OWNER_CORP
	t.segs[corp].owner = TakeoverSegmentState.OWNER_US
	t.segs[corp].hp += 3
	var f: Dictionary = DefaceMarks.send_forecast([], fs.s, t)
	assert_eq(f["lose"], [ours])
	assert_eq(f["gain"], [corp])
	assert_eq((f["strike"] as Array).size(), 1)
	assert_eq(int(f["strike"][0]["to"]) - int(f["strike"][0]["from"]), 3)


func test_the_forecast_is_off_while_a_sticker_is_carried() -> void:
	var v: Control = _view()
	v.call("_set_send_hot", true)
	v.call("begin_carry", 0)
	assert_eq(_fc_keys(v).size(), 0)


func test_a_shielded_wedge_is_overlaid_wedge_wide() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	fs.s.guard[0] = 1
	v.call("_rebuild")
	assert_gt(int(v.call("shown_state").guard.get(0, 0)), 0)
	var look: DefaceLook = DefaceLook.shared()
	assert_gt(look.shield_fill.a, 0.0, "the overlay is a config colour with alpha")
