class_name TakeoverCampaign
extends RefCounted
## Tests of the Takeover fight (its view, forecasts, pen marks, view API): a campaign on the Takeover street fight. The shipped
## switch is four-wedge since FWB32, so a test that needs Takeover states it here (RED1).


## A new campaign (same arguments as BCampaignSession.new_campaign) on the Takeover fight.
static func new_campaign(p_seed: int, p_K: TakeoverContent = null, p_RK: RaidContent = null, p_city_maker: Callable = Callable(),
		p_draft_signature: bool = true) -> BCampaignSession:
	return BCampaignSession.new_campaign(p_seed, p_K, p_RK, p_city_maker, p_draft_signature, FwSeamConfigData.FIGHT_TAKEOVER)
