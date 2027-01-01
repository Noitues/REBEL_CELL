class_name FirstRun
extends RefCounted
## Lets the first item of each kind of threaded work run alone; every later item runs freely.
##
## Godot 4.7.2 fills a small cache in a function's bytecode the first time a line compares or calculates with a value whose type the
## compiler does not know (`x == null`, an element of an untyped Array, int / int). It marks the cache as filled before it writes the
## function pointer into it (`OPCODE_OPERATOR` in gdscript_vm.cpp), so a second thread that runs the same line at that moment calls an
## empty pointer: signal 11. After one run on one thread the caches are filled and the threads only read them.
##
## Work that branches rarely can still meet a line for the first time on two threads: keep types known in threaded code (`is Vector2`
## instead of `!= null` on a Variant).

static var _guard: Mutex = Mutex.new()
static var _gates: Dictionary[StringName, Mutex] = {}
static var _done: Dictionary[StringName, bool] = {}


## `work(i)`. The first call for `what` (one name per kind of work) in this process runs alone: calls that come meanwhile wait for it.
static func run(what: StringName, work: Callable, i: int) -> Variant:
	_guard.lock()
	if _done.has(what):
		_guard.unlock()
		return work.call(i)
	if not _gates.has(what):
		_gates[what] = Mutex.new()
	var gate: Mutex = _gates[what]
	_guard.unlock()
	gate.lock()
	if is_warm(what):
		gate.unlock()
		return work.call(i)
	var out: Variant = work.call(i)
	_guard.lock()
	_done[what] = true
	_guard.unlock()
	gate.unlock()
	return out


## True once an item of `what` has run to its end in this process.
static func is_warm(what: StringName) -> bool:
	_guard.lock()
	var warm := _done.has(what)
	_guard.unlock()
	return warm


## Forgets `what`, so its next item runs alone again (tests).
static func forget(what: StringName) -> void:
	_guard.lock()
	_done.erase(what)
	_guard.unlock()
