class_name JobPrint
extends Control
## One of somebody's two jobs as a small print without words: what their cards do on the wheel (FIGHT), or what becomes of the corporation's
## truck (RAID). It shows the effect, never the tool. View only; what is drawn for whom is in JobLook and in the rules.

const FIGHT := &"FIGHT"
const RAID := &"RAID"
## What somebody does in a raid who brings no trap of their own: a used one is ready again.
const AGAIN := "AGAIN"
const FAMILIES := "res://content/fourwedge/family/"
const WEDGES := 5
const OURS := 2
## The radius the marks' lines are drawn for.
const STRONG_AT := 11.0

var job: StringName
## The family of cards, or the kind of trap (AGAIN for none).
var what: String
var look := JobLook.shared()
## The size of the letters on its sign, 0 for what fits the print.
var sign_px := 0
var _pic := Rect2()
var _hub := Vector2.ZERO
var _inner := 0.0
var _outer := 0.0


func _init(p_job: StringName, p_what: String, p_size: Vector2, tilt: float = 0.0) -> void:
	job = p_job
	what = p_what
	name = "Job_" + String(job)
	mouse_filter = MOUSE_FILTER_IGNORE
	size = p_size
	pivot_offset = size * 0.5
	rotation_degrees = tilt
	var pic := Control.new()
	pic.name = "Picture"
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.clip_contents = true
	pic.position = Vector2.ONE * look.rim
	pic.size = size - Vector2.ONE * look.rim * 2.0
	_pic = Rect2(Vector2.ZERO, pic.size)
	pic.draw.connect((_wheel if job == FIGHT else _street).bind(pic))
	add_child(pic)
	var tag := Control.new()
	tag.name = "Sign"
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	tag.draw.connect(_sign.bind(tag))
	add_child(tag)


## The family of `o`'s fight cards.
static func fight_of(gs: BCampaignSession, o: BOperativeState) -> String:
	return FwStreetAdapter.loadout(o, PackedStringArray(), 0, FwSeamConfigData.shipped(), FwContent.shared(), FwCampaignMapData.shipped(), gs.c.seed)["family"]


## The families of cards somebody of class `cls` may fight with: one of them is theirs, by the signature they come with.
static func fights_of(cls: String) -> PackedStringArray:
	var out := PackedStringArray()
	var rows := FwCampaignMapData.shipped().talents
	for id: String in FwSignatureDraft.pool(cls):
		var row := FwContent.shared().perks.get(String(rows.get(id, ""))) as FwPerkData
		if row != null and row.family != "" and not out.has(row.family):
			out.append(row.family)
	return out


## What class `cls` brings to a raid first, AGAIN for one that only makes things ready again.
static func raid_of(cls: String) -> String:
	var brings := (load(RaidBData.CONFIG_PATH) as RaidBData).class_of(cls).brings
	return AGAIN if brings.is_empty() else String(brings[0])


## Its one word: what the family of cards or the trap is called where it is met.
func word() -> String:
	if job == FIGHT:
		for file in DirAccess.get_files_at(FAMILIES):
			var family := load(FAMILIES + file.trim_suffix(".remap")) as FwFamilyData
			if family != null and family.proto_id == what:
				return family.display_name
		return ""
	return (load(RaidBData.CONFIG_PATH) as RaidBData).trap_titles.get(what, "TRAP AGAIN")


## True where nobody in the crew of `gs` does this job yet.
func nobody_of(gs: BCampaignSession) -> bool:
	for o: BOperativeState in gs.c.crew:
		if (fight_of(gs, o) if job == FIGHT else raid_of(o.cls)) == what:
			return false
	return true


func _draw() -> void:
	draw_rect(Rect2(Vector2(2, 4), size), Palette.SHADOW)
	draw_rect(Rect2(Vector2.ZERO, size), look.paper)
	draw_rect(Rect2(Vector2.ONE * look.rim, size - Vector2.ONE * look.rim * 2.0), look.night)


## The letters of the sign: smaller on a small print, or `sign_px`.
func _letters() -> int:
	if sign_px > 0:
		return sign_px
	return clampi(roundi(size.x * 0.12), look.sign_least, look.sign_px)


func _sign(on: Control) -> void:
	var font := Palette.display()
	var wide := font.get_string_size(job, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters()).x
	on.draw_set_transform(Vector2(-6, 2), -0.07)
	var r := Rect2(-6, -_letters() * 0.5, wide + 12, _letters() * 1.25)
	on.draw_rect(Rect2(r.position + Vector2(1, 3), r.size), Palette.SHADOW)
	on.draw_rect(r.grow(2), look.paper)
	on.draw_rect(r, look.fight_sign if job == FIGHT else look.raid_sign)
	on.draw_string(font, Vector2(0, _letters() * 0.5), job, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters(), look.sign_ink)


# --- the wheel ---------------------------------------------------------------------------------------------------------------------------

func _wheel(on: Control) -> void:
	var s := _pic.size
	if size.x < look.small and look.strong.has(what):
		on.draw_rect(_pic, look.strong_paper)
		var r := s.y * look.strong_size
		on.draw_set_transform(s * 0.5, 0.0, Vector2.ONE * r / STRONG_AT)  # thicker lines too
		_mark(on, look.strong[what], Vector2.ZERO, STRONG_AT)
		on.draw_set_transform(Vector2.ZERO)
		return
	_outer = s.x * 0.7
	_inner = _outer * 0.26
	_hub = Vector2(s.x * 0.5, _outer + s.y * 0.07)
	for i in WEDGES:
		var a := _side(i) + 0.02
		var b := _side(i + 1) - 0.02
		var ring := PackedVector2Array()
		for k in 9:
			ring.append(_hub + Vector2.from_angle(lerpf(a, b, k / 8.0)) * _outer)
		for k in 9:
			ring.append(_hub + Vector2.from_angle(lerpf(b, a, k / 8.0)) * _inner)
		on.draw_colored_polygon(ring, look.ours[i % look.ours.size()] if i < OURS else look.theirs)
		ring.append(ring[0])
		on.draw_polyline(ring, look.paper if i < OURS else look.theirs_rim, 2.0, true)
	var drawn: Dictionary[String, int] = {}
	for step in look.fight.get(what, PackedStringArray()):
		if step.begins_with("shots@"):
			_shots(on, int(step.get_slice("@", 1)))
		elif step.contains(">"):
			var n: int = drawn.get(step, 0)
			drawn[step] = n + 1
			_arrow(on, int(step.get_slice(">", 0)), int(step.get_slice(">", 1)), n)
		else:
			_mark(on, step.get_slice("@", 0), _middle(int(step.get_slice("@", 1))), _outer * 0.15)


## Where wedge `i` begins.
func _side(i: int) -> float:
	return -PI * 0.5 + lerpf(-0.8, 0.8, float(i) / WEDGES)


func _middle(i: int, far := 0.72) -> Vector2:
	return _hub + Vector2.from_angle((_side(i) + _side(i + 1)) * 0.5) * _outer * far


## The `n`th arrow from one wedge to another, along the hub.
func _arrow(on: Control, from: int, to: int, n: int) -> void:
	var a := _middle(from, 0.48 - 0.1 * n)
	var b := _middle(to, 0.48 - 0.1 * n)
	var bow := _hub + ((a + b) * 0.5 - _hub).normalized() * _outer * (0.36 - 0.11 * n)
	var way := PackedVector2Array()
	for k in 13:
		var t := k / 12.0
		way.append(a.lerp(bow, t).lerp(bow.lerp(b, t), t))
	var ink := look.act if from < OURS else look.hit
	on.draw_polyline(way, Palette.VINYL_INK, 6.0, true)
	_tip(on, b, (b - way[10]).normalized(), Palette.VINYL_INK, 11.0)
	on.draw_polyline(way, ink, 3.0, true)
	_tip(on, b, (b - way[10]).normalized(), ink, 8.0)


## Three shots from our wedge into the same one of theirs, each heavier than the one before.
func _shots(on: Control, to: int) -> void:
	for n in 3:
		var a := _middle(1, 0.42 + 0.2 * n)
		var b := _middle(to, 0.42 + 0.21 * n)
		var px := 2.5 + 1.5 * n
		on.draw_line(a, b, Palette.VINYL_INK, px + 3.0, true)
		on.draw_line(a, b, look.act, px, true)
		_mark(on, "burst", b, _outer * (0.07 + 0.045 * n))


func _tip(on: Control, at: Vector2, dir: Vector2, ink: Color, r: float) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + dir * r, at + dir.orthogonal() * r * 0.8, at - dir.orthogonal() * r * 0.8]), ink)


func _star(at: Vector2, r: float, points: int, deep: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in points * 2:
		out.append(at + Vector2.from_angle(TAU * k / (points * 2.0) - PI * 0.5) * r * (1.0 if k % 2 == 0 else deep))
	return out


func _lines(on: Control, at: Vector2, r: float, ink: Color, px: float, ends: Array[Vector2]) -> void:
	for k in range(0, ends.size(), 2):
		on.draw_line(at + ends[k] * r, at + ends[k + 1] * r, ink, px, true)


func _mark(on: Control, kind: String, at: Vector2, r: float) -> void:
	var ink := look.act
	match kind:
		"burst":
			on.draw_colored_polygon(_star(at, r * 1.25, 8, 0.55), look.hit)
			on.draw_colored_polygon(_star(at, r * 0.7, 8, 0.55), look.paper)
		"shield":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.9, -0.9) * r, at + Vector2(0.9, -0.9) * r, at + Vector2(0.8, 0.3) * r, at + Vector2(0, 1.1) * r, at + Vector2(-0.8, 0.3) * r]), look.sign_ink)
		"crack":
			on.draw_polyline(PackedVector2Array([at + Vector2(-0.3, -1.6) * r, at + Vector2(0.35, -0.6) * r, at + Vector2(-0.35, 0.1) * r, at + Vector2(0.3, 1.5) * r]), look.hit, 4.0, true)
		"clock":
			on.draw_arc(at, r, 0, TAU, 24, look.sign_ink, 3.5, true)
			_lines(on, at, r, look.sign_ink, 3.0, [Vector2.ZERO, Vector2(0, -0.7), Vector2.ZERO, Vector2(0.5, 0.2)])
		"off":
			_lines(on, at, r, look.hit, 5.0, [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)])
		"plus":
			_lines(on, at, r, look.sign_ink, 6.0, [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)])
		"minus":
			_lines(on, at, r, look.hit, 6.0, [Vector2(-1, 0), Vector2(1, 0)])
		"flame":
			RaidBoardGlyphs.trap_glyph(on, "FIRE", at, r, look.sign_ink)
		"bolt":
			RaidBoardGlyphs.site(on, "POWER", at, r * 1.2, look.hit)
		"cross":
			on.draw_arc(at, r, 0, TAU, 28, look.hit, 3.5, true)
			_lines(on, at, r, look.hit, 3.0, [Vector2(-1.5, 0), Vector2(-0.4, 0), Vector2(0.4, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, -0.4), Vector2(0, 0.4), Vector2(0, 1.5)])
		"needle":
			var dir := (at - _hub).normalized()
			_tip(on, _hub + dir * _outer * 1.0, -dir, ink, r * 1.1)
		"swap":
			for turn in 2:
				var from := PI * turn + 0.5
				on.draw_arc(at, r, from, from + PI * 0.7, 12, look.sign_ink, 3.5, true)
				var end := from + PI * 0.7
				_tip(on, at + Vector2.from_angle(end) * r, Vector2.from_angle(end + PI * 0.5), look.sign_ink, r * 0.55)
		"links":
			for side: float in [-1.0, 1.0]:
				_lines(on, at + Vector2(side * 0.55, 0) * r, r, look.sign_ink, 4.0, [Vector2(-0.8, -0.5), Vector2(0.8, -0.5), Vector2(0.8, -0.5), Vector2(0.8, 0.5), Vector2(0.8, 0.5), Vector2(-0.8, 0.5), Vector2(-0.8, 0.5), Vector2(-0.8, -0.5)])
		"bars":
			for n in 3:
				on.draw_rect(Rect2(at + Vector2(-1.2 + 0.85 * n, 0.9 - 0.65 * (n + 1)) * r, Vector2(0.62, 0.65 * (n + 1)) * r), look.hit)
		"aim":
			_tip(on, at + Vector2(0, 0.1) * r, Vector2.DOWN, look.sign_ink, r * 1.1)
			on.draw_rect(Rect2(at + Vector2(-0.3, -1.2) * r, Vector2(0.6, 1.4) * r), look.sign_ink)
		"dots":
			for p: Vector2 in [Vector2(-0.6, 0.4), Vector2(0.6, 0.35), Vector2(0, -0.6)]:
				on.draw_colored_polygon(_star(at + p * r, r * 0.62, 7, 0.62), look.hit)


# --- the street -------------------------------------------------------------------------------------------------------------------------

func _street(on: Control) -> void:
	var s := _pic.size
	var tone := _tone()
	on.draw_colored_polygon(PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(s.x, s.y * 0.44), Vector2(s.x, s.y * 0.94), Vector2(0, s.y)]), look.road)
	for i in 5:
		var x := s.x * (0.02 + 0.22 * i)
		on.draw_line(Vector2(x, s.y * 0.9 - x * 0.04), Vector2(x + s.x * 0.1, s.y * 0.9 - (x + s.x * 0.1) * 0.04), Color(look.paper, 0.45), 2.0, true)
	var at := Vector2(s.x * 0.4, s.y * 0.7)
	var u := s.y * 0.0105
	match what:
		"FOAM":
			_truck(on, at + Vector2(-2, 2), u, -0.12)
			var lather: Array[Vector3] = []
			for q: Vector3 in [Vector3(-34, 14, 13), Vector3(-14, 17, 12), Vector3(8, 16, 14), Vector3(30, 15, 15), Vector3(47, 9, 12), Vector3(42, -7, 10), Vector3(-44, 5, 9), Vector3(56, 17, 9)]:
				lather.append(Vector3(at.x + q.x * u, at.y + q.y * u, q.z * u))
			_lather(on, lather, tone)
		"FIRE":
			_truck(on, at, u, 0.0)
			for q: Vector3 in [Vector3(46, 2, 17), Vector3(58, 6, 13), Vector3(-6, -24, 12), Vector3(18, -22, 9)]:
				RaidBoardGlyphs.trap_glyph(on, "FIRE", at + Vector2(q.x, q.y) * u, q.z * u, tone)
		"JAM":
			_truck(on, at, u, 0.0)
			var post := Vector2(s.x * 0.8, s.y * 0.3)
			on.draw_line(post, Vector2(post.x, s.y * 0.74), look.truck, 4.0)
			on.draw_rect(Rect2(post - Vector2(9, 20) * u, Vector2(18, 44) * u), look.sign_ink)
			on.draw_rect(Rect2(post - Vector2(9, 20) * u, Vector2(18, 44) * u), look.truck, false, 2.0)
			for i in 3:
				on.draw_colored_polygon(_star(post + Vector2(0, -11 + 13 * i) * u, 6.5 * u, 8, 0.93), look.stop if i == 0 else look.road)
		"ORDERS":
			_truck(on, at + Vector2(6, 6) * u, u, 0.0, true)
			var way := PackedVector2Array()
			for k in 15:
				way.append(Vector2(s.x * 0.74, s.y * 0.42) + Vector2.from_angle(PI * 0.5 - PI * k / 14.0) * Vector2(s.x * 0.17, s.y * 0.24))
			way.append(Vector2(s.x * 0.5, s.y * 0.18))
			on.draw_polyline(way, tone, 6.0, true)
			_tip(on, way[-1], Vector2.LEFT, tone, 13.0)
		"DARK":
			_truck(on, at, u, 0.0)
			on.draw_rect(_pic, Color(look.night, 0.6))
			RaidBoardGlyphs.trap_glyph(on, "DARK", Vector2(s.x * 0.8, s.y * 0.3), 14 * u, tone)
		_:
			_truck(on, at + Vector2(-14, 4) * u, u * 0.8, 0.0)
			var c := Vector2(s.x * 0.76, s.y * 0.5)
			RaidBoardGlyphs.trap_glyph(on, "FIRE", c, 13 * u, look.hit)
			on.draw_arc(c, 25 * u, -PI * 0.35, PI * 1.35, 26, look.act, 4.0, true)
			_tip(on, c + Vector2.from_angle(-PI * 0.35) * 25 * u, Vector2.from_angle(-PI * 0.85), look.act, 9.0)


func _tone() -> Color:
	return (load(RaidBoardLookData.CONFIG_PATH) as RaidBoardLookData).trap_color(what)


## Foam as it lies in the raid: one pale heap of lumps, dark at its edge and in hard steps below, no bubbles.
func _lather(on: Control, lumps: Array[Vector3], tone: Color) -> void:
	var pale := tone.lerp(look.foam_pale, 0.6)
	for coat: Array in [[1.14, 0.0, tone.darkened(0.62)], [1.0, 0.0, pale.darkened(0.28)], [0.84, -0.16, pale]]:
		for i in lumps.size():
			var q := lumps[i]
			var ring := PackedVector2Array()
			for k in 9:
				ring.append(Vector2(q.x, q.y + q.z * float(coat[1])) + Vector2.from_angle(TAU * k / 9.0 + i) * q.z * float(coat[0]) * (0.9 + 0.16 * absf(sin(i * 2.3 + k * 1.7))))
			on.draw_colored_polygon(ring, coat[2])


## The corporation's truck from the side, nose to the right (or `back` the way it came).
func _truck(on: Control, at: Vector2, u: float, lean: float, back := false) -> void:
	on.draw_set_transform(at, lean, Vector2(-u if back else u, u))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-40, 14), Vector2(44, 14), Vector2(38, 20), Vector2(-36, 20)]), Palette.SHADOW)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-38, -20), Vector2(12, -20), Vector2(12, 12), Vector2(-38, 12)]), look.truck)
	on.draw_colored_polygon(PackedVector2Array([Vector2(14, -12), Vector2(28, -12), Vector2(38, 0), Vector2(38, 12), Vector2(14, 12)]), look.truck.darkened(0.12))
	on.draw_colored_polygon(PackedVector2Array([Vector2(18, -8), Vector2(26, -8), Vector2(33, 0), Vector2(18, 0)]), look.truck_glass)
	on.draw_rect(Rect2(-38, -4, 50, 5), look.truck_glass)
	for x: float in [-26.0, 24.0]:
		on.draw_colored_polygon(_star(Vector2(x, 13), 8.0, 12, 0.96), look.road.darkened(0.5))
		on.draw_colored_polygon(_star(Vector2(x, 13), 3.5, 8, 0.96), look.truck)
	on.draw_set_transform(Vector2.ZERO)
