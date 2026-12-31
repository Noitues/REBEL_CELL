class_name BTaggedData
extends BContentData
## SY18 (prototype TS-A, tag template v1): the base of every content row that carries tags. Data only: no engine rule reads
## these fields yet, the old fields (kd, role, tier, target ...) stay what the port reads. The words come from
## tags.json / hooks.json (BTagVocabData); TagVocab.check_row tests a row against them (tools/validate_content.gd).
## A kind that has no object type (statuses, roles, units ...) leaves `object_type`, `scope` and `family` empty and carries
## only `tag_hook` (and its own tag fields).

## The template object type (CARD, UNIQUE, WEAPON, ...): "" = the row carries no object type.
@export var object_type: String = ""
## NETRUN, RAID, CAMPAIGN or BOTH: "" = none.
@export var scope: String = ""
## Families (GUARD, JAM, ... at most 2); empty = colorless.
@export var family: PackedStringArray = PackedStringArray()
## The row's first effect as template words: {trigger, filters, verb, scaler}. Empty = the row has no ops (the export's null).
@export var tag_hook: Dictionary = {}
