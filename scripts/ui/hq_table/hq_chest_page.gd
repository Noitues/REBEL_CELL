class_name HqChestPage
extends HqLeavesPage
## The WAR CHEST open on the table of HQ.


func lay() -> void:
	leaves = leaves_of(gs)
	super()


## Its leaves in the campaign `session`; the last is the ARMORY, which the city map's MARKET door opens.
static func leaves_of(session: BCampaignSession) -> Array[HqLeaf]:
	if session.old_raid_out:
		return [HqChestWorkshop.new(), HqChestPieces.new()]
	return [HqChestWorkshop.new(), HqChestOrder.new(), HqChestArmory.new()]
