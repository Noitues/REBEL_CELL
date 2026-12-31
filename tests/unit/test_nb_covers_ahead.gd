extends GutTest
## NbCoversAhead: the covers painted on a thread are those the screen would have painted, and whoever needs one early gets it whole.

const SEED := 11
const SIZE := Vector2(140.0, 185.0)


func before_each() -> void:
	NbCoversAhead.finish()
	NbMotifs.clear_cache()


func test_a_cover_asked_for_early_waits_and_is_there() -> void:
	NbCoversAhead.start([[SEED, SIZE, 1.0]] as Array[Array])
	assert_true(NbCoversAhead.is_running())
	var n := NotebookCover.prewarm(SEED, SIZE)
	assert_false(NbCoversAhead.is_running())
	assert_gt(n, 0)
	assert_eq(NbMotifs.cache_stats()["misses"], 0, "the thread had painted them all")


func test_they_are_the_same_pictures() -> void:
	NbCoversAhead.start([[SEED, SIZE, 1.0]] as Array[Array])
	NbCoversAhead.finish()
	for m: Array in NotebookCover.motifs(SEED, SIZE).slice(0, 4):
		var ours := NbMotifs.texture(m[0], m[1], m[2], m[3], m[4], m[5]).get_image()
		assert_eq(ours.get_data(), NbMotifs.render(m[0], m[1], m[2], m[3], m[4], m[5]).get_data())


func test_they_arrive_by_themselves() -> void:
	NbCoversAhead.start([[SEED, SIZE, 1.0]] as Array[Array])
	await wait_until(func() -> bool: return not NbCoversAhead.is_running(), 20.0)
	assert_false(NbCoversAhead.is_running())
	assert_gt(int(NbMotifs.cache_stats()["size"]), 0)
