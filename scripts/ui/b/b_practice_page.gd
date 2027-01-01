class_name BPracticePage
extends Control
## Practice (docs/storyboards/transitions/A6_tutorial.md): from the title home into our own room, the guided fight at the ring on our wall, and out by the
## window again. It is laid over the title, which stays as it is. The fight belongs to no campaign: nothing here is saved, earned or lost.

## The camera is back at the title's place.
signal over

const TAG := "PRACTICE"
const TAG_TILT := -5.0
const RING_NAME := "practice"

## What is played; null before `start`.
var fight: FwStreetAdapter = null
var screen: FwFightScreen = null
var flight := PracticeFlight.new()

var _house: OurHouse
var _ring: RingPicture = null
var _fade: Tween = null


func _init() -> void:
	name = "Practice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Sets off from the title's place in `city`; the tag comes from `from` (px), where practice was pressed.
func start(city: TitleCity, from: Vector2) -> void:
	fight = guided()
	_house = city.world.build_house()
	_draw_ring()
	var tag := RaidPrint.new(TAG, Palette.PENCIL_PLAN, RaidPrint.ON_CITY, UiTheme.HEADING, TAG_TILT)
	flight.add_child(tag)
	tag.reset_size()
	tag.position = from - tag.size * 0.5
	add_child(flight)
	flight.arrived.connect(func(_skipped: bool) -> void: _deal(), CONNECT_ONE_SHOT)
	flight.home.connect(func(_skipped: bool) -> void: _home(), CONNECT_ONE_SHOT)
	flight.go_in(city.world, city.world.shown(), tag)


## The guided fight of the rules (`FwGuideData`), the same one every time, without anybody of a campaign in it.
static func guided() -> FwStreetAdapter:
	var a := FwStreetAdapter.new()
	a.content = FwContent.shared()
	a.guided = true
	a.family = FwFightController.DEFAULT_FAMILY
	a.enemy_id = a.content.guide.enemy
	var seam := FwSeamConfigData.shipped()
	a.scale = seam.integrity_scale
	a.state = FwFight.new_fight(a.content, a.enemy_id, FwFightController.DEFAULT_SEED, a.family, PackedStringArray(), seam.mode, seam.integrity_scale)  # the health of a campaign's
	return a


## The ring on the wall is the ring of the fight, as it stands.
func _draw_ring() -> void:
	if not Motion.animating():
		return
	if _ring != null:
		_ring.queue_free()
	_ring = RingPicture.of(FwWheelModel.from_fight(fight.state, fight.content), RING_NAME)
	add_child(_ring)
	_house.set_face(_ring.get_texture())


## The camera stands: the fight has the picture, its ring lies where the one on the wall hangs.
func _deal() -> void:
	screen = (load(BGame.FW_FIGHT_PATH) as PackedScene).instantiate()
	screen.bound = true
	add_child(screen)
	move_child(screen, flight.get_index())
	screen.view.wheel.clear = true
	screen.intent.connect(_move)
	screen.bind(fight.state, fight.content)
	_fade_to(1.0, _house.show_ring.bind(false))


## A move of the fight; leaving it, over or not, leads home.
func _move(m: String) -> void:
	if m == StreetSession.MOVE_SKIP or m == FwStreetAdapter.MOVE_CONTINUE:
		leave()
		return
	var ours := fight.state.owned("P")
	var was_guided := not FwGuideModel.lines(fight.state, fight.content).is_empty()
	var ok := fight.move(m)
	var info := {"guided": was_guided, "wedges_gain": fight.state.owned("P") - ours, "fight_over": fight.outcome()}
	AudioEvents.play_all(AudioEvents.events_for(m, ok, BCampaignState.SCREEN_FIGHT, BCampaignState.SCREEN_FIGHT, info))
	screen.bind(fight.state, fight.content)


## Out of the room, whatever became of the fight.
func leave() -> void:
	if flight.part != PracticeFlight.Part.INSIDE or screen == null:
		return
	var left := screen
	screen = null
	left.propagate_call(&"set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	left.set_process_unhandled_key_input(false)
	left.view.set_process_unhandled_key_input(false)
	_draw_ring()
	_house.show_ring(true)
	flight.go_home()
	_fade_away(left)


func _fade_to(k: float, then: Callable) -> void:
	if not Motion.animating():
		then.call()
		return
	screen.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(screen, ^"modulate:a", k, flight.look.deal_seconds)
	_fade.tween_callback(then)


func _fade_away(left: Control) -> void:
	if _fade != null:
		_fade.kill()
	if not Motion.animating():
		left.queue_free()
		return
	_fade = create_tween()
	_fade.tween_property(left, ^"modulate:a", 0.0, flight.look.deal_seconds)
	_fade.tween_callback(left.queue_free)


func _home() -> void:
	_house.set_face(null)
	over.emit()


## ESC leaves; a card in the hand is put back first (the fight takes the key then).
func _unhandled_key_input(event: InputEvent) -> void:
	if screen != null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
