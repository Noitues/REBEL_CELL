class_name CityCampaignMap
extends Control
## The city view as the map of the real campaign (`CityViewLookData.on`): it shows a `CityCampaign`, says upward what the player wants in the campaign's
## own ids, and holds the way down into a run and the news of the one that is over. The HQ scene owns the rules and every other page.

## Somebody was sent and the camera stands in the street: the run's own page comes.
signal in_street
signal bought(kind: String)
signal recalled(operative: StringName)
signal person_opened(operative: StringName)
## The page with everything the city has no sign for yet: claim, build, upgrade, patrol, the market's other goods, daemons, Heat.
signal network_pressed
## What cannot wait: a raid at hand, or a run that is still open.
signal urgent_pressed

const NETWORK := "NETWORK"
const DEFEND := "DEFEND"
const RESUME := "BACK TO THE RUN"

## Tests and labs: the city is the map whatever the look data says.
static var forced := false

var round: CityRound
var facts: CityCampaign
## Asked before somebody goes, `func(site: StringName, operative: StringName) -> bool`: starts the run. False: nobody goes from here.
var send := Callable()
## Where the run's page will have its camera, `func() -> WorldPose` (null: before the first rooms).
var stand := Callable()
var _network: RaidSticker
var _urgent: RaidSticker
var _word := ""


## True when the campaign is played on the city.
static func is_on() -> bool:
	return forced or (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).on and TitleCity.takes()


## The open campaign as the city shows it.
static func now() -> CityCampaign:
	var look := load(TitleCityLook.CONFIG_PATH) as TitleCityLook
	CityMeshes.of_session().open(look.city, RaidBoardView.LOOK)
	return CityCampaign.of(RunManager.campaign, RunManager.corporation, RunManager.config(), RunManager.lookup(), TitleCity.places(look.places), _way)


static func _way(from: Vector2, to: Vector2) -> PackedVector2Array:
	return CityWays.along(CityMeshes.of_session().borrow_far().city, from, to)


func _init() -> void:
	name = "CityCampaignMap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	round = CityRound.new(func(site: int) -> int: return hash(String(facts.runs.get(site, &""))))
	# A run takes the street of its own stretch; another one than its page asks for would be torn down on arrival.
	round.way.run_of = func(site: int) -> Dictionary:
		var id: StringName = RunManager.netrun.run.site_id if RunManager.has_active_run() else facts.runs.get(site, &"")
		return {"stretch": RunWorld.place_of(RunManager.corporation, id).y}
	round.may_go = func(site: int, person: int) -> bool: return facts.runs.has(site) and send.is_valid() and send.call(facts.runs[site], facts.people[person])
	round.stand_of = func() -> WorldPose: return stand.call() if stand.is_valid() else null
	round.in_street.connect(func(_site: int, _person: int) -> void: in_street.emit())
	round.view.bought.connect(func(kind: String) -> void: bought.emit(kind))
	round.view.pulled_out.connect(func(i: int) -> void: recalled.emit(facts.people[i]))
	round.view.person_opened.connect(func(i: int) -> void: person_opened.emit(facts.people[i]))
	round.sent.connect(func(_site: int, _person: int) -> void: _signs(false))
	round.free.connect(_signs.bind(true))
	add_child(round)
	round.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Opens on `p_facts`, once this has its size. `urgent`: what cannot wait, DEFEND or RESUME ("": nothing).
## `first`: the city as it is shown at first, when there is something to tell (`tell`); the camera then stays where it is.
func open(p_facts: CityCampaign, urgent: String = "", first: CityViewModel = null) -> void:
	facts = p_facts
	var look := load(TitleCityLook.CONFIG_PATH) as TitleCityLook
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.places))
	var stands := World.of_session().shown()
	round.view.open(look.city, load(look.districts) as Texture2D, d["from"], d["to"], facts.model if first == null else first)
	_network = _sticker(NETWORK, RaidSticker.YELLOW, -2.0)
	_network.pressed.connect(network_pressed.emit)
	_urge(urgent)
	_signs(first == null)
	if first != null:
		round.view.sleep()
		World.of_session().show_from(stands)


## The campaign after a deed; `by`: the good that did it ("repair", "recruit").
func show_facts(p_facts: CityCampaign, by: String = "", urgent: String = "") -> void:
	facts = p_facts
	round.view.show_model(facts.model, by)
	_urge(urgent)


## Another screen's picture still hides the city, whose lamps would shine through it: no signs until `rise`.
func wait() -> void:
	round.view.modulate.a = 0.0
	round.view.lamp_share = 0.0
	_signs(false)


## The city can be seen: the places come up one after the other.
func rise() -> void:
	round.view.modulate.a = 1.0
	round.view.lamp_share = 1.0
	round.view.raise_lamps()
	_signs(true)


## The run is over, `end` shows its last picture: up out of the street to the city, which tells `turn`. `end` null: the run was left open.
func tell(turn: CityTurn, end: RunEndStage) -> void:
	if end != null:
		end.carry_to(self)
	round.view.answer(turn)
	round.view.take_over(end)
	round.view.play()


## Down again into the open run at `place`.
func resume(place: int) -> void:
	round.resume(place)


func _urge(word: String) -> void:
	if word == _word:
		_place()
		return
	_word = word
	if _urgent != null:
		_urgent.queue_free()
		_urgent = null
	if word != "":
		_urgent = _sticker(word, RaidSticker.PINK, 2.0)
		_urgent.pressed.connect(urgent_pressed.emit)
		_urgent.visible = _network.visible
	_place()


func _signs(on: bool) -> void:
	for s: RaidSticker in [_network, _urgent]:
		if s != null:
			s.visible = on


func _sticker(word: String, fill: StringName, tilt: float) -> RaidSticker:
	var s := RaidSticker.new(word, UiTheme.HEADING, fill, tilt)
	s.focus_mode = Control.FOCUS_NONE
	add_child(s)
	s.reset_size()
	return s


## NETWORK in the corner over JACK IN's place, what cannot wait above it.
func _place() -> void:
	var look := round.view.look
	if _network != null:
		_network.position = look.network_at - _network.size
	if _urgent != null:
		_urgent.position = look.network_at - Vector2(_urgent.size.x, _network.size.y + look.network_gap + _urgent.size.y)
