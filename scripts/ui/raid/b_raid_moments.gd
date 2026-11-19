class_name BRaidMoments
extends Control
## SC2 (B-107 raid plates `raid_a_review_route` .. `raid_f_result_lost`, `stop_banner`, NOTES section 1): the five raid
## moments mounted over the raid view, never over art's city, camera or motion. One layer, rebuilt with the view:
## the stop banner (STOP n/m and one chip per stop: current, next, HQ, fell, held; the route's words on hover), the
## verdict chips under it (the rules' own round forecast: HOLDS / FALLS > next xN at a site, "HQ safe" / "HQ -n" at
## the HQ stop), the HQ tape with Heat and credits, the moment stickers (RAID INCOMING; "<site> FELL" with the units
## carried; the HQ stop's "HQ crew only" and one "-1" per unit in; HELD / TARGET ACQUIRED with HQ -n and the credits
## kept) and, in playback, the round bar (ROUND n/m, the tick bar, < 1x 2x > END). The layer reads `data` only (made
## by BRaidView from the session's rules facts) and changes no state; its buttons call the view (Call Down from the
## view's own handlers). Tokens are here so art can re-value them.

## The moment shown (BRaidView.STEP_*).
const STEP_BRIEF := "brief"
const STEP_PLAN := "plan"
## RS1b pass 9 (judge raid_ig12): the breadcrumb's step between stops: U+2192, which the display face (Anton) has.
const ROUTE_ARROW := "→"
const STEP_PLAYBACK := "playback"
const STEP_AFTER := "after"
## Glass of the banner and the round bar, the sticker tilts (degrees), the tape's most segments drawn.
const GLASS := Color(Palette.NET_BG_INNER, 0.9)
const TILT_INCOMING := -4.0
const TILT_RESULT := -5.0
const TILT_STAMP := -9.0
const TAPE_W := 196.0
const TAPE_H := 30.0
const CHIP_PAD := Vector2(8, 3)
const EDGE_PX := 2.0
## The plates' chip colors per stop state, and the moment inks.
const CUR := Palette.PENCIL_PLAN
const END_HQ := Palette.CELL_PINK
const HELD := Palette.CELL_ACID
const FELL := Palette.TEXT_LO
const AMBER := Palette.CRT_AMBER
## Critic r1 (raid 2): at most this many "-1" tiles show, fanned (x step as a share of a tile, tilt degrees) beside
## the HQ's stop; the rest roll into one "HQ -n" sticker. Wax notes sit on a dark backing plate (padding px) and keep
## out of a box round each stop mark (half size, px; the stop's chip stands over its anchor, `STOP_KEEP_LIFT`).
const HQ_IN_TILES := 3
const HQ_IN_STEP := 0.55
const HQ_IN_TILT := 8.0
const HQ_IN_GAP := 44.0
const NOTE_PAD := Vector2(10, 2)
const STOP_KEEP := Vector2(80, 70)
const STOP_KEEP_LIFT := 30.0
## Critic r1 (raid 3): the corp's TARGET ACQUIRED stamp is printed in the corp paper's teal (RaidLook.classified),
## never the player's lime, at this alpha.
const STAMP_ALPHA := 0.75
## Critic r1 (raid_10): where the stamp may print, in order (shares of the board): centre, then the clear corners.
const STAMP_SPOTS: Array[Vector2] = [Vector2(0.5, 0.42), Vector2(0.5, 0.7), Vector2(0.62, 0.72), Vector2(0.38, 0.72), Vector2(0.62, 0.3),
	Vector2(0.38, 0.3)]
## Then the board is scanned on this many steps a side for the first clear spot.
const STAMP_GRID := 6
## The stamp keeps this far (px) over the board's foot, where the result chips (HQ -n, +n cr, HEAT) sit.
const STAMP_FOOT_CLEAR := 110.0

## Facts to draw (BRaidView.moments_data): step, banner (BCampaignRaid.route_banner), banner_words, hq, hq_max,
## heat, credits, after (BCampaignState.after), corp, board (Rect2 of the board in the view), side (the right column the
## round bar takes in playback), playback {round, rounds,
## tick, ticks, speed, playing, leaked}.
var data: Dictionary = {}
## Controls by id (TickPrev, TickPlay, TickFast, TickNext, TickEnd; tests and keys).
var buttons: Dictionary = {}
## The view the round bar's buttons call down into (set_tick / play).
var view: Control = null


func _init() -> void:
	name = "RaidMoments"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Builds every piece of the moment `data` names (Call Down from BRaidView._rebuild).
func build() -> void:
	for ch in get_children():
		ch.queue_free()
		remove_child(ch)
	buttons.clear()
	var board: Rect2 = data.get("board", Rect2(Vector2.ZERO, size))
	var tape_end: float = _build_core_chip(board)
	var banner: Control = _build_banner(board, tape_end)
	var below: float = banner.position.y + banner.size.y + UiTheme.SP_S if banner != null else board.position.y + UiTheme.SP_M
	_build_verdicts(board, below)
	match String(data.get("step", "")):
		STEP_BRIEF:
			_build_brief_stickers(board)
		STEP_PLAYBACK:
			_build_round_bar(board)
			_build_hq_in(board)
		STEP_AFTER:
			_build_result(board)


## The stop banner's state of stop `id` (cur / next / end / fell / held).
static func chip_state(b: Dictionary, id: String, held: bool) -> String:
	var stops: Array = b.get("stops", [])
	var cur: String = String(stops[int(b.get("stop", 1)) - 1]) if int(b.get("stop", 0)) >= 1 and int(b.get("stop", 0)) <= stops.size() else ""
	if (b.get("fell", []) as Array).has(id):
		return "fell"
	if id == cur:
		return "held" if held else "cur"
	if id == RaidRoute.HQ:
		return "end"
	return "next"


# ---------------------------------------------------------------- the CORE chip

## HUD1: the HQ tape and the Heat chip are the HUD bar's (HQ, credits, Heat once, on every screen). What stays is this
## raid's own CORE pool (its glyph is the strip's, not the heart of HQ integrity): while planning (the strip is hidden) a CORE
## chip sits at the board's top left, right under the bar's Heat. Returns the x where the banner may start.
func _build_core_chip(board: Rect2) -> float:
	var x: float = board.position.x + UiTheme.SP_S
	if String(data.get("step", "")) == BRaidView.STEP_PLAN and data.has("core"):
		var core: Control = _stat_chip(tr("CORE"), "%d / %d" % [int(data["core"]), int(data.get("core_max", 0))], HELD,
			tr("CORE %d / %d: this raid's pool, not HQ integrity") % [int(data["core"]), int(data.get("core_max", 0))], RaidLook.shared().glyph_core)
		core.name = "CoreChip"
		core.position = Vector2(x, board.position.y + UiTheme.SP_S)
		add_child(core)
		x += core.size.x
	return x


# ---------------------------------------------------------------- the stop banner

func _build_banner(board: Rect2, tape_end: float) -> Control:
	var b: Dictionary = data.get("banner", {})
	if b.is_empty():
		return null
	var held: bool = String(data.get("step", "")) == STEP_AFTER and bool(data.get("held", false))
	var p := PanelContainer.new()
	p.name = "StopBanner"
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.tooltip_text = String(data.get("banner_words", ""))
	p.add_theme_stylebox_override("panel", BHqLook.glass(BHqLook.cyan(), GLASS))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	p.add_child(row)
	var head := BRewardLook.text(tr("STOP %d/%d") % [int(b["stop"]), int(b["of"])], Palette.display(), UiTheme.font_px(UiTheme.HEADING), BHqLook.cyan())
	head.name = "StopCount"
	row.add_child(head)
	var stops: Array = b.get("stops", [])
	var ribbon: bool = String(data.get("step", "")) == BRaidView.STEP_PLAN and RaidLook.shared().route_ribbon_on
	var then_named: bool = false
	for i in stops.size():
		var id: String = String(stops[i])
		if i > 0:
			row.add_child(BRewardLook.text(ROUTE_ARROW, Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_MID))
		var state: String = chip_state(b, id, held)
		var role: String = ""
		if ribbon:
			role = ribbon_role(id, state, then_named)
			then_named = then_named or role == "THEN"
		var chip := _stop_chip(id, state, role)
		row.add_child(chip)
	add_child(p)
	p.reset_size()
	var x: float = board.position.x + (board.size.x - p.size.x) * 0.5
	p.position = Vector2(maxf(x, tape_end + UiTheme.SP_M), board.position.y + UiTheme.SP_S)
	return p


## RS1b pass 8 (judge raid_ig11, B5's ribbon): the role word of stop `id` in `state` on the plan's breadcrumb: TARGET
## for the stop fought, THEN for the first stop still to come that is not an HQ (`then_named`: one is named already),
## END for our HQ at the route's end; "" otherwise (a fallen or later stop keeps its bare id). Pure.
static func ribbon_role(id: String, state: String, then_named: bool) -> String:
	if state == "cur":
		return "" if id == RaidRoute.HQ else "TARGET"
	if state == "end":
		return "END"
	if state == "next" and not then_named:
		return "THEN"
	return ""


## One stop chip: the plates' legend (cur red fill, next white edge, end pink edge, fell grey struck red, held lime),
## its role word (`role`, B5's ribbon) before the id.
func _stop_chip(id: String, state: String, role: String = "") -> Control:
	var word: String = tr("HQ") if id == RaidRoute.HQ else id
	if role != "":
		word = "%s %s" % [tr(role), word]
	var fill: Color = GLASS
	var edge: Color = Palette.TEXT_HI
	var ink: Color = Palette.TEXT_HI
	match state:
		"cur":
			fill = CUR
			edge = Palette.STICKER_DIE_CUT
			ink = Palette.INK
		"end":
			edge = END_HQ
			ink = END_HQ
		"fell":
			edge = FELL
			ink = FELL
		"held":
			fill = HELD
			edge = Palette.INK
			ink = Palette.INK
	var c := _chip(word, ink, fill, Palette.display(), UiTheme.font_px(UiTheme.LABEL), edge)
	c.name = "Stop_%s" % id
	c.set_meta("state", state)
	if state == "fell":
		c.draw.connect(func() -> void:
			# critic r1 (raid 3, stop_banner spec "fell: grey, struck red"): a crisp red strike with an ink edge, not pencil
			c.draw_line(Vector2(3, c.size.y - 3), Vector2(c.size.x - 3, 3), Palette.INK, 5.0)
			c.draw_line(Vector2(3, c.size.y - 3), Vector2(c.size.x - 3, 3), Palette.HARM, 3.0))
	return c


# ---------------------------------------------------------------- verdict chips (the rules' round forecast)

func _build_verdicts(board: Rect2, y: float) -> void:
	var b: Dictionary = data.get("banner", {})
	var step: String = String(data.get("step", ""))
	if b.is_empty() or step == STEP_AFTER:
		return
	var row := HBoxContainer.new()
	row.name = "Verdicts"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	var px: int = UiTheme.font_px(UiTheme.LABEL)
	var carried: bool = b.has("carry") and int((b["carry"] as Dictionary).get("units", 0)) > 0 and step != STEP_BRIEF
	if bool(b.get("hq_stop", false)):
		# RS1b pass 9 (judge raid_ig12: "merge x16 carried and HQ CREW ONLY into one stop-rules plate"): one glass plate,
		# the carried count in amber and the crew rule after it
		row.add_child(_stop_rules(int(b["carry"]["units"]) if carried else 0, px))
	elif carried:
		row.add_child(_named(_chip(tr("x%d carried") % int(b["carry"]["units"]), Palette.INK, AMBER, Palette.mono(), px), "Carried"))
	if bool(b.get("hq_stop", false)):
		if b.has("reach_hq") and bool(data.get("dev", true)):  # the forecast chips are dev-only in the player view (SC4f)
			var k: int = int(b["reach_hq"])
			row.add_child(_named(_pencil(tr("HQ -%d") % int(b["hq_minus"]), CUR) if k > 0 else _pencil(tr("HQ safe"), HELD), "HqForecast"))
	elif step == STEP_PLAN and bool(data.get("dev", true)):
		if b.has("falls"):
			var fl: Dictionary = b["falls"]
			var nxt: String = tr("HQ") if String(fl["next"]) in [RaidRoute.HQ, ""] else String(fl["next"])
			row.add_child(_named(_chip(tr("FALLS"), Palette.STICKER_DIE_CUT, CUR, Palette.display(), px), "Falls"))
			row.add_child(_named(_pencil(tr("> %s x%d") % [nxt, int(fl["units"])], CUR), "FallsNext"))
		else:
			row.add_child(_named(_chip(tr("HOLDS"), Palette.INK, HELD, Palette.display(), px), "Holds"))
			row.add_child(_named(_pencil(tr("HQ safe"), HELD), "HqForecast"))
	if row.get_child_count() == 0:
		row.free()
		return
	add_child(row)
	row.reset_size()
	row.position = Vector2(board.position.x + (board.size.x - row.size.x) * 0.5, y)


# ---------------------------------------------------------------- moment stickers

func _build_brief_stickers(board: Rect2) -> void:
	var b: Dictionary = data.get("banner", {})
	var fell: Array = b.get("fell", [])
	var st: Control
	if fell.is_empty():
		st = BRewardLook.result_sticker(tr("RAID INCOMING"), CUR, UiTheme.font_px(UiTheme.DISPLAY), TILT_INCOMING)
		st.name = "RaidIncoming"
	else:
		st = BRewardLook.result_sticker(tr("%s FELL") % String(fell[-1]), CUR, UiTheme.font_px(UiTheme.DISPLAY), TILT_INCOMING)
		st.name = "SiteFell"
	st.position = Vector2(board.end.x - st.size.x - UiTheme.SP_L, board.position.y + board.size.y * 0.3)
	add_child(st)
	if b.has("carry"):
		var cy: Dictionary = b["carry"]
		var c := _chip(tr("x%d carried") % int(cy["units"]), Palette.INK, AMBER, Palette.display(), UiTheme.font_px(UiTheme.LABEL))
		c.name = "Carried"
		c.position = st.position + Vector2(UiTheme.SP_M, st.size.y + UiTheme.SP_M)
		add_child(c)
	if bool(b.get("hq_stop", false)):
		var h := BRewardLook.result_sticker(tr("HQ STOP"), END_HQ, UiTheme.font_px(UiTheme.TITLE), -TILT_INCOMING)
		h.name = "HqStop"
		h.position = Vector2(st.position.x, st.position.y - h.size.y - UiTheme.SP_M)
		add_child(h)


## The HQ stop's playback: one "-1" sticker per unit that got in (the round's leaks), at the last tick.
func _build_hq_in(board: Rect2) -> void:
	var b: Dictionary = data.get("banner", {})
	var pb: Dictionary = data.get("playback", {})
	if not bool(b.get("hq_stop", false)) or int(pb.get("tick", 0)) + 1 < int(pb.get("ticks", 0)):
		return
	var n: int = int(pb.get("leaked", 0))
	if n <= 0:
		return
	var box := Control.new()
	box.name = "HqIn"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var x: float = 0.0
	var tall: float = 0.0
	for i in mini(n, HQ_IN_TILES):
		var s: Control = BRewardLook.result_sticker(tr("-1"), CUR, UiTheme.font_px(UiTheme.TITLE), HQ_IN_TILT * (-1.0 if i % 2 == 0 else 1.0))
		s.position = Vector2(x, 0)
		box.add_child(s)
		x += s.size.x * HQ_IN_STEP
		tall = maxf(tall, s.size.y)
	if n > HQ_IN_TILES:
		var sum: Control = _named(BRewardLook.result_sticker(tr("HQ -%d") % int(pb.get("hq_hit", n)), CUR, UiTheme.font_px(UiTheme.TITLE), TILT_INCOMING), "HqInSum")
		sum.position = Vector2(x + UiTheme.SP_M + (box.get_child(0) as Control).size.x * (1.0 - HQ_IN_STEP), 0)
		box.add_child(sum)
		tall = maxf(tall, sum.size.y)
	box.position = Vector2(board.position.x + UiTheme.SP_M, board.position.y + board.size.y * 0.3)
	var hq: Variant = stop_anchor(_hq_index())
	if hq is Vector2:
		# beside the HQ's mark, clear of it, kept on the board
		var at: Vector2 = (hq as Vector2) + Vector2(HQ_IN_GAP, -tall * 0.5)
		box.position = Vector2(clampf(at.x, board.position.x, board.end.x - x - UiTheme.SP_L * 4.0), clampf(at.y, board.position.y, board.end.y - tall))


func _build_result(board: Rect2) -> void:
	var a: Dictionary = data.get("after", {})
	if a.is_empty():
		return
	var center := Vector2(board.position.x + board.size.x * 0.5, board.position.y + board.size.y * 0.42)
	if bool(data.get("held", false)):
		var st: Control = BRewardLook.result_sticker(tr("HELD"), HELD, UiTheme.font_px(UiTheme.DISPLAY), TILT_RESULT)
		st.name = "ResultHeld"
		st.position = center - st.size * 0.5
		add_child(st)
		var off := _pencil(tr("route called off"), Palette.TEXT_HI)
		off.name = "RouteCalledOff"
		add_child(off)
		off.reset_size()
		off.position = _clear_spot(board, off.size, [st.position + Vector2(0, st.size.y + UiTheme.SP_M),
			st.position + Vector2(0, -off.size.y - UiTheme.SP_M), st.position + Vector2(st.size.x + UiTheme.SP_M, (st.size.y - off.size.y) * 0.5),
			st.position + Vector2(-off.size.x - UiTheme.SP_M, (st.size.y - off.size.y) * 0.5)])
	else:
		var corp: String = String(data.get("corp", "")).to_upper()
		var ink: Color = Palette.corp_color(StringName(String(data.get("corp", "")).to_lower()))
		var stp := _corp_stamp(tr("TARGET ACQUIRED"), "%s . %s" % [corp, tr("FIELD OPERATIONS . VERIFIED")] if corp != "" else tr("FIELD OPERATIONS . VERIFIED"),
			Color(RaidLook.shared().classified, STAMP_ALPHA))
		stp.name = "TargetAcquired"
		stp.position = center - stp.size * 0.5
		# SC2b (A-159 item 3): the stamp, tilted, stays inside the board, so the report in the right column never meets it.
		var reach: float = stp.size.x * 0.5 * (1.0 + absf(sin(deg_to_rad(TILT_STAMP)))) + UiTheme.SP_M
		stp.position.x = clampf(stp.position.x, board.position.x + reach - stp.size.x * 0.5, board.end.x - reach - stp.size.x * 0.5)
		# critic r1 (raid_10): the stamp keeps off the stop marks and their chips (FELL, END . HQ): the first clear spot of
		# a fixed list (shares of the board, `STAMP_SPOTS`), its tilted box grown by its reach
		var half := Vector2(reach, stp.size.y * 0.5 + stp.size.x * 0.5 * absf(sin(deg_to_rad(TILT_STAMP))))
		# the stamp's field: the board under the top band the banner, tape and verdicts take (the stop chips' own clear)
		var field: Rect2 = board.grow_individual(0.0, -RaidLook.shared().stop_label_top_clear, 0.0, -STAMP_FOOT_CLEAR)
		var spots: Array = []
		for k in STAMP_SPOTS:
			spots.append(field.position + field.size * (k as Vector2) - half)
		# then a fixed grid over the board, nearest the preferred spot first (ties: top row, then left)
		var grid: Array = []
		for gy in STAMP_GRID + 1:
			for gx in STAMP_GRID + 1:
				grid.append(field.position + (field.size - half * 2.0) * Vector2(float(gx), float(gy)) / float(STAMP_GRID))
		var pref: Vector2 = spots[0]
		grid.sort_custom(func(u: Vector2, w: Vector2) -> bool:
			var du: float = u.distance_squared_to(pref)
			var dw: float = w.distance_squared_to(pref)
			if not is_equal_approx(du, dw):
				return du < dw
			return u.y < w.y if not is_equal_approx(u.y, w.y) else u.x < w.x)
		spots.append_array(grid)
		var spot: Vector2 = _least_covered(field, half * 2.0, spots)
		stp.position = spot + half - stp.size * 0.5
		add_child(stp)
		var x: float = board.end.x - UiTheme.SP_L
		for id in _lost_sites(a):
			var ps: Control = BRewardLook.paper_sticker(String(id), GLASS, ink, corp, TILT_INCOMING)
			ps.name = "Lost_%s" % String(id)
			x -= ps.size.x + UiTheme.SP_M
			ps.position = Vector2(x, board.position.y + board.size.y * 0.18)
			var stops: Array = (data.get("banner", {}) as Dictionary).get("stops", [])
			var at: Variant = stop_anchor(stops.find(String(id)))
			if at is Vector2:
				ps.position = (at as Vector2) - ps.size * 0.5  # art's seam: the sticker sits on its stop on the city
			add_child(ps)
	var row := Control.new()
	row.name = "ResultChips"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hq_dmg: int = int(a.get("hqDmg", 0))
	if hq_dmg > 0:
		row.add_child(_named(BRewardLook.result_sticker(tr("HQ -%d") % hq_dmg, CUR, UiTheme.font_px(UiTheme.TITLE), TILT_INCOMING), "HqMinus"))
	var kept: int = BRaidFacts.credits_kept(a)
	if kept > 0:
		row.add_child(_named(BRewardLook.result_sticker(tr("+%d cr") % kept, HELD, UiTheme.font_px(UiTheme.TITLE), -TILT_INCOMING), "CreditsKept"))
	if int(a.get("heatAfter", 0)) != int(a.get("heat", 0)):
		row.add_child(_named(_chip(tr("HEAT %d > %d") % [int(a.get("heat", 0)), int(a.get("heatAfter", 0))], Palette.HEAT_FLAGGED, GLASS,
			Palette.display(), UiTheme.font_px(UiTheme.LABEL)), "HeatMoved"))
	if row.get_child_count() == 0:
		row.free()
		return
	# laid out by hand: the stickers carry their own sizes and tilts (a container squeezed them onto each other)
	var tall: float = 0.0
	for ch in row.get_children():
		tall = maxf(tall, (ch as Control).size.y)
	var rx: float = 0.0
	for ch in row.get_children():
		(ch as Control).position = Vector2(rx, (tall - (ch as Control).size.y) * 0.5)
		rx += (ch as Control).size.x + UiTheme.SP_M
	row.position = Vector2(board.position.x + UiTheme.SP_L, board.end.y - tall - UiTheme.SP_L * 2.0)
	row.size = Vector2(rx, tall)
	add_child(row)


## SEAM (art lane B, A-159: the raid city's stop marks): where stop `i` of the route is on the screen, in this layer's
## space, or null. A no-op until the view answers `stop_screen_pos(i) -> Vector2`; the stickers then anchor to it.
func stop_anchor(i: int) -> Variant:
	var skin: Object = view.call("look_skin") if view != null and view.has_method("look_skin") else null
	if i < 0 or skin == null or not skin.has_method("stop_screen_pos"):
		return null
	var p: Variant = skin.call("stop_screen_pos", i)
	return p if p is Vector2 and is_finite((p as Vector2).x) and is_finite((p as Vector2).y) else null


## SEAM (art lane B): the crew badge's rect for crew id `id` (`crew_rect(id) -> Rect2` on the view), or null. Nothing here
## anchors to it yet; the +XP / LEVEL UP chips and "salvage kept" are art's.
func crew_anchor(id: int) -> Variant:
	var skin: Object = view.call("look_skin") if view != null and view.has_method("look_skin") else null
	if skin == null or not skin.has_method("crew_rect"):
		return null
	var r: Variant = skin.call("crew_rect", id)
	return r if r is Rect2 else null


## The sites the corp took in this raid (the stops that fell, then the target taken / retaken), each once.
static func _lost_sites(a: Dictionary) -> Array:
	var out: Array = []
	for id in a.get("fell", []):
		if id != null and not out.has(String(id)):
			out.append(String(id))
	for key in ["taken", "retaken"]:
		if a.get(key) != null and not out.has(String(a[key])):
			out.append(String(a[key]))
	return out


# ---------------------------------------------------------------- the round bar (playback)

func _build_round_bar(board: Rect2) -> void:
	var pb: Dictionary = data.get("playback", {})
	var p := PanelContainer.new()
	p.name = "RoundBar"
	p.add_theme_stylebox_override("panel", BHqLook.glass(BHqLook.cyan(), GLASS))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	p.add_child(v)
	var head := BRewardLook.text(tr("ROUND %d/%d") % [int(pb.get("round", 1)), maxi(int(pb.get("round", 1)), int(pb.get("rounds", 1)))], Palette.display(),
		UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)
	head.name = "TickLabel"
	v.add_child(head)
	var ticks: int = maxi(1, int(pb.get("ticks", 1)))
	var at: int = int(pb.get("tick", 0))
	var bar := Control.new()
	bar.name = "TickBar"
	bar.custom_minimum_size = Vector2(0, 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var w: float = bar.size.x / float(ticks)
		for i in ticks:
			bar.draw_rect(Rect2(i * w + 1.0, 0, maxf(1.0, w - 2.0), bar.size.y), BHqLook.cyan() if i <= at else Color(BHqLook.cyan(), 0.2)))
	v.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.SP_XS)
	v.add_child(row)
	var fast: bool = bool(pb.get("playing", false)) and float(pb.get("speed", 1.0)) > 1.0
	var one: bool = bool(pb.get("playing", false)) and not fast
	for spec in [["<", "TickPrev", false], [tr("1x"), "TickPlay", one], [tr("2x"), "TickFast", fast], [">", "TickNext", false], [tr("END"), "TickEnd", false]]:
		var b := Button.new()
		b.name = String(spec[1])
		b.text = String(spec[0])
		b.toggle_mode = String(spec[1]) in ["TickPlay", "TickFast"]
		b.button_pressed = bool(spec[2])
		b.add_theme_font_override("font", Palette.display())
		b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
		GlassPanel.style_chip(b, Color(BHqLook.cyan(), 0.6), Palette.TEXT_HI, bool(spec[2]))
		b.add_theme_font_override("font", Palette.display())
		b.custom_minimum_size = Vector2(44, 0)
		var id: String = String(spec[1])
		b.pressed.connect(func() -> void:
			if view != null:
				view.call("round_bar", id))
		buttons[id] = b
		row.add_child(b)
	add_child(p)
	p.reset_size()
	var side: Rect2 = data.get("side", Rect2())
	if side.size.x > p.size.x:
		p.custom_minimum_size.x = side.size.x - UiTheme.SP_M
		p.reset_size()
		p.position = side.position + Vector2(UiTheme.SP_S, 0)
	else:
		p.position = Vector2(board.end.x - p.size.x - UiTheme.SP_S, board.position.y + board.size.y * 0.2)


# ---------------------------------------------------------------- pieces

## A one-line chip: `word` in `font` / `px`, `ink` on `fill`, die-cut `edge` (default the ink).
func _chip(word: String, ink: Color, fill: Color, font: Font, px: int, edge: Color = Palette.INK) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := GlassPanel.new(fill, edge, false, false)
	sb.set_content_margin(SIDE_LEFT, CHIP_PAD.x)
	sb.set_content_margin(SIDE_RIGHT, CHIP_PAD.x)
	sb.set_content_margin(SIDE_TOP, CHIP_PAD.y)
	sb.set_content_margin(SIDE_BOTTOM, CHIP_PAD.y)
	p.add_theme_stylebox_override("panel", sb)
	var l := BRewardLook.text(word, font, px, ink)
	l.name = "Word"
	p.add_child(l)
	p.reset_size()
	return p


## SC5f: a stat chip of the HUD (HEAT, CORE): the word small in the glass's ink, the value large in `col`, on the banner's
## glass with a `col` keyline (the HQ bar's family). Hover says what it is.
func _stat_chip(word: String, value: String, col: Color, tip: String, glyph: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.tooltip_text = tip
	var sb := GlassPanel.new(GLASS, col, false, false)
	sb.set_content_margin(SIDE_LEFT, CHIP_PAD.x)
	sb.set_content_margin(SIDE_RIGHT, CHIP_PAD.x)
	sb.set_content_margin(SIDE_TOP, 1.0)
	sb.set_content_margin(SIDE_BOTTOM, 1.0)
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	p.add_child(row)
	var gtex: Texture2D = RaidGlyphs.texture(RaidLook.shared(), glyph)
	if gtex != null:
		var gr := TextureRect.new()
		gr.name = "Glyph"
		gr.texture = gtex
		gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gr.custom_minimum_size = Vector2.ONE * float(UiTheme.font_px(UiTheme.TITLE))
		gr.modulate = col
		row.add_child(gr)
	var w := BRewardLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
	w.name = "Word"
	row.add_child(w)
	var v := BRewardLook.text(value, Palette.display(), UiTheme.font_px(UiTheme.TITLE), col)
	v.name = "Val"
	row.add_child(v)
	p.reset_size()
	return p


## A wax-pencil label (the plates' "HQ safe", "route called off"), shadowed so it reads on the city.
func _pencil(word: String, ink: Color) -> Label:
	var l := BRewardLook.text(word, Palette.pencil(), UiTheme.font_px(UiTheme.TITLE), ink)
	l.add_theme_color_override("font_outline_color", Palette.PENCIL_SHADOW)
	l.add_theme_constant_override("outline_size", 6)
	# critic r1 (raid 2): a wax note sits on a dark backing plate so it reads over the route's marks
	var sb := StyleBoxFlat.new()
	sb.bg_color = GLASS
	sb.content_margin_left = NOTE_PAD.x
	sb.content_margin_right = NOTE_PAD.x
	sb.content_margin_top = NOTE_PAD.y
	sb.content_margin_bottom = NOTE_PAD.y
	l.add_theme_stylebox_override("normal", sb)
	return l


## The route's HQ stop index in the banner's stops (-1 = none).
func _hq_index() -> int:
	var stops: Array = (data.get("banner", {}) as Dictionary).get("stops", [])
	return stops.find(RaidRoute.HQ)


## Critic r1 (raid 2): the first of `spots` (top-left points, in order) where a box of `sz` stays on `board` and keeps
## out of every stop mark (its anchor and the chip over it); else the first spot.
func _clear_spot(board: Rect2, sz: Vector2, spots: Array) -> Vector2:
	var keep: Array[Rect2] = []
	var stops: Array = (data.get("banner", {}) as Dictionary).get("stops", [])
	for i in stops.size():
		var a: Variant = stop_anchor(i)
		if a is Vector2:
			keep.append(Rect2((a as Vector2) - STOP_KEEP - Vector2(0, STOP_KEEP_LIFT), STOP_KEEP * 2.0))
	for sp in spots:
		var r := Rect2(sp as Vector2, sz)
		if not board.encloses(r):
			continue
		var hit: bool = false
		for k in keep:
			if k.intersects(r):
				hit = true
				break
		if not hit:
			return r.position
	return spots[0]


## Critic r1 (raid_10): of `spots` (top-left points, in order) that keep a box of `sz` on `field`, the one whose box covers
## the least of the stop marks' keep-out boxes (area; the first wins a tie, so a clear spot is the first clear one).
func _least_covered(field: Rect2, sz: Vector2, spots: Array) -> Vector2:
	var keep: Array[Rect2] = []
	var stops: Array = (data.get("banner", {}) as Dictionary).get("stops", [])
	for i in stops.size():
		var a: Variant = stop_anchor(i)
		if a is Vector2:
			keep.append(Rect2((a as Vector2) - STOP_KEEP - Vector2(0, STOP_KEEP_LIFT), STOP_KEEP * 2.0))
	var best: Vector2 = spots[0]
	var best_a: float = INF
	for sp in spots:
		var r := Rect2(sp as Vector2, sz)
		if not field.encloses(r):
			continue
		var cover: float = 0.0
		for k in keep:
			cover += r.intersection(k).get_area()
		if cover < best_a:
			best_a = cover
			best = r.position
	return best


## The corp's TARGET ACQUIRED stamp: a double frame in corp ink with the word and the corp's verification line.
func _corp_stamp(word: String, line: String, ink: Color) -> Control:
	var font: Font = Palette.display()
	var px: int = UiTheme.font_px(UiTheme.DISPLAY)
	var spx: int = UiTheme.font_px(UiTheme.CAPTION)
	var ts := Vector2(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, font.get_ascent(px))
	var lw: float = Palette.mono().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, spx).x
	var p := Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(maxf(ts.x, lw) + UiTheme.SP_L * 2.0, ts.y + spx + UiTheme.SP_M * 3.0)
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(TILT_STAMP)
	p.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, p.size)
		p.draw_rect(r, Color(ink, 0.85), false, 5.0)
		p.draw_rect(r.grow(-8.0), Color(ink, 0.7), false, 2.0)
		p.draw_string(font, Vector2((p.size.x - ts.x) * 0.5, UiTheme.SP_M + ts.y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(ink, 0.9))
		p.draw_string(Palette.mono(), Vector2((p.size.x - lw) * 0.5, p.size.y - UiTheme.SP_M - 2.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, spx, Color(ink, 0.85)))
	return p


## RS1b pass 9: the HQ stop's rules on one plate (`StopRules`): "x<carried> carried" (when any) and "HQ crew only".
func _stop_rules(carried: int, px: int) -> Control:
	var p := PanelContainer.new()
	p.name = "StopRules"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := GlassPanel.new(GLASS, AMBER, false, false)
	sb.set_content_margin(SIDE_LEFT, CHIP_PAD.x * 2.0)
	sb.set_content_margin(SIDE_RIGHT, CHIP_PAD.x * 2.0)
	sb.set_content_margin(SIDE_TOP, CHIP_PAD.y)
	sb.set_content_margin(SIDE_BOTTOM, CHIP_PAD.y)
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	p.add_child(h)
	if carried > 0:
		h.add_child(_named(BRewardLook.text(tr("x%d carried") % carried, Palette.mono(), px, AMBER), "Carried"))
		h.add_child(BRewardLook.text("|", Palette.display(), px, Palette.TEXT_MID))
	h.add_child(_named(BRewardLook.text(tr("HQ crew only"), Palette.display(), px, Palette.TEXT_HI), "HqCrewOnly"))
	p.reset_size()
	return p


func _named(c: Control, nm: String) -> Control:
	c.name = nm
	return c
