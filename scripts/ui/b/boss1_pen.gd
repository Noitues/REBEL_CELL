class_name Boss1Pen
extends RefCounted
## BV1: the AUTOCLAVE boss's marks on the Takeover fight screen (b_fight_view.gd), all grease pen (PencilSet) and the wheel's existing
## looks, no new art. Barriers are two pen bars on the fixed slot boundary; the coming quarantine outline (s.b1["out"]) is a pen
## ring round each wedge (a dashed ring for your own wedge), the look-ahead outlines a grey "+n" tag; a sealed wedge carries its seal
## life in pencil. SEND IT's hover adds what the forecast says: the wedges a barrier wipes, the new seals, the next outline.
## Red stays reserved: the inks are blue (barrier), violet (seal / outline), grey (later) and green (nothing).
## Reads fight state, TakeoverBoss1 and the forecast only; never changes state.

const BAR_GAP_PX := 3.0
const BAR_OVER_PX := 34.0
const BAR_IN_PX := 6.0
const SEED := 41
const RING_Y := 0.9
const OWN_RING_GROW := 1.25
const LIFE_DROP := 46.0
const TAG_STEP := 12


## The barrier boundaries in force now (the screen's fixed slots; boundary b lies between slot b and b + 1).
static func barrier_slots(s: TakeoverState, C: TakeoverContent) -> Array:
	return TakeoverBoss1.barriers(s, C) if TakeoverBoss1.on(s) else []


## The outlines of the coming END TURNs (first = the current one), `boss1Look` of them.
static func outlines(s: TakeoverState, C: TakeoverContent) -> Array:
	return TakeoverBoss1.look(s, C.lv("boss1Look"), C) if TakeoverBoss1.on(s) else []


## Seal life left of sealed wedge `i` (END TURNs it stands).
static func life_of(s: TakeoverState, i: int) -> int:
	return int((s.b1["life"] as Dictionary).get(i, 1))


## True when every corp wedge still alive is sealed (END TURN is then the only move).
static func all_corp_sealed(s: TakeoverState) -> bool:
	var any: bool = false
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0:
			any = true
			if not s.sealed.has(i):
				return false
	return any


## Lays the boss marks for the state the wheel shows. `v` is the fight view (its geometry), `pen` its PencilSet, `fc` the forecast,
## `send_hot` SEND IT's hover, `pa` the pencil progress.
static func lay(v: Control, pen: PencilSet, s: TakeoverState, C: TakeoverContent, fc: Dictionary, send_hot: bool, pa: float) -> void:
	if not TakeoverBoss1.on(s):
		return
	var look: DefaceLook = v.look
	var kc: Dictionary = (v.get_script() as GDScript).get_script_constant_map()
	var c: Vector2 = kc["CENTER"]
	for b in barrier_slots(s, C):
		# the boundary between slot b and b + 1 (fixed on the screen; the wheel turns under it)
		var a: float = float(v.call(&"slot_angle", int(b))) + deg_to_rad(float(kc["SLOT_DEG"]) / 2.0)
		var d: Vector2 = Vector2.from_angle(a)
		var n: Vector2 = d.orthogonal() * BAR_GAP_PX
		var r0: float = float(kc["R_IN"]) - BAR_IN_PX
		var r1: float = float(kc["R_OUT"]) + BAR_OVER_PX
		var bars: Array[PackedVector2Array] = [PackedVector2Array([c + d * r0 + n, c + d * r1 + n]),
			PackedVector2Array([c + d * r0 - n, c + d * r1 - n])]
		pen.stroke("b1_bar_%d" % int(b), bars, GreasePencilMark.Ink.BLOCK, pa, 0.0, false, SEED + int(b), true)
	var outs: Array = outlines(s, C)
	for k in outs.size():
		for i in outs[k]:
			var ii: int = int(i)
			if k == 0:
				var own: bool = s.segs[ii].is_ours()
				var rr: float = look.pick_radius * (OWN_RING_GROW if own else 1.0)
				var ring: PackedVector2Array = PencilShapes.hand_circle(v.content_point(ii), Vector2(rr, rr * RING_Y), SEED + ii)
				pen.stroke("b1_out_%d" % ii, [ring] as Array[PackedVector2Array], GreasePencilMark.Ink.ARCANE, pa, 0.0, own, SEED + ii, true)
			else:
				pen.word("b1_look_%d_%d" % [k, ii], "+%d" % k, v.rim_tag(ii, k - 1), TAG_STEP, GreasePencilMark.Ink.GRAY, 1.0, pa)
	for i in s.sealed:
		var ii: int = int(i)
		var life: String = DefaceMarks.value_text(DefaceMarks.MODE_TURNS, life_of(s, ii))
		pen.word("b1_life_%d" % ii, life, v.content_point(ii) + Vector2(0, LIFE_DROP), look.pencil_num_step, GreasePencilMark.Ink.ARCANE, 1.0, pa)
	if send_hot and not fc.is_empty():
		_lay_forecast(v, pen, s, fc, pa)


## SEND IT's hover: the wedges the barriers wipe (blue), the seals it sets (violet), the outline that comes next (grey rings).
static func _lay_forecast(v: Control, pen: PencilSet, s: TakeoverState, fc: Dictionary, pa: float) -> void:
	var ev: TakeoverEvent = fc["ev"]
	var after: TakeoverState = fc["state"]
	for i in ev.b1x:
		pen.word("b1_fw_%d" % int(i), TranslationServer.translate("WIPED"), v.rim_tag(int(i), 0), TAG_STEP, GreasePencilMark.Ink.BLOCK, 1.0, pa)
	for i in after.sealed:
		if not s.sealed.has(i):
			pen.word("b1_fs_%d" % int(i), TranslationServer.translate("SEALS"), v.rim_tag(int(i), 1), TAG_STEP, GreasePencilMark.Ink.ARCANE, 1.0, pa)
	if not after.b1.is_empty():
		for i in after.b1["out"]:
			pen.word("b1_fn_%d" % int(i), TranslationServer.translate("NEXT"), v.rim_tag(int(i), 2), TAG_STEP, GreasePencilMark.Ink.GRAY, 1.0, pa)
