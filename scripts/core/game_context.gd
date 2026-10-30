class_name GameContext
extends RefCounted
## v2 port S10: the read-only context a netrun and the campaign rules run on: the campaign config and the content
## lookup. It replaces the wheel's CombatResolver in that role (the wheel is deleted); it holds no rules and no state.

var config: CampaignConfigData
var lookup: ContentLookup


func _init(p_config: CampaignConfigData, p_lookup: ContentLookup) -> void:
	config = p_config
	lookup = p_lookup

