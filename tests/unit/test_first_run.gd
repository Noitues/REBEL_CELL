extends GutTest
## FirstRun: the first item of a kind of threaded work runs alone. Without the gate this script's second test ends the process with
## signal 11 (Godot 4.7.2's operator cache on a line's first run, see FirstRun).

const LINES := 400
const ROUNDS := 60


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


func test_fresh_untyped_lines_on_four_threads() -> void:
	var src := "extends RefCounted\nstatic func f(hit: Variant) -> int:\n\tvar c := 0\n"
	for i in LINES:
		src += "\tif hit == null:\n\t\tc += 1\n"
	src += "\treturn c\n"
	var sum := 0
	for r in ROUNDS:
		var s := GDScript.new()
		s.source_code = src
		s.reload()
		var what := StringName("test fresh %d" % r)
		for n: int in CityParallel.map(4, func(_i: int) -> int: return s.call("f", null), what):
			sum += n
		FirstRun.forget(what)
	assert_eq(sum, LINES * ROUNDS * 4, "every line on every thread")
