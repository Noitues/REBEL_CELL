class_name BTakeoverRulesData
extends BContentData
## The Takeover (fight) tables that are not one row per id: strength-table meta, boss phases, crush types,
## segment glossary, card pools, build tables, ref-deck tables. One resource, id b_takeover_rules.
## Numbers that tune fights are levers (BFightConfigData); this holds the structure around them.

## strength_table.json `columns`: column -> meaning.
@export var strength_columns: Dictionary = {}
## strength_table.json `default_row_by_site_tier`: site tier ("1".."4") -> [row for layers 1-3, 4-6, 7+].
@export var default_row_by_site_tier: Dictionary = {}
## strength_table.json `selection_levers`: the lever names that choose the row (checked against the levers).
@export var strength_selection_levers: PackedStringArray = PackedStringArray()
## plans.json `boss_phases`: one Array of plan step ids per boss phase.
@export var boss_phases: Array = []
@export var boss_notes: PackedStringArray = PackedStringArray()
## plans.json `crush_types`: wheel id -> "crush" | "wave" (the SURGE step is "wave" in the data).
@export var crush_types: Dictionary = {}
## plans.json `wave_levers`: the lever names the SURGE step reads (checked against the levers).
@export var wave_lever_names: PackedStringArray = PackedStringArray()
## protocols.json `kw`: keyword -> [short name, glossary text].
@export var keyword_glossary: Dictionary = {}
@export var pointer_levers: PackedStringArray = PackedStringArray()
## cards.json: the ++ rider texts, and the neutral / pool card id lists.
@export var up2_rider_texts: Dictionary = {}
@export var neutral_cards: PackedStringArray = PackedStringArray()
@export var pool_cards: PackedStringArray = PackedStringArray()
## cards.json `key_order` / implants.json `key_order`: the page's key order of every card and implant (the order
## rollPowers, the unique list and rollImps walk; the content files themselves are sorted by id).
@export var card_order: PackedStringArray = PackedStringArray()
@export var implant_order: PackedStringArray = PackedStringArray()
## statuses.json `debuffs` (page DEBUFFS): the runner debuffs in the order a clear of n of them walks (AUTO-DOC,
## FIELD REPAIR clear the first present).
@export var debuff_order: PackedStringArray = PackedStringArray()
## builds.json extras.
@export var build_v18b_neutral: PackedStringArray = PackedStringArray()
@export var build_v18b_imps: PackedStringArray = PackedStringArray()
@export var counter_wheel_keys: PackedStringArray = PackedStringArray()
@export var new_wheel_keys: PackedStringArray = PackedStringArray()
## uniques.json `roll`: field -> the lever name or stream name it reads.
@export var unique_roll_refs: Dictionary = {}
## junk.json `uqJunk`: opaque "$fn:" reference.
@export var unique_junk_ref: String = ""
## ref_decks.json tables: cell -> strength row, boss Heat, bands, growth tables, cells, implant lists, cores.
@export var ref_cell_rows: Dictionary = {}
@export var ref_boss_heat: int = 0
@export var ref_bands: PackedStringArray = PackedStringArray()
@export var ref_cells: PackedStringArray = PackedStringArray()
@export var ref_growth: Dictionary = {}
@export var ref_general_implants: PackedStringArray = PackedStringArray()
@export var ref_neutral_implants: PackedStringArray = PackedStringArray()
@export var ref_cores: Dictionary = {}
## Boss plan variants a-f and sig: id -> {name, every (amt), if (cond, optional), append_step (optional), ops}.
@export var boss_variants: Dictionary = {}
## wheels.json `spins`: the corp pointer spin choices (a pick per turn on the fight spin stream).
@export var corp_spins: PackedInt32Array = PackedInt32Array()
## wheels.json `spin_back`: the second spin of a turn runs the other way by min + a draw in 0 .. max - min.
@export var spin_back_min: int = 0
@export var spin_back_max: int = 0
## Operations of the wheel rows' own rules ({retake: [ops]}): protocols.json wheel_rows.
@export var wheel_row_ops: Dictionary = {}
## v42 opening rule data (sequence_check.json `start_bonus_v44`, page OPEN_START): "wheel:row" -> extra start-segment
## integrity (row "1".."6", "elite" or "boss"); a wheel:row not listed needs none. Read with planRule 0 only (v45: a
## fight plan carries its own start segment).
@export var open_start: Dictionary = {}
## sequence_check.json `rows`: the prototype's opening check with the v45 fight plans (planRule 1), one row per plan
## (wheel x rows 1-6 and e1-e6, the boss), worst case over its start states (plan, wheel, row, cases, max_loss,
## start_segment_broke). The validator re-plays the opening of every row (TakeoverOpening) and compares.
@export var open_check_rows: Array = []
## sequence_check.json `check`: what the opening check walks (classes, states [{name, imps}], rows, boss_variants,
## heats, seeds, seed0, campaign_seed): TakeoverOpening reads it.
@export var open_check: Dictionary = {}
## SY5: the v44 seeded opening check (planRule 0; sequence_check.json `rows_v44` / `check_v44`, port export): one row
## per wheel x row x boss variant over seeds 1..10, and what it walks.
@export var open_check_rows_v44: Array = []
@export var open_check_v44: Dictionary = {}


func kind_name() -> String:
	return "takeover_rules"


## The form of an opening start table: "wheel:row" keys (row 1-6, elite or boss), positive integer bonuses.
static func open_start_errors(t: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in t.keys():
		var parts: PackedStringArray = String(key).split(":")
		var row: String = parts[1] if parts.size() == 2 else ""
		if parts.size() != 2 or parts[0] == "" or not (row in ["elite", "boss"] or (row.is_valid_int() and int(row) >= 1 and int(row) <= 6)):
			errors.append("Takeover rules: opening start key '%s' is not wheel:row." % key)
		var v: Variant = t[key]
		if not (v is int) or int(v) < 1:
			errors.append("Takeover rules: opening start bonus of '%s' is not a positive integer." % key)
	return errors


func validate() -> PackedStringArray:
	var errors := super.validate()
	if strength_columns.is_empty() or default_row_by_site_tier.size() != 4:
		errors.append("Takeover rules: strength meta incomplete.")
	if boss_phases.size() != 3:
		errors.append("Takeover rules: expected 3 boss phases, found %d." % boss_phases.size())
	if corp_spins.is_empty() or spin_back_min < 1 or spin_back_max < spin_back_min:
		errors.append("Takeover rules: corp spin table incomplete.")
	if ref_cells.size() != 5 or ref_bands.size() != 3:
		errors.append("Takeover rules: reference deck cells or bands incomplete.")
	if card_order.is_empty() or implant_order.is_empty():
		errors.append("Takeover rules: card or implant key order missing.")
	if debuff_order.is_empty():
		errors.append("Takeover rules: runner debuff order missing.")
	errors.append_array(open_start_errors(open_start))
	var vocab: BOpVocabularyData = BOpData.shipped_vocabulary()
	if vocab != null:
		for vid in boss_variants.keys():
			var variant: Variant = boss_variants[vid]
			if not variant is Dictionary or not (variant as Dictionary).has("ops"):
				errors.append("Takeover rules: boss variant '%s' has no ops." % vid)
			else:
				errors.append_array(BOpData.validate_ops(variant["ops"], vocab, {}, "Boss variant %s" % vid))
		errors.append_array(BOpData.validate_slots(wheel_row_ops, ["retake"], vocab, {}, "Wheel row ops"))
	return errors
