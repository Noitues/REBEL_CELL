class_name LockTake
extends RefCounted
## The lock's moments as numbers (storyboards fight_rest, fight_start_won_lost): what the door, its lamp and the room show `t` seconds
## after a fight is won, lost, or its boss gets to the next phase. Pure: no node, no clock. Numbers: `StreetRouteConfigData.rooms.lock.take`.

## One state: `open` 0..1 of the leaves' way, `lamp`, `crack` (the store's light at the seam), `lime` 0..1 (the room is ours), `run` 0..1 (how far our lime has run out of the ring), `level` of
## the room's light, `drain` 0..1 (what was ours on the ring goes out), `loot` 0..1 (what there is to take has risen), `glass` 0..1
## (needles, papers and hand are in place), `bar` 0..1 (the way of the bar that falls), `red` 0..1.
static func rest(take: Dictionary, red: float = 0.0) -> Dictionary:
	return {"open": 0.0, "lamp": float(take["lamp"]), "crack": float(take["crack"]), "lime": 0.0, "run": 0.0, "level": float(take["rest_level"]), "drain": 0.0, "loot": 0.0,
		"glass": 1.0, "bar": 0.0, "red": red}


## Won: papers off and the room ours in two hard steps, a breath of nothing, the ring breaks at the seam, the store is there.
static func won(take: Dictionary, t: float) -> Dictionary:
	var s := rest(take)
	var lime: Array = take["lime"]
	var part: Array = take["part"]
	s["glass"] = 1.0 - _share(t, 0.0, float(take["hush"]))
	s["lime"] = 0.0 if t <= float(lime[0]) else (0.5 if t < float(lime[1]) else 1.0)
	s["run"] = _share(t, float(take["run"][0]), float(take["run"][1]))
	s["open"] = _away(_share(t, float(part[0]), float(part[1])))
	s["level"] = lerpf(float(take["rest_level"]), float(take["won_level"]), float(s["lime"]))
	s["crack"] = 1.0 if t >= float(lime[0]) else s["crack"]
	s["loot"] = _share(t, float(take["loot"][0]), float(take["loot"][1]))
	return s


## Lost: what was still ours goes out from the top, the lamp too; the door stays shut.
static func lost(take: Dictionary, t: float) -> Dictionary:
	var s := rest(take)
	var k := _share(t, float(take["lost_dark"][0]), float(take["lost_dark"][1]))
	s["glass"] = 1.0 - _share(t, 0.0, float(take["hush"]))
	s["drain"] = k
	var step := 0.0 if k <= 0.0 else (0.5 if k < 0.6 else 1.0)
	s["level"] = lerpf(float(take["rest_level"]), float(take["lost_level"]), step)
	s["lamp"] = float(take["lamp"]) * (1.0 - step)
	s["crack"] = float(take["crack"]) * (1.0 - step)
	return s


## The boss's next phase: the lamp fails, a bar of the lock falls, the light comes back redder (`red` before and after).
static func phase(take: Dictionary, t: float, red_from: float, red_to: float) -> Dictionary:
	var at: Array = take["phase"]
	var s := rest(take, red_from if t < float(at[1]) else red_to)
	s["bar"] = _share(t, float(at[0]), float(at[1])) ** 2.0
	var dark := t >= float(at[0]) and t < float(at[1])
	if dark:
		s["level"] = float(take["phase_level"])
	s["lamp"] = 0.0 if dark else lerpf(0.4, float(take["lamp"]), 0.0 if t < lerpf(float(at[1]), float(at[2]), 0.5) else 1.0)
	return s


static func won_seconds(take: Dictionary) -> float:
	return float(take["loot"][1])


static func lost_seconds(take: Dictionary) -> float:
	return float(take["lost_dark"][1])


static func phase_seconds(take: Dictionary) -> float:
	return float(take["phase"][2])


static func _share(t: float, a: float, b: float) -> float:
	return clampf((t - a) / maxf(b - a, 0.0001), 0.0, 1.0)


## Heavy: it hangs, tears loose, runs into its stop.
static func _away(k: float) -> float:
	return k * k * (3.0 - 2.0 * k) if k < 1.0 else 1.0
