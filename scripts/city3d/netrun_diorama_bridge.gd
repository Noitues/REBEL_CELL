class_name NetrunDioramaBridge
extends RefCounted
## N3D spike, composer bridge SKETCH (docs/netrun3d/COMPOSER_BRIDGE.md): turns NetrunKitCompose's placements and its
## inputs (NetrunKitInput.make) into the 3D diorama's slice (NetrunKit3dDef.slice shape), so the 2D layout engine and its
## rules carry over unchanged and only the renderer is new. Pure (no Node). Rooms, buildings, PG8a ground bands and the
## shaft gaps map here; route legs, dressing volumes and the hover plates are stubs (see the doc). Not wired to the view.

## Kit px -> stage metres: x0 of the street at stage x 0, y down -> y up (grade 0).
static func m(px: float, kit: NetrunKitDef) -> float:
	return px / maxf(kit.px_per_m, 0.001)


## The slice for the composed street `res` (NetrunKitCompose.make) of input `inp`, centred on x 0.
static func slice_from(res: Dictionary, inp: Dictionary, kit: NetrunKitDef, def3d: NetrunKit3dDef) -> Dictionary:
	var width_m: float = m(float(inp.get("cols", 1)) * kit.col_w, kit)
	var ox: float = -width_m * 0.5
	var out: Dictionary = {"x0": ox, "x1": ox + width_m, "rooms": [], "buildings": [], "strata": [], "route": [],
		"shops": [], "blades": [], "vehicles": [], "steam": [], "drones": []}
	# rooms: the composer's own rect per room (it already resolved width classes, host variants, neighbour rules)
	var rects: Dictionary = res.get("rooms", {})
	for r: Dictionary in inp.get("rooms", []):
		var id: int = int(r["id"])
		if not rects.has(id):
			continue
		var rr: Rect2 = rects[id]
		var kind: String = String(res.get("picks", {}).get(id, String(r.get("kind", "terminal")))).get_slice("/", 0)
		out["rooms"].append({"id": id, "kind": kind, "up": bool(r.get("up", true)), "state": String(r.get("state", "ahead")),
			"x0": ox + m(rr.position.x, kit), "x1": ox + m(rr.end.x, kit),
			"y0": -m(rr.end.y, kit), "y1": -m(rr.position.y, kit), "lived": true})  # A-213: `crew` maps to traces, never a body
	# buildings: the frontage spans as facade segments; the A-208 wealth / age the composer already carries
	for b: Dictionary in inp.get("buildings", []):
		out["buildings"].append({"id": String(b.get("bid", "")), "x0": ox + m(float(b["x0"]), kit), "x1": ox + m(float(b["x1"]), kit),
			"storeys": int(ceil(float(b.get("storeys", 3.0)))), "type": String(b.get("type", "walkup")),
			"family": String(b.get("material", "")) if String(b.get("material", "")) != "" else "concrete",
			"age": float(b.get("age", 0.5)), "wealth": float(b.get("wealth", 0.5))})
	# PG8a ground bands -> strata slabs (BAND_STACK order, the composer's depth steps -> the swatches' values)
	for v: Dictionary in inp.get("under", []):
		if String(v.get("form", "")) == "band":
			out["strata"].append({"name": String(v.get("kind", "")), "mat": "stratum_" + String(v.get("kind", "fill")),
				"y0": -m(float(v["y0"]), kit), "y1": -m(float(v["y1"]), kit)})
	# STUB: route legs. Each link [a, b] becomes a leg from a's floor to b's floor; one that crosses grade rides its gap's
	# shaft (R2c up_shaft) through NetrunModuleKit.shaft_path, so the 3D route keeps the 2D rule exactly.
	# STUB: dressing volumes (cable vault, risers, pump room, sump, valve chamber) -> gallery / sewer / bore modules by kind.
	# STUB: signs, shops and street life from the composer's _signs / _street_life placements (people dropped: A-213).
	return out
