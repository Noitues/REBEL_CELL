class_name NbCoversAhead
extends RefCounted
## The notebooks' covers, painted by one thread while the title is on the screen already: their marbles and motifs as pictures, which the main thread
## then hands to the card, `A_FRAME` in each frame. The thread and the screen never paint at the same time: whoever needs a cover's part before all
## are there waits for them (`finish`, called by NotebookCover and NbMotifs themselves).

const A_FRAME := 2

static var _task := -1
static var _made: Array[Array] = []  # what the thread painted: [key, image, true for a marble]


## Paints `covers`, each [seed, size, label's height]. One go at a time: a second one waits for the first.
static func start(covers: Array[Array]) -> void:
	finish()
	NbMotifs.count()  # the motifs are looked up on this thread: scripts are not loaded beside the screen
	_task = WorkerThreadPool.add_task(_paint.bind(covers), false, "NbCoversAhead")
	var tree := Engine.get_main_loop() as SceneTree
	tree.process_frame.connect(_frame)


## True until everything is painted and on the card.
static func is_running() -> bool:
	return _task >= 0 or not _made.is_empty()


## Waits for the thread and takes all it painted. Nothing is running: nothing. The painting thread itself never waits.
static func finish() -> void:
	if not is_running() or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	_join()
	_hand_over(_made.size())


static func _frame() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		_join()
	_hand_over(A_FRAME)


static func _join() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _hand_over(count: int) -> void:
	for i in mini(count, _made.size()):
		var one: Array = _made.pop_back()
		if one[2]:
			NotebookCover.take_marble(one[0], one[1])
		else:
			NbMotifs.take(one[0], one[1])
	var tree := Engine.get_main_loop() as SceneTree
	if _made.is_empty() and tree.process_frame.is_connected(_frame):
		tree.process_frame.disconnect(_frame)


static func _paint(covers: Array[Array]) -> void:
	var seen := {}
	for c in covers:
		var p_seed: int = c[0]
		if not seen.has(p_seed):
			seen[p_seed] = true
			_made.append([p_seed, NotebookCover.marble_image(p_seed), true])
		for m: Array in NotebookCover.motifs(p_seed, c[1], 1.0, c[2]):
			var key := NbMotifs.key_of(m[0], m[1], m[2], m[3], m[4], m[5])
			if not seen.has(key):
				seen[key] = true
				_made.append([key, NbMotifs.render(m[0], m[1], m[2], m[3], m[4], m[5]), false])
