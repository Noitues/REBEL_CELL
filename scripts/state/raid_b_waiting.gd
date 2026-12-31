class_name RaidBWaiting
extends RefCounted
## A raid the campaign brings (`RaidBCampaign.waiting`, `following`): all that `RaidBNext.order` needs of it but the city.

## 0 to 3, the last one.
var kind: int = 0
var hard: bool = false
## It comes on top of those the Heat bar draws (`RaidBAfter.close`).
var is_extra: bool = false
## The campaign as it stands when this raid begins; of one that only follows null: what the raid before leaves is not known yet.
var stand: RaidBStand = null


func _init(of_kind: int, is_hard: bool, from: RaidBStand = null) -> void:
	kind = of_kind
	hard = is_hard
	stand = from
