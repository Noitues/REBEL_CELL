extends Node
## The last to be called in each picture of `RaidCost`.

var cost: RaidCost


func _process(_delta: float) -> void:
	cost.laid()
