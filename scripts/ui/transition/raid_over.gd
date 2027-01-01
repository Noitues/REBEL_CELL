class_name RaidOver
extends Control
## The raid is over: from the board back to the city, one camera, one world (F6; docs/storyboards/transitions/F6_raid_over.md). It is given both views, the
## campaign before and after, and how each raided place ended; it changes no state. What was lost, who was taken, who comes home and what our HQ
## has left is what differs between the two models. A press ends it at once; an open panel holds it; reduce effects and headless show the end.
## At the end the city view is its own again, with the new model; the board shows nothing any more and may be freed.

## How a raided place ended: they found something (red cross), all was burned (our yellow loop), it held.
enum Mark { NONE, CROSS, LOOP }

const LOOK: RaidOverLook = preload("res://content/config/raid_over_look.tres")
const EDGE: EdgeLook = preload("res://content/config/edge_look.tres")
## The raid's light runs back fast at first, then slows down towards the site.
const FRONT := 2.2
const NONE := CityViewModel.NOWHERE

## The city is the player's; the board may go.
signal ended

## Not the campaign's first raid: the same, a little faster (`RaidOverLook.pace_again`).
var again := false
var city: CityView
var board: RaidBoardView
var _raid: WorldRaid
var _quiet: CityQuiet
var _pencil: PencilSet
var _before: CityViewModel
var _after: CityViewModel
var _marks: Dictionary[int, Mark] = {}
var _lost: Array[int] = []
var _taken: Array[int] = []  # of these, what they found: what we burned ourselves gets no stroke of theirs
var _path: CameraPath
var _site := Vector2.ZERO
var _seen: Array[Dictionary] = []
var _held := Vector2.ZERO  # the city point that keeps its line on the screen
var _was := Vector3.ZERO  # how far the board's camera was down in the street
var _late := 0.0  # seconds the way up from the street takes longer
var _papers: Dictionary = {}  # what lay over the board at the end -> where it lay
var _t := 0.0
var _on := false
var _burnt := false  # the ground has the places of the city after the raid


func _init() -> void:
	name = "RaidOver"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Plays it. `p_city` stands on the `World`; it was open before the raid and still has the model `before`; `p_board` is its last picture; `raid`: the id its
## houses were prepared under (`CityMeshes.prepare_near`). `ends`: how each raided place (district number) ended, the last one last. `seen`: the marks as the board shows
## them last (`RaidOverRecord.marks`): ours go on from there. The board may stand over the whole raid or at the house's door.
func play(p_city: CityView, p_board: RaidBoardView, raid: String, before: CityViewModel, after: CityViewModel, ends: Dictionary[int, Mark], seen: Array[Dictionary] = []) -> void:
	open(p_city, p_board, raid, before, after, ends, seen)
	_t = 0.0
	_on = true
	if not Motion.animating():
		_finish()
		return
	MotionSkip.register(self)
	WorldPanels.here(self, &"moving")
	show_at(0.0)


## Puts both into one world without playing: `show_at` then shows any second of it.
func open(p_city: CityView, p_board: RaidBoardView, raid: String, before: CityViewModel, after: CityViewModel, ends: Dictionary[int, Mark], seen: Array[Dictionary] = []) -> void:
	_seen = seen
	_burnt = false
	city = p_city
	board = p_board
	_before = before
	_after = after
	_marks = ends
	_lost.assign(before.ours.filter(func(id: int) -> bool: return not id in after.ours))
	_taken.assign(_lost.filter(func(id: int) -> bool: return ends.get(id, Mark.CROSS) != Mark.LOOP))
	board.process_mode = Node.PROCESS_MODE_DISABLED  # not `hold`: that would stop the picture too
	for c in board.get_children():
		if c is CanvasItem and not c in [board.stage, board._hud, board.report]:
			(c as CanvasItem).hide()
	_papers.clear()
	for c: Node in [board.report as Node] + board._hud.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			_papers[c] = (c as Control).position
			c.z_index = 1  # over the city's marks, which are back already
	_quiet = CityQuiet.new(city)
	_raid = (city.stage as World).open_raid(board.stage, CityMeshes.of_session().borrow_near(raid))
	if city.get_parent() == board.get_parent() and city.get_index() < board.get_index():  # its marks lie over the raid's picture
		city.get_parent().move_child(city, board.get_index())
	city.show()
	_pencil = PencilSet.under(self)
	_site = city.stage.at(ends.keys().back())
	_was = board.stage.sunk()
	_late = LOOK.up if _was.x > 0.0 else 0.0
	_held = _site
	for q in _seen:
		if int(q["id"]) == int(ends.keys().back()):
			_held = q["under"]
	_plan_camera()


## The whole length, for so many photos on their way home.
func seconds() -> float:
	return _late + LOOK.home.y + LOOK.next * maxi(0, _walkers().size() - 1) + LOOK.ends_after


## The picture `t` seconds in.
func show_at(t: float) -> void:
	var up := 1.0
	if _late > 0.0:  # out of the street first
		up = CameraPath.eased(&"travel", clampf(t / (LOOK.down + _late), 0.0, 1.0))
		board.stage.come_up(_was, 1.0 - up)
	board.stage.look_from(_path.at(t))
	_put_away(part(t, LOOK.papers))
	_face_smoke()
	var beat := t - _late
	var lit := ease(1.0 - part(beat, LOOK.light), FRONT)
	_raid.front(_site, LOOK.reach * lit)
	if _late > 0.0:
		_raid.plan(1.0 if up < LOOK.up_things else 0.0)
		(board.stage._meshes["plan"] as MeshInstance3D).hide()  # there is none at the door
		_raid.things(1.0 - smoothstep(LOOK.up_things * 0.5, LOOK.up_things, up))
	else:
		_raid.plan(1.0 - part(beat, LOOK.plan))
		_raid.things(1.0 - part(beat, LOOK.things))
	city.marks.modulate.a = smoothstep(LOOK.up_things, 1.0, up) if _late > 0.0 else part(beat, LOOK.plan)
	_show_city(beat)


## Their report goes down, every panel over the edge it is nearest to: `share` of the way off the screen.
func _put_away(share: float) -> void:
	for c: Control in _papers:
		c.position = (_papers[c] as Vector2) + _way_out(c) * ease(share, 2.0)
		c.visible = share < 1.0
	board.report._dark.self_modulate.a = 1.0 - share


## How far `c` goes until it is off the screen (px).
func _way_out(c: Control) -> Vector2:
	var lay := Rect2(_papers[c], c.get_combined_minimum_size().max(c.size))
	if c == board.report or lay.size.x >= board.size.x:
		return Vector2(0, board.size.y)
	var mid := lay.get_center() / board.size
	var least := minf(minf(mid.x, 1.0 - mid.x), minf(mid.y, 1.0 - mid.y))
	if least == mid.y:
		return Vector2(0, -lay.end.y - LOOK.clear)
	if least == 1.0 - mid.y:
		return Vector2(0, board.size.y - lay.position.y + LOOK.clear)
	return Vector2(-lay.end.x - LOOK.clear if least == mid.x else board.size.x - lay.position.x + LOOK.clear, 0)


## The share of `beat` (from, to) that is over at `t`.
static func part(t: float, beat: Vector2) -> float:
	return clampf((t - beat.x) / (beat.y - beat.x), 0.0, 1.0)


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
	_t += minf(delta, EDGE.longest_step) * (LOOK.pace_again if again else 1.0)
	if _t >= seconds():
		_finish()
	else:
		show_at(_t)


func _input(event: InputEvent) -> void:
	if _on:
		MotionSkip.handle(event, self)


func _finish() -> void:
	_on = false
	close()
	WorldPanels.left(self)
	ended.emit()


## The city takes its things back and shows the campaign after the raid; the board is out of the picture.
func close() -> void:
	_raid.leave()
	_put_away(1.0)
	board.hide()
	hide()
	city.stage.camera.yaw_deg = city.look.yaw_deg
	city.stage.camera.pitch_deg = city.look.pitch_deg
	city.hand.self_modulate.a = 1.0
	city.marks.modulate.a = 1.0
	_quiet.warm(_after.heat, _after.raid_line())
	_quiet.let_go(_after)
	city.raise_lamps()


## The raided place goes straight across the screen: from where the board has it to beside us, then to its place in the city at rest.
func _plan_camera() -> void:
	var ground := city.stage
	var look := city.look
	var held := Vector3(_held.x, 0, _held.y) * look.metre
	ground.camera.yaw_deg = look.yaw_deg
	ground.camera.pitch_deg = look.pitch_deg
	ground.stand(ground.rest(_after))
	var rest := HeldPose.of(ground.camera, held)
	var beside := HeldPose.new(held, LOOK.near_px, look.yaw_deg, look.pitch_deg, LOOK.near_wide * look.metre)
	_path = CameraPath.new(HeldPose.of(board.stage.camera, held)).to(beside, LOOK.down + _late).rest(LOOK.still).to(rest, LOOK.back)


func _show_city(t: float) -> void:
	var dead := part(t, LOOK.dies)
	var lit: Dictionary[int, float] = {}
	for id in _lost:
		lit[id] = 1.0 - dead
	var facts := CityQuiet.facts(_after if dead >= 1.0 else _before, [], _taken if dead >= 1.0 else ([] as Array[int]))
	_quiet.light(facts, lit)
	city.stage.keep(NONE)
	if dead >= 1.0 and not _burnt:
		_burnt = true
		city.stage.set_places(_after)
	if _burnt:
		for id in _after.scars:  # what burned earlier is there already
			city.stage.set_scar(id, part(t, LOOK.scar) if id in _lost else 1.0)
	city.stage.set_hush(city.look.raid_dark * (1.0 - part(t, LOOK.lifts)))
	var fires := _after.fires if dead > 0.0 else ([] as Array[int])
	city.stage.set_fires(fires.map(func(id: int) -> Vector4: return Vector4(city.stage.at(id).x, city.stage.at(id).y, city.look.fire.x, city.look.fire.y)))
	_quiet.mark(facts, roundi(lerpf(_before.health, _after.health, part(t, LOOK.bars))))
	_quiet.warm(_before.heat, _before.next_line(), false, 1.0 - part(t, LOOK.heat))
	city.hand.self_modulate.a = part(t, LOOK.heat)  # its two words; the photos are children
	_draw_marks(t, dead)
	_people(t, dead)


## Our pencil and theirs on the raided places. The cross goes when the place is gone: from then on the city says so itself.
func _draw_marks(t: float, dead: float) -> void:
	var here := smoothstep(0.0, 1.0, clampf((t + _late) / (LOOK.down + _late), 0.0, 1.0))
	_pencil.begin()
	for id: int in _marks:
		var c := city.stage.pixel(city.stage.at(id))
		var loop := LOOK.loop
		var half := Vector2.ONE * LOOK.cross
		var n := _seen.find_custom(func(q: Dictionary) -> bool: return int(q["id"]) == id and q["half"] != Vector2.ZERO)
		if n >= 0:
			var from: Vector2 = _seen[n]["half"]
			c = city.stage.pixel((_seen[n]["under"] as Vector2).lerp(city.stage.at(id), here))
			loop = from.lerp(loop, here)
			half = from.lerp(half, here)
		if _marks[id] == Mark.LOOP:
			_pencil.circle("loop%d" % id, c, loop, GreasePencilMark.Ink.PLAN, 4, 1.0, true)
		elif _marks[id] == Mark.CROSS and not (dead >= 1.0 and id in _lost):
			_pencil.cross("cross%d" % id, Rect2(c - half, half * 2.0), GreasePencilMark.Ink.THREAT, 0.0, 1, 1.0)
	_pencil.end()


## Who stood at a place and is in the hand afterwards, free or taken.
func _walkers() -> Array[int]:
	var out: Array[int] = []
	for i in mini(_before.crew.size(), _after.crew.size()):
		if int(_before.crew[i].get("site", NONE)) != NONE and int(_after.crew[i].get("site", NONE)) == NONE:
			out.append(i)
	return out


## Person `i` after the raid. Who is not in the crew any more was taken: a raid that ends the campaign leaves nobody.
func _then(i: int) -> Dictionary:
	return _after.crew[i] if i < _after.crew.size() else _before.crew[i].merged({"lost": true}, true)


## Everybody: at their place, on the way, or in the hand, where the city view has them.
func _people(t: float, dead: float) -> void:
	var look := city.look
	var walks := _walkers()
	var slots := _after.in_hand()
	for i in city.hand.photos.size():
		var p := city.hand.photos[i]
		var home := city.hand._hand_at(maxi(slots.find(i), 0))
		var k := walks.find(i)
		var share := 1.0
		var from := home
		var off := Vector2.ZERO
		if int(_before.crew[i].get("site", NONE)) != NONE:
			from = city.hand._goal(i, 0, "post%d" % int(_before.crew[i]["site"]))
			off = city.hand.beside_name(int(_before.crew[i]["site"]), look.posted_at)
			share = ease(part(t, LOOK.home + Vector2.ONE * LOOK.next * k), -1.8) if k >= 0 else 0.0
		var now := from.lerp(home, share)
		now.y -= sin(share * PI) * LOOK.arc
		var out := part(t, LOOK.photos)
		var then := _then(i)
		var taken: bool = then.get("lost", false) and not _before.crew[i].get("lost", false)
		p.person = then if taken and dead >= LOOK.taken_at else _before.crew[i]
		p.posted = share <= 0.0 and not taken
		p.lit = false
		if dead >= 1.0 and i < _after.crew.size() and _after.post_of(i) == NONE:  # the place they started from is lost, and its sign with it
			p.post = ""
		p.visible = out > 0.0
		p.stand(Vector2(now.x, now.y) - off * (1.0 - out) * (1.0 - share), now.z * maxf(out, 0.01), now.w)
		p.queue_redraw()
	city.hand.pin(city.marks.modulate.a, _lost if dead > 0.0 else ([] as Array[int]))
	_quiet.tie()


## Smoke is on cards: they turn with the camera.
func _face_smoke() -> void:
	var puffs := city.stage._smoke.multimesh
	var face := city.stage.camera.transform().basis
	for i in puffs.instance_count:
		var was := puffs.get_instance_transform(i)
		puffs.set_instance_transform(i, Transform3D(face.scaled(Vector3.ONE * was.basis.x.length()), was.origin))
