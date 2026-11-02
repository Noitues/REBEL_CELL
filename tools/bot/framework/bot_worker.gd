class_name BotWorker
extends RefCounted
## Bot playtesters (docs/design/bots/BOT_CONTRACT.md): a worker plays ONE decision on one screen kind. Managers never name a
## worker; they ask the profile map (bot_registry.gd) for the workers of a profile and call `choose` with the screen's listing
## (GameMoves.read). A worker reads state to decide and may fork core state for search; it never writes state: it acts only by
## returning one of the listed moves. Tool code, not game code.


## Screen kinds this worker answers (the `screen` field of GameMoves.read).
func screens() -> PackedStringArray:
	return PackedStringArray()


## One move for this screen: {"id": String, "args": Dictionary}, chosen ONLY among `listing.moves`.
## Return {} to defer to the manager (it then picks its fallback and logs a "worker deferred" note).
func choose(_listing: Dictionary, _ctx: BotContext) -> Dictionary:
	return {}


## True when `listing` lists move `id`.
static func listed(listing: Dictionary, id: String) -> bool:
	for m: Dictionary in listing.get("moves", []):
		if String(m["id"]) == id:
			return true
	return false


## The first id with `prefix`, or "".
static func first_id(id_list: Array[String], prefix: String) -> String:
	for id in id_list:
		if id.begins_with(prefix):
			return id
	return ""


## The first non-pause move (the last resort), or {} when only the pause menu is listed.
static func any_move(id_list: Array[String]) -> Dictionary:
	for id in id_list:
		if id != "pause":
			return {"id": id}
	return {}


## The ids of `listing`'s moves, in listing order.
static func ids_of(listing: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in listing.get("moves", []):
		out.append(String(m["id"]))
	return out
