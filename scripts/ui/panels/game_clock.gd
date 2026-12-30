class_name GameClock
extends RefCounted
## The game's clock for motions that measure time themselves, and the stand-still of the panels always within reach: while a panel is open
## the tree is paused and this clock stands, so whatever was playing goes on from the same moment (docs/storyboards/transitions/
## group_panels.md, section 5). Views only; no rule reads a clock.

static var _stood := 0  ## msec this clock has stood so far
static var _since := -1  ## the engine's msec at which it was stopped, -1 while it runs


## Milliseconds the game has run, without the time it stood still.
static func msec() -> int:
	return (Time.get_ticks_msec() if _since < 0 else _since) - _stood


## Seconds the game has run, without the time it stood still.
static func seconds() -> float:
	return msec() / 1000.0


## True while the game stands still.
static func standing() -> bool:
	return _since >= 0


## Stops the game where it is: the clock and every node that can be paused.
static func stop(tree: SceneTree) -> void:
	if _since < 0:
		_since = Time.get_ticks_msec()
	tree.paused = true


## Lets the game go on from where it stood. Nothing happens when it runs.
static func go(tree: SceneTree) -> void:
	if _since < 0:
		return
	_stood += Time.get_ticks_msec() - _since
	_since = -1
	tree.paused = false
