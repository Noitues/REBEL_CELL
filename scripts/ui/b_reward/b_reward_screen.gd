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
## SC5e: the picked sticker's flight into the deck pocket landed (or a press skipped it, or it never played: headless,
## reduce effects): the moves are applied (the `intent`s go up) right after this; the no-motion paths emit it at once.
signal pick_flown
## A pick was selected on the page (the move id, e.g. `card:K`, and the picked control's global rect): art's peel starts here.
signal pick_selected(move: String, rect: Rect2)

const K_ROUTER := &"router"
const K_ELITE := &"elite"
const K_RACK_MID := &"rack_mid"
const K_RACK_FINAL := &"rack_final"
const K_TERMINAL := &"terminal"
const K_LOST := &"lost"

## The frame at 1280 x 720 (the frames at 1920 x 1080 scaled by 2/3; the notebook is full bleed under the HUD).
const REF_W := 1280.0
const REF_H := 720.0
const TAPE := Rect2(12, 8, 690, 50)
const CRUMB := Rect2(712, 20, 554, 28)
## A-155: one over-cap segment chip (px) and the most chips drawn before "+n".
const OVER_CHIP := Vector2(22, 18)
const OVER_CHIPS_MAX := 6
## The right page's program stickers: the box (the fight hand's is 152 x 92), the column width, the stickers' top, the
## column height and where the hover-only Partners line sits in a column.
const STICKER_SIZE := Vector2(168, 148)
const COL_W := 170.0
const STICKER_Y := 190.0
const COL_H := 372.0
const PARTNERS_Y := 316.0
const MINI_SIZE := Vector2(76, 60)
## The implant page: the chip box and its top; the fore-edge tab's chip and row step.
const IMP_Y := 180.0
const IMP_CHIP := 210.0
## SC5g: the next-page index card taped to the book edge (names and rarity only), its tilt and tape.
const CARD_POS := Vector2(1022, 206)
const CARD_W := 224.0
const CARD_HEAD := 78.0
const CARD_CHIP := 36.0
const CARD_ROW := 48.0
const CARD_NAME_ROW := 28.0
const CARD_RARITY_DY := 20.0
const CARD_TILT := 2.0
const CARD_TAPE := Vector2(72, 20)
const CARD_TAPE_TILT := -5.0
const CARD_SHADOW_PX := 4
## SC5g: the controls bar (SKIP / REROLL / BACK) sits up under the stickers' rules, next to what it acts on.
const UP_RULE_Y := 584.0
const UP_CONTROLS_DY := 7.0
## SC5g: the location strip behind the crumb.
const CRUMB_PAD := 10.0
## The left page: the loot log's y, the deck pocket (and its tabs), the checklist top and its row step.
const LOG_Y := 118.0
const POCKET := Rect2(97, 190, 260, 160)
const POCKET_TABS := 6
const POCKET_TAB_H := 28.0
const CHECK_Y := 372.0
const CHECK_STEP := 28.0
## The confirm control at the book's foot right (with its [SPACE] hint under it).
const CONFIRM_AT := Vector2(1046, 640)
const CONFIRM_SIZE := Vector2(212, 56)
## TERMINAL: the choices' top and height, the number circle, the implant chip and the heart (px).
const TERM_Y := 180.0
const TERM_H := 400.0
const TERM_NUM := 26.0
const TERM_CHIP := 96.0
const TERM_HEART := 84.0
const HP_BLOCKS := 10
## The hand stamp's foot under the page head's top (px), clear of the head's note.
const STAMP_FOOT := 36.0
## SC5e: the flight of a picked sticker (peel / lift, then the carry): its lift scale and turn (radians), the share of its
## size left on landing, and how far below the pocket's top the mouth is (px). Timings: NotebookLook's peel / fly motions.
const FLY_LIFT_SCALE := 1.06
const FLY_LIFT_TURN := -0.05
const FLY_LAND_SCALE := 0.25
const FLY_MOUTH_DROP := 36.0
## The right page ids.
const P_CARDS := &"cards"
const P_IMPS := &"imps"
const P_UNIQ := &"uniq"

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
## The two pages as separate containers (children in frame px). HOOK (art's NotebookBook, not merged yet): re-parent
## these under `left_page` / `right_page`; the stamp sits in `StampSlot` (HandStamp), the deck in `Deck` (DeckPocket:
## count in the `count` meta), the single halo goes on `halo_target()` (AcidHalo.frame_on), and `pick_selected` is the
## pick -> land moment (StickerPeel.start(sticker, pocket)).
var _left: Control = null
var _right: Control = null
## Reward A2 art on the hooks: the kraft deck pocket in `Deck`, the program pick's peel and tether.
var _pocket: DeckPocket = null
var _peel: StickerPeel = null
## The right page shown (P_*; "" = the first).
var _pix: StringName = &""
var _anchors: Dictionary = {}
var _printout: BLossPrintout = null
var _offer: StreetOfferState = null
var _announced: StreetOfferState = null
var _confirm: Button = null
## SC5i: CONFIRM was pressed (the picks are on their way): every pick on the page reads as ink, not pencil.
var _sent: bool = false
## The reward flights CONTINUE has sent for this offer (`reward_flights`).
var _flights: Array[Dictionary] = []
## SC5e: the picked stickers' flight is running (the moves wait for it), the moves it holds, the flying controls
## (control -> [global position, scale, rotation] at rest), the offer / screen the moves belong to, and the two beats
## (0 at rest, 1 lifted / landed).
var _flying: bool = false
var _held_moves: PackedStringArray = PackedStringArray()
var _fly_ctls: Dictionary = {}
var _fly_offer: StreetOfferState = null
var _fly_screen: String = ""
var lift: float = 0.0:
	set(v):
		lift = v
		_pose_flight()
var travel: float = 0.0:
	set(v):
		travel = v
		_pose_flight()
var _fly_tw: Tween = null


func _ready() -> void:
	pick_selected.connect(_on_pick_selected)
	pick_flown.connect(_on_pick_flown)
	MotionSkip.register(self)  # SC5e: a press lands the picked sticker's flight at once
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
	if _flying:
		return true  # the picked sticker is on its way: the page takes no new pick
	var a: String = m.get_slice(":", 0)
	var b: String = m.get_slice(":", 1) if m.contains(":") else ""
	match a:
		"card": sel_card = b
		"imp":
			sel_imp = b
			_pix = P_IMPS if b != "skip" else _pix
		"uniq":
			sel_uq = b
			_pix = P_UNIQ if b != "skip" else _pix
		"heal", "implant", "upgrade2": sel_term = a
		"continue": pass
		_: return false
	_rebuild()
	var ctl: Control = items.get(m) as Control
	if m != "continue" and not m.ends_with(":skip") and ctl != null and ctl.is_inside_tree():
		pick_selected.emit(m, ctl.get_global_rect())
	return true


## A press on a pick that is already selected takes it back (its THIS PAGE row unticks); any other press selects it.
func toggle_move(m: String) -> bool:
	if _flying:
		return true
	var kind_word: String = m.get_slice(":", 0)
	var b: String = m.get_slice(":", 1) if m.contains(":") else ""
	var held: String = ""
	match kind_word:
		"card": held = sel_card
		"imp": held = sel_imp
		"uniq": held = sel_uq
	if held == "" or held != b or b == "skip":
		return select_move(m)
	match kind_word:
		"card": sel_card = ""
		"imp": sel_imp = ""
		"uniq": sel_uq = ""
	_rebuild()
	return true


## True when CONTINUE would flip to the next page (an implant or unique pick still ahead) instead of sending the picks.
func continue_flips() -> bool:
	if _confirm == null or _confirm.disabled or gs == null or gs.c.offer == null or kind() in [K_TERMINAL, K_LOST]:
		return false
	var pages: Array[StringName] = _pages_now(gs.c.offer)
	var at: int = pages.find(_pix)
	return at >= 0 and at + 1 < pages.size()


## Turns to the next right page (what CONTINUE does while one is ahead); false when none is.
func flip_next() -> bool:
	if not continue_flips():
		return false
	var pages: Array[StringName] = _pages_now(gs.c.offer)
	_pix = pages[pages.find(_pix) + 1]
	_rebuild()
	return true


## The CONTINUE button and [SPACE]: flip to the page ahead, else send the picks.
func _press_continue() -> void:
	if not flip_next():
		confirm()


## HOOK (art's AcidHalo.frame_on): the control the single halo frames now (the selected pick), null when none.
func halo_target() -> Control:
	for m in pending_moves():
		if not m.ends_with(":skip") and items.has(m):
			return items[m] as Control
	return null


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
	if _flying:
		return
	picks_sent.emit(moves, item_rects())
	_flights.append_array(_live_flights())
	_fly_offer = gs.c.offer
	_fly_screen = gs.c.screen
	_held_moves = moves
	var ctls: Array[Control] = _flight_controls(moves)
	if ctls.is_empty() or not Motion.live(NotebookLook.shared().peel_motion):
		_send_held()
		return
	_sent = true  # SC5i: the sum inks, the box ticks, SKIP / REROLL strike through while the sticker flies
	_rebuild()
	_start_flight(_flight_controls(moves))


## SC5e: the sticker controls of the picked programs (`card:` / `uniq:` moves that are not a skip) that fly to the deck.
func _flight_controls(moves: PackedStringArray) -> Array[Control]:
	var out: Array[Control] = []
	for m in moves:
		if (m.begins_with("card:") or m.begins_with("uniq:")) and not m.ends_with(":skip"):
			var ctl: Control = items.get(m) as Control
			if ctl != null and is_instance_valid(ctl) and ctl.is_inside_tree():
				out.append(ctl)
	return out


func _start_flight(ctls: Array[Control]) -> void:
	_flying = true
	if _confirm != null:
		_confirm.disabled = true
	_fly_ctls.clear()
	if _peel != null and is_instance_valid(_peel):
		_peel.release()  # art: the held lift and the tether hand over to the flight
	for ctl in ctls:
		ctl.pivot_offset = ctl.size * 0.5
		_fly_ctls[ctl] = [ctl.global_position, ctl.scale, ctl.rotation]
	lift = 0.0
	travel = 0.0
	_fly_tw = Motion.run(NotebookLook.shared().peel_motion, self, ^"lift", 1.0)
	if _fly_tw == null:
		_carry()
		return
	_fly_tw.finished.connect(_carry, CONNECT_ONE_SHOT)


func _carry() -> void:
	if not _flying:
		return
	_fly_tw = Motion.run(NotebookLook.shared().fly_motion, self, ^"travel", 1.0)
	if _fly_tw == null:
		_land_flight()
		return
	_fly_tw.finished.connect(_land_flight, CONNECT_ONE_SHOT)


## The flight's end (landed, or a press skipped it): the stickers are in the pocket, `pick_flown` fires, the moves go up.
func _land_flight() -> void:
	if not _flying:
		return
	_flying = false
	_fly_tw = null
	for ctl in _fly_ctls.keys():
		if is_instance_valid(ctl):
			(ctl as Control).visible = false
	_fly_ctls.clear()
	_send_held()


func _send_held() -> void:
	var moves: PackedStringArray = _held_moves
	_held_moves = PackedStringArray()
	pick_flown.emit()
	for m in moves:
		if gs.c.offer != _fly_offer or gs.c.screen != _fly_screen:
			break
		intent.emit(m)
	_sent = false


## MotionSkip: the flight runs (the peel or the carry).
func motion_running() -> bool:
	return _flying


## MotionSkip: the stickers in the pocket, the moves sent.
func complete_motion() -> void:
	if not _flying:
		return
	Motion.settle(self, ^"lift")
	Motion.settle(self, ^"travel")
	_land_flight()


func _pose_flight() -> void:
	if _fly_ctls.is_empty():
		return
	var pocket: Control = _anchors.get("deck") as Control
	if pocket == null or not is_instance_valid(pocket):
		return
	var mouth: Vector2 = _pocket.mouth() if _pocket != null and is_instance_valid(_pocket) else pocket.get_global_rect().position + Vector2(pocket.size.x * 0.5, FLY_MOUTH_DROP)
	var bend: float = NotebookLook.shared().tether_bend
	for ctl in _fly_ctls.keys():
		if not is_instance_valid(ctl):
			continue
		var c: Control = ctl
		var rest: Array = _fly_ctls[ctl]
		var from_c: Vector2 = (rest[0] as Vector2) + c.size * 0.5
		var mid: Vector2 = from_c.lerp(mouth, 0.5) + (mouth - from_c).orthogonal() * bend
		var p: Vector2 = from_c.lerp(mid, travel).lerp(mid.lerp(mouth, travel), travel)
		c.scale = (rest[1] as Vector2) * lerpf(1.0, FLY_LIFT_SCALE, lift) * lerpf(1.0, FLY_LAND_SCALE, travel)
		c.rotation = float(rest[2]) + FLY_LIFT_TURN * lift * (1.0 - travel)
		c.global_position = p - c.size * 0.5


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_SPACE and is_visible_in_tree() and gs != null:
		if _confirm != null and not _confirm.disabled:
			_press_continue()
			accept_event()


func _rebuild() -> void:
	clear(self)
	buttons.clear()
	items.clear()
	_anchors.clear()
	_printout = null
	_confirm = null
	_pocket = null
	_peel = null
	var c: BCampaignState = gs.c
	if c.offer != _offer:
		_offer = c.offer
		_flights.clear()
		_sent = false
		sel_card = ""
		sel_imp = ""
		sel_uq = ""
		sel_term = ""
		_pix = &""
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
		_page.add_child(NotebookBook.new())  # A2 art: marbled covers, cloth spine, ruled pages under one lamp
		_left = Control.new()
		_left.name = "LeftPage"
		_left.size = Vector2(REF_W, REF_H)
		_left.position = Vector2(0, BNotebookLook.SHIFT)
		_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(_left)
		_right = Control.new()
		_right.name = "RightPage"
		_right.size = Vector2(REF_W, REF_H)
		_right.position = Vector2(0, BNotebookLook.SHIFT)
		_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(_right)
		_build_tape()
		_build_crumb(k)
		if k == K_TERMINAL:
			_build_terminal()
		else:
			_build_reward(k)
		_dress_notebook()
	_build_confirm(k)
	if is_visible_in_tree():
		_announce.call_deferred()


func _announce() -> void:
	if gs == null or gs.c.offer == null or _announced == gs.c.offer or not is_visible_in_tree():
		return
	_announced = gs.c.offer
	page_shown.emit(kind())



# ---------------------------------------------------------------- the frame (the run HUD, the crumb, the book)

func _runner() -> BOperativeState:
	var c: BCampaignState = gs.c
	if c.offer != null and c.offer.kind == StreetOfferState.K_REWARD:
		var o: BOperativeState = c.op(c.offer.for_op)
		if o != null:
			return o
	return gs.ss.runner()


## The Heat the street end will add and its reason ([amount, caption]): a rack's claim, or the fight's strength.
func _pending_heat(k: StringName) -> Array:
	var c: BCampaignState = gs.c
	if k == K_TERMINAL:
		return [0, ""]
	if k == K_RACK_FINAL:
		var site: Dictionary = c.site(String(c.district.get("site", "")))
		if not site.is_empty():
			return [gs.clear_heat(site), tr("the claim's Heat")]
		return [0, ""]
	return [int(c.last.get("heat", 0)), tr("elite-strength fight")]


func _build_tape() -> void:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var op: BOperativeState = _runner()
	var k: StringName = kind()
	var tape := Panel.new()
	tape.name = "HudTape"
	tape.position = TAPE.position
	tape.size = TAPE.size
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.add_theme_stylebox_override("panel", BRewardLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 24))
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
	var banks: bool = k in [K_RACK_MID, K_RACK_FINAL]
	var cr := BRewardLook.text(tr("%d cr") % s.unb_credits, Palette.display(), UiTheme.font_px(UiTheme.TITLE), BRewardLook.LIME)
	cr.name = "Credits"
	cr.position = Vector2(x, 4)
	tape.add_child(cr)
	_anchors["credits"] = cr
	var tag := BRewardLook.text(tr("BANKED") if banks else tr("UNBANKED"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
		BRewardLook.LIME if banks else BRewardLook.AMBER)
	tag.position = Vector2(x, 31)
	tape.add_child(tag)
	x += maxf(cr.get_minimum_size().x, tag.get_minimum_size().x) + UiTheme.SP_M
	var pend: Array = _pending_heat(k)
	var ht_l := BRewardLook.text(tr("HEAT"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	ht_l.position = Vector2(x, 16)
	tape.add_child(ht_l)
	x += ht_l.get_minimum_size().x + UiTheme.SP_S
	var amount: int = int(pend[0])
	var ht := BRewardLook.text(("%d > %d" % [c.heat, c.heat + amount]) if amount != 0 else str(c.heat), Palette.display(),
		UiTheme.font_px(UiTheme.TITLE), Palette.HEAT_FLAGGED)
	ht.name = "Heat"
	ht.position = Vector2(x, 4)
	tape.add_child(ht)
	_anchors["heat"] = ht
	if amount != 0:
		var why := BRewardLook.text("%s  -  %s" % [tr("pending"), String(pend[1])], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
			Palette.TEXT_MID)
		why.name = "HeatWhy"
		why.position = Vector2(x, 31)
		tape.add_child(why)


func _build_crumb(k: StringName) -> void:
	var s: StreetState = gs.c.street
	var n: StreetNodeState = s.node(s.cur) if s.cur >= 0 else null
	var t: String = "%s  //  T%d" % [s.name.to_upper(), s.d_st]
	if n != null and k == K_TERMINAL:
		t += "  //  " + BWords.node_word(n.type) + "  " + (tr("LAYER %d OF %d") % [n.layer, s.depth])
	elif n != null:
		t += "  //  " + (tr("%s  LAYER %d OF %d") % [BWords.node_word(n.type), n.layer, s.depth])
	var l := BRewardLook.text(t, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	l.name = "Crumb"
	var strip := Panel.new()
	strip.name = "CrumbStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", BNotebookLook.tab_style())
	var w: float = minf(CRUMB.size.x, l.get_minimum_size().x + CRUMB_PAD * 2.0)
	strip.position = Vector2(CRUMB.end.x - w, CRUMB.position.y)
	strip.size = Vector2(w, CRUMB.size.y)
	_page.add_child(strip)
	l.position = Vector2(CRUMB_PAD, (CRUMB.size.y - l.get_minimum_size().y) * 0.5)
	l.size = Vector2(w - CRUMB_PAD * 2.0, l.get_minimum_size().y)
	strip.add_child(l)


## SC5i: the primary's word while a right page follows the one shown and a pick is selected ("FLIP TO IMPLANT >"), else "".
func _flip_word(k: StringName) -> String:
	var o: StreetOfferState = gs.c.offer
	if o == null or k in [K_TERMINAL, K_LOST] or pending_moves().is_empty():
		return ""
	var pages: Array[StringName] = _pages_now(o)
	var at: int = pages.find(_pix)
	if at < 0 or at + 1 >= pages.size():
		return ""
	return tr("FLIP TO %s >") % _page_title(pages[at + 1])


## The big plate button (CONTINUE / TAKE IT / GRID VIEW) with its [SPACE] key hint.
func _build_confirm(k: StringName) -> void:
	var word: String = tr("CONTINUE")
	var ink: Color = BRewardLook.PINK
	if k == K_TERMINAL:
		word = tr("TAKE IT")
		ink = BRewardLook.LIME
	elif k == K_LOST:
		word = tr("CITY")
	var font_step: int = UiTheme.HEADING
	var flip: String = _flip_word(k)
	if flip != "":  # SC5i: a page follows: the primary says it turns the page
		word = flip
		font_step = UiTheme.TITLE
	var b := Button.new()
	b.name = "Confirm"
	b.text = word
	b.position = CONFIRM_AT + Vector2(0, BNotebookLook.SHIFT)
	b.size = CONFIRM_SIZE
	if k == K_LOST and _printout != null:
		b.position = Vector2(_printout.position.x + (_printout.size.x - CONFIRM_SIZE.x) * 0.5, _printout.position.y +
			_printout.size.y + UiTheme.SP_M)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(font_step))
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
	b.pressed.connect(_press_continue)
	for m in moves:
		buttons[m] = b
	_page.add_child(b)
	_confirm = b
	var key := BRewardLook.text("[%s]" % tr("SPACE"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan())
	key.name = "SpaceHint"
	key.position = b.position + Vector2((b.size.x - key.get_minimum_size().x) * 0.5, b.size.y + 2.0)
	_page.add_child(key)
	if b.disabled and k != K_LOST:
		var hint := BRewardLook.text(tr("pick one, or SKIP") if k != K_TERMINAL else tr("pick one"), Palette.mono(),
			UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		hint.name = "ConfirmHint"
		hint.position = b.position + Vector2(0, -UiTheme.font_px(UiTheme.CAPTION) - UiTheme.SP_S)
		_page.add_child(hint)


# ---------------------------------------------------------------- the left page: the loot log

func _build_left(k: StringName) -> void:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var n: StreetNodeState = s.node(s.cur) if s != null and s.cur >= 0 else null
	var log_l: Label = BNotebookLook.small(tr("loot log"), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	log_l.name = "LootLog"
	log_l.position = Vector2(BNotebookLook.LEFT_X, LOG_Y)
	_left.add_child(log_l)
	if n != null:
		var at: Label = BNotebookLook.small(tr("- node %d, %s") % [n.layer, BWords.node_word(n.type).to_lower()], UiTheme.font_px(UiTheme.BODY))
		at.position = log_l.position + Vector2(log_l.get_minimum_size().x + UiTheme.SP_S, 4.0)
		_left.add_child(at)
	_build_pocket(k)
	var y: float = _build_checklist(k, CHECK_Y)
	if k == K_ROUTER or k == K_ELITE:
		y = _build_over_cap(y)
	elif k == K_RACK_MID or k == K_RACK_FINAL:
		y = _build_bank(y)
		if k == K_RACK_MID:
			_build_rack_heal(y)
	elif k == K_TERMINAL:
		var dp: Label = BNotebookLook.label(tr("DISPATCH  //  a %s maintenance port, still logged in. take one thing and go.") % c.corp,
			BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY), Palette.INK, true)
		dp.name = "Dispatch"
		dp.position = Vector2(BNotebookLook.LEFT_X, y + UiTheme.SP_S)
		dp.size = Vector2(BNotebookLook.LEFT_W, 0)
		_left.add_child(dp)


## The deck as a kraft pocket: "13 + 1 = 14" (the picked cards counted); the terminal's "16 cards" and its upgrade chip.
func _build_pocket(k: StringName) -> void:
	var op: BOperativeState = _runner()
	var n: int = op.deck.size() if op != null else 0
	var o: StreetOfferState = gs.c.offer
	var p := Control.new()
	p.name = "Deck"
	p.position = POCKET.position
	p.size = POCKET.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func() -> void:
		var tab_w: float = POCKET.size.x / float(POCKET_TABS) - UiTheme.SP_XS
		for i in POCKET_TABS:
			var tr_ := Rect2(Vector2(i * (tab_w + UiTheme.SP_XS), -POCKET_TAB_H), Vector2(tab_w, POCKET_TAB_H + 2.0))
			p.draw_rect(tr_, Palette.PAPER_ALT)
			p.draw_rect(tr_, Color(Palette.INK, 0.25), false, 1.0)
		p.draw_rect(Rect2(Vector2(4, 5), p.size), Color(Palette.SHADOW, 0.3))
		p.draw_rect(Rect2(Vector2.ZERO, p.size), Palette.KRAFT)
		p.draw_rect(Rect2(Vector2.ZERO, p.size), Palette.KRAFT_FIBRE, false, 2.0))
	_left.add_child(p)
	_anchors["deck"] = p
	p.set_meta("count", n)  # HOOK: art's DeckPocket (set_count / mouth / pulse) takes this node and count
	var ink: Color = Palette.KRAFT_INK
	var cap: Label = BNotebookLook.word(tr("DECK"), UiTheme.font_px(UiTheme.TITLE), ink)
	cap.position = Vector2(UiTheme.SP_M, UiTheme.SP_M)
	p.add_child(cap)
	var under := ColorRect.new()
	under.color = ink
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.position = Vector2(UiTheme.SP_M, UiTheme.SP_M + cap.get_minimum_size().y)
	under.size = Vector2(cap.get_minimum_size().x, 2)
	p.add_child(under)
	var names := PackedStringArray()
	var adds: int = 0
	var pencil: int = 0  # SC5i: the picks still open (selected, not final)
	var taken_in: int = 0  # the picks already in the deck count (n includes them)
	if o != null and k != K_TERMINAL:
		if o.card_taken and sel_card != "" and sel_card != "skip":
			taken_in += 1
			names.append(tr("+%d %s") % [1, _card_word(sel_card)])
		if not o.uq.is_empty() and bool(o.uq["done"]) and sel_uq != "" and sel_uq != "skip":
			taken_in += 1
			names.append(tr("+%d %s") % [1, _card_word(sel_uq)])
	for m in pending_moves():
		if (m.begins_with("card:") or m.begins_with("uniq:")) and not m.ends_with(":skip"):
			adds += 1
			if not _move_inked(o, m):
				pencil += 1
			names.append(tr("+%d %s") % [1, _card_word(m.get_slice(":", 1))])
	adds += taken_in
	var base: int = n - taken_in
	var line := Control.new()
	line.position = Vector2(UiTheme.SP_M, 56)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hpx: int = UiTheme.font_px(UiTheme.HEADING)
	if k == K_TERMINAL or adds == 0:
		line.name = "DeckCount"
		line.add_child(BNotebookLook.word(tr("%d PAYLOADS") % n, hpx, ink))
	else:
		var eq := HBoxContainer.new()
		eq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eq.add_theme_constant_override("separation", 0)
		if pencil > 0:  # SC5i: still a selection: pencil, with a question mark
			line.name = "DeckPencil"
			eq.add_child(BNotebookLook.word(tr("%d + %d ?") % [base, adds], hpx, Color(ink, DeckPocket.PENCIL_ALPHA)))
		else:  # final: ink, the total in red
			line.name = "DeckInked"
			eq.add_child(BNotebookLook.word("%d + %d = " % [base, adds], hpx, ink))
			eq.add_child(BNotebookLook.word(str(base + adds), hpx, Palette.KRAFT_RED))
		line.add_child(eq)
	p.add_child(line)
	var chip_text: String = ""
	if k == K_TERMINAL and sel_term == "upgrade2" and o != null:
		chip_text = tr("%d PAYLOADS UPGRADED") % o.ups.size()
	elif not names.is_empty():
		chip_text = "  ".join(names)
	if chip_text != "":
		var chip := Panel.new()
		chip.name = "DeckChip"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t: Label = BNotebookLook.word(chip_text, UiTheme.font_px(UiTheme.BODY), Palette.INK)
		chip.position = Vector2(UiTheme.SP_M, 56 + hpx + UiTheme.SP_M + 6.0)
		chip.size = t.get_minimum_size() + Vector2(UiTheme.SP_S * 2.0, UiTheme.SP_XS)
		chip.add_theme_stylebox_override("panel", BRewardLook.box(BRewardLook.LIME, Color(Palette.INK, 0.0), 0.0, 2))
		t.position = Vector2(UiTheme.SP_S, 2.0)
		chip.add_child(t)
		p.add_child(chip)
	# A2 art: the kraft pocket (DeckPocket) draws the deck and its count; the placeholder paint and words step aside
	p.self_modulate.a = 0.0
	for ch: Control in [cap, under, line]:
		ch.visible = false
	_pocket = DeckPocket.new(n if k == K_TERMINAL else base, n if k == K_TERMINAL else base + adds)
	_pocket.provisional = pencil > 0
	if op != null:  # art r4: the deck's own cards stand in the pocket (front of the deck first)
		var keys := PackedStringArray()
		var kinds := PackedStringArray()
		for cs in op.deck:
			if keys.size() >= NotebookLook.shared().peek_count:
				break
			var cd: BCardData = gs.K.card(cs.k)
			keys.append(cs.k)
			kinds.append(cd.kind if cd != null else "")
		_pocket.set_peeks(keys, kinds)
	_pocket.position = Vector2(0, p.size.y - _pocket.size.y)
	p.add_child(_pocket)
	p.move_child(_pocket, 0)


func _card_word(key: String) -> String:
	var d: BCardData = gs.K.card(key)
	return TextDb.t(d, "display_name") if d != null else key


## THIS PAGE: the checklist of what the page asks (rows tick as picks are made). Returns the y under it.
func _build_checklist(k: StringName, y0: float) -> float:
	var o: StreetOfferState = gs.c.offer
	var s: StreetState = gs.c.street
	_left.add_child(BNotebookLook.section(tr("THIS PAGE"), Vector2(BNotebookLook.LEFT_X, y0)))
	var y: float = y0 + 36.0
	var rows: Array[Array] = []  # [text, suffix, ticked]
	if k == K_TERMINAL:
		var imp_name: String = implant_name(o.imp) if o.imp != "" else tr("none")
		rows.append([tr("implant: %s") % imp_name, "", sel_term == "implant"])
		rows.append([tr("upgrade %d payloads") % o.ups.size(), tr("<- selected") if sel_term == "upgrade2" else "", sel_term == "upgrade2"])
		if s.hp < s.max_hp:
			rows.append([tr("restore: +%d run health") % gs.K.lv("termHeal"), "", sel_term == "heal"])
		rows.append([tr("no fight: no Heat, no over-cap"), "", true])
	else:
		var sfx: String = ""
		if not o.card_taken and not o.power_pick:
			sfx = tr("or skip / reroll %d cr") % PriceRules.reroll_price(o.rerolls, gs.K)
		elif not o.card_taken:
			sfx = tr("or skip")
		rows.append([tr("peel 1 payload"), sfx, _card_inked(o)])
		if not o.imps.is_empty() and not o.imp_taken:
			rows.append([tr("take 1 implant"), tr("next page"), _imp_inked(o)])
		if not o.uq.is_empty() and not bool(o.uq["done"]):
			rows.append([tr("take 1 unique payload"), tr("next page"), _uq_inked(o)])
		if k == K_ROUTER or k == K_ELITE:
			var rec: Dictionary = gs.c.last
			if int(rec.get("over", 0)) > 0 or int(rec.get("credFast", 0)) > 0:
				rows.append([tr("over-cap credits logged"), "", true])
		else:
			rows.append([tr("credits + raid assets banked"), "", true])
	for r in rows:
		_left.add_child(BNotebookLook.check_row(String(r[0]), String(r[1]), bool(r[2]), Vector2(BNotebookLook.LEFT_X, y)))
		y += CHECK_STEP
	return y + UiTheme.SP_S


## ROUTER / ELITE: OVER CAP > CREDITS as the ledger "3 x 2 cr = +6 cr" (hidden when no segment is over the cap and no fast
## win), the unbanked stamp. Returns the y under it.
func _build_over_cap(y: float) -> float:
	var rec: Dictionary = gs.c.last
	var over: int = int(rec.get("over", 0))
	var cred: int = int(rec.get("credOver", 0))
	var fast: int = int(rec.get("credFast", 0))
	if over <= 0 and fast <= 0:
		return y
	var p := Control.new()
	p.name = "OverCap"
	p.position = Vector2(BNotebookLook.LEFT_X, y)
	p.size = Vector2(BNotebookLook.LEFT_W, 110)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(p)
	items["credits_over"] = p
	var yy: float = 0.0
	p.add_child(BNotebookLook.section(tr("OVER CAP  >  CREDITS"), Vector2.ZERO))
	yy += 30.0
	if over > 0:
		var per: int = gs.K.lv("creditsPerSeg")
		var chips: Control = _over_chips(over, Vector2(0, yy + 4.0))
		p.add_child(chips)
		var eq: Label = BNotebookLook.word(tr("%d x %d cr = +%d cr") % [over, per, cred], UiTheme.font_px(UiTheme.TITLE))
		eq.name = "OverEq"
		eq.position = Vector2(chips.size.x + UiTheme.SP_M, yy - 2.0)
		p.add_child(eq)
		yy += 30.0
		var t: Label = BNotebookLook.label(tr("%d held segments over the raid-asset cap, max %d per fight. Your %d cr unbanked already includes the +%d.") % [over,
			gs.K.lv("creditsOverCap"), gs.c.street.unb_credits, cred + fast],
			BNotebookLook.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK, true)
		t.position = Vector2(0, yy)
		t.size = Vector2(BNotebookLook.LEFT_W, 0)
		p.add_child(t)
		yy += 44.0
	if fast > 0:
		var f: Label = BNotebookLook.label(tr("+%d cr   fast win") % fast, BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY), Palette.INK)
		f.position = Vector2(0, yy)
		p.add_child(f)
		yy += 22.0
	var stamp: Control = CircledNote.new(tr("unbanked until a rack"))  # A2 art: red marker, circled
	stamp.position = Vector2(0, yy + UiTheme.SP_XS)
	p.add_child(stamp)
	return y + yy + stamp.size.y + UiTheme.SP_M


## A-155: the over-cap row, one amber segment chip per segment over the cap (at most OVER_CHIPS_MAX drawn, then "+n").
func _over_chips(over: int, at: Vector2) -> Control:
	var row := Control.new()
	row.name = "OverChips"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = at
	var n: int = mini(over, OVER_CHIPS_MAX)
	var more: String = "+%d" % (over - n) if over > n else ""
	var font: Font = BNotebookLook.marker()
	var mw: float = font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, int(OVER_CHIP.y)).x if more != "" else 0.0
	row.size = Vector2((OVER_CHIP.x + UiTheme.SP_XS) * n + mw, OVER_CHIP.y)
	row.draw.connect(func() -> void:
		var x: float = 0.0
		for i in n:
			SegmentToken.paint(row, Rect2(Vector2(x, 0), OVER_CHIP), i)  # r3 art: a crisp die-cut amber token
			x += OVER_CHIP.x + UiTheme.SP_XS
		if more != "":
			row.draw_string(font, Vector2(x, OVER_CHIP.y), more, HORIZONTAL_ALIGNMENT_LEFT, -1, int(OVER_CHIP.y), Palette.INK))
	return row


## SERVER RACK: the bank entry (the unbanked credits become the cell's when the page closes; StreetSession.next_floor).
func _build_bank(y: float) -> float:
	var s: StreetState = gs.c.street
	var p := Control.new()
	p.name = "Bank"
	p.position = Vector2(BNotebookLook.LEFT_X, y)
	p.size = Vector2(BNotebookLook.LEFT_W, 96)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(p)
	items["bank"] = p
	p.add_child(BNotebookLook.section(tr("SERVER RACK  >  BANK"), Vector2.ZERO))
	var amt: Label = BNotebookLook.word(tr("%d cr") % s.unb_credits, UiTheme.font_px(UiTheme.DISPLAY))
	amt.text = amt.text.to_upper()
	amt.position = Vector2(0, 24)
	p.add_child(amt)
	var st: Control = HandStamp.new("BANKED", tr("BANKED"))  # A2 art: the green hand stamp
	st.position = Vector2(amt.get_minimum_size().x + UiTheme.SP_L, 30)
	p.add_child(st)
	var safe: Label = BNotebookLook.label(tr("Credits and raid assets are safe."), BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY),
		Palette.INK)
	safe.position = Vector2(0, 80)
	p.add_child(safe)
	return y + p.size.y + UiTheme.SP_M


## Mid SERVER RACK: the heal the bank gives (rackHeal, not over the max), as health a > b / max.
func _build_rack_heal(y: float) -> void:
	var s: StreetState = gs.c.street
	var gain: int = maxi(0, mini(gs.K.lv("rackHeal"), s.max_hp - s.hp))
	var p := Control.new()
	p.name = "RackHeal"
	p.position = Vector2(BNotebookLook.LEFT_X, y)
	p.size = Vector2(BNotebookLook.LEFT_W, 26)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(p)
	items["heal"] = p
	var l: Label = BNotebookLook.word(tr("RESTORE %d") % gain if gain > 0 else tr("HEALTH FULL"), UiTheme.font_px(UiTheme.LABEL), BRewardLook.PINK)
	p.add_child(l)
	var r: Label = BNotebookLook.small(tr("run health %d > %d / %d") % [s.hp, s.hp + gain, s.max_hp], UiTheme.font_px(UiTheme.BODY), Palette.INK)
	r.position = Vector2(l.get_minimum_size().x + UiTheme.SP_M, 2.0)
	p.add_child(r)


# ---------------------------------------------------------------- the right page: won rooms

## The page ids a won room's offer still has, in order (programs, implant, unique).
func _pages_now(o: StreetOfferState) -> Array[StringName]:
	var out: Array[StringName] = []
	if not o.card_taken:
		out.append(P_CARDS)
	if not o.imps.is_empty() and not o.imp_taken:
		out.append(P_IMPS)
	if not o.uq.is_empty() and not bool(o.uq["done"]):
		out.append(P_UNIQ)
	return out


## SC5i: a pick reads as ink (not pencil) once it is final: sent, taken, or its page was flipped past (BACK takes it back to
## pencil, the pick is open again).
func _card_inked(o: StreetOfferState) -> bool:
	return sel_card != "" and (o.card_taken or _sent or _pix != P_CARDS)


func _imp_inked(o: StreetOfferState) -> bool:
	return sel_imp != "" and (o.imp_taken or _sent or _pix == P_UNIQ)


func _uq_inked(o: StreetOfferState) -> bool:
	return sel_uq != "" and (_sent or (not o.uq.is_empty() and bool(o.uq["done"])))


## Whether the pending move `m` reads as ink.
func _move_inked(o: StreetOfferState, m: String) -> bool:
	if m.begins_with("card:"):
		return _card_inked(o)
	if m.begins_with("imp:"):
		return _imp_inked(o)
	return _uq_inked(o)


func _stamp_word(k: StringName) -> String:
	match k:
		K_ELITE: return tr("ELITE DOWN")
		K_RACK_MID: return tr("RACK TAKEN")
		K_RACK_FINAL: return tr("SITE CLAIMED")
		K_TERMINAL: return tr("no fight").to_upper()
	return tr("ROUTER CLEARED")


## The stamp's ink key (NotebookLook.stamp_inks): the untranslated word.
func _stamp_key(k: StringName) -> String:
	match k:
		K_ELITE: return "ELITE DOWN"
		K_RACK_MID: return "RACK TAKEN"
		K_RACK_FINAL: return "SITE CLAIMED"
		K_TERMINAL: return "NO FIGHT"
	return "ROUTER CLEARED"


## A2 art over the built pages: each page's selected pick carries the one acid halo (a page shows one at a time), and
## the program pick on the shown page stands lifted, tethered to the deck pocket. View only.
func _dress_notebook() -> void:
	var card: Control = _right.find_child("FlipTab", true, false) as Control if _right != null else null
	if card != null:
		IndexCardPaper.dress(card)  # art r4: SC5g's index card as taped paper
	for m in pending_moves():
		var t: Control = items.get(m) as Control
		if t == null or m.ends_with(":skip"):
			continue
		var halo := AcidHalo.new()
		var parent: Node = t.get_parent()
		parent.add_child(halo)
		parent.move_child(halo, t.get_index())
		halo.frame_on(t)
		if _peel == null and _pocket != null and t is BRewardSticker and _shown(t):
			_peel = StickerPeel.new()
			_page.add_child(_peel)
			_peel.show_lifted(t, _pocket)


## `c` and its parents up to the page all shown (the right page's hidden pages are not).
func _shown(c: Node) -> bool:
	var at: Node = c
	while at != null and at != _page:
		if at is CanvasItem and not (at as CanvasItem).visible:
			return false
		at = at.get_parent()
	return at == _page


## SC5b's pick moment: a program pick peels up (the peel beat), tethered to the pocket. View only.
func _on_pick_selected(move: String, _rect: Rect2) -> void:
	if _peel != null and is_instance_valid(_peel) and _pocket != null and _peel.sticker == items.get(move):
		_peel.lift_beat(_peel.sticker, _pocket)


## SC5e's flight landed: the kraft pocket swells (art).
func _on_pick_flown() -> void:
	if _pocket != null and is_instance_valid(_pocket):
		_pocket.pulse()


func _page_title(id: StringName) -> String:
	match id:
		P_IMPS: return tr("IMPLANT")
		P_UNIQ: return tr("UNIQUE")
	return tr("PAYLOADS")


## A right page's head: the marker title, its print-hand sub-line, the stamp and its note at the right.
func _page_head(pg: Control, title: String, sub: String, k: StringName, note: String) -> void:
	pg.add_child(BNotebookLook.head(title, sub, Vector2(BNotebookLook.RIGHT_X, BNotebookLook.HEAD_Y)))
	var st := HandStamp.new(_stamp_key(k), _stamp_word(k))
	var slot := Control.new()
	slot.name = "StampSlot"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A2 art: the hand stamp is taller than the oval; its foot stays above the note line (HEAD_Y + 44)
	slot.position = Vector2(BNotebookLook.RIGHT_X + BNotebookLook.RIGHT_W - st.size.x + NotebookLook.shared().stamp_overhang,
		BNotebookLook.HEAD_Y + STAMP_FOOT - st.size.y)
	slot.size = st.size
	slot.set_meta("word", _stamp_word(k))
	slot.add_child(st)
	pg.add_child(slot)
	if note != "":
		var n: Label = BNotebookLook.small(note, UiTheme.font_px(UiTheme.CAPTION))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.position = Vector2(BNotebookLook.RIGHT_X, BNotebookLook.HEAD_Y + 44.0)
		n.size = Vector2(BNotebookLook.RIGHT_W, 0)
		pg.add_child(n)


## The ruled controls bar at the page foot; returns the bar's x cursor start. `back` (a page id, or &"") adds BACK at the right.
func _controls_bar(pg: Control, back: StringName, rule_y: float = BNotebookLook.CONTROLS_RULE_Y) -> void:
	var rule := ColorRect.new()
	rule.color = Color(Palette.INK, 0.8)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.position = Vector2(BNotebookLook.MARGIN_X_RIGHT + 2.0, rule_y)
	rule.size = Vector2(BNotebookLook.RIGHT_X + BNotebookLook.RIGHT_W - BNotebookLook.MARGIN_X_RIGHT, 2.0)
	pg.add_child(rule)
	if back != &"":
		var bb: Button = BNotebookLook.plain_button("< " + _page_title(back), UiTheme.font_px(UiTheme.BODY), Palette.PAPER)
		bb.name = "Back_page"
		bb.position = Vector2(BNotebookLook.RIGHT_X + BNotebookLook.RIGHT_W - bb.size.x, rule_y - bb.size.y - UiTheme.SP_XS)
		var bk: StringName = back
		bb.pressed.connect(func() -> void:
			_pix = bk
			_rebuild())
		pg.add_child(bb)


func _or_label(pg: Control, y: float = BNotebookLook.CONTROLS_Y) -> void:
	var o: Label = BNotebookLook.small(tr("or"), UiTheme.font_px(UiTheme.BODY), Palette.INK)
	o.position = Vector2(BNotebookLook.RIGHT_X, y + 6.0)
	pg.add_child(o)


func _build_reward(k: StringName) -> void:
	var o: StreetOfferState = gs.c.offer
	var pages: Array[StringName] = _pages_now(o)
	if not pages.is_empty() and not pages.has(_pix):
		_pix = pages[0]  # SC5i: before the left page reads the shown page's pick state
	_build_left(k)
	if pages.is_empty():
		var pg0 := Control.new()
		pg0.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_right.add_child(pg0)
		_page_head(pg0, tr("PAYLOADS"), tr("payload pick settled"), k, "")
		return
	for i in pages.size():
		var id: StringName = pages[i]
		var pg := Control.new()
		pg.name = "Page_" + String(id)
		pg.set_anchors_preset(Control.PRESET_FULL_RECT)
		pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pg.visible = id == _pix
		_right.add_child(pg)
		var back: StringName = pages[i - 1] if i > 0 else &""
		match id:
			P_CARDS: _build_cards_page(pg, o, k)
			P_IMPS: _build_imps_page(pg, o, k, back)
			P_UNIQ: _build_uniq_page(pg, o, k, back)
	var at: int = pages.find(_pix)
	if at + 1 < pages.size():
		_build_tab(pages[at + 1], o)


## One program column: the sticker, then its #n / rarity, name and rules (numbers highlighted), the Partners line in small hand under them.
func _program_col(pg: Control, key: String, idx: int, x: float, w: float, rarity_word: String) -> BRewardSticker:
	var d: BCardData = gs.K.card(key)
	var col := Control.new()
	col.name = "Col_" + key
	col.position = Vector2(x, STICKER_Y)
	col.size = Vector2(w, COL_H)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(col)
	var st := BRewardSticker.new().setup(key, 0, d, STICKER_SIZE)
	st.position = Vector2((w - STICKER_SIZE.x) * 0.5, 0)
	col.add_child(st)
	var full: String = BCardText.plain(TextDb.t(d, "text_base"), BCardText.glossary()) if d != null else key
	var re := RegEx.new()
	re.compile("\\s*Partners:[^.]*\\.")
	var found: RegExMatch = re.search(full)
	var partners: String = found.get_string().strip_edges() if found != null else ""
	var rules_text: String = re.sub(full, "").strip_edges()
	st.tooltip_text = BCardText.plain(full, BCardText.glossary())
	var tag: Label = BNotebookLook.small("#%d  %s" % [idx + 1, rarity_word], UiTheme.font_px(UiTheme.CAPTION), BNotebookLook.rarity_ink(rarity_word))
	tag.position = Vector2(UiTheme.SP_XS, STICKER_SIZE.y + UiTheme.SP_S)
	col.add_child(tag)
	var nm: Label = BNotebookLook.word(_card_word(key), UiTheme.font_px(UiTheme.LABEL))
	nm.position = Vector2(UiTheme.SP_XS, STICKER_SIZE.y + UiTheme.SP_S + 14.0)
	col.add_child(nm)
	var rl: RichTextLabel = BNotebookLook.rules(rules_text, w - UiTheme.SP_S)
	rl.name = "Rules"
	rl.position = Vector2(UiTheme.SP_XS, STICKER_SIZE.y + UiTheme.SP_S + 44.0)
	col.add_child(rl)
	if partners != "":
		var pl: Label = BNotebookLook.label(partners.to_lower(), Palette.hand(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK, true)
		pl.name = "Partners"
		pl.position = Vector2(UiTheme.SP_XS, maxf(PARTNERS_Y, rl.position.y + rl.get_minimum_size().y + UiTheme.SP_S))
		pl.size = Vector2(w - UiTheme.SP_S, 0)
		col.add_child(pl)
	return st


func _build_cards_page(pg: Control, o: StreetOfferState, k: StringName) -> void:
	var note: String = ""
	if o.power_pick:
		note = tr("POWER payloads")
	elif o.rich:
		note = "%s  -  %s" % [tr("elite pool"), tr("a POWER payload can appear")]
	else:
		note = tr("skip = keep the deck as it is")
	_page_head(pg, tr("PAYLOADS"), tr("peel 1 of %d") % o.cards.size(), k, note)
	var n: int = o.cards.size()
	var w: float = minf(COL_W, BNotebookLook.RIGHT_W / float(maxi(1, n)))
	var x: float = BNotebookLook.RIGHT_X
	for i in n:
		var key: String = o.cards[i]
		var d: BCardData = gs.K.card(key)
		var st: BRewardSticker = _program_col(pg, key, i, x, w, d.rarity if d != null else "common")
		st.name = "Card_" + key
		st.set_selected(sel_card == key)
		st.pressed.connect(func() -> void: toggle_move("card:" + key))
		items["card:" + key] = st
		x += w
	_controls_bar(pg, &"", UP_RULE_Y)
	_or_label(pg, UP_RULE_Y + UP_CONTROLS_DY)
	var skip: Button = BNotebookLook.plain_button(tr("SKIP"), UiTheme.font_px(UiTheme.TITLE), Palette.PAPER, sel_card == "skip")
	skip.name = "Skip_card"
	skip.position = Vector2(BNotebookLook.RIGHT_X + 34.0, UP_RULE_Y + UP_CONTROLS_DY)
	skip.pressed.connect(func() -> void: select_move("card:skip"))
	pg.add_child(skip)
	items["card:skip"] = skip
	var inked: bool = _card_inked(o)  # SC5i: a final pick closes SKIP / REROLL (struck through)
	if inked:
		_strike(skip)
	var after: float = skip.position.x + skip.size.x + UiTheme.SP_L
	if not o.power_pick:
		var pr: int = PriceRules.reroll_price(o.rerolls, gs.K)
		var why: String = "" if gs.c.purse() >= pr else BWords.why({"ok": false, "why": StreetSession.WHY_CREDITS, "price": pr,
			"have": gs.c.purse()})
		var rr: Button = BNotebookLook.plain_button(tr("REROLL  %d cr") % pr, UiTheme.font_px(UiTheme.TITLE), BHqLook.cyan().lerp(Palette.PAPER, 0.6))
		rr.name = "Move_reroll"
		rr.set_meta("move", "reroll")
		rr.position = Vector2(after, UP_RULE_Y + UP_CONTROLS_DY)
		rr.disabled = why != "" or inked
		rr.tooltip_text = why
		rr.pressed.connect(func() -> void: intent.emit("reroll"))
		pg.add_child(rr)
		buttons["reroll"] = rr
		if inked:
			_strike(rr)
		after += rr.size.x + UiTheme.SP_M
	var have: Label = BNotebookLook.small(tr("you have %d cr") % gs.c.purse(), UiTheme.font_px(UiTheme.BODY), Palette.INK)
	have.name = "YouHave"
	have.position = Vector2(after, UP_RULE_Y + UP_CONTROLS_DY + 6.0)
	pg.add_child(have)


## SC5i: `b` closed for good: its word struck through in ink and the button off.
func _strike(b: Button) -> void:
	b.disabled = true
	b.set_meta("struck", true)
	var line := ColorRect.new()
	line.name = "Strike"
	line.color = Palette.INK
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(UiTheme.SP_XS, b.size.y * 0.5)
	line.size = Vector2(b.size.x - UiTheme.SP_XS * 2.0, 2.0)
	b.add_child(line)


## An implant chip button (the chip tile on paper; a single halo when picked) of `px` square, with its rarity color.
func _implant_chip(id: String, px: float, on: bool) -> Button:
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var b := Button.new()
	b.name = "Implant_" + id
	b.flat = true
	b.size = Vector2(px, px)
	b.custom_minimum_size = b.size
	b.tooltip_text = TextDb.t(d, "text") if d != null else id
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hot: Array = [false]
	var face := Control.new()
	face.size = b.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func() -> void:
		var inset: float = BRewardLook.RING_PX * 3.0
		var r := Rect2(Vector2(inset, inset - (BRewardLook.LIFT_PX * 0.5 if hot[0] or on else 0.0)), b.size - Vector2(inset, inset) * 2.0)
		var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
		NotebookChip.paint(face, r, letter, d.rarity if d != null else "common", on or hot[0]))  # the halo is the page's AcidHalo
	b.add_child(face)
	b.mouse_entered.connect(func() -> void:
		hot[0] = true
		face.queue_redraw())
	b.mouse_exited.connect(func() -> void:
		hot[0] = false
		face.queue_redraw())
	return b


## The tag / name / rules block under an implant chip; returns the y under it.
func _implant_text(parent: Control, id: String, idx: int, y: float, w: float, rules_px: int) -> float:
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var rar: String = d.rarity if d != null else "common"
	var tag: Label = BNotebookLook.small("#%d  %s" % [idx + 1, rar], UiTheme.font_px(UiTheme.CAPTION), BNotebookLook.rarity_ink(rar))
	tag.position = Vector2(UiTheme.SP_XS, y)
	parent.add_child(tag)
	var nm: Label = BNotebookLook.word(implant_name(id), UiTheme.font_px(UiTheme.LABEL))
	nm.position = Vector2(UiTheme.SP_XS, y + 14.0)
	parent.add_child(nm)
	var rl: RichTextLabel = BNotebookLook.rules(TextDb.t(d, "text") if d != null else id, w - UiTheme.SP_S, rules_px)
	rl.position = Vector2(UiTheme.SP_XS, y + 44.0)
	parent.add_child(rl)
	return y + 44.0 + rl.get_minimum_size().y


func _build_imps_page(pg: Control, o: StreetOfferState, k: StringName, back: StringName) -> void:
	_page_head(pg, tr("IMPLANT"), tr("take 1 of %d") % o.imps.size(), k, "")
	var n: int = o.imps.size()
	var w: float = BNotebookLook.RIGHT_W / float(maxi(1, n))
	for i in n:
		var id: String = o.imps[i]
		var col := Control.new()
		col.name = "Col_" + id
		col.position = Vector2(BNotebookLook.RIGHT_X + i * w, IMP_Y)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pg.add_child(col)
		var chip: Button = _implant_chip(id, IMP_CHIP, sel_imp == id)
		chip.position = Vector2((w - IMP_CHIP) * 0.5, 0)
		chip.pressed.connect(func() -> void: toggle_move("imp:" + id))
		col.add_child(chip)
		items["imp:" + id] = chip
		_implant_text(col, id, i, IMP_CHIP + UiTheme.SP_S, w, UiTheme.LABEL)  # SC5i: the page's lower third carries the rules large
	_controls_bar(pg, back, UP_RULE_Y)
	_or_label(pg, UP_RULE_Y + UP_CONTROLS_DY)
	var skip: Button = BNotebookLook.plain_button(tr("SKIP IMPLANT"), UiTheme.font_px(UiTheme.TITLE), Palette.PAPER, sel_imp == "skip")
	skip.name = "Skip_imp"
	skip.position = Vector2(BNotebookLook.RIGHT_X + 34.0, UP_RULE_Y + UP_CONTROLS_DY)
	skip.pressed.connect(func() -> void: select_move("imp:skip"))
	pg.add_child(skip)
	items["imp:skip"] = skip


## A tier 3 site's UNIQUE pick (RewardRules.unique_roll): the options as stickers with their rules, and SKIP.
func _build_uniq_page(pg: Control, o: StreetOfferState, k: StringName, back: StringName) -> void:
	var opts: Array = o.uq["opts"]
	_page_head(pg, tr("UNIQUE"), tr("pick 1 of %d") % opts.size(), k, "")
	var w: float = minf(COL_W, BNotebookLook.RIGHT_W / float(maxi(1, opts.size())))
	var x: float = BNotebookLook.RIGHT_X
	for i in opts.size():
		var key: String = String(opts[i])
		var st: BRewardSticker = _program_col(pg, key, i, x, w, tr("unique"))
		st.name = "Unique_" + key
		st.set_selected(sel_uq == key)
		st.pressed.connect(func() -> void: toggle_move("uniq:" + key))
		items["uniq:" + key] = st
		x += w
	_controls_bar(pg, back, UP_RULE_Y)
	_or_label(pg, UP_RULE_Y + UP_CONTROLS_DY)
	var skip: Button = BNotebookLook.plain_button(tr("SKIP"), UiTheme.font_px(UiTheme.TITLE), Palette.PAPER, sel_uq == "skip")
	skip.name = "Skip_uniq"
	skip.position = Vector2(BNotebookLook.RIGHT_X + 34.0, UP_RULE_Y + UP_CONTROLS_DY)
	skip.pressed.connect(func() -> void: select_move("uniq:skip"))
	pg.add_child(skip)
	items["uniq:skip"] = skip


## SC5g: the next page as a small index card taped to the book edge: "next page", the page's name and what is on it
## (implants as chip + name + rarity, uniques as names). No rules and no skip here; CONTINUE flips to it.
func _build_tab(next_id: StringName, o: StreetOfferState) -> void:
	var n_rows: int = o.imps.size() if next_id == P_IMPS else (o.uq["opts"] as Array).size()
	var row_h: float = CARD_ROW if next_id == P_IMPS else CARD_NAME_ROW
	var card := Panel.new()
	card.name = "FlipTab"
	card.position = CARD_POS
	card.size = Vector2(CARD_W, CARD_HEAD + n_rows * row_h + UiTheme.SP_M)
	card.pivot_offset = Vector2(card.size.x * 0.5, 0.0)
	card.rotation = deg_to_rad(CARD_TILT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = BRewardLook.box(Palette.PAPER, Color(Palette.INK, 0.35), 1.0, 2)
	sb.shadow_color = BRewardLook.SHADOW
	sb.shadow_size = CARD_SHADOW_PX
	sb.shadow_offset = Vector2(3, 4)
	card.add_theme_stylebox_override("panel", sb)
	_right.add_child(card)
	var np: Label = BNotebookLook.small(tr("next page"), UiTheme.font_px(UiTheme.CAPTION))
	np.position = Vector2(UiTheme.SP_M, UiTheme.SP_M)
	card.add_child(np)
	var title: Label = BNotebookLook.word(_page_title(next_id), UiTheme.font_px(UiTheme.TITLE))
	title.position = Vector2(UiTheme.SP_M, UiTheme.SP_M + UiTheme.SP_L)
	card.add_child(title)
	var y: float = CARD_HEAD
	if next_id == P_IMPS:
		for id in o.imps:
			var d: BImplantData = gs.K.implants.get(id) as BImplantData
			var rar: String = d.rarity if d != null else "common"
			var chip := Control.new()
			chip.position = Vector2(UiTheme.SP_M, y)
			chip.size = Vector2(CARD_CHIP, CARD_CHIP)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.draw.connect(func() -> void:
				var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
				NotebookChip.paint(chip, Rect2(Vector2.ZERO, chip.size), letter, rar, false))
			card.add_child(chip)
			var nm: Label = BNotebookLook.word(implant_name(id), UiTheme.font_px(UiTheme.BODY))
			nm.position = Vector2(UiTheme.SP_M + CARD_CHIP + UiTheme.SP_S, y)
			card.add_child(nm)
			var rw: Label = BNotebookLook.small(rar, UiTheme.font_px(UiTheme.CAPTION), BNotebookLook.rarity_ink(rar))
			rw.position = Vector2(nm.position.x, y + CARD_RARITY_DY)
			card.add_child(rw)
			y += row_h
	else:
		for key in (o.uq["opts"] as Array):
			var nm2: Label = BNotebookLook.word(_card_word(String(key)), UiTheme.font_px(UiTheme.BODY))
			nm2.position = Vector2(UiTheme.SP_M, y)
			card.add_child(nm2)
			y += row_h
	var tape := ColorRect.new()
	tape.name = "Tape"
	tape.color = Palette.NOTE_TAPE
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.size = CARD_TAPE
	tape.pivot_offset = CARD_TAPE * 0.5
	tape.position = Vector2((card.size.x - CARD_TAPE.x) * 0.5, -CARD_TAPE.y * 0.5)
	tape.rotation = deg_to_rad(CARD_TAPE_TILT)
	card.add_child(tape)


# ---------------------------------------------------------------- TERMINAL

func _build_terminal() -> void:
	var c: BCampaignState = gs.c
	var o: StreetOfferState = c.offer
	var s: StreetState = c.street
	_build_left(K_TERMINAL)
	var pg := Control.new()
	pg.name = "Page_terminal"
	pg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(pg)
	var opts: Array[String] = ["implant", "upgrade2"]
	if s.hp < s.max_hp:
		opts.append("heal")  # offered only when hurt (the rules refuse it at full health)
	_page_head(pg, tr("TERMINAL"), tr("choose 1 of %d") % opts.size(), K_TERMINAL, tr("the others close"))
	var w: float = BNotebookLook.RIGHT_W / float(opts.size())
	var i: int = 1
	for id in opts:
		_term_col(pg, id, i, Rect2(BNotebookLook.RIGHT_X + (i - 1) * w, TERM_Y, w - UiTheme.SP_XS, TERM_H), o, s)
		i += 1
	_controls_bar(pg, &"")
	var nl: Label = BNotebookLook.small(tr("pick one, then TAKE IT. a terminal has no skip."), UiTheme.font_px(UiTheme.BODY), Palette.PAPER_INK_SOFT)
	nl.position = Vector2(BNotebookLook.RIGHT_X, BNotebookLook.CONTROLS_Y + 6.0)
	pg.add_child(nl)


func _term_col(pg: Control, id: String, num: int, r: Rect2, o: StreetOfferState, s: StreetState) -> void:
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
		if hot[0] and why == "" and not on:
			face.draw_rect(Rect2(Vector2.ZERO, r.size), BRewardLook.LIME, false, 1.5))
	b.add_child(face)
	b.mouse_entered.connect(func() -> void:
		hot[0] = true
		face.queue_redraw())
	b.mouse_exited.connect(func() -> void:
		hot[0] = false
		face.queue_redraw())
	b.pressed.connect(func() -> void: select_move(id))
	pg.add_child(b)
	items[id] = b
	var title: String = {"implant": tr("IMPLANT"), "upgrade2": tr("UPGRADE %d") % o.ups.size(), "heal": tr("RESTORE HEALTH")}[id]
	var circle := Panel.new()
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.position = Vector2(UiTheme.SP_S, UiTheme.SP_S)
	circle.size = Vector2(TERM_NUM, TERM_NUM)
	circle.add_theme_stylebox_override("panel", BRewardLook.box(Color(Palette.PAPER, 0.0), Palette.INK, 2.0, int(TERM_NUM * 0.5)))
	var nl: Label = BNotebookLook.word(str(num), UiTheme.font_px(UiTheme.BODY))
	nl.position = Vector2((TERM_NUM - nl.get_minimum_size().x) * 0.5, (TERM_NUM - nl.get_minimum_size().y) * 0.5 - 1.0)
	circle.add_child(nl)
	b.add_child(circle)
	var hd: Label = BNotebookLook.word(title, UiTheme.font_px(UiTheme.BODY))
	hd.position = Vector2(UiTheme.SP_S + TERM_NUM + UiTheme.SP_XS, UiTheme.SP_S + 2.0)
	b.add_child(hd)
	var top: float = TERM_NUM + UiTheme.SP_L
	match id:
		"implant":
			if o.imp != "":
				var d: BImplantData = gs.K.implants.get(o.imp) as BImplantData
				var chip := Control.new()
				chip.position = Vector2((r.size.x - TERM_CHIP) * 0.5, top)
				chip.size = Vector2(TERM_CHIP, TERM_CHIP)
				chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				chip.draw.connect(func() -> void:
					var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
					NotebookChip.paint(chip, Rect2(Vector2.ZERO, chip.size), letter, d.rarity if d != null else "common", on))
				b.add_child(chip)
				_implant_text(b, o.imp, 0, top + TERM_CHIP + UiTheme.SP_S, r.size.x, UiTheme.BODY)
			else:
				var n: Label = BNotebookLook.label(why, BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY), Palette.HARM_INK, true)
				n.position = Vector2(UiTheme.SP_S, top)
				n.size = Vector2(r.size.x - UiTheme.SP_M, 0)
				b.add_child(n)
		"upgrade2":
			var y: float = top - UiTheme.SP_S
			for cid in o.ups:
				var f: Dictionary = gs.c.find_card(cid)
				if f.is_empty():
					continue
				var cs: TakeoverCardState = f["c"]
				var d: BCardData = gs.K.card(cs.k)
				var before := BRewardSticker.new().setup(cs.k, cs.up, d, MINI_SIZE)
				before.mouse_filter = Control.MOUSE_FILTER_IGNORE
				before.position = Vector2(0, y)
				b.add_child(before)
				var arrow: Label = BNotebookLook.word(">", UiTheme.font_px(UiTheme.LABEL))
				arrow.position = Vector2(MINI_SIZE.x - 2.0, y + MINI_SIZE.y * 0.3)
				b.add_child(arrow)
				var after := BRewardSticker.new().setup(cs.k, maxi(1, cs.up), d, MINI_SIZE)
				after.mouse_filter = Control.MOUSE_FILTER_IGNORE
				after.position = Vector2(MINI_SIZE.x + 14.0, y)
				b.add_child(after)
				y += MINI_SIZE.y
				if d != null and d.cost_up1 > 0 and d.cost_up1 != d.cost and not d.cost_x:
					var dl: Label = BNotebookLook.small(tr("COST %d > %d") % [d.cost, d.cost_up1], UiTheme.font_px(UiTheme.CAPTION), Palette.GAIN_INK)
					dl.position = Vector2(UiTheme.SP_M, y)
					b.add_child(dl)
				y += UiTheme.SP_M + 10.0
			var txt := PackedStringArray()
			for cid in o.ups:
				var f2: Dictionary = gs.c.find_card(cid)
				if f2.is_empty():
					continue
				var d2: BCardData = gs.K.card((f2["c"] as TakeoverCardState).k)
				txt.append("%s: %s" % [TextDb.t(d2, "display_name"), TextDb.t(d2, "text_up1")] if d2 != null else "")
			b.tooltip_text = "
".join(txt)  # each upgraded card's full rules (the page shows the sticker pair and the cost change)
			var both: Label = BNotebookLook.label(tr("both, as listed"), BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY), Palette.INK)
			both.position = Vector2(UiTheme.SP_XS, y)
			b.add_child(both)
		"heal":
			var gain: int = maxi(0, mini(gs.K.lv("termHeal"), s.max_hp - s.hp))
			var heart := Control.new()
			heart.position = Vector2(UiTheme.SP_S, top)
			heart.size = Vector2(TERM_HEART, TERM_HEART * 0.9)
			heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
			heart.draw.connect(func() -> void:
				var hs: Vector2 = heart.size
				var rr: float = hs.x * 0.25
				heart.draw_circle(Vector2(hs.x * 0.28, hs.y * 0.3), rr, BRewardLook.PINK)
				heart.draw_circle(Vector2(hs.x * 0.72, hs.y * 0.3), rr, BRewardLook.PINK)
				heart.draw_colored_polygon(PackedVector2Array([Vector2(hs.x * 0.04, hs.y * 0.4), Vector2(hs.x * 0.96, hs.y * 0.4),
					Vector2(hs.x * 0.5, hs.y * 0.98)]), BRewardLook.PINK))
			b.add_child(heart)
			var big: Label = BNotebookLook.word("+%d" % gs.K.lv("termHeal"), UiTheme.font_px(UiTheme.HEADING), Palette.END_STAMP_RED)
			big.position = Vector2(UiTheme.SP_S + TERM_HEART + UiTheme.SP_XS, top + TERM_HEART * 0.3)
			b.add_child(big)
			var rh: Label = BNotebookLook.word(tr("run health").to_upper(), UiTheme.font_px(UiTheme.BODY))
			rh.position = Vector2(UiTheme.SP_XS, top + TERM_HEART + UiTheme.SP_M)
			b.add_child(rh)
			var bar := Control.new()
			bar.position = Vector2(UiTheme.SP_XS, rh.position.y + 24.0)
			bar.size = Vector2(r.size.x - UiTheme.SP_M, 16)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var hp: int = s.hp
			var mx: int = s.max_hp
			bar.draw.connect(func() -> void: BRewardLook.draw_health(bar, Rect2(Vector2.ZERO, bar.size), hp, gain, mx, HP_BLOCKS))
			b.add_child(bar)
			var nums: Label = BNotebookLook.word("%d > %d" % [s.hp, s.hp + gain], UiTheme.font_px(UiTheme.TITLE))
			nums.position = Vector2(UiTheme.SP_XS, bar.position.y + 20.0)
			b.add_child(nums)
			var nt: RichTextLabel = BNotebookLook.rules(tr("+%d run health, not over the max.") % gs.K.lv("termHeal"), r.size.x - UiTheme.SP_M)
			nt.position = Vector2(UiTheme.SP_XS, nums.position.y + 34.0)
			b.add_child(nt)


# ---------------------------------------------------------------- lost room


func _build_lost() -> void:
	_printout = BLossPrintout.new().setup(gs)
	_printout.position = Vector2((REF_W - _printout.size.x) * 0.5, UiTheme.SP_L)
	_page.add_child(_printout)
	items["continue"] = _printout
