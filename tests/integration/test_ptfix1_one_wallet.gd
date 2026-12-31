extends GutTest
## PTFIX1 B4: the Breach keeps ONE campaign credit wallet. On every non-raid screen the top bar's CREDITS chip, the workshop's MARKET door
## and the session's credits are one number. A seeded walk over the game's own moves (fights lost and won, the HQ, the market) checks it after every move.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2
const MAX_MOVES := 400
const FRAMES := 6

var game: BGame = null


func before_each() -> void:
	BCampaignSession.dev_allowed = false
	game = load(SCENE).instantiate()
	game.autosave = false
	game.session_log_on = false
	add_child_autofree(game)


## The CREDITS chip's value on the top bar ("" when the bar shows none).
func _bar_credits() -> String:
	for it in game.hud.stats.items:
		if String(it[0]) == "CREDITS":
			return String(it[1])
	return ""


func test_the_hud_and_the_market_read_the_one_wallet_on_every_screen() -> void:
	var listing: Dictionary = GameMoves.read(game)
	assert_eq(String(((GameMoves.find(listing, "new_campaign"))["run"] as Callable).call({"seed": SEED})), "")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var checked: int = 0
	var screens: Dictionary = {}
	for i in MAX_MOVES:
		await wait_frames(FRAMES)
		listing = GameMoves.read(game)
		if listing.has("waiting"):
			continue
		var c: BCampaignState = game.gs.c
		if c.screen != BCampaignState.SCREEN_END and c.screen != BCampaignState.SCREEN_RAID:
			assert_eq(_bar_credits(), str(c.credits), "move %d, screen %s: the top bar reads the campaign's credits" % [i, c.screen])
			var door: Node = game.find_child("Door_MARKET", true, false)
			if door is Button:
				assert_true((door as Button).text.contains(str(c.credits)), "move %d: the MARKET door reads %d (%s)" % [i, c.credits, (door as Button).text])
			checked += 1
			screens[String(c.screen)] = true
		var moves: Array = (listing["moves"] as Array).filter(func(m: Dictionary) -> bool:
			var id: String = String(m["id"])
			for p in ["menu", "close_menu", "to_title", "new_campaign", "continue_save", "undo", "skip"]:
				if id.begins_with(p):
					return false
			return true)
		if moves.is_empty():
			break
		if String(listing["screen"]) == "hq" and not screens.has("hq_ids"):
			screens["hq_ids"] = true
			gut.p("hq ids " + str(moves.map(func(m: Dictionary) -> String: return String(m["id"]))))
		var hq: Array = moves.filter(func(m: Dictionary) -> bool: return String(m["id"]) == "open_hq" or String(m["id"]).begins_with("tab"))
		var pick: Dictionary = hq[rng.randi() % hq.size()] if not hq.is_empty() and rng.randi() % 2 == 0 else moves[rng.randi() % moves.size()]
		var args: Dictionary = (GameMoves.fill_args(pick, {}) as Dictionary).get("args", {})
		(pick["run"] as Callable).call(args)
	gut.p("checked %d states over screens %s" % [checked, str(screens.keys())])
	assert_gt(checked, 20, "the walk checked states")
