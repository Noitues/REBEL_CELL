extends GutTest
## FirstRun: the first item of a kind of threaded work runs alone. (The crash it keeps away cannot be a test: it ends the process.)


func test_the_first_item_runs_alone_and_every_item_once() -> void:
	var what := &"test first run"
	FirstRun.forget(what)
	var lock := Mutex.new()
	var seen := {"now": 0, "beside_first": 0}
	var ran := PackedInt32Array()
	ran.resize(12)
	var work := func(i: int) -> int:
		lock.lock()
		seen["now"] = int(seen["now"]) + 1
		lock.unlock()
		if not FirstRun.is_warm(what):
			OS.delay_msec(30)  # fixed-wait-ok: room for the others to break in; none may, however long it is
			lock.lock()
			seen["beside_first"] = int(seen["beside_first"]) + int(seen["now"]) - 1
			lock.unlock()
		lock.lock()
		seen["now"] = int(seen["now"]) - 1
		lock.unlock()
		return i * 10
	var got: Array = CityParallel.map(ran.size(), work, what)
	assert_eq(int(seen["beside_first"]), 0, "nobody ran beside the first item")
	assert_true(FirstRun.is_warm(what))
	assert_eq(got, range(0, 120, 10), "every result, in its place")
	FirstRun.forget(what)
	assert_false(FirstRun.is_warm(what))
