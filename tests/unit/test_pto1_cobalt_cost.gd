extends GutTest
## PTO1 (designer 2026-11-25): over-cap credits are gone from the game's street rules (only the prototype goldens keep
## them), a sticker's cost is the number alone in cobalt grease pen with no circle, and the HQ crew panel has no STASH
## door (the city map's MARKET door opens that screen).


func after_each() -> void:
	BCampaignSession.roster_rule_override = -1


func test_over_cap_pays_only_under_the_prototype_replay_flag() -> void:
	assert_false(TakeoverFightConfig.proto_replay, "the game plays without the prototype rules")
	var src := FileAccess.get_file_as_string("res://scripts/core/street_session.gd")
	assert_true(src.contains("over_cap(held) if TakeoverFightConfig.proto_replay"), "over-cap credits are gated to the goldens")
	var rw := FileAccess.get_file_as_string("res://scripts/ui/b_reward/b_reward_screen.gd")
	assert_false(rw.contains("OVER CAP"), "the hacker's log has no OVER CAP block")


func test_cost_pen_is_the_cobalt_number_alone() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var pen: BCostPen = BCostPen.attach(host, "3", Vector2(10, 10), 14.0)
	var look: DefaceLook = DefaceLook.shared()
	assert_true(look.cost_pen_color.is_equal_approx(Color8(31, 79, 191)), "cobalt 31, 79, 191")
	assert_eq(GreasePencilMark.ink_color(GreasePencilMark.Ink.COST), look.cost_pen_color)
	assert_gt(look.cost_pen_step, look.pencil_num_step, "bigger than the old digit")
	var ps: PencilSet = pen.get_node("Pencil") as PencilSet
	assert_null(ps.mark("loop"), "no circle")
	assert_eq(pen.find_children("*", "GreasePencilWord", true, false).size(), 1, "one number")


func test_hq_crew_panel_has_no_stash_door() -> void:
	BCampaignSession.roster_rule_override = 0
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	var screen := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(g)
	assert_null(screen.find_child("Door_STASH", true, false), "no STASH door")
	assert_null(screen.find_child("Door_RECRUIT", true, false), "M11HQ (HQ9): no RECRUIT door; recruiting is a netrun-complete reward")
	assert_not_null(screen.find_child("Door_ARCHIVE", true, false), "PNA1 NB2: the TALENTS door is the ARCHIVE")
	var asked: Array = []
	screen.tab_requested.connect(func(t: String) -> void: asked.append(t))
	var ev := InputEventKey.new()
	ev.keycode = KEY_S
	ev.pressed = true
	screen._unhandled_key_input(ev)
	assert_true(asked.is_empty(), "the S key opens nothing")
	BView.free_buried()
