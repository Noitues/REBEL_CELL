extends GutTest
## SY35 (prototype PGA2 Q3, lever implTrig2; ENGINE_ORDER.md section AO): six opening-bonus implants state ONE trigger each: CORTEX (ON_FIRE:
## a wedge's second fire in one turn gives FOCUS, once a fight), PLATED (ON_ASSIST_USED: PLATING), EMITTER (ON_LOSE: SHROUD), THORNCOAT (ON_BLOCKED:
## THORNS up to the cap), DEEPWELL (ON_REWARD: a skipped payload reward banks energy for the next street fight), DOSSIERCHIP (ON_POINTER_LANDS: the
## first pointer on a corp wedge marks it). implTrig2 1 = the triggers, only in a fight whose config says trig2 (a campaign street fight); 0 = the
## old start-of-fight numbers (levers implStart*, deepWell, dossierMarks), which every scenario fight and golden keeps.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const TRIGGERS: Dictionary = {"CORTEX": "ON_FIRE", "PLATED": "ON_ASSIST_USED", "EMITTER": "ON_LOSE", "THORNCOAT": "ON_BLOCKED",
	"DEEPWELL": "ON_REWARD", "DOSSIERCHIP": "ON_POINTER_LANDS"}

var C: TakeoverContent = null
var rows: Dictionary = {}
var first: String = ""


func before_all() -> void:
	C = TakeoverContent.shared()
	rows = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	first = String(keys[0])
	TakeoverResolver.register()


## The first fixture fight with the implants `imps`; `trig2` = the campaign street fight (the triggers live).
func _fight(imps: Array, trig2: bool, trig_en: int = 0) -> TakeoverState:
	var q := TakeoverFightRequest.from_fixture(rows[first])
	q.imps = PackedStringArray(imps)
	q.trig2 = trig2
	q.trig_en = trig_en
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)


func _x(s: TakeoverState) -> TakeoverOpContext:
	var x := TakeoverOpContext.make(s, C)
	x.ev = TakeoverEvent.new()
	return x


func _marks(s: TakeoverState) -> int:
	var n: int = 0
	for k in s.marks.keys():
		n += 1 if int(s.marks[k]) > 0 else 0
	return n


func test_each_of_the_six_implants_states_one_trigger() -> void:
	for k in TRIGGERS.keys():
		assert_not_null(C.implants.get(k, null), "%s exists" % k)
		assert_eq((C.implants[k] as BImplantData).trigger, String(TRIGGERS[k]), "%s: one trigger" % k)
		assert_ne((C.implants[k] as BImplantData).text_old, "", "%s keeps its old text (shown at implTrig2 0)" % k)
		assert_true(TakeoverTrig2.carries(PackedStringArray([k]), C, String(TRIGGERS[k])))


func test_lever_0_keeps_the_old_start_of_fight_numbers() -> void:
	var base: TakeoverState = _fight([], false)
	var f: TakeoverState = _fight(["CORTEX"], false)
	assert_eq(int(f.rs.get("FOCUS", 0)), C.lv("implStartFocus"), "CORTEX: FOCUS at the start")
	assert_gt(C.lv("implStartFocus"), 0)
	assert_eq(int(_fight(["PLATED"], false).rs.get("PLATING", 0)), C.lv("implStartPlating"), "PLATED: PLATING at the start")
	assert_eq(int(_fight(["EMITTER"], false).rs.get("SHROUD", 0)), C.lv("implStartShroud"), "EMITTER: SHROUD at the start")
	assert_eq(int(_fight(["THORNCOAT"], false).rs.get("THORNS", 0)), C.lv("implStartThorns"), "THORNCOAT: THORNS at the start")
	assert_eq(_fight(["DEEPWELL"], false).en - base.en, C.lv("deepWell"), "DEEPWELL: energy at the start")
	assert_eq(_marks(_fight(["DOSSIERCHIP"], false)) - _marks(base), C.lv("dossierMarks"), "DOSSIERCHIP: weakest wedges start marked")


func test_lever_1_starts_clean_and_the_triggers_fire_once_in_the_street_fight() -> void:
	var base: TakeoverState = _fight([], true)
	for k in TRIGGERS.keys():
		var s: TakeoverState = _fight([k], true)
		assert_eq(s.en, base.en, "%s: no start energy" % k)
		assert_eq(_marks(s), _marks(base), "%s: no start marks" % k)
		for st in ["FOCUS", "PLATING", "SHROUD", "THORNS"]:
			assert_eq(int(s.rs.get(st, 0)), int(base.rs.get(st, 0)), "%s: no start %s" % [k, st])
	# CORTEX: the second fire of one wedge in one turn gives FOCUS, once a fight.
	var s1: TakeoverState = _fight(["CORTEX"], true)
	var x1 := _x(s1)
	TakeoverTrig2.on_fire(s1, x1, 1)
	assert_eq(int(s1.rs.get("FOCUS", 0)), 0, "the first fire gives nothing")
	TakeoverTrig2.on_fire(s1, x1, 2)
	assert_eq(int(s1.rs.get("FOCUS", 0)), 0, "another wedge's first fire gives nothing")
	TakeoverTrig2.on_fire(s1, x1, 1)
	assert_eq(int(s1.rs.get("FOCUS", 0)), C.lv("trigFocus"), "the second fire of one wedge: FOCUS")
	TakeoverTrig2.on_fire(s1, x1, 2)
	assert_eq(int(s1.rs.get("FOCUS", 0)), C.lv("trigFocus"), "once a fight")
	# PLATED / EMITTER
	var s2: TakeoverState = _fight(["PLATED", "EMITTER"], true)
	TakeoverTrig2.on_assist(s2, _x(s2))
	assert_eq(int(s2.rs.get("PLATING", 0)), C.lv("trigPlating"), "PLATED: a bench assist gives PLATING")
	TakeoverTrig2.on_lose(s2, _x(s2))
	assert_eq(int(s2.rs.get("SHROUD", 0)), C.lv("trigShroud"), "EMITTER: a lost wedge gives SHROUD")
	# THORNCOAT: each block gives THORNS up to the cap.
	var s3: TakeoverState = _fight(["THORNCOAT"], true)
	for i in C.lv("trigThornsMax") + 3:
		TakeoverTrig2.on_block(s3, _x(s3))
	assert_gte(int(s3.rs.get("THORNS", 0)), C.lv("trigThornsMax"), "THORNCOAT reaches the cap")
	assert_lte(int(s3.rs.get("THORNS", 0)), C.lv("trigThornsMax") + C.lv("trigThorns") - 1, "and stops at it")
	# DOSSIERCHIP: the first pointer on a corp wedge marks it, once.
	var s4: TakeoverState = _fight(["DOSSIERCHIP"], true)
	var i4: int = -1
	for i in s4.segs.size():
		if s4.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
			i4 = i
			break
	TakeoverTrig2.on_pointer_corp(s4, _x(s4), i4)
	assert_eq(_marks(s4) - _marks(base), 1, "the first pointer marks one wedge")
	TakeoverTrig2.on_pointer_corp(s4, _x(s4), i4 + 1)
	assert_eq(_marks(s4) - _marks(base), 1, "only the first")
	# DEEPWELL: the banked energy is added at the fight start.
	assert_eq(_fight(["DEEPWELL"], true, C.lv("trigSkipEn")).en - base.en, C.lv("trigSkipEn"), "DEEPWELL: the banked energy opens the fight")


func test_the_implant_text_follows_the_lever() -> void:
	var d: BImplantData = C.implants["CORTEX"]
	assert_eq(TakeoverTrig2.text_field(d, C.with_levers({"implTrig2": 0})), "text_old", "implTrig2 0 shows the old text")
	assert_eq(TakeoverTrig2.text_field(d, C.with_levers({"implTrig2": 1})), "text", "implTrig2 1 shows the new text")
	assert_eq(TakeoverTrig2.text_field(null, C), "text", "no implant, no old text")


func test_a_scenario_fight_never_sees_a_trigger() -> void:
	var s: TakeoverState = _fight(["CORTEX", "PLATED", "EMITTER", "THORNCOAT", "DOSSIERCHIP"], false)
	var before: Dictionary = s.rs.duplicate()
	var x := _x(s)
	TakeoverTrig2.on_fire(s, x, 1)
	TakeoverTrig2.on_fire(s, x, 1)
	TakeoverTrig2.on_assist(s, x)
	TakeoverTrig2.on_lose(s, x)
	TakeoverTrig2.on_block(s, x)
	assert_eq(s.rs, before, "trig2 off: no trigger runs")
