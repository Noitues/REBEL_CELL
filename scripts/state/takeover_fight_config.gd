class_name TakeoverFightConfig
extends RefCounted
## The numbers of one Takeover fight (page `cfg` from `fightCfg` + `startStreetFight`), copied from the
## content and levers at fight start (CLAUDE.md rule 3). Built by TakeoverSetup.fight_config; read-only
## afterwards. Field names are the snake_case of the page fields; nested page objects stay Dictionaries
## keyed by the page's own field names (they are what the `cfg` amounts of the op vocabulary address).

var arch: String = ""
## V58c (lever junkGlitch): 1 = the plan step `gl` (DUMP GLITCH) adds 2 GLITCH (v58-1); 0 = it dumps the next other junk of its plan cycle, else nothing.
var junk_glitch: int = 0
## SY19 (prototype TS-B): the levers tagHooks and chargeState of this fight (1 = tag reads / one CHARGED state; 0 = v59-2). Result-neutral.
var tag_hooks: int = 0
var charge_state: int = 0
## SY25 (prototype FX1, lever tagReads2): 1 = ROOT ACCESS / SNARE read the JAM family of the card's fight tag; 0 = the `disabler` name tag.
var tag_reads2: int = 0
var elite: bool = false
var boss: bool = false
var energy: int = 0
var hand: int = 0
## PTB1 CB28 (designer 2026-11-24): a draw card played mid-turn shuffles the discard into an empty draw pile. False only
## in the golden replays, which freeze the prototype page (it did not reshuffle in the play phase).
var play_reshuffle: bool = true
## Test-only switch: replays of the prototype's recorded campaigns (tests that read the golden move lists) set it, so
## every fight they start keeps the prototype's draw rule (play_reshuffle false). The game never sets it.
static var proto_replay: bool = false:
	set(v):
		proto_replay = v
		TakeoverContent.pin_legacy_levers(v)  # SY12: the golden_port goldens were recorded at gap1129 0 (v56 numbers)
## PRP2 (CB22): every wedge of yours fires once each END TURN (the golden replays keep the old rule: only pointed wedges fire).
var all_act: bool = false
## PRP2: activations of a wedge under a pointer (BPointerConfigData.pointed_acts; 1 in the golden replays).
var pointed_acts: int = 1
var counter: int = 0
## SY17 (V59b, page `cfg.t2Open`): the tier 2 (row 4 fight) counter and TURRET / NODE protocol damage of t2Ctr / t2Pro, which turn 1 does not play (the opening rule).
var t2_open_ctr: int = 0
var t2_open_pro: int = 0
var hp_bonus: int = 0
var flip_hp: int = 0
var start_hp: int = 0
var chain_energy: int = 0
## {turns, hp, arm} or empty (elite soft opening).
var soft: Dictionary = {}
var shield_aoe: int = 0
## Corp protocol numbers: broodMax, broodFrom, turret, node, reach, ice, virus, relay, spawn, broodHp (float),
## broodEvery, spawnDmg, cache, fw.
var pro: Dictionary = {}
var esc_from: int = 0
var esc_arm: int = 0
var esc_hp: int = 0
var esc_arm_max: int = 0
var esc_hp_max: int = 0
var p4: bool = false
var turret_dmg: int = 0
var node_dmg: int = 0
var virus_dmg: int = 0
var ctrl_draw: int = 0
var sap_first_hp: int = 0
var hack_spoof: int = 0
var gun_first: int = 0
var fix_start: int = 0
var syn_delay: int = 0
var syn_mark_cost: int = 0
var syn_chain: int = 0
var syn_block_hp: int = 0
var free_per_turn: int = 0
var guard_refund: int = 0
var esc_flip: int = 0
## {type, hp} or empty: the wheel's retake rule.
var retake: Dictionary = {}
var purge: int = 0
## {longNudge, overMax, overHp, primed}.
var sp: Dictionary = {}
## Implant proto ids in the runner's order (page `cfg.imp`, an insertion-ordered object).
var imps: PackedStringArray = PackedStringArray()
var esc_dmg: int = 0
var esc_dmg_every: int = 0
var esc_dmg_max: int = 0
var esc_cap_turns: int = 0
var esc_dmg_from: int = 0
var hp_per_loss: int = 0
var hp_wipe: int = 0
var card_heal: int = 0
var guard_hits: int = 0
var bulwark: int = 0
var cm_dmg: int = 0
## The wheel's counter rule {k, type?, x?} or empty.
var cnt: Dictionary = {}
var seq_plus: int = 0
var seq_hp: int = 0
var pro_plus: int = 0
var hit_runner: int = 0
var wall_n: int = 0
var seal_n: int = 0
var crush_dmg: int = 0
var wave_b: int = 0
var wave_s: int = 0
var wave_l: int = 0
var rare_on: bool = false
## "" | "crush" | "wave".
var rare: String = ""
var wst_scale: PackedStringArray = PackedStringArray()
var seq_on: bool = false
var sig: bool = false
## Wheel statuses the corp starts with.
var wst: PackedStringArray = PackedStringArray()
var reboot_type: String = ""
var imp_up: PackedStringArray = PackedStringArray()
## Unique costs: runner start statuses {id: n}, health paid per play {card: n}, cost-by-kind {kd, n}.
var start_rs: Dictionary = {}
var play_hp: Dictionary = {}
var cost_kd: Dictionary = {}
## Boss variant letters ("" = none).
var pv: String = ""
## A layout that replaces the wheel's (boss variants c / f), "" = the wheel's own.
var layout_ov: String = ""
## Runner health at fight start and its maximum (the street's run health).
var rhp0: int = 0
var rhp_max: int = 0
## v42 opening rule (page streetCfg: openGuard, openMax, openTries, openHpCap): set on a street fight only
## (`open_set`); the guard runs in TakeoverSetup.new_fight when open_guard is 1.
var open_set: bool = false
var open_guard: int = 0
var open_max: int = 0
var open_tries: int = 0
var open_hp_cap: int = 0
## PCW1 GHOST PROTOCOL: corp wedges that start ours (the one opposite the start first, then clockwise; 0 = none).
var ghost: int = 0
## SY20 (C1 + C3): the build opening bonus tags of the cell doctrines (page `cfg.cellOpen`; each runs that build's implant rider once at the start).
var cell_open: PackedStringArray = PackedStringArray()
## SY21 (C2, page `cfg.talOpen`): the talents' opening tags, run after cell_open (empty at talentBoth 0).
var tal_open: PackedStringArray = PackedStringArray()
## SY28 (G1b, page `cfg.g1`, lever wheel2): the runner's talents as plain numbers (TalentWheel2.net_cfg); {} = none: every talent
## hook of the fight engine (TakeoverG1) is skipped.
var g1: Dictionary = {}
## SY30 (G3, page `cfg.as`, lever assist2): the bench assists of this fight, {list: [{oid, cs, cls, rid}], uses, hit, guard, mend, draw}; {} = none
## (TakeoverAssist reads it). Built by the street when the fight starts.
var assists: Dictionary = {}
## v45 fight plan (fight lever planRule 1; page cfg.planKey): the "wheel:row" key of the plan this fight plays, "" =
## none (planRule 0, a boss variant, a layout override or a key without a plan: the v44 seeded fight).
var plan_key: String = ""
## SY26 (page `cfg.b1`, ENGINE_ORDER W): the AUTOCLAVE spec {held: [sites]} of a boss fight from a boss1 scenario ({} = none,
## and always {} at bossProto 0), and lever boss1Stub (the BLOCK SERVER's own phase effects stay on that wheel).
var b1: Dictionary = {}
var b1_stub: bool = false


## True when the runner has this implant.
func has_imp(id: String) -> bool:
	return imps.has(id)


## The page's cfg object (field names and nesting as on the page; absent optional fields left out), for the
## parity test against the page and for the save.
func to_page_dict() -> Dictionary:
	var imp: Dictionary = {}
	for k in imps:
		imp[k] = true
	var d: Dictionary = {
		"arch": arch, "elite": elite, "boss": boss, "energy": energy, "hand": hand, "counter": counter,
		"hpBonus": hp_bonus, "flipHp": flip_hp, "startHp": start_hp, "chainEnergy": chain_energy,
		"soft": soft.duplicate() if not soft.is_empty() else null, "shieldAoe": shield_aoe, "pro": pro.duplicate(),
		"escFrom": esc_from, "escArm": esc_arm, "escHp": esc_hp, "escArmMax": esc_arm_max, "escHpMax": esc_hp_max,
		"p4": p4, "turretDmg": turret_dmg, "nodeDmg": node_dmg, "virusDmg": virus_dmg, "ctrlDraw": ctrl_draw,
		"sapFirstHp": sap_first_hp, "hackSpoof": hack_spoof, "gunFirst": gun_first, "fixStart": fix_start,
		"synDelay": syn_delay, "synMarkCost": syn_mark_cost, "synChain": syn_chain, "synBlockHp": syn_block_hp,
		"freePerTurn": free_per_turn, "guardRefund": guard_refund, "escFlip": esc_flip,
		"retake": retake.duplicate() if not retake.is_empty() else null, "purge": purge, "sp": sp.duplicate(),
		"imp": imp, "escDmg": esc_dmg, "escDmgEvery": esc_dmg_every, "escDmgMax": esc_dmg_max,
		"escCapTurns": esc_cap_turns, "escDmgFrom": esc_dmg_from, "hpPerLoss": hp_per_loss, "hpWipe": hp_wipe,
		"cardHeal": card_heal, "guardHits": guard_hits, "bulwark": bulwark, "cmDmg": cm_dmg,
		"cnt": cnt.duplicate() if not cnt.is_empty() else null, "seqPlus": seq_plus, "seqHp": seq_hp,
		"proPlus": pro_plus, "hitRunner": hit_runner, "wallN": wall_n, "sealN": seal_n, "crushDmg": crush_dmg,
		"waveB": wave_b, "waveS": wave_s, "waveL": wave_l, "rareOn": rare_on, "rare": rare if rare != "" else null,
		"wstScale": Array(wst_scale), "seqOn": seq_on, "sig": sig, "wst": Array(wst),
		"rebootType": reboot_type if reboot_type != "" else null, "impUp": Array(imp_up), "pv": pv,
		"rhp0": rhp0, "rhpMax": rhp_max,
	}
	if t2_open_ctr != 0 or t2_open_pro != 0:
		d["t2Open"] = {"pro": t2_open_pro, "ctr": t2_open_ctr}
	if not start_rs.is_empty():
		d["startRs"] = start_rs.duplicate()
	if not play_hp.is_empty():
		d["playHp"] = play_hp.duplicate()
	if not cost_kd.is_empty():
		d["costKd"] = cost_kd.duplicate()
	if layout_ov != "":
		d["layoutOv"] = layout_ov
	if plan_key != "":
		d["planKey"] = plan_key
	if not g1.is_empty():
		d["g1"] = g1.duplicate(true)
	if not assists.is_empty():
		d["as"] = assists.duplicate(true)
	if open_set:
		d["openGuard"] = open_guard
		d["openMax"] = open_max
		d["openTries"] = open_tries
		d["openHpCap"] = open_hp_cap
	return d
