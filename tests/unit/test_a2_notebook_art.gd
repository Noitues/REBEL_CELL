extends GutTest
## Reward A2 "One page at a time" (critic loop, designer pick A): the notebook's art pieces.
## - the look loads from config and names its Motion entries, stamp inks and fonts' sizes;
## - the stamps: ELITE DOWN / ROUTER CLEARED / SITE CLAIMED in the red pen, BANKED in the green;
## - the baked textures and shaders exist;
## - each piece builds headless, never takes the mouse, and the halo has one frame at a time;
## - the deck pocket's count and the peel landing without motion (reduce effects / headless), the lift beat keeping
##   the pick on the page;
## - SC5b's reward screen wears the pieces on its hooks.

const TEXTURES: Array[String] = [
	"res://assets/ui/notebook/marble.png",
	"res://assets/ui/notebook/cloth.png",
	"res://assets/ui/notebook/kraft.png",
	"res://assets/ui/notebook/paper_grain.png",
	"res://assets/ui/notebook/stamp_grunge.png",
]
const SHADERS: Array[String] = [
	"res://shaders/notebook/notebook_page.gdshader",
	"res://shaders/notebook/notebook_cover.gdshader",
	"res://shaders/notebook/acid_halo.gdshader",
	"res://shaders/notebook/stamp_ink.gdshader",
]


func test_look_loads_from_config() -> void:
	var L: NotebookLook = NotebookLook.shared()
	assert_not_null(L)
	assert_eq(L.resource_path, NotebookLook.PATH)
	for id: StringName in [L.peel_motion, L.fly_motion, L.land_motion, L.halo_motion]:
		assert_ne(String(id), "", "every motion beat names a Motion entry")
	assert_gt(L.label_px, 0)
	assert_gt(L.chip_px, 0.0)


func test_stamp_inks() -> void:
	var L: NotebookLook = NotebookLook.shared()
	for w: String in ["ELITE DOWN", "ROUTER CLEARED", "SITE CLAIMED"]:
		assert_eq(L.stamp_ink(w), L.red_pen, w)
	assert_eq(L.stamp_ink("BANKED"), L.green_pen)


func test_assets_exist() -> void:
	for p: String in TEXTURES + SHADERS:
		assert_true(ResourceLoader.exists(p), p)


func test_pieces_build_and_ignore_mouse() -> void:
	var book := NotebookBook.new()
	var pieces: Array[Control] = [book, HandStamp.new("elite", "ELITE DOWN", 3), CircledNote.new("unbanked until a rack"),
		DeckPocket.new(13, 14), AcidHalo.new(), StickerPeel.new(), NotebookChip.new("Capacitor", "rare")]
	for c: Control in pieces:
		add_child_autofree(c)
	await wait_process_frames(2)
	for c: Control in pieces:
		if c != book:
			assert_eq(c.mouse_filter, Control.MOUSE_FILTER_IGNORE, c.name)
	assert_not_null(book.left_page)
	assert_not_null(book.right_page)


func test_halo_frames_one_target() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var halo := AcidHalo.new()
	var a := Control.new()
	a.position = Vector2(10, 20)
	a.size = Vector2(100, 50)
	host.add_child(halo)
	host.add_child(a)
	halo.frame_on(a)
	assert_true(halo.visible)
	assert_eq(halo.size, a.size + Vector2.ONE * NotebookLook.shared().halo_pad * 2.0)
	halo.frame_on(null)
	assert_false(halo.visible)


func test_peel_lands_without_motion() -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	var sticker := Control.new()
	sticker.size = Vector2(120, 160)
	var pocket := DeckPocket.new(13, 14)
	pocket.position = Vector2(500, 300)
	var peel := StickerPeel.new()
	host.add_child(sticker)
	host.add_child(pocket)
	host.add_child(peel)
	watch_signals(peel)
	peel.start(sticker, pocket)
	await wait_for_signal(peel.landed, 3.0)
	assert_signal_emitted(peel, "landed")
	assert_false(sticker.visible, "the pick is in the pocket")


func test_lift_beat_keeps_the_pick_on_the_page() -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	var sticker := Control.new()
	sticker.size = Vector2(120, 160)
	var pocket := DeckPocket.new(13, 14)
	var peel := StickerPeel.new()
	host.add_child(sticker)
	host.add_child(pocket)
	host.add_child(peel)
	watch_signals(peel)
	peel.lift_beat(sticker, pocket)
	peel.complete_motion()
	assert_eq(peel.lift, 1.0, "settled lifted")
	assert_true(sticker.visible, "the pick stays on the page until it is sent")
	assert_signal_not_emitted(peel, "landed")


## SC5b's hooks carry art's pieces (the placeholders are gone from the reward screen).
func test_reward_screen_wears_the_notebook_art() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/b_reward/b_reward_screen.gd")
	for s: String in ["NotebookBook.new()", "HandStamp.new(", "DeckPocket.new(", "AcidHalo.new()", "StickerPeel.new()",
			"CircledNote.new(", "NotebookChip.paint("]:
		assert_true(src.contains(s), s)
	for s: String in ["BNotebookLook.book()", "BRewardLook.draw_chip(", "stamp_oval("]:
		assert_false(src.contains(s), "placeholder left: " + s)
