extends GutTest
## STFX2 (standing rule, designer 2026-12-11): every sticker wears a StickerFx and draws no outline. The converted classes are listed; every other
## sticker-like control script under scripts/ui (a class whose head says "sticker" and which draws itself) must be on the OPEN list, so a NEW
## sticker without the fx fails here. The OPEN list may only shrink.

const CONVERTED: Array[String] = [
	"res://scripts/ui/fw/fw_hand_card.gd", "res://scripts/ui/fw/fw_weapon_card.gd", "res://scripts/ui/fw/fw_send_sticker.gd",
	"res://scripts/ui/kit/sticker_button.gd", "res://scripts/ui/b/b_advance_sticker.gd", "res://scripts/ui/b/talent_wheel_view.gd",
	"res://scripts/ui/kit/hud_name_sticker.gd", "res://scripts/ui/b/b_icon_row.gd", "res://scripts/ui/kit/notebook_art/nb_index_tab.gd", "res://scripts/ui/b_hq/root_doctrine_layer.gd",
]

## STFX3: verb / holo / vinyl stickers wear the kit peel through the VinylSticker they hold (its own fold, grow and lift are gone).
const VIA_VINYL: Array[String] = ["res://scripts/ui/kit/chrome/verb_sticker.gd", "res://scripts/ui/kit/holo_sticker.gd", "res://scripts/ui/campaign_end/vinyl_button.gd",
	"res://scripts/ui/kit/send_it_sticker.gd", "res://scripts/ui/kit/materials/system_word_sticker.gd", "res://scripts/ui/kit/site_marker_view.gd"]

## STFX4: the OPEN list is empty. Every sticker-like script is converted (CONVERTED / VIA_VINYL / wears a StickerFx), a documented NOT_STICKER or
## RAID_PENDING. Art-pass rule (2026-12-12): a die-cut sticker with a white paper rim, slapped on, peels even on a plate or panel; plates,
## panels, tape, documents, grease pen and corp prints do not.
const OPEN: Array[String] = []

## Not stickers in the art (the one-line reason each). Their stickers, where they hold any, are the converted classes above.
const NOT_STICKER: Array[String] = [
	"b_fight_cine",  # cinematic driver of the fight view (bits, wheel unfold); the notebook it raises is ClosedNotebook
	"b_fight_play",  # SEND IT playback driver (the slap itself is FxStickerSlap, a one-shot landing)
	"b_street_cine",  # swap driver street <-> netrun plate; its room stickers are the netrun stickers
	"hand_page",  # the notebook page the payload stickers sit on (the stickers are FwHandCard / BRewardSticker)
	"netrun_b4_marks",  # route overlay on the projected street: state rings, links, ticks (A-169); art to review the room rings
	"shop_c2_roll", "shop_c2_strip",  # the sticker roll's backing paper and the action strip: paper with tape
	"talent_pick_panel",  # the level-up panel; its stickers are TalentOfferTile / TalentWheelView (fx)
	"deck_pocket",  # a kraft library pocket glued into the page
	"fw_card_view",  # FW2 lab card face from the SVG layers (the live card is FwHandCard)
	"fw_nf44_text",  # text painter (the NF44 stickers wear the fx through FwNf44.wear_sticker)
	"fw_sendit_player",  # SEND IT playback driver; BLOCK / PATCH land through FwSenditStickerArt / FxStickerSlap
	"closed_notebook", "notebook_cover", "nb_tab_dock",  # the composition book and its dock (the cover clutter is one generated texture)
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
	"sticker_fx",  # the kit itself
]

## The raid is being redesigned: not touched (STFX4).
const RAID_PENDING: Array[String] = ["raid_crew_look", "raid_facts_look"]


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
		if t.contains("StickerFx") or (VIA_VINYL.has(p) and t.contains("VinylSticker")) or NOT_STICKER.has(p.get_file().get_basename()) or RAID_PENDING.has(p.get_file().get_basename()):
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
