class_name FwBossModel
extends RefCounted
## FWB37 (engine v26): what the fight screen shows of the HQ boss and the bench assists, read from the core (FwBoss / FwState) and nothing else:
## the assist buttons (class, uses left, the rule's line, why one cannot go now), the wheel positions an assist may go on, the boss panel
## (phase, barriers, seal length, the quarantine plan, the abilities and whether a held site switched each off) and the marks drawn on the wheel
## (barriers, outlined and sealed wedges, SAPPER charges). Pure reads, no Node. The player's words are the literals below; a test checks they
## are the export's words (data/boss.json), so the English the page wrote and the English on screen are one.

const CLASSES: Array[String] = ["FIXER", "GUNNER", "HACKER", "SAPPER"]
const ABILITIES: Array[String] = ["SECOND", "LONG", "REGROW", "MEND", "DEFUSE"]
const PLAN_ROWS: int = 3
## On an assist's sticker in place of what it does, while it can go nowhere.
const NO_WEDGE := "no wedge for it now"


## The assist buttons of fight `s`: [{cls, left, line, any, why}] for every class the bench brought (empty without a bench).
## `brief` = what it does in a few words (`brief_of`), or that no wedge can take it. `any` = some wedge can take it now; `why` = the refusal key when none can (FwBoss.refusal), "" otherwise.
static func assist_rows(s: FwState, c: FwContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cls in CLASSES:
		if not s.as_left.has(cls):
			continue
		var slots: Array[int] = legal_slots(s, c, cls)
		var why: String = ""
		if slots.is_empty():
			why = FwBoss.refusal(s, c, cls, -1)
			if why == "pick":
				why = "no_wedge"
		out.append({"cls": cls, "left": int(s.as_left[cls]), "line": line_of(cls), "brief": brief_of(cls, c.cfg) if why != "no_wedge" else NO_WEDGE, "any": not slots.is_empty(), "why": why})
	return out


## The slots the benched `cls` may assist now.
static func legal_slots(s: FwState, c: FwContent, cls: String) -> Array[int]:
	var out: Array[int] = []
	for i in range(s.wedges.size()):
		if FwBoss.can_assist(s, c, cls, i):
			out.append(i)
	return out


## The wheel positions of those slots (0 = the top needle, clockwise).
static func legal_positions(s: FwState, c: FwContent, cls: String) -> Array[int]:
	var out: Array[int] = []
	for i in legal_slots(s, c, cls):
		out.append(s.pos(i, c.cfg))
	return out


## The slot at wheel position `pos`, -1 when none.
static func slot_at(s: FwState, c: FwContent, pos: int) -> int:
	for i in range(s.wedges.size()):
		if s.pos(i, c.cfg) == pos:
			return i
	return -1


## The boss panel of fight `s`: {} outside a boss fight, else {title, lines: [String], plan: String, abilities: [{id, name, on, line, site}], phase, bars: [clock numbers], life, mend (0 before phase 2), plan_rows: [[clock numbers]]}.
static func boss_panel(s: FwState, c: FwContent) -> Dictionary:
	if s.bz.is_empty() or c.boss == null:
		return {}
	var b: Dictionary = FwBoss.rules(s, c)
	var z: Dictionary = s.bz
	var off: Dictionary = z["off"]
	var ph: int = int(z["ph"])
	var life: int = int(b["life"][ph - 1]) + (0 if off.has("LONG") else 1)
	var clocks := PackedStringArray()
	for bar in FwBoss.bars(s, c):
		clocks.append(str(12 if bar == 0 else bar))
	var lines: Array[String] = ["BARRIERS AT %s O'CLOCK" % " · ".join(clocks), "A SEAL LASTS %s" % Counted.of(life, "TURN")]
	if ph >= 2:
		lines.append("SEALED CORP WEDGES MEND %d A TURN" % (int(b["mend"]) * (1 if off.has("MEND") else 2)))
	var plan: Array = FwBoss.boss_plan(s, c, PLAN_ROWS)
	var rows := PackedStringArray()
	var plan_clock: Array = []
	var bar_clock: Array[int] = []
	for bar in FwBoss.bars(s, c):
		bar_clock.append(_clock(bar))
	for r in range(plan.size()):
		var at := PackedStringArray()
		var nums: Array[int] = []
		for slot in plan[r]:
			at.append(str(_clock(s.pos(int(slot), c.cfg))))
			nums.append(_clock(s.pos(int(slot), c.cfg)))
		rows.append("%s  %s" % [_plan_label(r), " · ".join(at)])
		plan_clock.append(nums)
	var abil: Array[Dictionary] = []
	var site_of: Dictionary = {}
	for site in (b["sites"] as Dictionary).keys():
		site_of[String((b["sites"] as Dictionary)[site])] = String(site)
	for id in ABILITIES:
		abil.append({"id": id, "name": ability_name(id), "on": not off.has(id), "line": ability_line(id), "site": String(site_of.get(id, ""))})
	# FWB46: the same numbers as numbers, for the boss document (phase, barrier clock numbers, seal length, mend boxes, plan rows).
	return {"title": "PHASE %d OF 3" % ph, "lines": lines, "plan": "\n".join(rows), "abilities": abil,
		"phase": ph, "bars": bar_clock, "life": life, "mend": (int(b["mend"]) * (1 if off.has("MEND") else 2)) if ph >= 2 else 0, "plan_rows": plan_clock}


static func _plan_label(row: int) -> String:
	match row:
		0:
			return "SEALING NOW"
		1:
			return "THEN"
		_:
			return "AFTER"


## A wheel position as the clock number the player reads (0 is 12).
static func _clock(pos: int) -> int:
	return 12 if pos == 0 else pos


## What the overlay draws on the wheel: {bars: [barrier boundary positions], outlined: [wheel positions], sealed: {pos: turns}, charge: {pos: n}}.
static func marks(s: FwState, c: FwContent) -> Dictionary:
	var out: Dictionary = {"bars": [], "outlined": [], "sealed": {}, "charge": {}}
	if not s.bz.is_empty():
		out["bars"] = FwBoss.bars(s, c)
		for slot in s.bz["out"]:
			out["outlined"].append(s.pos(int(slot), c.cfg))
	for i in range(s.wedges.size()):
		var w: FwWedge = s.wedges[i]
		if w.sl > 0:
			out["sealed"][s.pos(i, c.cfg)] = w.sl
		if w.ch > 0:
			out["charge"][s.pos(i, c.cfg)] = w.ch
	return out


## The words of a refusal key (FwBoss.refusal, plus "no_wedge": the class has no wedge it could go on right now).
static func refusal_words(key: String) -> String:
	match key:
		"used":
			return "Already used this fight."
		"guided":
			return "Follow the arrow first."
		"over":
			return "The fight is over."
		"sealed":
			return "That wedge is sealed: nothing can touch it."
		"side_corp":
			return "This assist goes on a corp wedge."
		"side_yours":
			return "This assist goes on a wedge of yours."
		"charged":
			return "That wedge already holds a charge."
		"immune":
			return "That wedge cannot be jammed."
		"no_wedge":
			return "No wedge can take it right now."
		"pick":
			return "Pick a wedge for it."
	return ""


static func ability_name(id: String) -> String:
	match id:
		"SECOND":
			return "SECOND BARRIER"
		"LONG":
			return "LONG SEALS"
		"REGROW":
			return "REGROWTH"
		"MEND":
			return "FAST MENDING"
		"DEFUSE":
			return "DEFUSING BARRIER"
	return id


static func ability_line(id: String) -> String:
	match id:
		"SECOND":
			return "the 9 o'clock barrier is up from the start"
		"LONG":
			return "seals last one turn longer"
		"REGROW":
			return "a cleansed corp wedge regains half its health"
		"MEND":
			return "sealed corp wedges mend twice as fast"
		"DEFUSE":
			return "a wedge that crosses a barrier loses its TIME BOMB, DELAY and charge"
	return ""


static func assist_name(cls: String) -> String:
	match cls:
		"GUNNER":
			return "GUNNER"
		"SAPPER":
			return "SAPPER"
		"HACKER":
			return "HACKER"
		"FIXER":
			return "FIXER"
	return cls


## What `cls` does, in two to four words for their sticker, by the numbers of `cfg`.
static func brief_of(cls: String, cfg: FwConfigData) -> String:
	match cls:
		"GUNNER":
			return "%d damage" % cfg.as_gun
		"SAPPER":
			return "%d damage past block" % cfg.as_charge
		"HACKER":
			return "jams a corp wedge"
		"FIXER":
			return "%d block that stays" % cfg.as_block
	return ""


static func line_of(cls: String) -> String:
	match cls:
		"GUNNER":
			return "4 damage to a corp wedge (block first)"
		"SAPPER":
			return "a charge on a corp wedge: 6 damage when this SEND IT ends (block does not stop it)"
		"HACKER":
			return "JAM 2 on a corp wedge"
		"FIXER":
			return "4 block on a wedge of yours, kept through the corp's turn"
	return ""


## Every literal the export's data words: the checks compare this list with data/boss.json (names, lines, assist lines).
static func data_words() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ABILITIES:
		out.append(ability_name(id))
		out.append(ability_line(id))
	for cls in CLASSES:
		out.append(line_of(cls))
	return out
