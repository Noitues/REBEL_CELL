class_name BHqIntegrityArt
extends Control
## Campaign B HQ (slice S8b): "HQ integrity shown as damage to the place" (ART_CANDIDATES 3.6). The place is the Cell's
## den from the round 42 HQ room (its NEVER SLEEP neon, the bulb and the rain window; BHqDamageLook.picture_path), shown
## damaged in steps as integrity falls (BHqDamageLook.stage_of, thresholds in `content/config/b_hq_damage_look.tres`):
## 1 cracks on the glass; 2 the neon's second word dies, sparks; 3 tape crossed over broken panes, scorch; 4 the
## lights die. Each step keeps the marks before it, and the Cell's grease pencil tallies the steps fallen (a fifth
## stroke strikes them at integrity 0). The seam stays `set_integrity`; the view reads nothing else and changes no
## state. Every number and colour is the look's.

## The window grid of the stand-in front (columns x rows), drawn only when the picture is missing.
const COLS := 6
const ROWS := 4
var hp: int = 0
var hp_max: int = 1
## The damage stage shown (0 = intact .. look.stage_count()).
var stage: int = 0
var look: BHqDamageLook = BHqDamageLook.shared()
var _picture: Texture2D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true  # cracks and the pencil stay on the picture
	if look != null and ResourceLoader.exists(look.picture_path):
		_picture = load(look.picture_path) as Texture2D


## The seam art keeps: integrity now and its most.
func set_integrity(p_hp: int, p_max: int) -> void:
	hp = p_hp
	hp_max = maxi(1, p_max)
	stage = look.stage_of(hp, hp_max) if look != null else 0
	queue_redraw()


## The grease pencil tally of the stages fallen (art px): one stroke per stage, and a fifth striking them at integrity 0.
func tally_strokes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if look == null or stage <= 0:
		return out
	var h: float = size.y * look.tally_height
	var gap: float = size.x * look.tally_gap
	var o: Vector2 = _at(look.tally_at)
	for i in stage:
		var x: float = o.x + gap * i
		out.append(PackedVector2Array([Vector2(x, o.y), Vector2(x + gap * 0.2, o.y + h)]))
	if hp <= 0:
		out.append(PackedVector2Array([Vector2(o.x - gap * 0.6, o.y + h * 0.75), Vector2(o.x + gap * (stage - 0.2), o.y + h * 0.2)]))
	return out


func _at(share: Vector2) -> Vector2:
	return share * size


func _rect(share: Rect2) -> Rect2:
	return Rect2(share.position * size, share.size * size)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if _picture != null:
		draw_texture_rect(_picture, r, false)
		_draw_damage()
	else:
		_draw_stand_in(r)
	if look != null:
		draw_rect(r, PaletteSkins.chrome(Palette.NET_CYAN), false, look.frame_px)
	PencilSet.show_on(self, tally_strokes(), GreasePencilMark.Ink.THREAT, hp_max * 31 + stage)


func _draw_damage() -> void:
	var L := look
	if stage >= 1:
		for i in mini(stage, L.crack_points.size()):
			_crack(_at(L.crack_points[i]), size.y * L.crack_reach * 2.0, i)
	if stage >= 2:
		var dead := _rect(L.neon_rect) if stage >= 4 else _rect(L.neon_dead_rect)
		draw_rect(dead, L.dead_neon)
		if stage < 4:
			_sparks(dead.position + Vector2(dead.size.x * 0.15, dead.size.y * 0.85), 1)
			_sparks(_at(L.bulb_at), 2)
	if stage >= 3:
		for i in mini(stage - 2, L.tape_panes.size()):
			_tape(_rect(L.tape_panes[i]))
		for i in mini(stage - 2, L.scorch_points.size()):
			_scorch(_at(L.scorch_points[i]), size.y * L.scorch_share)
	if stage >= 4:
		draw_rect(Rect2(Vector2.ZERO, size), L.dark_color)
		draw_circle(_at(L.bulb_at), size.y * L.bulb_share, L.bulb_dead)


## A star break in the glass: `crack_arms` jagged arms out from `c`, each with one kink (deterministic from `k`).
func _crack(c: Vector2, reach: float, k: int) -> void:
	var n: int = look.crack_arms
	for a in n:
		var ang: float = TAU * (float(a) + 0.37 * float(k)) / float(n)
		var len: float = reach * (0.55 + 0.45 * absf(sin(float(a * 7 + k * 3))))
		var mid: Vector2 = c + Vector2.from_angle(ang + 0.25 * sin(float(a + k))) * len * 0.5
		var tip: Vector2 = c + Vector2.from_angle(ang) * len
		draw_polyline(PackedVector2Array([c, mid, tip]), look.crack_color, look.crack_px, true)
	draw_arc(c, reach * 0.22, 0.0, TAU, n * 2, look.crack_color, look.crack_px, true)


## A spark burst at `c`: short rays round it (deterministic from `k`).
func _sparks(c: Vector2, k: int) -> void:
	var n: int = look.spark_rays
	var reach: float = size.y * look.spark_reach * 2.0
	for a in n:
		var ang: float = TAU * float(a) / float(n) + 0.4 * float(k)
		var len: float = reach * (0.5 + 0.5 * absf(cos(float(a * 5 + k))))
		draw_line(c + Vector2.from_angle(ang) * len * 0.3, c + Vector2.from_angle(ang) * len, look.spark_color, look.spark_px, true)


## Tape crossed corner to corner over pane `p`.
func _tape(p: Rect2) -> void:
	var w: float = size.y * look.tape_share
	draw_line(p.position, p.end, look.tape_color, w, true)
	draw_line(Vector2(p.end.x, p.position.y), Vector2(p.position.x, p.end.y), look.tape_color, w, true)


## A scorch: soft rings of soot, darkest at the middle.
func _scorch(c: Vector2, radius: float) -> void:
	var n: int = maxi(1, look.scorch_rings)
	for i in n:
		draw_circle(c, radius * (1.0 - float(i) / float(n)), look.scorch_color)


## The stand-in building front (no picture): lit windows go dark from the top floor down.
func _draw_stand_in(r: Rect2) -> void:
	draw_rect(r, Palette.NIGHT_BLOCK)
	var n: int = COLS * ROWS
	var lit: int = int(round(float(n) * clampf(float(hp) / float(hp_max), 0.0, 1.0)))
	var cw: float = size.x / (COLS + 1)
	var rh: float = size.y / (ROWS + 1)
	var w := Vector2(cw * 0.55, rh * 0.5)
	for i in n:
		var cx: int = i % COLS
		var ry: int = floori(float(i) / COLS)
		var p := Vector2(cw * (cx + 1) - w.x * 0.5, rh * (ry + 1) - w.y * 0.5)
		var on: bool = (n - 1 - i) < lit
		draw_rect(Rect2(p, w), Palette.CRT_AMBER if on else Palette.NIGHT_SKY)
		if not on:
			draw_line(p, p + w, Palette.CORP_REBEL_CELL, 1.5)
