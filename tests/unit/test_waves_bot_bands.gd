extends GutTest
## S3 bot bands (GDD 2.10), full tier (about 15 minutes: the search is slow). The sim measured HP lost per T1 fight with
## the 14-card deck that still had Hold (greedy: Router 9.7 %, Elite 16.4 %, final Rack 25.8 % of run HP; novice Router
## 23.4 %); the shipped 13-card deck has no Hold (about x0.8). The RNGs differ, so the check is a distribution over
## seeded fights with a stated tolerance, not exact values:
##   Router (1 fight in 3 has the Adjuster) 60 fights: 4 % .. 11 %   (sim 9.7 %, x0.8 = 7.8 %; sd 8 % -> se 1 %)
##   Elite (Adjuster) 20 fights: 8 % .. 21 %                          (sim 16.4 %, x0.8 = 13.1 %; sd 17 % -> se 4 %)
##   Rack (Adjuster) 20 fights: 15 % .. 34 %                          (sim 25.8 %; sd 23 % -> se 5 %)
##   novice Router 60 fights: 14 % .. 30 %                            (sim 23.4 %, band Bad 12-25 %)
##   ordering: novice > greedy by 5 points; lookahead (3 fights) no worse than greedy on the same seeds + 2 pips (measured over 42 fights: 6.9 % vs 7.4 %).
## Measured at the ported commit with 200 / 100 / 100 fights: tools/waves_bot_measure.gd, reported in the S3 hand-back.

const ROUTER_FIGHTS := 60
const BIG_FIGHTS := 20
const LOOK_FIGHTS := 3

var _rules: WavesRules
var _router_greedy: float = -1.0


func before_all() -> void:
	_rules = WavesRules.load_default()


## Mean HP lost as a share of run HP over `n` seeded fights.
func _pct(policy: WavesBot.Policy, node: StringName, adj_every: int, n: int) -> float:
	var run := WavesBotRunner.make(_rules, policy, node)
	run.adjuster_every = adj_every
	return 100.0 * WavesBotRunner.mean_lost(run.run(WavesBotRunner.seed_range(1, n))) / _rules.class_data.run_hp


## The greedy Router mean, played once per script run.
func _greedy_router() -> float:
	if _router_greedy < 0.0:
		_router_greedy = _pct(WavesBot.Policy.GREEDY, &"router", 3, ROUTER_FIGHTS)
	return _router_greedy


func test_greedy_router_band() -> void:
	_router_greedy = _greedy_router()
	gut.p("greedy Router %.2f %%" % _router_greedy)
	assert_between(_router_greedy, 4.0, 11.0, "greedy Router HP loss")


func test_greedy_elite_band() -> void:
	var p := _pct(WavesBot.Policy.GREEDY, &"elite", 1, BIG_FIGHTS)
	gut.p("greedy Elite %.2f %%" % p)
	assert_between(p, 8.0, 21.0, "greedy Elite HP loss")


func test_greedy_rack_band() -> void:
	var p := _pct(WavesBot.Policy.GREEDY, &"rack", 1, BIG_FIGHTS)
	gut.p("greedy Rack %.2f %%" % p)
	assert_between(p, 15.0, 34.0, "greedy Rack HP loss")


func test_novice_band_and_ordering() -> void:
	var nov := _pct(WavesBot.Policy.NOVICE, &"router", 3, ROUTER_FIGHTS)
	gut.p("novice Router %.2f %%" % nov)
	assert_between(nov, 14.0, 30.0, "novice Router HP loss")
	var gr := _greedy_router()
	assert_gt(nov, gr + 5.0, "novice loses clearly more than greedy")


func test_lookahead_is_not_worse_than_greedy() -> void:
	var look := _pct(WavesBot.Policy.LOOKAHEAD, &"router", 3, LOOK_FIGHTS)
	var gr := _pct(WavesBot.Policy.GREEDY, &"router", 3, LOOK_FIGHTS)
	gut.p("Router seeds 1..%d: lookahead %.2f %% greedy %.2f %%" % [LOOK_FIGHTS, look, gr])
	assert_lte(look, gr + 200.0 / _rules.class_data.run_hp, "lookahead no worse than greedy + 2 pips on the same seeds")
