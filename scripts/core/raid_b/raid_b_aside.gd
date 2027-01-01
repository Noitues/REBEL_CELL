class_name RaidBAside
extends RefCounted
## Works something out beside the picture, one thing after the other. Whoever draws asks and goes on, and looks once a
## frame whether an answer is there. Of what still waits only the newest is kept: an older question is out of date.
## What it is given may only touch what nobody else changes meanwhile: RaidB.beside() is made for that.

var _runs: RaidBAnswer = null
var _waits: RaidBAnswer = null
var _task: int = -1
var _tickets: int = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


## Works out `job`, a Callable without arguments that returns something. Returns the number of the question.
func ask(job: Callable) -> int:
	_tickets += 1
	_waits = RaidBAnswer.new(_tickets, job)
	_go_on()
	return _tickets


## The answer that has come in, once, or null. `ticket` says to which question.
func take() -> RaidBAnswer:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return null
	return finish()


## The same, but waits for it; null when nothing was asked.
func finish() -> RaidBAnswer:
	if _task < 0:
		return null
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var a := _runs
	_runs = null
	_go_on()
	return a


## Whether something is being worked out or waits for it.
func is_busy() -> bool:
	return _task >= 0


## Whether nothing newer has been asked than this.
func is_newest(a: RaidBAnswer) -> bool:
	return a.ticket == _tickets


func _go_on() -> void:
	if _task >= 0 or _waits == null:
		return
	_runs = _waits
	_waits = null
	_task = WorkerThreadPool.add_task(_runs.work, false, "raid: ahead")
