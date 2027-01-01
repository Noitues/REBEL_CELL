extends Control
## OPTS1 capture driver (dev tool): the Campaign B title, then its options panel on one tab.
##   python tools/run_windowed.py --log <log> -- res://tools/design_lab/opts1_capture.tscn --resolution 1600x900
##     --write-movie <dir>/f.png --fixed-fps 30 --quit-after 40 -- --tab=Video   (or --tab=title)

const SCENE := "res://scenes/b/b_game.tscn"

var tab: String = "title"
var game: Node = null
var _frame: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tab="):
			tab = a.get_slice("=", 1)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	game = load(SCENE).instantiate()
	add_child(game)


func _process(_d: float) -> void:
	_frame += 1
	if _frame == 15 and tab != "title" and game.get("view") != null:
		game.view.call("show_options")
	elif _frame == 20 and tab != "title":
		var found := _find(game)
		if found != null:
			found.show_section(tab)


func _find(n: Node) -> SettingsPanel:
	if n is SettingsPanel:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
