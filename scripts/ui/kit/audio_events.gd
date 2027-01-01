class_name AudioEvents
extends RefCounted
## M1AUDIO: the one small mapping from game events to the AudioDirector's placeholder sounds and from screens to its music
## contexts. Views (BGame, the screens) call `play` / `music_for_screen`; game rules never do. No new sounds: every value
## of SFX names a sound AudioDirector builds.

## Event id -> AudioDirector sfx name.
const SFX: Dictionary = {
	&"ui_press": "click",
	&"ui_confirm": "latch",
	&"ui_refuse": "static",
	&"card_pick": "tick",
	&"card_play": "clack",
	&"send_it": "jack_in",
	&"wedge_taken": "latch",
	&"wedge_lost": "stutter",
	&"fight_won": "stamp",
	&"fight_lost": "alarm",
	&"guided_step": "click",
	&"raid_send": "jack_in",
	&"raid_fire": "tick",
	&"site_lost": "alarm",
	&"raid_end": "stamp",
	&"reward_pick": "latch",
	&"map_move": "clack",
}
## Events that repeat quickly: the least milliseconds between two plays of the event.
const MIN_GAP_MS: Dictionary = {&"raid_fire": 120, &"ui_press": 40, &"card_pick": 40}
## Session screen id -> AudioDirector music context (one bed per context; the same context again does not restart).
const MUSIC: Dictionary = {
	"title": "rebel_cell",
	"ops": "hq",
	"map": "grid",
	"recruit": "hq",
	"reward": "hq",
	"safe": "hq",
	"event": "hq",
	"nreward": "hq",
	"end": "hq",
	"netrun": "netrun",
	"fight": "combat",
	"brief": "raid",
	"raid": "raid",
	"after": "raid",
}
const TITLE_SCREEN := "title"

static var _last_ms: Dictionary = {}


## The events one applied campaign move makes, in order. `before` / `after` carry what the move changed:
## screen_before, screen_after (ids), won / lost wedge counts as `wedges_gain` (int, negative = lost), `fight_over`
## ("" / "won" / "lost"), `guided` (bool), `site_lost` (bool, a raid round that lost its stop).
static func events_for(move: String, ok: bool, screen_before: String, screen_after: String, info: Dictionary = {}) -> Array[StringName]:
	var out: Array[StringName] = []
	if not ok:
		out.append(&"ui_refuse")
		return out
	if move.begins_with("fw:"):
		if move.begins_with("fw:send"):
			out.append(&"guided_step" if bool(info.get("guided", false)) else &"send_it")
		elif bool(info.get("guided", false)):
			out.append(&"guided_step")
		else:
			out.append(&"card_play")
		var gain: int = int(info.get("wedges_gain", 0))
		if gain > 0:
			out.append(&"wedge_taken")
		elif gain < 0:
			out.append(&"wedge_lost")
		var over: String = String(info.get("fight_over", ""))
		if over == "won":
			out.append(&"fight_won")
		elif over == "lost":
			out.append(&"fight_lost")
		return out
	if screen_before == "raid" and move == "round":
		out.append(&"raid_send")
		out.append(&"raid_fire")
		if bool(info.get("site_lost", false)):
			out.append(&"site_lost")
		return out
	if screen_before == "raid" and screen_after == "after":
		out.append(&"raid_end")
	elif screen_after == "after" and screen_before != "after":
		out.append(&"raid_end")
	elif screen_before in ["reward", "event", "safe", "nreward"]:
		out.append(&"reward_pick")
	elif screen_before == "map" and (move.begins_with("site:") or move.begins_with("advance:") or move.begins_with("station:")):
		out.append(&"map_move")
	return out


## The AudioDirector sfx name of `event` ("" when unmapped).
static func sfx_of(event: StringName) -> String:
	return String(SFX.get(event, ""))


## The music context of session screen `screen` ("" when none).
static func music_of(screen: String) -> String:
	return String(MUSIC.get(screen, ""))


## Plays `event` on `director` (the AudioDirector autoload by default), skipping a repeat inside its MIN_GAP_MS.
static func play(event: StringName, director: Node = null, now_ms: int = -1) -> void:
	var name: String = sfx_of(event)
	if name == "":
		return
	var d: Node = director if director != null else _autoload()
	if d == null:
		return
	var t: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var gap: int = int(MIN_GAP_MS.get(event, 0))
	if gap > 0 and _last_ms.has(event) and t - int(_last_ms[event]) < gap:
		return
	_last_ms[event] = t
	d.call("play_sfx", name)


## Plays every event of `events`.
static func play_all(events: Array, director: Node = null) -> void:
	for e in events:
		play(e, director)


## Switches the music to screen `screen`'s bed.
static func music_for_screen(screen: String, director: Node = null) -> void:
	var ctx: String = music_of(screen)
	var d: Node = director if director != null else _autoload()
	if ctx == "" or d == null:
		return
	d.call("play_music", ctx)
	if d.has_method("prewarm_music"):
		d.call("prewarm_music", MUSIC.values())  # the other pages' too, beside the picture: a page that starts it does not wait for it


## Clears the repeat gaps (tests).
static func reset() -> void:
	_last_ms.clear()


static func _autoload() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("AudioDirector") if tree != null else null
