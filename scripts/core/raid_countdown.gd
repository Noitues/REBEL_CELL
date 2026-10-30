class_name RaidCountdown
extends RefCounted
## The Heat gauge's raid countdown (GDD 7.1, 4.4), by the rule the campaign plays. A v1 campaign counts to the next raid
## threshold (HeatRules.next_raid). A v2 tide campaign names the cause of its next raid instead: the STORY raid before
## the first raid ("after this netrun"), then whichever comes first of the Heat-gained cadence (`tide_raid_heat_step`), the
## backstop (`tide_raid_backstop_netruns` netruns since the last raid) and a MAJOR level crossing. Pure; no state changes.

## The kinds of the answer's "kind" (also the strings' keys).
const KIND_STORY := "STORY"
const KIND_HEAT := "HEAT"
const KIND_MAJOR := "MAJOR"
const KIND_BACKSTOP := "BACKSTOP"
const KIND_THRESHOLD := "THRESHOLD"


## The next raid: {"kind", "at": the Heat the gauge's tick stands on, "away": Heat still to gain, "words": the chip's text
## key (translated by the gauge, filled with "args")}; {} when no raid is ahead. `args` are the numbers the words take.
static func describe(campaign: CampaignState, config: CampaignConfigData) -> Dictionary:
	var v1 := HeatRules.next_raid(campaign, config)
	if not campaign.is_v2() or not SolaceTideCampaign.active(campaign):
		if v1.is_empty():
			return {}
		return {"kind": KIND_THRESHOLD, "at": int(v1["at"]), "away": int(v1["away"]), "args": [int(v1["at"]), int(v1["away"])],
			"words": "RAID AT %d · %d AWAY"}
	var st := SolaceTideState.from_block(campaign.corp_theme.solace.tide.block_dict())
	if not campaign.pending_raids.is_empty():
		return {}  # a raid is already queued: the HQ shows it, there is nothing to count to
	if config.story_raid_after_netruns > 0 and SolaceTideCampaign.raids_fought(campaign) == 0:
		var left := maxi(1, config.story_raid_after_netruns - st.netruns_since_raid)
		return {"kind": KIND_STORY, "at": campaign.heat, "away": 0, "args": [] if left == 1 else [left],
			"words": "STORY RAID after this netrun" if left == 1 else "STORY RAID after %d netruns"}
	var heat_left := maxi(0, config.tide_raid_heat_step - st.heat_gained)
	var cadence_at := campaign.heat + heat_left
	var netruns_left := maxi(0, config.tide_raid_backstop_netruns - st.netruns_since_raid)
	# a MAJOR level crossing (the next armed level above the Heat) that lands before the cadence's Heat does
	if not v1.is_empty() and int(v1["at"]) <= cadence_at:
		return {"kind": KIND_MAJOR, "at": int(v1["at"]), "away": int(v1["away"]), "args": [int(v1["at"]), int(v1["away"])],
			"words": "MAJOR RAID AT %d · %d AWAY"}
	if heat_left == 0:
		return {"kind": KIND_HEAT, "at": campaign.heat, "away": 0, "args": [], "words": "RAID after this netrun"}
	if netruns_left <= 1:
		return {"kind": KIND_BACKSTOP, "at": cadence_at, "away": heat_left, "args": [heat_left],
			"words": "RAID in %d Heat, or after this netrun"}
	return {"kind": KIND_HEAT, "at": cadence_at, "away": heat_left, "args": [heat_left, netruns_left],
		"words": "RAID in %d Heat, or in %d netruns"}
