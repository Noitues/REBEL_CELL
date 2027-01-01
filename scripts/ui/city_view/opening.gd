class_name Opening
extends RefCounted
## The moment something new can be done (G3), as a function of the seconds since its news began: a tier opens, or their HQ. It says how
## far each thing is; `AnswerView` shows it.

const TIER_WORD := "TIER %d OPEN"
const HQ_WORD := "THE WAY IN"
## What their HQ's five powers are called, from the foot up.
const POWERS: Array[String] = ["FEED", "SHORT", "MORE", "SHIELD", "DEEP"]

var look := OpeningLookData.shipped()
var hq := false
## The new places, the nearest to our HQ first; their HQ is not one of them.
var places: Array[int] = []
var word := ""
var way: CameraPath


## `mid`: REST of the ground as it was with what was just won; `rest`: with all that opens; `close`: over their HQ; `foot`: at its gate.
func _init(item: CityNewsItem, mid: WorldPose, rest: WorldPose, close: WorldPose, foot: WorldPose, far: Callable) -> void:
	hq = item.kind == CityNewsItem.Kind.HQ_OPEN
	word = HQ_WORD if hq else TIER_WORD % item.number
	for id in item.sites:
		if int(String(id)) != CityViewModel.THEIRS:
			places.append(int(String(id)))
	places.sort_custom(func(a: int, b: int) -> bool: return far.call(a) < far.call(b) if far.call(a) != far.call(b) else a < b)
	way = CameraPath.new(mid)
	if hq:
		way.to(rest, look.hq_back.y).rest(look.lean.x - look.hq_back.y).to(close, look.lean.y - look.lean.x).rest(look.down.x - look.lean.y).to(foot, look.down.y - look.down.x).rest(look.home.x - look.down.y).to(rest, look.home.y - look.home.x)
	else:
		way.to(rest, look.back.y)


static func _share(t: float, span: Vector2) -> float:
	return clampf((t - span.x) / (span.y - span.x), 0.0, 1.0)


## How far the shut ground has woken.
func wakes(t: float) -> float:
	return _share(t, look.hq_wakes if hq else look.wakes)


## How far the lamp of place `id` is lit; their HQ's falls when its gate is open.
func lamp(t: float, id: int) -> float:
	var at := look.our_lamp if id == CityViewModel.THEIRS else (look.hq_lamps if hq else look.lamps) + places.find(id) * (look.hq_apart if hq else look.apart)
	return _share(t, Vector2(at, at + look.lamp))


## How much of the rest of the map is seen, 1 to 0 and back: it steps back while the camera is at their HQ.
func map(t: float) -> float:
	var near := smoothstep(0.0, 1.0, _share(t, look.lean)) * (1.0 - smoothstep(0.0, 1.0, _share(t, look.home))) if hq else 0.0
	return clampf(1.0 - near / look.clears, 0.0, 1.0)


## How bright length `i` of their HQ burns (0 the lowest): it flares once.
func length(t: float, i: int) -> float:
	var u := _share(t, Vector2(0, look.flare) + Vector2.ONE * (look.lengths + i * look.length_apart))
	return 1.0 + (look.flares - 1.0) * sin(u * PI) if hq else 1.0


## Whether the name of length `i` is seen: until the camera goes on.
func named(t: float, i: int) -> bool:
	return hq and t >= look.lengths + i * look.length_apart and t < look.down.x


func gate(t: float) -> float:
	return smoothstep(0.0, 1.0, _share(t, look.gate)) if hq else 0.0


## How far the picture is knocked (px): as the gate splits.
func knock(t: float) -> float:
	return look.gate_knock if hq and t >= look.gate.x and t < look.gate.x + look.gate_shakes else 0.0


## The word's size and strength (0: it is not there), and how far it knocks the picture.
func slap(t: float) -> Vector3:
	var s := t - (look.hq_word if hq else look.word_alone if places.is_empty() else look.word)
	if s < 0.0:
		return Vector3.ZERO
	var down := clampf(s / look.slap, 0.0, 1.0)
	return Vector3(lerpf(look.large, 1.0, down * down), minf(1.0, down * 2.0) * (1.0 - _share(t, Vector2(look.home.x, lerpf(look.home.x, look.home.y, 0.4))) if hq else 1.0), look.knock if down >= 1.0 and s < look.slap + 0.05 else 0.0)
