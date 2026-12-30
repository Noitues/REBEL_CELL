class_name FightFace
extends Control
## The ring's face of the fight, drawn 1000 x 1000 into the texture that lies on the ring in the room, as on the plates
## (docs/storyboards/plates/fight_*.jpg). The wedges are `look/ring.gdshader`; numbers, chips and pen lie on them. Shows `show_it`,
## decides nothing.

const SIZE := 1000.0
const MID := Vector2(500, 500)

var show_it: Dictionary = {}:
	set(v):
		show_it = v
		_put()
		queue_redraw()

var _plates: ColorRect
var _look: ShaderMaterial


func _init() -> void:
	_look = ShaderMaterial.new()
	_look.shader = load("res://tools/fight_lab/look/ring.gdshader")
	for name: String in ["kinds", "paint", "blend"]:
		var of: Array[Color] = {"kinds": FightLook.THEIRS, "paint": FightLook.PAINT, "blend": FightLook.BLEND}[name]
		_look.set_shader_parameter(name, PackedColorArray(of))
	for one: Array in [["paper", FightLook.PAPER], ["plate", FightLook.PLATE], ["wire", FightLook.WIRE], ["dead", FightLook.DEAD], ["ink", FightLook.INK]]:
		_look.set_shader_parameter(one[0], one[1])
	_look.set_shader_parameter("inner", FightLook.INNER)
	_look.set_shader_parameter("outer", FightLook.OUTER)
	_look.set_shader_parameter("sign_at", FightLook.SIGN)
	_plates = ColorRect.new()
	_plates.size = Vector2(SIZE, SIZE)
	_plates.material = _look
	_plates.show_behind_parent = true
	add_child(_plates)


func _put() -> void:
	_plates.visible = not show_it.is_empty()
	if show_it.is_empty():
		return
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for w: Dictionary in show_it["wedges"]:
		a.append(Vector4(1.0 if w["us"] else 0.0, FightLook.KINDS.find(w["kind"]), w["turned"], w["dim"]))
		b.append(Vector4(w["hot"], int(w["id"]) + 1.0, 1.0 if _dead(w) and not w["kind"] == "null" else 0.0, float(w["hit"]) if float(w["turned"]) <= 0.0 and float(w["hit"]) > 0.8 else 0.0))
	_look.set_shader_parameter("wedge", a)
	_look.set_shader_parameter("more", b)
	_look.set_shader_parameter("spin", show_it["spin"])


static func _dead(w: Dictionary) -> bool:
	return int((w["statuses"] as Dictionary).get("JAM", 0)) > 0 or bool(w["asleep"]) or w["kind"] == "null"


func _draw() -> void:
	if show_it.is_empty():
		return
	var ws: Array[Dictionary] = show_it["wedges"]
	for i in range(12):
		if FightTake.shown_ours(ws[i]):
			_drips(i, ws[i])
	_hub()
	for l: Dictionary in show_it["lines"]:
		_reach(l, FightTake.shown_ours(ws[l["from"]]))
	for i in range(12):
		_wedge(i, ws[i])


func _angle(i: int) -> float:
	return deg_to_rad(-90.0 + 30.0 * (i + float(show_it["spin"])))


## The place `p` (radius, degrees from the middle) on the wedge that stands at `a`.
static func _on(a: float, p: Vector2) -> Vector2:
	return MID + Vector2.from_angle(a + deg_to_rad(p.y)) * p.x


func _hub() -> void:
	for i in range(26):
		var at := MID + Vector2.from_angle(FightParts.jot(i * 1.1) * TAU) * (60.0 + 128.0 * FightParts.jot(i * 2.3))
		draw_circle(at, 1.5 + 4.0 * FightParts.jot(i * 3.7), [FightLook.BLEND[2], FightLook.THEIRS[0], FightLook.OURS, FightLook.VIRUS, Color("#FF3DA8")][i % 5])
	FightParts.text(self, MID + Vector2(0, -76), "TURN %d" % show_it["turn"], 27, FightLook.MUTED, Color.TRANSPARENT, FightParts.mono())
	FightParts.stencil(self, MID + Vector2(-46, -2), str(show_it["ours"]), 80, FightLook.OURS, Color(0.01, 0.01, 0.02))
	FightParts.text(self, MID + Vector2(0, -6), ":", 52, FightLook.MUTED)
	FightParts.text(self, MID + Vector2(48, 0), str(12 - int(show_it["ours"])), 76, FightLook.CORP, Color.TRANSPARENT, FightParts.plain())


## Paint that ran: from the edges of our wedge that hang, straight down; and what flew off its rim.
func _drips(i: int, w: Dictionary) -> void:
	var a := _angle(i)
	var id := int(w["id"]) + 1.0
	var k := FightLook.KINDS.find(w["kind"])
	var shade := 1.0 - float(w["dim"])
	var came := float(w["turned"]) if not bool(w["us"]) else 1.0
	for n in range(7):
		var j := FightParts.jot(id * 7.0 + n)
		var at := Vector2.ZERO
		if n < 4: # one of the two sides
			var side := 14.2 if cos(a) > 0.0 else -14.2
			at = _on(a, Vector2(lerpf(FightLook.INNER + 30.0, FightLook.OUTER - 20.0, j), side))
			if absf(cos(a)) < 0.3:
				continue
		else:
			at = _on(a, Vector2(FightLook.OUTER - 4.0 if sin(a) > 0.0 else FightLook.INNER + 4.0, lerpf(-12.0, 12.0, j)))
		if (at - MID).length() > 478.0 and at.y > 940.0:
			continue
		var long := (8.0 + 26.0 * FightParts.jot(id * 3.0 + n * 5.0)) * came
		var ink := (FightLook.PAINT[k] if n % 3 != 0 else FightLook.BLEND[k]) * Color(shade, shade, shade)
		draw_line(at - Vector2(0, 4), at + Vector2(0, long), FightLook.INK, 10.0)
		draw_circle(at + Vector2(0, long), 7.0, FightLook.INK)
		draw_line(at - Vector2(0, 5), at + Vector2(0, long), ink, 6.0)
		draw_circle(at + Vector2(0, long), 5.0, ink)


## Who reaches whom: the pen's arc through the middle, in the colour of the side that gains.
func _reach(l: Dictionary, us: bool) -> void:
	var a0 := _angle(l["from"])
	var d := wrapf(_angle(l["to"]) - a0, -PI, PI)
	var pts := PackedVector2Array()
	for i in range(int(20.0 * float(l["k"])) + 1):
		var s := i / 20.0
		pts.append(MID + Vector2.from_angle(a0 + d * lerpf(0.06, 0.96, s)) * (FightLook.INNER - 10.0 - minf(46.0, 60.0 * absf(d)) * sin(PI * s)))
	if pts.size() < 2:
		return
	var ink := Color(FightLook.OURS if us else FightLook.CORP, l["alpha"])
	if float(l["k"]) >= 1.0:
		pts.append(MID + Vector2.from_angle(a0 + d) * (FightLook.INNER + 8.0))
		FightParts.pen_arrow(self, pts, ink, 7.0 if l["harm"] else 5.0, float(l["from"]) + 1.0)
	else:
		FightParts.pen(self, pts, ink, 7.0 if l["harm"] else 5.0, float(l["from"]) + 1.0)


func _wedge(i: int, w: Dictionary) -> void:
	var a := _angle(i)
	var turned: float = w["turned"]
	if turned > 0.0 and turned < 0.5:
		return
	var us := FightTake.shown_ours(w)
	var bright := 1.0 - 0.75 * float(w["dim"])
	var white := FightLook.WHITE * Color(bright, bright, bright)
	var kind: String = w["kind"]
	var statuses: Dictionary = w["statuses"]
	var plan: bool = w["plan"]
	var falls: bool = plan and bool(w["falls"])
	if not us:
		FightParts.text(self, _on(a, FightLook.LABEL), FightLook.SHORT[kind], 24, (FightLook.THEIRS[FightLook.KINDS.find(kind)] if not _dead(w) else FightLook.DEAD) * Color(bright, bright, bright), Color.TRANSPARENT, FightParts.mono())
	if _dead(w) and kind != "null":
		var word := "JAMMED" if int(statuses.get("JAM", 0)) > 0 else String(show_it["asleep"])
		FightParts.text(self, _on(a, FightLook.SIGN), word, 25, FightLook.PAPER * Color(bright, bright, bright), FightLook.PLATE, FightParts.mono(), 9)
	elif int(w["amount"]) > 0 and kind != "null":
		_number(_on(a, FightLook.AMOUNT), ("×%d" if kind == "status" else "%d") % int(w["amount"]), FightLook.AMOUNT_PX if kind != "status" else 66, us, white if not bool(w["carded"]) else FightLook.OURS)
	if not falls: # it loses them with its side
		_chips(a, w, us)
	_health(a, w, us, white, plan and not falls)
	if falls:
		_verdict(a, i, us)
	elif float(w["ring"]) > 0.0:
		_outline(a, FightLook.OURS, i)
	if turned >= 0.5:
		var tilt := 0.0
		if us:
			tilt = wrapf(a + PI * 0.5, -PI * 0.5, PI * 0.5) * 0.5 - 0.16
			FightParts.tape(self, _on(a, Vector2(352.0, 2.0)), "OURS", tilt, 58, minf(1.0, (turned - 0.5) * 4.0))
		else:
			FightParts.stamp(self, _on(a, Vector2(345.0, 4.0)), minf(1.0, (turned - 0.5) * 2.0))
	if float(w["hit"]) > 0.0 and turned <= 0.0:
		_splat(_on(a, FightLook.HEALTH), w["hit"], bool(w.get("good", false)), i)


func _number(at: Vector2, s: String, size: int, us: bool, ink: Color) -> void:
	if us:
		FightParts.stencil(self, at, s, size, ink, FightLook.INK)
	else:
		FightParts.text(self, at, s, int(size * 0.95), ink, ink, FightParts.mono(), 5)


func _health(a: float, w: Dictionary, us: bool, white: Color, plan: bool) -> void:
	var at := _on(a, FightLook.HEALTH)
	var hp := int(w["hp"])
	var next := int(w["after"])
	var grow := 1.0 + 0.3 * float(w["hit"])
	if us:
		FightParts.stencil(self, at, str(hp), int(FightLook.HEALTH_PX * grow), white, FightLook.INK)
	else:
		var wide := 27.0 + 12.0 * maxi(0, str(hp).length() - 1)
		draw_rect(Rect2(at - Vector2(wide, 24), Vector2(wide * 2.0, 48)), FightLook.PLATE)
		draw_rect(Rect2(at - Vector2(wide, 24), Vector2(wide * 2.0, 48)), FightLook.WIRE, false, 2.5)
		FightParts.text(self, at, str(hp), int(43 * grow), white, white, FightParts.mono(), 3)
	if plan and next != hp:
		var gain := (next > hp) == us
		var ink := FightLook.OURS if gain else FightLook.CORP
		FightParts.pen(self, PackedVector2Array([at + Vector2(-27, 15), at + Vector2(27, -15)]), ink, 6.0, a, false)
		var beside := _on(a, FightLook.AFTER)
		draw_circle(beside, 30.0, FightLook.BACK)
		FightParts.pen_word(self, beside, str(next), 58, ink, -0.08)


func _chips(a: float, w: Dictionary, us: bool) -> void:
	var all: Array = []
	if int(w["block"]) > 0:
		all.append(["BLOCK", int(w["block"])])
	var statuses: Dictionary = w["statuses"]
	var names := statuses.keys()
	names.sort_custom(func(x: String, y: String) -> bool: return x < y)
	for st: String in names:
		if int(statuses[st]) > 0:
			all.append([st, int(statuses[st])])
	var size := 1.0 if all.size() == 1 else 0.86
	for k in all.size():
		var mid := _on(a, FightLook.CHIPS + Vector2(24.0 * absf(sin(a)) * (all.size() - 1), 0))
		FightParts.chip(self, mid + Vector2(0, (k - (all.size() - 1) * 0.5) * 48.0), all[k][0], all[k][1], us, 0.06 if us else 0.0, size)


## The pen says that a wedge changes sides: its outline and one word.
func _verdict(a: float, i: int, us: bool) -> void:
	var ink := FightLook.CORP if us else FightLook.OURS
	_outline(a, ink, i)
	FightParts.pen_word(self, _on(a, FightLook.VERDICT), "LOSE" if us else "TAKE", 74, ink, -0.12)


func _outline(a: float, ink: Color, i: int) -> void:
	var p := FightParts.sector(MID, a, FightLook.INNER + 4.0, FightLook.OUTER - 4.0, 14.4)
	p.append(p[0])
	FightParts.pen(self, p, ink, 9.0, i + 1.0)


## A hit bursts on the health it takes; help rings once.
func _splat(at: Vector2, k: float, good: bool, i: int) -> void:
	if good:
		draw_arc(at, 40.0 + 26.0 * (1.0 - k), 0, TAU, 32, Color(FightLook.BLEND[2], k), 6.0)
		return
	for n in 14:
		var out := Vector2.from_angle(TAU * n / 14.0 + i)
		var r := 44.0 + 50.0 * FightParts.jot(n + i * 3.0)
		draw_line(at + out * (r - 16.0 * k), at + out * (r + 14.0), Color(FightLook.HARM, k), 5.0)
		draw_circle(at + out * r * (1.1 + 0.3 * (1.0 - k)), 3.0 + 5.0 * FightParts.jot(n * 7.0), Color(FightLook.HARM, k))
