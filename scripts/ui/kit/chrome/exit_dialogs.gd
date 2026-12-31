class_name ExitDialogs
extends RefCounted
## The three ways out (designer ruling 2026-10-05, GDD 4.5), as the pause menus ask them:
## abandon run and abandon campaign are 4C's AbandonDialog (round 33 `abandon_dialog`:
## `> CONFIRM // ABANDON RUN`, CANNOT UNDO, the costs, yellow CANCEL with the default focus,
## pink BURN IT held 0.8 s on the pad / keyboard); quit is 2D's ConfirmDialog
## (`> CONFIRM // QUIT`, not destructive) with its key hints. Each dialog's numbers are the
## rules' own preview (NetrunSession.abandon_preview, ExitRules.abandon_campaign_preview), so
## what it shows is what a confirm does. View only: the caller wires `confirmed` to RunManager.


## Abandon run, from `p` = RunManager.abandon_run_preview(): the operative lost with what is
## unbanked (Cycles, assets, cards / Firmware / Daemons gained this run, Rank), the death's
## Heat, and the banked Schematics that stay.
static func abandon_run(p: Dictionary) -> AbandonDialog:
	var who := String(p.get("operative", ""))
	var costs: Array = [["Cycles", int(p.get("cycles", 0))], ["Cards added", int(p.get("cards_added", 0))],
		["Firmware", int(p.get("firmware", 0))], ["Daemons", int(p.get("daemons", 0))],
		["Assets", int(p.get("assets", 0))], ["Rank", int(p.get("rank", 0))]]
	var heat := "HEAT  %s   (operative death, tier %d)" % [ContentText.signed(int(p.get("heat", 0))), int(p.get("tier", 1))]
	var kept := "Schematics already banked at a Server Rack stay banked."
	var d := AbandonDialog.new("Abandon the run?", "BURN IT", "ABANDON RUN",
		"%s is lost for good, with everything unbanked:" % who, costs, heat, kept,
		"abandon, lose %s [hold ENTER]" % who, "keep running [ESC]")
	d.name = "AbandonRun"
	d.require_hold()
	return d


## Abandon campaign, from `p` = RunManager.abandon_campaign_preview(): what ends with it (runs,
## living operatives, Schematics, claimed Sites, Heat, ICE); it counts as a lost campaign; the
## profile's stats and achievements stay. `corporation` is the corporation's shown name.
static func abandon_campaign(p: Dictionary, corporation: String) -> AbandonDialog:
	var costs: Array = [["Runs", int(p.get("runs", 0))], ["Operatives", int(p.get("operatives", 0))],
		["Schematics", int(p.get("schematics", 0))], ["Sites", int(p.get("sites", 0))],
		["Heat", int(p.get("heat", 0))], ["ICE", int(p.get("ice", 0))]]
	var d := AbandonDialog.new("Abandon the campaign?", "BURN IT", "ABANDON CAMPAIGN",
		"The campaign against %s ends here, with everything in it:" % corporation, costs,
		"It counts as a lost campaign.", "Your stats and achievements stay.",
		"abandon the campaign [hold ENTER]", "keep fighting [ESC]")
	d.name = "AbandonCampaign"
	d.require_hold()
	return d


## Quit (not destructive): the game saves where it is and the title's CONTINUE picks it up; `in_run` names the netrun in the body.
static func quit(in_run: bool) -> ConfirmDialog:
	var d := NoteConfirm.new("Quit REBEL_CELL?", "SAVE & QUIT", "KEEP GOING",
		"Your %s is saved: CONTINUE on the title picks it up." % ("netrun" if in_run else "campaign"), false)
	d.name = "QuitConfirm"
	return d


## The save failed on the way out: nobody leaves without knowing it (docs/storyboards/transitions/P2_pause_title.md). STAY goes back to the
## menu, whose row tries again.
static func not_saved() -> ConfirmDialog:
	var d := NoteConfirm.new("NOT SAVED. TRY AGAIN", "QUIT ANYWAY", "STAY",
		"The disk refused the save. What you did since the last one is lost if you leave now.", true)
	d.name = "NotSaved"
	return d

