extends GutTest
## Plan 2 N22 (ruling Q12). v2 port S10: the whole-run EASY-then-HARD walks of wheel encounters are gone (a Waves fight
## draws a lineup, not a pool normal); what stays is the guard that rules code sorts ids by text.

var _resolver: GameContext
var _cfg: CampaignConfigData


func before_all() -> void:
	_resolver = CombatFixture.resolver()
	_cfg = _resolver.config


func _start(seed: int, corp_id: StringName = &"solace") -> NetrunSession:
	var c := CampaignState.new()
	c.campaign_seed = 99
	c.corporation_id = corp_id
	c.schematics = _cfg.starting_schematics
	c.recruit(ContentRegistry.get_content(&"breaker") as ClassData, "Vex")
	return NetrunSession.start(_resolver, c, &"op_1", 1, &"t1_a", seed)


## Array.sort() on StringNames orders by interned address, not text, so it changes with what
## the process loaded earlier (the ORDER-DEPENDENT N22 failure). Rules code sorts ids with
## sort_custom on String(a) < String(b); this guards the two sites that used a bare sort().
func test_rules_code_never_sorts_ids_with_a_bare_sort() -> void:
	for path in ["res://scripts/core/grid_access.gd", "res://scripts/core/netrun_session.gd"]:
		var text := FileAccess.get_file_as_string(path)
		assert_false(text.contains("prereqs.sort()"), "%s: prereqs sorts by String" % path)
		assert_false(text.contains("elites.sort()"), "%s: elites sort by String" % path)
	var s := _start(31)
	var open := s.available_nodes()
	open.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_eq(open, [&"L1N0", &"L1N1", &"L1N2"] as Array[StringName], "text order, whatever was interned first")
