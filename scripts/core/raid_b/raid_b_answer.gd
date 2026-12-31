class_name RaidBAnswer
extends RefCounted
## A question to RaidBAside and, once it is worked out, its answer.

var ticket: int = 0
var value: Variant = null

var _job: Callable


func _init(number: int, job: Callable) -> void:
	ticket = number
	_job = job


## Works it out. On the worker's thread.
func work() -> void:
	value = _job.call()
	_job = Callable()
