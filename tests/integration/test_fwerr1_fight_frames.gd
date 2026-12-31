extends GutTest
## FWERR1: frames run after each move on the four-wedge fight view without engine errors ("Parameter t is null").
## Plays the default campaign to the first four-wedge fight through GameMoves, plays cards, SENDs IT, awaiting frames after each move.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2
const FRAMES := 30
const MAX_MOVES := 400

var game: BGame = null


func before_each() -> void:
	BCampaignSession.dev_allowed = false
	game = load(SCENE).instantiate()
	game.autosave = false
	game.session_log_on = false
	add_child_autofree(game)


func test_four_wedge_fight_runs_frames_after_each_move() -> void:
	var listing: Dictionary = GameMoves.read(game)
	var new_m: Dictionary = GameMoves.find(listing, "new_campaign")
	assert_eq(String((new_m["run"] as Callable).call({"seed": SEED})), "")
	var in_fight: int = 0
	var sent: int = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in MAX_MOVES:
		listing = GameMoves.read(game)
		if listing.has("waiting"):
			await wait_frames(2)
			continue
		var scr: String = String(listing["screen"])
		var moves: Array = (listing["moves"] as Array).filter(func(m: Dictionary) -> bool:
			var id: String = String(m["id"])
			for p in ["menu", "open_", "back", "drop", "lift", "close_menu", "undo", "to_title", "new_campaign", "continue_save"]:
				if id.begins_with(p):
					return false
			return true)
		if moves.is_empty():
			moves = listing["moves"]
		var pick: Dictionary = {}
		if scr == "fight":
			in_fight += 1
			var plays: Array = moves.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("play:"))
			if not plays.is_empty() and in_fight % 4 != 0:
				pick = plays[rng.randi() % plays.size()]
			else:
				for want in ["send", "end", "continue"]:
					for m in moves:
						if String(m["id"]) == want:
							pick = m
				if not pick.is_empty() and String(pick["id"]) == "send":
					sent += 1
		elif scr == "map":
			var sites: Array = moves.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("site:"))
			pick = sites[0] if not sites.is_empty() else moves[0]
		if pick.is_empty():
			pick = moves[rng.randi() % moves.size()]
		var args: Dictionary = (GameMoves.fill_args(pick, {}) as Dictionary).get("args", {})
		(pick["run"] as Callable).call(args)
		await wait_frames(FRAMES)
		if sent >= 2:
			break
	assert_gt(sent, 0, "the bot SENT at least one fight round (fight moves %d)" % in_fight)
