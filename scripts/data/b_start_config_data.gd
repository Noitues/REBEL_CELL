class_name BStartConfigData
extends Resource
## PRS1 (designer 2026-11-24 answers 5C and 6B): the new-campaign start pick, the netrun-complete reward offer and the raid bots.
## Shipped values live in `content/config/b_start_config.tres`. Read-only at runtime. The bot numbers are PLACEHOLDERS: the raid
## balancing session sets them. Only a city-mode campaign (the game) plays these rules; golden / test campaigns keep the page's
## two-class start, the recruit pool on the map and no bots.

## Where the shipped config lives.
const CONFIG_PATH := "res://content/config/b_start_config.tres"

static var _shipped: BStartConfigData = null

## Operative + implant pairs the start offers (each a random operative class paired with a random implant).
@export var start_offer_n: int = 3
## Pairs the player keeps at the start.
@export var start_pick_n: int = 1
## Offers on the netrun-complete reward screen (distinct kinds, drawn from the pools below on the campaign stream).
@export var reward_offer_n: int = 3
## The reward pools in their fixed draw order (op = a recruit, imp = a new implant, impup = an implant upgrade, wpn = a raid
## weapon ordered for the next deploy, upg = a raid / game-wide upgrade of the workshop). Never single stickers.
@export var reward_pools: PackedStringArray = PackedStringArray(["op", "imp", "impup", "wpn", "upg"])
## The workshop upgrades the "upg" pool draws from (ws item ids; "slot" targets a crew member).
@export var reward_upgrades: PackedStringArray = PackedStringArray(["slot", "inv", "depot", "vault", "repair"])
## PRS2: the roster (bench included) a city-mode cell can hold.
@export var roster_cap: int = 6
## PRS2: the most operatives that fight in one raid (the rest sit on the bench).
@export var active_max: int = 4
## PRS2: selling an operative pays `sell_pct` percent of the recruit price plus `sell_per_level` credits for each level above 1.
@export var sell_pct: int = 50
@export var sell_per_level: int = 3
## RAID BOT knob 1: the most bots a raid offers (empty crew places only; 0 = no bots).
@export var bot_count: int = 2
## RAID BOT knob 2: a bot's level (strength).
@export var bot_level: int = 1
## RAID BOT knob 3: the operative class a bot is built on.
@export var bot_class: String = "GUNNER"
## RAID BOT knob 4: the weapons a bot carries (raid weapon ids) and their stars.
@export var bot_weapons: PackedStringArray = PackedStringArray(["PISTOL"])
@export var bot_weapon_star: int = 1
## RAID BOT knob 5: the callsign prefix (a bot is "<prefix>-<n>"; never a crew member).
@export var bot_prefix: String = "BOT"


## The shipped config (loaded once).
static func shipped() -> BStartConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as BStartConfigData
	return _shipped


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if start_offer_n < 1 or start_offer_n > 4:
		errors.append("BStartConfigData: start_offer_n must be 1..4")
	if start_pick_n < 1 or start_pick_n > start_offer_n:
		errors.append("BStartConfigData: start_pick_n must be 1..start_offer_n")
	if reward_offer_n < 1 or reward_offer_n > reward_pools.size():
		errors.append("BStartConfigData: reward_offer_n must be 1..reward_pools.size()")
	if active_max < 1 or roster_cap < active_max:
		errors.append("BStartConfigData: roster_cap must be >= active_max >= 1")
	if sell_pct < 0 or sell_per_level < 0:
		errors.append("BStartConfigData: sell_pct and sell_per_level must be >= 0")
	if bot_count < 0 or bot_count > 4:
		errors.append("BStartConfigData: bot_count must be 0..4")
	if bot_level < 1:
		errors.append("BStartConfigData: bot_level must be >= 1")
	if bot_weapon_star < 1:
		errors.append("BStartConfigData: bot_weapon_star must be >= 1")
	for p in reward_pools:
		if not ["op", "imp", "impup", "wpn", "upg"].has(p):
			errors.append("BStartConfigData: unknown reward pool '%s'" % p)
	return errors
