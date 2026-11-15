class_name TakeoverOpWallOwn
extends TakeoverOpHandler
## `wall_own` (BULKHEAD, CORDON): your WALLs (PWALL) on boundaries between two of your segments, for the corp's
## next END TURN. beside_target: the boundary right of the target if both are yours, else left (page ownWallB);
## lowest: the n lowest free boundaries (page ownBounds). A boundary already walled is skipped.

const MODE_BESIDE := "beside_target"


func op_id() -> String:
	return "wall_own"


## The boundary beside segment i that a wall_own beside_target raises (-1 = none).
static func beside(s: TakeoverState, i: int) -> int:
	if i < 0 or not s.segs[i].is_ours():
		return -1
	if s.segs[TakeoverState.wrap(i + 1)].is_ours():
		return i
	if s.segs[TakeoverState.wrap(i - 1)].is_ours():
		return TakeoverState.wrap(i - 1)
	return -1


## Your boundaries without a PWALL, ascending (page ownBounds minus s.pw).
static func free_bounds(s: TakeoverState) -> Array:
	var o: Array = []
	for b in TakeoverState.N:
		if s.segs[b].is_ours() and s.segs[TakeoverState.wrap(b + 1)].is_ours() and not s.pw.has(b):
			o.append(b)
	return o


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var L: Array = []
	if String(op.get("mode", MODE_BESIDE)) == MODE_BESIDE:
		var b: int = beside(s, x.target)
		if b >= 0 and not s.pw.has(b):
			L = [b]
	else:
		L = free_bounds(s).slice(0, int(TakeoverAmt.value(op.get("n", 1), x, x.C)))
	s.pw = s.pw + L
	return L.size()
