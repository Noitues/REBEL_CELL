class_name MouseSeam
extends RefCounted
## One seam of the campaign for the mouse that plays, set up and never played for (docs/TEST_SUITE.md, "The state is set up"): a stored campaign, the numbers
## that decide how it goes on, fights that are won or lost at once, and where it has to come out.

## `from`: a stored campaign (title: none, it begins with a new one). `hq`: health of our HQ. `crew`: so many there are. `evidence`: so much is there to burn in the raid that waits (few is
## won, many is lost, whatever is done in it). `fights`: how each fight ends after its first turn. Then either `ends` (the campaign is over, so or so, and
## a new one can be begun) or `to` (the screen it comes to, after `over`).
const ALL: Dictionary = {
	"first_run": {"from": "title", "fights": "won", "over": "fight", "to": "netrun"},
	"raid_won": {"from": "raid_incoming", "evidence": 8, "over": "brief", "to": "map"},
	"raid_lost": {"from": "raid_incoming", "evidence": 150, "crew": 3, "over": "brief", "to": "map"},
	"raid_left": {"from": "raid_incoming", "evidence": 150, "crew": 3, "over": "brief", "to": "map", "everywhere": true},
	"hq_falls": {"from": "raid_incoming", "evidence": 150, "hq": 1, "ends": "lost"},
	"run_won": {"from": "netrun_boss", "fights": "won", "over": "fight", "to": "map"},
	"run_lost": {"from": "netrun_boss", "fights": "lost", "crew": 3, "over": "fight", "to": "brief"},
	"last_one_lost": {"from": "last_fight", "fights": "lost", "ends": "lost"},
	"last_site": {"from": "hq_ready", "fights": "won", "over": "map", "to": "fight"},
	"campaign_won": {"from": "campaign_boss", "fights": "won", "ends": "won"},
	"boss_lost": {"from": "campaign_boss", "fights": "lost", "crew": 3, "over": "fight", "to": "brief"},
}
## Not a seam: a whole campaign from the title to its last fight, with every fight won and nothing to find in any raid. For the end of a piece of work.
const WHOLE: Dictionary = {"from": "title", "fights": "won", "no_evidence": true, "ends": "won"}
const RULES: RaidBData = preload("res://content/config/raid_b.tres")
const WON := 8  # so little evidence burns whoever plays


## A new campaign with one in the crew, in the first fight after the loss that is forgiven (`BCampaignState.safety_net`).
static func _last_fight() -> BCampaignSession:
	var bot := BCampaignBot.new()
	bot.enable()
	bot.gs = BCampaignSession.new_campaign(1)
	while bot.gs.c.screen != BCampaignState.SCREEN_FIGHT or bot.gs.c.safety_net:
		bot.gs.move(BJumpDriver.DEV_LOSE if bot.gs.c.screen == BCampaignState.SCREEN_FIGHT and not bot.gs.ss.fw.is_over() else bot.next_move(""))
	return bot.gs


## The stored campaign of seam `name` with its numbers in it.
static func campaign(name: String) -> BCampaignSession:
	var seam: Dictionary = ALL[name]
	var gs := BJumpDriver.reach(seam["from"]) if seam["from"] in BJumpDriver.STATES else _last_fight()
	for number: String in ["hq", "crew"]:  # as moves of the campaign: its save is checked by doing all of them again
		if seam.has(number):
			gs.move("dev:%s:%d" % [number, seam[number]])
	if seam.has("evidence"):
		_evidence(gs, seam["evidence"])
	return gs


static func of(name: String) -> Dictionary:
	return WHOLE if name == "whole" else ALL[name]


## Next to nothing is there to burn in any raid of this process.
static func no_evidence() -> void:
	var ground := RaidBFought.ground()
	var rules := ground.rules.duplicate() as RaidBGroundData
	var least := rules.wave_evidence.duplicate()
	for kind in least.size():
		least[kind] = WON - (RULES.last_evidence if kind == rules.last_kind else RULES.evidence[kind])
	rules.wave_evidence = least
	rules.late_evidence = 0
	ground.rules = rules


## The raid that waits has `evidence` to burn: the ground of this process gets a copy of its rules for it, the content stays as it is.
static func _evidence(gs: BCampaignSession, evidence: int) -> void:
	var ground := RaidBFought.ground()
	var now := RaidBCampaign.in_the_city().waiting(gs, ground.rules.last_kind)
	var order := RaidBNext.new(ground).order(RaidBFought.city(), now.stand, now.kind, now.hard)
	RaidBShop.hand_over(now.stand, order)
	var rules := ground.rules.duplicate() as RaidBGroundData
	var more := rules.wave_evidence.duplicate()
	more[now.kind] += evidence - RaidB.open(order, ground, RULES).state.start
	rules.wave_evidence = more
	ground.rules = rules
