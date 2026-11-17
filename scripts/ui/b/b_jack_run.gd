class_name BJackRun
extends Node
## Art lane B (transitions v6 T1 / T5, art/jack-6s): the Campaign B jack's map side on the real game screens, view only. Jack-in:
## over the city map the Cell's terminal types the jack line, the binary rain falls, the terminal collapses to a dot (JackSequence's
## street entry, ui_motion entry_terminal / entry_rain / entry_collapse); under the frozen frame the game switches to the netrun
## street (`switch`), whose dive, REVEAL, MARK and ZOOM follow there (CityZoomToRun, BStreetMotion K_ENTRY). Jack-out: after the
## street side has played backwards (BStreetMotion K_EXIT) and the select hold, the switch to the map runs under the street's last
## frame, then the CRT opens, the rain rises and the line untypes (JackSequence.play_out). One press skips the map side
## (MotionSkip); headless or reduce effects: the switch at once.

## The map side ended (played or skipped).
signal finished

var seq: JackSequence = null


func _init() -> void:
	name = "JackRun"
	MotionSkip.register(self)


## True while the map side plays.
func playing() -> bool:
	return seq != null and is_instance_valid(seq) and seq.visible


## The words of the jack line for campaign state `c`: the runner's callsign to the street's name.
static func link_for(c: BCampaignState, runner_cs: String) -> Dictionary:
	var to: String = c.street.name if c.street != null else String(c.district.get("name", ""))
	return {"from": runner_cs, "to": to, "street": true, "build": to}


## Jack-in over `host` (the game root): the terminal, rain and collapse, then `switch` (a coroutine: shows the street) under the
## frozen frame.
func jack_in(host: Control, link: Dictionary, switch: Callable) -> void:
	if not BStreetMotion.animates():
		await switch.call()
		finished.emit()
		return
	_make(host)
	await seq.play(link, null, switch)
	_done()


## Jack-out over `host`: `switch` (a coroutine: shows the map) under the street's last frame, then the CRT opens over the map.
func jack_out(host: Control, link: Dictionary, switch: Callable) -> void:
	if not BStreetMotion.animates():
		await switch.call()
		finished.emit()
		return
	_make(host)
	await seq.play_out(link, null, switch)
	_done()


func _make(host: Control) -> void:
	if seq != null and is_instance_valid(seq):
		seq.queue_free()
	seq = JackSequence.new()
	host.add_child(seq)


func _done() -> void:
	if seq != null and is_instance_valid(seq):
		seq.queue_free()
	seq = null
	finished.emit()


func _input(event: InputEvent) -> void:
	if playing():
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing()


## MotionSkip: a press skips to the end (the switch runs at once if it has not).
func complete_motion() -> void:
	if playing():
		seq.skip()
