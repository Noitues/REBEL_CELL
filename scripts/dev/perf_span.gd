class_name PerfSpan
extends RefCounted
## PERF1 dev timing span: `var _ps_ := PerfSpan.new(&"label")` at a function's top times the call (freed at the function's end).
## Off unless the command line has --perf-trace; main thread only. Exclusive and inclusive microseconds per label, per frame
## and in total; perf_flow_probe dumps a hitch frame's top labels and the run's totals.

static var on: int = -1
## Child microseconds of each open span (by depth).
static var _child: PackedInt64Array = PackedInt64Array()
static var frame_excl: Dictionary = {}
static var total_excl: Dictionary = {}
static var total_incl: Dictionary = {}
static var total_n: Dictionary = {}
var _label: StringName
var _t0: int = 0
var _depth: int = -1


static func enabled() -> bool:
	if on < 0:
		on = 1 if OS.get_cmdline_user_args().has("--perf-trace") else 0
	return on == 1


func _init(label: StringName) -> void:
	if not enabled() or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	_label = label
	_depth = _child.size()
	_child.append(0)
	_t0 = Time.get_ticks_usec()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or _depth < 0:
		return
	var dt: int = Time.get_ticks_usec() - _t0
	var ch: int = _child[_depth] if _depth < _child.size() else 0
	_child.resize(_depth)
	if _depth > 0:
		_child[_depth - 1] += dt
	var ex: int = dt - ch
	frame_excl[_label] = int(frame_excl.get(_label, 0)) + ex
	total_excl[_label] = int(total_excl.get(_label, 0)) + ex
	total_incl[_label] = int(total_incl.get(_label, 0)) + dt
	total_n[_label] = int(total_n.get(_label, 0)) + 1


## The `n` labels with the most time in `d`, as "label ms" strings.
static func top(d: Dictionary, n: int) -> PackedStringArray:
	var ks: Array = d.keys()
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return int(d[a]) > int(d[b]))
	var out := PackedStringArray()
	for i in mini(n, ks.size()):
		out.append("%s %.1f (%d)" % [ks[i], int(d[ks[i]]) / 1000.0, int(total_n.get(ks[i], 0))])
	return out
