class_name BBoss1Scenarios
extends RefCounted
## SY26: the AUTOCLAVE dev scenario group (page DEV scenarios `boss1-<build>-<ok|strong>-h<0|3|5>` and `boss1-designer-deck-h3`),
## read from the prototype's scenario export. Listed only at bossProto 1 (page: hidden at 0, a spec with boss1 refused). Dev only:
## the campaign's HQ fight stays the stub.

const SCENARIOS := "res://tools/proto_web/export/data/scenarios.json"
const GROUP := "boss1"


## The boss1 scenarios {id, name, desc, spec} in file order; [] at bossProto 0 or without the export.
static func list(C: TakeoverContent) -> Array[Dictionary]:
	return list_any() if C.lv("bossProto") > 0 else ([] as Array[Dictionary])


## BV1: the same rows whatever the lever says (the dev menu lists them, then sets bossProto 1 to start one).
static func list_any() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(SCENARIOS):
		return out
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCENARIOS))
	if not d is Dictionary:
		return out
	for sc in (d as Dictionary).get("scenarios", []):
		if String(sc.get("group", "")) == GROUP:
			out.append({"id": String(sc["id"]), "name": String(sc.get("name", "")), "desc": String(sc.get("desc", "")), "spec": sc["spec"]})
	return out


## The AUTOCLAVE spec of a listed scenario for TakeoverFightRequest.b1 ({} when the id is not listed).
static func b1_of(id: String, C: TakeoverContent) -> Dictionary:
	for sc in list(C):
		if sc["id"] == id:
			return TakeoverBoss1.spec_of((sc["spec"] as Dictionary).get("boss1", {}).get("held"), C)
	return {}
