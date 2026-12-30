class_name FightFace
extends Control
## The ring's face of the stand-in fight, drawn 1000 x 1000 into the texture that lies on the ring in the room. Shows `show_it`, decides nothing.

const SIZE := 1000.0

var show_it: Dictionary = {}:
	set(v):
		show_it = v
		queue_redraw()


func _draw() -> void:
	if show_it.is_empty():
		return
	var mid := Vector2(SIZE, SIZE) * 0.5
	draw_circle(mid, 492.0, Color(0.02, 0.02, 0.04))
	var ws: Array[Dictionary] = show_it["wedges"]
	for i in range(12):
		_wedge(mid, i, ws[i])
	draw_circle(mid, FightLook.HUB_R, FightLook.HUB)
	for i in range(9):  # splatter
		draw_circle(mid + Vector2.from_angle(i * 2.4) * (FightLook.HUB_R - 4.0 * (i % 3)), 10.0 + 4.0 * (i % 4), FightLook.HUB)
	for l: Dictionary in show_it["lines"]:
		FightParts.reach(self, mid, _angle(l["from"]), _angle(l["to"]), l["harm"], l["k"], l["alpha"])
	FightParts.text(self, mid + Vector2(0, -92), "TURN %d" % show_it["turn"], 46, FightLook.PAPER)
	FightParts.text(self, mid + Vector2(-62, 8), str(show_it["ours"]), 128, FightLook.PINK)
	FightParts.text(self, mid + Vector2(0, 0), ":", 80, FightLook.PAPER)
	FightParts.text(self, mid + Vector2(62, 8), str(12 - int(show_it["ours"])), 128, FightLook.THEIRS_RIM)
	for i in range(3):
		FightParts.kind_sign(self, "status", mid + Vector2(-44 + 44 * i, 110), 17.0, FightLook.PLAN if i < int(show_it["energy"]) else Color(0.25, 0.25, 0.3), true)


func _angle(i: int) -> float:
	return deg_to_rad(-90.0 + 30.0 * (i + float(show_it["spin"])))


func _wedge(mid: Vector2, i: int, w: Dictionary) -> void:
	var a := _angle(i)
	var turned: float = w["turned"]
	var us: bool = bool(w["us"]) != (turned > 0.5)
	var hot: float = w["hot"]
	var at := mid + Vector2.from_angle(a) * 9.0 * hot
	FightParts.wedge(self, at, a, w["us"], w["kind"], turned, w["dim"])
	if float(w["ring"]) > 0.0:
		_outline(at, a, FightLook.PLAN, 12.0)
	elif hot > 0.0:
		_outline(at, a, Color(1, 1, 1, hot), 10.0)
	elif float(w["threat"]) > 0.0:
		_outline(at, a, Color(FightLook.HARM, w["threat"]), 10.0)
	var ink := FightLook.PAPER if us else FightLook.THEIRS_INK
	var rim := Palette.INK
	var statuses: Dictionary = w["statuses"]
	var skip := int(statuses.get("JAM", 0)) > 0
	var out := func(r: float, deg: float) -> Vector2: return at + Vector2.from_angle(a + deg_to_rad(deg)) * r
	var amount := "" if int(w["amount"]) == 0 else str(w["amount"])
	if int(w["times"]) > 1 and amount != "":
		amount += "×2"
	var faint := 0.45 if skip else 1.0
	FightParts.kind_sign(self, w["kind"], out.call(432.0, -5.6 if amount != "" else 0.0), FightLook.SIGN, Color(ink, faint), us)
	if amount != "":
		FightParts.text(self, out.call(430.0, 6.2), amount, FightLook.AMOUNT - (8 if amount.length() > 1 else 0), FightLook.PLAN if w["carded"] else Color(ink, faint), rim)
	var hp: int = w["hp"]
	var health_r := 345.0 + (14.0 * absf(cos(a)) if not statuses.is_empty() else 0.0)
	var next: int = w["after"]
	if bool(w["plan"]) and (next != hp or bool(w["falls"])):
		var a_at: Vector2 = out.call(health_r, -6.4)
		FightParts.text(self, a_at, str(hp), FightLook.HEALTH - 16, Color(ink, 0.75), rim)
		draw_line(a_at + Vector2(-28, 16), a_at + Vector2(28, -16), FightLook.HARM if next < hp else FightLook.GAIN, 7.0)
		if bool(w["falls"]):
			FightParts.chip(self, out.call(health_r, 6.4), "OURS" if not us else "LOST", FightLook.PLAN if not us else FightLook.HARM, Palette.INK)
		else:
			FightParts.text(self, out.call(health_r, 6.4), str(next), FightLook.HEALTH, FightLook.PLAN, rim)
	else:
		var hit: float = w["hit"]
		var glow := rim
		if hit > 0.0 and turned <= 0.0:
			glow = rim.lerp(FightLook.GAIN.darkened(0.35) if w.get("good", false) else FightLook.HARM, hit)
		FightParts.text(self, out.call(health_r, 0.0), str(hp), int(FightLook.HEALTH * (1.0 + 0.35 * hit)), ink, glow)
	var chips: Array = []
	if int(w["block"]) > 0:
		chips.append(["+%d" % w["block"], FightLook.HELP, Palette.INK])
	for st: String in statuses:
		if int(statuses[st]) > 0:
			chips.append(["%s %d" % [st.left(3), int(statuses[st])], FightLook.JAM if st == "JAM" else FightLook.VIRUS, FightLook.PAPER if st == "JAM" else Palette.INK])
	for k in range(chips.size()):
		FightParts.chip(self, out.call(268.0 + 26.0 * absf(cos(a)), (k - (chips.size() - 1) * 0.5) * 14.0), chips[k][0], chips[k][1], chips[k][2])


func _outline(mid: Vector2, a: float, ink: Color, width: float) -> void:
	var p := FightParts.sector(mid, a, FightLook.INNER + 3.0, FightLook.OUTER - 3.0, 13.6)
	p.append(p[0])
	draw_polyline(p, ink, width)
