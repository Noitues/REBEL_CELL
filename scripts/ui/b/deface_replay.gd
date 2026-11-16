class_name DefaceReplay
extends RefCounted
## The COMMIT replay of the Deface v3 look (TAKEOVER_PORT_SPEC 3 "Replay", v3_resolve): after COMMIT the view
## plays back the END TURN trace it forecast (forecast = result, TakeoverForecast) step by step on the board as it
## was. Played steps stay as numbered pencil; the hub reads the step being played; a flip to the corp shows the
## temporary RETAKEN label; a step bad for you sends corp-teal bits round the rim. The board at each step is
## TakeoverForecast.replay_trace on the fight before COMMIT: nothing is computed here. View state only.

## The fight before COMMIT (a copy, never changed) and the trace COMMIT played, in resolution order.
var before: TakeoverState = null
var trace: Array = []
## Steps played so far (0 .. trace.size()).
var at: int = 0


## A replay of `trace` from fight `p_before` (copied).
static func make(p_before: TakeoverState, p_trace: Array) -> DefaceReplay:
	var r := DefaceReplay.new()
	r.before = p_before.copy()
	r.trace = p_trace.duplicate()
	return r


## True when every step has played.
func done() -> bool:
	return at >= trace.size()


## Plays the next step; false when there was none.
func advance() -> bool:
	if done():
		return false
	at += 1
	return true


## Plays every step at once (skip).
func finish() -> void:
	at = trace.size()


## The steps played so far, in order.
func played() -> Array:
	return trace.slice(0, at)


## The step just played ({} before the first).
func current() -> Dictionary:
	return trace[at - 1] if at > 0 else {}


## The board after the played steps: {owners, hp, virus, rhp} (TakeoverForecast.replay_trace).
func board() -> Dictionary:
	return TakeoverForecast.replay_trace(before, played())


## The hub's words for the step just played: ["COMMIT", "13.1", "COUNTER"]-style {title, n, label}.
func hub() -> Dictionary:
	var e: Dictionary = current()
	if e.is_empty():
		return {}
	return {"title": TranslationServer.translate("COMMIT"), "n": String(e["n"]), "label": String(e["label"]).to_upper()}


## The temporary label of the step just played: {seg, word} for a flip to the corp (RETAKEN), else {}.
func temp_label() -> Dictionary:
	var e: Dictionary = current()
	if e.is_empty() or String(e["kind"]) != TakeoverForecast.KIND_FLIP or int(e["amount"]) == 1:
		return {}
	return {"seg": int(e["target"]), "word": TranslationServer.translate("RETAKEN")}


## True when the step just played sends corp bits round the rim (it is bad for you).
func corp_bits() -> bool:
	return at > 0 and bad_at(at - 1)


## True when step `k` of the trace is bad for you (red pencil): DefaceMarks.step_bad on the board just before it.
func bad_at(k: int) -> bool:
	var e: Dictionary = trace[k]
	var t: int = int(e["target"])
	if t < 0:
		return DefaceMarks.step_bad(e, true)
	var prev: Dictionary = TakeoverForecast.replay_trace(before, trace.slice(0, k))
	return DefaceMarks.step_bad(e, String(prev["owners"][t]) == TakeoverSegmentState.OWNER_US)
