class_name CityBlockMap
extends RefCounted
## Which block of the browser city a place belongs to, as a picture both builds' shaders read: a texel holds its block's middle (world x, z) and its
## number + 1 (0: no block, the river or open land). Blocks under one great block count as one: they share its middle, so they change together.

const STEP := 25.0  # metres a texel is
const FROM := -6500.0
const WIDE := 13000.0
## How many texels away the ground of a thing's own block is looked for.
const REACH := 6

var image: Image
## Per block of the city: its middle (metres), and the first block of its group (itself when it stands alone).
var middles: PackedVector2Array = []
var groups: PackedInt32Array = []
var _texture: ImageTexture


static func build(city: RaidBoardCity, metre: float) -> CityBlockMap:
	var out := CityBlockMap.new()
	for i in city.blocks.size():
		out.middles.append(PencilShapes.bounds(city.blocks[i]).get_center())
		out.groups.append(i)
	for great in CityGreatBlock.all(city):
		var foot := city.footprints[great]
		var first := -1
		for i in city.blocks.size():
			if Geometry2D.intersect_polygons(foot, city.blocks[i]).is_empty():
				continue
			first = i if first < 0 else first
			out.groups[i] = first
			out.middles[i] = PencilShapes.bounds(foot).get_center()
	var n := int(WIDE / STEP)
	out.image = Image.create_empty(n, n, false, Image.FORMAT_RGBF)
	for i in city.blocks.size():
		var box := PencilShapes.bounds(city.blocks[i])
		var a := _texel(box.position, n)
		var z := _texel(box.end, n)
		var color := Color(out.middles[i].x * metre, out.middles[i].y * metre, i + 1)
		for x in range(a.x, z.x + 1):
			for y in range(a.y, z.y + 1):
				if Geometry2D.is_point_in_polygon((Vector2(x, y) + Vector2.ONE * 0.5) * STEP + Vector2.ONE * FROM, city.blocks[i]):
					out.image.set_pixel(x, y, color)
	for i in city.blocks.size():
		out._rim(city.blocks[i], Color(out.middles[i].x * metre, out.middles[i].y * metre, i + 1))
	return out


## A texel that is nobody's but that `block` reaches into is this block's: what stands at its edge belongs to it as a whole.
func _rim(block: PackedVector2Array, color: Color) -> void:
	var n := image.get_width()
	for k in block.size():
		var a := block[k]
		var b := block[(k + 1) % block.size()]
		var steps := maxi(1, ceili(a.distance_to(b) / STEP * 4.0))
		for s in steps:
			var at := _texel(a.lerp(b, s / float(steps)), n)
			if image.get_pixelv(at).b == 0.0:
				image.set_pixelv(at, color)


static func _texel(p: Vector2, n: int) -> Vector2i:
	return Vector2i(((p - Vector2.ONE * FROM) / STEP).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (n - 1))


## The block at `p` (metres), exactly as the shaders find it; -1: none.
func block_at(p: Vector2) -> int:
	if not Rect2(FROM, FROM, WIDE, WIDE).has_point(p):
		return -1
	return int(image.get_pixelv(_texel(p, image.get_width())).b) - 1


## Where a thing of block `block` whose middle is `p` says it stands (metres): there, or at the block's own texel nearest to it. Its box's middle may lie in
## the street or in the next block, when it is an angle; it would change with that one, or never.
func own_middle(p: Vector2, block: int) -> Vector2:
	var here := block_at(p)
	if here == block or here >= 0 and groups[here] == groups[block]:
		return p
	var n := image.get_width()
	var at := _texel(p, n)
	var out := p
	var least := INF
	for x in range(maxi(0, at.x - REACH), mini(n, at.x + REACH + 1)):
		for y in range(maxi(0, at.y - REACH), mini(n, at.y + REACH + 1)):
			var q := (Vector2(x, y) + Vector2.ONE * 0.5) * STEP + Vector2.ONE * FROM
			if int(image.get_pixel(x, y).b) - 1 == block and p.distance_squared_to(q) < least:
				least = p.distance_squared_to(q)
				out = q
	return out


## The numbers of the blocks whose middle lies in `box` (metres); a group comes whole or not at all.
func blocks_in(box: Rect2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in middles.size():
		if box.has_point(middles[i]):
			out.append(i)
	return out


## The picture for the shaders.
func texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(image)
	return _texture
