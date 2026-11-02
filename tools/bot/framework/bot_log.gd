class_name BotLog
extends RefCounted
## Bot playtesters (BOT_CONTRACT.md): the per-seed log. Every move the manager takes (the listing's signature, the screen, the
## chosen move, its result), the findings (each with the seed and move index to replay) and the layer's records (decisions,
## outcomes). Same seed + profile = same log (no wall-clock time in it). Plain data, written as JSON. Tool code, not game code.

## Moves kept for a cap-hit finding.
const TAIL := 20

var seed_n: int = 0
var profile: String = ""
## [{i, screen, sig, id, args, ok, changed, reason}]
var moves: Array[Dictionary] = []
## [{kind, seed, move, data}]
var findings: Array[Dictionary] = []
## [{kind, move, data}]
var records: Array[Dictionary] = []


## One move the manager took.
func move(screen: String, sig: String, id: String, args: Dictionary, res: Dictionary) -> void:
	moves.append({"i": moves.size(), "screen": screen, "sig": sig, "id": id, "args": args.duplicate(true),
		"ok": bool(res.get("ok", false)), "changed": bool(res.get("changed", false)), "reason": String(res.get("reason", ""))})


## A finding at move `at`.
func finding(kind: String, data: Dictionary, at: int) -> void:
	findings.append({"kind": kind, "seed": seed_n, "move": at, "data": data.duplicate(true)})


## A record at move `at`.
func record(kind: String, data: Dictionary, at: int) -> void:
	records.append({"kind": kind, "move": at, "data": data.duplicate(true)})


## The last TAIL moves (for a cap-hit finding).
func tail() -> Array[Dictionary]:
	return moves.slice(maxi(0, moves.size() - TAIL))


## The records of `kind`.
func records_of(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in records:
		if String(r["kind"]) == kind:
			out.append(r)
	return out


## The whole log as plain data.
func to_data() -> Dictionary:
	return {"seed": seed_n, "profile": profile, "moves": moves, "findings": findings, "records": records}
