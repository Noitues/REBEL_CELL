class_name BossRetry
extends RefCounted
## SY34 (v74 BOSS1b, ENGINE_ORDER AK; lever boss1Camp): the numbers and the wave scaling of the retry raid that follows a lost campaign boss
## fight. Pure: levers in, waves out. The flow (loss, queueing, Heat 100, another attempt) lives in StreetSession.boss_loss,
## BCampaignSession.maybe_raid / begin_retry and BCampaignRaid.after_done.


## Page `retryN(C)`: how many times the retry raid has grown (retryStack 1: once per boss fight lost; 0: never beyond the first).
static func n_of(K: TakeoverContent, losses: int) -> int:
	return maxi(1, losses) if K.lv("retryStack") > 0 else 1


## Page `retryAdd(C)`: the rounds (waves) the retry raid has more than the plain Heat 100 raid.
static func add_of(K: TakeoverContent, losses: int) -> int:
	return K.lv("retryWaveAdd") * n_of(K, losses)


## Page `retryPct(C)`: the percent of its live units every wave of the retry raid has.
static func pct_of(K: TakeoverContent, losses: int) -> int:
	return 100 + (K.lv("retryWavePct") - 100) * n_of(K, losses)


## Page `retryWaves(C, s)`: every wave of the raid state has ceil(live units x pct) live units. The extra units copy the wave's live units in
## unit-letter order (ties: position), cycling, in the same lane; a unit that was cut stays cut and is not counted.
static func scale_waves(s: BRaidState, pct: int) -> void:
	var out: Array = []
	for w in s.d["waves"]:
		var wave: Array = w
		var live: Array[int] = []
		for i in wave.size():
			if not bool(wave[i].get("cut", false)):
				live.append(i)
		var n: int = live.size()
		var m: int = ceili(n * pct / 100.0)
		var o: Array = []
		for x in wave:
			o.append((x as Dictionary).duplicate(true))
		if m > n:
			var ord: Array[int] = live.duplicate()
			ord.sort_custom(func(a: int, b: int) -> bool:
				var ka: String = String(wave[a]["k"])
				var kb: String = String(wave[b]["k"])
				return ka < kb or (ka == kb and a < b))
			for j in m - n:
				var y: Dictionary = (wave[ord[j % ord.size()]] as Dictionary).duplicate(true)
				y["cut"] = false
				o.append(y)
		out.append(o)
	s.d["waves"] = out
