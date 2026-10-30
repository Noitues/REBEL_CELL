extends RefCounted
## Element table, targets (real instances), poses and lab builders of the per-element LOD lab (tools/look_parity/lod_lab.gd).
## The selection is a pure function of the city model (probe_model / targets work headless); poses are pure given the targets.

const LabMath := preload("res://tools/look_parity/lod_lab_math.gd")
const SOLID := preload("res://shaders/city/city_zoom_layer.gdshader")
const HAZE := preload("res://shaders/city/city_zoom_haze.gdshader")
## Where the street candidates are searched from (lot coordinates; the frontage of round 1's street frame).
const HOME := Vector2(-32.0, -10.0)
const LAB_W := 9.0


## Print what the model offers (headless-safe).
static func probe_model(cfg: CityConfig, m: CityModel) -> void:
	print("PROBE prisms=%d streets=%d plazas=%d" % [m.prisms.size(), m.streets.size(), m.plazas.size()])
	print("PROBE prism0 keys=%s" % [str(m.prisms[0].keys())])
	print("PROBE street0=%s" % [str(m.streets[0])])
	var hs := {}
	for pr: Dictionary in m.prisms:
		var h := int(float(pr["h"]) / 10.0) * 10
		hs[h] = int(hs.get(h, 0)) + 1
	var hk: Array = hs.keys()
	hk.sort()
	for h in hk:
		print("PROBE h>=%d n=%d" % [h, hs[h]])
	var parks := CityParkKit.parks_in(m.city_seed, cfg.city_rect)
	print("PROBE parks=%d" % parks.size())
	var t := targets(cfg, m)
	for k: String in t:
		print("PROBE target %s = %s" % [k, str(t[k])])


static func _lot_of(cfg: CityConfig, w: Vector2) -> Vector2:
	return CityIsoCamera.world_to_lot(cfg, Vector3(w.x, 0.0, w.y))


## The real instances the sheets look at: id -> {"c": Vector3 centre of the thing (world), "look": Vector2 (camera looks along), "ext": Vector3 (w, h, d in BU), "key"/"n"...}.
static func targets(cfg: CityConfig, m: CityModel) -> Dictionary:
	var street_at := CityZoomPlan.street_set(m.streets, m.plazas)
	var best := {}
	var home_w := CityIsoCamera.lot_to_world(cfg, HOME)
	var cand: Array = []
	for n in m.prisms.size():
		var pr: Dictionary = m.prisms[n]
		if bool(pr.get("hq", false)):
			continue
		var key := int(pr["key"])
		if key >= 7919 and key < 7919 + 64:
			continue
		var walls := CityZoomPlan.street_walls(cfg, pr, street_at)
		var wl: Array = []
		for w: Dictionary in walls:
			if float(w["lw"]) >= 6.0:
				wl.append(w)
		if wl.is_empty():
			continue
		var c: Vector2 = pr["centre"]
		cand.append([c.distance_to(Vector2(home_w.x, home_w.z)), key, n, wl[0]])
	cand.sort()
	for want in ["tower", "mid", "roof", "sign"]:
		for cd: Array in cand:
			var pr: Dictionary = m.prisms[cd[2]]
			var h := float(pr["h"])
			var ok := false
			match want:
				"tower":
					ok = h >= 30.0 and CityStreetPlan.is_neon(cfg, int(pr["key"]))
				"mid":
					ok = h >= 12.0 and h <= 22.0
				"roof":
					ok = h >= 15.0 and h <= 35.0 and int(pr["key"]) != int(best.get("mid", {}).get("key", -1))
				"sign":
					ok = h >= 30.0 and int(pr["key"]) != int(best.get("tower", {}).get("key", -1)) and int(pr["key"]) != int(best.get("roof", {}).get("key", -1))
			if not ok:
				continue
			var w: Dictionary = cd[3]
			var a: Vector2 = w["a"]
			var t: Vector2 = w["t"]
			var nrm: Vector2 = w["n"]
			var lw := float(w["lw"])
			var mid := a + t * lw * 0.5
			var y0 := float(pr["y0"])
			best[want] = {"key": int(pr["key"]), "n": int(cd[2]), "c": Vector3(mid.x, y0 + minf(h, 60.0) * 0.5, mid.y), "base": Vector3(mid.x, y0, mid.y), "look": -nrm, "ext": Vector3(lw, minf(h, 60.0), lw), "h": h, "lw": lw, "y0": y0, "wall": w}
			break
	# a street lot near home
	var slots: Array = []
	for s: Dictionary in m.streets:
		var l: Vector2i = s["lot"]
		var info := CityZoomRoad.lot_info(street_at, l)
		if int(info["w"]) == 1 and int(info["cross"]) == 0:
			var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l) + Vector2(0.5, 0.5))
			slots.append([Vector2(w0.x, w0.z).distance_to(Vector2(home_w.x, home_w.z)), l.x, l.y, int(info["axis"])])
	slots.sort()
	if not slots.is_empty():
		var s0: Array = slots[0]
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(float(s0[1]), float(s0[2])) + Vector2(0.5, 0.5))
		var along := Vector2(0.0, 1.0) if int(s0[3]) == 1 else Vector2(1.0, 0.0)
		best["road"] = {"c": Vector3(w0.x, m.ground_at(Vector2(float(s0[1]) + 0.5, float(s0[2]) + 0.5)), w0.z), "look": along, "ext": Vector3(cfg.lot_bu * 3.0, 0.2, cfg.lot_bu * 3.0), "lot": Vector2i(s0[1], s0[2])}
	# a park lot near home
	var parks := CityParkKit.parks_in(m.city_seed, cfg.city_rect)
	var pk: Array = []
	for l: Vector2i in parks:
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l) + Vector2(0.5, 0.5))
		pk.append([Vector2(w0.x, w0.z).distance_to(Vector2(home_w.x, home_w.z)), l.x, l.y])
	pk.sort()
	if not pk.is_empty():
		var p0: Array = pk[0]
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(float(p0[1]), float(p0[2])) + Vector2(0.5, 0.5))
		best["park"] = {"c": Vector3(w0.x, m.ground_at(Vector2(float(p0[1]) + 0.5, float(p0[2]) + 0.5)) + 1.0, w0.z), "look": Vector2(0.0, 1.0), "ext": Vector3(cfg.lot_bu, 2.5, cfg.lot_bu), "lot": Vector2i(p0[1], p0[2])}
	# a quay: a land lot beside water, nearest home
	var sh: Array = []
	for j in range(-60, 60):
		for i in range(-60, 60):
			if not m.terrain.is_water_at(float(i) + 0.5, float(j) + 0.5) and m.terrain.is_water_at(float(i) + 1.5, float(j) + 0.5):
				var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(float(i), float(j)))
				sh.append([Vector2(w0.x, w0.z).distance_to(Vector2(home_w.x, home_w.z)), i, j])
	sh.sort()
	if not sh.is_empty():
		var s0: Array = sh[0]
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(float(s0[1]) + 1.0, float(s0[2]) + 0.5))
		best["water"] = {"c": Vector3(w0.x, 0.5, w0.z), "look": Vector2(1.0, 0.0), "ext": Vector3(cfg.lot_bu * 3.0, 3.0, cfg.lot_bu * 3.0), "lot": Vector2i(s0[1], s0[2])}
	# a highway deck point: the deck vertex nearest the city centre among the highest vertices of the features' "roads" mesh is found by the view (needs the mesh); the plan has the roads
	return best


# --- elements ------------------------------------------------------------------------------------------------------------------------

## The sheet elements: id, lab kind ("building" prism, "storefront", "lamp", "fascia", "fog" or "real": the real instance is the only shot), the real target id, and per band the source of
## the isolated shot ("lab" builder, "real" instance, "none").
static func elements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"id": "tower", "target": "tower", "lab": "building", "tall": true})
	out.append({"id": "midrise", "target": "mid", "lab": "building", "tall": false})
	out.append({"id": "storefront", "target": "mid", "lab": "building", "focus": "ground"})
	out.append({"id": "sign_fascia", "target": "mid", "lab": "building", "focus": "fascia"})
	out.append({"id": "lamp", "target": "mid", "lab": "lamp", "focus": "lamp"})
	out.append({"id": "tree", "target": "park", "lab": "real", "focus": "tree", "keep_trees": true})
	out.append({"id": "park", "target": "park", "lab": "real", "focus": "lawn", "keep_trees": true})
	out.append({"id": "road", "target": "road", "lab": "real"})
	out.append({"id": "sign_blade", "target": "mid", "lab": "real", "focus": "blade"})
	out.append({"id": "sign_roof", "target": "roof", "lab": "real", "focus": "roof"})
	out.append({"id": "sign_hero", "target": "sign", "lab": "real", "focus": "hero"})
	out.append({"id": "clutter", "target": "mid", "lab": "real", "focus": "ground"})
	out.append({"id": "roofprops", "target": "roof", "lab": "real", "focus": "roof"})
	out.append({"id": "modules", "target": "tower", "lab": "real", "focus": "podium"})
	out.append({"id": "highway", "target": "highway", "lab": "real"})
	out.append({"id": "water", "target": "water", "lab": "real"})
	out.append({"id": "sky", "target": "tower", "lab": "fog", "full": true})
	return out


## The camera, boxes and note of element `el` at band `b` for the real target (`ctx`) or the lab object at the origin (`lab`).
static func pose(cfg: CityConfig, t: Dictionary, el: Dictionary, b: int, lab: bool) -> Dictionary:
	var tg: Dictionary = t.get(String(el["target"]), {})
	if tg.is_empty():
		return {}
	var c: Vector3 = tg["c"]
	var look: Vector2 = tg["look"]
	var ext: Vector3 = tg["ext"]
	var focus := String(el.get("focus", ""))
	if lab:
		# the lab object sits at the origin, its wall on z = 0 facing +Z
		look = Vector2(0.0, -1.0)
		var h := float(tg.get("h", 20.0))
		c = Vector3(LAB_W * 0.5, minf(h, 60.0) * 0.5, 0.0)
		ext = Vector3(LAB_W, minf(h, 60.0), LAB_W)
	var fz := LabMath.focus_box(c, ext, focus, lab)
	var ppb := CityStreetPlan.band_ppb(cfg, b)
	var low := (fz["ext"] as Vector3).y < 4.0
	var cam := LabMath.camera(cfg, b, ppb, fz["c"], look, Vector2(1920, 1080), low)
	var px := LabMath.project_box(cam, fz["c"], fz["ext"])
	if bool(el.get("full", false)):
		px = Rect2(Vector2.ZERO, cam.viewport)
		return {"cam": cam, "ppb": ppb, "box": px, "ctx_box": px, "note": ""}
	return {"cam": cam, "ppb": ppb, "box": px, "ctx_box": LabMath.grow(px, 3.0), "note": ""}


# --- lab objects ------------------------------------------------------------------------------------------------------------------------

## A lab prism: the real prism `pr` squared to a 9 x 9 BU footprint with its wall on z = 0 (x 0..9), standing on y 0, height `h`.
static func lab_prism(pr: Dictionary, h: float) -> Dictionary:
	var q := pr.duplicate()
	q["poly"] = PackedVector2Array([Vector2(0.0, -LAB_W), Vector2(LAB_W, -LAB_W), Vector2(LAB_W, 0.0), Vector2(0.0, 0.0)])
	q["y0"] = 0.0
	q["h"] = h
	q["centre"] = Vector2(LAB_W * 0.5, -LAB_W * 0.5)
	q["ground"] = 0.0
	return q


static func build_lab(v: CityView3D, t: Dictionary, el: Dictionary, b: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Lab"
	var cfg := v.cfg
	var tg: Dictionary = t.get(String(el["target"]), {})
	var kind := String(el["lab"])
	var key := int(tg.get("key", 1))
	var ppb := CityStreetPlan.band_ppb(cfg, b)
	var h := minf(float(tg.get("h", 20.0)), 60.0)
	if kind == "building" or kind == "fog":
		var pr: Dictionary = v.model.prisms[int(tg["n"])]
		var rows: Array[Vector3] = [Vector3.ZERO]
		if kind == "fog":
			rows = [Vector3(0.0, 0.0, 0.0), Vector3(-14.0, 0.0, -40.0), Vector3(14.0, 0.0, -90.0), Vector3(-30.0, 0.0, -180.0), Vector3(30.0, 0.0, -360.0), Vector3(-60.0, 0.0, -720.0)]
		for r in rows.size():
			var lp := lab_prism(pr, h if kind == "building" else 40.0 + 10.0 * float(r))
			var ids := PackedInt32Array([0])
			var arr: Array[Dictionary] = [lp]
			var fk: int = CityMeshKit.families_of(cfg, arr, ids, v.model.city_seed).keys()[0]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = CityMeshKit.family_mesh(cfg, fk, 0)
			mm.instance_count = 1
			mm.buffer = CityMeshKit.instance_buffer(cfg, arr, ids, v._inks, v.model.city_seed, true)
			mm.custom_aabb = AABB(Vector3(-2000, -10, -2000), Vector3(4000, 400, 4000))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = v.building_material()
			mi.layers = 1 << (CityView3D.WORLD_LAYER - 1)
			mi.position = rows[r]
			root.add_child(mi)
	var quads: Array[Dictionary] = []
	var counts := {"blade": 0, "lamp": 0, "prop": 0, "small": 0}
	var w := {"e": 0, "a": Vector2.ZERO, "t": Vector2(1.0, 0.0), "n": Vector2(0.0, 1.0), "lw": LAB_W}
	if kind == "building" and bool(el.get("store", true)) and String(el["id"]) != "tower" and b >= CityZoomRules.Band.NEAR:
		CityStreetPlan.wall(cfg, quads, w, key, 0, CityStreetPlan.is_neon(cfg, key), 0.0, h, ppb, null, counts)
	elif kind == "lamp" and b >= CityZoomRules.Band.NEAR:
		CityStreetPlan.lamps(cfg, quads, w, key, 0, 0.0, ppb, null, counts)
	if not quads.is_empty():
		var f := CityStreetPlan.fades(cfg)
		var sm := ShaderMaterial.new()
		sm.shader = SOLID
		sm.set_shader_parameter(&"fades", f)
		var solid := MeshInstance3D.new()
		solid.mesh = CityZoomPlan.mesh(quads, false)
		solid.material_override = sm
		solid.layers = 1 << (CityView3D.WORLD_LAYER - 1)
		solid.extra_cull_margin = 4096.0
		root.add_child(solid)
		for cls in [CityZoomPlan.Cls.WET, CityZoomPlan.Cls.PROPS]:
			var gm := CityZoomPlan.mesh(quads, true, cls)
			if gm == null:
				continue
			var hm := ShaderMaterial.new()
			hm.shader = HAZE
			hm.set_shader_parameter(&"fade", CityZoomPlan.fade_at(f[cls], ppb))
			var gi := MeshInstance3D.new()
			gi.mesh = gm
			gi.material_override = hm
			gi.layers = 1 << (CityView3D.WORLD_LAYER - 1)
			gi.extra_cull_margin = 4096.0
			root.add_child(gi)
	return root


## The highway target from the view's built deck mesh: the highest road vertices (the deck tops) nearest the city centre.
static func highway_target(v: CityView3D) -> Dictionary:
	if v.features == null or not v.features.parts.has("roads"):
		return {}
	var mesh: ArrayMesh = v.features.parts["roads"]["mesh"]
	if mesh == null:
		return {}
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := 0.0
	for p in verts:
		top = maxf(top, p.y)
	var best := Vector3.INF
	var bd := INF
	for p in verts:
		if p.y >= top * 0.9:
			var d := Vector2(p.x, p.z).length()
			if d < bd:
				bd = d
				best = p
	if best == Vector3.INF:
		return {}
	return {"c": best, "look": Vector2(0.0, 1.0), "ext": Vector3(24.0, 8.0, 24.0), "top": top}
