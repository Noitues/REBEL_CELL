class_name FwReach
extends RefCounted
## FWB7: who reaches whom in the forecast, for the grease pen (the generator's reachItemsWV2 over FW.preview's events, wv2.js). The
## rules port's events carry no per-hit effects, so SEND IT is replayed here on a copy through the core's own public steps (activate,
## act, the tick; activate mirrored step for step so each action is seen): an action's targets are the ones FwResolver.act looks up as
## it starts (act_targets), its gain on each the block / health that target gained. The replay must end on the forecast's own board (FwResolver.forecast); when it does not, the items come from the board alone
## (FwResolver.info targets, no gains), the generator's events-free path. Reads only: never changes the state it is given.


## The reach items: [{i, o, help, heavy, acts, late, tg: Array[int], gain: {j: int}}] in the order the wedges first act.
static func items(s: FwState, c: FwContent) -> Array:
	var out: Array = _replayed(s, c)
	if out.size() == 1 and out[0] is String:
		return from_board(s, c)
	return out


## The events-free path (wv2.js reachItemsWV2(V, null)): every wedge that acts on others, with its info targets and no gains.
static func from_board(s: FwState, c: FwContent) -> Array:
	var out: Array = []
	for i in s.wedges.size():
		var w: FwWedge = s.wedges[i]
		var inf: FwActInfo = FwResolver.info(s, c, i)
		if w.fl or inf.times <= 0 or int(w.st[FwResolver.JAM]) >= inf.times:
			continue
		var tg: Array[int] = []
		for j: int in FwResolver.act_targets(s, c, i, inf):
			if j != i and not tg.has(j):
				tg.append(j)
		if tg.is_empty():
			continue
		out.append({"i": i, "o": w.o, "help": not inf.ofs, "heavy": inf.pointed and w.o == FwResolver.C, "acts": inf.times, "late": false,
			"tg": tg, "gain": {}})
	return out


## The replay; returns ["mismatch"] when its board is not the forecast's.
static func _replayed(s0: FwState, c: FwContent) -> Array:
	if s0.outcome != "":
		return []
	var want: Array = FwResolver.forecast(s0, c)["board"]
	var s: FwState = s0.copy()
	var by: Dictionary = {}
	var out: Array = []
	var ord: Array[int] = FwResolver.order(s, c)
	s.late = []
	s.queue.clear()
	s.kill_list_used = false
	s.pred_target = FwResolver.pred_target_of(s)
	for o: String in [FwResolver.P, FwResolver.C]:
		s.done = {}
		for w in s.wedges:
			if w.o == o:
				w.blk = w.blk if (o == FwResolver.P and s.powers.has("BULWARK")) else w.kb
				w.kb = 0
				w.res = {}
				w.rf = false
				w.cm = false
				w.mir = false
				w.fu = 0
				w.dr = false
		for i in ord:
			_step(s, c, i, o, false, {}, by, out)
			while not s.queue.is_empty():
				var j: int = s.queue.pop_front()
				var x: FwWedge = s.wedges[j]
				if o == FwResolver.P and x.o == FwResolver.P and x.fl:
					x.fl = false
					_step(s, c, j, FwResolver.P, false, {}, by, out)
		s.queue.clear()
		if s.owned(FwResolver.C) == 0 or s.owned(FwResolver.P) == 0:
			break
	for entry: Dictionary in s.late:
		var w2: FwWedge = s.wedges[int(entry["i"])]
		if w2.o != FwResolver.P or w2.fl or s.owned(FwResolver.C) == 0:
			continue
		if int(w2.st[FwResolver.JAM]) > 0:
			w2.st[FwResolver.JAM] = int(w2.st[FwResolver.JAM]) - 1
		else:
			_step(s, c, int(entry["i"]), FwResolver.P, true, entry, by, out)
	s.late = []
	s.queue.clear()
	s.done = {}
	for j in range(s.wedges.size()):
		var w3: FwWedge = s.wedges[j]
		if int(w3.st[FwResolver.VIRUS]) > 0:
			w3.hp -= int(w3.st[FwResolver.VIRUS]) + FwResolver.ex(c, w3)
			if not (w3.o == FwResolver.C and s.powers.has("INCUBATE")):
				w3.st[FwResolver.VIRUS] = int(w3.st[FwResolver.VIRUS]) - 1
			FwResolver.take(s, c, j)
		if int(w3.st[FwResolver.EXPOSED]) > 0:
			w3.st[FwResolver.EXPOSED] = int(w3.st[FwResolver.EXPOSED]) - 1
	s.queue.clear()
	s.pred_target = FwResolver.NO_TARGET
	FwFight.settle(s)
	if var_to_str(FwFight.board_of(s)) != var_to_str(want):
		return ["mismatch"]
	return out


## One activation (or one late act) folded into the item of key i / iL.
static func _step(s: FwState, c: FwContent, i: int, o: String, late: bool, entry: Dictionary, by: Dictionary, out: Array) -> void:
	var w: FwWedge = s.wedges[i]
	var inf: FwActInfo = entry["info"] if late else FwResolver.info(s, c, i)
	var rec: Array = []
	if late:
		_act(s, c, i, inf, true, int(entry["n"]), rec)
	else:
		_activate(s, c, i, o, rec)
	if rec.is_empty():
		return
	var key: String = str(i) + ("L" if late else "")
	if not by.has(key):
		var it0: Dictionary = {"i": i, "o": o, "help": not inf.ofs, "heavy": inf.pointed and o == FwResolver.C, "acts": 0, "late": late,
			"tg": [] as Array[int], "gain": {}}
		by[key] = it0
		out.append(it0)
	var it: Dictionary = by[key]
	it["acts"] = int(it["acts"]) + rec.size()
	var tg: Array[int] = it["tg"]
	for r: Dictionary in rec:
		for j: int in r["tg"]:
			if j != i and not tg.has(j):
				tg.append(j)
		for j: int in r["gain"]:
			it["gain"][j] = int(it["gain"].get(j, 0)) + int(r["gain"][j])


## FwResolver.activate step for step (ENGINE_ORDER C3), each action through _act so its targets and gains are recorded.
static func _activate(s: FwState, c: FwContent, i: int, o: String, rec: Array) -> void:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[i]
	if w.o != o or w.fl or s.done.has(i):
		return
	s.done[i] = true
	var inf: FwActInfo = FwResolver.info(s, c, i)
	if inf.bomb:
		var kept := PackedStringArray()
		for k in w.b:
			if k != "BOMB":
				kept.append(k)
		kept.append(FwResolver.ARMED)
		w.b = kept
		return
	var acted: bool = false
	var extra: int = 0
	var na: int = 0
	var n: int = 0
	while n < inf.times + extra:
		if w.o != o or w.fl:
			break
		if int(w.st[FwResolver.JAM]) > 0:
			w.st[FwResolver.JAM] = int(w.st[FwResolver.JAM]) - 1
		else:
			var f: int = _act(s, c, i, inf, false, na, rec)
			na += 1
			acted = true
			if inf.follow and f % 10 != 0 and n < inf.times and extra < cfg.follow_max:
				extra += cfg.momentum if (o == FwResolver.P and s.powers.has("MOMENTUM")) else cfg.follow
			if inf.ramp and f >= 10 and extra < cfg.follow_max:
				extra += floori(f / 10.0)
		n += 1
	if acted and w.o == o:
		if inf.delay and o == FwResolver.P:
			s.late.append({"i": i, "info": inf, "n": na})
		if o == FwResolver.P and s.powers.has("RECYCLE") and s.recycle_card == "" and not w.hw:
			for x in w.b:
				if c.cards.has(String(x)):
					s.recycle_card = String(x)
					break
		var kept2 := PackedStringArray()
		if w.hw:
			for k in w.b:
				if k != FwResolver.ARMED:
					kept2.append(k)
		kept2.append_array(w.sto)
		w.b = kept2
		w.sto = PackedStringArray()


## One action: its targets are the ones FwResolver.act looks up as it starts; its gains are the block / health each target gained.
static func _act(s: FwState, c: FwContent, i: int, inf: FwActInfo, late: bool, n: int, rec: Array) -> int:
	var tg: Array[int] = FwResolver.act_targets(s, c, i, inf)
	var before: Array = _sig(s)
	var f: int = FwResolver.act(s, c, i, inf, [], late, n)
	# the targets the action reached: the looked-up ones it changed or that shrugged it off (immune / mirrored), then any other wedge it
	# changed (splash), in slot order
	var hit: Array[int] = []
	for j: int in tg:
		var b1: Dictionary = str_to_var(before[j])
		if before[j] != _wsig(s.wedges[j]) or not (b1["res"] as Dictionary).is_empty() or bool(b1["mir"]):
			hit.append(j)
	for j in s.wedges.size():
		if j != i and not hit.has(j) and before[j] != _wsig(s.wedges[j]):
			hit.append(j)
	tg = hit
	var gain: Dictionary = {}
	for j: int in tg:
		var b0: Dictionary = str_to_var(before[j])
		var x: FwWedge = s.wedges[j]
		if x.o == String(b0["o"]):
			var gv: int = maxi(0, x.blk - int(b0["blk"])) + maxi(0, x.hp - int(b0["hp"]))
			if gv > 0:
				gain[j] = gv
	rec.append({"tg": tg, "gain": gain})
	return f


static func _sig(s: FwState) -> Array:
	var out: Array = []
	for w in s.wedges:
		out.append(_wsig(w))
	return out


static func _wsig(w: FwWedge) -> String:
	return var_to_str({"o": w.o, "t": w.t, "hp": w.hp, "blk": w.blk, "st": w.st, "res": w.res, "b": w.b, "mir": w.mir})
