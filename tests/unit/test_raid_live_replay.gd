extends GutTest
## A recorded raid, played again move by move through the live source, gives the board the recording's own frames.

const DIR := "res://tools/raid_board_lab/fixtures/"
const RULES := preload("res://content/config/raid_b.tres")
const PATIENCE := 900
## The frames after the raid belong to the campaign, not to the raid's rules.
## What the recording still says of a unit that is out, and the rules clear: nobody draws it.
const GONE := ["hold", "by", "back", "way_back"]
## What the campaign adds to the result when the raid is closed (closeRaid): not the raid's rules.
const CLOSED := ["hq", "lost_upgrade", "people", "places", "holds"]
const AFTER := ["gain", "gained", "keep", "kept"]


func test_the_late_raid_is_the_same_by_the_rules() -> void:
	var judge := RaidBJudge.new()
	var order: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "order_late.json"))
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "raid_late.json"))
	var view: RaidBoardView = add_child_autofree(RaidBoardView.new())
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var live: RaidLive = add_child_autofree(RaidLive.new())
	var refused: PackedStringArray = []
	live.refused.connect(func(why: String) -> void: refused.append(why))
	live.open(RaidB.open(judge.order_of(order), judge.ground, RULES), view, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	for k: String in ["corners", "streets", "sites", "targets", "places", "features", "joins", "crew", "evidence"]:
		assert_eq(_text(live.model.data[k]), _text(told[k]), "the ground: %s" % k)
	var frames: Array = told["frames"]
	var same := 0
	for i in frames.size():
		if frames[i]["phase"] in AFTER:
			break
		if i > 0:
			var move := RaidMoves.between(frames[i - 1], frames[i])
			live.play(move)
			for n in PATIENCE:
				if not live.is_busy():
					break
				await get_tree().process_frame
			if not refused.is_empty() or live.model.frames.size() != i + 1:
				fail_test("frame %d, %s: %s, %d frames" % [i, move, refused, live.model.frames.size()])
				return
		var wrong := _differs(frames[i], live.model.frames[i])
		if not wrong.is_empty():
			fail_test("frame %d (%s): %s" % [i, frames[i]["did"], ", ".join(wrong)])
			return
		same += 1
	assert_eq(same, 69, "from the first post to the end")
	assert_eq(live.raid.state.phase, RaidBState.Phase.DONE)


## The fields in which two frames are not the same, with both values.
func _differs(told: Dictionary, played: Dictionary) -> PackedStringArray:
	var want := _bare(told)
	var got := _bare(played)
	var out: PackedStringArray = []
	for k: String in want:
		if _text(want[k]) != _text(got.get(k)):
			out.append("%s: %s, not %s" % [k, _text(got.get(k)).left(160), _text(want[k]).left(160)])
	for k: String in got:
		if not want.has(k):
			out.append("%s is not in the recording" % k)
	return out


## The frame without what is known not to be the same.
static func _bare(f: Dictionary) -> Dictionary:
	var out := f.duplicate(true)
	for u: Dictionary in out["units"]:
		for k: String in GONE if u["out"] else []:
			u.erase(k)
	for k: String in CLOSED:
		(out["result"] as Dictionary).erase(k)
	return out


## Its text with the keys in order: which key comes first says nothing.
static func _text(v: Variant) -> String:
	return JSON.stringify(v, "", true)
