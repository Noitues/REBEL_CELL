class_name MovesTitle
extends RefCounted
## GA1: the game moves of the title (GameMoves): BREACH (continue the latest campaign), OVERTHROW (a new campaign) and Quit on the
## main page; on the campaign slots page each slot's new / load / delete and BACK; the reading pages (Codex, Stats, Options) go
## BACK. Each calls the title's own intent (the one its verbs and keys call).


static func read(ts: Node) -> Dictionary:
	var page := String(ts.get("panel_name"))
	if ts.get_node_or_null("LoadingOverlay") != null:
		return {"screen": "title", "waiting": "loading the HQ"}
	var out: Array[Dictionary] = []
	match page:
		"main", "":
			var latest := String(ts.get("continue_slot"))
			if latest == "":
				latest = RunManager.latest_slot()
			if latest != "" and not RunManager.slot_summary(latest).is_empty():
				var words := String(ts.call("slot_text", latest, RunManager.slot_summary(latest))).replace("\n", " ")
				out.append(GameMoves.mv("continue", "BREACH: continue the saved campaign (%s)" % words, func(_a: Dictionary) -> String:
					ts.call("load_slot", latest)
					return ""))
			out.append(GameMoves.mv("new_campaign", "OVERTHROW: start a new campaign", func(_a: Dictionary) -> String:
				ts.call("new_campaign")
				return ""))
			out.append(GameMoves.mv("quit", TranslationServer.translate("Quit"), func(_a: Dictionary) -> String:
				ts.call("confirm_quit")
				return ""))
		"slots":
			for slot in GameMoves.const_of(ts, "SLOTS", []):
				var sl := String(slot)
				var summary := RunManager.slot_summary(sl)
				if summary.is_empty():
					out.append(GameMoves.mv("new:%s" % sl, "Slot %s: new campaign" % sl, func(_a: Dictionary) -> String:
						ts.call("new_in_slot", sl)
						return ""))
				else:
					var words := String(ts.call("slot_text", sl, summary)).replace("\n", " ")
					out.append(GameMoves.mv("load:%s" % sl, "Slot %s: load (%s)" % [sl, words], func(_a: Dictionary) -> String:
						ts.call("load_slot", sl)
						return ""))
					out.append(GameMoves.mv("delete:%s" % sl, "Slot %s: delete (asks first)" % sl, func(_a: Dictionary) -> String:
						ts.call("confirm_delete", sl)
						return ""))
			out.append(_back(ts))
		_:
			out.append(_back(ts))
	return {"screen": "title" if page in ["main", ""] else "title_" + page, "moves": out}


static func _back(ts: Node) -> Dictionary:
	return GameMoves.mv("back", TranslationServer.translate("Back"), func(_a: Dictionary) -> String:
		ts.call("show_main")
		return "")
