class_name WavesBuild
extends RefCounted
## The operative's build in a Waves fight (GDD 6: Firmware chips on slices, Daemon riders): named hook points the core
## calls at fixed moments. This base class is the empty build: every hook is a no-op, so a fight with it plays the
## printed rules exactly. A build (a later slice) extends this class and overrides hooks; it must stay deterministic,
## take no RNG and keep any per-fight counter it needs in WavesState (so rewind, preview and replay stay exact).
## WavesRules.build holds the fight's build.


## Firmware rider: extra shots slice `slice_index` fires this END TURN (on top of its printed shots).
func extra_shots(_state: WavesState, _slice_index: int) -> int:
	return 0


## Firmware rider: extra block slice `slice_index` gives a landing hit (on top of its printed block).
func extra_block(_state: WavesState, _slice_index: int) -> int:
	return 0


## Daemon rider: the slice pips a soak of `pips` on slice `slice_index` costs (the printed rule: every pip).
func soak_cost(_state: WavesState, _slice_index: int, pips: int) -> int:
	return pips


## Daemon rider: called at the end of each start of turn (after the draw and the RAM gain).
func on_turn_start(_state: WavesState) -> void:
	pass


## Daemon rider: called after a card's effect has resolved.
func on_card_played(_state: WavesState, _action: WavesAction) -> void:
	pass
