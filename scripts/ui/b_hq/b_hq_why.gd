class_name BHqWhy
extends RefCounted
## Campaign B screens part 2 (slice S8b): a refused move's reason in words for the HQ workshop, the recruit offers and
## the menu, and the translated-format helper of those screens. The words themselves live in BWords (S8a2: one
## wording for every screen, no duplicate table).


## The reason of a refused result `r` in words ("" when `r` is not a refusal). S8a2: one refusal wording for every
## Campaign B screen, BWords (S8a); this keeps the S8b call sites.
static func text(r: Dictionary) -> String:
	if r.is_empty() or bool(r.get("ok", false)):
		return ""
	if String(r.get("text", "")) != "":
		return String(r["text"])  # the rules' own sentence (a refused save, a card's rule)
	return BWords.why(r)


## `fmt` translated, then filled with `args` (the translated format keeps its %d / %s).
static func tr_fmt(fmt: String, args: Array) -> String:
	return TranslationServer.translate(fmt) % args
