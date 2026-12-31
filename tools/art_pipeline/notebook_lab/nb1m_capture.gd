extends Node
## NB1m: every ROSTER cover (one led by each category) on the real ClosedNotebook, ALL drawn in ONE run and alive at once (two
## SubViewports of PER_SHEET covers, saved as <out>/nb1m_roster_1.png, _2.png), so the motif / drip caches see the whole load; and
## the rebel wanted poster's four faces at the hero, mid and small tiers (<out>/nb1m_wanted.png; mid and small also at ZOOM x).
## Apply the NB1b..NB1e patches in a throwaway state first, then revert. Dev tooling: its strings are lab text.
##   python tools/run_windowed.py --log <log> --timeout 300 -- res://tools/art_pipeline/notebook_lab/nb1m_capture.tscn -- --out=<dir>

const DESK := Color("#262A31")
const SETTLE_FRAMES := 4
const SEED_SEARCH := 600
const BOOK := Vector2(420.0, 560.0)
const PER_ROW := 3
const PER_SHEET := 6
const TIER_PX: Array[int] = [176, 64, 32]
const ZOOM := 2
const GAP := 16
const KEY_SEARCH := 4000
const REBEL := preload("res://scripts/ui/kit/notebook_art/motifs/rebel.gd")

var _out: String = "user://nb1m"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	NbFontWarm.attach(self)
	NotebookLook.shared().graffiti_font_path = GraffitiTitle.FONT_PATH  # in memory only
	var books: Array[int] = []
	for c: NbMotifCategory in NbMotifCategory.all():
		for s in range(1, SEED_SEARCH):
			if NotebookCover.cover_categories(s)[0] == c.id:
				books.append(s)
				print("NB1M_CAPTURE %s seed=%d" % [c.id, s])
				break
	var vps: Array[SubViewport] = []
	for sheet in ceili(float(books.size()) / float(PER_SHEET)):
		var part: Array[int] = books.slice(sheet * PER_SHEET, mini((sheet + 1) * PER_SHEET, books.size()))
		vps.append(_sheet(part))
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_redraw_all(self)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	print("NB1M_CAPTURE motif cache %s" % str(NbMotifs.cache_stats()))
	for i in vps.size():
		var path: String = "%s/nb1m_roster_%d.png" % [_out, i + 1]
		print("NB1M_CAPTURE %s err=%d" % [path, vps[i].get_texture().get_image().save_png(path)])
	var wpath: String = "%s/nb1m_wanted.png" % _out
	print("NB1M_CAPTURE %s err=%d" % [wpath, _wanted_sheet().save_png(wpath)])
	print("NB1M_CAPTURE done")
	get_tree().quit(0)


func _sheet(seeds: Array[int]) -> SubViewport:
	var rows: int = ceili(float(seeds.size()) / float(PER_ROW))
	var px := Vector2i(PER_ROW * 460 + 20, rows * 600 + 20)
	var vp := SubViewport.new()
	vp.size = px
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := Control.new()
	root.size = Vector2(px)
	vp.add_child(root)
	var bg := ColorRect.new()
	bg.color = DESK
	bg.size = Vector2(px)
	root.add_child(bg)
	for i in seeds.size():
		var book := ClosedNotebook.new("ROSTER", NotebookCoverArt.STYLE_ROSTER)
		book.cover_seed = seeds[i]
		book.fit(BOOK, 2.2)
		book.rotation_degrees = 0.0
		book.position = Vector2(30.0 + float(i % PER_ROW) * 460.0, 30.0 + float(i / PER_ROW) * 600.0)
		root.add_child(book)
	return vp


## Rows: hero, mid, mid x ZOOM, small, small x ZOOM; columns: the four faces.
func _wanted_sheet() -> Image:
	var id: int = NbMotifs.id_of(&"wanted_poster")
	var keys: Array[int] = []
	for f in REBEL.FACES:
		for k in range(1, KEY_SEARCH):
			if REBEL.face_of(k) == f:
				keys.append(k)
				break
	var cells: Array = []  # rows of images
	for ti in TIER_PX.size():
		var row: Array[Image] = []
		var zoomed: Array[Image] = []
		for k in keys:
			var img: Image = NbMotifs.render(id, TIER_PX[ti], NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, k, ti == 0)
			row.append(img)
			if ti > 0:
				var z: Image = img.duplicate()
				z.resize(img.get_width() * ZOOM, img.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
				zoomed.append(z)
		cells.append(row)
		if not zoomed.is_empty():
			cells.append(zoomed)
	var w: int = 0
	var h: int = GAP
	for row: Array in cells:
		var rw: int = GAP
		var rh: int = 0
		for img: Image in row:
			rw += img.get_width() + GAP
			rh = maxi(rh, img.get_height())
		w = maxi(w, rw)
		h += rh + GAP
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(DESK)
	var y: int = GAP
	for row: Array in cells:
		var x: int = GAP
		var rh: int = 0
		for img: Image in row:
			img.convert(Image.FORMAT_RGBA8)
			out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, y))
			x += img.get_width() + GAP
			rh = maxi(rh, img.get_height())
		y += rh + GAP
	return out


func _redraw_all(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		_redraw_all(c)
