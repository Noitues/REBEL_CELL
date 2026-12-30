class_name EndStage
extends CityViewGround
## Lab: the city view's city with their HQ in it.

var hq: TheirHq
static var _far: CityFar


## The city with their ground free of houses, their HQ on it.
func open_end(campaign: CityLabCampaign) -> void:
	if _far == null:
		_far = CityFar.build(TheirHq.clear_ground(RaidBoardCity.read(CityLabCampaign.CITY)), RaidBoardView.LOOK)
	show_far(_far, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	hq = put_hq()


static func forget() -> void:
	_far = null
