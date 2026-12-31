class_name FwGuideModel
extends RefCounted
## FWB36 (engine v25): what the guided first fight shows. Pure reads of the fight and the guide data: the lines of the moment (one at a time on
## the sticker) and the frame point the grease-pen arrow points at. No state, no nodes (Call Down: the screen hands the result to FwGuideOverlay).

## The 1920x1080 frame points the fixed targets sit at (the kit's layout: FwFightView's constants).
const SEND_AT := Vector2(1643, 960)
## How far out on a wedge its number is that the pencil strikes, from the hub to the rim.
const NUMBER_K: float = 0.24
const NEEDLE_R_PAD: float = 4.0
const WEDGE_DEG: float = 30.0
const TOP_DEG: float = -90.0


## The lines of this moment, in reading order: [{at, line}]. A forced step: its `pre` lines one by one, then its own line (the last, the one
## the player acts on). No forced step: the `after` lines of this turn, then the lines that hold until the end. Nothing once the fight is over.
static func lines(s: FwState, c: FwContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not s.guide or c.guide == null or s.outcome != "":
		return out
	var st: Dictionary = FwGuide.step(s, c)
	if not st.is_empty():
		for p in st["pre"]:
			out.append({"at": String(p["at"]), "line": String(p["line"])})
		out.append({"at": String(st["at"]), "line": String(st["line"])})
		return out
	for a in c.guide.after:
		if a.has("t") and int(a["t"]) == s.turn:
			out.append({"at": String(a["at"]), "line": String(a["line"])})
	for a in c.guide.after:
		if not a.has("t"):
			out.append({"at": String(a["at"]), "line": String(a["line"])})
	return out


## Whether the colours of both sides are told: at the first line of the fight.
static func tells_sides(s: FwState, c: FwContent) -> bool:
	return s.guide and c.guide != null and s.outcome == "" and s.gi == 0


## The first card in hand that the guide's own lines never spoke of, once the player plays freely (-1 none): there a right press is taught.
static func new_card(s: FwState, c: FwContent) -> int:
	if not s.guide or c.guide == null or s.outcome != "" or not FwGuide.step(s, c).is_empty():
		return -1
	for h in s.hand.size():
		if not c.guide.deck.has(s.hand[h]):
			return h
	return -1


## A key that changes when the lines change (the overlay starts reading from the first line again).
static func key(s: FwState, c: FwContent) -> String:
	return "%d:%d:%s" % [s.gi, s.turn, "x" if s.outcome != "" else ""]


## The hand card a forced play is about when the line is at the card (-1: none): the pencil goes over it on to its wedge.
static func card_of(at: String, s: FwState, c: FwContent) -> int:
	var st: Dictionary = FwGuide.step(s, c)
	if at != "card" or st.is_empty() or String(st["do"]) != FwGuideData.STEP_PLAY:
		return -1
	return s.hand.find(String(st["k"]))


## The frame point of the arrow's tip for target `at`. `centre`, `r0`, `r1` = the wheel's geometry. A forced play points at the one wedge its card
## goes on.
static func anchor(at: String, s: FwState, c: FwContent, centre: Vector2, r0: float, r1: float) -> Vector2:
	var mid_r: float = (r0 + r1) * 0.5
	match at:
		"card":
			var st: Dictionary = FwGuide.step(s, c)
			if card_of(at, s, c) >= 0:
				return wedge_point(s.pos(int(st["i"]), c.cfg), centre, mid_r)
			return card_point(0)
		"send":
			return SEND_AT
		"forecast":
			return _struck(s, c, centre, lerpf(r0, r1, NUMBER_K))
		"needle":
			var on: Dictionary = FwGuide.step(s, c)  # the needle over the wedge the next line speaks of
			return wedge_point(s.pos(int(on["i"]), c.cfg) if on.has("i") else 0, centre, r1 + NEEDLE_R_PAD)
		"taken":
			return _wedge_where(s, c, centre, mid_r, at, func(i: int, w: FwWedge) -> bool: return w.o == FwFight.OWNER_PLAYER and _was_corp(s, c, i))
		"corp":
			return _wedge_where(s, c, centre, mid_r, at, func(_i: int, w: FwWedge) -> bool: return w.o == FwFight.OWNER_CORP and w.t == "ATTACK")
		"defend":
			return _wedge_where(s, c, centre, mid_r, at, func(_i: int, w: FwWedge) -> bool: return w.o == FwFight.OWNER_PLAYER and w.t == "DEFEND")
		"wheel":  # one of theirs that is still to be taken, not the count in the hub
			return _wedge_where(s, c, centre, mid_r, at, func(_i: int, w: FwWedge) -> bool: return w.o == FwFight.OWNER_CORP)
	return centre


## The centre of hand card `h` (the hand row's layout: HAND_AT, 136 px cards, 12 px gaps).
static func card_point(h: int) -> Vector2:
	return FwFightView.HAND_AT + Vector2(h * (FwHandCard.CARD_PX + FwFightView.HAND_GAP) + FwHandCard.CARD_PX * 0.5, FwHandCard.CARD_PX * 0.5)


## The point at radius `r` on the wedge at wheel position `pos` (0 = the top needle, clockwise).
static func wedge_point(pos: int, centre: Vector2, r: float) -> Vector2:
	var a: float = deg_to_rad(TOP_DEG + pos * WEDGE_DEG)
	return centre + Vector2(cos(a), sin(a)) * r


## The pencilled number beside the wedge that the last forced card went on: a wedge of theirs that it hits.
static func _struck(s: FwState, c: FwContent, centre: Vector2, r: float) -> Vector2:
	var from: int = int((c.guide.steps[maxi(0, s.gi - 1)] as Dictionary).get("i", 0))
	var many: int = s.wedges.size()
	for by: int in [-1, 1]:
		var i: int = posmod(from + by, many)
		if s.wedges[i].o == FwFight.OWNER_CORP:
			return wedge_point(s.pos(i, c.cfg), centre, r)
	return wedge_point(s.pos(from, c.cfg), centre, r)


## Was slot `i` a corp wedge when the fight began (the enemy's layout)?
static func _was_corp(s: FwState, c: FwContent, i: int) -> bool:
	return (c.enemies[s.enemy_id] as FwEnemyData).layout_owner[i] == FwFight.OWNER_CORP


## Of the wedges `pred` takes the one nearest to the note: the pencil crosses as little of the wheel as it can.
static func _wedge_where(s: FwState, c: FwContent, centre: Vector2, r: float, at: String, pred: Callable) -> Vector2:
	var note := FwGuideOverlay.rect_for(at)
	var from := Vector2(note.get_center().x, note.end.y)
	var best := centre
	for i in range(s.wedges.size()):
		if pred.call(i, s.wedges[i]):
			var there := wedge_point(s.pos(i, c.cfg), centre, r)
			if best == centre or there.distance_to(from) < best.distance_to(from):
				best = there
	return best
