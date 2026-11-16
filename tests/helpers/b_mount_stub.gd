extends Control
## Stand-in for an S8b standalone screen (test_b_screens_flow): the mount contract only.

signal intent(move: String)
signal closed
signal new_campaign(seed: int)

var session: BCampaignSession = null


func setup(s: BCampaignSession) -> void:
	session = s
