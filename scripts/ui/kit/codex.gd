class_name Codex
extends RefCounted
## Plain-text descriptions of game content and rules for inspect tooltips and the codex
## screen (GDD 8.1, 9.5). Reads content only; never changes state.

const SLICE_TYPE_TEXT := {
	RC.SliceType.SHIM: "SHIM: deals damage to whatever sits at each pointer of the target wheel.",
	RC.SliceType.OVERFLOW: "OVERFLOW: deals high damage to whatever sits at each pointer of the target wheel.",
	RC.SliceType.DEFRAG: "BLOCK: gains block. Block is removed at the end of the turn.",
	RC.SliceType.SANDBOX: "SHIELD: gains shield. Shield persists across turns (cap 15).",
	RC.SliceType.DETOUR: "SANDBOX: 1 charge (2 on a Perfect). Each charge negates one incoming hit whole, Pierce too. Charges are removed at the end of the turn.",
	RC.SliceType.TROJAN: "TROJAN: docks a drone on your wheel. It resolves when its slice does and takes hits aimed there.",
	RC.SliceType.HOTFIX: "HOTFIX: restores HP.",
	RC.SliceType.INFECT: "INFECT: applies a status or a drain to your wheel (Dose corrupts, Priority drains RAM, Citation plants a Parasite, Solar Flare overclocks).",
	RC.SliceType.NULL: "NULL: nothing happens, unless a Daemon says otherwise.",
}
const STATUS_TEXT := {
	RC.Status.CORRUPTED: "CORRUPTED: while a needle is on this slice, all your RAM costs double (a cost of 0 stays 0). On an enemy wheel it halves what you pay to manipulate that wheel (rounded up). No damage. Lasts until cleansed.",
	RC.Status.OVERCLOCKED: "OVERCLOCKED: 1.5x output on the slice's next trigger, then it becomes CORRUPTED.",
	RC.Status.ENCRYPTED: "ENCRYPTED: absorbs the next status applied to that slice.",
	RC.Status.OUTPUT_DOWN: "OUTPUT DOWN: the slice resolves at 25% less output per stack. Stacks add up (a Botnet parasite or a Halcyon Citation plants 2: half output). Lasts until cleansed.",
	RC.Status.TIER_DOWN: "TIER DOWN: the slice lands one precision step lower per stack (Perfect to Good to Weak, never below Weak), so Perfect hooks do not fire. Lasts until cleansed.",
}
const TIER_TEXT := {
	RC.PrecisionTier.PERFECT: "PERFECT (offset 0): full output and the class Perfect hook.",
	RC.PrecisionTier.GOOD: "GOOD (offset 1): full output.",
	RC.PrecisionTier.WEAK: "WEAK (offset 2): half output.",
}
## Original slang (GDD 8.1). Never borrowed from existing IP.
const LEXICON := {
	"leash": "A subscription implant. Miss a payment and it bricks.",
	"subbie": "Corporate word for a customer. On the street, an insult.",
	"bricked": "An implant shut off for non-payment.",
	"ghosting": "Running a netrun without leaving traces.",
	"Cycles": "Netrun currency. Unspent Cycles convert to Schematics at 10:1.",
	"Core Schematics": "Campaign currency: nodes, repairs, recruits, Heat scrubs, unlocks.",
	"Heat": "How hard the corporation is looking for you. Thresholds fire raids and complications.",
	"ICE": "Difficulty ladder, 20 cumulative levels.",
	"DISPATCH": "The Cell's handler. Clean system text, always.",
	"Priority": "The fast lane: an enemy slice that bills your RAM for it.",
	"Citation": "Halcyon's fine: a Parasite on one of your slices until you cleanse it.",
	"Solar Flare": "Orbital's gift: your slice runs hot once (1.5x), then corrupts.",
	"Weight": "Heavy freight resists nudges; some slices add resistance as they hit.",
	"Mirror": "A copy of one of your own operatives. You will know it when you meet it.",
	# Plan 2 B-CODEX: the combat words the Codex never defined (PB-PT-003b C3). Drafted from GDD 2.1-2.7, 4.3, 11.1.
	"Nudge": "Moves one ring one tick (Q/E). The first nudge each turn is free, then each costs 1 RAM. Each tick is absorbed by 1 resistance.", # TR
	"Free nudge": "One nudge per turn costs no RAM. It refreshes at the start of every turn. Extra nudges cost 1 RAM each.", # TR
	"Tick": "The smallest division of a wheel: 30 per wheel, 5 per slice. The tick under the pointer decides which slice resolves and how precisely.", # TR
	"RAM": "Combat energy. Gain +4 each turn, max 12. Spent on cards, extra nudges (1 each) and respins (4). Drains stop at 0; there is no RAM debt.", # TR
	"Null": "The empty slice. Landing on it is the only miss, since there is no miss tier. Fault Tolerance, Cold Exit and CORRUPTED react to it.", # TR
	"Resistance": "Enemy ability: absorbs the first R ticks of your nudges and spins. While resistance is above 0, Flip and Respin are blocked entirely.", # TR
	"Blocked": "An action refused or a hit stopped. Flip and Respin are blocked while resistance is above 0. A satellite docked at a pointer takes the attack instead (bodyguard).", # TR
	"Guard": "Block and shield together. Block expires at the start of your next turn; shield persists (cap 15). A docked satellite takes Pointer hits aimed at its host slice.", # TR
	"Heat thresholds": "MINOR every 10, MAJOR at 25/50/75, PURGE at 100. Bands: COOL, NOTICED, FLAGGED, HUNTED, PURGE. Events fire once, on first crossing. Modifiers apply while Heat is at or above the threshold.", # TR
}


## `text` followed by the definition of every status it names that it does not define itself
## (in status order; one pass, so a definition's own mentions add nothing).
static func with_status_defs(text: String) -> String:
	if text == "":
		return text
	var out := text
	for st in STATUS_TEXT:
		var word := String(Palette.STATUS_WORDS.get(st, ""))
		var def: String = STATUS_TEXT[st]
		if word != "" and text.contains(word) and not text.contains(def):
			out += "\n" + def
	return out


## Every codex entry, grouped by section, for the codex screen: {section: [{title, text}]}.
## Every codex entry, grouped by section. With a `profile`, enemies appear only once met
## (no spoilers for bosses and REBEL_CELL); without one (tests, tools) everything shows.
## Parity CODEX-01 (ported from art-m13-final scripts/ui/kit/codex.gd, art pass W8a): an entry
## also names what its glyph is drawn from, so the view needs no lookup of its own: `slice`
## (RC.SliceType), `status` (RC.Status), `tier` (RC.PrecisionTier), `corporation` (a corp id),
## `hub` (a class's hub core id) and `id` (the content id of a card, Firmware, Daemon, ring
## segment, enemy, node, defense asset or threat).
static func entries(lookup: ContentLookup, _profile: ProfileState = null) -> Dictionary:
	var out := {"Slices": [], "Statuses & precision": [], "Corporations": [], "Lexicon": []} # TR
	for id in lookup.ids_of_class(&"CorporationData"):
		var corp := lookup.get_content(id) as CorporationData
		out["Corporations"].append({"title": corp.display_name, "text": corp.description, "corporation": corp.id})
	for t in SLICE_TYPE_TEXT:
		out["Slices"].append({"title": String(Palette.SLICE_NAMES.get(t, "")), "text": SLICE_TYPE_TEXT[t], "slice": t})
	# The status's glyph is the 1C atlas's (the view draws it): the title is its name alone.
	for st in STATUS_TEXT:
		out["Statuses & precision"].append({"title": String(Palette.STATUS_WORDS.get(st, RC.Status.keys()[st])), "text": STATUS_TEXT[st], "status": st})
	for tier in TIER_TEXT:
		out["Statuses & precision"].append({"title": RC.PrecisionTier.keys()[tier], "text": TIER_TEXT[tier], "tier": tier})
	for word in LEXICON:
		out["Lexicon"].append({"title": word, "text": LEXICON[word]})
	# HQ-B (designer ruling Q8): the campaign's story so far (its revealed beats) heads the Codex
	# while a campaign is loaded (it was the HQ's window).
	var beats := story_entries()
	if beats.is_empty():
		return out
	var with_story := {STORY: beats}
	with_story.merge(out)
	return with_story


## Plan 2 B-CODEX: the entries of `all` (Codex.entries) whose title or text contains `query`
## (case-insensitive), as {section, title, text, ...} rows in section then entry order; titles
## matching rank before text-only matches. Empty query returns [].
static func search(all: Dictionary, query: String) -> Array:
	var q := query.strip_edges().to_lower()
	var by_title: Array = []
	var by_text: Array = []
	if q == "":
		return by_title
	for section in all:
		for e in all[section]:
			var row: Dictionary = (e as Dictionary).duplicate()
			row["section"] = section
			if String(row.get("title", "")).to_lower().contains(q):
				by_title.append(row)
			elif String(row.get("text", "")).to_lower().contains(q):
				by_text.append(row)
	by_title.append_array(by_text)
	return by_title


## HQ-B (Q8): the Codex's STORY section's key (a translation key).
const STORY := "Story" # TR


## HQ-B (Q8): the Codex's story entries. G5B: the old campaign's story beats retired with it; none until Campaign B has some.
static func story_entries() -> Array:
	return []
