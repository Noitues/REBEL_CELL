class_name MovesPause
extends RefCounted
## GA1: the game moves of the open pause menu (GameMoves): resume, abandon (the run in a run, the campaign at the HQ), quit to the
## main menu, quit to the desktop. Options and the Codex are reading, not moves.


static func list(pm: PauseMenu) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append(GameMoves.mv("resume", TranslationServer.translate("Resume"), func(_a: Dictionary) -> String:
		pm.resumed.emit()
		return ""))
	if pm.abandon_run_button != null and is_instance_valid(pm.abandon_run_button):
		out.append(GameMoves.mv("abandon_run", TranslationServer.translate("Abandon run"), func(_a: Dictionary) -> String:
			pm.confirm_abandon_run()
			return ""))
	if pm.abandon_campaign_button != null and is_instance_valid(pm.abandon_campaign_button):
		out.append(GameMoves.mv("abandon_campaign", TranslationServer.translate("Abandon campaign"), func(_a: Dictionary) -> String:
			pm.confirm_abandon_campaign()
			return ""))
	out.append(GameMoves.mv("quit_to_main", TranslationServer.translate("Quit to Main Menu"), func(_a: Dictionary) -> String:
		pm.quit_to_main()
		return ""))
	out.append(GameMoves.mv("quit", TranslationServer.translate("Quit to desktop"), func(_a: Dictionary) -> String:
		pm.confirm_quit()
		return ""))
	return out
