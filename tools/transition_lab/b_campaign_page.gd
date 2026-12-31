extends Control
## The page of a new campaign, from the title by the press of a player, as a still:
##   python3 tools/run_windowed.py --log <file> -- --resolution 1920x1080 res://tools/transition_lab/b_campaign_page.tscn -- --out=<png> [later] [go]
## `later`: another campaign is saved already. `go`: START is pressed too, for a film (`tools/cloud/render.sh`).

const DIR := "user://campaign_page"
const SEED := 2
const RESTS := 2.5


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := OS.get_cmdline_user_args()
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(at):
		DirAccess.remove_absolute(at.path_join(f))
	var game := BGame.new()
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	game._offered = SEED
	if "later" in args:
		BSaveFile.write_atomic(game.slots.path_of(1), BCampaignSave.to_text(BCampaignSave.save(BCampaignSession.new_campaign(SEED))))
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(RESTS).timeout
	var title := game.view as BTitleView
	(title.verbs[BTitleView.VERB_OVERTHROW] as VerbSticker).pressed.emit()
	while title.page_name != BTitleView.NEW:
		await get_tree().process_frame
	await get_tree().create_timer(RESTS).timeout
	await RenderingServer.frame_post_draw
	for a in args:
		if a.begins_with("--out="):
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--out="))
	if "go" in args:
		title.choices.start.pressed.emit()
		await get_tree().create_timer(RESTS).timeout
	get_tree().quit()
