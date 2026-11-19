extends Node
## A-202 title option A (round 33 ui_chrome, designer-locked): bakes the title's plan sticker words with the kit's
## sticker build (TitleStickerCanvas) and writes them where VerbSticker loads title art (TITLE1: b_title_look.tres
## `verb_art` maps the verb to a key under VerbSticker.ART_DIR, res://assets/ui/menus/stickers/):
##   breach.png, simulate.png (the calm frame) and simulate_burst_<n>.png (the burst frames: the glitch only inside the
##   lettering, the die-cut of the clean word on every frame), each with its own drop shadow (TitleStickerShadow), and
##   the index title_stickers.tres (TitleStickerIndex). The keys are the look's `bake_keys`; a word keyed "" is not
##   baked (OVERTHROW: the concept's fist art stays; key it to bake the kit's fist, FistPictogram).
## The look is content/config/title_sticker_look.tres. Needs the real renderer, so run it windowed, from a worktree:
##   python tools/run_windowed.py --log <log> --timeout 600 -- res://tools/art/title_sticker_baker.tscn
## Rebuilding = running it again (the same look gives the same images: KitNoise decoration, no game RNG).

const DONE := "TITLE_STICKER_BAKER done"
## Frames to let a SubViewport draw before reading it back.
const SETTLE_FRAMES := 3

var look: TitleStickerLook = TitleStickerLook.shared()


func _ready() -> void:
	_bake.call_deferred()


func _bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TitleStickerIndex.DIR))
	var idx := TitleStickerIndex.new()
	var pink: Array[Color] = [Palette.STICKER_FILL_PINK[0], Palette.STICKER_FILL_PINK[1]]
	var blue: Array[Color] = [Palette.STICKER_BLUE, Palette.STICKER_BLUE_LOW]
	var white: Array[Color] = [Palette.STICKER_DIE_CUT, Palette.VINYL_WHITE_LO]
	if _key("BREACH") != "":
		idx.entries["BREACH"] = await _plain("BREACH", pink, false, _key("BREACH"))
	if _key("OVERTHROW") != "":
		idx.entries["OVERTHROW"] = await _plain("OVERTHROW", blue, true, _key("OVERTHROW"))
	if _key("SIMULATE") != "":
		idx.entries["SIMULATE"] = await _glitch("SIMULATE", white, _key("SIMULATE"))
	var err: int = ResourceSaver.save(idx, TitleStickerIndex.PATH)
	print(DONE if err == OK else "TITLE_STICKER_BAKER save failed %d" % err)
	get_tree().quit(0 if err == OK else 1)


func _key(word: String) -> String:
	return String(look.bake_keys.get(word, ""))


func _plain(word: String, fill: Array[Color], fist: bool, file: String) -> Dictionary:
	var c := TitleStickerCanvas.new().setup(word, fill, int(look.seeds[word]), fist)
	var vp := _viewport(c)
	var art: Image = await _render(vp, c, TitleStickerCanvas.Mode.ART, 0.0)
	var cut: Image = art.get_region(art.get_used_rect())
	var path: String = TitleStickerIndex.DIR + file + ".png"
	TitleStickerShadow.apply(cut, cut, look).save_png(ProjectSettings.globalize_path(path))
	vp.queue_free()
	return {"rest": path, "bursts": [], "lettering_px": float(look.lettering_px), "seed": int(look.seeds[word])}


func _glitch(word: String, fill: Array[Color], file: String) -> Dictionary:
	var c := TitleStickerCanvas.new().setup(word, fill, int(look.seeds[word]), false)
	var vp := _viewport(c)
	var letters: Image = await _render(vp, c, TitleStickerCanvas.Mode.LETTER_MASK, 0.0)
	var fill_m: Image = await _render(vp, c, TitleStickerCanvas.Mode.FILL_MASK, 0.0)
	var calm_art: Image = await _render(vp, c, TitleStickerCanvas.Mode.ART, look.calm_strength)
	var burst_art: Image = await _render(vp, c, TitleStickerCanvas.Mode.ART, look.burst_strength)
	var calm: Image = TitleStickerGlitch.apply(calm_art, letters, fill_m, 0, look.calm_strength, look)
	var r: Rect2i = calm.get_used_rect()
	var cut: Image = calm.get_region(r)  # the one die-cut (and so the one shadow) of every frame
	var rest: String = TitleStickerIndex.DIR + file + ".png"
	TitleStickerShadow.apply(cut, cut, look).save_png(ProjectSettings.globalize_path(rest))
	var bursts: Array = []
	for ph in look.burst_frames:
		var b: Image = TitleStickerGlitch.apply(burst_art, letters, fill_m, ph, look.burst_strength, look)
		TitleStickerGlitch.keep_alpha(b, calm)  # one die-cut: the clean word's
		var p: String = TitleStickerIndex.DIR + "%s_burst_%d.png" % [file, ph]
		TitleStickerShadow.apply(b.get_region(r), cut, look).save_png(ProjectSettings.globalize_path(p))
		bursts.append(p)
	vp.queue_free()
	return {"rest": rest, "bursts": bursts, "lettering_px": float(look.lettering_px), "seed": int(look.seeds[word])}


func _viewport(c: TitleStickerCanvas) -> SubViewport:
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(ceili(c.size.x), ceili(c.size.y))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(c)
	add_child(vp)
	return vp


func _render(vp: SubViewport, c: TitleStickerCanvas, m: TitleStickerCanvas.Mode, ghost_k: float) -> Image:
	c.show_mode(m, ghost_k)
	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img
