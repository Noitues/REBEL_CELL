extends SceneTree
## RV5 bridge (A-211, "redo the plate with the same city model as the godot seed city"): the game's procgen city and the
## raid planning state as JSON, headless, for a Blender rebuild of the v5 plates 1:1 (the keys, units and axes are in the
## file's "notes"). The work is tools/raid/export_city_geo_node.gd (the real game, driven as the parity capture drives it).
##   godot --headless --path . -s tools/raid/export_city_geo.gd -- --out=<json>
## Default out: D:/rc_tmp/critic/alts/raid_a207/game_city/seed_story8.json.
## Scripts are loaded at run time, not preloaded: the autoloads are only global names once the tree runs.


func _initialize() -> void:
	(load("res://scripts/city3d/city_view_3d.gd") as GDScript).set("headless_build", true)
	var n: Node = (load("res://tools/raid/export_city_geo_node.gd") as GDScript).new()
	n.set("_group", "export")
	root.add_child(n)
