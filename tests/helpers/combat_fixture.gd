class_name CombatFixture
extends RefCounted
## The campaign config for tests that read tuning values. Never modifies loaded content.

const CONFIG_PATH := "res://content/config/campaign_config.tres"


static func config() -> CampaignConfigData:
	return load(CONFIG_PATH)
