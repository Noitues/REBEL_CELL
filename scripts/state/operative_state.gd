class_name OperativeState
extends RefCounted
## One operative (GDD 5.1): class, current wheel layout (slices + Firmware sockets),
## deck, Daemons, HP and Rank. Content is referenced by id. Lives in the campaign
## roster; a netrun works on a copy that is written back only on completion.

var id: StringName = &""
var name: String = ""
var class_id: StringName = &""
var rank: int = 0
var hp: int = 1
var max_hp: int = 1
var deck: Array[StringName] = []
var slot_slice_ids: Array[StringName] = []
var slot_firmware_ids: Array[StringName] = []
var daemon_ids: Array[StringName] = []
## Rank 3 Inner Ring segment swaps (GDD 6.4): one id per segment slot; &"" keeps the
## class default. Empty until the operative swaps something.
var ring_segment_ids: Array[StringName] = []
var alive: bool = true
## Netruns survived with this operative (informational; Rank is the rule value).
var runs_completed: int = 0
## v2 port S5: the Shifting Waves build (WavesCardData / WavesSliceData kinds). Empty = not yet on Waves; the first
## Waves netrun fills them from the v2 class (NetrunWaves.init_operative). Absent from the dict while empty.
var waves_deck: Array[StringName] = []
var waves_tower: Array[StringName] = []
## v2 port S7 (GDD 5.4): stationed and on post until the next raid closes (no netruns, no recall). Saved only when true.
var on_post: bool = false
## v2 port S7 (GDD 3.3, 5.4): wounded (the post Site fell); sits out the next netrun. Saved only when true.
var wounded: bool = false
## v2 port S7 (GDD 5.3): the rank-up rewards picked, in order (one per rank of config rank_pick_ranks reached):
## CampaignRules.RANK_PICK_* ids. Absent from the dict while empty.
var rank_picks: Array[StringName] = []


static func from_class(class_data: ClassData, p_id: StringName, p_name: String = "") -> OperativeState:
	var o := OperativeState.new()
	o.id = p_id
	o.name = p_name if p_name != "" else String(p_id)
	o.class_id = class_data.id
	o.max_hp = class_data.base_hp
	o.hp = class_data.base_hp
	for c in class_data.starting_deck:
		if c != null:
			o.deck.append(c.id)
	for slot in class_data.starting_wheel.slots:
		o.slot_slice_ids.append(slot.slice.id if slot.slice != null else &"")
		o.slot_firmware_ids.append(slot.firmware.id if slot.firmware != null else &"")
	return o


## Ring id understood by CombatSession ("rank:N") for the highest reward this rank has.
func ring_id(class_data: ClassData) -> StringName:
	var best := 0
	for reward in class_data.rank_rewards:
		if reward != null and reward.inner_ring != null and reward.rank <= rank and reward.rank > best:
			best = reward.rank
	return StringName("rank:%d" % best) if best > 0 else &""


## Hub Core id from the highest rank reward this rank has earned with a hub upgrade
## (GDD 5.3 Rank 2), or empty to use the wheel's own Hub.
func hub_id(class_data: ClassData) -> StringName:
	var best := 0
	var hub: StringName = &""
	for reward in class_data.rank_rewards:
		if reward != null and reward.hub_upgrade != null and reward.rank <= rank and reward.rank > best:
			best = reward.rank
			hub = reward.hub_upgrade.id
	return hub


## Station bonus strength multiplier for this rank (RankRewardData.station_bonus_multiplier).
func station_multiplier(class_data: ClassData) -> float:
	var best := 0
	var mult := 1.0
	for reward in class_data.rank_rewards:
		if reward != null and reward.rank <= rank and reward.rank > best:
			best = reward.rank
			mult = reward.station_bonus_multiplier
	return mult


func has_daemon(daemon_id: StringName) -> bool:
	return daemon_ids.has(daemon_id)


func duplicate_state() -> OperativeState:
	return from_dict(to_dict())


func to_dict() -> Dictionary:
	var out := {
		"id": String(id), "name": name, "class_id": String(class_id), "rank": rank,
		"hp": hp, "max_hp": max_hp,
		"deck": _strings(deck), "slot_slice_ids": _strings(slot_slice_ids),
		"slot_firmware_ids": _strings(slot_firmware_ids), "daemon_ids": _strings(daemon_ids),
		"ring_segment_ids": _strings(ring_segment_ids),
		"alive": alive, "runs_completed": runs_completed,
	}
	if not waves_deck.is_empty() or not waves_tower.is_empty():
		out["waves_deck"] = _strings(waves_deck)
		out["waves_tower"] = _strings(waves_tower)
	if on_post:
		out["on_post"] = true
	if wounded:
		out["wounded"] = true
	if not rank_picks.is_empty():
		out["rank_picks"] = _strings(rank_picks)
	return out


static func from_dict(d: Dictionary) -> OperativeState:
	var o := OperativeState.new()
	o.id = StringName(String(d.get("id", "")))
	o.name = String(d.get("name", ""))
	o.class_id = StringName(String(d.get("class_id", "")))
	o.rank = int(d.get("rank", 0))
	o.hp = int(d.get("hp", 1))
	o.max_hp = int(d.get("max_hp", 1))
	o.deck = _names(d.get("deck", []))
	o.slot_slice_ids = _names(d.get("slot_slice_ids", []))
	o.slot_firmware_ids = _names(d.get("slot_firmware_ids", []))
	o.daemon_ids = _names(d.get("daemon_ids", []))
	o.ring_segment_ids = _names(d.get("ring_segment_ids", []))
	o.alive = bool(d.get("alive", true))
	o.runs_completed = int(d.get("runs_completed", 0))
	o.waves_deck = _names(d.get("waves_deck", []))
	o.waves_tower = _names(d.get("waves_tower", []))
	o.on_post = bool(d.get("on_post", false))
	o.wounded = bool(d.get("wounded", false))
	o.rank_picks = _names(d.get("rank_picks", []))
	return o


static func _strings(names: Array[StringName]) -> Array:
	var out := []
	for n in names:
		out.append(String(n))
	return out


static func _names(strings: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for s in strings:
		out.append(StringName(String(s)))
	return out
