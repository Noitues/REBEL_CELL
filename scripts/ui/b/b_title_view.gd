extends Control
## Campaign B title (S8a): the seed (shown, editable: the same seed replays the same campaign), NEW CAMPAIGN and
## CONTINUE (the save). Calls the game root's menu functions; never touches a session itself.

const DEFAULT_SEED := 1

var game: BGame = null
var seed_edit: LineEdit = null


## Builds the title for game root `g`.
func setup(g: BGame) -> void:
	game = g
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.custom_minimum_size = Vector2(420, 0)
	v.position = Vector2(-210, -160)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var t := Label.new()
	t.text = tr("REBEL_CELL")
	t.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.HERO))
	t.add_theme_color_override("font_color", BView.PUNK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := Label.new()
	sub.text = tr("Take the city one site at a time")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row := HBoxContainer.new()
	v.add_child(row)
	var sl := Label.new()
	sl.text = tr("SEED")
	row.add_child(sl)
	seed_edit = LineEdit.new()
	seed_edit.name = "Seed"
	seed_edit.text = str(_fresh_seed())
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(seed_edit)
	var nb: VinylButton = VinylButton.new(tr("NEW CAMPAIGN"), VinylSticker.Fill.PINK, UiTheme.TITLE)  # CO1: the primary verb
	nb.name = "NewCampaign"
	nb.pressed.connect(press_new)
	v.add_child(nb)
	var lb := Button.new()
	lb.name = "Continue"
	lb.text = tr("CONTINUE")
	GlassPanel.style_chip(lb)
	lb.disabled = not FileAccess.file_exists(game.save_path)
	lb.pressed.connect(func() -> void: game.load_game())
	v.add_child(lb)


## NEW CAMPAIGN with the seed in the field (a bad number falls back to the default seed).
func press_new() -> void:
	var t: String = seed_edit.text.strip_edges()
	game.new_campaign(int(t) if t.is_valid_int() else DEFAULT_SEED)


## A seed for the field from the clock (the player sees it and may type another; the rules never read the clock).
func _fresh_seed() -> int:
	return 1 + int(Time.get_unix_time_from_system()) % BCampaignSession.SITE_SEED_SPAN
