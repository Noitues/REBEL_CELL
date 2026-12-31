class_name MovesPause
extends RefCounted
## GA1: the game moves of the open pause menu (GameMoves): resume, abandon (the run in a run, the campaign at the HQ), quit to the
## main menu, quit to the desktop. Options and the Codex are reading, not moves.


static func list(pm: PauseMenu) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append(GameMoves.mv("resume", "Resume", func(_a: Dictionary) -> String:
		pm.resumed.emit()
		return ""))
	out.append(GameMoves.mv("quit_to_main", "Quit to Main Menu", func(_a: Dictionary) -> String:
		pm.quit_to_main()
		return ""))
	out.append(GameMoves.mv("quit", "Quit to desktop", func(_a: Dictionary) -> String:
		pm.confirm_quit()
		return ""))
	return out
