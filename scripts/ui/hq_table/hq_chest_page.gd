class_name HqChestPage
extends HqLeavesPage
## The WAR CHEST open on the table of HQ.


func lay() -> void:
	leaves = leaves_of(gs)
	super()


## Its leaves in the campaign `session`; the last is the ARMORY, which the city map's MARKET door opens.
static func leaves_of(session: BCampaignSession) -> Array[HqLeaf]:
	return [HqChestWorkshop.new(), HqChestPieces.new()] if session.old_raid_out else [HqChestWorkshop.new(), HqChestOrder.new(), HqChestArmory.new()]
