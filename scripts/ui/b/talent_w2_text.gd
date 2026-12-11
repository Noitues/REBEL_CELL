class_name TalentW2Text
extends RefCounted
## PTT2: the words of a wheel2 sticker (TalentWheel2.row: display_name, text_netrun, text_raid) as the screens show them. Every
## string goes through TextDb.ui with the row's own text as the fallback (the rows are imported content). A view helper: no state.


## The sticker's name ("" for an id that is no wheel2 sticker). FWB43 (art NF30): a CROSS-TRAINED copy shows its signature's name (the
## copy is told by the half-disc mark of its picto and name tag, and by its rule line "Holds ... at half strength").
static func name_of(id: String) -> String:
	var r: Dictionary = TalentWheel2.row(id)
	var sig: String = TalentWheel2.cross_of(id)
	if sig != "" and not TalentWheel2.row(sig).is_empty():
		return name_of(sig)
	return TextDb.ui("w2.%s.name" % id, String(r.get("display_name", id))) if not r.is_empty() else id


## The sticker's netrun line ("" when it has none).
static func netrun(id: String) -> String:
	return TextDb.ui("w2.%s.netrun" % id, String(TalentWheel2.row(id).get("text_netrun", "")))


## The sticker's raid line ("" when it has none).
static func raid(id: String) -> String:
	return TextDb.ui("w2.%s.raid" % id, String(TalentWheel2.row(id).get("text_raid", "")))


## The sticker text: the first line by the page (the netrun line, or the raid line first when `raid_first`: the raid operative page),
## then the other, each tagged NETRUN / RAID.
static func text(id: String, raid_first: bool = false) -> String:
	var a: String = raid(id) if raid_first else netrun(id)
	var b: String = netrun(id) if raid_first else raid(id)
	var ta: String = TranslationServer.translate("RAID") if raid_first else TranslationServer.translate("NETRUN")
	var tb: String = TranslationServer.translate("NETRUN") if raid_first else TranslationServer.translate("RAID")
	var out: PackedStringArray = PackedStringArray()
	if a != "":
		out.append("%s: %s" % [ta, a])
	if b != "" and b != a:
		out.append("%s: %s" % [tb, b])
	return "\n".join(out)
