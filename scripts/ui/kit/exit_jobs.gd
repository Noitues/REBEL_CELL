class_name ExitJobs
extends RefCounted
## What has to be waited for before the program closes (threads that still build something). Who starts such jobs says so here when its script is
## read; who closes the program (RunManager) need not know them: they would all be read before the title.

static var _jobs: Array[Callable] = []
static var _early: Array[Callable] = []  # done as soon as closing is asked for, too
static var _lock := Mutex.new()


## `job` is done when the program closes; `early`: also when closing is asked for, while the picture still goes on. It may be done twice. Scripts are
## read on threads too.
static func add(job: Callable, early: bool = false) -> void:
	_lock.lock()
	_jobs.append(job)
	if early:
		_early.append(job)
	_lock.unlock()


## Does them all, in the order they came, or only the early ones.
static func finish(early: bool = false) -> void:
	_lock.lock()
	var jobs := (_early if early else _jobs).duplicate()
	_lock.unlock()
	for job: Callable in jobs:
		job.call()
