class_name NetrunN3dStage
extends NetrunKitStage
## N3D spike 3 (integration, CityConfig zr_n3d_on): the real netrun street drawn by the layered 3D diorama
## (NetrunLayerStack: sky, under, rooms, street, each lit and inked on its own, plus the house UI overlay of pencil and
## stickers) from the SAME composer the 2D kit stage uses: the view composes as before (NetrunKitInput + NetrunKitCompose,
## the rooms' boxes moved onto the composed rooms) and hands the result here (`show_run`); NetrunDioramaBridge turns it
## into the diorama's slice. Framing keeps the kit stage's rules (its 2D camera maths, `frame`), then every 3D layer's
## ortho camera stands on the same centre and scale, so the view's rects, hover, card docking and the GO / CITY chrome
## work unchanged; `project` is the 3D camera's (above grade on the facade plane, under it on the cut). The view's own
## B4 marks are off on this stage (the overlay's stickers and pencil replace them). View only.

## Tool-only override of CityConfig.zr_n3d_on (the 3D captures run the shipped config with the flag on): -1 follows the
## config, 0 off, 1 on. The loaded config is never changed (rule 3). Tests that set it reset it.
static var override_on: int = -1

var def3d: NetrunKit3dDef = null
var stack: NetrunLayerStack = null
var _digest: int = 0
var _last: Dictionary = {}
## Stage px per game-canvas px (the view sets it: the window's scale); the overlay keeps the canvas' size.
var ui_k: float = 1.0


## Whether the 3D diorama draws the netrun street under config `c` (zr_n3d_on, unless a tool set `override_on`).
static func enabled(c: CityConfig) -> bool:
	if override_on >= 0:
		return override_on == 1
	return c != null and c.zr_n3d_on


## Makes the stage (the kit, the 3D look's def copy, the stack) for config `p_cfg`. The 2D camera is maths only: it is
## never in the tree (it would move the stack's canvas).
func setup(p_cfg: CityConfig) -> void:
	cfg = p_cfg
	disable_3d = false
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	if kit == null:
		kit = NetrunKitDef.new()
	camera = Camera2D.new()
	var src: NetrunKit3dDef = load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef
	def3d = src.duplicate(true) as NetrunKit3dDef  # the loaded content stays read-only
	def3d.layers = def3d.layers.duplicate(true)
	def3d.dims = def3d.dims.duplicate(true)
	# the game's frame: the composer's storeys (dims.game overrides the spike slice's module sizes)
	var gd: Dictionary = def3d.dims.get("game", {})
	for k: String in gd.keys():
		def3d.dims[k] = gd[k]
	def3d.slice = {}
	stack = NetrunLayerStack.new()
	stack.name = "N3DStack"
	add_child(stack)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and camera != null and not camera.is_inside_tree():
		camera.free()


## The composed street: `res` (NetrunKitCompose.make), its input `inp`, the pick numbers `nums` (id -> n), the vault room
## `vault_id`, the city seed. Rebuilds the layers only when the slice changes (a hover never rebuilds).
func show_run(res: Dictionary, inp: Dictionary, nums: Dictionary, vault_id: int, seed: int) -> void:
	var sl: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def3d, nums, vault_id, seed)
	var dg: int = var_to_str(sl).hash()
	_last = {"inp": inp, "rooms": res.get("rooms", {}), "slice": sl}
	if dg == _digest and stack.def != null and stack.canvas == Vector2(size):
		return
	_digest = dg
	def3d.slice = sl
	_rebuild()


func _rebuild() -> void:
	stack.canvas = Vector2(size)
	stack.ui_k = ui_k
	stack.render_size = size
	stack.position = Vector2.ZERO
	stack.build(def3d)


## The composer's frame and rooms (the camera's inputs); the 2D sprites are not drawn here.
func show_entries(ents: Array[Dictionary], bg: Color, bg_rect: Rect2, rooms: Dictionary = {},
		labels: Array[Dictionary] = []) -> void:
	_ents = ents
	_labels = labels
	_ent_bg = bg
	_ent_bg_rect = bg_rect
	street_rect = bg_rect
	rooms_px = rooms


## The kit stage's rules place the camera (its 2D maths); every 3D layer stands on the same centre and scale.
func frame(p_close: bool, focus_ids: Array = [], vis: Rect2 = Rect2()) -> void:
	super.frame(p_close, focus_ids, vis)
	if stack == null or stack.def == null:
		return
	if stack.canvas != Vector2(size):
		_rebuild()
	var ppm: float = maxf(kit.px_per_m, 0.001)
	var size_m: float = float(size.y) / maxf(_zoom * ppm, 0.0001)
	var aim_z: float = float(def3d.dims.get("aim_z", 4.0))
	var tilt: float = deg_to_rad(def3d.tilt_deg)
	# the 2D camera's centre is a point on the facade plane (z 0); the 3D camera aims at aim_z: lift the aim to match
	var c := Vector2(camera.position.x / ppm, -camera.position.y / ppm + aim_z * tan(tilt))
	stack.set_view(c, size_m)


## The stage pixel of stage point `w` (m): above grade on the facade plane, under it on the cut (the 3D camera).
func project(w: Vector3) -> Vector2:
	if stack == null or stack.def == null:
		return super.project(w)
	var z: float = 0.0 if w.y >= -0.05 else float(def3d.dims.get("cut_z", 10.0))
	return stack.project(Vector3(w.x, w.y, z)) * (Vector2(size) / stack.canvas)


## The hovered room `id` (-1: none): its pencil outline shows.
func set_hover(id: int) -> void:
	hover_id = id
	if stack != null:
		stack.set_hover(id)


## PCN1 (CY5 beats 10-11, NR14 beat 1): the overlay's pen traced to `pen` (-1: AUTO, as before), wiped `wiped`; `stickers`
## false keeps the stickers hidden.
func set_reveal(pen: float, wiped: float, stickers: bool) -> void:
	if stack != null:
		stack.set_reveal(pen, wiped, stickers)


## PCN1: the overlay's stickers slap on, `stagger` s apart; their seconds.
func slap_stickers(stagger: float) -> float:
	return stack.marks.slap_stickers(stagger) if stack != null and stack.marks != null else 0.0


## PCN1: every sticker on at once (a skip).
func land_stickers() -> void:
	if stack != null and stack.marks != null:
		stack.marks.land_stickers()


## PCN1: the stickers peel off; their seconds.
func peel_stickers() -> float:
	return stack.marks.peel_stickers() if stack != null and stack.marks != null else 0.0


## The last slice and its inputs (the capture tool's dump).
func last_run() -> Dictionary:
	return _last
