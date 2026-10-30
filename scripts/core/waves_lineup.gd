class_name WavesLineup
extends RefCounted
## The printed lineup of a fight (GDD 2.1, 2.3, 2.10) and its printed schedules, drawn from a passed-in stream
## (the `combat` stream of RngService; rule 2). Port of the sim's gen_lineup / new (draw order: lineup, Adjuster
## sectors, steps).


## Draws a fight's printed data for `node` (WavesConfigData.NODE_IDS):
## {lineup: Array (per wave an Array of {kind, width, sector}), adjuster_sectors: PackedInt32Array, steps: PackedInt32Array}.
## `waves_fewer` takes that many waves off the lineup (the Genome Core with the Breach Exploit, GDD 11.6; at least one wave stays).
static func generate(node: StringName, rules: WavesRules, stream: RandomNumberGenerator, waves_fewer: int = 0) -> Dictionary:
	var cfg := rules.config
	var row := rules.node_row(node)
	var nw := maxi(1, cfg.normal_waves + row[WavesConfigData.NODE_EXTRA_WAVES] - waves_fewer)
	var lineup: Array = []
	for i in nw:
		lineup.append(_wave(i == nw - 1, row, rules, stream))
	var sched := PackedInt32Array()
	for _i in cfg.adjuster_schedule_length:
		sched.append(stream.randi_range(0, cfg.sectors - 1))
	var steps := PackedInt32Array()
	for _i in cfg.step_schedule_length:
		steps.append(cfg.steps[stream.randi_range(0, cfg.steps.size() - 1)])
	return {"lineup": lineup, "adjuster_sectors": sched, "steps": steps}


## One normal-wave kind, by the units' wave weights (config order).
static func pick_kind(rules: WavesRules, stream: RandomNumberGenerator) -> StringName:
	var tot := 0
	var last := &""
	for u in rules.config.units:
		if u.wave_weight > 0:
			tot += u.wave_weight
			last = u.kind
	var x := stream.randf() * tot
	for u in rules.config.units:
		if u.wave_weight <= 0:
			continue
		if x < u.wave_weight:
			return u.kind
		x -= u.wave_weight
	return last


static func _pick_width(kind: StringName, rules: WavesRules, stream: RandomNumberGenerator) -> int:
	var ws := rules.unit(kind).widths
	return ws[stream.randi_range(0, ws.size() - 1)]


static func _wave(climax: bool, row: PackedInt32Array, rules: WavesRules, stream: RandomNumberGenerator) -> Array:
	var cfg := rules.config
	var n := row[WavesConfigData.NODE_CLIMAX_UNITS] if climax else rules.wave_units()
	var wmax := row[WavesConfigData.NODE_CLIMAX_WIDTH] if climax else rules.wave_width_cap()
	var specs: Array = []      # [kind, width]
	var halo := false
	if climax:
		if stream.randf() * WavesConfigData.PERCENT < row[WavesConfigData.NODE_HALO_PCT]:
			specs = [[cfg.halo_kind, _pick_width(cfg.halo_kind, rules, stream)]]
			n = 1
			halo = true
		else:
			specs.append([cfg.climax_kind, _pick_width(cfg.climax_kind, rules, stream)])
	while specs.size() < n:
		var k := pick_kind(rules, stream)
		specs.append([k, _pick_width(k, rules, stream)])
	while not halo and _width(specs) > wmax:
		# trim the widest unit, the last drawn on a tie; a 1-wide unit is dropped
		var j := 0
		for q in specs.size():
			if specs[q][1] >= specs[j][1]:
				j = q
		if specs[j][1] == 1:
			specs.remove_at(j)
		else:
			specs[j][1] -= 1
	var out: Array = []
	for _try in cfg.lineup_place_tries:
		var free: Array[bool] = []
		free.resize(cfg.sectors)
		free.fill(true)
		out = []
		var ok := true
		for sp in specs:
			var w: int = sp[1]
			var opts := PackedInt32Array()
			for s in cfg.sectors:
				var fit := true
				for i in w:
					if not free[(s + i) % cfg.sectors]:
						fit = false
						break
				if fit:
					opts.append(s)
			if opts.is_empty():
				ok = false
				break
			var s0: int = opts[stream.randi_range(0, opts.size() - 1)]
			for i in w:
				free[(s0 + i) % cfg.sectors] = false
			out.append({"kind": sp[0], "width": w, "sector": s0})
		if ok:
			break
	return out


static func _width(specs: Array) -> int:
	var t := 0
	for sp in specs:
		t += int(sp[1])
	return t
