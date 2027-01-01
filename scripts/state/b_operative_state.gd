class_name BOperativeState
extends RefCounted
## One Campaign B operative (page crew member): id, callsign, class, level, XP, traits, talents, the own deck and
## the per-operative use counters of the rising prices (page `o.use`: rem / up1 / up2 / tr). Slice S5 holds what the
## street reads and writes; S7 adds the raid side (weapon, station).

const USE_REMOVE := "rem"
const USE_UP1 := "up1"
const USE_UP2 := "up2"
const USE_TRANSFORM := "tr"

var id: int = 0
var cs: String = ""
var cls: String = ""
var lv: int = 1
var xp: int = 0
var traits: PackedStringArray = PackedStringArray()
var tal: PackedStringArray = PackedStringArray()
var deck: Array[TakeoverCardState] = []
var use: Dictionary = {}
# ---- slice S7: the raid side of an operative (page rollOp / rollSet / addOp)
## Talent offers waiting (page `o.offers`: a list of offers, each a list of {k, ...}).
var offers: Array = []
var vet: bool = false
## The starter raid weapons (page `o.starters`, weapon ids).
var starters: PackedStringArray = PackedStringArray()
## What the operative carries from its last raid (page aftermath): the cell it ended on (`home`, null = none), the
## stars and mods of its starter weapons (`sst`, `smod`, null until a first raid), the kept drafted weapons
## (`keep`: [{k, st}] under lockerRule 0; v43 lockerRule 1: the weapon locker [{k, st, mod, lk: 1, eq}], eq 1 =
## equipped at the next raid start, 0 = a spare in the inventory; it stays with the operative when restationed).
var home: Variant = null
var sst: Variant = null
var smod: Variant = null
var keep: Array = []
## PTT2a: the talent sticker wheel ({core, seg}, TalentWheel), {} = none (the prototype goldens; city mode gives one at the first raid).
var wheel: Dictionary = {}
## SY28d (page op.holster, wheel2 SECOND HOLSTER): the payload key that always starts in the opening hand; "" = the default (the
## first deck payload by id). Set by the move holster:OPID:KEY.
var holster: String = ""
## FWB14 (G4, designer 2026-12-08: "you pick the card to always be in starting hand"): the card of the operative's four-wedge deck its
## SECOND HOLSTER keeps in the opening hand. "" = not picked: the family signature card. Set by the move fwholster:OPID:KEY; saved.
var fw_holster: String = ""
## FWB16 (G1b): the four-wedge cards its loot offers gave it (card ids, acquisition order); they join the four-wedge fight deck.
var fw_cards: PackedStringArray = PackedStringArray()


## A copy (page `AM.clone(o)` of a roll; the deck is deep-copied).
func copy() -> BOperativeState:
	var o := BOperativeState.new()
	o.id = id
	o.cs = cs
	o.cls = cls
	o.lv = lv
	o.xp = xp
	o.traits = traits.duplicate()
	o.tal = tal.duplicate()
	o.deck = clone_deck(deck)
	o.use = use.duplicate()
	o.offers = offers.duplicate(true)
	o.vet = vet
	o.starters = starters.duplicate()
	o.home = home
	o.sst = (sst as Array).duplicate() if sst is Array else null
	o.smod = (smod as Array).duplicate() if smod is Array else null
	o.keep = keep.duplicate(true)
	o.wheel = wheel.duplicate(true)
	o.holster = holster
	o.fw_holster = fw_holster
	o.fw_cards = fw_cards.duplicate()
	return o


## Page `useOf(o, k)`.
func use_of(k: String) -> int:
	return int(use.get(k, 0))


## Page `bumpUse(o, k)`.
func bump_use(k: String) -> void:
	use[k] = use_of(k) + 1


## The card with id `card_id` in this deck, or null.
func card(card_id: int) -> TakeoverCardState:
	for c in deck:
		if c.id == card_id:
			return c
	return null


func deck_tags() -> Array:
	var out: Array = []
	for c in deck:
		out.append(c.tag())
	return out


## The campaign digest's deck field {n, h}: h = FNV-1a (32 bit) of the card tags joined by ",", lower-case hex
## (golden README "Campaign digest"; replay_golden.js `hashS`).
func deck_hash() -> Dictionary:
	var s: String = ",".join(PackedStringArray(deck_tags()))
	var h: int = 2166136261
	for i in s.length():
		h = (h ^ s.unicode_at(i)) & 0xFFFFFFFF
		h = (h * 16777619) & 0xFFFFFFFF
	return {"n": deck.size(), "h": "%x" % h}


## The fixture / digest form (page `crewOut`).
func digest() -> Dictionary:
	var u: Dictionary = {}
	var ks: Array = use.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		u[k] = use[k]
	var out: Dictionary = {"id": id, "cs": cs, "cls": cls, "lv": lv, "xp": xp, "traits": Array(traits), "tal": Array(tal), "deck": deck_tags(), "use": u}
	if not wheel.is_empty():
		out["wheel"] = wheel.duplicate(true)  # PTT2a: only a wheel operative writes it (the golden digests never hold one)
	if holster != "":
		out["holster"] = holster  # SY28d: only a picked SECOND HOLSTER writes it
	if fw_holster != "":
		out["fw_holster"] = fw_holster  # FWB14: only a picked four-wedge holster card writes it
	if not fw_cards.is_empty():
		out["fw_cards"] = Array(fw_cards)  # FWB16: only an operative that took a four-wedge loot card writes it
	return out


## From the digest form (a deck tag `id:KEY`, `+`, `++`).
static func from_digest(d: Dictionary) -> BOperativeState:
	var o := BOperativeState.new()
	o.id = int(d["id"])
	o.cs = String(d["cs"])
	o.cls = String(d["cls"])
	o.lv = int(d["lv"])
	o.xp = int(d.get("xp", 0))
	o.traits = PackedStringArray(d.get("traits", []))
	o.tal = PackedStringArray(d.get("tal", []))
	o.deck = cards_from_tags(d["deck"])
	if d.get("wheel") is Dictionary:
		o.wheel = (d["wheel"] as Dictionary).duplicate(true)
	o.holster = String(d.get("holster", ""))
	o.fw_holster = String(d.get("fw_holster", ""))
	o.fw_cards = PackedStringArray(d.get("fw_cards", []))
	var u: Dictionary = d.get("use", {})
	for k in u.keys():
		o.use[String(k)] = int(u[k])
	return o


## Cards from digest tags.
static func cards_from_tags(tags: Array) -> Array[TakeoverCardState]:
	var out: Array[TakeoverCardState] = []
	for t in tags:
		var s: String = String(t)
		var i: int = s.find(":")
		var k: String = s.substr(i + 1)
		var up: int = 0
		if k.ends_with("++"):
			up = 2
			k = k.left(k.length() - 2)
		elif k.ends_with("+"):
			up = 1
			k = k.left(k.length() - 1)
		out.append(TakeoverCardState.make(int(s.left(i)), k, up))
	return out


## A deep copy of a deck.
static func clone_deck(d: Array[TakeoverCardState]) -> Array[TakeoverCardState]:
	var out: Array[TakeoverCardState] = []
	for c in d:
		out.append(c.copy())
	return out
