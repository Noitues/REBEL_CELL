extends "res://tools/transition_lab/title_from_end.gd"
## The end of a lost campaign in one take, as the game calls it (`CityRound`): our HQ falls on the raid's board, `HqLost`, the file (H6), home to the title (H7).
##   bash tools/cloud/render.sh out.avi 20 res://tools/transition_lab/lost_to_title.tscn -- --edge=lost_title

const FIX := "res://tools/raid_board_lab/fixtures/"
const RAID := "hqfalls"
## Our districts near the recording's HQ, which stands elsewhere than campaign 1's.
const NEAR := 2600.0

var _round := CityRound.new(func(_site: int) -> int: return HqEdge.ART)
var _f: HqFacts


func _lost_title() -> void:
	var board := _raid()
	board.go_pressed.connect(func() -> void: print("go ", Engine.get_process_frames()))
	await _round.hq_fell
	await _file(HqCaseFile.End.LOST, _f)
	await _home()


## The round with the raid's board on its last step but one; it falls by itself.
func _raid() -> RaidBoardView:
	var model := RaidBoardModel.read(FIX + "raid_%s.json" % RAID, RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	var hq := model.target_at((model.data["targets"] as Array).size() - 1)
	var ours: Array[int] = []
	for id: int in campaign.sites:
		if world.at(id).distance_to(hq) < NEAR:
			ours.append(id)
	campaign.ours.assign(ours)
	_f = _facts([3], [0, 2, 3])
	_f.ours = ours
	add_child(_round)
	_round.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_round.view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	CityMeshes.of_session().prepare_near(RAID, model)
	var board := RaidBoardView.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.join(RaidBoardEndings.new())
	board.open(model, model.frames.size() - 2, false, [], CityMeshes.of_session().borrow_near(RAID))
	_round.raid_on(board, RAID, func(_r: RaidOverRecord) -> CityViewModel: return campaign.model())
	board.show_frame(model.frames.size() - 1)
	return board


func _play(e: HqEdge, f: HqFacts) -> void:
	_last = e as HqCaseFile
	_round.close_file(f, _last)
	await e.rested
	await _wait(1.0)
