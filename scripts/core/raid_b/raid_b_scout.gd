class_name RaidBScout
extends RefCounted
## Finds the streets of an announced raid off the main thread and keeps them until another raid is asked for. The same question gives
## the same answer, so nothing of it need be saved: after loading, the campaign asks again.

var next: RaidBNext
var world: RaidBWorld

var _task: int = -1
var _asked: Array = []
## Where the worker puts its answer: one entry.
var _found: Array[RaidBOrder] = []


func _init(on_ground: RaidBGround, w: RaidBWorld) -> void:
	next = RaidBNext.new(on_ground)
	world = w


## The raid that is coming. Asking for the one it has, or is looking for, starts nothing. `stand` may be changed afterwards.
func ask(stand: RaidBStand, kind: int, hard: bool) -> void:
	var now := [_plain(stand), kind, hard]
	if now == _asked:
		return
	_wait()
	_asked = now
	_found = []  # a new one: nobody but this task has it
	_task = WorkerThreadPool.add_task(_look.bind(next, world, stand.copy(), kind, hard, _found), false, "raid streets")


## True once the answer is there.
func ready() -> bool:
	return not _asked.is_empty() and (_task < 0 or WorkerThreadPool.is_task_completed(_task))


## The raid asked for; waits for it when it is not there yet. Null when nothing was asked or no way leads to us.
func order() -> RaidBOrder:
	_wait()
	return null if _found.is_empty() else _found[0]


static func _look(next_raid: RaidBNext, w: RaidBWorld, stand: RaidBStand, kind: int, hard: bool, into: Array[RaidBOrder]) -> void:
	into.append(next_raid.order(w, stand, kind, hard))


func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## `stand` as plain values, to tell whether two are the same.
func _plain(s: RaidBStand) -> String:
	return var_to_str([s.campaign_seed, s.held, s.open, s.wanted, s.hit, s.raids, s.extra, s.late, s.lasting, s.upgrades, s.burned, s.locks,
		s.hq, s.pack, s.crew.map(func(q: RaidBPerson) -> Array: return [q.sign, q.kind])])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
