class_name ArchiveLookup
extends RefCounted
## PHB1 (designer 2026-11-28): the right-click look-up. A view tags the control of a sticker, implant, weapon, trait, operative, enemy
## wedge or raid unit with `tag` (the ARCHIVE's kind and the content id); the HUD dock (BHudBooks) finds the tag under the mouse on a
## right click and opens the ARCHIVE on that entry's page. The tag is a meta on the control: no state, no signal, nothing a rule reads.

const META := &"archive_lookup"
## The kinds are the ARCHIVE's (BDossierScreen.KIND_*); spelled here so a kit piece needs no screen class.
const STICKERS := "stickers"
const IMPLANTS := "implants"
const WEAPONS := "weapons"
const TRAITS := "traits"
const OPERATIVES := "operatives"
const TALENTS := "talents"
const ENEMIES := "enemies"
const UNITS := "units"


## Tags `n` as the entry `id` of `kind`; returns `n`. An empty id tags nothing.
static func tag(n: Control, kind: String, id: String) -> Control:
	if n != null and id != "":
		n.set_meta(META, "%s:%s" % [kind, id])
	return n


## [kind, id] of the nearest tagged control at or above `from`, or [] when there is none.
static func find(from: Node) -> PackedStringArray:
	var n: Node = from
	while n != null:
		if n.has_meta(META):
			var p: PackedStringArray = String(n.get_meta(META)).split(":", true, 1)
			if p.size() == 2:
				return p
		n = n.get_parent()
	return PackedStringArray()
