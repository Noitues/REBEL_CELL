class_name HqChestWorkshop
extends HqLeaf
## WAR CHEST, first leaf: on the left the raid upgrades we carry (or a star for each device, while the old raid is played); on the right what makes HQ
## larger, and what the city's services do for it.

## Under the first free place: what brings the next one.
const NEXT := "NEXT: A TIER 2 SITE OR A PERFECT RAID"


func title() -> String:
	return "WORKSHOP"


func lay(left: Control, right: Control) -> void:
	if gs.old_raid_out:
		_upgrades(left)
		_for_hq(right)
	else:
		_devices(left)
		_services(right)


## The raid upgrades we carry, each a patch of cloth with a stitch for every rank and what it does in a few words; the whole rule stands on
## the note under the mouse.
func _upgrades(left: Control) -> void:
	_head(left, "RAID UPGRADES", LOOK.chest_head)
	var book := RaidBoardBook.read(RaidBoardBook.PATH)
	var have := RaidBGains.carried(gs)
	var newest := gs.c.raid_b.upgrades[-1] if not have.is_empty() else ""
	for n in maxi(book.most, have.size()):
		@warning_ignore("integer_division")
		var at := LOOK.patches_at + Vector2(n % LOOK.patches_across, n / LOOK.patches_across) * LOOK.patch_step
		var id := String(have[n]["id"]) if n < have.size() else ""
		var rank := int(have[n]["rank"]) if n < have.size() else 0
		var patch := UpgradePatch.new(id, rank, book.ranks, RaidBoardView.LOOK.upgrade_color(StringName(id)), LOOK.patch_turns[n % LOOK.patch_turns.size()] if id != "" else 0.0)
		patch.position = at
		patch.quiet = id != newest
		left.add_child(patch)
		if id != "":
			UiTip.note(patch, book.upgrade_words(id, rank))
			var called := String(book.of("upgrades", id).get("name", id))
			var px := LOOK.name_px
			while px > LOOK.note_px and Palette.hand().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > LOOK.patch.x + 8.0:
				px -= 1
			_under(left, called, at, px)
			_under(left, LOOK.patch_says.get(id, ""), at + Vector2(0, LOOK.name_px * 1.2), LOOK.patch_says_px)
		elif n == have.size():
			_under(left, NEXT, at, LOOK.rule_px)


## `words` in pen under the patch at `at`, in its middle.
func _under(left: Control, words: String, at: Vector2, px: int) -> void:
	var l := _pen(left, words, at + Vector2(-12, LOOK.patch.y + 6.0), px, LOOK.patch.x + 24.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## What the city does for HQ while raid upgrades are won: each with a picture of what it changes, and bought with one press.
func _for_hq(right: Control) -> void:
	_head(right, "HQ", Vector2(LOOK.services_at.x, LOOK.chest_head.y))
	var at := LOOK.services_at
	var mends := gs.K.lv("shopHq")
	var cools := gs.K.lv("shopHeatDown")
	for it: Array in [
		["REPAIR HQ  +%d" % mends, ServiceCard.new(gs.c.hq_hp, mends, gs.c.hq_max, -1.0), "REPAIR", "shop:hq", gs.shop_why("hq", ""), gs.shop_hq_cost()],
		["DEFLECT HEAT  -%d" % cools, ServiceCard.new(gs.c.heat, cools, 0, 0.8, int(gs.raid.next_thr().get("mark", 0))), "DEFLECT", "shop:heat", gs.shop_why("heat", ""), gs.K.lv("shopHeat")],
	]:
		var card := it[1] as ServiceCard
		card.position = at
		right.add_child(card)
		var y := at.y + LOOK.service.y + LOOK.buy.y
		_pen(right, String(it[0]), Vector2(at.x, y - LOOK.name_px * 0.75), LOOK.name_px)
		_press(right, String(it[2]), String(it[3]), Vector2(LOOK.chest_buy_x - 28.0, y), it[4], int(it[5]))
		at.y += LOOK.service_row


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
		["REPAIR HQ", "%s at once" % Counted.of(gs.K.lv("shopHq"), "sector"), "REPAIR", "shop:hq", gs.shop_why("hq", ""), gs.shop_hq_cost()],
		["DEFLECT HEAT", "Heat -%d" % gs.K.lv("shopHeatDown"), "DEFLECT", "shop:heat", gs.shop_why("heat", ""), gs.K.lv("shopHeat")],
	]:
		_pen(right, String(it[0]), Vector2(LOOK.chest_head.x, y), LOOK.name_px)
		_pen(right, String(it[1]), Vector2(LOOK.chest_head.x, y + LOOK.name_px * 1.3), LOOK.rule_px)
		_press(right, String(it[2]), String(it[3]), Vector2(LOOK.chest_buy_x, y + LOOK.buy.y * 0.6), it[4], int(it[5]))
		y += LOOK.chest_row_hq
