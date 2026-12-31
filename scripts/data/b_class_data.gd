class_name BClassData
extends BTaggedData
## One of the four operative classes (classes.json, plus the class card lists of cards.json `classes`).
## Weapon types and raid roles are plain strings: the raid kit is on hold (RAID HOLD 2026-11-14).

@export var display_name: String = ""
@export var netrun_archetype: String = ""
@export var netrun_starter_cards: PackedStringArray = PackedStringArray()
@export var netrun_passive: String = ""
@export var raid_role_text: String = ""
@export var class_starter_deck: PackedStringArray = PackedStringArray()
@export var class_pool: PackedStringArray = PackedStringArray()
@export var raid_signature_traits: PackedStringArray = PackedStringArray()
@export var takeover_note: String = ""
## Run health at level 1 (plus runHpPerLv per level, a street lever).
@export var run_hp: int = 0
@export var weapon_types: PackedStringArray = PackedStringArray()
@export var raid_lean: String = ""
@export var class_roles: PackedStringArray = PackedStringArray()
## SY24 (C6): the roles a class gains with the raid lever rWeapon6 (SAPPER TRAP, HACKER RATE).
@export var class_roles_c6: PackedStringArray = PackedStringArray()
## cards.json `classes[i].starter`: the starter card ids (must equal class_starter_deck).
@export var starter_cards: PackedStringArray = PackedStringArray()


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template class gate: one class, else NEUTRAL (export key `class`).
@export var tag_class: String = ""
## Template fire patterns: AUTO, HEAVY, RAMP, ALPHA, BUILD, TECH.
@export var fire_pattern: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "class"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if run_hp <= 0:
		errors.append("Class %s: run_hp must be positive." % id)
	if class_starter_deck.is_empty() or class_pool.is_empty():
		errors.append("Class %s: no starter deck or pool." % id)
	if starter_cards != class_starter_deck:
		errors.append("Class %s: starter cards differ from the class starter deck." % id)
	return errors
