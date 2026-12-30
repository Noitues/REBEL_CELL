extends "res://tools/transition_lab/doors_today.gd"
## Films what the game does today on the edges of group "firstnight" (docs/storyboards/transitions): `--edge=A3|A6|B4`.
##   bash tools/cloud/render.sh out.avi 6 res://tools/transition_lab/firstnight_today.tscn -- --edge=A3


func _ready() -> void:
	get_tree().create_timer(30.0).timeout.connect(get_tree().quit)  # a step that never comes must not film for ever
	super._ready()


func _a3() -> void:
	var hq: Node = await _open(RunManager.HQ_SCENE)
	await _stay(1.2)
	_say("press START")
	hq.new_campaign(7)
	await _stay(2.5)


func _a6() -> void:
	var t: Node = await _title()
	_say("press SIMULATE")
	t.start_tutorial()
	await _arrived(RunManager.COMBAT_SCENE, 2.5)
	_say("the fight is over, CONTINUE")
	RunManager.go_to_title()  # what CONTINUE does once the fight is over
	await _arrived(RunManager.TITLE_SCENE, 1.5)


func _b4() -> void:
	_save(false)
	RunManager.campaign.venue_event_due = TerminalEventData.Venue.HQ_VIEW
	_say("the city is asked for, an event is owed")
	get_tree().change_scene_to_file(RunManager.HQ_SCENE)
	var net: Node = await _arrived(RunManager.NETRUN_SCENE, 2.5)
	_say("leave it on the dock")
	net.choose_event(2)
	await _arrived(RunManager.HQ_SCENE, 1.5)
