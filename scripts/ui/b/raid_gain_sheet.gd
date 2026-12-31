class_name RaidGainSheet
extends Control
## Raid upgrades a campaign has won, over its city: one of those on the sheet is taken (`RaidBoardPick`), or none. It shows and asks; the rules are `RaidBGains`.

## A move of the campaign.
signal intent(id: String)
## Nothing is left to choose; the sheet is gone.
signal done

const NONE := "TAKE NONE"
const TILT := -2.0
const EDGE := 26.0

var gs: BCampaignSession
var pick := RaidBoardPick.new(RaidBoardView.LOOK)
var none := RaidSticker.new(NONE, UiTheme.HEADING, RaidSticker.WHITE, TILT)
var _book := RaidBoardBook.read(RaidBoardBook.PATH)
var _asked: Array[Dictionary] = []
var _closes := false


func _init(session: BCampaignSession) -> void:
	name = "RaidGainSheet"
	gs = session
	mouse_filter = Control.MOUSE_FILTER_STOP  # nothing else of the city is pressed while it is there
	pick.leaves = true
	pick.picked.connect(_take)
	pick.over.connect(_next)
	add_child(pick)
	none.name = "None"
	none.focus_mode = Control.FOCUS_NONE
	none.pressed.connect(_take.bind("", ""))
	none.resized.connect(_place)
	add_child(none)
	resized.connect(_place)


## Something is to be chosen, and the player has been on a street: what a campaign opens with waits until after the first.
static func due(session: BCampaignSession) -> bool:
	return session.c.street == null and session.streets_started > 0 and not RaidBGains.offer(session).is_empty()


func _ready() -> void:
	pick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask.call_deferred()  # it has its size only then


func _ask() -> void:
	_asked = RaidBGains.offer(gs)
	none.show()
	_place()
	pick.open(_book, {"offer": _asked, "carried": RaidBGains.carried(gs)}, false)
	_explain()


## The answer goes up; what the campaign carries then is what the sheet shows.
func _take(id: String, drop: String) -> void:
	if _closes:
		return
	var before := gs.c.raid_wins.owed
	intent.emit(RaidBGains.move_of(id, drop))
	if gs.c.raid_wins.owed == before:
		return
	none.hide()
	if id.is_empty():
		_next()
		return
	pick.open(_book, {"offer": _asked, "carried": RaidBGains.carried(gs), "took": {"id": id, "drop": drop}}, false)
	_explain()


func _next() -> void:
	if not RaidBGains.offer(gs).is_empty():
		_ask()
		return
	_closes = true
	pick.clear()
	hide()
	done.emit()


## What is carried says what it does.
func _explain() -> void:
	for id: String in pick.carried:
		var b: RaidUpgradeSticker = pick.carried[id]
		UiTip.note(b, "%s\n%s" % [b.accessibility_name, _book.upgrade_words(id, b.rank)])


func _place() -> void:
	none.position = size - none.size - Vector2(EDGE, EDGE)
