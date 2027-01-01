extends SceneTree
## Paints the twelve doctrine wedges of /root (docs/storyboards/HQ_TABLE.md) with the fight's own torn paper and spray (FwWedgePaint) and saves
## them: assets/ui/hq_table/wedge_<doctrine>.png, all pointing up, the wheel's middle at HqTableLook.wedge_middle, its radius 372 px.
##   godot --headless --path . -s tools/hq_table/bake_wedges.gd

const OUT := "res://assets/ui/hq_table/wedge_%s.png"
const HUES := {
	"doc_blue": ["#2f7be8", "#4cc3ff", "#6a5cf0", "#22e0d0"], "doc_violet": ["#8a4be0", "#b070ff", "#4c6cf0", "#ff6ad0"],
	"doc_amber": ["#f2b021", "#ffd84a", "#ff8a2a", "#c8e04a"], "doc_teal": ["#1fb9b4", "#38e0e8", "#3a8cf0", "#7af0a0"],
	"doc_lime": ["#8fd62e", "#d2f24a", "#38c878", "#ffe05a"], "doc_orange": ["#f07a1e", "#ffb03a", "#e8508a", "#ffd84a"]}
const AREA := Vector2i(340, 340)
const MIDDLE := Vector2(170, 420)
const SEED := 7001


func _init() -> void:
	var wheel: Dictionary = FwKit.params()["wheel"]
	for k: String in HUES:
		(wheel["dv8_spray_hues"] as Dictionary)[k] = HUES[k]
	for q: Array in [["paint_half_angle_deg", 20.6], ["die_cut_half_angle_deg", 21.8]]:
		var was: Variant = wheel["wedges"].get(q[0])
		if was is Dictionary:
			was["value"] = q[1]
		else:
			wheel["wedges"][q[0]] = q[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var look: HqTableLook = load("res://content/config/hq_table_look.tres")
	var ids := look.paint_of.keys()
	IdSort.sort_ids(ids)
	for i in ids.size():
		var paint := "doc_" + String(look.paint_of[ids[i]])
		var out := Image.create(AREA.x, AREA.y, false, Image.FORMAT_RGBA8)
		for q in FwWedgePaint.under_splats(MIDDLE, -90.0, paint, 900 + i):
			_disc(out, q["pos"], q["r"], Color(q["col"], q["a"]))
		var b := FwWedgePaint.bake(MIDDLE, -90.0, paint, SEED + i * 13, i % 4)
		var img: Image = b["image"]
		out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), b["off"])
		out.save_png(ProjectSettings.globalize_path(OUT % ids[i]))
		print("wedge %s at %s, %s" % [ids[i], b["off"], img.get_size()])
	quit()


func _disc(on: Image, at: Vector2, r: float, col: Color) -> void:
	for y in range(maxi(0, floori(at.y - r - 1)), mini(AREA.y, ceili(at.y + r + 1))):
		for x in range(maxi(0, floori(at.x - r - 1)), mini(AREA.x, ceili(at.x + r + 1))):
			var a := clampf(r + 0.5 - at.distance_to(Vector2(x + 0.5, y + 0.5)), 0.0, 1.0) * col.a
			if a > 0.0:
				on.set_pixel(x, y, on.get_pixel(x, y).blend(Color(col, a)))
