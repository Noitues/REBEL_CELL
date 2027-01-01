class_name CityParallel
extends RefCounted
## PG4p2: runs independent chunks of a procgen stage on plain `Thread`s and hands the results back in chunk order. The callers
## merge in chunk order, so the output is the same with threads on or off and at any thread count (each chunk is a pure function of
## its inputs: its draws are keyed by ids, never by a shared stream).
##
## Plain threads, not `WorkerThreadPool`: the generator is itself called from a pool task (the city view's model job runs one per
## chunk and all but one wait on the generator's mutex), so a nested pool group could find every pool thread blocked.

## Tests set this to false to build the same city on the calling thread (the determinism check compares the digests).
static var threaded: bool = true


## Calls `work(chunk index)` for every index in 0 .. n_chunks - 1 and returns the results as an Array indexed by chunk. With a single
## chunk, with `threaded` off or on a single core it runs on the calling thread; otherwise the calling thread and up to
## `processor count - 1` helpers take the next unclaimed chunk until none is left. `what` names the kind
## of work: its first chunk in this process runs alone (FirstRun: Godot's operator caches are not safe on a line's first run).
static func map(n_chunks: int, work: Callable, what: StringName) -> Array:
	var out: Array = []
	out.resize(n_chunks)
	var helpers := mini(OS.get_processor_count() - 1, n_chunks - 1)
	if not threaded or helpers < 1:
		for i in n_chunks:
			out[i] = work.call(i)
		return out
	var claim := Mutex.new()
	var next: Array[int] = [0]
	var run := func() -> void:
		while true:
			claim.lock()
			var i := next[0]
			next[0] = i + 1
			claim.unlock()
			if i >= n_chunks:
				return
			out[i] = FirstRun.run(what, work, i)
	var threads: Array[Thread] = []
	for _h in helpers:
		var th := Thread.new()
		th.start(run)
		threads.append(th)
	run.call()
	for th in threads:
		th.wait_to_finish()
	return out


## The block index ranges (`[first, end)`) of `n_items` items in chunks of `chunk` items: the split depends only on the sizes, never on
## the core count, so a merge in chunk order is the same on every machine.
static func ranges(n_items: int, chunk: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c := maxi(1, chunk)
	var a := 0
	while a < n_items:
		out.append(Vector2i(a, mini(a + c, n_items)))
		a += c
	return out
