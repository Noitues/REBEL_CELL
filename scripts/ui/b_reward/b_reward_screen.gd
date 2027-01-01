class_name BRewardScreen
extends BView
## SC3 (B-107 plates `netrun_reward_a` .. `_d_final`, `loss_printout`; art NOTES "Plates added 2026-11-17"; v49-1 / v50
## rewards): the page a netrun room leaves over the street (BGame keeps the street under it, art lane B T4).
## One frame for every room: the run HUD (runner, run health, credits unbanked / banking, Heat), the crumb (site, tier,
## room, layer), the result sticker, lime terminal glass panels, the DECK pile, CONTINUE (Space). The variants, read from the
## session (StreetSession): ROUTER win (card pick 1 of 3 or SKIP, REROLL), ELITE win (a richer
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
## The right page's program stickers: the box (the fight hand's is 152 x 92), the column width, the stickers' top, the
## column height and where the hover-only Partners line sits in a column.
const FIGHT := preload("res://scripts/ui/b/b_fight_view.gd")
## PTR1 RW7: the reward stickers are the fight hand's size (its body is BRewardSticker.BODY_SHARE of the box).
const STICKER_SIZE := Vector2(148, 108)
const MINI_SIZE := Vector2(76, 60)
## PTR1: the right page's rows. The REROLL sticker's top, the first row's top, the gap under a row, a row's section word.
## Under the rows: what the sticker under the mouse does, so high, and the price tag of REROLL.
const TOLD_H := 38.0
const TOLD_H_UNIQUE := 66.0
## With one row it stands under its own sticker, so wide and high (higher, and the book no longer fits over its button); with more the sticker's name goes before it.
const TOLD_UNDER := Vector2(300.0, 60.0)
const FOOT_GAP := 31.0
const REROLL_X := 150.0
## Three rows leave no room for REROLL at the page's foot: then it hangs from the page's edge, beside the row it is for.
const REROLL_LOWEST := 640.0
const REROLL_BESIDE := Vector2(1046.0, 226.0)
const ROW_Y := 212.0
## A four-wedge sticker's box: as large as the page is wide for so many, smaller when other rows lie under them. Its face has air round it: boxes of a
## row stand FACE_STEP of their width apart.
const FACE_BOX := 182.0
const FACE_ROW_Y := 188.0
const FACE_BOX_ROWS := 150.0
const FACE_STEP := 0.96
const FACE_BOX_ALL := 124.0  # programs, implant and uniques on one page
const UNIQUE_SIZE_ALL := Vector2(130, 95)
const ROW_GAP_ALL := 28.0
const ROW_GAP := 34.0  # PTC1: room for a lifted sticker above the next row's word
const ROW_WORD_DY := -20.0
## The sign of a choice before the word of a row: how far before it, and its size.
const ROW_ASK_X := 22.0
const ROW_ASK := 1.3
## PTR1 IM1: the implant chip's box (the chip inside is RING_PX * 3 smaller each side) and the row's height with its post-its.
const IMP_CHIP := 116.0
const IMP_ROW_H := 196.0
## One implant alone has its note beside it, so wide: the page stays low.
const IMP_NOTE_W := 190.0
## So much further right its note lies, so that the ring round a chosen implant crosses no word.
const IMP_NOTE_CLEAR := 26.0
## PTD1 RW14: the grease-pen OR between the implant options (its height as a share of the chip, its pen step).
const IMP_OR_DY := 0.35
const IMP_OR_STEP := 22
## PTR1 RW10: REROLL's lettering px, its pen cost loop (radius).
## PTR1 RW12: the book is at least this tall (page px) and keeps this much under its lowest content.
const BOOK_MIN_H := 360.0
const BOOK_PAD := 56.0
## The reward's book lies in the middle, this much larger where there is room for it: between the crumb and the button, and this far from the sides.
const BOOK_GROW := 1.0
const BOOK_ROOM := Vector2(56.0, 606.0)
const BOOK_SIDE := 14.0
## PTR1 RW5: the hacker's log: the entries' top and their step.
const HLOG_Y := 372.0
const LIME_RIM := 8
const HLOG_STEP := 38.0
## The ring as the fight left it: the middle of its print on the left page, how large, how it lies.
const PRINT_AT := Vector2(216.0, 262.0)
const PRINT_PX := 196.0
const PRINT_TILT := -6.0
const PRINT_CORNERS := 72
## The left page: the loot log's y, the deck pocket (and its tabs), the checklist top and its row step.
const LOG_Y := 118.0
const POCKET := Rect2(97, 190, 260, 160)
## PTH1 RW3: the left page's "Slap Stack" dog-ear and the deck's sticker sheet over the left page (LeftPage px).
const STACK_TAB_AT := Vector2(8, 82)
## PHB3: the open deck spread's height (px): short enough to clear the HUD dock's books at the screen's foot.
const STACK_BOOK_H := 580.0
const POCKET_TABS := 6
const POCKET_TAB_H := 28.0
const CHECK_Y := 372.0
const CHECK_STEP := 28.0
## The confirm control at the book's foot right (with its [SPACE] hint under it).
const CONFIRM_AT := Vector2(1046, 640)
const CONFIRM_SIZE := Vector2(212, 56)
## SLV1: the stash's LEAVE sticker sits under TAKE IT (offset from it), shown only when StreetSession.stash_leave_why() is {}.
const STASH_LEAVE_OFF := Vector2(0.0, 84.0)
## CO2-b5: the confirm sticker's lettering is the old plate word's size plus this (px), the sticker being the page's verb.
const CONFIRM_STICKER_PLUS := 6.0
## PTD1 ST2: the stash scene. The box's corner (frame px), the deck anchor's size; in the box's
## local px: the offered chip's corner (from the mouth's) and its button, the torn page (corner, size, its sticker's height
## share), the kit (corner, size), the why's width; the deck picker's sheet (corner, size) and its target sticker.
const STASH_AT := Vector2(262.0, 78.0)
## PHB2 (designer 2026-11-29, B): the box drawn this many times larger about its centre, 1.15 (its chip, page, kit and tag ride with it).
const STASH_SCALE := 1.15
## Dark rim of the key hint over the street (px).
const KEY_RIM := 6
## TAKE IT (and LEAVE, STASH_LEAVE_OFF from it) stands beside the box.
const STASH_TAKE_AT := Vector2(966.0, 372.0)
## PHB2: and nudged this much (frame px) so the box clears the HUD strip and the screen edge.
const STASH_SHIFT := Vector2(40.0, 30.0)
const STASH_ANCHOR := 40.0
const STASH_CHIP_AT := Vector2(150.0, 14.0)
const STASH_CHIP_BOX := 120.0
## With its note beside it the chip lies so much further left; the note so wide, and so much further right: the ring round the chip crosses no word.
const STASH_CHIP_LEFT := 30.0
const STASH_NOTE_W := 160.0
const STASH_NOTE_CLEAR := 48.0
const STASH_PAGE_AT := Vector2(312.0, -50.0)
const STASH_PAGE := Vector2(150.0, 220.0)
const STASH_TAG_Y := 0.3
const STASH_TAG_PX := 32.0
const STASH_TAG_TILT := -6.0
const STASH_KIT_AT := Vector2(4.0, 136.0)
const STASH_KIT := Vector2(112.0, 92.0)
const STASH_WHY_W := 220.0
## The note in a box that holds nothing for us.
const STASH_EMPTY := "NOTHING FOR US"
const STASH_EMPTY_NOTE := Vector2(176.0, 92.0)
const STASH_EMPTY_TILT := -4.0
const STASH_EMPTY_PX := 26
const STASH_PICKER_AT := Vector2(752.0, 78.0)
## EV1: where a data event's page stands (frame px), and the page itself.
const EVENT_PAGE_AT := Vector2(330.0, 110.0)
var _event_page: BEventPage = null
## This page lies over the World's street (an event) and not in a room.
var over_street := false
## How far under the picture a page that slides in begins, in pictures.
const SLIDE_FROM := 1.05
const STASH_PICKER := Vector2(340.0, 440.0)
const STASH_TARGET := Vector2(88, 64)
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
## PTU1 ST2: the deck sticker the stash's UPGRADE sticker goes on (card id, 0 = not chosen yet).
var sel_upg: int = 0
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
var _book: NotebookBook = null
## Reward A2 art on the hooks: the kraft deck pocket in `Deck`, the program pick's peel and tether.
var _told: Label = null  ## at the foot of the right page
var _pocket: DeckPocket = null
## PTH1 RW3: the Slap Stack sheet is open over the page, its page, and the sheet node.
var _stack_open: bool = false
var _stack_page: int = 0
var _stack_sheet: StickerSheet = null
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
## EV1: the data event's page (null on any other screen).
func event_page() -> BEventPage:
	return _event_page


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
## flies to "deck" too (the reward page has no implant slot target); the rack's bank fly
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
		for id in ["bank"]:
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
		"heal", "implant", "upgrade2", "leave": sel_term = a
		"upgrade":
			sel_term = a
			if b.is_valid_int():
				sel_upg = int(b)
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


## PTR1 RW6: the right page shows every reward at once, so CONTINUE never flips a page (kept for the callers that asked).
func continue_flips() -> bool:
	return false


## PTR1 RW6: no page to turn to; false always.
func flip_next() -> bool:
	return false


## PTR1 RW11: every reward still open on the page has a pick or a skip selected (a terminal / lost page has just its one).
func all_resolved() -> bool:
	var o: StreetOfferState = gs.c.offer if gs != null else null
	if o == null or kind() in [K_TERMINAL, K_LOST]:
		return true
	if not o.card_taken and sel_card == "":
		return false
	if not o.imps.is_empty() and not o.imp_taken and sel_imp == "":
		return false
	if not o.uq.is_empty() and not bool(o.uq["done"]) and sel_uq == "":
		return false
	return true


## PTR1 RW11: the sticker over the page's foot is SKIP while a reward is left unresolved, CONTINUE once every one is.
func skip_mode() -> bool:
	return not all_resolved()


## Something is chosen: the sticker at the foot takes it (CONTINUE). With nothing chosen it is SKIP and takes nothing.
func takes_something() -> bool:
	for m in pending_moves():
		if not m.ends_with(":skip"):
			return true
	return false


## PTR1 RW11: SKIP: every reward still unresolved is skipped (picks already selected stay).
func skip_rest() -> bool:
	var o: StreetOfferState = gs.c.offer if gs != null else null
	if o == null or _flying or all_resolved():
		return false
	if not o.card_taken and sel_card == "":
		sel_card = "skip"
	if not o.imps.is_empty() and not o.imp_taken and sel_imp == "":
		sel_imp = "skip"
	if not o.uq.is_empty() and not bool(o.uq["done"]) and sel_uq == "":
		sel_uq = "skip"
	_rebuild()
	return true


## The foot sticker and [SPACE]: sends the picks; what is still open is skipped. The sticker says SKIP only while nothing is chosen.
func _press_continue() -> void:
	skip_rest()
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
		if sel_term == "upgrade":
			if sel_upg > 0:
				out.append("upgrade:%d" % sel_upg)
		elif sel_term != "":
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
		refused.emit("Pick one first, or SKIP.")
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
	_fly_tw.set_speed_scale(NotebookLook.shared().pick_pace)
	_fly_tw.finished.connect(_carry, CONNECT_ONE_SHOT)


func _carry() -> void:
	if not _flying:
		return
	_fly_tw = Motion.run(NotebookLook.shared().fly_motion, self, ^"travel", 1.0)
	if _fly_tw == null:
		_land_flight()
		return
	_fly_tw.set_speed_scale(NotebookLook.shared().pick_pace)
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
		var half := c.size * 0.5 * c.get_parent_control().get_global_transform().get_scale()
		var from_c: Vector2 = (rest[0] as Vector2) + half
		var mid: Vector2 = from_c.lerp(mouth, 0.5) + (mouth - from_c).orthogonal() * bend
		var p: Vector2 = from_c.lerp(mid, travel).lerp(mid.lerp(mouth, travel), travel)
		c.scale = (rest[1] as Vector2) * lerpf(1.0, FLY_LIFT_SCALE, lift) * lerpf(1.0, FLY_LAND_SCALE, travel)
		c.rotation = float(rest[2]) + FLY_LIFT_TURN * lift * (1.0 - travel)
		c.global_position = p - half


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_SPACE and is_visible_in_tree() and gs != null:
		if _confirm != null and not _confirm.disabled:
			_press_continue()
			accept_event()
	elif k != null and k.pressed and not k.echo and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and is_visible_in_tree() and gs != null:
		if _leave_legal():  # SLV1: Enter accepts the stash's only move
			_press_leave()
			accept_event()


## SLV1: the stash's LEAVE is on offer (the same pure check the rules use).
func _leave_legal() -> bool:
	return kind() == K_TERMINAL and not _flying and gs.c.offer != null and not gs.c.offer.ev_new and gs.ss.stash_leave_why().is_empty()


## Nothing in the stash can be taken: LEAVE is all there is.
func _empty_stash() -> bool:
	return _leave_legal() and gs.c.offer.imp == "" and sel_term == ""


## The stash holds one thing only: it is chosen from the start, TAKE IT takes it. "" where there is a choice.
func _only_thing() -> String:
	if gs.c.offer == null or kind() != K_TERMINAL or gs.c.offer.ev_new or not gs.c.fw_goods:
		return ""
	var there := PackedStringArray()
	if gs.c.offer.imp != "":
		there.append("implant")
	if gs.c.street.hp < gs.c.street.max_hp:
		there.append("heal")
	return there[0] if there.size() == 1 else ""


## SLV1: LEAVE picks the `leave` move and sends it at once (it is the only move the stash has then).
func _press_leave() -> void:
	sel_term = "leave"
	confirm()


## `k` of the way of a page that slides in over the street from below it; its shade comes with it.
func lay_in(k: float) -> void:
	if _page == null:
		return
	_page.position.y = roundf(REF_H * SLIDE_FROM * pow(1.0 - clampf(k, 0.0, 1.0), 3.0))
	for c in get_children():
		if c is GlassScrim:
			(c as GlassScrim).modulate.a = clampf(k * 2.0, 0.0, 1.0)


func _rebuild() -> void:
	clear(self)
	buttons.clear()
	items.clear()
	_anchors.clear()
	_printout = null
	_event_page = null
	_confirm = null
	_pocket = null
	_book = null
	_peel = null
	var c: BCampaignState = gs.c
	if c.offer != _offer:
		_offer = c.offer
		_flights.clear()
		_sent = false
		sel_card = ""
		sel_imp = ""
		sel_uq = ""
		sel_term = _only_thing()
		sel_upg = 0
		_pix = &""
	if c.offer == null:
		return
	var scrim := GlassScrim.full_screen()
	var won := not kind() in [K_TERMINAL, K_LOST]
	# An event is a paper over the street (C4): the street gave up its light but for the event's own window, and that is to be seen.
	over_street = kind() == K_TERMINAL and bool(get_meta(&"room_behind", false))
	scrim.dim_alpha = BRewardLook.STORE_DIM if won else BRewardLook.EVENT_DIM if over_street else BRewardLook.BACKDROP_DIM
	scrim.blur_px = BRewardLook.STORE_BLUR if won else BRewardLook.EVENT_BLUR if over_street else -1.0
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
	elif k == K_TERMINAL:
		_left = null  # PTD1 ST2: the stash is its own scene, not on the notebook
		_right = null
		_build_terminal()
		_dress_notebook()
	else:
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
		if _stack_open:  # PHB3: the deck is an open spread of two equal pages; the reward page is not laid under it
			_left.visible = false
			_right.visible = false
		if k == K_TERMINAL:
			_build_terminal()
		else:
			_build_reward(k)
		_dress_notebook()
		# A2 art: marbled covers, cloth spine, ruled pages under one lamp. PTR1 RW12: the book is only as tall as its pages'
		# content (the sticker sheet open: the whole book), so the pages do not look empty.
		var book := NotebookBook.new(STACK_BOOK_H if _stack_open else _book_height(), _stack_open)
		_page.add_child(book)
		_page.move_child(book, 0)
		if _stack_open:
			_build_stack_sheet(_runner(), book)
			book.position.x = roundf((REF_W - book.size.x) * 0.5)  # PHB3: the spread sits whole on the screen
		else:
			_book = book
			_lay_book()
	if _event_page == null:  # EV1: a data event takes its moves from its own rows, no TAKE IT
		_build_confirm(k)
	if _stack_open:  # PHB3: nothing lies over the spread (crumb, heat note, confirm)
		for ch in _page.get_children():
			if ch is CanvasItem and not ch is NotebookBook:
				(ch as CanvasItem).visible = false
	if is_visible_in_tree():
		_announce.call_deferred()


## PTR1 RW12: the book's height (page px) that holds both pages' content and the bottom margin, never under BOOK_MIN_H.
func _book_height() -> float:
	var bottom: float = 0.0
	for pg: Control in [_left, _right]:
		for ch in pg.get_children():
			if ch is Control and (ch as Control).visible:
				bottom = maxf(bottom, _bottom_of(ch as Control, 0.0))
	return maxf(BOOK_MIN_H, bottom + BNotebookLook.SHIFT + BOOK_PAD - NotebookLook.shared().book_rect.position.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_lay_book()


## The book and what is written on its pages: in the middle of the picture, larger, never smaller than it is drawn.
func _lay_book() -> void:
	if not is_instance_valid(_book) or _left == null or _right == null:
		return
	var wide := maxf(size.x, REF_W)
	var high := BOOK_ROOM.y - BOOK_ROOM.x
	var k := clampf(minf((wide - BOOK_SIDE * 2.0) / _book.size.x, high / _book.size.y), 1.0, BOOK_GROW)
	var from := NotebookLook.shared().book_rect.position
	var middle := (wide - _book.size.x * k) * 0.5
	if _book.size.y * k > high:  # it reaches down to the button: beside it
		middle = maxf(0.0, minf(middle, _confirm_at().x - BOOK_SIDE - _book.size.x * k))
	var at := Vector2(middle, maxf(from.y, BOOK_ROOM.x + (high - _book.size.y * k) * 0.5)).round()
	_book.position = at
	_book.scale = Vector2.ONE * k
	for pg: Control in [_left, _right]:
		pg.position = at + (Vector2(0.0, BNotebookLook.SHIFT) - from) * k
		pg.scale = Vector2.ONE * k


## Where the button lies: at the right edge of the picture.
func _confirm_at() -> Vector2:
	return Vector2(maxf(size.x, REF_W) - BOOK_SIDE - CONFIRM_SIZE.x, CONFIRM_AT.y + BNotebookLook.SHIFT)


## The lowest edge (in `base` + the node's own page-px frame) of what `n` shows; full-page containers hold nothing themselves.
func _bottom_of(n: Control, base: float) -> float:
	var top: float = base + n.position.y
	var low: float = 0.0
	if n.anchor_right < 1.0 and (n is Control) and not (n is Label and (n as Label).text == "" and n.custom_minimum_size.y <= 0.0):  # a line kept free for words counts
		low = top + maxf(n.size.y, n.get_combined_minimum_size().y)
	for ch in n.get_children():
		var c := ch as Control
		if c != null and c.visible and c.name != "Deck" and c.name != "StampSlot":
			low = maxf(low, _bottom_of(c, top))
	return low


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


## The big plate button (CONTINUE / TAKE IT / GRID VIEW) with its [SPACE] key hint.
func _build_confirm(k: StringName) -> void:
	var word: String = "CONTINUE"
	if k == K_TERMINAL:
		word = "TAKE IT"
	elif k == K_LOST:
		word = "CITY"
	var font_step: int = UiTheme.HEADING
	var skipping: bool = skip_mode()  # something is still open
	var leaves: bool = skipping and not takes_something()
	if leaves:
		word = "SKIP"
	var fill: int = VerbSticker.Fill.YELLOW if k == K_TERMINAL else (VerbSticker.Fill.WHITE if leaves else VerbSticker.Fill.PINK)
	var b := VerbSticker.new(word, fill, float(UiTheme.font_px(font_step)) / maxf(Settings.text_scale, 1.0) + CONFIRM_STICKER_PLUS,
		BNotebookLook.VERB_TILT)  # CO2-b5: the kit verb sticker, not a plain rect
	b.pre_translated = true
	b.refit()
	b.name = "Confirm"
	var home: Vector2 = CONFIRM_AT + Vector2(0, BNotebookLook.SHIFT)
	if _book != null:
		home = _confirm_at()
	if k == K_TERMINAL:
		home = STASH_TAKE_AT
	if k == K_LOST and _printout != null:
		home = Vector2(_printout.position.x + (_printout.size.x - CONFIRM_SIZE.x) * 0.5, _printout.position.y +
			_printout.size.y + UiTheme.SP_M)
	b.position = home + (CONFIRM_SIZE - b.size) * 0.5
	var moves: PackedStringArray = pending_moves()
	b.disabled = moves.is_empty() and not skipping
	b.set_meta("move", "skip_rest" if skipping else (moves[0] if moves.size() == 1 else "confirm"))
	b.pressed.connect(_press_continue)
	if not skipping:
		for m in moves:
			buttons[m] = b
	_page.add_child(b)
	_confirm = b
	if k == K_TERMINAL and _empty_stash():  # nothing to take
		b.hide()
		return
	var key := BRewardLook.text("[%s]" % "SPACE", Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan())
	key.name = "SpaceHint"
	if k == K_TERMINAL:  # a lit shop front may stand behind it
		key.add_theme_color_override(&"font_outline_color", Palette.INK)
		key.add_theme_constant_override(&"outline_size", KEY_RIM)
	key.position = b.position + Vector2((b.size.x - key.get_minimum_size().x) * 0.5, b.size.y + 2.0)
	_page.add_child(key)


# ---------------------------------------------------------------- the left page: the loot log

func _build_left(k: StringName) -> void:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var beaten := _beaten()
	var log_l: Label = BNotebookLook.word(beaten, UiTheme.font_px(UiTheme.TITLE)) if beaten != "" else \
		BNotebookLook.small(("loot log" if k == K_TERMINAL else "hacker's log"), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	log_l.name = "LootLog"
	log_l.position = Vector2(BNotebookLook.LEFT_X, LOG_Y)
	_left.add_child(log_l)
	_build_pocket(k)
	var y: float = _build_checklist(k, CHECK_Y) if k == K_TERMINAL else _build_hacker_log(_build_print(HLOG_Y))
	if k == K_RACK_MID or k == K_RACK_FINAL:
		y = _build_bank(y)
		if k == K_RACK_MID:
			_build_rack_heal(y)
	elif k == K_TERMINAL:
		var dp: Label = BNotebookLook.label("DISPATCH  //  a %s maintenance port, still logged in. take one thing and go." % c.corp,
			BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY), Palette.INK, true)
		dp.name = "Dispatch"
		dp.position = Vector2(BNotebookLook.LEFT_X, y + UiTheme.SP_S)
		dp.size = Vector2(BNotebookLook.LEFT_W, 0)
		_left.add_child(dp)


## Street health `hp` as the integrity the runner's card shows.
func _integrity(hp: int) -> int:
	return gs.ss.integrity_at(hp)


## Who was beaten: the enemy of the last fight, "" when the record has none.
func _beaten() -> String:
	var fr: Dictionary = gs.c.last.get("fw", {})
	var e: FwEnemyData = FwContent.shared().enemies.get(String(fr.get("enemy", "")))
	return e.display_name.to_upper() if e != null else ""


## A print of the ring as the fight left it (the stage hands it over as the view's `ring`). Returns where the log starts: `y`, or higher without one.
func _build_print(y: float) -> float:
	var tex: Texture2D = get_meta(&"ring") if has_meta(&"ring") else null
	if tex == null:
		return PRINT_AT.y - PRINT_PX * 0.5
	var round := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in PRINT_CORNERS:  # the ring alone: its picture is a square with the tips of the needles in its corners
		var dir := Vector2.from_angle(TAU * i / PRINT_CORNERS) * 0.5
		round.append((Vector2(0.5, 0.5) + dir) * PRINT_PX)
		uv.append(Vector2(0.5, 0.5) + dir)
	var t := Control.new()
	t.name = "RingPrint"
	t.draw.connect(func() -> void: t.draw_colored_polygon(round, Palette.NO_TINT, uv, tex))
	t.size = Vector2(PRINT_PX, PRINT_PX)
	t.position = PRINT_AT - t.size * 0.5
	t.pivot_offset = t.size * 0.5
	t.rotation_degrees = PRINT_TILT
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(t)
	return y


## The credits the last fight brought. While the page tells them they are its one figure for credits (BGame leaves out what the cell has).
static func stolen(c: BCampaignState) -> int:
	return int(c.last.get("credWin", 0)) + int(c.last.get("credFast", 0)) + int(c.last.get("credOver", 0))


## The log of the fight just won, only what there is to tell: what it took, credits stolen, Heat raised. Returns the y under it.
func _build_hacker_log(y0: float) -> float:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var rec: Dictionary = c.last
	var n: StreetNodeState = s.node(s.cur) if s != null and s.cur >= 0 else null
	var lost: int = maxi(0, _integrity(int(s.hp_at.get(n.layer, s.hp))) - _integrity(s.hp)) if n != null else 0
	var rows: Array[Array] = []  # [row id, what, the value, the value's ink]
	if stolen(c) > 0:
		rows.append(["stolen", "credits stolen", "+$%d" % stolen(c), Palette.CELL_ACID])
	if int(rec.get("heat", 0)) > 0:
		rows.append(["heat", "heat raised", ContentText.signed(int(rec["heat"])), Palette.HARM_INK])
	var y: float = y0
	if lost > 0:
		var took: Label = BNotebookLook.small("%d health lost" % lost, UiTheme.font_px(UiTheme.LABEL), Palette.INK)
		took.name = "Took"
		took.position = Vector2(BNotebookLook.LEFT_X, y)
		_left.add_child(took)
		y += HLOG_STEP
	for r in rows:
		var row := Control.new()
		row.name = "Log_" + String(r[0])
		row.position = Vector2(BNotebookLook.LEFT_X, y)
		row.size = Vector2(BNotebookLook.LEFT_W, HLOG_STEP)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_left.add_child(row)
		row.add_child(BNotebookLook.small(String(r[1]), UiTheme.font_px(UiTheme.LABEL), Palette.INK))
		var v: Label = BNotebookLook.word(String(r[2]), UiTheme.font_px(UiTheme.TITLE), r[3] as Color)
		if r[3] == Palette.CELL_ACID:  # lime as all credits, on paper with a dark rim
			v.add_theme_color_override("font_outline_color", Palette.INK)
			v.add_theme_constant_override("outline_size", LIME_RIM)
		v.position = Vector2(BNotebookLook.LEFT_W - v.get_minimum_size().x, -2.0)
		row.add_child(v)
		y += HLOG_STEP
	return y + UiTheme.SP_S


## The deck as a kraft pocket: "13 + 1 = 14" (the picked cards counted); the terminal's "16 cards" and its upgrade chip.
func _build_pocket(k: StringName) -> void:
	var op: BOperativeState = _runner()
	var n: int = FwStreetAdapter.shown_deck(gs.c, op).size()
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
	var cap: Label = BNotebookLook.word("DECK", UiTheme.font_px(UiTheme.TITLE), ink)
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
			names.append("+%d %s" % [1, _card_word(sel_card)])
		if not o.uq.is_empty() and bool(o.uq["done"]) and sel_uq != "" and sel_uq != "skip":
			taken_in += 1
			names.append("+%d %s" % [1, _card_word(sel_uq)])
	for m in pending_moves():
		if (m.begins_with("card:") or m.begins_with("uniq:")) and not m.ends_with(":skip"):
			adds += 1
			if not _move_inked(o, m):
				pencil += 1
			names.append("+%d %s" % [1, _card_word(m.get_slice(":", 1))])
	adds += taken_in
	var base: int = n - taken_in
	var line := Control.new()
	line.position = Vector2(UiTheme.SP_M, 56)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hpx: int = UiTheme.font_px(UiTheme.HEADING)
	if k == K_TERMINAL or adds == 0:
		line.name = "DeckCount"
		line.add_child(BNotebookLook.word(Counted.of(n, "STICKER"), hpx, ink))
	else:
		var eq := HBoxContainer.new()
		eq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eq.add_theme_constant_override("separation", 0)
		if pencil > 0:  # SC5i: still a selection: pencil, with a question mark
			line.name = "DeckPencil"
			eq.add_child(BNotebookLook.word("%d + %d ?" % [base, adds], hpx, Color(ink, DeckPocket.PENCIL_ALPHA)))
		else:  # final: ink, the total in red
			line.name = "DeckInked"
			eq.add_child(BNotebookLook.word("%d + %d = " % [base, adds], hpx, ink))
			eq.add_child(BNotebookLook.word(str(base + adds), hpx, Palette.KRAFT_RED))
		line.add_child(eq)
	p.add_child(line)
	var chip_text: String = ""
	if k == K_TERMINAL and sel_term == "upgrade" and sel_upg > 0:
		chip_text = "1 STICKER UPGRADED"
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
		for cs in FwStreetAdapter.shown_deck(gs.c, op):
			if keys.size() >= NotebookLook.shared().peek_count:
				break
			var cd: BCardData = null if gs.c.fw_goods else gs.K.card(cs["k"])
			keys.append(cs["k"])
			kinds.append(cd.kind if cd != null else "")
		_pocket.set_peeks(keys, kinds)
	_pocket.position = Vector2(0, p.size.y - _pocket.size.y)
	p.add_child(_pocket)
	p.move_child(_pocket, 0)
	# PTH1 RW3: the DECK pocket is gone from the page: its node stays only as the landing anchor of the pick's flight, moved
	# to the "Slap Stack" dog-ear (top-left of the page), which opens the deck's sticker sheet.
	_pocket.visible = false
	p.visible = false
	var mouth_in_p: Vector2 = _pocket.position + Vector2(_pocket.size.x * 0.5, _pocket.size.y - NotebookLook.shared().pocket_size.y)
	var tab := DogEarTab.new("Deck", false)
	tab.name = "SlapStackTab"
	tab.position = STACK_TAB_AT
	tab.pressed.connect(open_stack)
	_left.add_child(tab)
	p.position = tab.position + tab.size * 0.5 - mouth_in_p


## PTH1 RW3: turns the page over to the deck's sticker sheet (the Slap Stack: every sticker in the deck, their full text).
func open_stack() -> void:
	if _stack_open or gs == null:
		return
	_stack_open = true
	_rebuild()


## Back from the sheet (its dog-ear) to the reward page.
func close_stack() -> void:
	if not _stack_open:
		return
	_stack_open = false
	_rebuild()


func _build_stack_sheet(op: BOperativeState, book: NotebookBook) -> void:
	var ents: Array[Dictionary] = StickerSheet.of_deck(gs, op)
	# PHB3: two equal pages of the book itself (no loose sheet over it); `_stack_page` counts spreads
	var sides: Array[StickerSheet] = []
	for side in 2:
		var pg: Control = book.left_page if side == 0 else book.right_page
		var sh := StickerSheet.new()
		sh.name = "StackSheet" if side == 0 else "StackSheetRight"
		sh.size = pg.size
		sh.mouse_filter = Control.MOUSE_FILTER_PASS
		_stack_page = clampi(_stack_page, 0, maxi(1, ceili(float(ents.size()) / float(StickerSheet.FLAT_COLS * StickerSheet.FLAT_ROWS * 2))) - 1)
		sh.setup_flat("Slap Stack", ents, _stack_page * 2 + side, side == 0)
		sh.back_pressed.connect(close_stack)
		sh.page_turned.connect(func(sp: int) -> void:
			_stack_page = sp
			_rebuild())
		pg.add_child(sh)
		sides.append(sh)
	_stack_sheet = sides[0]


func _card_word(key: String) -> String:
	var d: BCardData = gs.K.card(key)
	if d == null and FwContent.shared().cards.has(key):   # FWB15b: a four-wedge card is named from its own content
		return (FwContent.shared().cards[key] as FwCardData).display_name
	return ContentText.t(d, "display_name") if d != null else key


## THIS PAGE: the checklist of what the page asks (rows tick as picks are made). Returns the y under it.
func _build_checklist(k: StringName, y0: float) -> float:
	var o: StreetOfferState = gs.c.offer
	var s: StreetState = gs.c.street
	_left.add_child(BNotebookLook.section("THIS PAGE", Vector2(BNotebookLook.LEFT_X, y0)))
	var y: float = y0 + 36.0
	var rows: Array[Array] = []  # [text, suffix, ticked]
	if k == K_TERMINAL:
		var imp_name: String = implant_name(o.imp) if o.imp != "" else "none"
		rows.append(["implant: %s" % imp_name, "", sel_term == "implant"])
		rows.append(["upgrade 1 sticker", "", sel_term == "upgrade"])
		if s.hp < s.max_hp:
			rows.append(["restore: +%d Integrity" % gs.ss.heal_gives(gs.K.lv("termHeal")), "", sel_term == "heal"])
		rows.append(["no fight: no Heat", "", true])
	else:
		var sfx: String = ""
		if not o.card_taken and not o.power_pick:
			sfx = "or skip / reroll $%d" % PriceRules.hag(gs.c, PriceRules.reroll_price(o.rerolls, gs.K))
		elif not o.card_taken:
			sfx = "or skip"
		rows.append(["peel 1 sticker", sfx, _card_inked(o)])
		if not o.imps.is_empty() and not o.imp_taken:
			rows.append(["take 1 implant", "next page", _imp_inked(o)])
		if not o.uq.is_empty() and not bool(o.uq["done"]):
			rows.append(["take 1 unique sticker", "next page", _uq_inked(o)])
		if k != K_ROUTER and k != K_ELITE:
			rows.append(["credits + raid assets banked", "", true])
	for r in rows:
		_left.add_child(BNotebookLook.check_row(String(r[0]), String(r[1]), bool(r[2]), Vector2(BNotebookLook.LEFT_X, y)))
		y += CHECK_STEP
	return y + UiTheme.SP_S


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
	var amt: Label = BNotebookLook.word(Counted.of(s.unb_credits, "CREDIT"), UiTheme.font_px(UiTheme.DISPLAY))
	amt.text = amt.text.to_upper()
	amt.position = Vector2(0, 24)
	p.add_child(amt)
	var st: Control = HandStamp.new("BANKED", "BANKED")  # A2 art: the green hand stamp
	st.position = Vector2(amt.get_minimum_size().x + UiTheme.SP_L, 30)
	p.add_child(st)
	return y + p.size.y + UiTheme.SP_M


## Mid SERVER RACK: the heal the bank gives (rackHeal, not over the max), as health a > b / max.
func _build_rack_heal(y: float) -> void:
	var s: StreetState = gs.c.street
	var now: int = _integrity(s.hp)
	var gain: int = gs.ss.heal_gives(gs.K.lv("rackHeal"))
	var p := Control.new()
	p.name = "RackHeal"
	p.position = Vector2(BNotebookLook.LEFT_X, y)
	p.size = Vector2(BNotebookLook.LEFT_W, 26)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(p)
	items["heal"] = p
	var l: Label = BNotebookLook.word("RESTORE %d" % gain if gain > 0 else "INTEGRITY FULL", UiTheme.font_px(UiTheme.LABEL), BRewardLook.PINK)
	p.add_child(l)
	var r: Label = BNotebookLook.small("Integrity %d > %d / %d" % [now, now + gain, _integrity(s.max_hp)], UiTheme.font_px(UiTheme.BODY), Palette.INK)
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
	return sel_card != "" and (o.card_taken or _sent)


func _imp_inked(o: StreetOfferState) -> bool:
	return sel_imp != "" and (o.imp_taken or _sent)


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
		K_ELITE: return "ELITE DOWN"
		K_RACK_MID: return "RACK TAKEN"
		K_RACK_FINAL: return "SITE CLAIMED"
		K_TERMINAL: return "no fight".to_upper()
	return "ROUTER CLEARED"


const STAMP_ROUTER := "ROUTER CLEARED"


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
		P_IMPS: return "IMPLANT"
		P_UNIQ: return "UNIQUE"
	return "STICKERS"


## A right page's head: the marker title, its print-hand sub-line, the stamp and its note at the right.
func _page_head(pg: Control, title: String, sub: String, k: StringName, note: String) -> void:
	pg.add_child(BNotebookLook.head(title, sub, Vector2(BNotebookLook.RIGHT_X, BNotebookLook.HEAD_Y)))
	if _stamp_key(k) != STAMP_ROUTER:  # PTS1 RW2: no ROUTER CLEARED stamp
		_page_stamp(pg, k)
	if note != "":
		var n: Label = BNotebookLook.small(note, UiTheme.font_px(UiTheme.CAPTION))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.position = Vector2(BNotebookLook.RIGHT_X, BNotebookLook.HEAD_Y + 44.0)
		n.size = Vector2(BNotebookLook.RIGHT_W, 0)
		pg.add_child(n)


## A right page's hand stamp at the head's right.
func _page_stamp(pg: Control, k: StringName) -> void:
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
	var o: Label = BNotebookLook.small("or", UiTheme.font_px(UiTheme.BODY), Palette.INK)
	o.position = Vector2(BNotebookLook.RIGHT_X, y + 6.0)
	pg.add_child(o)


## PTR1 RW7 / RW8: one reward sticker in a box of `box`, nothing under it, no tooltip (the Slap Stack holds the text).
func _reward_sticker(pg: Control, key: String, at: Vector2, box: Vector2 = STICKER_SIZE) -> BRewardSticker:
	# FWB15b: a four-wedge fight's offer (gs.c.offer.loot) holds four-wedge ids, some named like a Takeover card: no Takeover data, so the sticker shows the kit face
	var fw_offer: bool = gs.c.offer != null and not gs.c.offer.loot.is_empty() and UniqueCard.card_of(key) == ""  # a unique finds its card by its data
	var st := BRewardSticker.new().setup(key, 0, null if fw_offer else gs.K.card(key), box, FwContent.of_campaign(gs.c))
	st.position = at
	pg.add_child(st)
	return st


## RAR4 slot cap A: a sticker's rarity halo fades to nothing at the midline between it and its neighbour (half the row's step) and bleeds
## freely up, down and past the row's end slots.
func _cap_row(row: Array[BRewardSticker], step: float) -> void:
	for i in row.size():
		row[i].set_rarity_cap(step * 0.5 if i > 0 else -1.0, step * 0.5 if i < row.size() - 1 else -1.0)


## The x of a row of `n` boxes of width `w` at `step`, centred on the right page.
func _row_x(n: int, step: float, w: float) -> float:
	return BNotebookLook.RIGHT_X + (BNotebookLook.RIGHT_W - (float(maxi(0, n - 1)) * step + w)) * 0.5


func _row_step(n: int, w: float) -> float:
	if n <= 1:
		return w
	return minf(w + UiTheme.SP_M, (BNotebookLook.RIGHT_W - w) / float(n - 1))


## A row's small section word, above its left end.
## Its word; `open`: nothing of this row is chosen. Then it asks, once something else is: CONTINUE would leave it behind.
func _row_word(pg: Control, text: String, y: float, open: bool) -> void:
	var l: Label = BNotebookLook.small(text, UiTheme.font_px(UiTheme.BODY), Palette.INK)
	l.name = "RowWord"
	l.position = Vector2(BNotebookLook.RIGHT_X, y + ROW_WORD_DY)
	pg.add_child(l)
	if open and takes_something():
		pg.add_child(ChoiceAsk.new(l.position + Vector2(-ROW_ASK_X, l.get_minimum_size().y * 0.5), ROW_ASK))  # in the margin: behind the word it lies on a sticker


## PTR1: the right page, every reward at once (no page flips): the programs, the implant chips and the unique programs, each
## in its own row while still open. The REROLL sticker sits over the programs' left end.
func _build_reward(k: StringName) -> void:
	var o: StreetOfferState = gs.c.offer
	var pages: Array[StringName] = _pages_now(o)
	_build_left(k)
	var pg := Control.new()
	pg.name = "Page_rewards"
	pg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(pg)
	if pages.is_empty():
		_page_head(pg, "STICKERS", "sticker pick settled", k, "")
		return
	var note: String = ""
	if o.power_pick:
		note = "POWER stickers"
	# SV1 (SY29 SUPPLY LINES): the page before the first node says who takes the payload; the ordinary moves (card:K / card:skip / reroll) stand
	# AV1: the sentence sits on the note line under the head (on the head's own line it ran off the page)
	if o.supply:
		var supply: String = "SUPPLY LINES: %s takes one sticker before the netrun starts" % o.for_cs
		note = supply if note == "" else supply + "  -  " + note
	_page_head(pg, "TAKE ONE" if pages.has(P_CARDS) else "STICKERS", "", k, note)  # PTS1 RW1: no "peel 1 of N" line
	var y: float = ROW_Y
	var gap := ROW_GAP if pages.size() < 3 else ROW_GAP_ALL
	if pages.has(P_CARDS):
		y = _build_cards_row(pg, o) + gap
	if pages.has(P_IMPS):
		y = _build_imps_row(pg, o, y) + gap
	if pages.has(P_UNIQ):
		y = _build_uniq_row(pg, o, y) + gap
	_build_foot(pg, o, y - gap + FOOT_GAP)


## What the sticker under the mouse does (empty without one), and REROLL under it.
func _build_foot(pg: Control, o: StreetOfferState, y: float) -> void:
	if not o.loot.is_empty() or not (o.uq.get("opts", []) as Array).is_empty():
		_told = BNotebookLook.label("", BNotebookLook.body(), UiTheme.font_px(UiTheme.LABEL), Palette.INK, true)
		_told.name = "Told"
		_told.position = Vector2(BNotebookLook.RIGHT_X, y)
		var high := TOLD_H if (o.uq.get("opts", []) as Array).is_empty() else TOLD_H_UNIQUE
		_told.size = Vector2(BNotebookLook.RIGHT_W, high)
		if _pages_now(o).size() == 1:
			high = TOLD_UNDER.y
			_told.size = TOLD_UNDER
			_told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_told.custom_minimum_size.y = high
		pg.add_child(_told)
		y += high
	if _pages_now(o).has(P_CARDS):
		_build_reroll(pg, o, Vector2(BNotebookLook.RIGHT_X + REROLL_X, y) if y <= REROLL_LOWEST else REROLL_BESIDE)


## While the mouse is on `st`, the foot of the page tells what its sticker does: under it, or after its name where rows lie between.
func _tells(st: BRewardSticker) -> void:
	if st.fw_data == null:
		return
	st.mouse_entered.connect(func() -> void:
		var under := _told.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
		_told.text = FwCardWords.of(st.fw_data) if under else "%s: %s" % [st.fw_data.display_name, FwCardWords.of(st.fw_data)]
		if under:
			var tall := _told.get_theme_font(&"font").get_multiline_string_size(_told.text, HORIZONTAL_ALIGNMENT_CENTER, TOLD_UNDER.x, _told.get_theme_font_size(&"font_size")).y
			_told.size.x = TOLD_UNDER.x if tall <= TOLD_UNDER.y else BNotebookLook.RIGHT_W  # much to say: as wide as the page
			_told.position.x = clampf(st.position.x + (st.size.x - _told.size.x) * 0.5, BNotebookLook.RIGHT_X, BNotebookLook.RIGHT_X + BNotebookLook.RIGHT_W - _told.size.x))
	st.mouse_exited.connect(func() -> void: _told.text = "")


## The programs' row; returns the y under it.
func _build_cards_row(pg: Control, o: StreetOfferState) -> float:
	var n: int = o.cards.size()
	var box := _card_box(o)
	var step: float = _row_step(n, box.x) if o.loot.is_empty() else box.x * FACE_STEP
	var x: float = _row_x(n, step, box.x)
	var top := ROW_Y if o.loot.is_empty() else FACE_ROW_Y
	var row: Array[BRewardSticker] = []
	for i in n:
		var key: String = o.cards[i]
		var st: BRewardSticker = _reward_sticker(pg, key, Vector2(x + float(i) * step, top), box)
		_tells(st)
		st.name = "Card_" + key
		st.set_selected(sel_card == key)
		st.pressed.connect(func() -> void: toggle_move("card:" + key))
		items["card:" + key] = st
		row.append(st)
	_cap_row(row, step)
	return top + box.y


## The box of a sticker in the first row.
func _card_box(o: StreetOfferState) -> Vector2:
	if o.loot.is_empty():
		return STICKER_SIZE
	var side := minf([FACE_BOX, FACE_BOX_ROWS, FACE_BOX_ALL][clampi(_pages_now(o).size(), 1, 3) - 1], BNotebookLook.RIGHT_W / (FACE_STEP * maxf(1.0, o.cards.size())))
	return Vector2(side, side)


## REROLL and its price are one price tag, at the page's foot. Off once a program is picked or sent; the price grey when it is not covered.
func _build_reroll(pg: Control, o: StreetOfferState, at: Vector2) -> void:
	if o.power_pick:
		return
	var pr: int = PriceRules.hag(gs.c, PriceRules.reroll_price(o.rerolls, gs.K))
	var rr := BTakeTag.new("REROLL", pr, {} if gs.c.purse() >= pr else {"why": StreetSession.WHY_CREDITS}, 0)
	rr.name = "Move_reroll"
	rr.set_meta("move", "reroll")
	rr.hang_at(at)
	rr.disabled = rr.disabled or _card_inked(o) or sel_card != ""
	rr.pressed.connect(func() -> void: intent.emit("reroll"))
	pg.add_child(rr)
	buttons["reroll"] = rr


## SV1 (SY29 carriers): "works for <operative>" for an implant the cell owns; empty otherwise.
func carrier_line(id: String) -> String:
	if gs == null or gs.c == null or not gs.c.imps.has(id):
		return ""
	var o: BOperativeState = gs.c.op(gs.c.carrier_of(id))
	if o == null:
		return ""
	return "works for %s" % o.cs


## An implant chip button (the chip tile on paper; a single halo when picked) of `px` square, with its rarity color, its
## post-it (under it, or `beside` it: so wide) and its tape tags (ImplantChipDress). No tooltip: the post-it is the description.
func _implant_chip(id: String, px: float, on: bool, beside: float = 0.0) -> Button:
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var b := Button.new()
	b.name = "Implant_" + id
	b.flat = true
	b.size = Vector2(px, px)
	b.custom_minimum_size = b.size
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hot: Array = [false]
	var face := Control.new()
	face.size = b.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inset: float = BRewardLook.RING_PX * 3.0
	face.draw.connect(func() -> void:
		var r := Rect2(Vector2(inset, inset - (BRewardLook.LIFT_PX * 0.5 if hot[0] or on else 0.0)), b.size - Vector2(inset, inset) * 2.0)
		var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
		NotebookChip.paint(face, r, letter, d.rarity if d != null else "common", on or hot[0], d.id if d != null else ""))  # the halo is the page's AcidHalo
	b.add_child(face)
	b.tooltip_text = carrier_line(id)
	ImplantChipDress.dress(face, Rect2(Vector2(inset, inset), b.size - Vector2(inset, inset) * 2.0), d, true, beside, beside > 0.0, 0.0, true, 0.0,
		true)  # PTD1 RW14: a brief note, sized to its text
	var note := face.get_node_or_null(ImplantChipDress.POST_NAME) as Control
	if note != null and beside > 0.0:
		note.position.x += IMP_NOTE_CLEAR
	b.mouse_entered.connect(func() -> void:
		hot[0] = true
		face.queue_redraw())
	b.mouse_exited.connect(func() -> void:
		hot[0] = false
		face.queue_redraw())
	return b


## The implant chips' row (IM1 / IM2: a post-it and tape tags on each); returns the y under it.
func _build_imps_row(pg: Control, o: StreetOfferState, y: float) -> float:
	var n: int = o.imps.size()
	_row_word(pg, "IMPLANT", y, not o.imp_taken and sel_imp == "")  # PTD1 RW14: no "take 1 of N"; an OR in grease pen sits between the options
	var w: float = BNotebookLook.RIGHT_W / float(maxi(1, n))
	for i in n:
		var id: String = o.imps[i]
		var chip: Button = _implant_chip(id, IMP_CHIP, sel_imp == id, IMP_NOTE_W if n == 1 else 0.0)
		chip.position = Vector2(BNotebookLook.RIGHT_X + float(i) * w + (w - IMP_CHIP - (IMP_NOTE_W if n == 1 else 0.0)) * 0.5, y)
		chip.pressed.connect(func() -> void: toggle_move("imp:" + id))
		pg.add_child(chip)
		items["imp:" + id] = chip
		if i > 0:
			BPenNote.attach(pg, "ImpOr%d" % i, PackedStringArray(["or".to_upper()]),
				Vector2(BNotebookLook.RIGHT_X + float(i) * w, y + IMP_CHIP * IMP_OR_DY), IMP_OR_STEP)
	return y + (IMP_CHIP if n == 1 else IMP_ROW_H)


## A tier 3 site's UNIQUE pick (RewardRules.unique_roll): the options as stickers; returns the y under the row.
func _build_uniq_row(pg: Control, o: StreetOfferState, y: float) -> float:
	var opts: Array = o.uq["opts"]
	_row_word(pg, "UNIQUE", y, not bool(o.uq["done"]) and sel_uq == "")
	var n: int = opts.size()
	var box := STICKER_SIZE if _pages_now(o).size() < 3 else UNIQUE_SIZE_ALL
	var step: float = _row_step(n, box.x)
	var x: float = _row_x(n, step, box.x)
	var row: Array[BRewardSticker] = []
	for i in n:
		var key: String = String(opts[i])
		var st: BRewardSticker = _reward_sticker(pg, key, Vector2(x + float(i) * step, y), box)
		_tells(st)
		st.name = "Unique_" + key
		st.set_selected(sel_uq == key)
		st.pressed.connect(func() -> void: toggle_move("uniq:" + key))
		items["uniq:" + key] = st
		row.append(st)
	_cap_row(row, step)
	return y + box.y


# ---------------------------------------------------------------- STASH (was the terminal)

## PTD1 ST2: the stash is a scene, not a notebook page: a tiled floor and an open cardboard box seen from above (BStashLook):
## a pile of implants with the offered one on top (its post-it), a torn composition page leaning on the pile with the one
## UPGRADE sticker, a tilted first-aid kit. Hover an option: a grease-pen loop and its words. The choices and rules are the
## terminal's (`implant`, `upgrade:ID`, `heal`; one move, TAKE IT sends it). The deck's anchor is kept (no pocket drawn).
func _build_terminal() -> void:
	var c: BCampaignState = gs.c
	var o: StreetOfferState = c.offer
	var s: StreetState = c.street
	_stack_open = false
	var scene := Control.new()
	scene.name = "Page_terminal"
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(scene)
	if not bool(get_meta(&"room_behind", false)):  # else it lies in the World's room, whose floor is there
		var floor_c: Control = BStashLook.floor_tile(Vector2(REF_W, REF_H))
		floor_c.set_anchors_preset(Control.PRESET_FULL_RECT)
		scene.add_child(floor_c)
	if o.ev_new:  # EV1 (C8): a data event is one torn page of icon rows, not the box
		_event_page = BEventPage.new().setup(gs.ss)
		_event_page.position = EVENT_PAGE_AT
		_event_page.chosen.connect(func(m: String) -> void: intent.emit(m))
		scene.add_child(_event_page)
		return
	var box: Control = BStashLook.box()
	box.pivot_offset = BStashLook.BOX_SIZE * 0.5
	box.scale = Vector2.ONE * STASH_SCALE
	box.position = STASH_AT + STASH_SHIFT + BStashLook.BOX_SIZE * 0.5 * (1.0 - STASH_SCALE)
	scene.add_child(box)
	var mouth: Rect2 = BStashLook.MOUTH
	var letters := PackedStringArray()
	for id in gs.K.implants.keys():
		var d: BImplantData = gs.K.implants[id] as BImplantData
		if d != null and d.build != "" and not letters.has(d.build.substr(0, 1).to_upper()):
			letters.append(d.build.substr(0, 1).to_upper())
	letters.sort()
	box.add_child(BStashLook.pile(mouth, "%s|%d" % [o.imp, s.cur], letters))
	var anchor := Control.new()  # the deck's landing rect: the pack at the box's foot (nothing drawn)
	anchor.name = "Deck"
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.position = STASH_AT + STASH_SHIFT + BStashLook.BOX_SIZE * 0.5 + Vector2(0.0, BStashLook.BOX_SIZE.y * 0.5 * STASH_SCALE)
	anchor.size = Vector2(STASH_ANCHOR, STASH_ANCHOR)
	scene.add_child(anchor)
	_anchors["deck"] = anchor
	_stash_chip(box, o)
	if not c.fw_goods:
		_stash_page(box)
	if s.hp < s.max_hp:
		_stash_kit(box, s)  # offered only when hurt (the rules refuse it at full health)
	if sel_term == "upgrade":
		_stash_picker(scene)
	if _leave_legal():
		var lv: VerbSticker = BVerb.sticker("LEAVE", VerbSticker.Fill.WHITE, float(UiTheme.font_px(UiTheme.HEADING)))
		lv.name = "Move_leave"
		lv.set_meta("move", "leave")
		lv.position = STASH_TAKE_AT + (Vector2.ZERO if _empty_stash() else STASH_LEAVE_OFF) + (CONFIRM_SIZE - lv.size) * 0.5
		lv.pressed.connect(_press_leave)
		scene.add_child(lv)
		items["leave"] = lv


## The shared button of one stash choice over `r` (host px), turned `tilt` radians: its hover pen (loop + words), the press.
func _stash_button(host: Control, id: String, r: Rect2, tilt: float, why: String, words: PackedStringArray) -> Button:
	var b := Button.new()
	b.name = "Choice_" + id
	b.flat = true
	b.position = r.position
	b.size = r.size
	b.pivot_offset = r.size * 0.5
	b.rotation = tilt
	b.disabled = why != ""
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func() -> void: BStashLook.hover(b, words))
	b.mouse_exited.connect(func() -> void: BStashLook.unhover(b))
	b.focus_entered.connect(func() -> void: BStashLook.hover(b, words))
	b.focus_exited.connect(func() -> void: BStashLook.unhover(b))
	b.pressed.connect(func() -> void: select_move(id))
	host.add_child(b)
	items[id] = b
	if why != "":
		var n: Label = BNotebookLook.label(why, BNotebookLook.body(), UiTheme.font_px(UiTheme.BODY), Palette.HARM_INK, true)
		n.name = "Why"
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.position = Vector2(0, r.size.y)
		n.size = Vector2(maxf(r.size.x, STASH_WHY_W), 0)
		b.add_child(n)
	return b


## The offered implant, on top of the pile with its brief post-it.
func _stash_chip(box: Control, o: StreetOfferState) -> void:
	if o.imp == "":  # the rest in the box is no use to us, and with nothing else there the note says so
		if _leave_legal():
			var note: Control = NotebookPieces.post_it(STASH_EMPTY, STASH_EMPTY_NOTE, 0, STASH_EMPTY_TILT, STASH_EMPTY_PX)
			note.name = "Empty"
			note.position = BStashLook.MOUTH.get_center() - STASH_EMPTY_NOTE * 0.5
			box.add_child(note)
		return
	var beside := gs.c.fw_goods  # else the torn page lies there
	var r := Rect2(BStashLook.MOUTH.position + STASH_CHIP_AT - Vector2(STASH_CHIP_LEFT if beside else 0.0, 0.0), Vector2.ONE * STASH_CHIP_BOX)
	var b: Button = _stash_button(box, "implant", r, 0.0, "", PackedStringArray(["Implant"]))
	var d: BImplantData = gs.K.implants.get(o.imp) as BImplantData
	var on: bool = sel_term == "implant"
	var hot: Array = [false]
	var face := Control.new()
	face.name = "TopChip"
	face.size = b.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inset: float = BRewardLook.RING_PX * 3.0
	var chip_r := Rect2(Vector2(inset, inset), b.size - Vector2(inset, inset) * 2.0)
	face.draw.connect(func() -> void:
		var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
		NotebookChip.paint(face, chip_r, letter, d.rarity if d != null else "common", on or hot[0], d.id if d != null else ""))
	b.add_child(face)
	ImplantChipDress.dress(face, chip_r, d, true, STASH_NOTE_W if beside else 0.0, beside, 0.0, true, 0.0, true)
	var note := face.get_node_or_null(ImplantChipDress.POST_NAME) as Control
	if note != null and beside:
		note.position.x += STASH_NOTE_CLEAR
	b.mouse_entered.connect(func() -> void:
		hot[0] = true
		face.queue_redraw())
	b.mouse_exited.connect(func() -> void:
		hot[0] = false
		face.queue_redraw())


## The torn page leaning on the pile with the one UPGRADE sticker; pressing it opens the deck picker.
func _stash_page(box: Control) -> void:
	var why: String = ""
	if not gs.ss.stash_upgrade_why("").is_empty():
		why = BWords.why(gs.ss.stash_upgrade_why(""))
	var r := Rect2(BStashLook.MOUTH.position + STASH_PAGE_AT, STASH_PAGE)
	var b: Button = _stash_button(box, "upgrade", r, deg_to_rad(BStashLook.PAGE_LEAN), why, PackedStringArray(["Upgrade"]))
	var page: Control = BStashLook.torn_page(STASH_PAGE, 1)
	page.rotation = 0.0
	b.add_child(page)
	var tag: VerbSticker = BVerb.sticker("UPGRADE", VerbSticker.Fill.BLUE, STASH_TAG_PX, STASH_TAG_TILT)
	tag.name = "UpgradeSticker"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.position = Vector2((STASH_PAGE.x - tag.size.x) * 0.5, STASH_PAGE.y * STASH_TAG_Y)
	page.add_child(tag)


## The first-aid kit, lower left in the box: heal Integrity.
func _stash_kit(box: Control, s: StreetState) -> void:
	var r := Rect2(BStashLook.MOUTH.position + STASH_KIT_AT, STASH_KIT)
	var _b: Button = _stash_button(box, "heal", r, deg_to_rad(BStashLook.KIT_TILT), "", PackedStringArray(["Heal Integrity"]))
	var kit: Control = BStashLook.medkit(STASH_KIT)
	kit.rotation = 0.0
	_b.add_child(kit)


## PTU1 ST2: the deck picker the UPGRADE sticker opens: the deck's un-upgraded stickers on a torn sheet over the box; one press
## picks the sticker the UPGRADE goes on (TAKE IT sends it).
func _stash_picker(scene: Control) -> void:
	var sheet: Control = BStashLook.torn_page(STASH_PICKER, 3)
	sheet.name = "UpgradePicker"
	sheet.rotation = 0.0
	sheet.position = STASH_PICKER_AT
	scene.add_child(sheet)
	var tag: VerbSticker = BVerb.sticker("UPGRADE", VerbSticker.Fill.BLUE)
	tag.name = "UpgradeSticker"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.position = Vector2((STASH_PICKER.x - tag.size.x) * 0.5, UiTheme.SP_S)
	sheet.add_child(tag)
	var sc := ScrollContainer.new()
	sc.name = "UpgradeTargets"
	sc.position = Vector2(UiTheme.SP_M, tag.size.y + UiTheme.SP_M)
	sc.size = Vector2(STASH_PICKER.x - UiTheme.SP_M * 2.0, STASH_PICKER.y - sc.position.y - UiTheme.SP_M)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(sc)
	var pad := MarginContainer.new()  # room for a lifted (selected) sticker above the first row
	pad.add_theme_constant_override("margin_top", UiTheme.SP_M)
	pad.add_theme_constant_override("margin_left", UiTheme.SP_XS)
	sc.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = 3
	pad.add_child(grid)
	for x in gs.ss.upgrade_targets(gs.ss.runner()):
		var cs: TakeoverCardState = x
		var tgt := BRewardSticker.new().setup(cs.k, 0, gs.K.card(cs.k), STASH_TARGET)
		tgt.name = "Target_%d" % cs.id
		tgt.set_selected(sel_upg == cs.id)
		tgt.pressed.connect(func() -> void: select_move("upgrade:%d" % cs.id))
		grid.add_child(tgt)


# ---------------------------------------------------------------- lost room


func _build_lost() -> void:
	_printout = BLossPrintout.new().setup(gs)
	_printout.position = Vector2((REF_W - _printout.size.x) * 0.5, UiTheme.SP_L)
	_page.add_child(_printout)
	items["continue"] = _printout
