class_name RestDefault
extends BotWorker
## BOT2: the REST room (BOT1's heuristic): PATCH when HP is under max, else LEAVE.


func screens() -> PackedStringArray:
	return PackedStringArray(["rest"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	var s := RunManager.netrun
	var hurt := s != null and s.run.operative.hp < s.run.operative.max_hp
	return {"id": "patch" if ids.has("patch") and hurt else "leave"}
