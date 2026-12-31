class_name TalentW2Text
extends RefCounted
## PTT2: the words of a wheel2 sticker (TalentWheel2.row: display_name, text_netrun, text_raid) as the screens show them. Every
## string goes through TextDb.ui with the row's own text as the fallback (the rows are imported content). A view helper: no state.

## The strings key of a talent's content name (BTalentData display_name, the archive / roster book reads it).
const CONTENT_KEY: String = "BTalentData.b_talent_%s.display_name"


## The sticker's name ("" for an id that is no wheel2 sticker). FWB43 (art NF30): a CROSS-TRAINED copy shows its signature's name (the
## copy is told by the half-disc mark of its picto and name tag, and by its rule line "Holds ... at half strength").
static func name_of(id: String) -> String:
	var r: Dictionary = TalentWheel2.row(id)
	var sig: String = TalentWheel2.cross_of(id)
	if sig != "" and not TalentWheel2.row(sig).is_empty():
		return name_of(sig)
	if r.is_empty():
		return id
	# FWB45 (art NF37): one name everywhere = the content name (the archive's BTalentData display_name) when the talent has a content row,
	# else the wheel2 string; the baked wheel tags and tray stickers carry the same words (assets/fw/kit/talent_wheel/content_names.json).
	var ckey: String = CONTENT_KEY % id.to_lower()
	if TextDb.has_message(ckey):
		return TextDb.ui(ckey, id)
	return TextDb.ui("w2.%s.name" % id, String(r.get("display_name", id)))


## The sticker's netrun line ("" when it has none).
static func netrun(id: String) -> String:
	return TextDb.ui("w2.%s.netrun" % id, String(TalentWheel2.row(id).get("text_netrun", "")))


## What the talent does in a raid ("" when nothing).
static func raid(id: String) -> String:
	return (load(RaidBData.CONFIG_PATH) as RaidBData).talent_words(id)


## What it did in the raid before that one (scripts/ui/raid), with weapons and barricades.
static func old_raid(id: String) -> String:
	return TextDb.ui("w2.%s.raid" % id, String(TalentWheel2.row(id).get("text_raid", "")))


## All a page of the campaign says of talent `id`: on a netrun and in a raid. `own`: its content, for one that is not on the wheel.
static func words(id: String, own: Resource) -> String:
	var out: String = text(id)
	return out if out != "" else TextDb.t(own, "text")


## The sticker text: the first line by the page (the netrun line, or the line of the old raid first when `raid_first`: that raid's operative
## page), then the other, each tagged NETRUN / RAID.
static func text(id: String, raid_first: bool = false) -> String:
	var a: String = old_raid(id) if raid_first else netrun(id)
	var b: String = netrun(id) if raid_first else raid(id)
	var ta: String = TranslationServer.translate("RAID") if raid_first else TranslationServer.translate("NETRUN")
	var tb: String = TranslationServer.translate("NETRUN") if raid_first else TranslationServer.translate("RAID")
	var out: PackedStringArray = PackedStringArray()
	if a != "":
		out.append("%s: %s" % [ta, a])
	if b != "" and b != a:
		out.append("%s: %s" % [tb, b])
	return "\n".join(out)
