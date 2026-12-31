extends GutTest
## SC3 flow test (CP-001.1, one per screen family): the netrun room reward pages, the TERMINAL and the lost room's printout
## (BRewardScreen) on two golden campaigns (seed 2 won, seed 4 lost) shown in BGame. Every reward / TERMINAL / lost move of
## the golden is played the way a player does: a press on its card, implant tile, choice panel or SKIP selects it (the
## page sends nothing), CONTINUE / TAKE IT / GRID VIEW sends exactly that move (one input), and the session answers as the
## golden says. Along the way: each page names its kind, shows the item of the move, gives art its seams (page_shown,
## item_rects, picks_sent, reward_flights), and the deck pencil counts a picked card. Other moves go straight to the
## session.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const SAVE := "user://gut_sc3_reward.save"

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE


func after_each() -> void:
	BView.free_buried()


## Plays golden `file`; returns {kinds: kind -> pages played, shown: page_shown count, flights: entries seen, fails: []}.
func _walk(file: String) -> Dictionary:
	var g: Dictionary = Gen.read_json(GOLDEN.path_join(file))
	var raids: Array = Golden.raids_of(file)
	var gs: BCampaignSession = BCampaignSession.new_campaign(int(g["seed"]))
	game.gs = gs
	game.refresh()
	var out: Dictionary = {"kinds": {}, "shown": 0, "flights": 0, "sent": 0, "fails": []}
	var ri: int = -1
	var bi: int = 0
	var stale: bool = false
	for i in (g["moves"] as Array).size():
		var m: String = String(g["moves"][i])
		if m == "bot:brief_slots":
			gs.bot_slots(raids[ri]["slots_bot"])
			stale = true
			continue
		if m == "bot:raid_setup":
			gs.inject_raid(raids[ri]["bots"][bi]["after"])
			bi += 1
			stale = true
			continue
		var sc: String = gs.c.screen
		if sc in [BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_EVENT]:
			if stale:
				game.refresh()
				stale = false
			_page_move(i, m, out)
		else:
			var r: Dictionary = gs.move(m)
			if not bool(r["ok"]):
				out["fails"].append("move %d %s refused: %s" % [i, m, r])
				break
			stale = true
		if sc != BCampaignState.SCREEN_BRIEF and gs.c.screen == BCampaignState.SCREEN_BRIEF:
			ri += 1
			bi = 0
	return out


## The book lies in the middle, whole, and what is written on it stands on its pages.
func _book_lies(v: BRewardScreen, out: Dictionary) -> void:
	var book := v.get_node_or_null(^"Page/NotebookBook") as NotebookBook
	if book == null or not v.get_node(^"Page/LeftPage").visible:
		return
	var is_at := Rect2(book.position, book.size * book.scale)
	var wide := maxf(v.size.x, 1280.0)
	var tall := is_at.size.y > BRewardScreen.BOOK_ROOM.y - BRewardScreen.BOOK_ROOM.x  # such a one makes room for the button
	if not tall and absf(is_at.get_center().x - wide * 0.5) > 1.0 or is_at.position.x < 0.0 or is_at.end.x > wide:
		out["fails"].append("the book lies at %s" % is_at)
	var button := v.get_node_or_null(^"Page/Confirm") as Control
	if button != null and wide > 1300.0 and is_at.intersects(Rect2(button.position, button.size)):
		out["fails"].append("the book lies under the button")
	var want := book.position + (Vector2(0.0, BNotebookLook.SHIFT) - book.look.book_rect.position) * book.scale
	for page: String in ["LeftPage", "RightPage"]:
		var on := v.get_node("Page/" + page) as Control
		if on.position.distance_to(want) > 0.1 or on.scale != book.scale:
			out["fails"].append("%s has left the book" % page)


func _page_move(i: int, m: String, out: Dictionary) -> void:
	var gs: BCampaignSession = game.gs
	var v := game.view as BRewardScreen
	if v != null:
		_book_lies(v, out)
	if v == null:
		out["fails"].append("move %d %s: the %s screen is not the reward page" % [i, m, gs.c.screen])
		return
	var kind: StringName = v.kind()
	out["kinds"][kind] = int(out["kinds"].get(kind, 0)) + 1
	var n0: int = gs.inputs.size()
	if m == "reroll":
		var rr: Button = v.buttons.get("reroll")
		if rr == null or rr.disabled:
			out["fails"].append("move %d reroll: no REROLL control" % i)
			gs.move(m)
		else:
			rr.pressed.emit()
	else:
		if m != "continue":
			var item: Variant = v.items.get(m)
			if m.ends_with(":skip"):
				v.select_move(m)  # PTR1 RW11: one SKIP sticker skips what is left; the golden skips a reward at a time (the API)
			elif not (item is BaseButton):
				out["fails"].append("move %d %s (%s): no control for the pick" % [i, m, kind])
				v.select_move(m)
			else:
				(item as BaseButton).pressed.emit()
			v = game.view as BRewardScreen
			if gs.inputs.size() != n0:
				out["fails"].append("move %d %s: a press on the pick sent a move" % [i, m])
		if v.pending_moves() != PackedStringArray([m]):
			out["fails"].append("move %d %s: CONTINUE would send %s" % [i, m, v.pending_moves()])
		while v.continue_flips():  # SC5g: CONTINUE flips to the implant / unique page first; the last page sends
			v.flip_next()
			v = game.view as BRewardScreen
		var rects: Dictionary = v.item_rects()
		if m != "continue" and not m.ends_with(":skip") and not rects.has(m):
			out["fails"].append("move %d %s: no item rect" % [i, m])
		if not rects.has("deck") and kind != BRewardScreen.K_LOST:
			out["fails"].append("move %d %s: no deck landing rect" % [i, m])
		out["flights"] += v.reward_flights().size()
		var cb := func(moves: PackedStringArray, _r: Dictionary) -> void: out["sent"] += moves.size()
		v.picks_sent.connect(cb)
		var confirm: Button = v.buttons.get(m)
		if confirm == null and v.skip_mode():
			v.confirm()  # PTR1 RW11: another reward is still open, so the foot sticker reads SKIP; the golden sends this pick alone
		elif confirm == null or confirm.disabled:
			out["fails"].append("move %d %s: CONTINUE is not on" % [i, m])
			v.confirm()
		else:
			confirm.pressed.emit()
		# art's T4 asks the closed page for its flights after the last pick was applied
		var gives: bool = (m.begins_with("card:") or m.begins_with("imp:") or m.begins_with("uniq:") or m in ["implant", "upgrade2"]) \
			and not m.ends_with(":skip")
		if gives and not v.reward_flights().any(func(f: Dictionary) -> bool: return f["to"] == "deck" and f["from"] is Vector2):
			out["fails"].append("move %d %s: no deck flight after the pick was sent" % [i, m])
	if gs.inputs.size() != n0 + 1:
		out["fails"].append("move %d %s (%s): sent %d inputs; refusal: %s" % [i, m, kind, gs.inputs.size() - n0, game.refusal_text()])


func test_won_campaign_rooms_through_the_pages() -> void:
	var r: Dictionary = _walk("01_seed2_won.json")
	gut.p("seed 2: pages by kind %s, flights %d, sent %d" % [str(r["kinds"]), r["flights"], r["sent"]])
	assert_eq(r["fails"], [], "every room move had its control and sent one input")
	for k in [BRewardScreen.K_ROUTER, BRewardScreen.K_RACK_MID, BRewardScreen.K_RACK_FINAL, BRewardScreen.K_TERMINAL]:
		assert_true((r["kinds"] as Dictionary).has(k), "a %s page was played" % k)
	assert_gt(int(r["flights"]), 0, "picked rewards give art's bits their flights")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_END, "the campaign ends")


func test_lost_campaign_shows_the_printout() -> void:
	var r: Dictionary = _walk("03_seed4_won.json")  # v47 re-recorded seed 4 (now won); its lost netrun room stays
	gut.p("seed 4: pages by kind %s" % str(r["kinds"]))
	assert_eq(r["fails"], [], "every room move had its control and sent one input")
	assert_true((r["kinds"] as Dictionary).has(BRewardScreen.K_LOST), "a lost room's printout was played")


func test_page_seams_and_words() -> void:
	# a router reward of seed 2: the first card pick of the golden
	var g: Dictionary = Gen.read_json(GOLDEN.path_join("01_seed2_won.json"))
	var at: int = -1
	for i in (g["moves"] as Array).size():
		if String(g["moves"][i]).begins_with("card:"):
			at = i
			break
	var gs: BCampaignSession = Golden.replay("01_seed2_won.json", [], at)["session"]
	var seen: Array = []
	game.gs = gs
	game.refresh()
	var v := game.view as BRewardScreen
	assert_not_null(v, "the reward page is shown")
	v.page_shown.connect(func(k: StringName) -> void: seen.append(k))
	v.refresh(gs)
	await wait_physics_frames(2)
	assert_eq(seen.size(), 1, "page_shown once for the offer")
	var hint: Node = v.find_child("ConfirmHint", true, false)
	assert_null(hint, "CO2-b1 (A-210): no 'pick one' hint line; CONTINUE is just disabled")
	v.confirm()
	assert_ne(game.refusal_text(), "", "CONTINUE with nothing picked is refused in words")
	var key: String = gs.c.offer.cards[0]
	(v.items["card:" + key] as BaseButton).pressed.emit()
	v = game.view as BRewardScreen
	assert_true((v.items["card:" + key] as BRewardSticker).selected, "the pressed card is selected")
	assert_not_null(v.find_child("DeckPencil", true, false), "the deck pencil counts the picked card")
	var fl: Array[Dictionary] = v.reward_flights()
	assert_true(fl.any(func(e: Dictionary) -> bool: return e["to"] == "deck" and e["from"] is Vector2), "the card flies to the deck")
	assert_eq(v.select_move("go:1"), false, "a street move is not a pick")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
