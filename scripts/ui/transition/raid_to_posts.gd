class_name RaidToPosts
extends Control
## F2, to the posts: the city tips under the player until it is the raid's table (docs/storyboards/transitions/F2_city_to_posts.md). One world, one camera: the raided
## place goes straight across the screen, the raid's light spreads from it, their stroke lies down into the streets they will walk. It starts from what
## `RaidAtHandCity` leaves standing and ends on the raid board's own first picture; with a `RaidBoardOpening` told `from_city` that opening goes on from there. It changes no state. A press ends it at once; an open panel holds it;
## reduce effects and headless show the end.

const LOOK: RaidToPostsLook = preload("res://content/config/raid_to_posts_look.tres")
const EDGE: EdgeLook = preload("res://content/config/edge_look.tres")

## The board is the player's.
signal ended

var coming: RaidAtHandCity
var board: RaidBoardView
var _raid: WorldRaid
var _path: CameraPath
var _site := Vector2.ZERO
var _t := 0.0
var _on := false


func _init() -> void:
	name = "RaidToPosts"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Plays it. `p_coming` stands on a city view on the `World`; `p_board` is open on the raid already, with the houses `near` (CityMeshes.borrow_near), and has not
## moved; `site`: the raided place (metres) that stays under the eye.
func play(p_coming: RaidAtHandCity, p_board: RaidBoardView, near: CityNear, site: Vector2) -> void:
	open(p_coming, p_board, near, site)
	_t = 0.0
	_on = true
	if not Motion.animating():
		_finish()
		return
	MotionSkip.register(self)
	WorldPanels.here(self, &"moving")
	show_at(0.0)


## All but the clock: `show_at` then shows any second of it.
func open(p_coming: RaidAtHandCity, p_board: RaidBoardView, near: CityNear, site: Vector2) -> void:
	coming = p_coming
	coming.hold_city()
	board = p_board
	_site = site
	var world := coming.city.stage as World
	var held := Vector3(site.x, 0, site.y) * world.look.metre
	_path = CameraPath.new(HeldPose.of(world.camera, held)).to(HeldPose.of(board.stage.camera, held), LOOK.tilt, &"answer")
	world.lend(board)
	_raid = world.open_raid(board.stage, near)
	board.process_mode = Node.PROCESS_MODE_DISABLED  # its own opening waits until it has the picture
	board._paper.hide()  # theirs is on the screen already, and stays


func seconds() -> float:
	return LOOK.ends


## The picture `t` seconds in.
func show_at(t: float) -> void:
	board.stage.look_from(_path.at(t))
	_raid.front(_site, LOOK.reach * ease(_part(t, LOOK.light), LOOK.bend))
	_raid.things(_part(t, LOOK.things))
	var own := _part(t, LOOK.board)
	board.marks.lay()
	board.marks.modulate.a = own
	board._hud.modulate.a = own
	coming.hand.laid = _part(t, LOOK.line)
	coming.hand.self_modulate.a = 1.0 - own  # the place's name and their sign: the board writes its own
	coming.hand.order.modulate.v = lerpf(1.0, board._paper.modulate.v, coming.hand.laid)
	coming.hand.redraw()
	coming.hand.verb.hide()
	var city := coming.city
	var gone := _part(t, LOOK.heat)
	city.line.position.y = -LOOK.heat_lift * gone
	city.marks.modulate.a = 1.0 - _part(t, LOOK.coins)
	city.marks.queue_redraw()
	city.hand.arrange()
	city.hand.self_modulate.a = 1.0 - gone  # its two words
	gone = _part(t, LOOK.photos)
	for p in city.hand.photos:
		p.scale *= 1.0 - gone
		p.visible = gone < 1.0
	coming.tie()


## MotionSkip: it runs.
func motion_running() -> bool:
	return _on


## MotionSkip: a press ends it.
func complete_motion() -> void:
	if _on:
		_finish()


func _process(delta: float) -> void:
	if not _on or MotionSkip.pause_open(self):
		return
	_t += minf(delta, EDGE.longest_step)
	if _t >= seconds():
		_finish()
	else:
		show_at(_t)


func _input(event: InputEvent) -> void:
	if _on:
		MotionSkip.handle(event, self)


## The board has the picture; the city's view waits out of sight until the raid is over.
func _finish() -> void:
	_on = false
	show_at(seconds())
	board.process_mode = Node.PROCESS_MODE_INHERIT
	coming.hand.hide()
	coming.hand.order.modulate.v = 1.0
	var city := coming.city
	board._paper.show()
	city.hide()
	city.hand.self_modulate.a = 1.0
	city.line.position.y = 0.0
	city.marks.modulate.a = 1.0
	WorldPanels.left(self)
	ended.emit()


static func _part(t: float, beat: Vector2) -> float:
	return clampf((t - beat.x) / (beat.y - beat.x), 0.0, 1.0)
