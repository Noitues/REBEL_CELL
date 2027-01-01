extends GutTest
## A whole raid of the campaign with real presses, from DEFEND over their order, the posts, the raid and its report back to the city: one that is won and
## one that is lost. How they end is set up by how much there is to burn (`FEW`, `MANY`), never left to how well the hand plays. The mouse goes only where the player's can, so a sign that is there and takes no press is found here.

const SCENE: PackedScene = preload("res://tools/raid_b/game_raid_by_hand.tscn")
## Seconds of game time a raid may take, and how much faster than for a player it goes.
const PATIENCE := 400.0
const PACE := 6.0
## Evidence of a raid that is won whatever is done in it, and of one that is lost.
const FEW := 8
const MANY := 150
## What the hand says when the game does not let it.
const NOS: Array[String] = ["DEAD CLICK", "STUCK", "NOT READY", "NOTHING TO CLICK", "NOT HOME", "REFUSED"]


var _forced := false
var _rules: RaidBGroundData


func before_all() -> void:
	_forced = BCityPage.forced
	_rules = RaidBFought.ground().rules
	Motion.force_live = true
	Engine.time_scale = PACE


func after_each() -> void:
	RaidBFought.ground().rules = _rules


func after_all() -> void:
	Motion.force_live = false
	Engine.time_scale = 1.0
	BCityPage.forced = _forced


func test_a_raid_is_won_by_hand() -> void:
	var hand := await _played({"seed": 8, "sites": 3, "raid": 1, "evidence": FEW})
	assert_true(_said(hand, "OVER: 0 of"), "all the evidence is burned")
	assert_eq(hand._game.gs.c.hq_hp, hand._game.gs.c.hq_max, "the HQ has lost nothing")


func test_a_raid_is_lost_by_hand() -> void:
	var hand := await _played({"seed": 2, "sites": 3, "raid": 1, "evidence": MANY})
	assert_false(_said(hand, "OVER: 0 of"), "they found something")
	assert_lt(hand._game.gs.c.hq_hp, hand._game.gs.c.hq_max, "and the HQ pays for it")


## Everybody is at some site and nobody at the one they come for: START is not there yet, but the next press on a person and that site leads on.
func test_with_everybody_away_the_player_still_gets_on() -> void:
	var hand := await _played({"seed": 2, "sites": 5, "raid": 2, "evidence": FEW, "away": 1})
	assert_true(_said(hand, "EVERYBODY IS AWAY"), "that is how it began")
	assert_true(_said(hand, "OVER: 0 of"))


## Everybody lives at another site, and nobody may leave it during a raid: the site they come for has nobody, and the raid is played all the same.
func test_with_everybody_tied_to_other_sites_the_raid_is_played() -> void:
	var hand := await _played({"seed": 2, "sites": 5, "raid": 2, "evidence": FEW, "tied": 1})
	assert_true(_said(hand, "NOBODY HOLDS IT"), "that is how it began")
	assert_true(_said(hand, "OVER: 0 of"))


func _played(asked: Dictionary) -> Control:
	var room := SubViewport.new()  # nothing of the test's own window lies over it
	room.size = Vector2i(1280, 720)
	add_child_autofree(room)
	var hand := SCENE.instantiate() as Control
	hand.asked.assign(asked)
	watch_signals(hand)
	room.add_child(hand)
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return get_signal_emit_count(hand, "through") > 0, PATIENCE), "it comes to its end")
	for no in NOS:
		assert_false(_said(hand, no), "never %s" % no)
	assert_true(_said(hand, "the city is the player's"))
	assert_eq(hand._game.gs.c.raid_b.raids, 1, "the campaign has counted it")
	return hand


static func _said(hand: Control, what: String) -> bool:
	return Array(hand.lines).any(func(line: String) -> bool: return line.begins_with(what))
