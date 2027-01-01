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
