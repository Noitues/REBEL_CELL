class_name WavesClassData
extends Resource
## An operative class on Shifting Waves (GDD 5.2, Appendix A.1): its tower, starting deck, RAM and run HP.
## The v1 ClassData is wheel-shaped, so v2 classes use this until the wheel is retired (PORT_PLAN S10).

@export var id: StringName
## The six tower slices, by slice index (slice i faces sector i at rotation 0).
@export var tower: Array[WavesSliceData] = []
@export var starting_deck: Array[WavesCardData] = []
## RAM gained at the start of every turn (unspent RAM does not carry over).
@export var ram_per_turn: int = 4
## Run HP pips (GDD 2.10).
@export var run_hp: int = 30


## validate() plus the checks that need the Waves config (one tower slice per sector).
func validate_for(config: WavesConfigData) -> PackedStringArray:
	var errors := validate()
	if config != null and tower.size() != config.sectors:
		errors.append("waves_class %s: tower_size" % id)
	return errors


## Problems with this class (empty = valid); the tower size against the board is validate_for.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if tower.is_empty():
		errors.append("waves_class %s: no_tower" % id)
	for s in tower:
		if s == null:
			errors.append("waves_class %s: null_slice" % id)
		else:
			errors.append_array(s.validate())
	if starting_deck.is_empty():
		errors.append("waves_class %s: empty_deck" % id)
	for c in starting_deck:
		if c == null:
			errors.append("waves_class %s: null_card" % id)
		else:
			errors.append_array(c.validate())
	if ram_per_turn < 0 or run_hp < 1:
		errors.append("waves_class %s: ram_or_hp" % id)
	return errors
