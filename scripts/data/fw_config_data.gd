class_name FwConfigData
extends FwContentData
## GENERATED (tools/import_fw). The four-wedge levers (the export's FW.CFG), the wheel, and the export's random generator constants.
## Lives in content/fourwedge/fw_config.tres.

const CONFIG_PATH: String = "res://content/fourwedge/fw_config.tres"

## The elite enemy set (the export's enemies.json `elites`, v23): its own pool, never drawn for a normal fight.
@export var elites: PackedStringArray = PackedStringArray()
## v27: the street-end racks in engine order (rack.json `racks`, enemies of tier RACK; never drawn for a normal or elite fight) and the
## multiplier that seeds their order (`FwRack.order`).
@export var racks: PackedStringArray = PackedStringArray()
@export var rack_mul: int = 0
@export var wedges: int = 12
@export var needles: PackedInt32Array = PackedInt32Array()
@export var type_order: PackedStringArray = PackedStringArray()
@export var energy: int = 0
@export var hand: int = 0
@export var p_hp: int = 0
@export var flip_hp: int = 0
@export var amp: int = 0
@export var mark_bonus: int = 0
@export var st_max: int = 0
@export var enr_max: int = 0
@export var enr_lift: int = 0
@export var fortify: int = 0
@export var follow_max: int = 0
@export var blast_max: int = 0
@export var spike: int = 0
@export var bulkhead: int = 0
@export var integrity: int = 0
@export var int_hp: int = 0
@export var int_block: int = 0
@export var rar_c: int = 0
@export var rar_u: int = 0
@export var rar_r: int = 0
@export var overdraw: int = 0
@export var exec_hp: int = 0
@export var triage: int = 0
## Single-card numbers (v16d levers): PAINT mark, BOOTSTRAP draw, OVERDRIVE / BATTERY energy, HAYWIRE (plain / under a needle), FIRESTORM loss,
## BLACKOUT / COUNTERMEASURE jam, SHORT CIRCUIT / FEEDBACK damage, DEADLINE / AMPLIFIER / HOT / SPOILS / LIFELINE / PROBE / CASCADE / STERILE
## bonuses, FOCUS / FOLLOW-UP / MOMENTUM extra actions, the turn-1 boot jam (plain / under a needle).
@export var paint: int = 0
@export var bootstrap: int = 0
@export var overdrive: int = 0
@export var battery: int = 0
@export var haywire: int = 0
@export var haywire_needle: int = 0
@export var firestorm: int = 0
@export var blackout: int = 0
@export var counter: int = 0
@export var short_circuit: int = 0
@export var feedback: int = 0
@export var deadline: int = 0
@export var amplifier: int = 0
@export var spoils: int = 0
@export var lifeline: int = 0
@export var focus: int = 0
@export var follow: int = 0
@export var momentum: int = 0
@export var hot: int = 0
@export var probe: int = 0
@export var cascade: int = 0
@export var sterile: int = 0
@export var boot_jam: int = 0
@export var boot_jam_needle: int = 0
## Status phase 1 levers (v17): what EXPOSED adds to every damage, what WEAKENED takes off an action, EXPLOIT's bonus per different status on
## the target, SIDE EFFECT's damage per status you apply.
@export var exposed: int = 0
@export var weakened: int = 0
@export var exploit: int = 0
@export var side_effect: int = 0
## The 14 uniques (v21, ENGINE_ORDER section H): the numbers each one's line and cost read.
@export var dead_hand: int = 0
@export var dead_air: int = 0
@export var suite: int = 0
@export var uq_pay: int = 0
@export var first_strike: int = 0
@export var first_strike_cut: int = 0
@export var fragile_hp: int = 0
@export var fragile_turns: int = 0
@export var wildfire: int = 0
@export var corp_hp: int = 0
@export var echo_hp: int = 0
@export var strike_hp: int = 0
@export var harden: int = 0
@export var double_tap_enr: int = 0
@export var nexus_cost: int = 0
@export var brand: int = 0
@export var brand_weak: int = 0
@export var twin_hand: int = 0
## v22 (status phase 2): the THORNS a DEFEND holding the THORNS card gives each ally it guards, per action.
@export var thorns: int = 0
## v26 bench assists: GUNNER damage, SAPPER charge damage, HACKER JAM, FIXER block.
@export var as_gun: int = 0
@export var as_charge: int = 0
@export var as_jam: int = 0
@export var as_block: int = 0
## The export's generator: seeded state = (seed * rng_seed_mul) as int32; each draw adds rng_step. Words of 32 bits.
@export var rng_seed_mul: int = 0
@export var rng_step: int = 0


func kind_name() -> String:
	return "config"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if wedges <= 0 or needles.is_empty():
		errors.append("config: wedges / needles empty.")
	for n in needles:
		if n < 0 or n >= wedges:
			errors.append("config: needle %d outside the wheel." % n)
	if racks.is_empty() or rack_mul <= 0:
		errors.append("config: racks / rack_mul empty.")
	if type_order.size() != 4:
		errors.append("config: type_order needs 4 entries.")
	if rar_c + rar_u + rar_r != 100:
		errors.append("config: rarity percents must sum to 100.")
	if energy <= 0 or hand <= 0 or p_hp <= 0 or st_max <= 0:
		errors.append("config: energy, hand, p_hp and st_max must be above 0.")
	return errors
