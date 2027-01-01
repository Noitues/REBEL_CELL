class_name RaidHousesAhead
extends RefCounted
## The houses of a raid's sites and where they stand, made one piece after the other while the city is still in the picture: all at once they are most of
## what opening a board takes. After them what the first truck in a container needs. `RaidBoardEndings` puts them up; what is not made by then it asks for at once. The same raid gives the same houses,
## made ahead or not.

var _model: RaidBoardModel
var _look: RaidBoardLookData
var _lots: Dictionary[int, RaidBoardLot] = {}  # target -> its lot, null when there is no room for one
var _houses: Dictionary[int, RaidBoardHouse] = {}


func _init(model: RaidBoardModel, look: RaidBoardLookData) -> void:
	_model = model
	_look = look


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for house: RaidBoardHouse in _houses.values():  # nobody came for them
			house.free()


## Makes one more piece. True when nothing is left.
func step() -> bool:
	var targets: Array = _model.data["targets"]
	for i in targets.size():
		if not _lots.has(i):
			lot(i)
			return false
	for i in targets.size():
		if _lots[i] != null and not _houses.has(i):
			_houses[i] = _built(i)
			return false
	return RaidBoardWreck.fold_next()


## Whether this is for `model`.
func is_for(model: RaidBoardModel) -> bool:
	return _model == model


## The lot of target `i`, clear of the streets, or null when there is no room for one.
func lot(i: int) -> RaidBoardLot:
	if not _lots.has(i):
		var target: Dictionary = _model.data["targets"][i]
		_lots[i] = RaidBoardLot.find(_model, int(target["corner"]), _look, RaidBoardHouse.ground_of(target["kind"]), RaidBoardEndings.LOOK.set_back)
	return _lots[i]


## The house of target `i`, which has a lot, in its place; it is the caller's from here on.
func give(i: int) -> RaidBoardHouse:
	var house := _houses[i] if _houses.has(i) else _built(i)
	_houses.erase(i)
	return house


func _built(i: int) -> RaidBoardHouse:
	var yaw := deg_to_rad(_look.yaw_deg + _look.low_turn)
	var place := lot(i)
	var site: Dictionary = _model.data["targets"][i]
	var house := RaidBoardHouse.new()
	house.build(site["kind"], site["name"], signf(Vector2(place.out.y, -place.out.x).dot(Vector2(-cos(yaw), sin(yaw)))))
	house.transform = place.place(_look.metre)
	return house
