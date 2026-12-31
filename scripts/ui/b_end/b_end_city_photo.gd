class_name BEndCityPhoto
extends BEndSurvey
## SC3b, the T11 campaign-loss dossier's survey photo (art-pass `screens_b107/loss_printout.png`, left page; NOTES "Plates
## added 2026-11-17"): a live capture of the campaign's own raid city. The map view (the same screen the player played
## on) is rendered off screen in a SubViewport on this session, cropped to its station frame and frozen into a still
## once its city is built; the print shows it taped into the folder, washed to a survey, with the lost network struck
## in red grease pencil: every site the cell held (claimed, or taken back by the corp) crossed out, our HQ crossed and
## looped, the links between them drawn straight. Headless (no renderer) the print keeps its marks over the wash.
## Look only: it reads the session through the map view, which never changes state.

const MAP_VIEW := preload("res://scripts/ui/b/b_map_view.gd")
## Frames to let the map lay out and its city settle once built, and the most frames to wait for the city at all.
const SETTLE_FRAMES := 90
const WAIT_FRAMES_MAX := 240
## A link's end counts as at a lost place within this share of a site box's width (map px).
const NEAR_SHARE := 0.6

var gs: BCampaignSession = null
## The off-screen map (a BMapView) and its viewport (freed once the still is taken).
var map: Control = null
var _vp: SubViewport = null
## The map's station frame (map px) and the crop of it the print shows (map px).
var _frame: Rect2 = Rect2()
var _frames: int = 0
var _laid: bool = false
## The map's layout as last read (kept once the off-screen map is freed).
var _rects_cache: Dictionary = {}
var _links_cache: Array = []
var _layer_cache: Vector2 = Vector2.ZERO
var _points_cache: Dictionary = {}
## Critic end r1: how far the still has developed in (0..1, over look.develop_s once taken).
var _dev_share: float = 0.0


func _init(p_won: bool = false) -> void:
	super("", p_won)


## Call Down: renders the map of session `session` off screen (call once the photo is in the tree and sized).
func shoot(session: BCampaignSession) -> void:
	gs = session
	_vp = SubViewport.new()
	_vp.name = "MapCapture"
	_vp.size = Vector2i(MAP_VIEW.REF_SIZE)
	_vp.gui_disable_input = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	map = MAP_VIEW.new()
	map.size = MAP_VIEW.REF_SIZE
	_vp.add_child(map)
	map.call("refresh", gs)
	set_process(true)


## True once the print shows its still (or, headless, its marks are laid on the map's layout).
func developed() -> bool:
	return _laid and (not CityView3D.can_render() or (_vp == null and _dev_share >= 1.0))


func picture_alpha() -> float:
	return _dev_share if CityView3D.can_render() else 1.0


func _process(d: float) -> void:
	if map == null or not is_instance_valid(map):
		# the still fades in (at once when nothing animates)
		_dev_share = minf(1.0, _dev_share + d / maxf(0.01, look.develop_s)) if Motion.animating() else 1.0
		queue_redraw()
		if _dev_share >= 1.0:
			set_process(false)
		return
	_frames += 1
	# critic end r1: the print is a photo of the city, not of the map's UI: its site chips stay off (the wax marks the
	# sites, and never crosses a label)
	var chips: Variant = map.get("_sites")
	if chips is CanvasItem:
		(chips as CanvasItem).visible = false
	var built: bool = bool(map.call("city_built"))
	if not _laid and _frames >= 1:
		_lay_from_map()
	if _vp != null and CityView3D.can_render() and ((built and _frames >= SETTLE_FRAMES) or _frames >= WAIT_FRAMES_MAX):
		_develop()
	elif not CityView3D.can_render() and _laid:
		set_process(false)


func _lay_from_map() -> void:
	_frame = map.call("frame_rect")
	_laid = true
	lay_pencil()


## Takes the still from the viewport and frees the off-screen map.
func _develop() -> void:
	_lay_from_map()
	var img: Image = _vp.get_texture().get_image()
	if img != null and not img.is_empty():
		_picture = ImageTexture.create_from_image(img)
	var vp := _vp
	_vp = null
	map = null
	vp.queue_free()
	queue_redraw()


## The map's frame, cropped to cover print rect `p` (map px).
func picture_src(p: Rect2) -> Rect2:
	return _crop(p)


func _crop(p: Rect2) -> Rect2:
	var f: Rect2 = _frame if _frame.has_area() else Rect2(Vector2.ZERO, MAP_VIEW.REF_SIZE)
	var k: float = maxf(p.size.x / f.size.x, p.size.y / f.size.y)
	var src_size: Vector2 = p.size / k
	return Rect2(f.get_center() - src_size * 0.5, src_size)


## A map point (map px) on the print (local px).
func to_print(at: Vector2) -> Vector2:
	var p: Rect2 = picture_rect()
	var src: Rect2 = _crop(p)
	return p.position + (at - src.position) * (p.size.x / src.size.x)


## The ids struck on the print: every site the cell held (claimed, or taken back) and our HQ ("_home").
func lost_ids() -> PackedStringArray:
	var ids: Array = []
	if gs == null:
		return PackedStringArray()
	for s in gs.c.sites:
		var id: String = String(s["id"])
		var st: String = String(s["state"])
		if id != BCampaignState.HQ and (st == "claimed" or st == "taken"):
			ids.append(id)
	IdSort.sort_ids(ids)
	var out := PackedStringArray(ids)
	out.append("_home")
	return out


## The marks on the print: a cross on each lost site, a loop round our HQ, and each link between two lost places as one
## straight pencil line (the survey's network, as the plate draws it).
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if map == null and not _laid:
		return out
	var pts: Dictionary = _lost_points()
	var near: float = MAP_VIEW.CITY_CELL.x * NEAR_SHARE
	var i: int = 0
	for line in _links_now():
		var walk: PackedVector2Array = line
		if walk.size() >= 2:
			var a: Vector2 = _layer_cache + walk[0]
			var z: Vector2 = _layer_cache + walk[walk.size() - 1]
			if _near_any(a, pts, near) and _near_any(z, pts, near):
				out.append({"key": "walk:%d" % i, "kind": "line", "points": PackedVector2Array([to_print(a), to_print(z)])})
		i += 1
	var ids: Array = pts.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var at: Vector2 = to_print(pts[id])
		out.append({"key": "x:" + String(id), "kind": "cross", "at": at})
		if String(id) == "_home":
			out.append({"key": "hq", "kind": "hq", "at": at})
	return out


static func _near_any(p: Vector2, pts: Dictionary, d: float) -> bool:
	for q in pts.values():
		if p.distance_to(q) <= d:
			return true
	return false


## The lost places (lost_ids that the map laid out) at their map px points (kept once the map is freed).
func _lost_points() -> Dictionary:
	if map != null and is_instance_valid(map):
		var rects: Dictionary = _rects_now()
		var layer_at: Vector2 = _layer_at()
		_links_now()
		_points_cache.clear()
		for id in lost_ids():
			if rects.has(id):
				_points_cache[id] = layer_at + _site_point(id, rects[id])
	return _points_cache


func _rects_now() -> Dictionary:
	if map != null and is_instance_valid(map):
		_rects_cache = (map.get("_rects") as Dictionary).duplicate()
	return _rects_cache


func _links_now() -> Array:
	if map != null and is_instance_valid(map):
		_links_cache = (map.get("_links") as Array).duplicate()
	return _links_cache


func _layer_at() -> Vector2:
	if map != null and is_instance_valid(map):
		var layer: Control = map.get("_sites")
		_layer_cache = layer.position if layer != null else Vector2.ZERO
	return _layer_cache


## Where site `id` stands (SiteLayer px): its building's centre in city mode, else its box's centre.
func _site_point(id: String, box: Rect2) -> Vector2:
	if map != null and is_instance_valid(map):
		var foot: PackedVector2Array = map.call("site_footprint", id)
		if foot.size() >= 3:
			return PencilShapes.bounds(foot).get_center()
	return box.get_center()
