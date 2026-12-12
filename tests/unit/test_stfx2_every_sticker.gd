extends GutTest
## STFX2 (standing rule, designer 2026-12-11): every sticker wears a StickerFx and draws no outline. The converted classes are listed; every other
## sticker-like control script under scripts/ui (a class whose head says "sticker" and which draws itself) must be on the OPEN list, so a NEW
## sticker without the fx fails here. The OPEN list may only shrink.

const CONVERTED: Array[String] = [
	"res://scripts/ui/fw/fw_hand_card.gd", "res://scripts/ui/fw/fw_weapon_card.gd", "res://scripts/ui/fw/fw_send_sticker.gd",
	"res://scripts/ui/kit/sticker_button.gd", "res://scripts/ui/b/b_advance_sticker.gd", "res://scripts/ui/b/talent_wheel_view.gd",
]

## STFX3: verb / holo / vinyl stickers wear the kit peel through the VinylSticker they hold (its own fold, grow and lift are gone).
const VIA_VINYL: Array[String] = ["res://scripts/ui/kit/chrome/verb_sticker.gd", "res://scripts/ui/kit/holo_sticker.gd", "res://scripts/ui/campaign_end/vinyl_button.gd"]

## Sticker-like scripts not yet on the fx (the STFX2 hand-back lists them); the rest are the screens' own plates, tags, notebooks and canvases.
const OPEN: Array[String] = [
	"b_fight_cine", "b_fight_play", "b_icon_row", "b_street_cine", "hand_page", "netrun_b4_marks", "shop_c2_roll", "shop_c2_strip",
	"talent_pick_panel", "root_doctrine_layer", "deck_pocket", "fw_card_view",
	"fw_nf44_text", "fw_sendit_player", "buy_button", "closed_notebook", "dog_ear_tab", "glass_panel",
	"hud_bar", "hud_name_sticker", "kit_state", "kraft_tag", "nudge_arrow", "segment_mark", "send_it_sticker", "settings_icon_chip",
	"shop_item", "site_marker", "site_marker_view", "sticker_sheet", "terminal_chip", "zine_card", "hold_ring",
	"fx_draw_kit", "fx_sticker_slap", "system_word_sticker", "title_sticker_canvas", "nb_index_tab", "nb_tab_dock",
	"notebook_cover", "raid_crew_look", "raid_facts_look", "sticker_fx",
]


func _scripts(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scripts(dir.path_join(d), out)


func test_every_sticker_script_has_the_fx_or_is_on_the_open_list() -> void:
	var all: Array[String] = []
	_scripts("res://scripts/ui", all)
	var stray: Array[String] = []
	for p in all:
		var t: String = FileAccess.get_file_as_string(p)
		var head: String = "\n".join(t.split("\n").slice(0, 14)).to_lower()
		if not (head.contains("sticker") and t.contains("func _draw") and t.contains("class_name")):
			continue
		if t.contains("StickerFx") or (VIA_VINYL.has(p) and t.contains("VinylSticker")) or OPEN.has(p.get_file().get_basename()):
			continue
		stray.append(p)
	assert_eq(stray, [] as Array[String], "a new sticker needs a StickerFx (hover peel, lift, slam + dissolve; never an outline)")


func test_converted_classes_attach_the_fx_and_keep_no_lift_of_their_own() -> void:
	for p in CONVERTED:
		var t: String = FileAccess.get_file_as_string(p)
		assert_true(t.contains("StickerFx"), "%s wears a StickerFx" % p)
		assert_false(t.contains("HOT_LIFT") or t.contains("lift_px\"]"), "%s keeps no lift of its own" % p)


func test_the_vinyl_sticker_peels_on_hover_with_no_fold_of_its_own() -> void:
	var v := VinylSticker.new()
	v.text = "LEAVE"
	v.shape = VinylSticker.Shape.WORD
	v.size = Vector2(120, 48)
	add_child_autofree(v)
	v.set_state(VinylSticker.State.HOVER)
	assert_eq(v.peel_back, 0.0, "no shader fold on hover")
	assert_eq(v.scale, Vector2.ONE, "no grow on hover")
	v.set_state(VinylSticker.State.REST)


func test_weapon_card_wears_the_fx_and_selection_lifts_it() -> void:
	var k: RaidContent = RaidContent.shared()
	var res: Resource = k.weapons["TESLA"] as Resource
	var c := FwWeaponCard.new()
	add_child_autofree(c)
	c.setup("TESLA", res, k.cfg, "TESLA", 3, 0, false, "")
	assert_not_null(c.fx, "the weapon card has its StickerFx")
	assert_false(c.fx.state.lifted, "at rest")
	c.selected = true
	assert_true(c.fx.state.lifted, "selected = the kit lift")
	c.selected = false
	assert_false(c.fx.state.lifted)


func test_a_played_hand_card_slams_and_dissolves() -> void:
	var c := FwHandCard.new()
	add_child_autofree(c)
	c.setup(0, "RANGE", "RANGE", 1, "KIND_NOW", PackedStringArray(), false, true, null)
	var done: Array[bool] = [false]
	c.fx.dissolved.connect(func() -> void: done[0] = true)
	assert_true(c.play_dissolve(), "a playable card dissolves")
	assert_true(done[0], "headless never waits: the dissolve is over at once")
	var d := FwHandCard.new()
	add_child_autofree(d)
	d.setup(1, "RANGE", "RANGE", 1, "KIND_NOW", PackedStringArray(), false, false, null)
	assert_false(d.play_dissolve(), "a disabled card does not")
