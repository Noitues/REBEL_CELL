class_name BCardText
extends RefCounted
## A card's rules sentence for the player: the content's keyword tags resolved. `[TAKE|Take]` shows its label, `[NEXT]`
## shows the glossary's short name ("next to yours"), an unknown tag shows its key; no `[`, `|` or `]` is left. Pure.


## Resolves `text` against `glossary` (BTakeoverRulesData.keyword_glossary: key -> [short name, glossary text]).
static func plain(text: String, glossary: Dictionary) -> String:
	var re := RegEx.new()
	re.compile("\\[(\\w+)(?:\\|([^\\]]+))?\\]")
	var out: String = ""
	var at: int = 0
	for m in re.search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var label: String = m.get_string(2)
		if label == "":
			var g: Variant = glossary.get(m.get_string(1), [])
			label = String((g as Array)[0]) if g is Array and (g as Array).size() > 0 else m.get_string(1)
		out += label
	return out + text.substr(at)


const RULES_PATH := "res://content/b/takeover_rules/b_takeover_rules.tres"
static var _glossary: Dictionary = {}


## The keyword glossary of the campaign rules content (loaded once; read only).
static func glossary() -> Dictionary:
	if _glossary.is_empty():
		var r: BTakeoverRulesData = load(RULES_PATH) as BTakeoverRulesData
		if r != null:
			_glossary = r.keyword_glossary
	return _glossary
