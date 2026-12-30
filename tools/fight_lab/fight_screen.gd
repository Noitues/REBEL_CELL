class_name FightScreen
extends Control
## What stands on the glass round the ring in the stand-in fight (1280 x 720): enemy top left, its paper right, us bottom left, the hand
## bottom centre, SEND IT bottom right, the needles, and the free place of the three panels. Shows `show_it`, decides nothing.

const HUB := Vector2(640, 312)
const RIM := 262.0

var show_it: Dictionary = {}:
	set(v):
		show_it = v
		queue_redraw()
## Share of the furniture that is in place (start and end of a fight), and whether the film mark is drawn.
var shown := 1.0:
	set(v):
		shown = v
		queue_redraw()
var needles := 1.0:
	set(v):
		needles = v
		queue_redraw()


func _draw() -> void:
	if show_it.is_empty():
		return
	FightParts.zone(self, Rect2(926, 0, 152, 52), Color(FightLook.PLAN, 0.5))
	FightParts.text(self, Vector2(1002, 26), "PAUSE  HQ  CREW", 15, Color(FightLook.PLAN, 0.8), Color.TRANSPARENT, FightParts.plain())
	if FightLook.PLACEHOLDER:
		FightParts.text(self, Vector2(1212, 14), "PLACEHOLDER LOOK", 13, Color(1, 1, 1, 0.8), Color.BLACK)
	var ws: Array[Dictionary] = show_it["wedges"]
	for n: int in FightRecord.NEEDLES:
		var threat := 0.0
		for i in range(12):
			if posmod(i + roundi(show_it["spin"]), 12) == n:
				threat = ws[i]["threat"]
		var out := Vector2.from_angle(deg_to_rad(-90.0 + 30.0 * n))
		if needles > 0.0:
			var tip := HUB + out * (RIM + 8.0 + 60.0 * (1.0 - needles))
			FightParts.needle(self, tip, -out, threat, maxf(show_it["land"] * threat, 0.0))
			if threat > 0.0:
				var side := Vector2(66, 14) if n == 0 else Vector2(signf(out.x) * 66.0, 34)
				FightParts.text(self, tip + side, "THREAT", int(22 * (1.0 + 0.5 * float(show_it["land"]))), FightLook.HARM, Color.BLACK)
	if shown <= 0.0:
		return
	var off := (1.0 - shown) * 330.0
	_left(-off)
	_right(off)
	_hand(off)
	FightParts.send(self, Vector2(1150, 640) + Vector2(0, off), show_it["press"], show_it["live"])


func _left(x: float) -> void:
	FightParts.zone(self, Rect2(16 + x, 16, 300, 76), FightLook.THEIRS_RIM)
	draw_string(FightParts.bold(), Vector2(28 + x, 50), show_it["enemy"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, FightLook.THEIRS_INK)
	draw_string(FightParts.plain(), Vector2(28 + x, 80), "Turn %d      ours %d   theirs %d" % [show_it["turn"], show_it["ours"], 12 - int(show_it["ours"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, FightLook.PAPER)
	FightParts.zone(self, Rect2(16 + x, 556, 236, 148), FightLook.PINK)
	draw_string(FightParts.bold(), Vector2(28 + x, 586), "OPERATIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, FightLook.PAPER)
	draw_string(FightParts.plain(), Vector2(150 + x, 585), "health %d" % show_it["health"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, FightLook.PAPER)
	for i in range(15):
		draw_rect(Rect2(28 + x + 14.2 * i, 594, 11, 14), FightLook.PINK if i < int(show_it["health"]) else Color(0.25, 0.22, 0.28))
	var y := 634.0
	for h: Dictionary in show_it["helpers"]:
		var free := int(h["uses_left"]) > 0 and int(h["rests"]) == 0
		draw_string(FightParts.plain(), Vector2(28 + x, y), "%s  %s %d%s" % [h["who"], String(h["cls"]).to_lower(), int(h["amount"]), "" if free else ", used"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
			Color(FightLook.PAPER, 1.0 if free else 0.45))
		y += 24.0
	draw_string(FightParts.plain(), Vector2(170 + x, 690), "UNDO  Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, FightLook.PAPER)


func _right(x: float) -> void:
	draw_rect(Rect2(1000 + x, 76, 264, 236), FightLook.PAPER)
	draw_string(FightParts.bold(), Vector2(1016 + x, 108), "ITS ONE RULE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Palette.INK)
	draw_multiline_string(FightParts.plain(), Vector2(1016 + x, 138), show_it["rule"], HORIZONTAL_ALIGNMENT_LEFT, 236, 20, 6, Palette.INK)


func _hand(y: float) -> void:
	var gone: float = show_it["gone"]
	var hand: Array = show_it["hand"]
	var flying: Dictionary = {}
	for c: Dictionary in show_it["cards"]:
		if not bool(show_it["new_hand"]):
			flying[int(c["hand"])] = c
	for i in range(hand.size()):
		var off := i - (hand.size() - 1) * 0.5
		var home := Vector2(640.0 + off * 132.0, 636.0 + absf(off) * 5.0 + y + 210.0 * gone)
		var c: Dictionary = flying.get(i, {})
		if c.is_empty():
			FightParts.card(self, home, off * 0.035, 1.0, hand[i], [], 0, 0.0)
		elif float(c["laid"]) < 1.0:
			var on := HUB + Vector2.from_angle(deg_to_rad(-90.0 + 30.0 * int(c["on"]))) * 190.0
			var side := signf(on.x - HUB.x) if absf(on.x - HUB.x) > 20.0 else 1.0
			var beside := on + Vector2(side * 170.0, 30.0)
			var p := home.lerp(beside, c["fly"]).lerp(on, c["laid"])
			FightParts.card(self, p, off * 0.035, lerpf(1.0, 0.7, c["fly"]) * lerpf(1.0, 0.35, c["laid"]), hand[i], [], 0, 0.0)
