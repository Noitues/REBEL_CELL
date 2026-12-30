class_name FightScreen
extends Control
## What stands on the glass round the ring in the stand-in fight (1280 x 720): enemy top left, its paper right, us bottom left, the hand
## bottom centre, SEND IT bottom right, the needles, and the free place of the three panels. Shows `show_it`, decides nothing.

const HUB := Vector2(640, 292)
const RIM := 246.0

var show_it: Dictionary = {}:
	set(v):
		show_it = v
		queue_redraw()
## Share of the furniture that is in place (start and end of a fight), and whether the film mark is drawn.
var shown := 1.0
var needles := 1.0


func _draw() -> void:
	if show_it.is_empty():
		return
	FightParts.zone(self, Rect2(926, 0, 152, 52), Color(FightLook.PLAN, 0.5))
	FightParts.text(self, Vector2(1002, 26), "PAUSE  HQ  CREW", 15, Color(FightLook.PLAN, 0.8), Color.TRANSPARENT, FightParts.plain())
	if FightLook.PLACEHOLDER:
		FightParts.text(self, Vector2(1212, 14), "PLACEHOLDER LOOK", 13, Color(1, 1, 1, 0.8), Color.BLACK)
	var ws: Array[Dictionary] = show_it["wedges"]
	for n: int in FightExample.NEEDLES:
		var threat := 0.0
		for i in range(12):
			if (i + roundi(show_it["spin"])) % 12 == n:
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
	draw_string(FightParts.bold(), Vector2(28 + x, 50), "NIGHT SHIFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, FightLook.THEIRS_INK)
	draw_string(FightParts.plain(), Vector2(28 + x, 80), "Turn %d      ours %d   theirs %d" % [show_it["turn"], show_it["ours"], 12 - int(show_it["ours"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, FightLook.PAPER)
	FightParts.zone(self, Rect2(16 + x, 556, 236, 148), FightLook.PINK)
	draw_string(FightParts.bold(), Vector2(28 + x, 586), "DRIFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, FightLook.PAPER)
	draw_string(FightParts.plain(), Vector2(150 + x, 585), "health 15", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, FightLook.PAPER)
	for i in range(15):
		draw_rect(Rect2(28 + x + 14.2 * i, 594, 11, 14), FightLook.PINK)
	draw_string(FightParts.plain(), Vector2(28 + x, 634), "ROOK  charge 9, once", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, FightLook.PAPER)
	draw_string(FightParts.plain(), Vector2(28 + x, 658), "HEX  jam, used", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(FightLook.PAPER, 0.45))
	draw_string(FightParts.plain(), Vector2(28 + x, 690), "UNDO  Z          deck 5 / 0", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, FightLook.PAPER)


func _right(x: float) -> void:
	draw_rect(Rect2(1000 + x, 76, 264, 236), FightLook.PAPER)
	draw_string(FightParts.bold(), Vector2(1016 + x, 108), "ITS ONE RULE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Palette.INK)
	var y := 136.0
	for s: String in ["It attacks only every", "second turn, but twice", "as hard. Block then,", "hit it in between."]:
		draw_string(FightParts.plain(), Vector2(1016 + x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Palette.INK)
		y += 25.0
	var hits: bool = int(show_it["turn"]) == 4
	draw_rect(Rect2(1012 + x, 236, 240, 34), Palette.HARM_INK if hits else Color(0.3, 0.32, 0.34))
	FightParts.text(self, Vector2(1132 + x, 253), "NOW IT ATTACKS" if hits else "NOW IT RESTS", 20, FightLook.PAPER)
	draw_string(FightParts.plain(), Vector2(1016 + x, 296), "next turn: rests" if hits else "next turn: attacks", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Palette.INK)


func _hand(y: float) -> void:
	var gone: float = show_it["gone"]
	var fresh: bool = show_it["new_hand"]
	var target := HUB + Vector2.from_angle(deg_to_rad(-90.0 + 30.0 * FightExample.CARD_ON)) * 262.0
	var passing := HUB + Vector2.from_angle(deg_to_rad(-90.0 + 30.0 * FightExample.CARD_PASS)) * 262.0
	for i in range(5):
		var c: Array = FightExample.CARDS[(i + 2) % 5 if fresh else i]
		var home := Vector2(640.0 + (i - 2) * 132.0, 636.0 + absf(i - 2) * 5.0 + y + 210.0 * gone)
		var tilt := (i - 2) * 0.035
		if i == 1 and not fresh:
			if float(show_it["laid"]) >= 1.0:
				continue
			var p := home + Vector2(0, -34) * float(show_it["lift"])
			p = p.lerp(passing + Vector2(54, 74), show_it["to_pass"]).lerp(target + Vector2(-54, 74), show_it["to_on"])
			p = p.lerp(target.lerp(HUB, 0.3), show_it["laid"])
			FightParts.card(self, p, tilt, lerpf(1.0, 0.62, show_it["to_pass"]) * lerpf(1.0, 0.45, show_it["laid"]), c[0], c[1], c[2], 0.0)
		else:
			var held: bool = float(show_it["lift"]) > 0.5 and float(show_it["laid"]) < 1.0
			FightParts.card(self, home, tilt, 1.0, c[0], c[1], c[2], 0.45 if held and not fresh else 0.0)
