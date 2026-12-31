class_name FwFightWords
extends RefCounted
## One plain line for each thing on the fight screen a newcomer cannot read from its picture: a wedge's two numbers, the x2 at a needle, the count in the hub,
## the header's ring and tape, the four rows of the legend. Shown on hover only. Pure reads of the wheel model; changes nothing.

## Up to this share of the way from the hub to the rim stands a wedge's health, over it what it does.
const HEALTH_SHARE := 0.36
## A needle's triangle and its x2: how far out from the rim, and how wide round the needle (frame px, degrees).
const NEEDLE_OUT := 96.0
const NEEDLE_DEG := 9.0
const LEGEND := ["Orange: what you gain with SEND IT.", "Blue: what the corp gains with SEND IT.",
	"White: a hit. It lands on every wedge an arrow points at.", "Orange to a shield: help. Block or health for a wedge of yours."]


## The line for frame point `p`: over the ring, a needle or the hub; "" where nothing is to say.
static func on_wheel(model: Dictionary, p: Vector2) -> String:
	var g: Dictionary = model.get("geometry", {})
	if g.is_empty():
		return ""
	var d := p - Vector2(float(g["cx"]), float(g["cy"]))
	var r := d.length()
	var r0 := float(g["R0"])
	var r1 := float(g["R1"])
	if r < r0:
		return "%d wedges are yours, %d are the corp's. Take them all to win." % [int(model.get("ours_owned", 0)), int(model.get("corp_owned", 0))]
	var deg := rad_to_deg(d.angle())
	if r > r1:
		for n: Dictionary in model.get("needles", []):
			if r < r1 + NEEDLE_OUT and absf(wrapf(deg - float(n["angle_deg"]), -180.0, 180.0)) < NEEDLE_DEG:
				return "x2: the wedge under this needle acts twice."
		return ""
	var slot := posmod(roundi((deg + 90.0) / 30.0), 12)
	for w: Dictionary in model.get("wedges", []):
		if int(w["slot"]) == slot:
			return health_of(w) if r < lerpf(r0, r1, HEALTH_SHARE) else deed_of(w)
	return ""


## What a wedge's inner number says.
static func health_of(w: Dictionary) -> String:
	return "Health %d: at 0 %s." % [int(w["hp"]), "the corp takes this wedge" if String(w["side"]) == "ours" else "this wedge is yours"]


## What a wedge's sign and outer number say.
static func deed_of(w: Dictionary) -> String:
	var whose := "Your" if String(w["side"]) == "ours" else "The corp's"
	var kind := String(w["type"])
	var jam := int((w["statuses"] as Dictionary).get(FwResolver.JAM, 0))
	if jam > 0:
		return "%s %s wedge is jammed: it loses its next %s." % [whose, kind, "action" if jam == 1 else "%d actions" % jam]
	var acts := int(w["acts"])
	if acts == 0:
		return "%s %s wedge does nothing this turn." % [whose, kind]
	return "%s %s wedge: strength %d, acts %s this turn." % [whose, kind, int(w["value"]), {1: "once", 2: "twice"}.get(acts, "%d times" % acts)]


## The line for `p` on the header or the legend (their own 1280x720 frame).
static func on_header(header: FwFightHeader, p: Vector2) -> String:
	var sig := String(header.shown.get("sig", ""))
	if _on(header.ring_node(), p):
		return "The corp still holds %d wedges." % int(header.shown.get("corp", 0))
	if _on(header.tab_node(), p):
		return "Turn %d of this fight." % int(header.shown.get("turn", 1))
	if sig != "" and _on(header.tape_node(), p):
		return "Corp wedges under a needle also put %s on what they hit." % sig
	return ""


static func on_legend(rows: Array[Dictionary], p: Vector2) -> String:
	for row in rows:
		var at := Vector2(float((row["tail"] as Dictionary)["cx"]), float(row["y"]))
		if Rect2(at - Vector2(16.0, 15.0), Vector2(float((row["head"] as Dictionary)["cx"]) - at.x + 32.0, 30.0)).has_point(p):
			return LEGEND[int(row["i"])]
	return ""


static func _on(c: Control, p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, c.size).has_point(c.get_transform().affine_inverse() * p)
