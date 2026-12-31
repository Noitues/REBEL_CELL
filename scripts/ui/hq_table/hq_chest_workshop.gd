class_name HqChestWorkshop
extends HqLeaf
## WAR CHEST, first leaf: a star for each device on the left; on the right what makes HQ larger, and what the city's services do for it.


func title() -> String:
	return "WORKSHOP"


func lay(left: Control, right: Control) -> void:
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
	var u := gs.c.up
	_head(right, "HQ", LOOK.chest_head)
	y = LOOK.chest_top
	for it: Array in [
		["INVENTORY", "%d of %d built" % [u["inv"], gs.K.lv("buyInvMax")], "BUILD", "ws:inv", gs.ws_why("inv", ""), gs.ws_cost("inv")],
		["DEPOT", "%d of %d built" % [u["depot"], gs.K.lv("depotMax")], "BUILD", "ws:depot", gs.ws_why("depot", ""), gs.ws_cost("depot")],
		["VAULT", "%d of %d built" % [u["vault"], gs.K.lv("vaultMax")], "BUILD", "ws:vault", gs.ws_why("vault", ""), gs.ws_cost("vault")],
		["REPAIR HQ", "%d sectors at once" % gs.K.lv("shopHq"), "REPAIR", "shop:hq", gs.shop_why("hq", ""), gs.shop_hq_cost()],
		["DEFLECT HEAT", "Heat -%d" % gs.K.lv("shopHeatDown"), "DEFLECT", "shop:heat", gs.shop_why("heat", ""), gs.K.lv("shopHeat")],
	]:
		_pen(right, String(it[0]), Vector2(LOOK.chest_head.x, y), LOOK.name_px)
		_pen(right, String(it[1]), Vector2(LOOK.chest_head.x, y + LOOK.name_px * 1.3), LOOK.rule_px)
		_press(right, String(it[2]), String(it[3]), Vector2(LOOK.chest_buy_x, y + LOOK.buy.y * 0.6), it[4], int(it[5]))
		y += LOOK.chest_row_hq
