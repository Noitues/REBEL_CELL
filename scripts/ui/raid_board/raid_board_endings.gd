class_name RaidBoardEndings
extends RaidBoardPart
## Where the endings (raid group 4: house, report, spoils, choice) join the board. The places are here, each says what goes in; until then
## the board ends as it did. The view has joined it. A panel open over the board stops it with everything else (`view.hold`).


## Per site: `RaidBoardLot.find(...)`, its `free` into `model.lots`, so the mesher leaves the ground bare.
func opening(_model: RaidBoardModel) -> void:
	pass


## Builds each site's RaidBoardHouse and puts it in: `stage.add_to_city(house)`, `stage.add_material(key, material)` for each of its skins and
## for its light on the ground.
func built(_stage: RaidBoardStage) -> void:
	pass


## At the door: `house.shine_on(view.stage.figures)`, every frame.
func advance(_delta: float) -> void:
	pass


## The middle of the site's lot; 160 m wide, the HQ 240 m.
func door(_target: int) -> Dictionary:
	return {}


## The camera is at the door of the site the frame is about.
func arrived(_phase: StringName) -> void:
	pass


func enter(phase: StringName, frame: Dictionary, jump: bool) -> void:
	match phase:
		CHOICE:
			ask(frame, jump)
		ENDING:
			end(frame, jump)
		REPORT:
			report(frame, jump)
		GAIN:
			gain(frame, jump)
		KEEP:
			keep(frame, jump)


## `choice.open(at, right)`: the stickers go to the side where no unit stands, `view.right_is_free(at)`; `view.weigh(yes)` as today. With it `takes(CHOICE)`.
func ask(_frame: Dictionary, _jump: bool) -> void:
	pass


## The ending starts (`frame["result"]`): first `house.end_dark(true)`, then it drives the house. With it `takes(PYRE)`: today's bonfire and
## hideout go.
func end(_frame: Dictionary, _jump: bool) -> void:
	pass


## Before `report.open(..., targets)`: `report.house` = the Rect2 on the screen round `house.corners()` and `report.faces` = {crew sign:
## look.beacon_hue[cls]}. HQ at 0 %: no report is shown. `lose(sticker, from)` flies from the end of the evidence bar. With it
## `takes(REPORT)`; `lets_next(REPORT)` is false until the report says `told_all`, then `view.show_next()`.
func report(_frame: Dictionary, _jump: bool) -> void:
	pass


## No NEXT; the camera stays at the door; `view.go_pressed` is emitted at `pick.over`. With it `takes(GAIN)`.
func gain(_frame: Dictionary, _jump: bool) -> void:
	pass


## The map is there: it opens its own stickers of `frame["keep"]`; `pointed_at(i)`: `view.marks.point_at(...)`, `chosen(i)`: `view.played`; it
## goes on at `over`. With it `takes(KEEP)`: the marks then draw no such stickers and take no presses for them.
func keep(_frame: Dictionary, _jump: bool) -> void:
	pass
