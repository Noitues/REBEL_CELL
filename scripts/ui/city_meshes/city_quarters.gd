class_name CityQuarters
extends RefCounted
## Where the far city's light keeps together: quarters with a lit heart and dark ground between them, as a picture the shaders read (`rb_lively`; city view, street and raid board alike).
## A texel holds: R how far it is inside its quarter (metres), G how much light the quarter has, B the number its two colours come from,
## A how little is quiet here for the sake of a place's pin (`texture`). Building runs on any thread.

const TEXELS := 208
const CELL := 430.0  # metres a quarter is about wide
const JITTER := 0.78  # of its cell
## A quarter's light, one of these by luck: some sleep.
const LIGHTS: Array[float] = [0.12, 0.6, 0.8, 1.0, 1.0]

## From this share of the reach on the city comes back.
const LOUD_FROM := 0.6
## The heart of a quarter with at least so much light: from so far inside it (metres) on, and from there on in full.
const HEART_LIGHT := 150
const HEART := Vector2(70, 110)

static var _one: CityQuarters

var _bytes := PackedByteArray()


## The city's, made once and kept: it is always the same. On any thread.
static func build() -> CityQuarters:
	if _one == null:
		_one = _make()
	return _one


static func _make() -> CityQuarters:
	var out := CityQuarters.new()
	var step := CityBlockMap.WIDE / TEXELS
	var cells := ceili(CityBlockMap.WIDE / CELL) + 2
	var hearts: PackedVector2Array = []
	for y in cells:
		for x in cells:
			hearts.append((Vector2(x, y) - Vector2.ONE * 0.5 + Vector2(_luck(x, y, 1) - 0.5, _luck(x, y, 2) - 0.5) * JITTER) * CELL)
	out._bytes.resize(TEXELS * TEXELS * 4)
	for y in TEXELS:
		for x in TEXELS:
			var p := Vector2(x + 0.5, y + 0.5) * step
			var cx := floori(p.x / CELL) + 1
			var cy := floori(p.y / CELL) + 1
			var best := INF
			var next := INF
			var whose := 0
			for v in range(maxi(cy - 1, 0), mini(cy + 2, cells)):
				for u in range(maxi(cx - 1, 0), mini(cx + 2, cells)):
					var far := p.distance_to(hearts[v * cells + u])
					if far < best:
						next = best
						best = far
						whose = v * cells + u
					elif far < next:
						next = far
			var i := (y * TEXELS + x) * 4
			var hx := whose % cells
			var hy := whose / cells
			out._bytes[i] = clampi(int((next - best) * 0.5), 0, 255)
			out._bytes[i + 1] = int(LIGHTS[int(_luck(hx, hy, 3) * LIGHTS.size())] * 255.0)
			out._bytes[i + 2] = int(_luck(hx, hy, 4) * 255.0)
			out._bytes[i + 3] = 255
	return out


## How deep `p` (metres) lies in the heart of its quarter: 0 outside of it, 1 a good way in; and the quarter's own number, 0 to 1. The shaders' `cv_heart`.
func heart(p: Vector2) -> Vector2:
	var at := Vector2i(((p - Vector2.ONE * CityBlockMap.FROM) / CityBlockMap.WIDE * TEXELS).floor())
	if at.x < 0 or at.y < 0 or at.x >= TEXELS or at.y >= TEXELS:
		return Vector2.ZERO
	var i := (at.y * TEXELS + at.x) * 4
	if _bytes[i + 1] < HEART_LIGHT:
		return Vector2.ZERO
	return Vector2(smoothstep(HEART.x, HEART.y, _bytes[i]), _bytes[i + 2] / 255.0)


## The picture for the shaders, a new one each time, quiet for `reach` metres round each of `places` (metres); main thread.
func texture(places: PackedVector2Array = [], reach: float = 0.0) -> ImageTexture:
	var bytes := _bytes.duplicate()
	var step := CityBlockMap.WIDE / TEXELS
	for p in places:
		var mid := (p - Vector2.ONE * CityBlockMap.FROM) / step
		var far := reach / step
		for y in range(maxi(floori(mid.y - far), 0), mini(ceili(mid.y + far) + 1, TEXELS)):
			for x in range(maxi(floori(mid.x - far), 0), mini(ceili(mid.x + far) + 1, TEXELS)):
				var i := (y * TEXELS + x) * 4 + 3
				var loud := smoothstep(LOUD_FROM, 1.0, (Vector2(x, y) + Vector2.ONE * 0.5).distance_to(mid) / far)
				bytes[i] = mini(bytes[i], int(loud * 255.0))
	return ImageTexture.create_from_image(Image.create_from_data(TEXELS, TEXELS, false, Image.FORMAT_RGBA8, bytes))


## 0 to below 1, always the same for the same three numbers.
static func _luck(x: int, y: int, salt: int) -> float:
	return float(absi(hash(Vector3i(x, y, salt))) % 4096) / 4096.0
