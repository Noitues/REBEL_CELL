extends GutTest
## FWB2: the forecast equals the result. The forecast (SEND IT on a copy) gives the board and the event list that the real SEND IT gives,
## on every golden turn and on seeded random fights (random decks, enemies, modes and plays), and it leaves the fight untouched.
## A seeded replay of a random fight gives the same end state.

const GOLDEN := "res://tools/proto_web/export_fourwedge/golden/"
const RANDOM_FIGHTS: int = 24
const MAX_TURNS: int = 14
const DECK_SIZE: int = 12
const MAX_PLAYS: int = 6
## Odds, out of this many, that the random player stops planning after a play.
const STOP_ODDS: int = 5

var _content: FwContent = null


func before_all() -> void:
	_content = FwContent.shared()


func test_forecast_equals_result_on_every_golden_turn() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + "index.json"))
	var bad: Array[String] = []
	var turns: int = 0
	for row in index["fights"]:
		var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + String(row["file"])))
		var deck := PackedStringArray()
		for k in f["deck"]:
			deck.append(String(k))
		var s: FwState = FwFight.new_fight(_content, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]))
		for step in f["steps"]:
			if step.has("play"):
				FwPlay.play(s, _content, int(step["play"][0]), int(step["play"][1]))
				continue
			var verdict: String = _forecast_vs_result(s)
			turns += 1
			if verdict != "":
				bad.append("%s turn %d: %s" % [row["file"], s.turn, verdict])
				break
	assert_eq(bad, [], "forecast differs from the result")
	assert_gt(turns, 100, "golden SEND IT steps checked")


func test_forecast_equals_result_on_random_fights() -> void:
	var enemies: Array = _content.enemies.keys().filter(func(e: Variant) -> bool: return not ((_content.enemies[e] as FwEnemyData).guide or (_content.enemies[e] as FwEnemyData).boss != ""))   # v25: the guided wheel forces its moves
	enemies.sort()
	var cards: Array = _content.cards.keys()
	cards.sort()
	var modes: Array[String] = ["", FwState.MODE_CORE, FwState.MODE_BLOCK]
	var bad: Array[String] = []
	var turns: int = 0
	var played: int = 0
	for n in range(RANDOM_FIGHTS):
		var pick: FwRng = FwRng.seeded(n + 1, _content.cfg)
		var deck := PackedStringArray()
		for q in range(DECK_SIZE):
			deck.append(String(cards[pick.next_int(cards.size())]))
		var enemy: String = String(enemies[pick.next_int(enemies.size())])
		var mode: String = modes[pick.next_int(modes.size())]
		var s: FwState = FwFight.new_fight(_content, enemy, n + 1, "virus", deck, mode)
		var r: Dictionary = _play_out(s, pick, bad, "fight %d (%s %s)" % [n, enemy, mode])
		turns += int(r["turns"])
		played += int(r["plays"])
	assert_eq(bad, [], "forecast differs from the result")
	assert_gt(turns, 100, "random turns checked")
	assert_gt(played, 100, "random card plays made")


func test_a_seeded_random_fight_replays_to_the_same_end_state() -> void:
	var digests: Array = []
	for pass_n in range(2):
		var pick: FwRng = FwRng.seeded(99, _content.cfg)
		var cards: Array = _content.cards.keys()
		cards.sort()
		var deck := PackedStringArray()
		for q in range(DECK_SIZE):
			deck.append(String(cards[pick.next_int(cards.size())]))
		var s: FwState = FwFight.new_fight(_content, "sepsis", 5, "virus", deck, FwState.MODE_CORE)
		_play_out(s, pick, [], "replay")
		digests.append(JSON.stringify(FwFight.digest(s)))
	assert_eq(digests[0], digests[1])


## Plays a fight with a seeded random policy, checking the forecast before every SEND IT. Differences go into `bad`.
func _play_out(s: FwState, pick: FwRng, bad: Array[String], tag: String) -> Dictionary:
	var turns: int = 0
	var plays: int = 0
	while s.outcome == "" and turns < MAX_TURNS:
		for q in range(MAX_PLAYS):
			var moves: Array = FwPlay.moves(s, _content)
			if moves.is_empty():
				break
			var m: Dictionary = moves[pick.next_int(moves.size())]
			if not FwPlay.play(s, _content, int(m["h"]), int(m["i"])):
				bad.append("%s: a listed move was refused" % tag)
				return {"turns": turns, "plays": plays}
			plays += 1
			if s.outcome != "" or pick.next_int(STOP_ODDS) == 0:
				break
		if s.outcome != "":
			break
		var verdict: String = _forecast_vs_result(s)
		turns += 1
		if verdict != "":
			bad.append("%s turn %d: %s" % [tag, s.turn, verdict])
			return {"turns": turns, "plays": plays}
	return {"turns": turns, "plays": plays}


## Forecasts SEND IT on `s`, then does it for real (and the wheel turns): "" when board and events are the same and the forecast left `s` alone.
func _forecast_vs_result(s: FwState) -> String:
	var before: String = JSON.stringify(FwFight.digest(s))
	var fc: Dictionary = FwResolver.forecast(s, _content)
	if JSON.stringify(FwFight.digest(s)) != before:
		return "the forecast changed the fight"
	var real: Dictionary = FwResolver.end_turn(s, _content)
	if JSON.stringify(fc["board"]) != JSON.stringify(real["board"]):
		return "board differs: forecast %s real %s" % [JSON.stringify(fc["board"]), JSON.stringify(real["board"])]
	if JSON.stringify(fc["events"]) != JSON.stringify(real["events"]):
		return "events differ"
	return ""
