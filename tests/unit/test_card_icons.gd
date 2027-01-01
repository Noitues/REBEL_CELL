extends GutTest
## Card pictograms (art/card-icons, CardIconLook / CardIcons): every Campaign B card (content/b/card, junk included: it
## sits in the hand too) has its own icon in the look's map, the files exist as 256 px textures with something drawn,
## no two cards share a file, every mapped id is a real card, and no two icons are near-identical at 16 px (the
## generator's 16 px rule, re-checked here on the shipped files). A card the map does not name keeps the kind silhouette.

const SIZE := 256
const SMALL := 16
## Soft IoU at 16 px above which two icons count as twins. The generator holds them under 0.68 with a blur;
## this unblurred re-check is looser.
const TWIN_IOU := 0.8
## Cards whose pictogram is an art asset not drawn yet (SMALL1, 2026-12-10): they keep the kind silhouette, the look's own fallback.
## FORM (the PAPERWORK junk card, SY36), TRIAGE. Drop an id from here when its icon lands: the test then asks for it.
const NO_ICON_YET: Array[String] = ["FORM", "TRIAGE"]

var look: CardIconLook = null
var content: TakeoverContent = null


func before_all() -> void:
	look = CardIconLook.shared()
	content = TakeoverContent.shared()


func _protos() -> Array:
	var ids: Array = content.cards.keys()
	IdSort.sort_ids(ids)
	return ids


func test_look_loads() -> void:
	assert_not_null(look, "content/config/card_icon_look.tres loads as CardIconLook")
	assert_true(DirAccess.dir_exists_absolute(look.icon_dir), "icon_dir exists")


func test_every_card_has_its_own_icon() -> void:
	var protos: Array = _protos()
	assert_gt(protos.size(), 100, "the card content loaded")
	var owner: Dictionary = {}
	for p in protos:
		if NO_ICON_YET.has(String(p)):
			assert_false(CardIcons.has(look, String(p)), "card %s keeps the kind silhouette until its icon lands" % p)
			continue
		var id: String = look.icon_of(String(p))
		assert_ne(id, "", "card %s has an icon" % p)
		if id == "":
			continue
		assert_false(owner.has(id), "icon %s is shared by %s and %s" % [id, owner.get(id, ""), p])
		owner[id] = p
		assert_true(ResourceLoader.exists(look.icon_dir.path_join(id + ".png")), "icon file of %s exists" % p)
		assert_true(CardIcons.has(look, String(p)), "icon of %s loads" % p)


func test_every_mapped_id_is_a_card() -> void:
	var keys: Array = look.icons.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		assert_true(content.cards.has(String(k)), "mapped id %s is a card" % k)


func test_unknown_card_falls_back() -> void:
	assert_null(CardIcons.texture(look, "NO_SUCH_CARD"), "no texture for a card the map does not name")
	assert_false(CardIcons.has(look, ""), "an empty id has no icon")


func test_icons_are_256_px_and_drawn() -> void:
	for p in _protos():
		var tex: Texture2D = CardIcons.texture(look, String(p))
		if tex == null:
			continue
		assert_eq(tex.get_size(), Vector2(SIZE, SIZE), "icon of %s is %d px" % [p, SIZE])
		# the drawn texture is CardIcons' runtime mipmapped copy (the .import files are not in git, so whatever the
		# local import settings say, the hand's small draw must not depend on them)
		assert_true(tex is ImageTexture, "icon of %s is drawn from the runtime copy" % p)
		var img: Image = tex.get_image()
		assert_true(img.has_mipmaps(), "icon of %s has mipmaps at runtime (drawn small in the hand)" % p)
		var used: Rect2i = img.get_used_rect()
		assert_gt(used.size.x * used.size.y, SIZE * SIZE / 8, "icon of %s draws something" % p)


## The alpha of icon `tex` cropped to what it draws, fitted into a 16 px square (centred), as floats.
func _small(tex: Texture2D) -> PackedFloat32Array:
	var img: Image = tex.get_image()
	if img.has_mipmaps():
		img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var used: Rect2i = img.get_used_rect()
	var crop: Image = img.get_region(used)
	var k: float = float(SMALL - 1) / maxf(used.size.x, used.size.y)
	var w: int = maxi(1, roundi(used.size.x * k))
	var h: int = maxi(1, roundi(used.size.y * k))
	crop.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var out := PackedFloat32Array()
	out.resize(SMALL * SMALL)
	var ox: int = (SMALL - w) / 2
	var oy: int = (SMALL - h) / 2
	for y in h:
		for x in w:
			out[(y + oy) * SMALL + x + ox] = crop.get_pixel(x, y).a
	return out


func test_no_two_icons_near_identical_at_16_px() -> void:
	var protos: Array = _protos()
	var small: Array = []
	for p in protos:
		var tex: Texture2D = CardIcons.texture(look, String(p))
		small.append(_small(tex) if tex != null else PackedFloat32Array())
	var worst: float = 0.0
	var pair: String = ""
	for i in protos.size():
		var a: PackedFloat32Array = small[i]
		if a.is_empty():
			continue
		for j in range(i + 1, protos.size()):
			var b: PackedFloat32Array = small[j]
			if b.is_empty():
				continue
			var lo: float = 0.0
			var hi: float = 0.0
			for n in a.size():
				lo += minf(a[n], b[n])
				hi += maxf(a[n], b[n])
			var iou: float = lo / maxf(hi, 0.000001)
			if iou > worst:
				worst = iou
				pair = "%s ~ %s" % [protos[i], protos[j]]
	assert_lt(worst, TWIN_IOU, "closest pair at 16 px: %s (IoU %.2f)" % [pair, worst])
