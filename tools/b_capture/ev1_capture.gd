extends Node
## EV1 capture (C8 on screen, one sheet): a data event page (a price, a why-not row, a choose list), a reward page with mixed rarities and the
## map's site card with the unique-offer line. Capture-only state (the levers, the offer, the credits are set directly). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ev1_capture.tscn -- --out=<dir>`. Writes ev1_<n>.png, sheet.png.

const CELL := Vector2i(640, 360)
const PAD := 10
const LABEL_H := 30
const SETTLE := 10
const CITY_WAIT_CAP := 1800
const LEVERS := {"rarity5Rule": 1, "eventData": 1, "eventNew": 1}
const BIG_DECK := 8

var out_dir: String = "user://ev1_capture"
var _words: Array[String] = []
var _imgs: Array[Image] = []
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(words: String) -> void:
	await _frames(SETTLE)
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("ev1_%d.png" % _imgs.size()))
	_imgs.append(img)
	_words.append(words)
	print("ev1: ", words)


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		var built: bool = true
		if v != null and v.has_method("city_built"):
			built = bool(v.call("city_built"))
		var nc: NeonCity = v.get_node_or_null("CityBackdrop") as NeonCity if v != null else null
		if nc != null:
			built = nc.view3d == null or nc.view3d.built()
		if built:
			await _frames(40)
			return
		await get_tree().process_frame


func _reach(pred: Callable, state: String) -> BCampaignSession:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	d.gs.apply_levers(LEVERS)
	for n in BJumpDriver.MAX_MOVES:
		if bool(pred.call(d)):
			return d.gs
		var m: String = d.next_move(state)
		if m == "" or not bool(d.gs.move(m)["ok"]):
			print("ev1: pilot stuck at ", d.gs.c.screen, " move '", m, "'")
			return null
	return null


func _show(g: BCampaignSession) -> void:
	game.visible = true
	game.gs = g
	game.refresh()


## Cards of the runner's pool, one per rarity, in order common / uncommon / rare / unique.
func _mixed(gs: BCampaignSession) -> Array[String]:
	var want: Array[String] = ["common", "uncommon", "rare", "unique"]
	var out: Array[String] = []
	var ids: Array = gs.K.cards.keys()
	IdSort.sort_ids(ids)
	for r in want:
		for id in ids:
			var d: BCardData = gs.K.card(String(id))
			if d != null and (d.rarity5 if d.rarity5 != "" else d.rarity).to_lower() == r and not out.has(String(id)):
				out.append(String(id))
				break
	return out


func _run() -> void:
	game.visible = false
	var g: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.gs.c.screen == BCampaignState.SCREEN_REWARD and d.gs.c.offer != null \
		and d.gs.c.offer.kind != StreetOfferState.K_LOST and d.gs.c.street != null, BJumpDriver.NETRUN_BOSS)
	if g != null:
		# 1 the reward page with mixed rarities
		g.c.offer.cards = PackedStringArray(_mixed(g))
		_show(g)
		await _frames(60)
		await _shot("1  reward page: each card's rarity (tag + ring): common, uncommon, rare, unique")
		# 2 a data event: a price, a why-not, the options
		var o := StreetOfferState.new()
		o.kind = StreetOfferState.K_EVENT
		o.ev = "EV_BLACK_MARKET"
		o.ev_new = true
		g.c.offer = o
		g.c.screen = BCampaignState.SCREEN_EVENT
		g.c.credits = 5
		g.c.street.unb_credits = 0
		var op: BOperativeState = g.ss.runner()
		while op.deck.size() <= BIG_DECK:
			op.deck.append(TakeoverCardState.make(900 + op.deck.size(), op.deck[0].k, 0))
		_show(g)
		await _frames(40)
		await _shot("2  data event: BUY is dimmed (not enough credits, the reason on the row), SELL and MOVE ON are open")
		# 3 the choose list
		(game.view as BRewardScreen).event_page().open_choice("sell")
		await _frames(20)
		await _shot("3  the same event: SELL opened, its card list (one press on a card sells it)")
		# 4 an UNKNOWN event shows only the price
		o.ev = "EV_CRATE"
		g.c.credits = 30
		_show(g)
		await _frames(40)
		await _shot("4  an UNKNOWN event: only the price, no effect")
	# 5 the site card with the unique-offer line
	var gm: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.HQ_READY), BJumpDriver.HQ_READY)
	if gm != null:
		_show(gm)
		await _wait_city()
		var mv: Control = game.view
		var t3: String = ""
		for s in gm.c.sites:
			if int(s["tier"]) == 3 and String(s["id"]) != "HQ":
				t3 = String(s["id"])
				break
		if mv != null and t3 != "":
			mv.call("_hover_to", t3)
			await _frames(30)
			await _shot("5  map site card of a tier 3 site (%s): the unique card line" % t3)
	var sheet: Image = await _make_sheet()
	sheet.save_png(out_dir.path_join("sheet.png"))
	print("ev1: sheet done")
	get_tree().quit(0)


func _make_sheet() -> Image:
	var cols: int = 2
	var rows: int = int(ceil(float(_imgs.size()) / float(cols)))
	var w: int = PAD + (CELL.x + PAD) * cols
	var h: int = (LABEL_H + CELL.y + PAD) * rows + PAD
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0b0b10"))
	var lab_vp := SubViewport.new()
	lab_vp.size = Vector2i(w, h)
	lab_vp.transparent_bg = true
	lab_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lab_vp)
	for i in _imgs.size():
		var x: int = PAD + (i % cols) * (CELL.x + PAD)
		var y: int = PAD + (i / cols) * (LABEL_H + CELL.y + PAD)
		var l := Label.new()
		l.text = _words[i]
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color("#D4FF00"))
		l.position = Vector2(x, y)
		lab_vp.add_child(l)
		var im: Image = _imgs[i].duplicate()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(x, y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
