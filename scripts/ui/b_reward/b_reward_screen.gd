class_name BRewardScreen
extends BView
## SC3 (B-107 plates `netrun_reward_a` .. `_d_final`, `loss_printout`; art NOTES "Plates added 2026-11-17"; v49-1 / v50
## rewards): the page a netrun room leaves over the street (BGame keeps the street under it, art lane B T4).
## One frame for every room: the run HUD (runner, run health, credits unbanked / banking, Heat), the crumb (site, tier,
## room, layer), the result sticker, lime terminal glass panels, the DECK pile, CONTINUE (Space). The variants, read from the
## session (StreetSession): ROUTER win (card pick 1 of 3 or SKIP, REROLL, the over-cap credits panel), ELITE win (a richer
## card pick, the implant pick 1 of 2 with its own SKIP, HEAT +n), SERVER RACK mid (the elite rewards, HEAT +n, the bank,
## the heal), SERVER RACK final (SITE CLAIMED, the clear Heat, the picks, the bank, a tier 3 site's UNIQUE pick), TERMINAL
## (choose one: the implant shown, upgrade the 2 listed cards, heal when hurt; TAKE IT) and a lost room (the corp's trace
## printout, BLossPrintout; GRID VIEW). Amounts and effect text come from content and the rules, never from the plates.
## Picks are view state: a press selects (the card lifts), CONTINUE / TAKE IT sends the selected picks as the session's
## moves (`card:K|skip`, `imp:ID|skip`, `uniq:K|skip`, `heal`, `implant`, `upgrade2`, `continue`; `reroll` at once).
## A refusal comes back in words (BWords) on the game's refusal line.
## Art seams (lane B batch 2, A-152; contract in docs/handoff/STATE_screens.md):
## - `page_shown(kind)`: the page is on screen (built visible, or shown when T2 lands): the moment the reward page may
##   bloom as bits from the room / the loss page types in (`page_root()`, `set_page_alpha`, `printout().set_reveal`);
## - `item_rects()`: move id -> global Rect2 of each offered card / implant / choice, and the landing rects (`deck`,
##   `credits`, `health`, `heat`) the picked things fly to; `picks_sent(moves, rects)` fires with them just before the
##   moves are sent (the page closes after the last one);
## - `reward_flights()` (A-153): `{from, to: "purse" | "deck"}` per reward for art's bits. Art scales the page up from the
##   room at FIGHT -> REWARD (0.35-0.60 s); this page plays no entry animation of its own.

## The page is on screen (kind: K_*): art's bloom / typewriter starts here.
signal page_shown(kind: StringName)
## CONTINUE / TAKE IT / GRID VIEW: the moves about to be sent and the item rects at that moment (art's bits fly from them).
signal picks_sent(moves: PackedStringArray, rects: Dictionary)
## A view-found refusal (CONTINUE with nothing picked): the game shows it on the refusal line.
signal refused(text: String)

const K_ROUTER := &"router"
const K_ELITE := &"elite"
const K_RACK_MID := &"rack_mid"
const K_RACK_FINAL := &"rack_final"
const K_TERMINAL := &"terminal"
const K_LOST := &"lost"

## The frame at 1280 x 720 (the plates at 1920 x 1080 scaled by 2/3; the page sits under BGame's top bar).
const REF_W := 1280.0
const TAPE := Rect2(12, 8, 500, 50)
const CRUMB := Rect2(528, 14, 720, 34)
const STICKER_AT := Vector2(32, 66)
## A-155: one over-cap segment chip (px) and the most chips drawn before "+n".
const OVER_CHIP := Vector2(22, 18)
const OVER_CHIPS_MAX := 6
const CARD_PANEL := Rect2(100, 156, 690, 350)
const CARD_SIZE := Vector2(200, 270)
const CARD_GAP := 22.0
const MINI_SIZE := Vector2(120, 92)
const RIGHT := Rect2(814, 150, 452, 450)
const IMP_H := 84.0
const DECK := Rect2(16, 600, 150, 70)
const CONFIRM_AT := Vector2(1040, 608)
const CONFIRM_SIZE := Vector2(220, 56)
const TERM_Y := 206.0
const TERM_H := 370.0
const TERM_W := 390.0
const TERM_GAP := 20.0
const HP_BLOCKS := 10
const STICKER_TILT := -2.0
const HEAT_TILT := -4.0

## The picks selected on the page (view state): card key or "skip" ("" = none), implant id or "skip", unique key or
## "skip", the TERMINAL choice (`heal` / `implant` / `upgrade2`).
var sel_card: String = ""
var sel_imp: String = ""
var sel_uq: String = ""
var sel_term: String = ""
## move id -> the control that sends it now (CONTINUE for a selected pick; tests and the mouse flow find controls here).
var buttons: Dictionary = {}
## The page's item controls: pick id (`card:K`, `imp:ID`, `uniq:K`, `heal` ...) -> Control.
var items: Dictionary = {}
var _page: Control = null
var _anchors: Dictionary = {}
var _printout: BLossPrintout = null
var _offer: StreetOfferState = null
var _announced: StreetOfferState = null
var _confirm: Button = null
## The reward flights CONTINUE has sent for this offer (`reward_flights`).
var _flights: Array[Dictionary] = []


func _ready() -> void:
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_announce.call_deferred())


## The page kind of the session's offer (K_*).
func kind() -> StringName:
	var c: BCampaignState = gs.c
	if c.screen == BCampaignState.SCREEN_EVENT:
		return K_TERMINAL
	if c.offer != null and c.offer.kind == StreetOfferState.K_LOST:
		return K_LOST
	var s: StreetState = c.street
	var n: StreetNodeState = s.node(s.cur) if s != null and s.cur >= 0 else null
	if n != null and n.type == StreetNodeState.T_RACK:
		return K_RACK_FINAL if n.layer >= s.depth else K_RACK_MID
	if n != null and n.type == StreetNodeState.T_ELITE:
		return K_ELITE
	return K_ROUTER


## The page under the frame (art's bloom drives it).
func page_root() -> Control:
	return _page


## The loss printout on a lost page (null otherwise).
func printout() -> BLossPrintout:
	return _printout


## Art seam: the whole page's alpha (the bloom in, the fade to bits out).
func set_page_alpha(a: float) -> void:
	if _page != null:
		_page.modulate.a = clampf(a, 0.0, 1.0)


## Art seam: move id -> the global rect of each offered thing on the page, plus where picked things land
## (`deck`, `credits`, `health`, `heat`).
func item_rects() -> Dictionary:
	var out: Dictionary = {}
	for id in items.keys():
		var ctl: Control = items[id]
		if is_instance_valid(ctl) and ctl.is_inside_tree():
			out[id] = ctl.get_global_rect()
	for id in _anchors.keys():
		var a: Control = _anchors[id]
		if is_instance_valid(a) and a.is_inside_tree():
			out[id] = a.get_global_rect()
	return out


## Art seam (lane B batch 2, A-153): one entry per reward the page adds now, `{from: Vector2 (global px, the item's
## centre), to: "purse" | "deck"}`: each selected card / unique card and the TERMINAL upgrade fly to "deck"; an implant
## flies to "deck" too (the reward page has no implant slot target); the over-cap / fast-win credits and a rack's bank fly
## to "purse". A heal (rack, TERMINAL) has no target of the two and gets no entry; skips get none.
## BGame asks after the last pick was applied (the offer is gone by then): the page answers with what its CONTINUE presses
## sent (kept at each press, rects as they were); while the offer is still open, those plus the picks selected now.
func reward_flights() -> Array[Dictionary]:
	var out: Array[Dictionary] = _flights.duplicate()
	if gs != null and gs.c.offer != null and gs.c.offer == _offer:
		out.append_array(_live_flights())
	return out


func _live_flights() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rects: Dictionary = item_rects()
	for m in pending_moves():
		if m.ends_with(":skip") or m == "continue" or m == "heal":
			continue
		if rects.has(m):
			out.append({"from": (rects[m] as Rect2).get_center(), "to": "deck"})
	var purse_sent: bool = _flights.any(func(f: Dictionary) -> bool: return f["to"] == "purse")
	if kind() != K_LOST and kind() != K_TERMINAL and not purse_sent:
		for id in ["credits_over", "bank"]:
			if rects.has(id):
				out.append({"from": (rects[id] as Rect2).get_center(), "to": "purse"})
	return out


## Selects what move `m` needs as a press on its card / tile / panel does, so CONTINUE (TAKE IT, GRID VIEW) sends it;
## false when `m` is not a pick of this page.
func select_move(m: String) -> bool:
	var a: String = m.get_slice(":", 0)
	var b: String = m.get_slice(":", 1) if m.contains(":") else ""
	match a:
		"card": sel_card = b
		"imp": sel_imp = b
		"uniq": sel_uq = b
		"heal", "implant", "upgrade2": sel_term = a
		"continue": pass
		_: return false
	_rebuild()
	return true


## The moves CONTINUE sends now, in the session's order (the picks still open and selected).
func pending_moves() -> PackedStringArray:
	var out := PackedStringArray()
	var o: StreetOfferState = gs.c.offer
	if o == null:
		return out
	var k: StringName = kind()
	if k == K_LOST:
		out.append("continue")
		return out
	if k == K_TERMINAL:
		if sel_term != "":
			out.append(sel_term)
		return out
	if not o.card_taken and sel_card != "":
		out.append("card:" + sel_card)
	if not o.imp_taken and not o.imps.is_empty() and sel_imp != "":
		out.append("imp:" + sel_imp)
	if not o.uq.is_empty() and not bool(o.uq["done"]) and sel_uq != "":
		out.append("uniq:" + sel_uq)
	return out


## CONTINUE / TAKE IT / GRID VIEW: sends the selected picks (each one move; the page closes after the last).
func confirm() -> void:
	var moves: PackedStringArray = pending_moves()
	if moves.is_empty():
		refused.emit(tr("Pick one first, or SKIP."))
		return
	picks_sent.emit(moves, item_rects())
	_flights.append_array(_live_flights())
	var o: StreetOfferState = gs.c.offer
	var sc: String = gs.c.screen
	for m in moves:
		if gs.c.offer != o or gs.c.screen != sc:
			break
		intent.emit(m)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_SPACE and is_visible_in_tree() and gs != null:
		if _confirm != null and not _confirm.disabled:
			confirm()
			accept_event()


func _rebuild() -> void:
	clear(self)
	buttons.clear()
	items.clear()
	_anchors.clear()
	_printout = null
	_confirm = null
	var c: BCampaignState = gs.c
	if c.offer != _offer:
		_offer = c.offer
		_flights.clear()
		sel_card = ""
		sel_imp = ""
		sel_uq = ""
		sel_term = ""
	if c.offer == null:
		return
	var scrim := GlassScrim.full_screen()
	scrim.dim_alpha = BRewardLook.BACKDROP_DIM
	scrim.sync()
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP  # the street behind takes no picks
	add_child(scrim)
	_page = Control.new()
	_page.name = "Page"
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var k: StringName = kind()
	if k == K_LOST:
		_build_lost()
	else:
		_build_tape()
		_build_crumb(k)
		if k == K_TERMINAL:
			_build_terminal()
		else:
			_build_reward(k)
		_build_deck()
	_build_confirm(k)
	if is_visible_in_tree():
		_announce.call_deferred()


func _announce() -> void:
	if gs == null or gs.c.offer == null or _announced == gs.c.offer or not is_visible_in_tree():
		return
	_announced = gs.c.offer
	page_shown.emit(kind())


# ---------------------------------------------------------------- the frame

func _runner() -> BOperativeState:
	var c: BCampaignState = gs.c
	if c.offer != null and c.offer.kind == StreetOfferState.K_REWARD:
		var o: BOperativeState = c.op(c.offer.for_op)
		if o != null:
			return o
	return gs.ss.runner()


func _build_tape() -> void:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var op: BOperativeState = _runner()
	var tape := Panel.new()
	tape.name = "HudTape"
	tape.position = TAPE.position
	tape.size = TAPE.size
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.add_theme_stylebox_override("panel", BRewardLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	_page.add_child(tape)
	var bust_size := Vector2(TAPE.size.y - 8.0, TAPE.size.y - 8.0)
	if op != null:
		var b: Control = BHqLook.bust(op.cls, op.cs, bust_size)
		b.position = Vector2(4, 4)
		tape.add_child(b)
	var x: float = bust_size.x + UiTheme.SP_S + 4.0
	var nm := BRewardLook.text(op.cs if op != null else "?", Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	nm.position = Vector2(x, 10)
	tape.add_child(nm)
	x += maxf(70.0, nm.get_minimum_size().x + UiTheme.SP_S)
	var bar := Control.new()
	bar.name = "Health"
	bar.position = Vector2(x, 16)
	bar.size = Vector2(120, 18)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp: int = s.hp
	var mx: int = s.max_hp
	bar.draw.connect(func() -> void: BRewardLook.draw_health(bar, Rect2(Vector2.ZERO, bar.size), hp, 0, mx, HP_BLOCKS))
	tape.add_child(bar)
	_anchors["health"] = bar
	x += bar.size.x + UiTheme.SP_S
	var hl := BRewardLook.text("%d/%d" % [s.hp, s.max_hp], Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	hl.position = Vector2(x, 10)
	tape.add_child(hl)
	x += hl.get_minimum_size().x + UiTheme.SP_M
	var banks: bool = kind() in [K_RACK_MID, K_RACK_FINAL]
	var cr := BRewardLook.text(tr("%d cr") % s.unb_credits, Palette.display(), UiTheme.font_px(UiTheme.TITLE), BRewardLook.LIME)
	cr.name = "Credits"
	cr.position = Vector2(x, 4)
	tape.add_child(cr)
	_anchors["credits"] = cr
	# critic reward r1 (reward_09): the banking word under the credits, so HEAT keeps its room in the tape
	var tag := BRewardLook.text(tr("banks here") if banks else tr("unbanked"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
		BRewardLook.LIME if banks else BRewardLook.AMBER)
	tag.position = Vector2(x, TAPE.size.y - UiTheme.font_px(UiTheme.CAPTION) - UiTheme.SP_S)
	tape.add_child(tag)
	x += maxf(cr.get_minimum_size().x, tag.get_minimum_size().x) + UiTheme.SP_M
	var ht := BRewardLook.text(tr("HEAT %d") % c.heat, Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.HEAT_FLAGGED)
	ht.name = "Heat"
	# critic reward r1 (reward_09): HEAT keeps inside the tape, right-aligned at its end
	ht.position = Vector2(x, 10)
	ht.size = Vector2(maxf(ht.get_minimum_size().x, TAPE.size.x - x - UiTheme.SP_M), ht.get_minimum_size().y)
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tape.add_child(ht)
	_anchors["heat"] = ht


func _build_crumb(k: StringName) -> void:
	var s: StreetState = gs.c.street
	var n: StreetNodeState = s.node(s.cur) if s.cur >= 0 else null
	var head: String = tr("TERMINAL") if k == K_TERMINAL else tr("REWARD")
	var t: String = "%s  //  %s  T%d" % [head, s.name.to_upper(), s.d_st]
	if n != null and k == K_TERMINAL:
		t += "  //  " + (tr("LAYER %d OF %d") % [n.layer, s.depth]) + "  " + tr("no fight")
	elif n != null:
		t += "  //  " + (tr("%s  LAYER %d OF %d") % [BWords.node_word(n.type), n.layer, s.depth])
	var p: PanelContainer = BRewardLook.tag_box(t, Palette.mono(), UiTheme.font_px(UiTheme.BODY), BHqLook.cyan(), BHqLook.GLASS)
	p.name = "Crumb"
	p.position = CRUMB.position
	_page.add_child(p)


func _build_deck() -> void:
	var op: BOperativeState = _runner()
	var n: int = op.deck.size() if op != null else 0
	var p := Panel.new()
	p.name = "Deck"
	p.position = DECK.position
	p.size = DECK.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BRewardLook.box(BHqLook.GLASS, BRewardLook.PINK, 2.0, 2))
	_page.add_child(p)
	_anchors["deck"] = p
	var cap := BRewardLook.text(tr("DECK"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BRewardLook.PINK)
	cap.position = Vector2(UiTheme.SP_S, UiTheme.SP_S)
	p.add_child(cap)
	var num := BRewardLook.text(str(n), Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), Palette.TEXT_HI)
	num.position = Vector2(DECK.size.x - num.get_minimum_size().x - UiTheme.SP_S, 2)
	p.add_child(num)
	var adds: int = 0
	for m in pending_moves():
		if (m.begins_with("card:") or m.begins_with("uniq:")) and not m.ends_with(":skip"):
			adds += 1
	if adds > 0:
		var pen := BRewardLook.text(tr("+%d = %d") % [adds, n + adds], Palette.pencil(), UiTheme.font_px(UiTheme.TITLE),
			Palette.PENCIL_PLAN)
		pen.name = "DeckPencil"
		pen.position = DECK.position + Vector2(UiTheme.SP_S, -UiTheme.font_px(UiTheme.TITLE) - UiTheme.SP_S)
		_page.add_child(pen)


## The big plate button (CONTINUE / TAKE IT / GRID VIEW) with its SPACE key chip.
func _build_confirm(k: StringName) -> void:
	var word: String = tr("CONTINUE")
	var ink: Color = BRewardLook.PINK
	if k == K_TERMINAL:
		word = tr("TAKE IT")
		ink = BRewardLook.LIME
	elif k == K_LOST:
		word = tr("GRID VIEW")
	var b := Button.new()
	b.name = "Confirm"
	b.text = word
	b.position = CONFIRM_AT
	b.size = CONFIRM_SIZE
	if k == K_LOST and _printout != null:
		b.position = Vector2(_printout.position.x + (_printout.size.x - CONFIRM_SIZE.x) * 0.5, _printout.position.y +
			_printout.size.y + UiTheme.SP_M)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.HEADING))
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink.lightened(0.2))
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.35))
	b.add_theme_stylebox_override("normal", BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("hover", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("pressed", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("disabled", BRewardLook.box(BRewardLook.BODY, Color(BRewardLook.DIE_CUT, 0.4), BRewardLook.EDGE_PX,
		BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var moves: PackedStringArray = pending_moves()
	b.disabled = moves.is_empty()
	b.set_meta("move", moves[0] if moves.size() == 1 else "confirm")
	b.pressed.connect(confirm)
	for m in moves:
		buttons[m] = b
	_page.add_child(b)
	_confirm = b
	var key := BRewardLook.text(tr("SPACE"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan())
	key.position = b.position + Vector2((CONFIRM_SIZE.x - key.get_minimum_size().x) * 0.5, CONFIRM_SIZE.y + 2.0)
	_page.add_child(key)
	if b.disabled:
		var hint := BRewardLook.text(tr("pick one, or SKIP"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		hint.name = "ConfirmHint"
		hint.position = b.position + Vector2(0, -UiTheme.font_px(UiTheme.CAPTION) - UiTheme.SP_S)
		_page.add_child(hint)


# ---------------------------------------------------------------- won rooms

func _build_reward(k: StringName) -> void:
	var c: BCampaignState = gs.c
	var o: StreetOfferState = c.offer
	var word: String = tr("ROUTER CLEARED")
	match k:
		K_ELITE: word = tr("ELITE DOWN")
		K_RACK_MID: word = tr("RACK TAKEN")
		K_RACK_FINAL: word = tr("SITE CLAIMED")
	var st: Control = BRewardLook.result_sticker(word, BRewardLook.LIME, UiTheme.font_px(UiTheme.DISPLAY), STICKER_TILT)
	st.position = STICKER_AT
	_page.add_child(st)
	var heat: int = 0
	var heat_note: String = ""
	if k == K_RACK_FINAL:
		var site: Dictionary = c.site(String(c.district.get("site", "")))
		if not site.is_empty():
			heat = gs.clear_heat(site)
			heat_note = tr("the claim's Heat")
	else:
		heat = int(c.last.get("heat", 0))
		heat_note = tr("elite-strength fight")
	if heat != 0:
		var hs: Control = BRewardLook.paper_sticker(tr("HEAT %s") % TextDb.signed(heat), Palette.NOTE_PAPER, Palette.HEAT_FLAGGED,
			heat_note, HEAT_TILT)
		hs.name = "HeatSticker"
		hs.position = Vector2(STICKER_AT.x + st.size.x + UiTheme.SP_L, STICKER_AT.y + UiTheme.SP_S)
		_page.add_child(hs)
	if not o.card_taken:
		_build_card_pick(o)
	else:
		var done := BRewardLook.text(tr("card pick settled"), Palette.mono(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
		done.position = CARD_PANEL.position + Vector2(UiTheme.SP_M, UiTheme.SP_M)
		_page.add_child(done)
	var y: float = RIGHT.position.y
	if not o.imps.is_empty() and not o.imp_taken:
		y = _build_imp_pick(o, y) + UiTheme.SP_S
	if k == K_ROUTER or k == K_ELITE:
		y = _build_over_cap(y)
	if k == K_RACK_MID or k == K_RACK_FINAL:
		y = _build_bank(y) + UiTheme.SP_S
	if k == K_RACK_MID:
		y = _build_rack_heal(y) + UiTheme.SP_S
	if not o.uq.is_empty() and not bool(o.uq["done"]):
		_build_unique(o, y)


func _build_card_pick(o: StreetOfferState) -> void:
	var note: String = tr("skip = keep the deck as it is")
	if o.power_pick:
		note = tr("POWER cards")
	elif o.rich:
		note = tr("a POWER card can appear")
	var head: String = tr("CARD  .  PICK 1 OF %d  .  %s") % [o.cards.size(), tr("elite pool") if o.rich else tr("to the deck")]
	var p: Panel = BRewardLook.glass_panel(CARD_PANEL, head, note)
	p.name = "CardPick"
	_page.add_child(p)
	var n: int = o.cards.size()
	var w: float = n * CARD_SIZE.x + maxi(0, n - 1) * CARD_GAP
	var x: float = CARD_PANEL.position.x + (CARD_PANEL.size.x - w) * 0.5
	var y: float = CARD_PANEL.position.y + 52.0
	for key in o.cards:
		var card := BRewardCard.new().setup(key, 0, gs.K.card(key), CARD_SIZE)
		card.name = "Card_" + key
		card.position = Vector2(x, y)
		card.set_selected(sel_card == key)
		var kk: String = key
		card.pressed.connect(func() -> void: select_move("card:" + kk))
		_page.add_child(card)
		items["card:" + key] = card
		x += CARD_SIZE.x + CARD_GAP
	var skip: Button = _plate_button(tr("SKIP"), sel_card == "skip", Vector2(CARD_PANEL.get_center().x - 60.0,
		CARD_PANEL.end.y + UiTheme.SP_S))
	skip.name = "Skip_card"
	skip.pressed.connect(func() -> void: select_move("card:skip"))
	items["card:skip"] = skip
	if not o.power_pick:
		var pr: int = PriceRules.reroll_price(o.rerolls, gs.K)
		var why: String = "" if gs.c.purse() >= pr else BWords.why({"ok": false, "why": StreetSession.WHY_CREDITS, "price": pr,
			"have": gs.c.purse()})
		var rr := Button.new()
		rr.name = "Move_reroll"
		rr.text = tr("REROLL  %d cr") % pr
		rr.set_meta("move", "reroll")
		rr.position = Vector2(skip.position.x + skip.size.x + UiTheme.SP_M, skip.position.y + 8.0)
		rr.disabled = why != ""
		rr.tooltip_text = why
		rr.add_theme_font_override("font", Palette.mono())
		rr.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		rr.pressed.connect(func() -> void: intent.emit("reroll"))
		_page.add_child(rr)
		buttons["reroll"] = rr


## A small selectable plate (SKIP): a dark vinyl sticker with a lime keyline when selected.
func _plate_button(word: String, on: bool, at: Vector2) -> Button:
	var b := Button.new()
	b.text = word
	b.position = at
	b.custom_minimum_size = Vector2(120, 44)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.TITLE))
	b.add_theme_color_override("font_color", BRewardLook.LIME if on else Palette.TEXT_HI)
	b.add_theme_stylebox_override("normal", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME if on else BRewardLook.DIE_CUT,
		BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("hover", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("pressed", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_page.add_child(b)
	b.size = b.get_combined_minimum_size()
	return b


func _build_imp_pick(o: StreetOfferState, y: float) -> float:
	var h: float = 52.0 + o.imps.size() * (IMP_H + UiTheme.SP_S)
	var p: Panel = BRewardLook.glass_panel(Rect2(RIGHT.position.x, y, RIGHT.size.x, h), tr("IMPLANT  .  PICK 1 OF %d") % o.imps.size())
	p.name = "ImplantPick"
	_page.add_child(p)
	var ty: float = y + 44.0
	for id in o.imps:
		var t: Button = _implant_tile(id, Vector2(RIGHT.size.x - UiTheme.SP_M * 2.0 - 70.0, IMP_H), sel_imp == id)
		t.position = Vector2(RIGHT.position.x + UiTheme.SP_M, ty)
		var ii: String = id
		t.pressed.connect(func() -> void: select_move("imp:" + ii))
		items["imp:" + id] = t
		ty += IMP_H + UiTheme.SP_S
	var skip := Button.new()
	skip.name = "Skip_imp"
	skip.text = tr("SKIP")
	skip.toggle_mode = true
	skip.button_pressed = sel_imp == "skip"
	skip.add_theme_font_override("font", Palette.display())
	skip.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	skip.add_theme_color_override("font_color", BRewardLook.LIME if sel_imp == "skip" else Palette.TEXT_HI)
	skip.add_theme_stylebox_override("normal", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME if sel_imp == "skip" else BRewardLook.DIE_CUT,
		2.0, 6))
	skip.add_theme_stylebox_override("pressed", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, 2.0, 6))
	skip.add_theme_stylebox_override("hover", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, 2.0, 6))
	skip.position = Vector2(RIGHT.end.x - UiTheme.SP_M - 62.0, y + 44.0)
	skip.size = Vector2(62, 36)
	skip.pressed.connect(func() -> void: select_move("imp:skip"))
	_page.add_child(skip)
	items["imp:skip"] = skip
	return y + h


## An implant tile (B-107: a die-cut chip tile labelled IMPLANT, its name, its effect text and pool rarity from content).
func _implant_tile(id: String, sz: Vector2, on: bool) -> Button:
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var b := Button.new()
	b.name = "Implant_" + id
	b.flat = true
	b.size = sz
	b.custom_minimum_size = sz
	b.tooltip_text = TextDb.t(d, "text") if d != null else id
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hot: Array = [false]
	var face := Control.new()
	face.size = sz
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func() -> void:
		var lit: bool = on or hot[0]
		if lit:
			BRewardLook.draw_glow(face, Rect2(Vector2.ZERO, sz))
		face.draw_style_box(BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME if lit else BRewardLook.DIE_CUT, 3.0, BRewardLook.CORNER_PX),
			Rect2(Vector2.ZERO, sz))
		var cr := Rect2(Vector2(8, 6), Vector2(sz.y - 26.0, sz.y - 26.0))
		var letter: String = (d.build.substr(0, 1) if d != null and d.build != "" else "I")
		BRewardLook.draw_chip(face, cr, BRewardLook.rarity_color(d.rarity if d != null else "common"), letter))
	b.add_child(face)
	b.mouse_entered.connect(func() -> void:
		hot[0] = true
		face.queue_redraw())
	b.mouse_exited.connect(func() -> void:
		hot[0] = false
		face.queue_redraw())
	var cap := BRewardLook.text(tr("IMPLANT"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BRewardLook.LIME)
	cap.position = Vector2(8, sz.y - 18.0)
	b.add_child(cap)
	var x0: float = sz.y - 6.0
	var nm := BRewardLook.text(implant_name(id), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = Vector2(x0, 6)
	plate.size = nm.get_minimum_size() + Vector2(UiTheme.SP_S * 2.0, 0)
	plate.add_theme_stylebox_override("panel", BRewardLook.box(BRewardLook.DIE_CUT, BRewardLook.DIE_CUT, 0.0, 2))
	nm.position = Vector2(UiTheme.SP_S, 0)
	plate.add_child(nm)
	b.add_child(plate)
	var rar := BRewardLook.text((d.rarity if d != null else "").to_upper(), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
		BRewardLook.rarity_color(d.rarity if d != null else "common"))
	rar.position = Vector2(plate.position.x + plate.size.x + UiTheme.SP_S, 10)
	b.add_child(rar)
	var tx := BRewardLook.text(TextDb.t(d, "text") if d != null else id, Palette.body(), UiTheme.font_px(UiTheme.CAPTION),
		Palette.TEXT_HI, true)
	tx.position = Vector2(x0, plate.size.y + 8.0)
	tx.size = Vector2(sz.x - x0 - UiTheme.SP_S, sz.y - plate.size.y - 12.0)
	tx.clip_text = true
	tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(tx)
	_page.add_child(b)
	return b


## ROUTER / ELITE: OVER CAP > CREDITS (held segments over the raid-asset cap pay credits; hidden when none) and a fast
## win's credits, from the fight's record.
func _build_over_cap(y: float) -> float:
	var rec: Dictionary = gs.c.last
	var over: int = int(rec.get("over", 0))
	var cred: int = int(rec.get("credOver", 0))
	var fast: int = int(rec.get("credFast", 0))
	if over <= 0 and fast <= 0:
		return y
	var chips_h: float = OVER_CHIP.y + UiTheme.SP_S if over > 0 else 0.0
	var h: float = 132.0 + chips_h
	var p: Panel = BRewardLook.glass_panel(Rect2(RIGHT.position.x, y, RIGHT.size.x, h), tr("OVER CAP  >  CREDITS"), "",
		BRewardLook.AMBER)
	p.name = "OverCap"
	_page.add_child(p)
	if over > 0:
		p.add_child(_over_chips(over, Vector2(UiTheme.SP_M, 44)))
	var lines: PackedStringArray = []
	if over > 0:
		lines.append(tr("%d held segments over the raid-asset cap (the cap is per asset type)") % over)
		lines.append(tr("+%d cr   (%d cr per segment, max %d per fight)") % [cred, gs.K.lv("creditsPerSeg"), gs.K.lv("creditsOverCap")])
	if fast > 0:
		lines.append(tr("+%d cr   fast win") % fast)
	var t := BRewardLook.text("\n".join(lines), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI, true)
	t.position = Vector2(UiTheme.SP_M, 44 + chips_h)
	t.size = Vector2(RIGHT.size.x - UiTheme.SP_M * 2.0, 80)
	p.add_child(t)
	var tag := BRewardLook.text(tr("unbanked until a rack"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BRewardLook.AMBER)
	var tp := Panel.new()
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tp.position = Vector2(UiTheme.SP_M, h - 40.0)
	tp.size = tag.get_minimum_size() + Vector2(UiTheme.SP_M * 2.0, 8)
	tp.add_theme_stylebox_override("panel", BRewardLook.box(Color(BRewardLook.AMBER, 0.08), BRewardLook.AMBER, 2.0, 4))
	tag.position = Vector2(UiTheme.SP_M, 4)
	tp.add_child(tag)
	p.add_child(tp)
	items["credits_over"] = p
	return y + h + UiTheme.SP_S


## A-155 (plate netrun_reward_a): the over-cap row, one amber segment chip per segment over the cap (at most
## OVER_CHIPS_MAX drawn, then "+n"), an arrow, the credit coin.
func _over_chips(over: int, at: Vector2) -> Control:
	var row := Control.new()
	row.name = "OverChips"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = at
	var n: int = mini(over, OVER_CHIPS_MAX)
	row.size = Vector2((OVER_CHIP.x + UiTheme.SP_XS) * n + OVER_CHIP.y * 3.0, OVER_CHIP.y)
	row.draw.connect(func() -> void:
		var x: float = 0.0
		for i in n:
			var r := Rect2(Vector2(x, 0), OVER_CHIP)
			row.draw_rect(r, BRewardLook.AMBER)
			row.draw_rect(r.grow(-OVER_CHIP.y * 0.25), Color(Palette.INK, 0.45), false, 1.5)
			x += OVER_CHIP.x + UiTheme.SP_XS
		var font: Font = Palette.display()
		var cy: float = OVER_CHIP.y * 0.5
		if over > n:
			var more: String = "+%d" % (over - n)
			row.draw_string(font, Vector2(x, cy + OVER_CHIP.y * 0.3), more, HORIZONTAL_ALIGNMENT_LEFT, -1, int(OVER_CHIP.y * 0.8), BRewardLook.AMBER)
			x += font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, int(OVER_CHIP.y * 0.8)).x + UiTheme.SP_XS
		var ax: float = x + OVER_CHIP.y * 1.2
		row.draw_line(Vector2(x + 2.0, cy), Vector2(ax, cy), Palette.TEXT_HI, 2.0)
		row.draw_colored_polygon(PackedVector2Array([Vector2(ax, cy - 5.0), Vector2(ax + 8.0, cy), Vector2(ax, cy + 5.0)]), Palette.TEXT_HI)
		var cc := Vector2(ax + 10.0 + OVER_CHIP.y * 0.5, cy)
		row.draw_circle(cc, OVER_CHIP.y * 0.5, BRewardLook.AMBER)
		var cpx: int = int(OVER_CHIP.y * 0.7)
		var cw: float = font.get_string_size("$", HORIZONTAL_ALIGNMENT_LEFT, -1, cpx).x
		row.draw_string(font, cc + Vector2(-cw * 0.5, cpx * 0.36), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, cpx, Palette.INK))
	return row


## SERVER RACK: the bank (the unbanked credits become the cell's when the page closes; StreetSession.next_floor).
func _build_bank(y: float) -> float:
	var s: StreetState = gs.c.street
	var h: float = 116.0
	var p: Panel = BRewardLook.glass_panel(Rect2(RIGHT.position.x, y, RIGHT.size.x, h), tr("SERVER RACK  .  BANK"))
	p.name = "Bank"
	_page.add_child(p)
	var st: Control = BRewardLook.stamp(tr("BANKED"), BRewardLook.LIME, UiTheme.font_px(UiTheme.HEADING), STICKER_TILT)
	st.position = Vector2(UiTheme.SP_M, 40)
	p.add_child(st)
	var amt := BRewardLook.text(tr("%d cr") % s.unb_credits, Palette.display(), UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)
	amt.position = Vector2(st.size.x + UiTheme.SP_L * 2.0, 40)
	p.add_child(amt)
	var safe := BRewardLook.text(tr("credits and raid assets safe"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BRewardLook.LIME)
	safe.position = Vector2(st.size.x + UiTheme.SP_L * 2.0, 40 + UiTheme.font_px(UiTheme.HEADING) + 8.0)
	p.add_child(safe)
	items["bank"] = p
	return y + h


## Mid SERVER RACK: the heal the bank gives (rackHeal, not over the max), as health a > b / max.
func _build_rack_heal(y: float) -> float:
	var s: StreetState = gs.c.street
	var gain: int = maxi(0, mini(gs.K.lv("rackHeal"), s.max_hp - s.hp))
	var h: float = 52.0
	var p := Panel.new()
	p.name = "RackHeal"
	p.position = Vector2(RIGHT.position.x, y)
	p.size = Vector2(RIGHT.size.x, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BRewardLook.box(BHqLook.GLASS, BRewardLook.PINK, 2.0, 4))
	_page.add_child(p)
	var l := BRewardLook.text(tr("RESTORE %d") % gain if gain > 0 else tr("HEALTH FULL"), Palette.display(),
		UiTheme.font_px(UiTheme.HEADING), BRewardLook.PINK)
	l.position = Vector2(UiTheme.SP_M, 6)
	p.add_child(l)
	var r := BRewardLook.text(tr("run health %d > %d / %d") % [s.hp, s.hp + gain, s.max_hp], Palette.mono(),
		UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	# critic reward r1 (reward_09): right-aligned inside the panel (it ran past its right edge)
	r.position = Vector2(UiTheme.SP_M, 16)
	r.size = Vector2(RIGHT.size.x - UiTheme.SP_M * 2.0, r.get_minimum_size().y)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(r)
	items["heal"] = p
	return y + h


## A tier 3 site's UNIQUE pick (RewardRules.unique_roll): the options as small cards with a UNIQUE sticker, and SKIP.
func _build_unique(o: StreetOfferState, y: float) -> void:
	var opts: Array = o.uq["opts"]
	var h: float = 44.0 + MINI_SIZE.y + UiTheme.SP_S
	var p: Panel = BRewardLook.glass_panel(Rect2(RIGHT.position.x, y, RIGHT.size.x, h), tr("UNIQUE  .  PICK 1 OF %d") % opts.size(), "",
		BRewardLook.POWER_GOLD)
	p.name = "UniquePick"
	_page.add_child(p)
	var x: float = RIGHT.position.x + UiTheme.SP_M
	for key in opts:
		var kk: String = String(key)
		var card := BRewardCard.new()
		card.tag = tr("UNIQUE")
		card.setup(kk, 0, gs.K.card(kk), MINI_SIZE, true)
		card.name = "Unique_" + kk
		card.position = Vector2(x, y + 44.0)
		card.set_selected(sel_uq == kk)
		card.pressed.connect(func() -> void: select_move("uniq:" + kk))
		_page.add_child(card)
		items["uniq:" + kk] = card
		x += MINI_SIZE.x + UiTheme.SP_S
	var skip := Button.new()
	skip.name = "Skip_uniq"
	skip.text = tr("SKIP")
	skip.add_theme_color_override("font_color", BRewardLook.LIME if sel_uq == "skip" else Palette.TEXT_HI)
	skip.position = Vector2(RIGHT.end.x - UiTheme.SP_M - 62.0, y + 44.0)
	skip.size = Vector2(62, 36)
	skip.pressed.connect(func() -> void: select_move("uniq:skip"))
	_page.add_child(skip)
	items["uniq:skip"] = skip


# ---------------------------------------------------------------- TERMINAL

func _build_terminal() -> void:
	var c: BCampaignState = gs.c
	var o: StreetOfferState = c.offer
	var s: StreetState = c.street
	var st: Control = BRewardLook.result_sticker(tr("TERMINAL"), BHqLook.cyan(), UiTheme.font_px(UiTheme.DISPLAY), STICKER_TILT)
	st.position = STICKER_AT
	_page.add_child(st)
	var dp: PanelContainer = BRewardLook.tag_box(tr("DISPATCH  //  a %s maintenance port, still logged in. take one thing and go.")
		% c.corp, Palette.mono(), UiTheme.font_px(UiTheme.BODY), BRewardLook.AMBER, Color(BRewardLook.AMBER, 0.06))
	dp.name = "Dispatch"
	dp.position = Vector2(STICKER_AT.x + st.size.x + UiTheme.SP_L, 84)
	_page.add_child(dp)
	var ch := BRewardLook.text(tr("CHOOSE ONE"), Palette.display(), UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)
	ch.position = Vector2(STICKER_AT.x, TERM_Y - 48.0)
	_page.add_child(ch)
	var ch2 := BRewardLook.text(tr("the others close"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	ch2.position = Vector2(STICKER_AT.x + ch.get_minimum_size().x + UiTheme.SP_M, TERM_Y - 36.0)
	_page.add_child(ch2)
	var opts: Array[String] = ["implant", "upgrade2"]
	if s.hp < s.max_hp:
		opts.append("heal")  # offered only when hurt (the rules refuse it at full health)
	var w: float = opts.size() * TERM_W + (opts.size() - 1) * TERM_GAP
	var x: float = (REF_W - w) * 0.5
	var i: int = 1
	for id in opts:
		_term_panel(id, i, Rect2(x, TERM_Y, TERM_W, TERM_H), o, s)
		x += TERM_W + TERM_GAP
		i += 1


func _term_panel(id: String, num: int, r: Rect2, o: StreetOfferState, s: StreetState) -> void:
	var why: String = ""
	if id == "implant" and o.imp == "":
		why = BWords.code_word(StreetSession.WHY_NO_IMPLANT)
	var on: bool = sel_term == id
	var b := Button.new()
	b.name = "Choice_" + id
	b.flat = true
	b.position = r.position
	b.size = r.size
	b.disabled = why != ""
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hot: Array = [false]
	var face := Control.new()
	face.size = r.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func() -> void:
		var lit: bool = (on or hot[0]) and why == ""
		var lift: float = -BRewardLook.LIFT_PX * 0.5 if lit else 0.0
		var rr := Rect2(Vector2(0, lift), r.size)
		face.draw_style_box(BRewardLook.box(Color(BRewardLook.LIME, 0.06) if lit else BRewardLook.GLASS,
			BRewardLook.LIME if lit else BHqLook.cyan(), 3.0 if lit else 2.0, 2), rr))
	b.add_child(face)
	b.mouse_entered.connect(func() -> void:
		hot[0] = true
		face.queue_redraw())
	b.mouse_exited.connect(func() -> void:
		hot[0] = false
		face.queue_redraw())
	var title: String = {"implant": tr("IMPLANT"), "upgrade2": tr("UPGRADE %d CARDS") % o.ups.size(), "heal": tr("RESTORE HEALTH")}[id]
	var hd := BRewardLook.text("%d  %s" % [num, title], Palette.display(), UiTheme.font_px(UiTheme.HEADING),
		BRewardLook.LIME if on else Palette.TEXT_HI)
	hd.position = Vector2(UiTheme.SP_M, UiTheme.SP_M)
	b.add_child(hd)
	b.pressed.connect(func() -> void: select_move(id))
	_page.add_child(b)
	items[id] = b
	var top: float = UiTheme.SP_M + UiTheme.font_px(UiTheme.HEADING) + UiTheme.SP_L
	match id:
		"implant":
			if o.imp != "":
				var t: Button = _implant_tile(o.imp, Vector2(r.size.x - UiTheme.SP_M * 2.0, IMP_H + 20.0), false)
				t.mouse_filter = Control.MOUSE_FILTER_IGNORE
				t.position = r.position + Vector2(UiTheme.SP_M, top)
				var n := BRewardLook.text(tr("the implant is shown before you choose"), Palette.body(), UiTheme.font_px(UiTheme.BODY),
					Palette.TEXT_MID, true)
				n.position = Vector2(UiTheme.SP_M, top + IMP_H + 40.0)
				n.size = Vector2(r.size.x - UiTheme.SP_M * 2.0, 0)
				b.add_child(n)
			else:
				var n := BRewardLook.text(why, Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.HARM, true)
				n.position = Vector2(UiTheme.SP_M, top)
				n.size = Vector2(r.size.x - UiTheme.SP_M * 2.0, 0)
				b.add_child(n)
		"upgrade2":
			var y: float = top
			for cid in o.ups:
				var f: Dictionary = gs.c.find_card(cid)
				if f.is_empty():
					continue
				var cs: TakeoverCardState = f["c"]
				var d: BCardData = gs.K.card(cs.k)
				var before := BRewardCard.new().setup(cs.k, cs.up, d, MINI_SIZE, true)
				before.mouse_filter = Control.MOUSE_FILTER_IGNORE
				before.position = r.position + Vector2(UiTheme.SP_M, y)
				_page.add_child(before)
				var arrow := BRewardLook.text(">", Palette.display(), UiTheme.font_px(UiTheme.HEADING), BRewardLook.LIME)
				arrow.position = Vector2(UiTheme.SP_M + MINI_SIZE.x + 6.0, y + MINI_SIZE.y * 0.3)
				b.add_child(arrow)
				var after := BRewardCard.new().setup(cs.k, maxi(1, cs.up), d, MINI_SIZE, true)
				after.mouse_filter = Control.MOUSE_FILTER_IGNORE
				after.position = r.position + Vector2(UiTheme.SP_M + MINI_SIZE.x + 30.0, y)
				_page.add_child(after)
				var tx := BRewardLook.text(TextDb.t(d, "text_up1") if d != null else "", Palette.body(), UiTheme.font_px(UiTheme.CAPTION),
					Palette.TEXT_HI, true)
				tx.position = Vector2(UiTheme.SP_M + MINI_SIZE.x * 2.0 + 38.0, y)
				tx.size = Vector2(r.size.x - (UiTheme.SP_M * 2.0 + MINI_SIZE.x * 2.0 + 38.0), MINI_SIZE.y)
				tx.clip_text = true
				tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				b.add_child(tx)
				y += MINI_SIZE.y + UiTheme.SP_M
			var both := BRewardLook.text(tr("both, as listed"), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
			both.position = Vector2(UiTheme.SP_M, r.size.y - UiTheme.SP_L - 8.0)
			b.add_child(both)
		"heal":
			var gain: int = maxi(0, mini(gs.K.lv("termHeal"), s.max_hp - s.hp))
			var big := BRewardLook.text(tr("+%d") % gs.K.lv("termHeal"), Palette.display(), UiTheme.font_px(UiTheme.HERO), BRewardLook.PINK)
			big.position = Vector2(UiTheme.SP_M, top + UiTheme.SP_M)
			b.add_child(big)
			var cap := BRewardLook.text(tr("run health"), Palette.mono(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
			cap.position = Vector2(UiTheme.SP_M, top + 130.0)
			b.add_child(cap)
			var bar := Control.new()
			bar.position = Vector2(UiTheme.SP_M, top + 156.0)
			bar.size = Vector2(r.size.x - 130.0, 22)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var hp: int = s.hp
			var mx: int = s.max_hp
			bar.draw.connect(func() -> void: BRewardLook.draw_health(bar, Rect2(Vector2.ZERO, bar.size), hp, gain, mx, HP_BLOCKS))
			b.add_child(bar)
			var nums := BRewardLook.text("%d > %d" % [s.hp, s.hp + gain], Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
			nums.position = Vector2(r.size.x - 106.0, top + 152.0)
			b.add_child(nums)
			var nt := BRewardLook.text(tr("not over the max"), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
			nt.position = Vector2(UiTheme.SP_M, top + 196.0)
			b.add_child(nt)


# ---------------------------------------------------------------- lost room

func _build_lost() -> void:
	_printout = BLossPrintout.new().setup(gs)
	_printout.position = Vector2((REF_W - _printout.size.x) * 0.5, UiTheme.SP_L)
	_page.add_child(_printout)
	items["continue"] = _printout
