class_name HqChestPage
extends HqLeavesPage
## The WAR CHEST open on the table of HQ.


## The leaf the city map's MARKET door opens.
const ARMORY := 2


func lay() -> void:
	leaves = [HqChestWorkshop.new(), HqChestOrder.new(), HqChestArmory.new()]
	super()
