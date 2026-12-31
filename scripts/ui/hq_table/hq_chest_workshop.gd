class_name HqChestWorkshop
extends HqLeaf
## WAR CHEST, first leaf: on the left the raid upgrades we carry (or a star for each device, while the old raid is played); on the right what makes HQ
## larger, and what the city's services do for it.

const NONE := "None yet. A site of tier 2 or 3 brings one, and so does a raid in which everything burns."


func title() -> String:
	return "WORKSHOP"


func lay(left: Control, right: Control) -> void:
	if gs.old_raid_out:
		_upgrades(left)
	else:
		_devices(left)
	_services(right)


## The raid upgrades we carry, each with what it does at its rank.
func _upgrades(left: Control) -> void:
	_head(left, "RAID UPGRADES", LOOK.chest_head)
	var book := RaidBoardBook.read(RaidOfCampaign.BOOK)
	var y := LOOK.chest_top
	for q in RaidBGains.carried(gs):
		var s := RaidUpgradeSticker.new(RaidBoardView.LOOK, book, q["id"], q["rank"])
		s.had = q["rank"]
		s.focus_mode = Control.FOCUS_NONE
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.position = Vector2(LOOK.chest_head.x, y)
		left.add_child(s)
		var x := LOOK.chest_head.x + LOOK.upgrade_words
		_pen(left, s.accessibility_name.to_upper(), Vector2(x, y - LOOK.name_px * 0.3), LOOK.name_px)
		_pen(left, book.upgrade_words(q["id"], q["rank"]), Vector2(x, y + LOOK.name_px), LOOK.rule_px, left.size.x - x - LOOK.page_edge)
		y += LOOK.upgrade_row
	if y == LOOK.chest_top:
		_pen(left, NONE, Vector2(LOOK.chest_head.x + LOOK.upgrade_words, y), LOOK.rule_px, left.size.x - LOOK.chest_head.x * 2.0 - LOOK.upgrade_words)
	for n in range(RaidBGains.carried(gs).size(), book.most):  # places still free
		var free := Control.new()
		free.name = "Free_%d" % n
		free.position = Vector2(LOOK.chest_head.x, LOOK.chest_top + n * LOOK.upgrade_row)
		free.size = RaidUpgradeSticker.SMALL
		free.mouse_filter = Control.MOUSE_FILTER_IGNORE
		free.draw.connect(func() -> void:
			var c: Array[Vector2] = [Vector2.ZERO, Vector2(free.size.x, 0), free.size, Vector2(0, free.size.y)]
			for i in 4:
				free.draw_dashed_line(c[i], c[(i + 1) % 4], NotebookLook.shared().grey_pen, 1.5, 5.0))
		left.add_child(free)


func _devices(left: Control) -> void:
	_head(left, "DEVICES", LOOK.chest_head)
	var y := LOOK.chest_top
	for k in gs.cr.workshop_devices:
		var done: bool = (gs.c.up["dev"] as Dictionary).has(k)
		var icon := BHqLook.icon(gs.RK, k, true, LOOK.chest_icon, NotebookPieces.PEN)
		icon.position = Vector2(LOOK.chest_head.x, y + (LOOK.chest_row_device - LOOK.chest_icon.y) * 0.5 - LOOK.chest_icon.y * 0.25)
		left.add_child(icon)
		var x := LOOK.chest_head.x + LOOK.chest_icon.x + LOOK.words_gap
		_pen(left, _device(k).to_upper(), Vector2(x, y), LOOK.name_px)
		_pen(left, "★★" if done else "★", Vector2(x, y + LOOK.name_px * 1.3), LOOK.rule_px)
		var d: BDeviceData = gs.RK.devices.get(k)
		_pickable(left, Rect2(LOOK.chest_head.x, y, LOOK.chest_buy_x - LOOK.buy.x * 0.5 - LOOK.chest_head.x, LOOK.chest_row_device - 6.0), d.text if d != null else "",
				func() -> void: pass, "Device_" + k)
		_press(left, "+1 ★", "ws:dev:" + k, Vector2(LOOK.chest_buy_x, y + LOOK.buy.y * 0.6), gs.ws_why("dev", k), gs.ws_cost("dev"))
		y += LOOK.chest_row_device


func _services(right: Control) -> void:
	var u := gs.c.up
	_head(right, "HQ", LOOK.chest_head)
	var y := LOOK.chest_top
	for it: Array in [
		["INVENTORY", "%d of %d built" % [u["inv"], gs.K.lv("buyInvMax")], "BUILD", "ws:inv", gs.ws_why("inv", ""), gs.ws_cost("inv")],
		["DEPOT", "%d of %d built" % [u["depot"], gs.K.lv("depotMax")], "BUILD", "ws:depot", gs.ws_why("depot", ""), gs.ws_cost("depot")],
		["VAULT", "%d of %d built" % [u["vault"], gs.K.lv("vaultMax")], "BUILD", "ws:vault", gs.ws_why("vault", ""), gs.ws_cost("vault")],
		["REPAIR HQ", "%d sectors at once" % gs.K.lv("shopHq"), "REPAIR", "shop:hq", gs.shop_why("hq", ""), gs.shop_hq_cost()],
		["DEFLECT HEAT", "Heat -%d" % gs.K.lv("shopHeatDown"), "DEFLECT", "shop:heat", gs.shop_why("heat", ""), gs.K.lv("shopHeat")],
	]:
		if gs.old_raid_out and BCampaignSession.WS_OLD_RAID.has(String(it[3]).trim_prefix("ws:")):
			continue
		_pen(right, String(it[0]), Vector2(LOOK.chest_head.x, y), LOOK.name_px)
		_pen(right, String(it[1]), Vector2(LOOK.chest_head.x, y + LOOK.name_px * 1.3), LOOK.rule_px)
		_press(right, String(it[2]), String(it[3]), Vector2(LOOK.chest_buy_x, y + LOOK.buy.y * 0.6), it[4], int(it[5]))
		y += LOOK.chest_row_hq
