class_name BPortConfigData
extends Resource
## HQB1: port-only campaign levers (NOT in the prototype export, so not in the generated b_campaign_config). Hand-written;
## the importer never touches it. Read into TakeoverContent.levers through PROTO_IDS like the generated configs.

const PROTO_IDS: Dictionary = {"boss_hq": "bossHq"}

## HQB1 (designer to confirm): 1 = the campaign's corp HQ fight is the AUTOCLAVE boss (the request carries the boss spec with
## `held` = the tier 3 sites the runner holds at that moment; needs the boss1 content); 0 = the HQ fight is the stub, as before.
@export var boss_hq: int = 0
## The HQ boss pool: boss ids (only "boss1", the AUTOCLAVE, exists). One entry = no draw; with more, one is drawn per campaign
## from the stream RngStreams.BOSS_PICK_STREAM at campaign start (TakeoverBoss1.hq_pick), so a later pool slots in by data.
@export var boss_pool: PackedStringArray = PackedStringArray(["boss1"])
