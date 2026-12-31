class_name HqChestPage
extends HqLeavesPage
## The WAR CHEST open on the table of HQ.


func lay() -> void:
	leaves = [HqChestWorkshop.new(), HqChestOrder.new(), HqChestArmory.new()]
	super()
