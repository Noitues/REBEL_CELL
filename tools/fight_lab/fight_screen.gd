class_name FightScreen
extends Control
## What stands on the glass round the ring in the fight (1280 x 720), as on the plates: the enemy top left, what we stole about it right,
## our bench left, us bottom left, the hand bottom centre, SEND IT bottom right, needles and stickers at the rim, and the free place of
## the three panels. Shows `show_it`, decides nothing.

const HUB := Vector2(640, 312)
const RIM := 256.0

var show_it: Dictionary = {}:
	set(v):
		show_it = v
		queue_redraw()
## 0 = no boss; else its phase, 1 to 3.
var phase := 0:
	set(v):
		phase = v
		queue_redraw()
## Share of the furniture that is in place (start and end of a fight).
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
	_rim()
	if shown <= 0.0:
		return
	var off := (1.0 - shown) * 360.0
	draw_rect(Rect2(926, -off, 152, 40), Color(0.02, 0.03, 0.05, 0.7))
	FightParts.text(self, Vector2(1002, 20 - off), "PAUSE  HQ  CREW", 15, FightLook.MUTED, Color.TRANSPARENT, FightParts.mono())
	FightPapers.enemy(self, -off, show_it)
	FightPapers.bench(self, -off, show_it["helpers"])
	FightPapers.operative(self, -off, show_it)
	FightPapers.legend(self, off)
	FightPapers.document(self, off, show_it, phase)
	_hand(off)
	FightParts.send(self, Vector2(1096, 640) + Vector2(0, off), show_it["press"], show_it["live"])
	FightParts.text(self, Vector2(1096, 704 + off), "UNDO  Z", 13, FightLook.MUTED, Color.TRANSPARENT, FightParts.mono())


## The three needles, what they mean for the wedge below, and the stickers of the cards on our wedges.
func _rim() -> void:
	var ws: Array[Dictionary] = show_it["wedges"]
	if needles <= 0.0:
		return
	for i in range(12): # what the can threw past the rim
		if FightTake.shown_ours(ws[i]):
			for k in 7:
				var j := float(ws[i]["id"]) * 9.0 + k
				var a := deg_to_rad(-103.0 + 30.0 * (i + float(show_it["spin"])) + 26.0 * FightParts.jot(j))
				var kind := FightLook.KINDS.find(ws[i]["kind"])
				draw_circle(HUB + Vector2.from_angle(a) * (RIM - 3.0 + 20.0 * pow(FightParts.jot(j + 0.3), 2.0)), 0.8 + 2.0 * FightParts.jot(j + 0.7), (FightLook.BLEND if k % 2 == 0 else FightLook.PAINT)[kind])
	for i in range(12):
		var tags: Array = ws[i]["tags"]
		for k in tags.size():
			var a := deg_to_rad(-90.0 + 30.0 * (i + float(show_it["spin"])) + (k - (tags.size() - 1) * 0.5) * 9.0 + 4.0)
			FightParts.tag(self, HUB + Vector2.from_angle(a) * (RIM + 4.0), tags[k], wrapf(a + PI * 0.5, -PI * 0.5, PI * 0.5) * 0.35, FightTake.shown_ours(ws[i]))
	for n: int in FightRecord.NEEDLES:
		var on: Dictionary = {}
		for i in range(12):
			if posmod(i + roundi(show_it["spin"]), 12) == n:
				on = ws[i]
		var threat: float = on["threat"]
		var out := Vector2.from_angle(deg_to_rad(-90.0 + 30.0 * n))
		var tip := HUB + out * (RIM + 8.0 + 60.0 * (1.0 - needles))
		FightParts.needle(self, tip, -out, threat, maxf(float(show_it["land"]) * threat, 0.0))
		if threat > 0.0:
			var side := Vector2(53, -14) if n == 0 else Vector2(signf(out.x) * 44.0, 22)
			var grow := 1.0 + 0.4 * float(show_it["land"])
			draw_set_transform(tip + side, 0.0, Vector2.ONE * grow)
			draw_rect(Rect2(-31, -8, 62, 16), FightLook.HARM)
			FightParts.text(self, Vector2.ZERO, "THREAT", 13, FightLook.WHITE, Color.TRANSPARENT, FightParts.mono())
			draw_set_transform(Vector2.ZERO)
		elif FightTake.shown_ours(on):
			FightParts.stencil(self, tip + (Vector2(48, -8) if n == 0 else Vector2(signf(out.x) * 46.0, 18)), "×2", 23, FightLook.OURS, FightLook.INK)


func _hand(y: float) -> void:
	var gone: float = show_it["gone"]
	FightParts.text(self, Vector2(406, 601 + y), "HAND", 19, FightLook.OURS)
	var most := int(show_it["energy_max"])
	for i in most:
		var at := Vector2(406 + (i - (most - 1) * 0.5) * 24.0, 641 + y)
		if i < int(show_it["energy"]):
			draw_circle(at, 9.0, FightLook.OURS)
		else:
			draw_arc(at, 8.0, 0, TAU, 20, FightLook.OURS, 1.8)
	FightParts.text(self, Vector2(406, 667 + y), "ENERGY %d / %d" % [show_it["energy"], most], 12, FightLook.MUTED, Color.TRANSPARENT, FightParts.plain())
	var hand: Array = show_it["hand"]
	var flying: Dictionary = {}
	for c: Dictionary in show_it["cards"]:
		if not bool(show_it["new_hand"]):
			flying[int(c["hand"])] = c
	for i in range(hand.size()):
		var home := Vector2(520.0 + i * 99.0, 640.0 + y + 210.0 * gone)
		var c: Dictionary = flying.get(i, {})
		if c.is_empty():
			FightParts.text(self, home + Vector2(-43, -36), str(i + 1), 13, FightLook.MUTED, Color.TRANSPARENT, FightParts.mono())
			FightParts.card(self, home, 0.0, 0.68, hand[i], [], 0, 0.0)
		elif float(c["laid"]) < 1.0:
			var on := HUB + Vector2.from_angle(deg_to_rad(-90.0 + 30.0 * int(c["on"]))) * 190.0
			var side := signf(on.x - HUB.x) if absf(on.x - HUB.x) > 20.0 else 1.0
			var beside := on + Vector2(side * 170.0, 30.0)
			var p := home.lerp(beside, c["fly"]).lerp(on, c["laid"])
			FightParts.card(self, p, side * 0.1 * float(c["fly"]), lerpf(0.68, 1.15, c["fly"]) * lerpf(1.0, 0.35, c["laid"]), hand[i], [], 0, 0.0)
