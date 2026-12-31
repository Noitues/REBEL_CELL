extends Node
## EXPORT1 smoke check for an exported build: `rebel_cell.exe --headless res://scripts/dev/export_smoke.tscn -- <result file>`. Loads the four-wedge kit
## through FwKit (JSON, raw PNG, SVG raster) and one card-texture tile from inside the .pck; writes "EXPORT_SMOKE ok" or the failures to the file.


func _ready() -> void:
	var bad: PackedStringArray = PackedStringArray()
	if FwKit.json("port_params.json").is_empty():
		bad.append("json port_params.json")
	if FwKit.pixels("textures/blot.png").is_empty():
		bad.append("png textures/blot.png")
	if FwKit.texture("textures/blot.png") == null:
		bad.append("texture textures/blot.png")
	if FwKit.texture("boss_doc/paper.png") == null:
		bad.append("imported boss_doc/paper.png")
	if FwKit.card_layer("AIM", "icons") == null:
		bad.append("svg vector/AIM/icons.svg")
	if FwCardTex._tile("blot").is_empty():
		bad.append("card tile blot")
	var verdict: String = "EXPORT_SMOKE ok" if bad.is_empty() else "EXPORT_SMOKE FAIL " + ", ".join(bad)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0: ## a release exe has no console: the verdict also goes to the file named after `--`
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		if f != null:
			f.store_string(verdict)
	get_tree().quit(0 if bad.is_empty() else 1)
