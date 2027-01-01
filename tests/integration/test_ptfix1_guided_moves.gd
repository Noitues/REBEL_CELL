extends GutTest
## PTFIX1 B2: in the guided first fight the move list names exactly what the screen lets you press at each forced step: the step's one
## card play while a card step is forced, SEND IT (and only it) while a send step is forced; the SEND IT sticker is live exactly then.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2
const MAX_MOVES := 200

var game: BGame = null


func before_each() -> void:
	BCampaignSession.dev_allowed = false
	game = load(SCENE).instantiate()
	game.autosave = false
	game.session_log_on = false
	add_child_autofree(game)


## The ids of a fight listing's moves.
func _ids(listing: Dictionary) -> Array:
	return (listing["moves"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))


func test_forced_steps_list_exactly_what_the_screen_lets_you_press() -> void:
	var listing: Dictionary = GameMoves.read(game)
	assert_eq(String(((GameMoves.find(listing, "new_campaign"))["run"] as Callable).call({"seed": SEED})), "")
	var steps_seen: Array = []
	for i in MAX_MOVES:
		listing = GameMoves.read(game)
		if listing.has("waiting"):
			await wait_frames(2)
			continue
		var fw: FwStreetAdapter = game.gs.ss.fw if game.gs.ss != null else null
		if String(listing["screen"]) == "fight" and fw != null and FwGuide.forced(fw.state, fw.content):
			await wait_frames(3)
			var st: Dictionary = FwGuide.step(fw.state, fw.content)
			var gi: int = fw.state.gi
			var ids: Array = _ids(GameMoves.read(game))
			var plays: Array = ids.filter(func(id: String) -> bool: return id.begins_with("play:"))
			var send_live: bool = ids.has("send")
			if String(st["do"]) == FwGuideData.STEP_SEND:
				assert_true(send_live, "step %d (send): SEND IT is listed" % gi)
				assert_eq(plays.size(), 0, "step %d (send): no card play is listed" % gi)
			else:
				assert_false(send_live, "step %d (card): SEND IT is not listed" % gi)
				assert_eq(plays.size(), 1, "step %d (card): exactly the step's play" % gi)
			var send_btn: Button = game.find_child("SendIt", true, false) as Button
			assert_not_null(send_btn, "the SEND IT sticker is on screen")
			if send_btn != null:
				assert_eq(not send_btn.disabled, send_live, "step %d: the sticker is live exactly when SEND IT is listed" % gi)
			steps_seen.append(gi)
			var pick: Dictionary = GameMoves.find(GameMoves.read(game), "send" if send_live else String(plays[0]))
			(pick["run"] as Callable).call({})
			await wait_frames(30)
		elif String(listing["screen"]) == "fight" and fw != null:
			break
		else:
			var moves: Array = listing["moves"]
			var pick2: Dictionary = {}
			for want in ["start", "site:B1@1"]:
				pick2 = GameMoves.find(listing, want)
				if not pick2.is_empty():
					break
			if pick2.is_empty():
				var ops: Array = moves.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("op:"))
				pick2 = ops[0] if not ops.is_empty() else moves[0]
			(pick2["run"] as Callable).call((GameMoves.fill_args(pick2, {}) as Dictionary).get("args", {}))
			await wait_frames(10)
	assert_eq(steps_seen, [0, 1, 2, 3], "the four forced steps were all checked")
