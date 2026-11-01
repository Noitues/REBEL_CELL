class_name MovesDialog
extends RefCounted
## GA1: the game moves of an open confirm dialog (GameMoves): its two answers, in the dialog's own words.


## The answers of `d`: yes (`accept`, its sticker's press) and no (`decline`).
static func list(d: ConfirmDialog) -> Array[Dictionary]:
	var q := d.question_words.strip_edges()
	var out: Array[Dictionary] = []
	out.append(GameMoves.mv("yes", "%s: %s" % [q, TranslationServer.translate(d.yes_word)], func(_a: Dictionary) -> String:
		d.accept()
		return ""))
	out.append(GameMoves.mv("no", "%s: %s" % [q, TranslationServer.translate(d.no_word)], func(_a: Dictionary) -> String:
		d.decline()
		return ""))
	return out
