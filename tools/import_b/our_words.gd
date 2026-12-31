extends RefCounted
## The words of the browser build that the game says otherwise: payload is sticker (PTS1), the operative's health is Integrity (PTK1). b_import_lib.gd puts
## them into what it writes.

const FIELDS: Array[String] = ["display_name", "letterhead_name", "description", "text", "text_old", "text_full", "title", "premise", "label", "result_text",
	"warning_text", "phase_line", "event_text", "text_netrun", "text_raid"]
## Exact phrases, in order; barricade and wedge hit points keep HP.
const INTEGRITY_PHRASES: Array = [
	["READOUTS (HP,", "READOUTS (Integrity,"], ["RUN HEALTH", "INTEGRITY"], ["RUN HP", "INTEGRITY"], ["HEALTH FULL", "INTEGRITY FULL"],
	["Health is full.", "Integrity is full."], ["run health", "Integrity"], ["health %d", "Integrity %d"], ["more than %d health", "more than %d Integrity"],
	["HP %d/%d", "Integrity %d/%d"], ["LOST %d HP", "LOST %d Integrity"], ["%s HP", "%s Integrity"], ["%s%% HP", "%s%% Integrity"],
	["patch some HP", "patch some Integrity"], ["the first health you", "the first Integrity you"], ["lose 1 health", "lose 1 Integrity"],
	["next health you", "next Integrity you"],
]


## Puts our words into the text fields of `props`, and of the tables in it.
static func put(props: Dictionary) -> void:
	for f in FIELDS:
		if props.get(f) is String:
			props[f] = integrity_word(sticker_word(props[f]))
	for v: Variant in props.values():
		for t: Variant in (v if v is Array else [v]):
			if t is Dictionary:
				put(t)


## `text` with payload(s) turned into sticker(s), case kept.
static func sticker_word(text: String) -> String:
	var re := RegEx.new()
	re.compile("(?i)\\bpayload(s?)\\b")
	var out: String = ""
	var at: int = 0
	for m in re.search_all(text):
		var w: String = m.get_string()
		var plural: bool = w.to_lower().ends_with("s")
		var base: String = "sticker" + ("s" if plural else "")
		if w == w.to_upper():
			base = base.to_upper()
		elif w[0] == w[0].to_upper():
			base = base.capitalize() if not plural else "Stickers"
		out += text.substr(at, m.get_start() - at) + base
		at = m.get_end()
	return out + text.substr(at)


## `text` with the operative's health named Integrity.
static func integrity_word(text: String) -> String:
	var out: String = text
	for p in INTEGRITY_PHRASES:
		out = out.replace(String(p[0]), String(p[1]))
	return out
