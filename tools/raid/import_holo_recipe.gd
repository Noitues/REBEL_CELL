extends SceneTree
## RV5 (A-211 tools deliverable): the v5 raid planning board's recipe into Godot by tool, not by eye. Reads the concept's
## numbers (`raid207.json`, its "v5" section with "holo", "colors" and "cells" as the shared base) and writes them into
## RaidHoloLook (`content/raid/raid_holo_look.tres`), keeping every field the JSON does not carry (the ping, the edge
## thresholds, the game-side cell inset). The JSON key -> field table is in docs/raid_holo_look.md; `MAP` below is it.
##   godot --headless --path . -s tools/raid/import_holo_recipe.gd -- [--json=<raid207.json>] [--out=<.tres>] [--dry]
## Prints one IMPORT line per field written (old -> new) and exits 0 when the result validates.

const DEFAULT_JSON := "D:/rc_tmp/critic/alts/raid_a207/src/raid207.json"
## The round 36 layout's scale (raid207.json _doc: 1 lot = 6 BU = 12 m; the plates render at 2880 x 1620).
const R36_LOT_BU := 6.0
const R36_M_PER_BU := 2.0
const PLATE_H := 1620.0
const OUT_H := 1080.0


func _init() -> void:
	var json_path: String = DEFAULT_JSON
	var out_path: String = RaidHoloLook.CONFIG_PATH
	var dry: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--json="):
			json_path = a.trim_prefix("--json=")
		elif a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
		elif a == "--dry":
			dry = true
	var f := FileAccess.open(json_path, FileAccess.READ)
	if f == null:
		printerr("IMPORT cannot read %s" % json_path)
		quit(2)
		return
	var j: Variant = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or not (j as Dictionary).has("v5"):
		printerr("IMPORT %s has no v5 section" % json_path)
		quit(2)
		return
	var look: RaidHoloLook = null
	if ResourceLoader.exists(out_path):
		look = (load(out_path) as RaidHoloLook).duplicate() as RaidHoloLook
	if look == null:
		look = RaidHoloLook.new()
	var n: int = apply(look, j as Dictionary)
	var bad: PackedStringArray = look.validate()
	for b in bad:
		printerr("IMPORT invalid: %s" % b)
	if not dry and bad.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path.get_base_dir()))
		var err: int = ResourceSaver.save(look, out_path)
		print("IMPORT saved %s (%d fields from %s): %s" % [out_path, n, json_path, error_string(err)])
	quit(0 if bad.is_empty() else 1)


## Writes `j`'s v5 numbers into `look`; returns how many fields it set. Static so the lab and the tests can call it.
static func apply(look: RaidHoloLook, j: Dictionary) -> int:
	var v5: Dictionary = j.get("v5", {})
	var holo: Dictionary = j.get("holo", {})
	var colors: Dictionary = j.get("colors", {})
	var vv: Dictionary = v5.get("v5", {})
	var cam: Dictionary = v5.get("camera", {})
	var co: Dictionary = v5.get("colour_outline", {})
	var fo: Dictionary = v5.get("falloff", {})
	var bf: Dictionary = v5.get("body_fill", {})
	var n: int = 0
	var set_f := func(field: String, v: Variant) -> int:
		if v == null:
			return 0
		var old: Variant = look.get(field)
		look.set(field, v)
		print("IMPORT %s: %s -> %s" % [field, str(old), str(look.get(field))])
		return 1
	n += set_f.call("pitch_deg", _f(cam, "pitch"))
	n += set_f.call("yaw_deg", _f(cam, "yaw"))
	n += set_f.call("frame_lots", _f(cam, "ortho") / R36_LOT_BU if cam.has("ortho") else null)
	n += set_f.call("plate", _c(v5, "board"))
	n += set_f.call("grid_col", _c(holo, "grid_col"))
	n += set_f.call("grid_lots", _f(holo, "grid_step_bu") / R36_LOT_BU if holo.has("grid_step_bu") else null)
	n += set_f.call("grid_px", _f(holo, "grid_w_px"))
	n += set_f.call("grid_gain", _f(holo, "grid_gain"))
	n += set_f.call("grid_fall_lots", _f(holo, "grid_falloff_lots"))
	n += set_f.call("grid_floor", _f(holo, "grid_floor"))
	if bf.has("col"):
		var fc: Color = _c(bf, "col")
		fc.a = float(bf.get("a", look.fill.a))
		n += set_f.call("fill", fc)
	n += set_f.call("wire", _c(holo, "edge_col"))
	n += set_f.call("wire_gain", _f(v5, "edge_gain"))
	if holo.has("edge_glow1"):
		n += set_f.call("glow_px", float((holo["edge_glow1"] as Array)[0]))
	if holo.has("edge_glow2"):
		n += set_f.call("glow_k", float((holo["edge_glow2"] as Array)[1]))
	n += set_f.call("fall_lots", _f(fo, "r_lots"))
	n += set_f.call("fall_floor", _f(fo, "floor"))
	n += set_f.call("facet_k", _f(fo, "detail_k"))
	n += set_f.call("facet_pow", _f(fo, "detail_pow"))
	n += set_f.call("target", _c(colors, "target"))
	n += set_f.call("then", _c(colors, "then"))
	n += set_f.call("end", _c(colors, "end"))
	n += set_f.call("outline_px", _f(co, "thick_px") * OUT_H / PLATE_H if co.has("thick_px") else null)
	n += set_f.call("outline_gain", _f(co, "gain"))
	if co.has("glow2"):
		n += set_f.call("outline_glow_px", float((co["glow2"] as Array)[0]) * OUT_H / PLATE_H)
		n += set_f.call("outline_glow_k", float((co["glow2"] as Array)[1]))
	n += set_f.call("outline_normal_edge", _f(co, "normal_thr"))
	n += set_f.call("keep_stop_lots", _f(v5, "keep_stop_r_lots"))
	n += set_f.call("keep_min_n", int(v5["keep_stop_min_n"]) if v5.has("keep_stop_min_n") else null)
	n += set_f.call("keep_min_area_lots2", _f(v5, "keep_stop_min_area_lots2"))
	n += set_f.call("keep_reach_lots", _f(v5, "keep_stop_reach_lots"))
	n += set_f.call("keep_max_n", int(v5["keep_stop_max_n"]) if v5.has("keep_stop_max_n") else null)
	n += set_f.call("keep_cell_lots", _f(v5, "keep_cell_r_lots"))
	if vv.has("cell_free"):
		var cf: Color = _c(vv, "cell_free")
		cf.a = float(vv.get("cell_fill_a", look.cell_free.a))
		n += set_f.call("cell_free", cf)
	if vv.has("cell_held"):
		var ch: Color = _c(vv, "cell_held")
		ch.a = float(vv.get("cell_held_a", look.cell_held.a))
		n += set_f.call("cell_held", ch)
	n += set_f.call("cell_other_k", _f(vv, "cell_other_k"))
	n += set_f.call("pin_px", _f(vv, "pin_px"))
	n += set_f.call("pin_lift_px", _f(vv, "pin_lift_px"))
	n += set_f.call("drag_px", _f(vv, "drag_px"))
	return n


static func _f(d: Dictionary, k: String) -> Variant:
	return float(d[k]) if d.has(k) else null


static func _c(d: Dictionary, k: String) -> Variant:
	if not d.has(k):
		return null
	var a: Array = d[k]
	return Color(float(a[0]), float(a[1]), float(a[2]))
