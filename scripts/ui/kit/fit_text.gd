class_name FitText
extends RefCounted
## CO2-b2: fits a rules text into a box without an ellipsis and without cutting a word. A text that wraps to more lines
## than the box holds keeps whole sentences only (the first sentence always stays whole, however long); the owner puts the
## full text in the tooltip. Pure: the same (text, font, size, width, lines) give the same string.


## The longest run of whole sentences of `text` that wraps to at most `max_lines` lines of `font` at `px` in `width`
## (at least the first sentence).
static func whole_sentences(text: String, font: Font, px: int, width: float, max_lines: int) -> String:
	var parts: PackedStringArray = _sentences(text)
	var out: String = ""
	for p in parts:
		var tryout: String = p if out == "" else out + " " + p
		if out != "" and lines_of(tryout, font, px, width) > max_lines:
			break
		out = tryout
	return out


## How many lines `text` wraps to in `width`.
static func lines_of(text: String, font: Font, px: int, width: float) -> int:
	var lh: float = maxf(font.get_height(px), 1.0)
	return maxi(1, roundi(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, px).y / lh))


## `text` split after each sentence end (". " or "? " or "! "), the end kept.
static func _sentences(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var cur: String = ""
	var n: int = text.length()
	for i in n:
		var ch: String = text[i]
		cur += ch
		if (ch == "." or ch == "?" or ch == "!") and i + 1 < n and text[i + 1] == " ":
			out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out
