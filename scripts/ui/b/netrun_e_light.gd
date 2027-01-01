class_name NetrunELight
extends RefCounted
## Art lane A (netrun E on the real street, A-184; look target alts/netrun_E/alt_E3_*): how a route room is lit by its state.
## The room keeps its kind's light (racks amber, terminal green, router cyan ...: the room reads by kind); its state is the
## frame round the opening (the cut ring: NetrunStreetInk's colours) and the light's strength: the current room and the next
## ones full, the hovered one brighter, the walked ones dimmed and half grey, the rooms ahead dim but legible (dimmer past
## zr_e_ahead_steps steps), a cut-off room unlit behind a pulled-down shutter (CityStreetRooms.shutter_mesh) with no pin.
## Pure (no Node, no state change): the street view hands the result to CityStreetRooms.


## The light of a room in ring `ring` (BStreetStage.Ring), `hovered` (the hovered next room), `steps` layers past the current
## one (1 = a next room; before the first step, the first layer is 1): {state (NetrunStreetInk.STATE_*), k (the scale of the
## room's energy, lamp, spill and pool), desat (the share its colour turns grey), ring (the frame colour; alpha 0 = none),
## open (1 the wall cut, 0 the wall shown), shutter (bool), pin (bool: the sticker shows), current (bool), lamp (the scale of
## its lamp, spill and pool: A-186, a walked room stays open with its lights off)}.
static func room_light(cfg: CityConfig, ring: int, hovered: bool, steps: int) -> Dictionary:
	var out: Dictionary = {"state": NetrunStreetInk.STATE_AHEAD, "k": 1.0, "desat": 0.0, "ring": Palette.CLEAR, "open": 1.0,
		"shutter": false, "pin": true, "current": false}
	match ring:
		BStreetStage.Ring.YOU:
			out["state"] = NetrunStreetInk.STATE_WALKED
			out["k"] = cfg.zr_e_light_cur_k
			out["ring"] = NetrunStreetInk.WALKED
			out["current"] = true
		BStreetStage.Ring.WALKED:
			out["state"] = NetrunStreetInk.STATE_WALKED
			out["k"] = cfg.zr_e_light_walked_k
			out["desat"] = cfg.zr_e_walked_desat
			out["ring"] = Color(NetrunStreetInk.WALKED * cfg.zr_e_ring_walked_k, 1.0)
			out["lamp"] = 0.0
		BStreetStage.Ring.NEXT:
			out["state"] = NetrunStreetInk.STATE_NEXT
			out["k"] = cfg.zr_e_light_next_k
			out["ring"] = NetrunStreetInk.NEXT
		BStreetStage.Ring.AHEAD:
			out["state"] = NetrunStreetInk.STATE_AHEAD
			out["k"] = cfg.zr_e_light_ahead_near_k if steps <= cfg.zr_e_ahead_steps else cfg.zr_e_light_ahead_far_k
			out["ring"] = Color(NetrunStreetInk.AHEAD * cfg.zr_e_ring_ahead_k, 1.0)
		_:
			out["state"] = NetrunStreetInk.STATE_CUT
			out["k"] = 0.0
			out["ring"] = Color(NetrunStreetInk.CUT * cfg.zr_e_ring_cut_k, 1.0)
			out["open"] = 0.0
			out["shutter"] = true
			out["pin"] = false
	if hovered and ring == BStreetStage.Ring.NEXT:
		out["state"] = NetrunStreetInk.STATE_HOVERED
		out["k"] = cfg.zr_e_light_hover_k
		out["ring"] = NetrunStreetInk.HOVERED
	if not out.has("lamp"):
		out["lamp"] = out["k"]
	return out


## The scale of the light on a link (a walkway) in state `st` whose far room is `steps` layers past the current one: walked,
## next and hovered full, ahead zr_e_link_ahead_k.x within zr_e_ahead_steps, .y beyond; cut off 0 (not drawn). Pure.
static func link_k(cfg: CityConfig, st: StringName, steps: int) -> float:
	match st:
		NetrunStreetInk.STATE_WALKED, NetrunStreetInk.STATE_NEXT, NetrunStreetInk.STATE_HOVERED:
			return 1.0
		NetrunStreetInk.STATE_AHEAD:
			return cfg.zr_e_link_ahead_k.x if steps <= cfg.zr_e_ahead_steps else cfg.zr_e_link_ahead_k.y
	return 0.0


## The layers between street `s`'s current layer and room `id`'s (before the first step the current layer is -1, so the first
## layer is 1 step away). Pure.
static func steps_to(s: StreetState, id: int) -> int:
	return BStreetStage.layer_of(s, id) - BStreetStage.cur_layer(s)


## `col` turned `k` of the way to its own grey (luma). Pure.
static func desaturate(col: Color, k: float) -> Color:
	var l: float = col.get_luminance()
	return col.lerp(Color(l, l, l, col.a), clampf(k, 0.0, 1.0))


## E5: the kit colour `kit` of a room in ring state `ring` (BStreetStage.Ring): the current and walked rooms mixed only
## zr_e_ours_k toward the Cell's lime (the pen says which room is ours), every other room its own kit colour. Pure.
static func ours_col(cfg: CityConfig, kit: Color, ring: int) -> Color:
	if ring == BStreetStage.Ring.YOU or ring == BStreetStage.Ring.WALKED:
		return kit.lerp(Palette.CELL_ACID, clampf(cfg.zr_e_ours_k, 0.0, 1.0))
	return kit
