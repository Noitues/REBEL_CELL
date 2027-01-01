class_name RaidBoardMarks
extends Control
## Everything the raid writes on its city, placed with the stage's camera: the effects on the ground, the column's way in
## red grease pencil, roadblocks, traps, street features, sites with the crew's beacons, and the units on top. View only:
## it draws the frame it is given and walks the units there from the one before.

## The groups that have not come yet are numbered from 1 for the player.
## The last of them is in, or it is all burned: the board shows how the raid ended.
signal raid_over(jump: bool)

const GROUP_STEP := UiTheme.HEADING
## What `missing` may hold: the way they come, the rings where the next groups come in, the places a piece may go to, and all that lies on the
## map but the raided sites, the posts that wait for the crew.
const ROUTES := &"routes"
const RINGS := &"rings"
const PLACES := &"places"
const PIECES := &"pieces"
const POSTS := &"posts"
## A machine that drives in from outside has its full size after this share of its way.
const COMES_IN := 0.35
const SLOT_ALPHA := 0.55
## A corner's units stand side by side this many radii apart.
const STACK_STEP := 2.3
const HELD_ALPHA := 0.4
const PULSE := 2.4
## The unit nearest to the site breathes so slowly (seconds), and grows by so much of its size.
const FIRST_BEAT := 1.8
const FIRST_GROWS := 0.1
## The crosshair on the site (its radii); in the last turn it beats so fast (radians a second), and rings come in on it from so far.
const CROSS_R := 1.34
## Seen from so much farther off than when its place was found its plate has another one; and one while the crew goes to its posts.
const WIDER := 0.85
enum Plate { PLAN, WHOLE, CREW }
## So many places of the plate are tried in one picture.
const SEEKS := 80
## So near (`stage.near()`) the camera is still over the map.
const OVER_MAP := 0.05
## So far (in its ring) from the site no sign of the city's stands on the red way.
const RUNS_IN := 2.2
const LAST_PULSE := 5.0
const LAST_RING := 1.7
## What stands beside it then, how large, how far from its plate (px), how it leans.
const LAST_WORD := "LAST TURN" # TR
const LAST_STEP := 46
## So far under the bar and its hearts (px at 1080).
const LAST_GAP := 8.0
const LAST_TILT := -0.06
## So many hearts a raid can cost; each so large (its share of the room it has).
const HEARTS := 5
const HEART := 0.42
## Whoever holds the site they come for stands at its upper side (its ring), their name so far (px) beside their light, so high on it (shares of it).
const POST_AT := Vector2(1.6, -0.45)
const TAG_BESIDE := 6.0
const TAG_HIGH := 1.2
## While the raid still runs the cross on a lost site is so much smaller: it strikes out the site, not who stands beside it.
const LOST_RUNS := 0.62
const ROW_OF := 3
const HELD_STEP := 1.6
const COMBO_R := 54.0
## A loop round one machine, in shares of its height.
const RING_R := 0.95
## The loop of a whole event comes no nearer to the picture's edge than this (px); one round those who stand there leaves the picture with them.
const RING_EDGE := 12.0
## A fire at a site wants a lot this wide each way (metres), and is looked for in so many directions; houses further off than this are not asked.
const LOT := 11.0
const LOT_WAYS := 16
const LOT_NEAR := 400.0
## The site's sign stands this high over its fire (metres).
const FLAMES_HIGH := 34.0
const BADGE_HIGH := 56.0
## A machine that has just come drives this far (metres), and looks this far ahead on its way.
const COMES_FROM := 130.0
const LOOK_ON := 9.0
## A name keeps this far under the top bar.
const NAME_CLEAR := 26.0
## Who was turned round runs so far (metres) at once, at so many metres a second, each so many seconds after the one before.
## The ring round a trap or a site, in its own sizes; how far a unit's symbol reaches with its edge (its own radii); how much a ring has to be larger than
## a square to go round its corners, and the air between (px at 1080).
const TRAP_RING := 1.7
const UNIT_EDGE := 1.3
const ROUND_CORNERS := 1.2
const RING_AIR := 4.0
## At the end their symbols step back this far on the map: the site is what counts then.
const AFTERWARDS := 0.35
## Up close a sprung sticker flies off from there beside it (its radii), so much further by the time it is gone.
const PEEL_FROM := Vector2(-2.1, -1.5)
const PEEL_ON := 1.3
const CREEP := 34.0
const CREEP_SPEED := 27.0
const CREEP_WAIT := 0.07
## The dust their feet throw up as they set off (a share of a container's).
const CREEP_DUST := 0.2
const STRIDE := 9.0
## How much of a distance away from the camera does not count between two of them.
const STACKED := 0.3
## No car is parked nearer to where a machine goes than this share of a trooper's height, and round where it stands so many metres more.
const ROOM_MADE_BY := 0.85
const ROOM_MADE := 14.0
## They run this far (metres) to the left or right of the middle of the street, in turn.
const ABREAST := 9.0
## Who walks keeps this share of the room that those who stand have.
const PASSING := 0.9
## Seen from the street a step takes this much longer: they run, they do not jump.
const NEAR_PACE := 1.8
## So flat is what a container has come down on (shares of its height).
const FLAT := 0.22
## How far past the end of a roadblock the sign of a feature in its street is (px at 1080p, to its middle).
const PAST_BAR := 15.0
## What the city has of its own shows on their way, and this near to the pointer (px).
const FEATURE_NEAR := 90.0
## A sticker comes down from this many times its size; a mark grows by this power of the camera's zoom.
const SLAP_FROM := 1.9
const GROW := 0.42
## A unit that is caught jumps by this share of its size.
const JOLT := 0.6
## Units closer than the models are wide move apart: how often that is tried, and how hard.
const APART_TRIES := 14
const APART := 0.55
## A ram stands this far (model heights) before the wall, and goes back this far for its next run.
const RAM_GAP := 1.1
## Where a TRUCK's plough meets the wall: heights before the middle of it.
const NOSE := 1.14
## Small marks go this near a unit (shares of its symbol's size).
const CROWD := 3.0
## How often the symbols on the map are looked over so that none covers another.
const ASIDE_TURNS := 8
## The fuse at the top takes this much of the screen (px of 1080).
const TOP_BAR := 80.0
## Metres a machine keeps from the edge of the highway over its street.
const UNDER_DECK := 32.0
## How far the corner of a sticker on the road is from its middle, in its width.
const STICKER_END := 0.65
const RAM_RUN := 0.3
## How fast the blow of a ram passes, in runs.
const RAM_KICK := 6.0
const BAD_R := 1.5
## The phases after a raid: a play is kept.
## How far apart (in stickers) two plays on one spot are.
const PLAY_STEP := 3.4
## So long (seconds) after a frame came all that moves on the map for it has moved; so long after the pointer or the hand did something, what answers it.
## `carried` to `struck` are at IN_HAND in `_drawn_for`.
const SETTLES := 3.0
const ANSWERS := 1.0
## And this is one picture.
const ONCE := 0.05
const IN_HAND := 2
const AFTER := ["gain", "gained", "keep", "kept"]
## Sites at the edge while the crew goes to its posts: how far outside the raid's room (px, less than 0 = inside), and apart (in sites).
const EDGE_OUT := -44.0
const EDGE_STEP := 5.4

var look: RaidBoardLookData
var stage: RaidBoardStage
var model: RaidBoardModel
## Where panels are: no words there.
var keep_clear: Array[Rect2] = []
## A panel that is not there yet but may come (px): the sign of the site keeps off that too.
var later := Rect2()
## The row under the hand extra pieces come to.
var soon := Rect2()
## Lab: a combo's word stays on, for stills.
var hold_words := false
## What the pointer is on: a yellow circle where a click does something, a red slash where it may not go (A-129).
var pointed: Dictionary = RaidBoardHands.NOTHING
## What is in hand.
var hands := RaidBoardHands.new(self)
## The side streets a GHOST can send them down.
var sides := RaidBoardSides.new(self)
var _bars := RaidBoardBars.new()
## Who would be lost by the choice the player points at ("" = nobody).
var struck := ""
## Where the pointer carries the held sticker (none while INF).
var carried := Vector2.INF
## The camera rests: only then is a loop begun.
var still := true
## Whom the event at hand catches, or is about to (unit ids), the first one first.
var caught: Array[int] = []
## The piece of ours that is worth a look now (`hint`), as `pointed`.
var hinted: Dictionary = {}
## What a part has not put on the board yet (ROUTES, RINGS, PLACES, PIECES, POSTS): it is not there for anybody.
var missing: Array[StringName] = []
## Unit id -> the share of its size its symbol has on the map; who is not in it is as large as ever.
var sizes: Dictionary = {}
## The groups whose ring says where they will come in; each frame sets it to those the player knows of.
var rings: Array[int] = []
var _hot := ""  # what the pencil has its ring or slash on
## Raided site (its place in `targets`) -> how large its crosshair is; who is not in it wears it as ever.
var crosses: Dictionary = {}
var _late: Dictionary = {}  # unit id -> seconds it sets off after the first
var _walk_each := 0.0  # seconds each of them walks, 0: as long as the walk of the frame
var _due: Dictionary = {}  # the frame that catches them
var _was: Dictionary = {}  # unit id -> the unit in the frame before, empty when the frame was shown at once
var _looped := 0  # how many units have a loop round them, or are due one
var _went := false  # somebody walks, or walked, in this frame
var _met_since := PackedFloat32Array()  # for each point of `_met_by`: seconds since that unit was reached
var _loop_since := PackedFloat32Array()  # for each loop of `_loops_of`: since the last in it was
## Site -> how far the light of its crew leans aside from the way of the raid (radians), once it has come to rest.
var lamp_leans: Dictionary = {}
var _bars_for: Array = []  # camera, frame and the plate's place they were asked for with
var _placed_px := 0.0  # so long 100 metres were then
var _placed_t := -INF  # when it was found, and whether the camera came down before that: then it goes there
var _glides := false
var _plate_was := RaidBoardPlatePlace.UNDER  # where it stood before it went there
var fan := RaidBoardFan.new(self)  # where the stickers of our traps lie
var _seek: RaidBoardPlatePlace  # the search for it, and in which frame and size of the map, for which place
var _seek_in: Array = []
var _placed: Dictionary[Plate, Vector2] = {}  # where the plate stands by its sign (RaidBoardPlatePlace.UNDER), for the whole raid
var _plate_last := Plate.PLAN
var _covered := false  # whether a panel lies on it, and for what that was asked
var _covered_for: Array = []
var _gives_up: Dictionary[Plate, bool] = {}  # it went for a panel once: no second time
var _sides: Dictionary = {}  # site -> how far from its sign its light stands (px at 1080p)
var _posts := RaidBoardPostPlace.new(self)
var _sided: Dictionary = {}  # for which frame and which map that is
## Where the pointer is (px).
var pointer := Vector2.INF
var _leans: Dictionary = {}  # the last loop round machines: its box, half its axes (px) and how it leans
var _edges: Dictionary = {}  # key of a combo's loop -> its line (px): the dark under it
var _now: Dictionary = {}
var _before: Dictionary = {}
var _walks: Dictionary = {}  # unit id -> its way (city metres)
var _aimed: Dictionary = {}  # `aimed_at`, of model `_aimed_in`
var _aimed_in: RaidBoardModel
var _faces: Dictionary = {}  # unit id -> [what `_down_street` was asked for it, what it said]
var _ways_at: Dictionary = {}  # `_streets_of`, of model `_ways_in`
var _ways_in: RaidBoardModel
var _stirs := 0.0  # seconds all of the map is still drawn in every picture (`stir`)
var _drawn_for: Array = []  # what it was drawn for last
var _afresh := true  # everything on the map lies elsewhere than in the picture before, or is another frame's
var _happened := true
var _happens := true  # something may still move on it
var _shown_features := PackedVector2Array()  # where the features are (px)
var _by_pointer: Array[int] = []
var _bulk := 1.0  # the size of things `_spots` was made for
var _spots: Dictionary = {}  # unit id -> where its model stands (city metres)
var _left: Dictionary = {}  # the same, one frame before
var _walked := 1.0
var _eventful := 0.0  # 1: the camera is at an event
var _charges: Dictionary = {}  # unit id -> {street, t}: it breaks through the roadblock there
var _walk_seconds := 1.0
var _turned := 0.0  # when this frame began (as _t)
var _cleared := false  # parked cars are out of the way of this frame's walks
var _crept: Dictionary = {}  # id -> how far (metres) one that was turned round has already run
var _huddle: Array[int] = []  # who will be under the container the camera goes down to: they stand close together, at `_huddle_at` (city metres)
var _huddle_at := Vector2.INF
var _box_due := -1  # the street a container comes down on in the frame that is waited for
var _doomed: Array[Dictionary] = []  # units that are out: {unit, from, to (metres), t, hit: seconds until they break, boxed, falls: what a part says of it}
var _ending := false  # the end is due once the last of them has walked
var _over_now := false  # and has come
var _lost: Array[int] = []  # the targets that are gone
var _word_left := 0.0
## A doubled trap has a second sticker under it, so far off (trap stickers); a wire reaches so far to each side.
const TWIN_AT := Vector2(0.38, -0.42)
const WIRE_LONG := 1.9

var _beats: Dictionary = {}  # site -> seconds since its sign beat
var _slaps: Dictionary = {}  # corner -> seconds since its sticker came down
var _peels: Array[Dictionary] = []  # sprung stickers on their way off: kind, corner, t
var _named: RaidSticker
var _aimed_with := -1  # the camera the pencil was laid for
var _t := 0.0
var _under := Control.new()
var _pencil: PencilSet
var _over := RaidBoardLayer.new()
## The units' symbols: they give way to the models as the camera comes near.
var _icons := RaidBoardLayer.new()
## A combo's circle and word: over the units it caught.
var _call: PencilSet
var _rings: PencilSet  # round who and what a piece of ours is about: under the symbols, so none is crossed out by it
## The pencil line of their way in; the beads that count how long they are held.
var route: RaidBoardRoute
var beads: RaidBoardBeads
## Whose way to a site they are after is the shortest in the frame at hand (its id; -1: nobody).
var first := -1
var _fronts: Dictionary = {}  # corner of a site and what is shut -> RaidBoardFront: how far it is from everywhere
## Where those who stand together are drawn on the map, so that they hide nothing of yours.
var heaps := RaidBoardHeaps.new(self)
## In the next frame that is shown the red line changes so many seconds later (a part's `waits`).
var line_waits := 0.0
## The moment something strikes.
var hits: RaidBoardHits
## How long (seconds) the name of the next frame's combo is up.
var name_seconds := 0.0
## The parts of the board, that may stand, move and draw things here.
var parts: Array[RaidBoardPart] = []
var _sayers: Dictionary = {}  # `_who_say`
var _sayers_of := -1
static var _own_words: Dictionary = {}  # script of a part -> its functions, how often each is written
## A part of the board shows the fire at the end, or what may be kept: then the marks do not.
var own_pyre := true
## The camera is where the raid ends.
var at_door := false
var own_plays := true
## The house of target `i`: {middle: city point, roof: where whoever holds it stands (world units), still: who has not gone yet though the raid is over, wait: it is lost, but that has not been told yet}. Up close it says what the site's sign says on the map.
var houses: Dictionary = {}
## The cue list says when the combo of the next frame is named (`name_now`), not the blow.
var cued := false
var _is_cued := false
var _loop_ids := PackedInt32Array()  # which of the combo's units each loop begins with: a loop keeps its line when another leaves the picture
var _name_by := -1  # the loop the name was put to
var _word_wait := 0.0  # seconds until a combo is named: what made it is down first


func _init(p_look: RaidBoardLookData, p_stage: RaidBoardStage) -> void:
	look = p_look
	name_seconds = look.name_seconds[0]
	stage = p_stage
	name = "Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [_under, _over, _icons]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.name = "Ground"
	_over.name = "Pieces"
	_icons.name = "Symbols"
	route = RaidBoardRoute.new(self)
	beads = RaidBoardBeads.new(self)
	add_child(_under)
	_pencil = PencilSet.under(self)
	add_child(_over)
	_rings = PencilSet.under(self)
	add_child(_icons)
	hits = RaidBoardHits.new(look, stage)
	add_child(hits)
	_call = PencilSet.under(self)
	_under.draw.connect(_draw_under)
	_over.draw.connect(_draw_over)
	_icons.draw.connect(_units)


## The scale of a px measure drawn for 1080p.
func k() -> float:
	return size.y / 1080.0 * pow(stage.zoom(), GROW)


func _at(corner: int) -> Vector2:
	return stage.pixel(model.corners[corner])


## Shows frame `f`; `jump` puts the units in place at once.
func show_frame(p_model: RaidBoardModel, f: Dictionary, jump: bool = false) -> void:
	if model != p_model:
		_fronts.clear()
		_sides.clear()
		_sided.clear()
		_faces.clear()
		_placed.clear()
		_gives_up.clear()
		_seek = null
		_plate_last = Plate.PLAN
	model = p_model
	_before = _now
	_now = f
	_late = {}
	_walk_each = 0.0
	rings = to_come(f)
	if jump:
		_glides = false
		_placed_t = -INF
	_walks.clear()
	_cleared = false
	_walked = 1.0
	_walk_seconds = look.step_seconds
	_was = {}
	if not jump and not _before.is_empty() and not Settings.reduce_motion:
		for u: Dictionary in _before["units"]:
			_was[int(u["id"])] = u
		for u: Dictionary in f["units"]:
			var way := model.walked(_was.get(int(u["id"]), {}), u)
			if way.size() < 2 and _is_new(int(u["id"])) and int(u["corner"]) >= 0:
				way = _way_on(u)
			if way.size() > 1:
				_walks[int(u["id"])] = way
				_walked = 0.0
				if u.has("way_in"):
					_walk_seconds = look.rush_seconds
	_went = _walked < 1.0
	if stage.near() > 0.5:
		_walk_seconds *= NEAR_PACE
	if not (f["combos"] as Array).is_empty():
		_word_left = name_seconds
	elif jump:
		_word_left = 0.0
	elif _word_left > 0.0:  # the next frame is on: what was named is over
		_word_left = 0.0
		if _named != null and _named.visible:
			_named.peel()
	_sticker_news(jump)
	if jump or Settings.reduce_motion or Settings.reduce_effects:
		hits.clear()
	else:
		hits.strike(model, _before, f, _walk_seconds if _walked < 1.0 else 0.0)
	_is_cued = cued and not jump
	_word_wait = INF if _is_cued else hits.due() + (look.name_after if hits.striking() else 0.0)  # the blow first
	stage.effects.show_frame(f, jump)
	stage.figures.decks = model.city.decks
	stage.props.arrows.stands.clear()
	stage.props.arrows.more = not beads.power_for(RaidBoardVoice.ORDERS, f).is_empty()
	for u: Dictionary in f["units"]:
		if int(u["back"]) > 0 and int(u["corner"]) >= 0:
			stage.props.arrows.stands[int(u["id"])] = out_from_under(model.corners[int(u["corner"])], int(u["corner"]))
	stage.props.show_frame(f, _before, jump or Settings.reduce_motion)
	stage.works.show_frame(f, jump or Settings.reduce_motion)
	heaps.turn(jump)
	stage.set_light(f)
	stage.shut_ways(RaidBoardShutWays.dark(f))
	first = _nearest(f)
	_charges.clear()
	if hits.striking():
		for q in RaidBoardHits.between(_before, f):
			if q["kind"] == "WALL":
				for u: Dictionary in _before["units"]:
					if int(u["smash"]) == int(q["street"]) and not u["out"]:
						_charges[int(u["id"])] = {"street": int(q["street"]), "t": 0.0}
	_doom(_before if not jump else {}, f)
	_left = _spots
	_spots = _spread()
	_stand(0.0)
	expect(_before if not jump else {}, f)
	for u: Dictionary in f["units"]:
		if String(u["by"]) in ["FIRE", "FOAM"] and since(u) < 0.0:  # the blow is where it stands, not at its corner
			hits.meet(int(u["id"]), -since(u), _spots.get(int(u["id"]), model.corners[int(u["corner"])]))
	_looped = 0
	_count_word(0.0)
	if _was.is_empty():  # all of it at once
		_word_wait = minf(_word_wait, -look.loop_after)
	_name_combo(jump)
	route.turn_to(f["routes"], jump or Settings.reduce_motion, line_waits)
	line_waits = 0.0
	_ending = f["phase"] == "done" or model.lost(f) != _lost
	if jump or f["phase"] != "done":
		_over_now = false
	if _now["phase"] in AFTER:
		_over_now = true
	if _ending and _walked >= 1.0:
		_end(jump)
	_lay_pencil()
	stir()
	_afresh = true
	_under.queue_redraw()
	_over.queue_redraw()


## The way a machine that has just come drives in, from out of the picture: along the street of its corner that runs most nearly straight on.
func _way_on(u: Dictionary) -> PackedVector2Array:
	var n := int(u["corner"])
	var ahead := (model.corners[int(u["next"])] - model.corners[n]).normalized() if int(u["next"]) >= 0 else Vector2.ZERO
	var out := PackedVector2Array()
	var best := INF
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if int(s["a"]) != n and int(s["b"]) != n:
			continue
		var line := model.course(i).duplicate()  # the course belongs to the city
		if line[0].distance_to(model.corners[n]) > line[line.size() - 1].distance_to(model.corners[n]):
			line.reverse()
		line = PencilShapes.trim(line, 0.0, COMES_FROM)
		var turn := (line[line.size() - 1] - line[0]).normalized().dot(ahead)
		if line.size() > 1 and turn < best:
			best = turn
			out = line
	if best > 0.0:  # no street comes from out there: straight on
		return PackedVector2Array([model.corners[n] - ahead * COMES_FROM, model.corners[n]])
	out.reverse()
	return out


## Which stickers came down since the frame before, and which were sprung and peel off.
func _sticker_news(jump: bool) -> void:
	_slaps.clear()
	if jump or _before.is_empty() or Settings.reduce_motion:
		_peels.clear()
		return
	var had := {}
	for t: Dictionary in _before["traps"]:
		had[int(t["corner"])] = t["kind"]
	for t: Dictionary in _now["traps"]:
		if not had.has(int(t["corner"])):
			_slaps[int(t["corner"])] = 0.0
		had.erase(int(t["corner"]))
	for n in RaidBoardBeads.cut_through(_before, _now):
		had.erase(n)
	for n: int in had:
		_peels.append({"kind": had[n], "corner": n, "t": 0.0, "off": fan.last(n)})
		if had[n] == "ORDERS":
			stage.quiet(model.corners[n], look.effect_radius * 3.0)
		for z: Dictionary in (_now["foams"] as Array) + (_now["fires"] as Array) + (_now["jams"] as Array) + (_now["dark"] as Array):
			if int(z["at"]) == n:
				stage.quiet(model.corners[n], look.effect_radius * 2.0)


## The camera is `share` of the way (0 to 1) at an event: the routes and the free places, which are for planning, step back from it.
func set_event(share: float) -> void:
	_eventful = share
	_pencil.visible = share < 0.5  # its ink has no half strength
	_under.modulate.a = 1.0 - share
	_over.queue_redraw()


## The last combo's name and loop are gone before the camera leaves them.
func drop_combo() -> void:
	_word_left = 0.0
	_call.drop("combo")  # at once: a cloth would wipe it in the picture while the city moves on under it
	if _named != null:
		_named.queue_free()
		_named = null
	if not _now.is_empty():
		_lay_pencil()


## The combo has been read: its name peels off and its loops are wiped away.
func end_combo() -> void:
	_word_left = 0.0
	if _now.is_empty():
		return
	_lay_pencil()
	if _named != null and _named.visible and _name_by != GONE:
		_drop_name()


## The name peels off by itself; the loops stay.
func _drop_name() -> void:
	_name_by = GONE
	_named.peel()


# --- when it reaches whom ------------------------------------------------------------------

## The units (ids) that frame `now` holds, sends back or puts in the dark and frame `before` did not: the nearest to what did it first.
func caught_in(before: Dictionary, now: Dictionary) -> Array[int]:
	return RaidBoardEvent.caught_in(stage.model, before, now)


## Frame `now` is about to follow on `before`: whom it catches, and where they will stand.
func expect(before: Dictionary, now: Dictionary) -> void:
	var box := fresh_box(before, now)
	_huddle.clear()
	_box_due = box
	if box >= 0:
		_huddle = RaidBoardDrops.under(model, box)
		_huddle_at = RaidBoardDrops.spot(model, box, look.number(&"DROP_IN"))
	caught = caught_in(before, now)
	_due = now


## The frame that is on the board, or is about to be.
func coming() -> Dictionary:
	return _due


## Where those `caught` stand, or will (city metres), in that order.
func held_at() -> PackedVector2Array:
	var out := PackedVector2Array()
	var stands := {}  # id -> its corner in the frame on the board
	for u: Dictionary in _now.get("units", []):
		stands[int(u["id"])] = int(u["corner"])
	for id in caught:
		for u: Dictionary in _due["units"]:
			var n := int(u["corner"])
			if int(u["id"]) != id or n < 0:
				continue
			var here: bool = stage.near() >= 0.5 and _spots.has(id) and stands.get(id, -1) == n
			out.append(_spots[id] if here else out_from_under(stage.model.corners[n], n))
	return out


## The ends of the sticker that lies on corner `n` (city points), none without a corner: whatever stands in front of the picture keeps off them.
func sticker_round(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if n >= 0:
		var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
		for i in 4:
			out.append(model.corners[n] + Vector2(sin(yaw), cos(yaw)).rotated(PI * (0.5 * i + 0.25) - look.flat_turn) * look.flat_sticker * STICKER_END)
	return out


## Seconds since the frame's effect reached unit `u`, negative while it is on its way there; INF when nothing new comes to it.
func since(u: Dictionary) -> float:
	var id := int(u["id"])
	if _was.has(id) and is_same(_due, _now):
		for p in _who_say(&"met"):
			var met := p.met(u)
			if met != INF:
				return met
	if not caught.has(id) or not _was.has(id) or not is_same(_due, _now):
		return INF
	var at: Vector2 = _spots.get(id, model.corners[int(u["corner"])])
	var out := float(hits._reached.get(id, INF))
	match String(u["by"]):
		"FIRE":
			out = stage.effects.fire_at(at)
		"FOAM":
			out = stage.effects.foam_at(at)
	if out == -INF:  # its symbol stands beside the road: as it reaches its corner
		out = float(hits._reached.get(id, INF))
	if out == INF:
		return INF
	return minf(out, (_walked - 1.0) * _walk_seconds) if _walked < 1.0 else out


## In how many seconds the event reaches the first and the last of those it catches (x, y); less than 0: so long ago.
func reaches() -> Vector2:
	var out := Vector2(INF, -INF)
	for u: Dictionary in _now["units"]:
		var gone := since(u)
		if gone != INF:
			out = Vector2(minf(out.x, -gone), maxf(out.y, -gone))
	return out if out.x != INF else Vector2.ONE * hits.due()


## In how many seconds which fact of the frame comes true (RaidBoardCues.FACTS): it reaches the first of them, and the last; the first one has come
## to rest; has turned round; the container is down.
func facts() -> Dictionary:
	var due := reaches()
	var out := {"contact": due.x, "last": due.y, "turned": due.x}
	out["settled"] = due.x + stage.figures.settles(look.settle_seconds)  # JOIN (acts)
	var falls := INF
	for q: Dictionary in stage.props.boxes.down.values():
		if float(q["t"]) > 0.0:
			falls = minf(falls, float(q["t"]))
	if falls != INF:
		out["landed"] = falls
	return out


## Whether a combo's name is up, or still to come.
func named() -> bool:
	return _word_left > 0.0


## The name stands or is about to: the blow stays at its height.
func at_peak() -> bool:
	return _word_left > look.peak_ends and _word_wait < look.peak_from and not _circled().is_empty()


## The loop steps back once it was seen, so that the blow in it is the brightest.
func _fade_loops() -> void:
	if stage.near() <= 0.5:
		return
	for i in _loop_ids.size():
		var m := _call.mark("combo%d" % _loop_ids[i])
		if m != null and i < _loop_since.size():
			var up := minf(-_word_wait - look.loop_after, _loop_since[i] - look.loop_next)
			m.modulate.a = loop_shows(up)


## How much (1 at first) a loop still shows that has stood for `up` seconds.
func loop_shows(up: float) -> float:
	return lerpf(1.0, look.loop_rest, smoothstep(0.0, look.loop_fades, up - look.loop_stands))


## The same for a part's own loop under the name.
func own_loop_shows() -> float:
	return loop_shows(-_word_wait) if named() and stage.near() > 0.5 else 1.0


## Seconds until the combo is named: it hangs on the first of its units that is reached, else on the blow.
func _count_word(delta: float) -> void:
	_word_wait -= delta
	var c := _circled()
	if c.is_empty() or _is_cued:
		return
	var first := -INF
	for u: Dictionary in _now["units"]:
		if (c["us"] as Array).has(u["id"]) and since(u) != INF:
			first = maxf(first, since(u))
	if first != -INF:
		_word_wait = look.name_after - first


## Whether unit `u` has its loop by now: the first after the name, the others as they are reached.
func _is_looped(u: Dictionary) -> bool:
	return _word_wait <= -look.loop_after and since(u) >= look.loop_next


func _loops_due() -> int:
	var c := _circled()
	return 0 if c.is_empty() or _word_left <= 0.0 else (_now["units"] as Array).filter(func(u: Dictionary) -> bool: return (c["us"] as Array).has(u["id"]) and _is_looped(u)).size() + int(_word_wait <= -look.loop_after)


## The end of the frame at once: everybody is reached, the combo is named and circled.
func finish() -> void:
	_was = {}
	still = true
	_glides = false
	_placed_t = -INF
	_walked = 1.0
	hits.clear()
	_doomed = _doomed.filter(func(q: Dictionary) -> bool: return not q.has("falls"))  # they are gone
	stage.figures.fallen()
	stage.effects.show_frame(_now, true)
	_stand(0.0)
	route.finish()
	var waited := _word_wait > -look.loop_after
	_word_wait = -look.loop_after
	if waited and _named != null and _word_left > 0.0:
		_put_name()
		_named.show()
	_lay_pencil()


## The combo is named now: the cue for it has come.
func name_now() -> void:
	if _word_wait > 0.0:
		_word_wait = 0.0
		_show_name()


func _show_name() -> void:
	if _named != null and not (_now["combos"] as Array).is_empty():
		_put_name()
		_named.show()
		_named.slap()
	_lay_pencil()


## A combo's name is stamped over the units it caught.
func _name_combo(jump: bool) -> void:
	var word := String(_circled().get("word", ""))
	if word == "":
		return
	if _named != null:
		_named.queue_free()
	_named = RaidPrint.new(word, Palette.PENCIL_PLAN, RaidPrint.ON_CITY)
	_named.name = "ComboName"
	_name_by = -1
	add_child(_named)
	_named.reset_size()
	_put_name()
	if _word_wait > 0.0:
		_named.hide()
	elif not jump:
		_named.slap()


## A leaning loop the picture's edge cuts leans on, smaller, as long as so much of it is left.
const LOOP_CUT := 0.8
## What of a machine its loop goes round up close, from its chest (its own heights): head and shoulders, feet, the beads under it. And so much wider.
const LOOP_CLEARS: Array[Vector2] = [Vector2(-0.28, -0.62), Vector2(0.28, -0.62), Vector2(-0.4, 0.5), Vector2(0.4, 0.5), Vector2(-0.25, 0.98), Vector2(0.25, 0.98)]
const LOOP_ROOM := 1.05
## It is so much flatter than they stand: there is more room beside them than below.
const LOOP_FLAT := 1.12
## And leans at most so far (radians).
const LOOP_LEANS := 0.5
## Up close its word stands this far (of its own height) above the loop's edge: no head is under it.
const CLEAR_OF_THEM := 1.35
## Or this far (of its own width) beside it.
const BESIDE := 0.06
## `_name_by` once the name has peeled off.
const GONE := -2


## The combo's word goes on the upper edge of its loop, where the camera has it now.
func _put_name() -> void:
	var c := _circled()
	if c.is_empty():
		return
	var loop := _loops_of(c)[0]
	if _name_by >= 0 and _named.visible and _loop_ids[0] != _name_by:
		_drop_name()  # its loop has left the picture
	if _name_by == GONE:
		return
	_name_by = _loop_ids[0]
	var at := Vector2(loop.get_center().x, loop.position.y)
	for p in parts:
		var whom := p.named_over(c)
		if stage.near() > 0.5 and whom != Vector2.INF:
			at.x = clampf(stage.pixel(whom).x, loop.position.x + _named.size.x * 0.5, loop.end.x - _named.size.x * 0.5)
	var bar := TOP_BAR * (k() if stage.near() < 0.5 else size.y / 1080.0)
	if at.y - _named.size.y * 0.8 < bar * 0.75 and loop.size.y > _named.size.y * 3.0:  # no room above a large one: on its lower edge, not on who is in it
		at.y = loop.end.y + _named.size.y * 0.3
	var room := stage.room()
	var goes := at - _named.size * Vector2(0.5, CLEAR_OF_THEM if stage.near() > 0.5 else 0.8)
	var over := bar + _named.size.y - loop.position.y  # so far it would lie on its loop
	if stage.near() > 0.5 and over > 0.0:  # no room above its loop: it goes beside it as the picture moves, not onto who is in it
		var beside := loop.end.x + _named.size.x * BESIDE if loop.get_center().x < room.get_center().x else loop.position.x - _named.size.x * (1.0 + BESIDE)
		goes.x = lerpf(goes.x, beside, smoothstep(0.1, 0.6, over / _named.size.y))
		for p in parts:
			if p.loop_leans() and p.named_over(c) != Vector2.INF:  # under the one it is about, on the lower edge
				goes = Vector2(stage.pixel(p.named_over(c)).x - _named.size.x * 0.5, loop.end.y - _named.size.y * 0.6)
	goes = _clear_of_arms(Rect2(goes.clamp(Vector2(room.position.x, bar), (room.end - _named.size).max(room.position)), _named.size), c, room) if stage.near() > 0.5 else goes
	var stays := goes.clamp(Vector2(room.position.x, bar), (room.end - _named.size).max(room.position))
	if _named.visible and -_word_wait >= name_seconds and absf(goes.x - stays.x) > _named.size.x * 0.5:
		_drop_name()  # it has been read, and what it names leaves the picture: it does not slide along the edge
		return
	_named.position = stays


## The arms of who turned round go up so far, from its chest (its own heights).
const ARMS := Rect2(-0.5, -1.15, 1.0, 0.95)


## Where (px) the name at `name_at` goes so that no raised arm of who turned round in combo `c` is under it: the nearest free place. Beside
## them it hangs lower, clear of the evidence.
func _clear_of_arms(name_at: Rect2, c: Dictionary, room: Rect2) -> Vector2:
	var body := stage.px(look.body_high * stage.bulk)
	var arms: Array[Rect2] = []
	for u: Dictionary in _now["units"]:
		if int(u["back"]) > 0 and not u["out"] and _spots.has(int(u["id"])) and ((c["us"] as Array).has(u["id"])):
			var chest := stage.pixel(_spots[int(u["id"])] + (_crept.get(int(u["id"]), Vector2.ZERO) as Vector2)) - Vector2(0, body * 0.4)
			arms.append(Rect2(chest + ARMS.position * body, ARMS.size * body))
	var tries := PackedFloat32Array([name_at.position.x])
	for r in arms:
		tries.append_array([r.position.x - name_at.size.x, r.end.x])
	var best := name_at.position
	var least := INF
	for x in tries:
		var there := Rect2(Vector2(x, name_at.position.y + (name_at.size.y * 0.5 if x != name_at.position.x else 0.0)), name_at.size)
		if absf(x - name_at.position.x) < least and x >= room.position.x and there.end.x <= room.end.x and not arms.any(func(r: Rect2) -> bool: return r.intersects(there)):
			least = absf(x - name_at.position.x)
			best = there.position
	return best


## How far (metres) a unit that turned round will have run when its combo is read: the loop waits for it there.
func _runs_to(u: Dictionary) -> Vector2:
	var back: Array = u.get("way_back", [])
	if int(u["back"]) <= 0 or back.is_empty() or int(back[0]) == int(u["corner"]) or Settings.reduce_motion:
		return Vector2.ZERO
	var at: Vector2 = _spots[int(u["id"])]
	return (_run_goal(u, int(back[0])) - at).normalized() * CREEP


## Where in the street to corner `to` unit `u` runs: each in a lane of its own.
func _run_goal(u: Dictionary, to: int) -> Vector2:
	var ahead := (model.corners[to] - model.corners[int(u["corner"])]).normalized()
	return along(model.path([int(u["corner"]), to]), CREEP + look.road_half) + ahead.orthogonal() * ABREAST * (int(u["id"]) % 3 - 1)


## Where (px) the units of combo `c` are, that are still there.
func _met_by(c: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	_met_since.clear()
	var turned: bool = (_now["units"] as Array).any(func(u: Dictionary) -> bool: return (c["us"] as Array).has(u["id"]) and int(u["back"]) > 0)
	var units: Array = (_now["units"] as Array).duplicate()
	units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return since(a) > since(b) if not is_equal_approx(since(a), since(b)) and since(a) != since(b) else int(a["id"]) < int(b["id"]))
	var alone: bool = c["word"] == RaidBoardMutiny.WORD  # it is about the commander, and nobody is with it
	for u: Dictionary in units:
		if alone and (u["kind"] != "COMMANDER" or int(u["corner"]) != int(c["corner"])):
			continue
		var too: bool = turned and int(u["back"]) > 0 and stage.near() >= 0.5 and _spots.has(int(u["id"])) and stage.room().grow(stage.px(look.body_high * stage.bulk)).has_point(stage.pixel(_spots[int(u["id"])]))
		if ((c["us"] as Array).has(u["id"]) or too or alone) and int(u["corner"]) >= 0 and not u["out"]:  # and whoever else turned round with them
			_met_since.append(since(u))
			var chest := Vector2(0, stage.px(look.body_high * stage.bulk * 0.4))
			if stage.near() < 0.5 or not _spots.has(int(u["id"])):
				pts.append((heaps.at(int(u["corner"])) if stage.near() < 0.5 else _at(int(u["corner"]))) - chest)
				continue
			var at: Vector2 = _spots[int(u["id"])]
			if alone or _taken(RaidBoardPart.CROWD):
				pts.append(stage.pixel(at + (_crept.get(int(u["id"]), Vector2.ZERO) as Vector2)) - chest)
				continue
			pts.append(stage.pixel(at + _runs_to(u) * 0.6) - chest)  # the most of the way they run lies round this
	return pts


## The pencil loops (px) of combo `c`: one round all of it, or one round each group when they stand so far apart that it would go round houses.
func _loops_of(c: Dictionary) -> Array[Rect2]:
	_loop_ids = [0]
	if stage.near() >= 0.5:
		for p in parts:
			var pts := p.loop_round(c)
			if not pts.is_empty():
				var body := stage.px(look.body_high * stage.bulk)
				for i in pts.size():
					pts[i] = stage.pixel(pts[i])
				_loop_since = PackedFloat32Array([INF])
				_loop_ids = [0]
				if p.loop_leans():
					for i in pts.size():
						pts[i].y -= body * 0.4
					return [_clear_of(pts)]
				return [PencilShapes.bounds(pts).grow(body * RING_R * 0.6).intersection(stage.room().grow(-RING_EDGE))]
	var whole := _loop_of(c)
	_loop_since = PackedFloat32Array([Array(_met_since).min() if not _met_since.is_empty() else INF])
	var r := stage.px(look.body_high * stage.bulk) * RING_R
	if stage.near() < 0.5 or int(c["street"]) >= 0 or _taken(RaidBoardPart.CROWD) or (whole.size.x < r * 6.0 and PencilShapes.bounds(_met_by(c)).size.x < r * 4.0):
		return [whole]
	var out: Array[Rect2] = []
	var due := PackedFloat32Array()
	var ids := PackedInt32Array()
	var pts := _met_by(c)
	var seen := PackedVector2Array()
	for n in pts.size():
		var ring := Rect2(pts[n] - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2.0)
		if not stage.room().grow(r).has_point(pts[n]):
			continue  # the camera is not on that one
		seen.append(pts[n])
		var joined := false
		for i in out.size():
			if out[i].intersects(ring):
				out[i] = out[i].merge(ring)
				due[i] = minf(due[i], _met_since[n])
				joined = true
				break
		if not joined:
			out.append(ring)
			due.append(_met_since[n])
			ids.append(n)
	if out.is_empty():
		out.append(whole)
	elif out.size() == 1 and seen.size() > 1:  # all who are in the picture stand together
		out = [_clear_of(seen).intersection(stage.room())]
		_loop_since = due
		_loop_ids = ids
	else:
		_loop_since = due
		_loop_ids = ids
	return out


## The rectangle (px) round the whole of a combo: its place and the units it caught that are still there, clear of the panels.
func _loop_of(c: Dictionary) -> Rect2:
	var pts := _met_by(c)
	var place := _event_pixel(c)
	if pts.is_empty() or stage.near() < 0.5 or (stage.room().has_point(place) and pts.size() < 3):  # three or more say themselves where it is
		pts.append(place)
	var box := PencilShapes.bounds(pts)
	var half := box.size * 0.58 + Vector2.ONE * COMBO_R * k()
	if stage.near() >= 0.5:  # whole machines, not their middles, and what hangs under them: its line crosses no head and no foot
		if pts.size() > 1:  # those on a street the container shut: round the whole of it too
			return _clear_of(pts).intersection(stage.room()) if int(c["street"]) < 0 else _clear_of(pts).merge(Rect2(box.get_center() - half, half * 2.0)).intersection(stage.room())
		else:
			half = half.max(Vector2.ONE * stage.px(look.body_high * stage.bulk))
	if int(c["street"]) >= 0:  # round the whole container
		half = half.max(Vector2(1.0, 0.8) * stage.px(look.box_size.x * stage.bulk * 0.95))
	return Rect2(box.get_center() - half, half * 2.0).intersection(stage.room())


## A rectangle (px) round the machines whose chests are at `pts`: the round line in it goes clear of all of them, and leans as they stand (`_leans`).
func _clear_of(pts: PackedVector2Array) -> Rect2:
	var body := stage.px(look.body_high * stage.bulk)
	var edge := PackedVector2Array()
	for p in pts:
		for q: Vector2 in LOOP_CLEARS:
			edge.append(p + q * body)
	var box := PencilShapes.bounds(edge)
	var mid := box.get_center()
	var row := PencilShapes.bounds(pts)
	var lean := 0.0
	if pts.size() > 1 and row.size.x > body:
		var left := pts[0]
		var right := pts[0]
		for p in pts:
			left = p if p.x < left.x else left
			right = p if p.x > right.x else right
		lean = clampf((right - left).angle(), -LOOP_LEANS, LOOP_LEANS)
	for i in edge.size():
		edge[i] = (edge[i] - mid).rotated(-lean)
	var half := PencilShapes.bounds(edge).size * Vector2(LOOP_FLAT, 1.0) * 0.5
	var out := 0.0
	for p in edge:
		out = maxf(out, (p / half).length())
	half *= out * LOOP_ROOM
	var wide := Vector2((half * Vector2(cos(lean), sin(lean))).length(), (half * Vector2(sin(lean), cos(lean))).length())
	_leans = {"box": Rect2(mid - wide, wide * 2.0), "half": half, "angle": lean}
	return _leans["box"]


## The round line in loop `box` (px): the one that leans with those in it, as long as the picture's edge left it `LOOP_CUT` of its rectangle.
func _loop_line(box: Rect2, seed: int) -> PackedVector2Array:
	if not _leans.is_empty() and box.is_equal_approx(_leans["box"]):
		return PencilShapes.hand_circle(box.get_center(), _leans["half"], seed, -1.0, _leans["angle"])
	if not _leans.is_empty() and box.is_equal_approx((_leans["box"] as Rect2).intersection(stage.room())):  # cut a little: it leans still, so much smaller
		var left := box.size / (_leans["box"] as Rect2).size
		if minf(left.x, left.y) > LOOP_CUT:
			return PencilShapes.hand_circle(box.get_center(), (_leans["half"] as Vector2) * minf(left.x, left.y), seed, -1.0, _leans["angle"])
	return PencilShapes.hand_circle(box.get_center(), box.size * 0.5, seed)


## The combo that is circled: the one that is named (a loop without a name says nothing).
func _circled() -> Dictionary:
	var named_ones := RaidBoardEvent.names(look, _now)
	return {} if named_ones.is_empty() else named_ones[0]


# --- units that are out --------------------------------------------------------------------

## Every unit that is out since frame `before` breaks into digits: under the container that was dropped now, as it lands, else where it
## stands. A truck that parks as a roadblock (HIJACK) does not break: it is still there.
func _doom(before: Dictionary, f: Dictionary) -> void:
	_doomed.clear()
	if before.is_empty() or Settings.reduce_motion or Settings.reduce_effects:
		return
	var parks := (f["roadblocks"] as Array).any(func(e: float) -> bool: return not (before["roadblocks"] as Array).has(e))
	var box := fresh_box(before, f)
	var stood := {}
	for u: Dictionary in before["units"]:
		if not u["out"] and int(u["corner"]) >= 0:
			stood[int(u["id"])] = u
	for u: Dictionary in f["units"]:
		var id := int(u["id"])
		if not u["out"] or not stood.has(id) or (parks and box < 0):
			continue
		var from := model.corners[int(stood[id]["corner"])]
		if stage.near() > 0.5:
			from = _spots.get(id, from)
		_doomed.append({"unit": stood[id], "from": from, "to": from, "t": 0.0, "hit": stage.props.boxes.takes if box >= 0 else 0.0, "boxed": box >= 0, "far": false})
		if box < 0 and stage.near() > 0.5:
			for p in parts:
				var falls := p.falls(stood[id], f)
				if not falls.is_empty():
					_doomed[-1]["falls"] = falls
					_doomed[-1]["hit"] = float(falls["in"])
	if box >= 0:
		_doom_far(box)


## Whom the container of street `e` puts out streets away breaks after those under it, the nearest first, and only as the map is seen; when nobody
## is under it the picture shows them.
func _doom_far(e: int) -> void:
	var under := RaidBoardDrops.under(model, e)
	var at := RaidBoardDrops.spot(model, e, look.number(&"DROP_IN"))
	var far := _doomed.filter(func(q: Dictionary) -> bool: return not under.has(int(q["unit"]["id"])))
	far.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var to_a := (a["from"] as Vector2).distance_to(at)
		var to_b := (b["from"] as Vector2).distance_to(at)
		return int(a["unit"]["id"]) < int(b["unit"]["id"]) if is_equal_approx(to_a, to_b) else to_a < to_b)
	for i in far.size():
		far[i]["far"] = not under.is_empty()
		far[i]["boxed"] = false
		far[i]["hit"] = float(far[i]["hit"]) + look.number(&"DROP_NEXT") * (i + 1)


## The street the container of frame `now` came down on, or -1: the first new one (what a truck's wreck shuts besides comes after it).
static func fresh_box(before: Dictionary, now: Dictionary) -> int:
	if before.is_empty():
		return -1
	for e: float in now["containers"]:
		if not (before["containers"] as Array).has(e):
			return int(e)
	return -1


## How high (share of its height) a doomed unit still is: the container that comes down on it presses it flat.
func _pressed(q: Dictionary) -> float:
	if not q["boxed"]:
		return 1.0
	var up := clampf(1.0 - float(q["t"]) / float(q["hit"]), 0.0, 1.0)
	return clampf(look.drop_high * (1.0 - (1.0 - up) * (1.0 - up)) / (look.body_high * stage.bulk * 1.2), FLAT, 1.0)


## Where a doomed unit is now: on its way under the container.
func _fated(q: Dictionary) -> Vector2:
	return (q["from"] as Vector2).lerp(q["to"], smoothstep(0.0, 1.0, minf(1.0, float(q["t"]) / maxf(0.001, q["hit"]))))


func _fall(delta: float) -> void:
	for q in _doomed:
		if q["far"] and stage.near() > 0.5 and float(q["t"]) + delta >= look.drop_seconds:
			continue
		q["t"] += delta
		if float(q["t"]) >= float(q["hit"]):
			_break(q)
	_doomed = _doomed.filter(func(q: Dictionary) -> bool: return float(q["t"]) < float(q["hit"]))


## Up close the model comes apart, from afar the symbol.
func _break(q: Dictionary) -> void:
	var u: Dictionary = q["unit"]
	if stage.near() > 0.5 and stage.figures.break_up(int(u["id"]), u["kind"], _tint(u), look.crushed if q["boxed"] else 1.0, q.get("falls", {})):
		return
	var r := look.unit_px * k() / stage.px(1.0) * look.metre
	var spots := stage.bits.of_symbol(u["kind"], _world(q["to"]), r, stage.figures.facing, _tint(u), int(u["id"]))
	if q["boxed"]:  # out from under it, all at the blow
		for spot in spots:
			spot["after"] = 0.0
	stage.bits.burst(spots, r * look.symbol_bit_high, r * look.symbol_bit_far * (look.number(&"MAP_BITS_FAR") if q["boxed"] else 1.0))


func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y) * look.metre


# --- how it ends ---------------------------------------------------------------------------

## They are in: a site that is lost breaks into digits, and at the end of the raid whoever owns the board is told.
func _end(jump: bool) -> void:
	_ending = false
	var was := _lost
	_lost = model.lost(_now)
	for i in _lost:
		if not own_pyre or was.has(i) or jump or Settings.reduce_motion or Settings.reduce_effects:
			continue
		var r := look.site_px * k() / stage.px(1.0) * look.metre
		var disc := RaidBoardParts.ring(16, 1.0)
		var at := _world(model.corners[int(model.data["targets"][i]["corner"])])
		for n in 3:
			stage.bits.burst(stage.bits.of_shape(disc, at, r, stage.figures.facing, look.border, 700 + i * 10 + n), r * look.symbol_bit_high * 0.7, r * look.symbol_bit_far)
	_lose_person(jump)
	if _now["phase"] == "done" and not _over_now:
		_over_now = true
		if _now["result"].get("late", false) and own_pyre and not jump and not Settings.reduce_effects:  # our files burn, not theirs to find
			var lot := lot_by(int(model.data["targets"][-1]["corner"]))
			stage.effects.bonfire(lot)
			stage.quiet(lot, look.pyre_light * 0.8, INF)
		raid_over.emit(jump)


## Whoever stayed behind, or was taken, ends in digits over the site.
func _lose_person(jump: bool) -> void:
	var result: Dictionary = _now["result"]
	if not own_pyre or result.is_empty() or _over_now or jump or Settings.reduce_motion or Settings.reduce_effects or not (result["gone"] or result["stayed"]):
		return
	var r := look.beacon_px * 0.35 * k() / stage.px(1.0) * look.metre
	var at := _world(stage.city_point(stage.pixel(model.target_at((model.data["targets"] as Array).size() - 1)) - Vector2(0, look.beacon_px * k())))
	stage.bits.burst(stage.bits.of_shape(RaidBoardParts.ring(16, 1.0), at, r, stage.figures.facing, look.plan_line, 900), r * 0.8, r * 5.0)


## Their red cross on what is lost; our yellow ring on a site we burned clean: its blocks stay contested, we come back.
func _lay_end() -> void:
	if not own_pyre and (stage.near() > 0.5 or _now["phase"] == "done"):
		return  # up close it stands on the house, once it is told
	var r := look.site_px * 1.8 * k() * (0.6 if stage.near() > 0.5 else 1.0 if _over_now else LOST_RUNS)
	for i in _lost:
		if _waits(i):
			continue
		var at := stage.pixel(houses[i]["middle"]) if houses.has(i) and _over_now else _at(int(model.data["targets"][i]["corner"])) + _lift()
		_call.cross("lost%d" % i, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), GreasePencilMark.Ink.THREAT, 0.0, i + 1)
	if _over_now and _now["result"]["clean"]:
		var burns := stage.effects.pyre != Vector2.INF and stage.near() >= 0.5  # then the loop goes round the fire
		var last := (model.data["targets"] as Array).size() - 1
		var at := stage.pixel(stage.effects.pyre) + _lift() * 0.45 if burns else _at(int(model.data["targets"][last]["corner"])) + _lift()
		if houses.has(last):
			at = stage.pixel(houses[last]["middle"])
		_call.circle("back", at, Vector2(1.0, 0.85) * stage.px(FLAMES_HIGH) * 1.25 if burns else Vector2.ONE * r * 1.4, GreasePencilMark.Ink.PLAN, 4, PencilSet.AUTO, true)


func _waits(target: int) -> bool:
	return houses.has(target) and houses[target].get("wait", false)


## The marks on what is lost are laid anew: one that waited has been told.
func lay_again() -> void:
	_lay_pencil()


## How large the sign of site `i` (in the raid's `sites`) is on the map (px, half): the one they come for is the large one, until it is lost or all is over.
func site_r(i: int) -> float:
	return look.site_px * k() * (look.site_big if aimed_at(i) >= 0 and not _over_now and not _lost.has(aimed_at(i)) else 1.0)


## Which of their targets site `i` is, -1: none.
func aimed_at(i: int) -> int:
	if not is_same(_aimed_in, model):
		_aimed_in = model
		_aimed.clear()
	if not _aimed.has(i):
		_aimed[i] = _aimed_at(i)
	return _aimed[i]


func _aimed_at(i: int) -> int:
	var q: Dictionary = model.data["sites"][i]
	for t in (model.data["targets"] as Array).size():
		if model.target_at(t).is_equal_approx(Vector2(q["x"], q["y"])):
			return t
	return -1


## How far (px, half) the sign of site `i` reaches with the ring of those who come for it.
func ring_r(i: int) -> float:
	var r := site_r(i)
	return r * CROSS_R if r > look.site_px * k() * 1.01 else r


## Where the plate of the site the raid is about stands by its sign (RaidBoardPlatePlace.UNDER), `wide` (px) and its edge `off` px from the sign: under it unless
## something lies there. It is found once, as soon as the camera stands over the map, and stays for the whole raid; with the camera as far off as it goes, the whole
## raid in the picture, there is one more, and one while the crew goes to its posts. The sign itself never leaves its corner.
func plate_turn(wide: Vector2, off: float) -> Vector2:
	if _over_now:
		return RaidBoardPlatePlace.UNDER
	var long := stage.px(100.0)
	var key := Plate.PLAN
	if _now["phase"] == "crew":
		key = Plate.CREW
	elif _placed.has(Plate.PLAN) and long < _placed_px * WIDER:  # the player looks at the whole raid: the same signs, far closer together
		key = Plate.WHOLE
	if _placed.has(key) and still and stage.near() <= OVER_MAP and _under_panel(key, wide, off):
		_plate_was = _turning(_plate_last)
		_placed.erase(key)  # cards came to lie there: it makes way
		_glides = true
	if not _placed.has(key):
		if not still or stage.near() > OVER_MAP or keep_clear.is_empty() or _now["phase"] == "done":
			_glides = true
			return _turning(_plate_last)
		if _seek == null or _seek_in != [_now, long, key]:
			_seek_in = [_now, long, key]
			_seek = RaidBoardPlatePlace.new(self, _about(), wide, off)
		if not _glides or Settings.reduce_motion:
			while not _seek.look_on(SEEKS):
				pass
		if not _seek.done:
			return _turning(_plate_last)
		_plate_was = _turning(_plate_last)
		_placed[key] = _seek.found
		_seek = null
		_placed_t = _t if _glides and not Settings.reduce_motion else -INF
		_plate_last = key
		if key == Plate.PLAN:
			_placed_px = long
	elif key != _plate_last:
		_plate_was = _turning(_plate_last)
		_plate_last = key
		_placed_t = _t if not Settings.reduce_motion else -INF
	return _turning(key)


## Whether a panel that is there now lies on the plate at its place `key`.
func _under_panel(key: Plate, wide: Vector2, off: float) -> bool:
	if _covered_for != [keep_clear, _placed[key], stage.camera.version, size]:
		_covered_for = [keep_clear.duplicate(), _placed[key], stage.camera.version, size]
		var box := RaidBoardPlatePlace.box(wide, _placed[key], off)
		box.position += site_pixel(_about())
		_covered = keep_clear.any(func(p: Rect2) -> bool: return p.intersects(box)) and not _gives_up.has(key)
		if _covered:
			_gives_up[key] = true
	return _covered


## The plate goes round its sign, from where it stood to its place `key`.
func _turning(key: Plate) -> Vector2:
	if not _placed.has(key):
		return RaidBoardPlatePlace.UNDER
	var share := smoothstep(0.0, look.site_moves, _t - _placed_t)
	return Vector2(lerp_angle(_plate_was.x, _placed[key].x, share), lerpf(_plate_was.y, _placed[key].y, share))


## The site (in the raid's `sites`) the raid is about: the last of those they come for.
func _about() -> int:
	for i in (model.data["sites"] as Array).size():
		if aimed_at(i) == (model.data["targets"] as Array).size() - 1:
			return i
	return 0


## Goes on looking for the plate's place, a little in each picture.
func _seek_on() -> void:
	if _seek == null:
		return
	if not is_same(_seek_in[0], _now) or _seek_in[1] != stage.px(100.0) or not still:
		_seek = null  # what it saw is over: it begins again
		return
	_seek.look_on(SEEKS)


## Whoever holds site `i` with their name (px), on one `side` (1 right, -1 left) of its large sign at `at`, and where there is room for them: under the fuse.
func _post_box(i: int, at: Vector2, side: float, by: Vector2 = POST_AT) -> Rect2:
	var foot := at + Vector2(by.x * side, by.y) * site_r(i) * CROSS_R
	var tall := look.beacon_px * k()
	return Rect2(foot - Vector2(RaidBoardHeaps.LAMP.x * 0.5, RaidBoardHeaps.LAMP.y) * tall, RaidBoardHeaps.LAMP * tall).merge(_tag_box(i, foot, side, 0.0))


func _post_room() -> Rect2:
	var top := (TOP_BAR + NAME_CLEAR) * k()
	return Rect2(0.0, top, size.x, size.y - top)


## Where the sign of target `t` (in the raid's `targets`) is on the screen.
func target_pixel(t: int) -> Vector2:
	for i in (model.data["sites"] as Array).size():
		if aimed_at(i) == t:
			return site_pixel(i)
	return _at(int(model.data["targets"][t]["corner"]))


## What the roadblock in street `e` takes of the picture (px).
func bar_box(e: int) -> Rect2:
	var bar := bar_at(e)
	var half := (bar[1].orthogonal().abs() * 0.5 + bar[1].abs() * RaidBoardWallMarks.DEEP) * look.barrier_px * k()
	return Rect2(bar[0] - half, half * 2.0)


## Where the light of whoever holds site `i` stands, its sign at `at` (px): on it; by the one they come for at its upper left
## or right: away from their arrow, where there is more room.
func foot_of(i: int, at: Vector2) -> Vector2:
	var r := site_r(i)
	if aimed_at(i) < 0 or _over_now or _now["phase"] == "crew" or stage.near() > 0.5:
		var side := _aside_of(i, at)
		return at - Vector2(0, look.site_px * k() * 0.6) if side == 0.0 else Vector2(at.x + side * (site_r(i) * 1.3 + look.beacon_px * k() * heaps.LAMP.x * 0.5), _low_foot(i, at))
	var seen := [roundf(stage.px(100.0)), at.round(), keep_clear.hash()]
	var was: Array = _sided.get(i, [])
	if was.is_empty() or not is_same(was[0], _now) or (still and was[1] != seen):  # once the camera rests they look again
		_sided[i] = [_now, seen]
		_sides[i] = _posts.find(i, at, (_sides[i] as Vector2) * k() if _sides.has(i) else Vector2.INF) / k()
	return at + (_sides[i] as Vector2) * k()


## How low (px) the foot of a light beside the sign of site `i` at `at` (px) is: all of it stays under the bar at the top.
func _low_foot(i: int, at: Vector2) -> float:
	return maxf(at.y + site_r(i), _post_room().position.y + look.beacon_px * k() * heaps.LAMP.y)


## The side (1 right, -1 left) on which whoever holds site `i`, its sign at `at` (px), stands beside it: over it the bar at the top would cut them. 0: over it.
func _aside_of(i: int, at: Vector2) -> float:
	var tall := look.beacon_px * k()
	if stage.near() > 0.5 or at.y - look.site_px * k() * 0.6 - tall * heaps.LAMP.y >= _post_room().position.y:
		return 0.0
	for side: float in [1.0, -1.0]:
		var wide := site_r(i) * 1.3 + tall * heaps.LAMP.x
		var box := Rect2(at.x - (0.0 if side > 0.0 else wide), _low_foot(i, at) - tall * heaps.LAMP.y, wide, tall * heaps.LAMP.y)
		if Rect2(Vector2.ZERO, size).encloses(box) and not keep_clear.any(func(q: Rect2) -> bool: return q.intersects(box)):
			return side
	return 0.0


## Where the name of whoever holds site `i` is written, their light at `foot` (px) and its sign so far (px) to the right of it: beside the light, on its outer
## side by the large site.
func tag_of(i: int, foot: Vector2, beside: float) -> Vector2:
	if aimed_at(i) >= 0 and site_r(i) > look.site_px * k() * 1.01:
		return _tag_box(i, foot, 1.0 if foot.x >= site_pixel(i).x else -1.0, beside).get_center()
	if foot.x < site_pixel(i).x - site_r(i):  # beside its sign, on the left
		return _tag_box(i, foot, -1.0, 0.0).get_center()
	return foot + Vector2(beside + (look.site_px * 1.35 + 22.0) * k(), -RaidBeaconLayer.FRAME_PX.y / 100.0 * look.beacon_px * k() * 0.45)


## The room (px) of that name by the large site `i`, on that `side` of the light.
func _tag_box(i: int, foot: Vector2, side: float, beside: float) -> Rect2:
	var wide := Palette.display().get_string_size(RaidBoardModel.who_at(_now, i), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(UiTheme.font_px(UiTheme.LABEL) * k()))
	var tall := look.beacon_px * k()
	var mid := foot + Vector2(side * (tall * heaps.LAMP.x * 0.5 + TAG_BESIDE * k() + wide.x * 0.5) + beside, -tall * TAG_HIGH)
	return Rect2(mid - wide * 0.5, wide)


## How large the mark on a site is on the map (px, half): their cross, or our loop.
func mark_size(ours: bool) -> Vector2:
	return Vector2.ONE * look.site_px * 1.8 * k() * (1.4 if ours else 1.0)


## Site `i` (in the raid's `sites`) says that something came from it, or to it: one beat of its sign and of whoever holds it.
func site_beat(i: int) -> void:
	if not Settings.reduce_motion:
		_beats[i] = 0.0


## How much larger the sign of site `i` is just now (0: as it is).
func beat_of(i: int) -> float:
	return sin(float(_beats[i]) / look.beat_seconds * PI) * look.beat_by if _beats.has(i) else 0.0


## The frame on the board.
func frame() -> Dictionary:
	return _now


## Where every unit's model stands (id -> city metres).
func spots() -> Dictionary:
	return _spots


## The frame that was on it before (empty: none).
func frame_before() -> Dictionary:
	return _before


## Whether unit `id` is on its way now.
func walks(id: int) -> bool:
	return _walked < 1.0 and _walks.has(id)


## Those who walk in this frame, right after it was shown: each takes `takes` seconds, and sets off `late` {unit id: seconds} after the first.
func set_off(late: Dictionary, takes: float) -> void:
	if _walked >= 1.0:
		return
	_late = late
	_walk_each = takes
	_walk_seconds = takes
	for id: int in _walks:
		_walk_seconds = maxf(_walk_seconds, takes + float(late.get(id, 0.0)))


## Those who come in with this frame, from outside the map (unit ids).
func newcomers() -> Array[int]:
	var out: Array[int] = []
	for id: int in _walks:
		if _is_new(id):
			out.append(id)
	return out


## Whether unit `id` was not on the map in the frame before.
func _is_new(id: int) -> bool:
	return int((_was.get(id, {}) as Dictionary).get("corner", -1)) < 0


## How far (0 to 1) unit `id` is on its way.
func share_of(id: int) -> float:
	if _walk_each <= 0.0 or _walked >= 1.0:
		return smoothstep(0.0, 1.0, _walked)
	return smoothstep(0.0, 1.0, (_walked * _walk_seconds - float(_late.get(id, 0.0))) / _walk_each)


## Where the ring of group `g` is drawn (px): on the corner it comes in at, moved off a roadblock right beside it so that its number can be read.
func ring_at(g: int) -> Vector2:
	var n := int(model.data["joins"][g - 1])
	var at := _at(n)
	for e: float in _now["roadblocks"]:
		var street: Dictionary = model.data["streets"][int(e)]
		if int(street["a"]) == n or int(street["b"]) == n:
			var bar := stage.pixel(model.middle(int(e))[0])
			var short := look.number(&"RING_CLEAR") * k() - at.distance_to(bar)
			if short > 0.0:
				at += (at - bar).normalized() * short
	return at


## The groups that are still to come and that the player knows of.
func to_come(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var known: Array = f.get("groups_known", [])
	for u: Dictionary in f["units"]:
		var g := int(u["group"])
		if g > int(f["round"]) and not u["out"] and not out.has(g) and (known.is_empty() or known.has(float(g))):
			out.append(g)
	return out


## Whoever walks in this frame sets off so many seconds later: something comes before it. Not while a part's own clock has the road (PACE).
func wait(seconds: float) -> void:
	if _walked < 1.0 and not _taken(RaidBoardPart.PACE):
		_walked -= seconds / _walk_seconds


## Where the nearest one stands (city metres, at most one) that was on its way to corner `n` as the trap there went off, if that is within `most` metres of it.
func near_to(n: int, most: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for u: Dictionary in (_before if is_same(_due, _now) else _now).get("units", []):
		if u["out"] or int(u["corner"]) < 0 or int(u["next"]) != n:
			continue
		var at := out_from_under(stage.model.corners[int(u["corner"])], int(u["corner"]))
		var far := at.distance_to(stage.model.corners[n])
		if far <= most:
			most = far - 0.01  # of two as near the first
			out = PackedVector2Array([at])
	return out


## True while units still walk.
func walking() -> bool:
	return _walked < 1.0


## How far the first of them is on the walk of this frame (0 to 1), as the models go it.
func walk_share() -> float:
	return share_of(-1)


## Whether anybody walked in this frame.
func walked() -> bool:
	return _went


func _process(delta: float) -> void:
	if _now.is_empty():
		return
	if not Settings.reduce_effects:
		_t += delta
	_walked = minf(1.0, _walked + delta / _walk_seconds)
	if _ending and _walked >= 1.0:
		_end(false)
		_lay_pencil()
	_fall(delta)
	hits.advance(delta)
	var named := _word_wait <= 0.0
	if _word_left > 0.0:
		_count_word(delta)
	else:
		_word_wait -= delta
	if not named:
		if _word_wait <= 0.0:
			_show_name()
	for n: int in _slaps:
		_slaps[n] += delta
	for i: int in _beats.keys():
		_beats[i] += delta
		if _beats[i] >= look.beat_seconds:
			_beats.erase(i)
	for q in _peels:
		q["t"] += delta
	_peels = _peels.filter(func(q: Dictionary) -> bool: return q["t"] < look.peel_seconds)
	_seek_on()
	stage.props.advance(delta, stage.near())
	stage.stickers.lay(_now["traps"], model.corners, _spots.values() if _walked >= 1.0 else [], stage.near())
	_stand(delta)
	if not Settings.reduce_motion:
		_see_what_moves(delta)
	heaps.advance(delta, rests())
	_icons.modulate.a = (1.0 - stage.near()) * (AFTERWARDS if _over_now else 1.0)
	_icons.visible = _icons.modulate.a > 0.01
	stage.set_light(_now)
	if stage.camera.version != _aimed_with or _happens or Settings.reduce_motion:
		_aimed_with = stage.camera.version
		_lay_pencil()
	if route.moving():
		stir(ONCE)
		route.advance(delta)
		_lay_pencil()
	var looped := _loops_due()
	if looped != _looped and still:
		_looped = looped
		_lay_pencil()
	_fade_loops()
	stage.props.debris.still = at_peak()
	if _word_left > 0.0 and _word_wait <= 0.0 and not hold_words:
		_word_left -= delta
		var last := reaches().y + look.loop_next + look.loop_stay  # the last loop is seen too
		if last > 0.0:
			_word_left = maxf(_word_left, last)
		if _word_left <= 0.0:
			end_combo()
	if not Settings.reduce_motion:
		_draw_what_moves()


## Something happens on the map for `seconds`: until then every picture draws all of it. What only beats is drawn in every picture anyhow.
func stir(seconds: float = SETTLES) -> void:
	_stirs = maxf(_stirs, seconds)


## Whether nothing has happened on the map for a while: what stands there stands where it did in the picture before.
func rests() -> bool:
	return not _happens and not _afresh and not Settings.reduce_motion


func _see_what_moves(delta: float) -> void:
	var here := [stage.camera.version, size, carried, hands.held, hands.from, hands.person, pointed, hinted, struck, _eventful, _over_now, at_door, missing.hash(), sizes.hash(), crosses.hash(), rings.hash(),
			lamp_leans.hash(), keep_clear.hash(), houses.size()]
	_afresh = here != _drawn_for or _by_pointer != _features_by_pointer()
	if here != _drawn_for:
		if _drawn_for.is_empty() or here.slice(IN_HAND, IN_HAND + 6) != _drawn_for.slice(IN_HAND, IN_HAND + 6):
			stir(ANSWERS)  # a part may answer it
		_drawn_for = here
	var moves := _stirs > 0.0 or _word_left > 0.0 or _walked < 1.0 or not _peels.is_empty() or not _beats.is_empty() or not _doomed.is_empty() or stage.props.arrows.flick > 0.0 or _t - _placed_t < look.site_moves or _seek != null
	_happens = moves or _happened  # one picture more, for where it comes to rest
	_happened = moves
	_stirs -= delta


func _draw_what_moves() -> void:
	if _afresh or _over.beat(_happens):
		_over.queue_redraw()  # it is laid again
	if _afresh or _happens or _over.rounds():
		_under.queue_redraw()
	if _icons.visible and (_afresh or _icons.beat(_happens)):
		_icons.queue_redraw()


## The features (their places in `_shown_features`) the pointer is near to: they show.
func _features_by_pointer() -> Array[int]:
	var out: Array[int] = []
	for i in _shown_features.size():
		if _shown_features[i].distance_to(pointer) <= FEATURE_NEAR * k():
			out.append(i)
	return out


## Lays the pencil anew, after a part changed what is on the board.
func lay() -> void:
	if not _now.is_empty():
		stir()
		_lay_pencil()
		_afresh = true
		_under.queue_redraw()
		_over.queue_redraw()
		_icons.queue_redraw()


## LAST TURN in red pencil at the top, under the burned end of the pages.
func _lay_last() -> void:
	if stage.near() >= 0.5 or model.last_stand(_now).is_empty() or missing.has(ROUTES) or keep_clear.is_empty():
		return
	_pencil.word("last", LAST_WORD, last_at(), LAST_STEP, GreasePencilMark.Ink.THREAT, k(), PencilSet.AUTO, 0.0, LAST_TILT, true)


## The middle (px) of that word: under the bar, which is the first of the panels. Beside it there is no room, their paper lies there.
func last_at() -> Vector2:
	var bar := keep_clear[0]
	return Vector2(bar.position.x + RaidBoardFuse.NUMBER_ROOM, bar.end.y) + (PencilSet.word_size(LAST_WORD, LAST_STEP) * 0.5 + Vector2(0.0, LAST_GAP)) * k()


func _lay_pencil() -> void:
	_pencil.begin()
	_call.begin()
	_rings.begin()
	if _now["phase"] != "done" and not missing.has(ROUTES):
		route.write(_pencil)
	_lay_last()
	for g in rings if not missing.has(RINGS) else [] as Array[int]:
		var at := ring_at(g)
		_pencil.circle("join%d" % g, at, Vector2.ONE * 30.0 * k(), GreasePencilMark.Ink.THREAT, g)
		_pencil.word("joinword%d" % g, str(g + 1), at, GROUP_STEP, GreasePencilMark.Ink.THREAT)
	if _word_left > 0.0 and _word_wait <= 0.0:
		var c := _circled()
		var loops: Array[Rect2] = []
		if not c.is_empty():
			loops = _loops_of(c)
			if _named != null and stage.near() > 0.5:
				_put_name()  # it keeps to its loop as the camera moves
		var begun := _edges.keys()
		_edges.clear()
		for i in loops.size():
			var n := _loop_ids[i]
			if loops[i].has_area() and not _taken(RaidBoardPart.LOOP) and (still or _taken(RaidBoardPart.CROWD) or begun.has("combo%d" % n)) and _word_wait <= -look.loop_after and _loop_since[i] >= look.loop_next:  # after the name, and when all in it are reached
				_edges["combo%d" % n] = _loop_line(loops[i], 3 + n)
				_call.stroke("combo%d" % n, [_edges["combo%d" % n]], GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false, 3 + n, stage.near() > 0.5, look.loop_thin if stage.near() > 0.5 else 1.0)  # on the map a finer line: the ring is small there
	for p in parts:
		p.pencils(_call)
	_lay_end()
	var here := "%s%d" % [pointed["what"], int(pointed["id"])]
	if here != _hot:  # one ring at a time: the last one is gone at once
		_hot = here
		_rings.drop("hot")
		_call.drop("bad")
	if pointed["what"] != "":
		var at := spot_of(pointed)
		if pointed["ok"]:
			if pointed["what"] == "corner" and stage.near() < 0.5:
				_ring_corner("hot", int(pointed["id"]), 5, look.trap_px * TRAP_RING)
			else:
				_rings.circle("hot", at, Vector2.ONE * (site_r(int(pointed["id"])) if pointed["what"] == "site" else look.trap_px * k()) * TRAP_RING, GreasePencilMark.Ink.PLAN, 5)
			_ring_units(pointed["us"])
		else:
			var r := look.trap_px * BAD_R * k()
			_slash("bad", at, r)
	elif not hinted.is_empty():
		_ring_units(hinted["us"])
		if hinted["what"] != "corner":  # no sticker of ours lies there to pulse
			_rings.circle("hot", spot_of(hinted), Vector2.ONE * look.trap_px * TRAP_RING * k(), GreasePencilMark.Ink.PLAN, 5)
	if struck != "":
		for i in (model.data["sites"] as Array).size():
			if RaidBoardModel.who_at(_now, i) == struck:
				_slash("struck", _held_at(i) - Vector2(0, look.beacon_px * k()), look.beacon_px * 0.45 * k())
	_pencil.end()
	_call.end()
	_rings.end()


## Where whoever holds site `i` stands (px): over its sign, or up close on the roof of its house.
func _held_at(i: int) -> Vector2:
	if stage.near() > 0.5:
		for t: int in houses:
			if model.data["targets"][t]["name"] == model.data["sites"][i]["name"]:
				return stage.camera.project(houses[t]["roof"])
	return site_pixel(i)


func _slash(key: String, at: Vector2, r: float) -> void:
	_call.stroke(key, [PackedVector2Array([at + Vector2(-r, r), at, at + Vector2(r, -r)])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, PencilSet.AUTO, 0.0, false, 7, true)


## A pencil ring round every place where units of `us` stand: whom the piece would catch.
func _ring_units(us: Array) -> void:
	var done := {}
	var ids: Array[int] = []
	ids.assign(us)  # a recording has floats, the rules have whole numbers
	for u: Dictionary in _now["units"]:
		var n := int(u["corner"])
		if not ids.has(int(u["id"])):
			continue
		if stage.near() > 0.5:  # up close each stands by itself, beside its corner
			if _spots.has(int(u["id"])):
				_rings.circle("us_%d" % int(u["id"]), stage.pixel(_spots[int(u["id"])]) - Vector2(0, stage.px(look.body_high * stage.bulk * 0.4)), Vector2.ONE * stage.px(look.body_high * stage.bulk * 0.7), GreasePencilMark.Ink.PLAN, n)
		elif n >= 0 and not done.has(n):
			done[n] = true
			_ring_corner("us%d" % n, n, n, 0.0)


## A pencil ring round the outside of all that lies and stands on corner `n`, and at least `least` (px at 1080) from its middle.
func _ring_corner(key: String, n: int, seed: int, least: float) -> void:
	var at := _at(n)
	var box := Rect2(at, Vector2.ZERO).grow(least * k())
	var full := least > 0.0
	for u: Dictionary in _now["units"]:
		if u["out"] or int(u["corner"]) != n:
			continue
		var slot := heaps.slot(int(u["id"]), 1.0)
		var it := Rect2(heaps.at(n) + Vector2(slot.x, slot.y), Vector2.ZERO).grow(look.unit_px * UNIT_EDGE * slot.z * k())
		box = box.merge(it) if full else it
		full = true
	if (_now["traps"] as Array).any(func(t: Dictionary) -> bool: return int(t["corner"]) == n):
		box = box.merge(Rect2(fan.at(n), Vector2.ZERO).grow(look.trap_px * RaidBoardHeaps.TILE * k()))
	var half := box.size * 0.5
	_rings.circle(key, box.get_center(), (half * lerpf(1.0, ROUND_CORNERS, clampf(minf(half.x, half.y) / maxf(half.x, half.y), 0.0, 1.0))).max(Vector2.ONE * look.unit_px * k()) + Vector2.ONE * RING_AIR * k(), GreasePencilMark.Ink.PLAN, seed)


## The piece at `t` (a target with the ids in its reach as `us`) is worth a look now: it pulses, and those in its reach have the light they have
## when it is pointed at. Empty: none is.
func hint(t: Dictionary) -> void:
	hinted = t
	_lay_pencil()


## How much larger the piece at `what` `id` is drawn now.
func _pulse(what: String, id: int) -> float:
	if hinted.is_empty() or hinted["what"] != what or int(hinted["id"]) != id:
		return 1.0
	return 1.0 + look.hint_grows * (0.5 if Settings.reduce_motion else 0.5 - 0.5 * cos(_t * TAU * look.hint_beats))


## The screen pixel of target `t` (RaidBoardHands.aim).
func spot_of(t: Dictionary) -> Vector2:
	var id := int(t["id"])
	match t["what"]:
		"play":
			return play_pixel(id)
		"corner":
			return fan.at(id) if kind_at(id) != "" else _at(id)
		"site":
			return site_pixel(id)
		"feature":
			return feature_at(id)
		"side":
			return sides.spot(_now, id)
	return bar_at(id)[0]


## Where site `i` is on the screen. While the crew goes to its posts the sites off the map wait at its edge, on the side they lie.
func site_pixel(i: int) -> Vector2:
	var sites: Array = model.data["sites"]
	var at := stage.pixel(Vector2(sites[i]["x"], sites[i]["y"]))
	if _now["phase"] != "crew":
		return at
	var s := k()
	var room := Rect2(Vector2(look.safe.x, look.safe.y) * s, size - Vector2(look.safe.x + look.safe.z, look.safe.y + look.safe.w) * s).grow(EDGE_OUT * s)
	if room.has_point(at):
		return at
	var step := look.site_px * EDGE_STEP * s
	var taken: Array[Vector2] = []
	for j in i + 1:
		at = stage.pixel(Vector2(sites[j]["x"], sites[j]["y"]))
		if room.has_point(at):
			taken.append(at)
			continue
		at = at.clamp(room.position, room.end)
		var along := Vector2(0, step) if at.x <= room.position.x or at.x >= room.end.x else Vector2(step, 0)
		var from := at
		var inward := (room.get_center() - from) * Vector2(along.y, along.x).sign()
		for n in sites.size() * 6:  # one place on, one back, two on ... then the next row further in
			var row := n / (sites.size() * 2)
			var m := n % (sites.size() * 2)
			at = from + along * ((m + 1) / 2) * (1.0 if m % 2 == 1 else -1.0) + inward.normalized() * step * row
			if room.grow(1.0).has_point(at) and not taken.any(func(p: Vector2) -> bool: return p.distance_to(at) < step * 0.95):
				break
		taken.append(at)
	return at


## The pointer is on `t` now.
func point_at(t: Dictionary) -> void:
	if t != pointed:
		pointed = t
		_lay_pencil()


## Who would be lost by what the player points at.
func strike(sign: String) -> void:
	if sign != struck:
		struck = sign
		_lay_pencil()


## The corner of the raid nearest to screen pixel `p` within reach of a sticker, or -1.
func corner_at(p: Vector2) -> int:
	var best := -1
	var reach := look.trap_px * 1.6 * k()
	for n in model.corners.size():
		var d := minf(_at(n).distance_to(p), fan.at(n).distance_to(p))  # its sticker may lie beside it
		if d < reach:
			reach = d
			best = n
	return best


## The unit under pixel `p` (empty when there is none): its model when the camera is near, else its symbol on the corner.
func unit_at(p: Vector2) -> Dictionary:
	var best := {}
	var most := look.unit_px * 2.2 * k()
	for u: Dictionary in _now.get("units", []):
		if u["out"] or int(u["corner"]) < 0:
			continue
		var slot := heaps.slot(int(u["id"]), 1.0)
		var at := heaps.at(int(u["corner"])) + Vector2(slot.x, slot.y)
		if stage.near() >= 0.5 and _spots.has(int(u["id"])):
			at = stage.pixel(_spots[int(u["id"])]) - Vector2(0, stage.px(look.body_high * stage.bulk * 0.4))
		if at.distance_to(p) < most:
			most = at.distance_to(p)
			best = u
	return best


func _event_pixel(c: Dictionary) -> Vector2:
	if int(c["corner"]) >= 0:
		return _at(int(c["corner"]))
	var e := int(c["street"])
	return stage.pixel(stage.props.boxes.spot(e) if stage.props.boxes.down.has(e) else model.middle(e)[0])


# --- on the ground -----------------------------------------------------------------------

## Whether a part draws `what` itself.
func _taken(what: StringName) -> bool:
	for p in _who_say(&"takes"):
		if p.takes(what):
			return true
	return false


static func _says_itself(script: Script, what: StringName) -> bool:
	if not _own_words.has(script):
		var words := {}
		for m: Dictionary in script.get_script_method_list():  # RaidBoardPart's own are among them
			words[m["name"]] = int(words.get(m["name"], 0)) + 1
		_own_words[script] = words
	return int((_own_words[script] as Dictionary).get(what, 0)) != 1


## The parts that have an answer of their own to `what` (a function of RaidBoardPart): some are asked for every unit in every picture.
func _who_say(what: StringName) -> Array[RaidBoardPart]:
	if _sayers_of != parts.size():
		_sayers_of = parts.size()
		_sayers.clear()
	if not _sayers.has(what):
		var out: Array[RaidBoardPart] = []
		for p in parts:
			if _says_itself(p.get_script(), what):
				out.append(p)
		_sayers[what] = out
	return _sayers[what]


func _parts_draw(layer: StringName, on: Control) -> void:
	for p in _who_say(&"draws"):
		p.draws(layer, on)


## The same on sheets of `on`: those that follow each other share one, as long as they are drawn anew at the same times.
func _sheets_of_parts(layer: StringName, on: RaidBoardLayer) -> void:
	var some: Array[RaidBoardPart] = []
	var when := -1
	for p in _who_say(&"draws"):
		var its := p.beats(layer)
		if its != when and not some.is_empty():
			on.sheet(_draw_parts.bind(some, layer, on), when, some)
			some = []
		when = its
		some.append(p)
	if not some.is_empty():
		on.sheet(_draw_parts.bind(some, layer, on), when, some)


func _draw_parts(some: Array[RaidBoardPart], layer: StringName, on: RaidBoardLayer) -> void:
	for p in some:
		p.draws(layer, on.pen)


## How the parts want unit `u` shown on the map.
func _told(u: Dictionary) -> Dictionary:
	var out := {}
	for p in _who_say(&"symbol"):
		out.merge(p.symbol(u))
	return out


## How the parts want the sticker of trap `t` shown on the map.
func _told_trap(t: Dictionary) -> Dictionary:
	var out := {}
	for p in _who_say(&"sticker"):
		out.merge(p.sticker(t))
	return out


func _draw_under() -> void:
	if _now.is_empty():
		return
	var tilt := sin(deg_to_rad(look.pitch_deg))
	if stage.near() < 0.5:
		if not missing.has(ROUTES):
			route.draw_bed(_under)
		_works()
	for z: Dictionary in (_now["jams"] as Array) if stage.near() < 0.5 else []:  # up close the cars say it
		for n: float in z["area"]:
			_shut(_at(int(n)), look.jam)
	for q: Array in _now["closed_corners"]:
		if not _burns(int(q[0])) and stage.near() < 0.5:
			_shut(_at(int(q[0])), look.jam)
	for q: Array in _now["closed_streets"] if not _taken(RaidBoardPart.BRIDGES) else []:
		var m := model.middle(int(q[0]))
		_shut(stage.pixel(m[0]), look.jam)
	_parts_draw(&"under", _under)
	_free_places()


## What was built for good, flat, for the camera from afar.
func _works() -> void:
	var w: Dictionary = model.data["works"]
	for e: float in w["dead"]:
		_work("DEAD", int(e))
	for g: Dictionary in _now["gates"] if not _taken(RaidBoardPart.GATES) else []:
		for e: float in g["streets"]:
			_work("STEEL", int(e), -1, g["open"])
	for e: float in w["rubble"]:
		_work("RUBBLE", int(e))
	for q: Array in w["oneway"]:
		_work("ONEWAY", int(q[0]), int(q[1]))
	for n: float in w["grid"]:
		_work("GRID", int(n))
	if _now.has("built"):
		_kept(_now["built"])
	var plays: Array = _now.get("keep", [])
	if pointed["what"] == "play":
		_kept(plays[int(pointed["id"])])


## Where the sticker of play `i` is, of those that may be kept: at its place, beside it where another one is there already.
func play_pixel(i: int) -> Vector2:
	var plays: Array = _now["keep"]
	var before := 0
	for j in i:
		if plays[j]["corner"] == plays[i]["corner"] and plays[j]["street"] == plays[i]["street"]:
			before += 1
	return spot_of(RaidBoardHands.keep_target(plays[i])) + Vector2(look.trap_px * PLAY_STEP * k() * before, 0)


## The plays that may be kept, as stickers of the work each would leave.
func _plays() -> void:
	if not own_plays:
		return
	var plays: Array = _now.get("keep", [])
	for i in plays.size():
		var at := play_pixel(i)
		_armed(at, look.trap_px * k())
		RaidBoardGlyphs.work(_over.pen, plays[i]["kind"], at, look.trap_px * k(), look.border)


## The work a play would leave (or left).
func _kept(q: Dictionary) -> void:
	for w: Array in q["all"]:
		_work(q["kind"], int(w[0]), int(w[1]))


## One of them on street (GRID: corner) `on`: a gate (its bar parted when it is `open`), a wall, stones, one way (nobody goes in from corner `from`), cars.
func _work(kind: String, on: int, from: int = -1, open: bool = false) -> void:
	var s := k()
	match kind:
		"DEAD":
			_bar(on, look.stone, 0.0)
		"STEEL":
			_bar(on, look.steel, 0.3 if open else 0.0)
		"RUBBLE":
			var m := model.middle(on)
			for i in 5:
				var at := stage.pixel(m[0] + m[1] * (i - 2) * 17.0) + Vector2(RaidBoardEffects.luck(i) - 0.5, RaidBoardEffects.luck(i + 9) - 0.5) * 14.0 * s
				var r := (7.0 + 4.0 * RaidBoardEffects.luck(i + 4)) * s
				var stone := PackedVector2Array([at + Vector2(-r, r * 0.6), at + Vector2(-r * 0.4, -r), at + Vector2(r, -r * 0.4), at + Vector2(r * 0.7, r * 0.8)])
				RaidBoardGlyphs.outline(_under, stone, Palette.VINYL_EXTRUDE, 3.0 * s)
				_under.draw_colored_polygon(stone, look.stone)
		"ONEWAY":
			var m := model.middle(on)
			var d := (stage.pixel(m[0] + m[1] * 10.0) - stage.pixel(m[0])).normalized()
			if int(model.data["streets"][on]["a"]) == from:
				d = -d
			var n := d.orthogonal()
			for i in 3:
				var at := stage.pixel(m[0]) + d * (i - 1) * 11.0 * s
				var line := PackedVector2Array([at - d * 5.0 * s + n * 7.0 * s, at + d * 3.0 * s, at - d * 5.0 * s - n * 7.0 * s])
				_under.draw_polyline(line, Palette.VINYL_EXTRUDE, 7.0 * s, true)
				_under.draw_polyline(line, look.border, 3.5 * s, true)
		"GRID":
			for i in 7:
				var turn := i * 2.4
				var at := _at(on) + Vector2.RIGHT.rotated(turn) * (0.0 if i == 0 else 13.0) * s
				_under.draw_set_transform(at, turn * 1.7)
				_under.draw_rect(Rect2(Vector2(-6, -3.5) * s, Vector2(12, 7) * s), Palette.VINYL_EXTRUDE)
				_under.draw_rect(Rect2(Vector2(-5, -2.5) * s, Vector2(10, 5) * s), look.jam.darkened(0.35))
			_under.draw_set_transform(Vector2.ZERO)


## A bar across street `e`, its halves `apart` (shares of its length).
func _bar(e: int, color: Color, apart: float) -> void:
	var m := model.middle(e)
	var at := stage.pixel(m[0])
	var n := (stage.pixel(m[0] + m[1] * 10.0) - at).normalized().orthogonal() * look.barrier_px * k() * 0.5
	for side: float in [-1.0, 1.0]:
		var a := at + n * side * apart
		var b := at + n * side * (1.0 + apart)
		_under.draw_line(a, b, Palette.VINYL_EXTRUDE, 13.0 * k(), true)
		_under.draw_line(a, b, color, 8.0 * k(), true)
		_under.draw_line(a, b, look.border, 2.0 * k(), true)


## Where what is in hand may go: corners for a trap, streets for a roadblock, sites for a person.
func _free_places() -> void:
	if missing.has(PLACES) or _taken(RaidBoardPart.SLOTS):
		return
	match hands.held:
		RaidBoardHands.POST:
			return
		RaidBoardHands.WALL, RaidBoardHands.DRIVE, RaidBoardHands.YARD:
			for e in hands.streets(_now):
				_slot(stage.pixel(model.middle(e)[0]))
		"":
			if _now["phase"] == "plan":
				for n: float in _now["slots"]:
					_slot(_at(int(n)))
		_:
			for n in hands.corners(_now):
				_slot(_at(n))


## Whether a unit's symbol stands so near screen pixel `at` that a small mark there only clutters it.
func _crowded(at: Vector2) -> bool:
	for u: Dictionary in _now["units"]:
		if not u["out"] and int(u["corner"]) >= 0 and heaps.at(int(u["corner"])).distance_to(at) < look.unit_px * CROWD * k():
			return true
	return false


## Whether `at` (px) is where the red way runs in on the site they come for: its point stands alone there.
func _at_the_ring(at: Vector2) -> bool:
	for i in (model.data["sites"] as Array).size():
		if aimed_at(i) >= 0 and site_pixel(i).distance_to(at) < ring_r(i) * RUNS_IN:
			return true
	return false


## Where the sign of feature `i` is (px): in the middle of its street, or beside the roadblock that lies there.
func feature_at(i: int) -> Vector2:
	var street := int(model.data["features"][i]["street"])
	if not (_now["roadblocks"] as Array).has(float(street)):
		return stage.pixel(model.middle(street)[0])
	var bar := bar_at(street)
	return bar[0] + bar[1].orthogonal() * (look.barrier_px * 0.5 + PAST_BAR) * k()


## Where a roadblock lies in street `e` on the map (px), and the way its street runs there: in its middle, or as near to it as the sign of no site
## covers it; where the whole street is under one, as far from it as it goes.
func bar_at(e: int) -> Array[Vector2]:
	return bars().at(e)


## The roadblocks' places in the picture as it is now.
func bars() -> RaidBoardBars:
	var now := [stage.pixel(Vector2.ZERO), stage.pixel(Vector2(500, 500)), size, _now, _placed.size(), minf(_t - _placed_t, look.site_moves), _over_now]
	if _bars_for.is_empty() or range(now.size()).any(func(n: int) -> bool: return not is_same(now[n], _bars_for[n])):
		_bars_for = now
		_bars.on(model, stage, look, k(), _site_grounds())
	return _bars


## How far pixel `p` is from the nearest site, a large one, or its plate, as if it were one of the others.
func off_sites(p: Vector2) -> float:
	return bars().off_sites(p)


## The ground each site takes on the screen: at, its reach over that of an ordinary one (px), and its plate where it has one.
func _site_grounds() -> Array[Array]:
	var out: Array[Array] = []
	for i in (model.data["sites"] as Array).size():
		var q: Dictionary = model.data["sites"][i]
		var at := stage.pixel(Vector2(q["x"], q["y"]))
		var plate := heaps.name_box(at, q["name"]) if stage.near() < 0.5 and aimed_at(i) >= 0 and heaps.life_px(q["name"]) > 0.0 else Rect2()
		out.append([at, ring_r(i) - look.site_px * k(), plate])
	return out


func _burns(corner: int) -> bool:
	for z: Dictionary in _now["fires"]:
		if (z["area"] as Array).has(float(corner)):
			return true
	return false


## A corner or street nobody enters: a cross of hazard tape.
func _shut(at: Vector2, color: Color) -> void:
	var r := 26.0 * k()
	for d: Vector2 in [Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]:
		_under.draw_line(at - d * r, at + d * r, Palette.VINYL_EXTRUDE, 11.0 * k(), true)
		_under.draw_line(at - d * r, at + d * r, color, 7.0 * k(), true)
		for i in 5:
			var p := at - d * r + d * r * 2.0 * (i + 0.5) / 5.0
			_under.draw_line(p, p + d * r * 0.14, Palette.VINYL_INK, 7.0 * k())


## A corner a trap may go to: a faint dashed ring; bright while a trap is in hand (A-129).
func _slot(at: Vector2) -> void:
	var r := look.slot_px * k() * (1.4 if hands.held != "" else 1.0)
	var c := Color(look.plan_line, 1.0 if hands.held != "" else SLOT_ALPHA)
	for i in 6:
		_under.draw_arc(at, r, TAU * i / 6.0, TAU * (i + 0.6) / 6.0, 5, c, 2.0 * k(), true)


# --- pieces and units ----------------------------------------------------------------------

func _draw_over() -> void:
	if _now.is_empty():
		return
	var s := k()
	var used: Array = _now["used"]
	var live := {}  # features that would catch somebody
	var armed := {}  # and traps
	var on_way := {}  # streets of the ways that are drawn
	for way: Array in _now["routes"]:
		for i in range(1, way.size()):
			on_way[model.street_between(int(way[i - 1]), int(way[i]))] = true
	for q: Dictionary in _now["reaches"] if _walked >= 1.0 else []:  # only once they stand
		if q.has("feature"):
			live[int(q["feature"])] = true
		elif q.has("trap"):
			armed[int(q["trap"])] = true
	_over.begin(_afresh)
	if not missing.has(ROUTES):
		_over.sheet(_route_flat.bind(false), RaidBoardLayer.SETTLES, false)
	_shown_features.clear()
	for i in (model.data["features"] as Array).size() if _eventful < 0.5 and not missing.has(PIECES) else 0:
		var f: Dictionary = model.data["features"][i]
		if (_now["containers"] as Array).has(float(f["street"])):
			continue  # its container lies there
		if f["type"] == "BRIDGE" and _taken(RaidBoardPart.BRIDGES):
			continue
		var at := feature_at(i)
		_shown_features.append(at)
		if at.distance_to(pointer) > FEATURE_NEAR * s and (not on_way.has(int(f["street"])) or (_crowded(at) or _at_the_ring(at)) and not live.has(i)):
			continue  # it says something only where they walk, and to whoever looks for it
		var faint := used.has(float(i)) or _crowded(at)
		_over.sheet(_feature.bind(f["type"], at, live.has(i), faint), RaidBoardLayer.BEATS if live.has(i) else RaidBoardLayer.STILL, [i, at, faint])
	_by_pointer = _features_by_pointer()
	_over.sheet(_barriers)
	_sheets_of_parts(&"pieces", _over)
	if _walked >= 1.0 and not missing.has(PIECES):
		_over.sheet(func() -> void: sides.draw(_over.pen, _now), RaidBoardLayer.STILL, "sides")
	_sites()
	for t: Dictionary in _now["traps"] if stage.near() < 0.5 else []:  # down there they lie on the road
		_over.sheet(_trap.bind(t, armed), RaidBoardLayer.BEATS if armed.has(int(t["corner"])) or not hinted.is_empty() else RaidBoardLayer.SETTLES if _slaps.has(int(t["corner"])) or t.has("bites") else RaidBoardLayer.STILL, [t["corner"], _told_trap(t), _walked < 1.0, fan.off(int(t["corner"]))])
	_over.sheet(_draw_edges, RaidBoardLayer.SETTLES, _edges.keys())
	if not _taken(RaidBoardPart.AGAIN):
		_over.sheet(_set_again)
	if not _taken(RaidBoardPart.BEADS):
		_over.sheet(func() -> void: beads.under_models(_over.pen), RaidBoardLayer.BEATS if stage.near() >= 0.5 else RaidBoardLayer.SETTLES)
	_over.sheet(_peeling)
	_sheets_of_parts(&"over", _over)
	_over.sheet(_plays, RaidBoardLayer.BEATS if own_plays and not (_now.get("keep", []) as Array).is_empty() else RaidBoardLayer.STILL)
	_over.sheet(_in_hand, RaidBoardLayer.BEATS if hands.held == RaidBoardHands.POST else RaidBoardLayer.STILL)
	_over.end()


func _route_flat(heads: bool) -> void:
	route.draw_flat(_over.pen, heads)


func _feature(type: String, at: Vector2, live: bool, faint: bool) -> void:
	if live:
		_armed(at, 14.0 * k())
	RaidBoardGlyphs.feature(_over.pen, type, at, 11.0 * k(), look.plan_line, faint)


func _barriers() -> void:
	if stage.near() < 0.95 and not _taken(RaidBoardPart.WALLS):
		for e: float in _now["roadblocks"]:
			if stage.works.is_gate(int(e)) or (hands.held == RaidBoardHands.DRIVE and hands.from == int(e)):
				continue
			_barrier(int(e), look.border, 1.0 - stage.near())


## The sticker of trap `t`; `armed`: the corners of those that would catch somebody.
func _trap(t: Dictionary, armed: Dictionary) -> void:
	var s := k()
	var rigs := not _taken(RaidBoardPart.RIGS)
	var told := _told_trap(t)
	if told.get("hide", false):
		return
	var at: Vector2 = fan.at(int(t["corner"])) + told.get("by", Vector2.ZERO)
	var off := fan.off(int(t["corner"]))
	if off != Vector2.ZERO:
		for p: Array in [[Palette.VINYL_EXTRUDE, 9.0], [Palette.STICKER_DIE_CUT, 4.5]]:
			_over.pen.draw_line(at, at - off, p[0], float(p[1]) * s, true)
			_over.pen.draw_circle(at - off, float(p[1]) * 0.9 * s, p[0], true, -1.0, true)
	_over.pen.draw_set_transform(at * Vector2(0.0, 1.0 - _tipped()), 0.0, Vector2(1.0, _tipped()))
	if _eventful > 0.5 and at.y < look.trap_px * s + TOP_BAR * s:
		return  # half under the fuse it says nothing
	var down := clampf(float(_slaps.get(int(t["corner"]), look.slap_seconds)) / look.slap_seconds, 0.0, 1.0)
	if armed.has(int(t["corner"])):
		_armed(at, look.trap_px * s)
	var big := lerpf(SLAP_FROM, 1.0, down * down) * _pulse("corner", int(t["corner"]))
	var lifted := hands.held == RaidBoardHands.REROUTE and hands.from == int(t["corner"])
	if t["wired"] and rigs:
		_wire(at, look.trap_px * s)
	if t["twin"] and rigs:
		RaidBoardGlyphs.trap_sticker(_over.pen, t["kind"], at + TWIN_AT * look.trap_px * s, look.trap_px * s * big, look.trap_color(t["kind"]).darkened(0.25) if int(t["cool"]) == 0 else Palette.DISABLED)
	if told.has("curl"):
		RaidBoardGlyphs.trap_sticker(_over.pen, t["kind"], at, look.trap_px * s * big, look.trap_color(t["kind"]) if int(t["cool"]) == 0 else Palette.DISABLED, 1.0 - down, told["curl"], 0.35 if lifted else 1.0)
		return
	beads.trap(_over.pen, t, at, look.trap_px * s * big, look.trap_color(t["kind"]) if int(t["cool"]) == 0 else Palette.DISABLED, 1.0 - down, 0.35 if lifted else 1.0)


## Sprung stickers on their way off.
func _peeling() -> void:
	var s := k()
	for q in _peels:
		var gone: float = q["t"] / look.peel_seconds
		var off := Vector2(-70, -150) * s * gone * gone
		if stage.near() > 0.5:  # it is thrown aside: whoever set it off stays in sight
			off = PEEL_FROM * look.trap_px * s * (1.0 + PEEL_ON * gone)
		RaidBoardGlyphs.trap_sticker(_over.pen, q["kind"], _at(q["corner"]) + (q["off"] as Vector2) * s * (1.0 - stage.near()) + off, look.trap_px * s * (1.0 + 0.15 * sin(gone * PI)) * (1.0 - 0.45 * gone), look.trap_color(q["kind"]), gone, clampf(gone * 0.8, 0.0, 0.62), 1.0 - smoothstep(0.7, 1.0, gone))


## What the pointer carries, and why it may not go there.
func _in_hand() -> void:
	var s := k()
	if carried == Vector2.INF or _taken(RaidBoardPart.HAND):
		return
	match hands.held:
		"":
			pass
		RaidBoardHands.WALL, RaidBoardHands.DRIVE:
			RaidBoardGlyphs.barrier(_over.pen, carried, Vector2.UP, look.barrier_px * s * 1.4, look.border)
		RaidBoardHands.POST:
			_beacon(carried, hands.person)
		RaidBoardHands.YARD when hands.from >= 0:
			pass  # it hangs over its street; the pointer chooses the roadblock that goes
		RaidBoardHands.REROUTE when hands.from >= 0:
			var kind := kind_at(hands.from)
			RaidBoardGlyphs.trap_sticker(_over.pen, kind, carried, look.trap_px * s * 1.55, look.trap_color(kind), 1.0)
		_:
			RaidBoardGlyphs.trap_sticker(_over.pen, hands.held, carried, look.trap_px * s * 1.55, look.piece_color(hands.held), 1.0)
	if hands.held == RaidBoardHands.YARD and hands.from >= 0:
		RaidBoardGlyphs.trap_sticker(_over.pen, hands.held, stage.pixel(model.middle(hands.from)[0]), look.trap_px * s * 1.55, look.piece_color(hands.held), 1.0)
	if pointed["what"] != "" and not pointed["ok"] and pointed["why"] != "":
		RaidBoardGlyphs.why(_over.pen, pointed["why"], spot_of(pointed) + Vector2(-1, 1) * look.trap_px * 1.9 * s, look.trap_px * 0.85 * s, look)


## How flat (1 upright) the stickers on the map lie as the camera comes down: at the bottom they are the ones on the road.
func _tipped() -> float:
	return lerpf(1.0, sin(deg_to_rad(look.low_pitch)), clampf(stage.near() * 2.0, 0.0, 1.0))


## The dark under a combo's loops, as far as each is written.
func _draw_edges() -> void:
	for key: String in _edges:
		var m := _call.mark(key)
		if m == null or not m.visible:
			continue
		var line: PackedVector2Array = _edges[key]
		var part := PencilShapes.trim(line, PencilShapes.length_of(line) * m.wiped_share, PencilShapes.length_of(line) * m.progress)
		if part.size() > 1:
			_over.pen.draw_polyline(part, Color(Palette.VINYL_EXTRUDE, m.modulate.a), m.width() + look.loop_edge * 2.0 * m.width_share * size.y / 1080.0, true)


## Mark `key` of a part's pencil runs along `line` (px): the dark under it.
func edge(key: String, line: PackedVector2Array) -> void:
	_edges[key] = line


## The kind of the trap on `corner` ("" = none).
func kind_at(corner: int) -> String:
	for t: Dictionary in _now["traps"]:
		if int(t["corner"]) == corner:
			return t["kind"]
	return ""


## The wire of a trap that springs by itself: strung between two pegs, on both sides of its sticker.
func _wire(at: Vector2, r: float) -> void:
	var a := at + Vector2(-WIRE_LONG, 0.5) * r
	var b := at + Vector2(WIRE_LONG, -0.35) * r
	for c: Array in [[Palette.VINYL_EXTRUDE, 6.0], [look.upgrade_color(&"WIRES"), 3.0]]:
		_over.pen.draw_line(a, b, c[0], float(c[1]) * k(), true)
	for p: Vector2 in [a, b]:
		_over.pen.draw_line(p + Vector2(0, -0.5) * r, p + Vector2(0, 0.4) * r, Palette.VINYL_EXTRUDE, 8.0 * k(), true)
		_over.pen.draw_line(p + Vector2(0, -0.45) * r, p + Vector2(0, 0.35) * r, Palette.STICKER_DIE_CUT, 4.5 * k(), true)


## Sprung traps the FIXER can set again: the print the sticker left, with a spanner on it.
func _set_again() -> void:
	var r := look.trap_px * k()
	for q: Array in RaidBoardHands.again(_now):
		var at := _at(int(q[0]))
		if kind_at(int(q[0])) == "":
			RaidBoardGlyphs.trap_sticker(_over.pen, q[1], at, r, Palette.DISABLED, 0.0, 0.0, 0.55)
		var badge := at + Vector2(0.85, 0.85) * r
		_over.pen.draw_circle(badge, r * 0.75, Palette.STICKER_DIE_CUT, true, -1.0, true)
		_over.pen.draw_circle(badge, r * 0.62, look.border, true, -1.0, true)
		RaidBoardGlyphs.solid(_over.pen, "FIXER", badge, r * 0.5, Palette.VINYL_INK)


## A piece that would catch somebody now glows and beats.
func _armed(at: Vector2, r: float, on: Control = _over.pen) -> void:
	var beat := 0.5 if Settings.reduce_motion else 0.5 + 0.5 * sin(_t * PULSE * 2.0)
	on.draw_circle(at, r * (1.55 + 0.25 * beat), Color(look.plan_line, 0.16 + 0.16 * beat), true, -1.0, true)
	on.draw_arc(at, r * (1.55 + 0.25 * beat), 0, TAU, 30, Palette.STICKER_DIE_CUT, 2.0 * k(), true)


func _barrier(street: int, color: Color, share: float = 1.0) -> void:
	var m := model.middle(street)
	var at := stage.pixel(m[0])
	RaidBoardGlyphs.barrier(_over.pen, at, (stage.pixel(m[0] + m[1] * 10.0) - at).normalized(), look.barrier_px * k() * share, color)


func _sites() -> void:
	if not missing.has(ROUTES):
		_over.sheet(_route_flat.bind(true), RaidBoardLayer.SETTLES, true)
	var targets := {}
	var which := {}
	var with_house := {}
	for i in (model.data["targets"] as Array).size():
		var g: Dictionary = model.data["targets"][i]
		targets[model.corners[int(g["corner"])]] = _lost.has(i) and not _waits(i)
		which[model.corners[int(g["corner"])]] = i
		if houses.has(i):
			with_house[model.corners[int(g["corner"])]] = houses[i]
	var sites: Array = model.data["sites"]
	var own_posts := not _taken(RaidBoardPart.POSTS)
	for i in sites.size():
		var city_at := Vector2(sites[i]["x"], sites[i]["y"])
		_over.sheet(_site.bind(i, targets, which, with_house), RaidBoardLayer.BEATS if targets.has(city_at) or with_house.has(city_at) or own_posts else RaidBoardLayer.SETTLES if _beats.has(i) else RaidBoardLayer.STILL, i)


## The sign of site `i`. By city point: `targets` those the raid is after (true: lost), `which` of them it is, and `with_house` its house.
func _site(i: int, targets: Dictionary, which: Dictionary, with_house: Dictionary) -> void:
	var still_r := look.site_px * k() * (0.6 if _over_now and stage.near() > 0.5 else 1.0)
	var own_posts := not _taken(RaidBoardPart.POSTS)
	var q: Dictionary = model.data["sites"][i]
	var beat := 1.0 + beat_of(i)
	var r := (site_r(i) if stage.near() <= 0.5 else still_r) * beat
	var who := RaidBoardModel.who_at(_now, i)
	var city_at := Vector2(q["x"], q["y"])
	var post := (model.data["places"] as Array).any(func(p: Dictionary) -> bool: return int(p["site"]) == i)
	if missing.has(PIECES) and not targets.has(city_at):
		return
	var crewing: bool = _now["phase"] == "crew" and post and not missing.has(POSTS)
	var at := site_pixel(i) if crewing else stage.pixel(city_at if not _over_now or stage.effects.pyre == Vector2.INF or not targets.has(city_at) else stage.effects.pyre) + _lift()
	var aimed := targets.has(city_at)
	if with_house.has(city_at) and stage.near() > 0.5:
		var roof := stage.camera.project(with_house[city_at]["roof"])
		var seen := Rect2(Vector2.ZERO, size).has_point(roof - Vector2(0, look.beacon_px * 0.5 * k()))  # no name without its light
		var still: String = with_house[city_at].get("still", "")
		if seen and (still != "" or who != "" and not _over_now and not targets[city_at]):
			_beacon(roof, still if still != "" else who, beat)
		return
	if with_house.has(city_at) and _over_now:
		at = stage.pixel(with_house[city_at]["middle"])
	if not Rect2(Vector2.ZERO, size).grow(-r).has_point(at):
		return
	if aimed and _over_now and stage.near() > 0.5 and stage.effects.pyre != Vector2.INF:
		return  # it burns, and is circled: that says it
	if not aimed and not crewing and keep_clear.any(func(r2: Rect2) -> bool: return r2.grow(r).has_point(at)):
		return
	var lost: bool = targets.get(city_at, false)
	if who != "" and not (aimed and (lost or _over_now)):
		if own_posts:
			_beacon(foot_of(i, at), who, beat)
	elif crewing and own_posts:
		_empty_post(at, r)
	_over.pen.draw_circle(at + Vector2(0, 4) * k(), r, Palette.VINYL_EXTRUDE, true, -1.0, true)
	_over.pen.draw_circle(at, r, Palette.STICKER_DIE_CUT, true, -1.0, true)
	_over.pen.draw_circle(at, r * 0.86, Palette.DISABLED if lost or (_over_now and aimed and stage.near() > 0.5) else (Palette.CELL_PINK if q["kind"] == "HQ" else look.border), true, -1.0, true)
	RaidBoardGlyphs.site(_over.pen, q["kind"], at, r * 0.56, Palette.VINYL_INK)
	if aimed:
		if not lost and not _over_now:
			_crosshair(at, r * CROSS_R * float(crosses.get(which[city_at], 1.0)), stage.near() < 0.5 and not model.last_stand(_now).is_empty())
	if (aimed or crewing) and not (_over_now and stage.near() > 0.5):  # there the report names it
		if not _over_now and heaps.life_px(q["name"]) > 0.0:
			_plate(heaps.name_box(at, q["name"]), q["name"], lost)
		else:
			_name(at + Vector2(0, r * 3.9) if _over_now else heaps.name_box(at, q["name"]).get_center(), q["name"], Palette.TEXT_HI)


## An open lot beside corner `n`, for a fire: off the raid's streets and clear of every house, on the far side if there is one there. Else the corner.
func lot_by(n: int) -> Vector2:
	var mid := model.corners[n]
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var away := Vector2(cos(yaw), -sin(yaw))
	for far: float in [1.9, 2.4, 3.0]:
		for i in LOT_WAYS:
			var at := mid + away.rotated(TAU / LOT_WAYS * ceili(i * 0.5) * (1.0 if i % 2 == 0 else -1.0)) * look.road_half * far
			if _off_street(at, n) < look.road_half * 1.5:
				continue
			var round_it := RaidBoardMesher._square(at, Vector2.ONE * LOT)
			if model.city.footprints.all(func(house: PackedVector2Array) -> bool: return absf(house[0].x - at.x) > LOT_NEAR or absf(house[0].y - at.y) > LOT_NEAR or Geometry2D.intersect_polygons(house, round_it).is_empty()):
				return at
	return mid


## At the raid's end the site's sign hangs over the units that stand there, not on them.
func _lift() -> Vector2:
	var over := BADGE_HIGH if stage.effects.pyre != Vector2.INF else look.body_high * stage.bulk * 3.0
	return Vector2(0, -stage.px(over)) if _over_now and stage.near() >= 0.5 else Vector2.ZERO


## A site nobody holds yet: a dashed ring that turns, the cone of light they would stand in.
func _empty_post(at: Vector2, r: float) -> void:
	var turn := 0.0 if Settings.reduce_motion else _t * 0.6
	for i in 8:
		_over.pen.draw_arc(at, r * 1.4, turn + TAU * i / 8.0, turn + TAU * (i + 0.55) / 8.0, 6, look.border, 3.0 * k(), true)
	_over.pen.draw_colored_polygon(PackedVector2Array([at, at + Vector2(-0.8, -2.4) * r, at + Vector2(0.8, -2.4) * r]), Color(look.border, 0.16))


## The plate of the site they come for in `box` (px): its name `text`, and a heart for each they can take: red, green once it is safe, broken only when the
## site is `lost`.
func _plate(box: Rect2, text: String, lost: bool) -> void:
	var card := StyleBoxFlat.new()
	card.bg_color = Palette.VINYL_INK
	card.border_color = Palette.STICKER_DIE_CUT
	card.set_border_width_all(ceili(2.0 * k()))
	card.set_corner_radius_all(roundi(6.0 * k()))
	_over.pen.draw_style_box(card, box)
	var step := heaps.life_px(text)
	_name(Vector2(box.get_center().x, box.position.y + (box.size.y - step) * 0.5), text, Palette.TEXT_HI)
	var saved := model.band(int(_now["evidence"]))
	for i in HEARTS:
		var at := Vector2(box.get_center().x + (i - (HEARTS - 1) * 0.5) * step, box.end.y - step * 0.55)
		RaidBoardGlyphs.heart(_over.pen, at, step * HEART, Palette.GAIN if i < saved else Palette.HARM, i < saved or not lost)


## The TARGET mark (A-161): a red crosshair.
func _crosshair(at: Vector2, r: float, last: bool = false) -> void:
	var w := (6.0 if last else 4.0) * k()
	var beat := 0.0 if Settings.reduce_motion else sin(_t * PULSE) * 2.0 * k()
	if last:  # now or never: it beats, and rings run in on it
		beat = 0.0 if Settings.reduce_motion else pow(0.5 + 0.5 * sin(_t * LAST_PULSE), 3.0) * r * 0.12
		for i in 2:
			var share := 0.35 + 0.4 * i if Settings.reduce_motion else fposmod(_t * LAST_PULSE / TAU + i * 0.5, 1.0)
			_over.pen.draw_arc(at, r * lerpf(LAST_RING, 1.1, share), 0.0, TAU, 48, Color(Palette.PENCIL_THREAT, share * 0.8), 5.0 * k(), true)
	for pass_color: Array in [[Palette.VINYL_EXTRUDE, w * 2.0], [Palette.PENCIL_THREAT, w]]:
		for i in 4:
			var a := TAU * i / 4.0
			_over.pen.draw_arc(at, r + beat, a + 0.22, a + TAU / 4.0 - 0.22, 14, pass_color[0], pass_color[1], true)
			var d := Vector2.RIGHT.rotated(a)
			_over.pen.draw_line(at + d * (r * 0.8 + beat), at + d * (r * 1.3 + beat), pass_color[0], pass_color[1], true)


## The name `text` of a site at `at` (px); where they come for several places its number stands before it in red pencil, as they come.
func _name(at: Vector2, text: String, color: Color) -> void:
	var before := heaps.number_px(text)
	at.x += before * 0.5
	var font := Palette.display()
	var px := roundi(UiTheme.font_px(UiTheme.LABEL) * k())
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := at + Vector2(-w.x * 0.5, w.y * 0.3)
	p.y = maxf(p.y, (TOP_BAR + NAME_CLEAR) * k())  # clear of the fuse
	_over.pen.draw_rect(Rect2(p + Vector2(-5.0 * k(), -font.get_ascent(px) - 1.0 * k()), Vector2(w.x + 10.0 * k(), w.y + 1.0 * k())), Color(Palette.VINYL_EXTRUDE, 0.72))
	_over.pen.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(7 * k()), Palette.VINYL_EXTRUDE)
	_over.pen.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	if before > 0.0:
		var hand := Palette.pencil()
		var tall := roundi(UiTheme.font_px(heaps.NUMBER) * k())
		var on := Vector2(p.x - before, at.y + tall * heaps.NUMBER_TALL * 0.45)
		var word := RaidBoardHeaps.number_word(heaps.number_of(text))
		_over.pen.draw_string_outline(hand, on, word, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, roundi(8 * k()), Palette.VINYL_EXTRUDE)
		_over.pen.draw_string(hand, on, word, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Palette.PENCIL_THREAT.lightened(heaps.NUMBER_LIGHT))


## The class beacon of the operative `sign` who holds a site (the R3 art).
func _beacon(at: Vector2, sign: String, beat: float = 1.0) -> void:
	for q: Dictionary in model.data["crew"]:
		if q["sign"] != sign:
			continue
		var tex := RaidBeaconLayer.strip(look.beacon_of.get(StringName(q["cls"]), &""))
		if tex == null:
			return
		var scale := look.beacon_px * k() / 100.0 * beat
		var f := RaidBeaconLayer.frame_at(_t)
		_over.pen.draw_texture_rect_region(tex, Rect2(at - RaidBeaconLayer.PAD_PX * scale, RaidBeaconLayer.FRAME_PX * scale),
			Rect2(Vector2(RaidBeaconLayer.FRAME_PX.x * f, 0), RaidBeaconLayer.FRAME_PX))
		_name(at + Vector2(look.site_px * 1.35 * k() + 22 * k(), -RaidBeaconLayer.FRAME_PX.y * scale * 0.45), sign, look.border)


## The units on the map: one mark per kind and state on a corner, with how many it stands for.
func _units() -> void:
	if _now.is_empty():
		return
	var all: Array = []
	var going: Array = []
	for u: Dictionary in _now["units"]:
		if u["out"] or int(u["corner"]) < 0:
			continue
		all.append(u)
		if _walks.has(int(u["id"])) and share_of(int(u["id"])) < 1.0:
			going.append(u)
	_icons.begin(_afresh)
	var laid := heaps.lay_once(all)
	_icons.sheet(_on_the_way.bind(going))
	var at := PackedVector2Array()
	var shown: Array[Array] = []  # [unit, how many, how large]
	var loose: Array[bool] = []  # a part holds it: it stands apart from the others there
	var sways := RaidBoardLayer.SETTLES  # BEATS: one of them looks about with a torch
	for c: int in laid:
		for q: Array in laid[c]:
			var here: Array = (q[4] as Array).filter(func(u: Dictionary) -> bool: return not going.has(u))
			if here.is_empty():
				continue
			var told := _told(here[0])
			shown.append([here[0], here.size(), q[3]])
			at.append(stage.pixel(told["at"]) if told.has("at") else heaps.at(c) + q[2])
			loose.append(told.has("at"))
			if told.has("torch"):
				sways = RaidBoardLayer.BEATS
	at = _aside(at, look.unit_px * STACK_STEP * k(), loose)
	var beat := shown.find_custom(func(q: Array) -> bool: return int(q[0]["id"]) == first)  # it breathes
	for part: Array in [[0, shown.size(), sways]] if beat < 0 else [[0, beat, sways], [beat, beat + 1, RaidBoardLayer.BEATS], [beat + 1, shown.size(), sways]]:
		if part[0] < part[1]:
			_icons.sheet(_standing.bind(shown, at, part[0], part[1]), part[2], [part[0], part[1]])
	_icons.sheet(_counts.bind(shown, at))
	_sheets_of_parts(&"symbols", _icons)
	_icons.end()


## The symbols of those who walk, and of those who are out.
func _on_the_way(going: Array) -> void:
	for u: Dictionary in going:
		_walker(u)
	for q in _doomed:
		_unit(q["unit"], stage.pixel(_fated(q)), 1.0)


## The symbols `from` to `to` (without it) of `shown` ([unit, how many, how large]), which stand at `at` (px).
func _standing(shown: Array[Array], at: PackedVector2Array, from: int, to: int) -> void:
	for i in range(from, to):
		var mates := PackedVector2Array()  # who else stands at its corner
		var others := PackedVector2Array()  # and at the next ones
		for j in shown.size():
			if j != i and not RaidBoardHeaps.is_mark(shown[j][2]):
				(mates if int(shown[j][0]["corner"]) == int(shown[i][0]["corner"]) else others).append(at[j])
		_unit(shown[i][0], at[i], shown[i][2], mates, others)


func _counts(shown: Array[Array], at: PackedVector2Array) -> void:
	for i in shown.size():
		if int(shown[i][1]) > 1 and not RaidBoardHeaps.is_mark(shown[i][2]):
			_count(shown[i][0], at[i], shown[i][1], shown[i][2])


## Points `at` (px) moved apart until none is nearer than `least` to another, each no further than that from where it was. Only pairs of which
## one is `loose`: the others were laid out as a heap.
static func _aside(at: PackedVector2Array, least: float, loose: Array[bool]) -> PackedVector2Array:
	var out := at.duplicate()
	for turn in ASIDE_TURNS:
		for i in out.size():
			for j in range(i + 1, out.size()):
				if not loose[i] and not loose[j]:
					continue
				var way := out[j] - out[i]
				var short := least - way.length()
				if short <= 0.0:
					continue
				var push := (way.normalized() if way.length() > 0.01 else Vector2.RIGHT) * short * 0.5
				out[i] = at[i] + (out[i] - push - at[i]).limit_length(least)
				out[j] = at[j] + (out[j] + push - at[j]).limit_length(least)
	return out


func _walker(u: Dictionary) -> void:
	var way: PackedVector2Array = _walks[int(u["id"])]
	var share := share_of(int(u["id"]))
	var big := 1.0 if not _is_new(int(u["id"])) else smoothstep(0.0, COMES_IN, share)
	if big > 0.0:
		var on := along(way, PencilShapes.length_of(way) * share) + heaps.walker(int((_was.get(int(u["id"]), {}) as Dictionary).get("corner", -1)), int(u["corner"]), share)
		var slot := heaps.slot(int(u["id"]), share)
		_unit(u, stage.pixel(_told(u).get("at", on)) + Vector2(slot.x, slot.y), big * slot.z)


## The unit of frame `f` that has the shortest way to a site they are after and still stands (-1: nobody). Who walks the wrong way does not count.
func _nearest(f: Dictionary) -> int:
	if not (f["routes"] as Array).is_empty() and not (f["routes"][0] as Array).is_empty():  # the rules' word: who is there first, the one whose way is drawn
		var lead := -1
		for u: Dictionary in f["units"]:
			if not u["out"] and int(u["back"]) <= 0 and int(u["corner"]) == int(f["routes"][0][0]) and (lead < 0 or int(u["id"]) < lead):
				lead = int(u["id"])
		if lead >= 0:
			return lead
	var shut := RaidBoardShutWays.of(f)
	var out := -1
	var least := INF
	for i in (model.data["targets"] as Array).size():
		if i < (f["fell"] as Array).size() and int(f["fell"][i]) > 0:
			continue
		var to := int(model.data["targets"][i]["corner"])
		var key := "%d %s" % [to, shut]
		if not _fronts.has(key):
			_fronts[key] = RaidBoardFront.even(model, to, 1.0, shut)
		for u: Dictionary in f["units"]:
			if u["out"] or int(u["corner"]) < 0 or int(u["back"]) > 0:
				continue
			var far: float = (_fronts[key] as RaidBoardFront).far_to(int(u["corner"]))
			if far < least or (far == least and far < INF and int(u["id"]) < out):
				least = far
				out = int(u["id"])
	return out


## The colour of a unit's symbol: the enemy's red, only dimmer in the dark.
func _tint(u: Dictionary) -> Color:
	if stage.near() >= 0.5:
		return look.enemy
	return look.enemy.darkened(maxf(0.12 if u["dark"] and int(u["back"]) <= 0 else 0.0, 0.0 if int(u["id"]) == first else look.tail_dark))


## How large the symbol of `u` is drawn on the map: the first of them is large, the rest small. A part may ask for its own size on top.
func _size_of(u: Dictionary) -> float:
	return float(sizes.get(int(u["id"]), 1.0)) * (look.tail_size if int(u["id"]) != first or heaps.cramped.has(int(u["corner"])) else look.front_size / (RaidBoardHeaps.STAR_BIG if u["kind"] == "COMMANDER" else 1.0) ** 0.7)


## Whether unit `u` is seen turned round and walks the wrong way: its symbol is hollow. Whoever has not heard the order yet is not.
func turned_round(u: Dictionary) -> bool:
	var ran := int((_was.get(int(u["id"]), {}) as Dictionary).get("back", 0)) > 0  # it had its orders before
	return int(u["back"]) > 0 and not (hits.coming(int(u["id"])) and not ran) and not _told(u).get("waits", false)


# --- where the models stand ----------------------------------------------------------------

## Where every unit's model stands (city metres): at its corner or before the wall it rams, moved apart so none hides
## another. The same frame gives the same places.
func _spread() -> Dictionary:
	_bulk = stage.bulk
	var ids: Array[int] = []
	var at := PackedVector2Array()
	var girths := PackedFloat32Array()
	var apart := look.unit_px * k() * 3.0 / stage.px(1.0) if stage.near() < 0.5 else 0.0
	var home := PackedInt32Array()  # their corners
	var rams := {}  # street -> how many stand at its wall already: the next queues behind
	for u: Dictionary in _now["units"]:
		if u["out"] or int(u["corner"]) < 0:
			continue
		ids.append(int(u["id"]))
		girths.append(float(look.girth.get(StringName(u["kind"]), 1.0)))
		var p := model.corners[int(u["corner"])]
		if int(u["smash"]) >= 0:
			var m := model.middle(int(u["smash"]))[0]
			var rank := int(rams.get(int(u["smash"]), 0))
			rams[int(u["smash"])] = rank + 1
			p = m - (m - p).normalized() * (look.body_high * stage.bulk * RAM_GAP + look.body_gap * stage.bulk * rank)
		elif _charges.has(int(u["id"])):  # it stands where the roadblock was
			var m := model.middle(int(_charges[int(u["id"])]["street"]))[0]
			p = m + (m - p).normalized() * look.body_high * stage.bulk * 0.3
		elif stage.near() >= 0.5 and _huddle.has(int(u["id"])):
			p = _huddle_at
		at.append(p + Vector2.RIGHT.rotated(ids.size() * 2.4) * 2.0)
		home.append(int(u["corner"]))
	for i in APART_TRIES:
		if stage.near() >= 0.5:
			for a in at.size():
				at[a] = _on_street(at[a], home[a])
		for a in at.size():
			for b in range(a + 1, at.size()):
				var d := at[b] - at[a]
				d.y *= 0.6  # one behind another needs more room than one beside another
				var far := d.length()
				var room := look.body_gap * stage.bulk * (girths[a] + girths[b]) * 0.5
				room = maxf(room, apart)
				if stage.near() >= 0.5 and _huddle.has(ids[a]) and _huddle.has(ids[b]):
					room *= look.number(&"DROP_HUDDLE")
				if far < room:
					var push := d / maxf(far, 0.01) * (room - far) * 0.5 * APART
					at[a] -= push
					at[b] += push
	if stage.near() >= 0.5:
		for a in at.size():
			at[a] = _on_street(at[a], home[a])
			for e: float in _now["roadblocks"]:  # nobody stands in a roadblock
				var m := model.middle(int(e))
				var gone := (at[a] - m[0]).dot(m[1])
				var room := look.body_gap * stage.bulk * girths[a] * 0.6
				if not rams.has(int(e)) and absf(gone) < room and absf((at[a] - m[0]).dot(m[1].orthogonal())) < look.road_half:
					at[a] += m[1] * ((room if gone >= 0.0 else -room) - gone)
	if stage.near() >= 0.5:
		for a in at.size():
			at[a] = out_from_under(_clear_of_box(at[a], home[a], girths[a], _huddle.has(ids[a])), home[a])
	var out := {}
	for i in ids.size():
		out[ids[i]] = at[i]
	for q in parts:
		q.places(out, _now)
	return out


## `p`, or the nearest place up another street of corner `n` where a machine of `girth` does not stand in a container that lies there or is about
## to; `hit`: it is meant for this one.
func _clear_of_box(p: Vector2, n: int, girth: float, hit: bool) -> Vector2:
	var boxes: Array = (_now["containers"] as Array) + ([float(_box_due)] if _box_due >= 0 else [])
	for e: float in boxes:
		var box := RaidBoardDrops.spot(model, int(e), look.number(&"DROP_IN"))
		var room := (look.box_size.x + look.body_gap * girth) * 0.5 * stage.bulk
		if hit or p.distance_to(box) >= room:
			continue
		var best := p
		for i in (model.data["streets"] as Array).size():
			var s: Dictionary = model.data["streets"][i]
			if i == int(e) or int(s["a"]) != n and int(s["b"]) != n:
				continue
			var line := model.course(i).duplicate()
			if int(s["b"]) == n:
				line.reverse()
			var up := minf(maxf(0.0, room - model.corners[n].distance_to(box)) + look.road_half, PencilShapes.length_of(line) * 0.5)
			var on := PencilShapes.trim(line, up, up + 1.0)[0]
			if on.distance_to(box) > best.distance_to(box):
				best = on
		p = _on_street(best, n)
	return p


## The way unit `u` of the frame at hand took to its corner, empty when it did not walk or the frame was shown at once.
func way_in(u: Dictionary) -> PackedVector2Array:
	return model.walked(_was.get(int(u["id"]), {}), u)


## Seconds the walk of the frame at hand still takes, 0 when nobody walks.
func walk_left() -> float:
	return _walk_seconds * (1.0 - _walked)


## A part has moved unit `id` so far (city metres) from its spot: the walk that follows takes it up. Once that walk has begun, its spot is
## another one, and what it had run stays as it was.
func crept_to(id: int, by: Vector2) -> void:
	if _walked >= 1.0:
		_crept[id] = by


## How the streets at corner `n` run.
func _streets_of(n: int) -> Array[PackedVector2Array]:
	if not is_same(_ways_in, model):
		_ways_in = model
		_ways_at.clear()
	if not _ways_at.has(n):
		var out: Array[PackedVector2Array] = []
		for i in (model.data["streets"] as Array).size():
			var s: Dictionary = model.data["streets"][i]
			if int(s["a"]) == n or int(s["b"]) == n:
				out.append(model.course(i))
		_ways_at[n] = out
	return _ways_at[n]


## `p`, or the nearest place to it on the roadway of a street of corner `n`: a machine does not stand among the houses.
func _on_street(p: Vector2, n: int) -> Vector2:
	var best := p
	var least := INF
	for line in _streets_of(n):
		for k in line.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])
			if on.distance_to(p) < least:
				least = on.distance_to(p)
				best = on
	if least == INF:
		return p
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var away := Vector2(cos(yaw), -sin(yaw))  # the far half of the road: the near one is where the houses in front begin
	var off := (p - best).limit_length(look.road_lane * 0.5)
	return best + off + away * maxf(0.0, look.road_lane * 0.15 - off.dot(away))


## `p`, or the place on its street next to the highway if it lies under it: there nobody is seen.
func out_from_under(p: Vector2, n: int) -> Vector2:
	for line in model.city.decks:
		for k in line.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])
			var far := look.deck_half + UNDER_DECK
			if on.distance_to(p) >= far or line[k].distance_to(line[k + 1]) < 0.1:
				continue
			var side := (line[k + 1] - line[k]).normalized().orthogonal()
			var best := p
			var least := INF
			for out: Vector2 in ([side, -side] if (model.corners[n] - on).dot(side) >= 0.0 else [-side, side]):  # its corner's side, unless only the other has a street
				var way := _down_street(p, n, out)
				if way.dot(out) <= 0.4:
					continue
				var to := p + way * (far - (p - on).dot(out)) / way.dot(out)
				var off := _off_street(to, n)
				if off < least - 1.0:
					least = off
					best = to
			if least < INF:
				return best
	return p


## How far `p` is from the nearest street of corner `n` (metres).
func _off_street(p: Vector2, n: int) -> float:
	var least := INF
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if int(s["a"]) == n or int(s["b"]) == n:
			var line := model.course(i)
			for k in line.size() - 1:
				least = minf(least, Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p))
	return least


## `ahead` as the street at `p` runs there: what drives, drives along its lane.
func _down_street(p: Vector2, n: int, ahead: Vector2) -> Vector2:
	var least := look.road_half
	var out := ahead
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if int(s["a"]) != n and int(s["b"]) != n:
			continue
		var line := model.course(i)
		for k in line.size() - 1:
			var far := Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p)
			var d := (line[k + 1] - line[k]).normalized()
			if far < least - 0.5 and absf(d.dot(ahead)) > 0.5:
				least = far
				out = d * signf(d.dot(ahead))
	return out


## Nobody walks through another: those of `out` who come too near to each other give way, each by half.
func _keep_apart(out: Dictionary) -> void:
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var up := Vector2(cos(yaw), -sin(yaw))
	var ids := out.keys()
	IdSort.sort_ids(ids)
	for tries in 3:
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				var p: Dictionary = out[ids[a]]
				var q: Dictionary = out[ids[b]]
				if p.has("flat") or q.has("flat") or (p.has("packed") and q.has("packed")):  # a crowd stands shoulder to shoulder
					continue
				var d: Vector2 = q["at"] - p["at"]
				var room := look.body_gap * stage.bulk * PASSING * (float(look.girth.get(StringName(p["unit"]["kind"]), 1.0)) + float(look.girth.get(StringName(q["unit"]["kind"]), 1.0))) * 0.5
				var seen := (d - up * d.dot(up) * STACKED).length()  # one behind the other they need more: a head must not touch the other's feet
				if seen < room:
					var way := d.normalized() if d.length() > 0.5 else Vector2.RIGHT
					p["at"] -= way * (room - seen) * 0.5
					q["at"] += way * (room - seen) * 0.5


## Parked cars make room before anybody walks, not as they are run into.
func _clear_ways() -> void:
	_cleared = true
	_turned = _t
	var ways: Array[PackedVector2Array] = []
	for id: int in _spots:
		var at: Vector2 = _spots[id]
		if _walks.has(id):
			ways.append(_road(_walks[id], _left.get(id, (_walks[id] as PackedVector2Array)[0]), at))
		ways.append(PackedVector2Array([at - Vector2(ROOM_MADE, 0), at + Vector2(ROOM_MADE, 0)]))
		ways.append(PackedVector2Array([at - Vector2(0, ROOM_MADE), at + Vector2(0, ROOM_MADE)]))
	if stage.near() < 0.01:  # and where they go next, before the camera is there to see it
		for u: Dictionary in _now["units"]:
			if not u["out"] and int(u["corner"]) >= 0 and int(u["next"]) >= 0 and int(u["next"]) != int(u["corner"]):
				ways.append(model.path([int(u["corner"]), int(u["next"])]))
	for id: int in _charges:
		var there := model.middle(int(_charges[id]["street"]))[0]
		var way := (there - (_spots.get(id, there) as Vector2)).normalized() * ROOM_MADE * 2.0
		ways.append(PackedVector2Array([_spots.get(id, there), there + way]))
	for q in _doomed:
		ways.append(PackedVector2Array([q["from"], q["to"]]))
	stage.props.clear_ways(ways, look.body_high * look.low_bulk * ROOM_MADE_BY, stage.near() < 0.01)


## Where the units in the picture are drawn (city metres), from the street; none from above.
func _drawn(out: Dictionary) -> Array[Vector2]:
	var all: Array[Vector2] = []
	if stage.near() > 0.0:
		var seen := stage.room().grow(stage.px(look.body_high * stage.bulk))
		for q: Dictionary in out.values():
			if seen.has_point(stage.pixel(q["at"])):
				all.append(q["at"])
	return all


## City points in the picture where foam, flames and lamp posts make room: the units, those who are about to be out, the containers.
func _in_the_way() -> Array:
	var all: Array = stage.props.boxes.ground() + _doomed.map(func(q: Dictionary) -> Vector2: return q["from"]) + _spots.values()
	var seen := stage.room().grow(stage.px(look.body_high * stage.bulk))
	return all.filter(func(p: Vector2) -> bool: return seen.has_point(stage.pixel(p)))


## Where the tall ones stand (city metres): foam comes up to their hips, but no higher than the feet of the others.
func _tall() -> Array:
	var out: Array = _doomed.filter(func(q: Dictionary) -> bool: return RaidBoardFigures.TALL.has(q["unit"]["kind"])).map(func(q: Dictionary) -> Vector2: return q["from"])
	for u: Dictionary in _now["units"]:
		if RaidBoardFigures.TALL.has(u["kind"]) and _spots.has(int(u["id"])):
			out.append(_spots[int(u["id"])])
	return out


## Puts the models where their units are now: on the walk, at rest, or on the run at a wall.
func _stand(delta: float) -> void:
	var out := {}
	if not is_equal_approx(_bulk, stage.bulk):  # they are smaller down in the street, and stand closer
		_spots = _spread()
	var share := smoothstep(0.0, 1.0, _walked)
	if not _cleared:
		_clear_ways()
	for u: Dictionary in _now["units"]:
		var id := int(u["id"])
		if not _spots.has(id):
			continue
		var at: Vector2 = _spots[id]
		var ahead := Vector2.ZERO
		var ram := 0.0
		if _walks.has(id) and _walked < 1.0:
			var way := _road(_walks[id], _left.get(id, (_walks[id] as PackedVector2Array)[0]), at)
			var gone := PencilShapes.length_of(way) * share_of(id)
			at = along(way, gone)
			ahead = (along(way, gone + LOOK_ON) - along(way, gone - 1.0)).normalized()
		elif _left.has(id) and _walked < 1.0:
			at = (_left[id] as Vector2).lerp(at, share)
		if ahead == Vector2.ZERO and int(u["next"]) >= 0:
			ahead = (model.corners[int(u["next"])] - model.corners[int(u["corner"])]).normalized()
		if int(u["back"]) > 0 and u.has("way_back") and (u["way_back"] as Array).size() > 0 and _walked >= 1.0:  # they turn round at once
			var to := int((u["way_back"] as Array)[0])
			if to != int(u["corner"]):
				ahead = (model.corners[to] - model.corners[int(u["corner"])]).normalized()
				if stage.near() > 0.5 and not Settings.reduce_motion and (_word_wait <= 0.0 or _taken(RaidBoardPart.RUNS)) and int(u["hold"]) <= 0:  # and are off, not all at once
					var ran: Vector2 = _crept.get(id, Vector2.ZERO)
					if _t - _turned > CREEP_WAIT * (id % 4) and ran.length() < CREEP:  # into the street, whichever side of the corner they stood on
						if floori(ran.length() / STRIDE) != floori((ran.length() - delta * CREEP_SPEED) / STRIDE) and not _taken(RaidBoardPart.RUNS) and not _taken(RaidBoardPart.STIRS):  # at every few steps
							stage.props.debris.dust(Vector3(at.x, 0.0, at.y) * look.metre, CREEP_DUST)
						var goes := (_run_goal(u, to) - at).normalized()
						_crept[id] = ran + goes * delta * CREEP_SPEED
						ahead = goes
		elif _walked >= 1.0:
			_crept.erase(id)
		if _crept.has(id):  # the walk that follows takes it up
			at += (_crept[id] as Vector2) * (1.0 if _walked >= 1.0 else 1.0 - share)
			if _walked < 1.0 and share > 0.98:
				_crept.erase(id)
		if int(u["smash"]) >= 0 and _walked >= 1.0 and not Settings.reduce_motion:
			var way := (model.middle(int(u["smash"]))[0] - model.corners[int(u["corner"])]).normalized()
			var beat := fmod(_t, look.ram_seconds) / look.ram_seconds
			at -= way * look.body_high * stage.bulk * RAM_RUN * sin(PI * pow(beat, 0.6))
			ram = maxf(0.001, exp(-beat * RAM_KICK))
		if _charges.has(id):
			var c: Dictionary = _charges[id]
			c["t"] = float(c["t"]) + delta
			var m := model.middle(int(c["street"]))[0]
			ahead = (m - model.corners[int(u["corner"])]).normalized()
			var h := look.body_high * stage.bulk
			var run := float(c["t"]) / look.ram_charge
			var stands := m - ahead * h * NOSE
			if run < 0.55:  # back, then at it
				at = stands - ahead * h * look.ram_back * smoothstep(0.0, 1.0, run / 0.55)
			elif run < 1.0:
				at = (stands - ahead * h * look.ram_back).lerp(stands, pow((run - 0.55) / 0.45, 2.0))
			else:
				at = stands.lerp(at, 1.0 - exp(-(run - 1.0) * 3.0))
				ram = maxf(0.001, exp(-(run - 1.0) * look.ram_charge * 4.0))
		if stage.near() > 0.5 and int(u["smash"]) < 0 and not _charges.has(id) and not (_walks.has(id) and _walked < 1.0):
			var asked := [at, int(u["corner"]), ahead]
			if not _faces.has(id) or _faces[id][0] != asked:
				_faces[id] = [asked, _down_street(at, int(u["corner"]), ahead)]
			ahead = _faces[id][1]
		out[id] = {"unit": u, "at": at, "tint": _tint(u), "hollow": turned_round(u), "look": ahead, "ram": ram}
	for q in _doomed:
		var u: Dictionary = q["unit"]
		out[int(u["id"])] = {"unit": u, "at": _fated(q), "tint": _tint(u), "hollow": turned_round(u), "look": ((q["to"] as Vector2) - (q["from"] as Vector2)).normalized(), "ram": 0.0, "flat": _pressed(q)}
	for p in parts:
		p.stands(out, delta)
	if stage.near() > 0.5 and _walked < 1.0 or not _crept.is_empty():
		_keep_apart(out)
	stage.figures.place(out, stage.near(), delta)
	var shine := stage.figures.torches.duplicate()
	shine.append_array(stage.props.headlights())
	stage.set_torches(shine)
	var bare: Array = Array(stage.bared)
	for p in parts if stage.near() > 0.5 else [] as Array[RaidBoardPart]:
		bare.append_array(p.keeps_clear())
	stage.stand_in(_in_the_way() if stage.near() > 0.5 else [], _tall(), bare)
	stage.keep_in_sight(_drawn(out))


## The way `way` for one who stands at `from` and will stand at `to`: beside its corners, and never back to a corner it has passed.
func _road(way: PackedVector2Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := way.duplicate()
	if out.size() > 1 and Geometry2D.get_closest_point_to_segment(from, out[0], out[1]).distance_to(from) < look.road_half:
		out.remove_at(0)
	var n := out.size()
	if n > 0:
		var before := out[n - 2] if n > 1 else from
		if Geometry2D.get_closest_point_to_segment(to, before, out[n - 1]).distance_to(to) < look.road_half:
			out.remove_at(n - 1)
	out.insert(0, from)
	out.append(to)
	return out


## The point `d` of the length along `way`.
static func along(way: PackedVector2Array, d: float) -> Vector2:
	for i in range(1, way.size()):
		var l := way[i - 1].distance_to(way[i])
		if d <= l or i == way.size() - 1:
			return way[i - 1].lerp(way[i], clampf(d / maxf(l, 0.001), 0.0, 1.0))
		d -= l
	return way[0]


## The same for many lengths, each no less than the one before: `way` is gone along once.
static func alongs(way: PackedVector2Array, far: PackedFloat64Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(far.size())
	if way.size() < 2:
		if way.size() == 1:
			out.fill(way[0])
		return out
	var i := 1
	var gone := 0.0
	var l := way[0].distance_to(way[1])
	for n in far.size():
		while far[n] - gone > l and i < way.size() - 1:
			gone += l
			i += 1
			l = way[i - 1].distance_to(way[i])
		out[n] = way[i - 1].lerp(way[i], clampf((far[n] - gone) / maxf(l, 0.001), 0.0, 1.0))
	return out


## Unit `u` as it is held now: until the frame's effect has reached it, as it was before.
func held(u: Dictionary) -> Dictionary:
	return _was[int(u["id"])] if since(u) < 0.0 else u


## Draws unit `u` at `at` (px), `big` large, with the point of where it goes next, clear of `mates` and `others` (px).
func _unit(u: Dictionary, at: Vector2, big: float, mates: PackedVector2Array = PackedVector2Array(), others: PackedVector2Array = PackedVector2Array()) -> void:
	var id := int(u["id"])
	var r := look.unit_px * k() * big * _size_of(u)
	if r < 1.0:  # nothing to see yet
		return
	var told := _told(u)
	if told.get("before", false):
		u = _was.get(id, u)
	var small := RaidBoardHeaps.is_mark(big)
	if not small:  # a small mark stays in its row, also when it cuts a trap
		at += told.get("by", Vector2.ZERO)
		if told.has("torch"):
			RaidBoardDark.cone(_icons.pen, at, told["torch"], look)
	if id == first:  # it is the first at the site: the only one that shines
		var beat := 0.5 if Settings.reduce_motion else 0.5 - 0.5 * cos(_t * TAU / FIRST_BEAT)
		if stage.near() < 0.5:
			_icons.pen.draw_circle(at, r * lerpf(1.6, 2.6, beat), Color(look.enemy, lerpf(0.42, 0.12, beat)), true, -1.0, true)
			r *= 1.0 + FIRST_GROWS * beat
		for i in 3:
			_icons.pen.draw_circle(at, r * (2.3 - i * 0.4), Color(look.enemy, 0.07 + 0.03 * i), true, -1.0, true)
	var point := PackedVector2Array() if small else beads.point(u, at, r, mates, others)
	beads.again(_icons.pen, u, point, r, others, Palette.STICKER_DIE_CUT if turned_round(u) else _tint(u))
	RaidBoardGlyphs.unit(_icons.pen, u["kind"], at, r * (1.0 + JOLT * hits.jolt(id)), Palette.STICKER_DIE_CUT if hits.white(id) else _tint(u), turned_round(u) and not hits.white(id), beads.color_of(held(u)) if small and int(held(u)["hold"]) > 0 else Palette.CLEAR, point)
	if not small:
		beads.below(_icons.pen, u, at, r)


## How many symbol `u` at `at` (px) stands for, `big` large: a large figure on a slip of paper at its upper right.
func _count(u: Dictionary, at: Vector2, count: int, big: float) -> void:
	var r := look.unit_px * k() * big * _size_of(u)
	var font := Palette.display()
	var px := roundi(UiTheme.font_px(UiTheme.LABEL) * k() * look.count_size)
	var by: Vector2 = _told(u).get("by", Vector2.ZERO)
	var mid := at + by + RaidBoardHeaps.COUNT_AT * r
	var wide := font.get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var half := Vector2(maxf(wide * 0.5 + px * 0.16, px * RaidBoardHeaps.COUNT_BIG.x), px * RaidBoardHeaps.COUNT_BIG.y)
	_icons.pen.draw_rect(Rect2(mid - half, half * 2.0).grow(2.0 * k()), Palette.VINYL_EXTRUDE)
	_icons.pen.draw_rect(Rect2(mid - half, half * 2.0), Palette.STICKER_DIE_CUT)
	_icons.pen.draw_string(font, mid + Vector2(-wide * 0.5, font.get_ascent(px) * 0.4), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.VINYL_INK)
