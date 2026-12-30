class_name EdgeCarry
extends RefCounted
## One thing the eye follows over an edge (docs/storyboards/SHARED.md 2): a picture of a control, the lit block of a place, or a live
## control. It knows where it stands now; `EdgeCarryView` draws it.

enum Kind { PICTURE, PLACE, LIVE }

## The key the arriving screen is asked with (`edge_landing`): &"person", &"place", &"heat".
var key: StringName
var kind := Kind.PLACE
## Where it lifts off (screen px), its turn (radians) there and where it lands.
var from := Rect2()
var turn := 0.0
var land_turn := 0.0
## Where it is now.
var now := Rect2()
var now_turn := 0.0
## 1 at rest on its screen, 0 once it is gone.
var seen := 1.0
var texture: Texture2D
## The picture's corners in `texture` (0 to 1): a turned control is cut out along its own edges.
var uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
var build := Callable()
## `func() -> Rect2`: where the thing stands while its own screen still moves under it (the place under a falling camera).
var follow := Callable()
## The rect it holds under the full cover.
var held := Rect2()


func _init(p_key: StringName, p_kind: Kind, at: Rect2) -> void:
	key = p_key
	kind = p_kind
	from = at
	now = at
	held = at


## A picture of `node` as it is on the screen now. Hides nothing.
static func picture(p_key: StringName, node: Control) -> EdgeCarry:
	var on := node.get_global_transform_with_canvas()
	var size := node.size * on.get_scale()
	var middle := on * (node.size * 0.5)
	var c := EdgeCarry.new(p_key, Kind.PICTURE, Rect2(middle - size * 0.5, size))
	c.turn = on.get_rotation()
	c.now_turn = c.turn
	c._take(node, on)
	return c


## The lit block of a place at `at`, a light in the haze.
static func place(p_key: StringName, at: Rect2, p_follow := Callable()) -> EdgeCarry:
	var c := EdgeCarry.new(p_key, Kind.PLACE, at)
	c.follow = p_follow
	return c


## A control that must stay sharp: `p_build` is `func() -> Control`.
static func live(p_key: StringName, at: Rect2, p_build: Callable) -> EdgeCarry:
	var c := EdgeCarry.new(p_key, Kind.LIVE, at)
	c.build = p_build
	return c


## It lies turned by `degrees` on the arriving screen. Returns itself.
func lands_turned(degrees: float) -> EdgeCarry:
	land_turn = deg_to_rad(degrees)
	return self


## Lifting off, `share` of the way.
func lift(share: float) -> void:
	now = _asked(follow, from)
	held = now
	seen = 1.0
	now_turn = turn


## Flying in, `share` of the way to `landing` (empty: it fades where it is).
func fly(share: float, landing: Rect2) -> void:
	if not landing.has_area():
		seen = 1.0 - share
		return
	if key == &"heat":
		if not from.is_equal_approx(landing):
			push_warning("EdgeCarry: the Heat line never moves (%s to %s)" % [from, landing])
		now = from
		return
	now = Rect2(held.position.lerp(landing.position, share), held.size.lerp(landing.size, share))
	now_turn = lerp_angle(turn, land_turn, share)


static func _asked(who: Callable, fallback: Rect2) -> Rect2:
	return who.call() if who.is_valid() else fallback


## Takes the part of the last drawn frame under `node`, and where its corners lie in it (nothing headless).
func _take(node: Control, on: Transform2D) -> void:
	if DisplayServer.get_name() == "headless" or not node.is_inside_tree():
		return
	var frame := node.get_viewport().get_texture().get_image()
	if frame == null or frame.is_empty():
		return
	var px := node.get_viewport().get_final_transform() * on
	var part := Rect2i(px * Rect2(Vector2.ZERO, node.size)).grow(1).intersection(Rect2i(Vector2i.ZERO, frame.get_size()))
	if not part.has_area():
		return
	texture = ImageTexture.create_from_image(frame.get_region(part))
	uv.clear()
	var in_px := Vector2.ONE / px.get_scale()  # a pixel inside its edge: what lies beside a turned control stays out
	for p: Vector2 in [in_px, Vector2(node.size.x - in_px.x, in_px.y), node.size - in_px, Vector2(in_px.x, node.size.y - in_px.y)]:
		uv.append((px * p - Vector2(part.position)) / Vector2(part.size))
