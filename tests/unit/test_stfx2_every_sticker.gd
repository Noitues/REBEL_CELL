extends GutTest
## STFX2 (standing rule, designer 2026-12-11): every sticker wears a StickerFx and draws no outline. The converted classes are listed; every other
## sticker-like control script under scripts/ui (a class whose head says "sticker" and which draws itself) must be on the OPEN list, so a NEW
## sticker without the fx fails here. The OPEN list may only shrink.

const CONVERTED: Array[String] = [
	"res://scripts/ui/fw/fw_hand_card.gd", "res://scripts/ui/fw/fw_weapon_card.gd", "res://scripts/ui/fw/fw_send_sticker.gd",
	"res://scripts/ui/kit/sticker_button.gd", "res://scripts/ui/b/b_advance_sticker.gd", "res://scripts/ui/b/talent_wheel_view.gd",
	"res://scripts/ui/kit/hud_name_sticker.gd", "res://scripts/ui/b/b_icon_row.gd", "res://scripts/ui/kit/notebook_art/nb_index_tab.gd",
	"res://scripts/ui/fw/fw_sendit_player.gd", "res://scripts/ui/b/netrun_b4_marks.gd",   # STFX5: BLOCK / PATCH slam + dissolve; the hovered room's sticker peels
]

## STFX3: verb / holo / vinyl stickers wear the kit peel through the VinylSticker they hold (its own fold, grow and lift are gone).
const VIA_VINYL: Array[String] = ["res://scripts/ui/kit/chrome/verb_sticker.gd", "res://scripts/ui/kit/holo_sticker.gd", "res://scripts/ui/campaign_end/vinyl_button.gd",
	"res://scripts/ui/kit/send_it_sticker.gd", "res://scripts/ui/kit/materials/system_word_sticker.gd", "res://scripts/ui/kit/site_marker_view.gd",
	"res://scripts/ui/campaign_end/corp_down_poster.gd", "res://scripts/ui/campaign_end/audit_dossier.gd", "res://scripts/ui/campaign_end/ransom_lock.gd",
	"res://scripts/ui/rooms/room_words.gd"]

## STFX4: the OPEN list is empty. Every sticker-like script is converted (CONVERTED / VIA_VINYL / wears a StickerFx), a documented NOT_STICKER or
## RAID_PENDING. Art-pass rule (2026-12-12): a die-cut sticker with a white paper rim, slapped on, peels even on a plate or panel; plates,
## panels, tape, documents, grease pen and corp prints do not.
const OPEN: Array[String] = []

## Not stickers in the art (the one-line reason each). Their stickers, where they hold any, are the converted classes above.
const NOT_STICKER: Array[String] = [
	"hq_surface",  # the table itself, wood or steel, with old stickers worn into it: nothing on it can be pressed
	"b_fight_cine",  # cinematic driver of the fight view (bits, wheel unfold); the notebook it raises is ClosedNotebook
	"b_fight_play",  # SEND IT playback driver (the slap itself is FxStickerSlap, a one-shot landing)
	"b_street_cine",  # swap driver street <-> netrun plate; its room stickers are the netrun stickers
	"hand_page",  # the notebook page the payload stickers sit on (the stickers are FwHandCard / BRewardSticker)
	"shop_c2_roll", "shop_c2_strip",  # the sticker roll's backing paper and the action strip: paper with tape
	"talent_pick_panel",  # the level-up panel; its stickers are TalentOfferTile / TalentWheelView (fx)
	"raid_board_run_on",  # the printed double arrow on the STEP sticker: the sticker under it is a RaidSticker
	"raid_board_crew",  # photographs, as on the city; the two small signs are printed on them
	"deck_pocket",  # a kraft library pocket glued into the page
	"fw_card_view",  # FW2 lab card face from the SVG layers (the live card is FwHandCard)
	"fw_nf44_text",  # text painter (the NF44 stickers wear the fx through FwNf44.wear_sticker)
	"closed_notebook", "notebook_cover", "nb_tab_dock",  # the composition book and its dock (the cover clutter is one generated texture)
	"hq_surface",  # the table under the notebooks of HQ: like the covers one generated picture, nothing on it is taken
	"dog_ear_tab",  # a folded page corner
	"glass_panel",  # a StyleBox: the glass of the net
	"hud_bar",  # the band; its title sticker is a VerbSticker (VinylSticker fx), its numbers paper tags
	"kit_state",  # state helper, no drawing of its own
	"kraft_tag", "buy_button",  # kraft price tags (BuyButton: StickerButton's peel is switched off)
	"nudge_arrow",  # grease-pen arrow
	"segment_mark",  # pictogram badge on a chip
	"settings_icon_chip", "terminal_chip",  # navy glass / CRT plates (TerminalChip: StickerButton's peel is switched off)
	"shop_item", "zine_card",  # legacy v2 Mainframe card / tile; no live screen builds them
	"site_marker",  # RefCounted helper; the disc is a VinylSticker in SiteMarkerView
	"sticker_sheet",  # the notebook page of stickers; each one is a BRewardSticker (fx)
	"hold_ring",  # the lime hold progress ring
	"fx_draw_kit", "fx_sticker_slap",  # effect kits drawn by FxPlayer: the slap is the landing motion (its INK outline is gone)
	"title_sticker_canvas",  # the baker canvas of tools/art/title_sticker_baker; the title words are baked textures
	"nb_tab_dock",
	"defence_card_face",  # the print on a card; the die-cut body round it is a VinylSticker
	"room_sign",  # the print on a room's sticker in the street; the body round it is a VinylSticker (RoomWords)
	"helix_boss_memo",  # a corp print, a sheet of paper; GO IN and BACK on it are StickerButtons (fx)
	"panel_sheet",  # the open book of a panel, a page
	"title_paper",  # a page of the notebook on the title; no sticker on it
	"slot_file",  # a campaign's folder on the title; LOAD and DELETE on it are VerbStickers (fx)
	"liner_panel",  # the liner the stickers lie on
	"reason_slip",  # the paper strip with a reason, where no sticker stands: nothing to press
	"sticker_fx",  # the kit itself
]

## The raid is being redesigned: not touched (STFX4).
const RAID_PENDING: Array[String] = ["raid_crew_look", "raid_facts_look",
	"raid_combo_sticker", "raid_upgrade_sticker", "raid_board_spoils", "raid_board_pick", "raid_board_report"]   # our board: it gets the rules of J2.12

## Came in with the join and do not wear the fx yet. Each goes when the port's books move into our panels (JOIN_PLAN slice 2) or gets
## the fx there. The list may only shrink.
const JOIN_PENDING: Array[String] = ["panel_tabs", "panel_offer", "sticker_hand", "root_wheel", "loot_sheet", "street_route_overlay"]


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
		if t.contains("StickerFx") or (VIA_VINYL.has(p) and t.contains("VinylSticker")) or NOT_STICKER.has(p.get_file().get_basename()) or RAID_PENDING.has(p.get_file().get_basename()) \
				or JOIN_PENDING.has(p.get_file().get_basename()):
			continue
		stray.append(p)
	assert_eq(stray, [] as Array[String], "a new sticker needs a StickerFx (hover peel, lift, slam + dissolve; never an outline)")


func test_the_open_list_is_empty() -> void:
	assert_eq(OPEN, [] as Array[String], "STFX4: every sticker is converted or documented")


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


# --- STFX5 ---------------------------------------------------------------------------------------------------------------

func test_min_fold_makes_a_small_sticker_read_and_never_shrinks_a_big_one() -> void:
	var recipe: float = float(StickerFxCfg.section("peel").get("depth_share", 0.24))
	assert_eq(float(StickerFxCfg.section("peel").get("min_fold_px", 0.0)), 18.0, "min_fold_px = 18 at 1x")
	assert_almost_eq(StickerFxCfg.fold_share(40.0) * 40.0, 12.0, 0.001, "a 40 px sticker: capped at 30 % of its shorter side")
	assert_almost_eq(StickerFxCfg.fold_share(60.0) * 60.0, 18.0, 0.001, "a 60 px chip: the minimum 18 beats the recipe 14.4")
	assert_almost_eq(StickerFxCfg.fold_share(80.0) * 80.0, recipe * 80.0, 0.001, "an 80 px sticker: the recipe fold is already larger")
	assert_almost_eq(StickerFxCfg.fold_share(288.0), recipe, 0.0001, "a card keeps the recipe share")
	assert_eq(StickerFxCfg.fold_share(0.0), recipe, "no size: the recipe")


func test_the_scrubbed_slam_is_a_pure_function_of_the_clock() -> void:
	var a := StickerFxState.new()
	var b := StickerFxState.new()
	a.scrub(150.0, 0.0)
	b.scrub(150.0, 0.0)
	assert_eq(a.pose(), b.pose(), "same clock, same pose")
	assert_eq(a.phase, StickerFxState.Phase.SLAM)
	assert_eq(a.q(), 0.0, "no dissolve before the driver says so")
	a.scrub(400.0, 0.5)
	assert_eq(a.q(), 0.5, "the driver's dissolve progress")
	a.scrub(650.0, 1.0)
	assert_true(a.is_done(), "dissolved")


func test_the_sendit_player_builds_a_fx_per_block_sticker_and_clears_it() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/fw/fw_sendit_player.gd")
	assert_true(src.contains("StickerFx.new()") and src.contains("_clear_stickers()"), "the BLOCK / PATCH stickers wear a StickerFx and are cleared on land")


## The sign of a street room says GO IN under the pointer that pressed it: the lifted overlay is gone, the sticker itself has to be seen.
func test_a_sticker_whose_word_changes_while_it_is_lifted_stays_in_sight() -> void:
	var s := VinylSticker.new()
	s.text = "FIGHT"
	add_child_autofree(s)
	s.fx = StickerFx.attach(s)
	var art := Image.create_empty(64, 32, false, Image.FORMAT_RGBA8)
	art.fill(Palette.STICKER_DIE_CUT)
	s.fx.set_texture(ImageTexture.create_from_image(art), Rect2(0, 0, 64, 32))  # (headless there is no picture of the sticker's own)
	s.fx.set_lifted(true)
	assert_eq(s.self_modulate.a, 0.0, "the overlay shows it now, else this proves nothing")
	s.text = "GO IN"
	assert_eq(s.self_modulate.a, 1.0)
