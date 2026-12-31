extends GutTest
## A save read ahead of CONTINUE (`BSaveAhead`) is the same campaign as one loaded in place, is given once, and counts for nothing when the file has changed.

const PATH := "user://test_save_ahead.json"

var _ahead: BSaveAhead
var _dev: bool


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed
	BCampaignSession.dev_allowed = true  # the pilot makes developer moves
	_ahead = BSaveAhead.new()


func after_each() -> void:
	_ahead.stop()
	BCampaignSession.dev_allowed = _dev
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func _write(moves: int) -> void:
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(2, null, null, BCitySource.maker(), true)
	for i in moves:
		d.gs.move(d.next_move(BJumpDriver.NETRUN_BOSS))
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(BCampaignSave.to_text(BCampaignSave.save(d.gs)))
	f.close()


func test_it_is_the_same_campaign() -> void:
	_write(12)
	var here := BCampaignSave.load_save(BCampaignSave.from_text(FileAccess.get_file_as_string(PATH)), null, null, BCitySource.maker()) as BCampaignSession
	assert_not_null(here)
	_ahead.read(PATH)
	var g := _ahead.take(PATH) as BCampaignSession
	assert_not_null(g)
	assert_eq(var_to_str(g.digest()), var_to_str(here.digest()))
	assert_eq(g.inputs, here.inputs)
	assert_null(_ahead.take(PATH), "given once")


func test_a_file_written_since_does_not_count() -> void:
	_write(6)
	_ahead.read(PATH)
	_write(9)
	assert_null(_ahead.take(PATH))
	_ahead.read(PATH)
	assert_true(_ahead.take(PATH) is BCampaignSession)


func test_without_a_save_there_is_nothing_to_wait_for() -> void:
	_ahead.read(PATH)
	assert_true(_ahead.is_ready())
	assert_null(_ahead.take(PATH))
	_ahead.stop()
