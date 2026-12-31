class_name FxFightCtx
extends RefCounted
## ART-FX1 (FX1a): the FxKit context of a fight event, read off the real fight view (BFightView: its seg_point,
## wedge_poly, CENTER / R_IN / R_OUT / SLOT_DEG / CARD and its session `fs`), for the SEND IT playback's beats and a
## card play. View-side only: it reads the view, never the rules; the same beat gives the same context (its seed).

## The SEND IT beat kinds (BFightPlay.K_*) the kit plays, and their events.
const EVENT_OF := {"attack": FxKit.ATTACK, "hit": FxKit.HIT, "shield": FxKit.SHIELD, "shatter": FxKit.SHATTER}
## A shield's tape: its width as a share of the wedge's chord at mid radius, its height (share of the ring's depth),
## and how far above its spot it drops from (share of its height). A card's sticker: its size as a share of the card.
const TAPE_W := 0.8
const TAPE_H := 0.22
const TAPE_DROP := 2.4
const CARD_SHARE := 0.55


## The event of beat kind `kind` (empty when the kit does not play it).
static func event_of(kind: String) -> StringName:
	return EVENT_OF.get(kind, &"")


static func _k(view: Control) -> Dictionary:
	return (view.get_script() as Script).get_script_constant_map()


## The context of a SEND IT beat `b` ({kind, src, tgt, k, ...}) on `view`, played in `dur` seconds (its scheduled
## share of the turn: the kit fits into it). FX5: with the hub (`center`) and the target's number (`num_at`).
static func of_beat(view: Control, b: Dictionary, dur: float) -> Dictionary:
	var k: Dictionary = _k(view)
	var r_in: float = k["R_IN"]
	var r_out: float = k["R_OUT"]
	var mid: float = (r_in + r_out) * 0.5
	var tgt: int = int(b.get("tgt", -1))
	var src: int = int(b.get("src", -1))
	var at: Vector2 = view.call("seg_point", tgt, mid)
	var ctx: Dictionary = {"seed": hash([String(b.get("kind", "")), src, tgt, int(b.get("k", -1))]), "at": at, "from": at,
		"poly": view.call("wedge_poly", tgt, r_in, r_out), "budget": dur, "shake": shake_of(view), "center": k["CENTER"]}
	if tgt >= 0 and view.has_method("_num_at"):
		ctx["num_at"] = view.call("_num_at", tgt)  # FX5 (#81, #82): the impact lands on the target's number
	if src >= 0 and src != tgt:
		ctx["from"] = view.call("seg_point", src, mid)
		ctx["src_poly"] = view.call("wedge_poly", src, r_in, r_out)
		ctx["src_color"] = _side_color(view, src)
		ctx["at"] = view.call("seg_point", tgt, mid)
	if String(b.get("kind", "")) in ["shield", "shatter"]:
		var chord: float = 2.0 * mid * sin(deg_to_rad(float(k["SLOT_DEG"])) * 0.5)
		var size := Vector2(chord * TAPE_W, (r_out - r_in) * TAPE_H)
		ctx["size"] = size
		ctx["from"] = at - Vector2(0.0, size.y * TAPE_DROP)
	if String(b.get("kind", "")) == "shatter" and tgt >= 0:
		# FX1b: the wedge's own colour under the glass; a corp wall or seal goes holo, ours stays paper and ink
		ctx["poly_color"] = _side_color(view, tgt)
		ctx["holo"] = not _is_ours(view, tgt)
	return ctx


## The context of playing hand card `hi` on wedge `tgt` (-1: no target: the hub) on `view`: the real sticker
## (the view's own `_program_sticker`, read before the card leaves the hand) lifts off its card and slaps down where
## the program acts (FX4: `at` = `to`, the wedge or the hub), then dissolves into code bits that sink into the target
## wedge's outline (`poly`, the wedge's; none for the hub).
static func of_card(view: Control, hi: int, tgt: int) -> Dictionary:
	var k: Dictionary = _k(view)
	var to: Vector2 = k["CENTER"]
	if tgt >= 0:
		to = view.call("seg_point", tgt, (float(k["R_IN"]) + float(k["R_OUT"])) * 0.5)
	var from: Vector2 = to
	var card: Control = view.find_child("Card_%d" % hi, true, false) as Control
	if card != null:
		from = card.get_global_rect().get_center() - view.get_global_rect().position
	var ctx: Dictionary = {"seed": hash(["card", hi, tgt]), "at": to, "from": from, "to": to,
		"size": Vector2(k["CARD"]) * CARD_SHARE, "shake": shake_of(view)}
	if tgt >= 0:
		ctx["poly"] = view.call("wedge_poly", tgt, float(k["R_IN"]), float(k["R_OUT"]))
	var fs: Variant = view.get("fs")
	if fs is TakeoverSession and hi >= 0 and hi < (fs as TakeoverSession).s.deck.hand.size() and view.has_method("_program_sticker"):
		var c: TakeoverCardState = (fs as TakeoverSession).s.deck.hand[hi]
		var card_size: Vector2 = k["CARD"]
		ctx["paint"] = func(ci: CanvasItem, p: Vector2, tilt: float, lift: float) -> void:
			view.call("_program_sticker", ci, p, card_size, c, hi, tilt, lift, 0.0, false)
	return ctx


## FX4: what an effect on `view` shakes: its `_wheel` layer when it has one, never the view itself (the FX layer is
## the view's child: shaking the view blanked the layer for a frame at contact, FX3-A), else the view.
static func shake_of(view: Control) -> CanvasItem:
	var w: Variant = view.get("_wheel")
	return w as CanvasItem if w is CanvasItem and is_instance_valid(w) else view


static func _is_ours(view: Control, i: int) -> bool:
	var fs: Variant = view.get("fs")
	return fs is TakeoverSession and i >= 0 and i < (fs as TakeoverSession).s.segs.size() and (fs as TakeoverSession).s.segs[i].is_ours()


static func _side_color(view: Control, i: int) -> Color:
	var look: DefaceLook = DefaceLook.shared()
	return look.vinyl_ours if _is_ours(view, i) else look.enamel_corp
