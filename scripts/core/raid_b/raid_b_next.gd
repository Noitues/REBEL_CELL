class_name RaidBNext
extends RefCounted
## The raid that comes next in a campaign: which site it wants, its streets and everything `RaidB.open` needs (`aim`, `orders` and
## `ahead` of `tools/proto_web/joined2/joined.js`). Which kind of raid it is and whether it is HARD, the campaign says.
## Finding the streets can take seconds: the game asks through `RaidBScout`.

var ground: RaidBGround
var search: RaidBSearch
var rules: RaidBGroundData


func _init(on_ground: RaidBGround) -> void:
	ground = on_ground
	search = RaidBSearch.new(ground)
	rules = ground.rules


## The site they want: the one they wanted before while it is ours, else one they have not come for yet, if there is any; our HQ when we hold nothing.
func aim(w: RaidBWorld, stand: RaidBStand) -> int:
	if stand.held.is_empty():
		return w.home
	if stand.held.has(stand.wanted):
		return stand.wanted
	var fresh := PackedInt32Array()
	for d in stand.held:
		if not stand.hit.has(d):
			fresh.append(d)
	return ground.draw_site(w, stand.held, raid_seed(stand, stand.raids), stand.held if fresh.is_empty() else fresh)


## The raid of this `kind` (0 to 3, the last one), or null when no way at all leads to us.
func order(w: RaidBWorld, stand: RaidBStand, kind: int, hard: bool) -> RaidBOrder:
	var last := kind == rules.last_kind
	var o := RaidBOrder.new()
	o.seed_number = raid_seed(stand, kind) + (stand.extra + (stand.late if last else 0)) * rules.turn_seed
	var found := search.find(w, stand.held, stand.open, o.seed_number, aim(w, stand), last, stand.lasting)
	if found == null:
		return null
	o.raid = kind
	o.hard = hard
	o.world = w
	o.held = stand.held
	o.open = found.open
	o.streets = found.streets
	o.lasting = stand.lasting.slice(0, stand.lasting.size() - found.dropped)
	o.standing_blocks = stand.standing_blocks
	o.standing_traps = stand.standing_traps
	o.crew = stand.crew
	o.talents = stand.talents
	o.upgrades = stand.upgrades
	o.locks = stand.locks
	o.hq = stand.hq
	o.more = (rules.wave_evidence_before if stand.as_before else rules.wave_evidence)[kind] + (stand.late * rules.late_evidence if last else 0)
	o.burned = stand.burned
	o.early = stand.early
	o.dealt = rules.pack_cards if stand.pack else 0
	return o


## How the campaign would stand with district `d` won in a netrun: for the raid that run would draw. A lost run changes no ground.
func after_run(w: RaidBWorld, stand: RaidBStand, d: int) -> RaidBStand:
	var s := stand.copy()
	var then := ground.after(w, stand.held, stand.open, d)
	s.held = then[0]
	s.open = then[1]
	return s


## The seed of the raid with this number, or of this kind.
func raid_seed(stand: RaidBStand, number: int) -> int:
	return stand.campaign_seed * rules.raids_seed + number
