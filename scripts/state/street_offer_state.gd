class_name StreetOfferState
extends RefCounted
## What a street screen offers (page `C.offer`): the reward after a fight (cards, implants, the unique offer, the
## power pick), the lost-runner screen, the MAINFRAME shop, the TERMINAL event.

const K_REWARD := "reward"
const K_LOST := "lost"
const K_SHOP := "shop"
const K_EVENT := "event"

var kind: String = K_REWARD
# reward / lost
var power_pick: bool = false
## SY29 (G2 SUPPLY LINES, page `offer.supply`): the payload page a runner gets before the first node of a netrun.
var supply: bool = false
var for_op: int = 0
var for_cs: String = ""
var for_cls: String = ""
var cards: PackedStringArray = PackedStringArray()
var imps: PackedStringArray = PackedStringArray()
var card_taken: bool = false
var imp_taken: bool = false
var rich: bool = false
var rerolls: int = 0
## SY28 PACK RAT (wheel2, page `offer.packN`): second payload offers left (-1 = the key is absent: no PACK RAT on the runner).
var pack_n: int = -1
## The unique offer {opts, chance, roll, idx, done} or {} (no unique this time).
var uq: Dictionary = {}
var saved: bool = false
## SY34 (page `offer.boss`): the lost-runner screen of a lost campaign boss fight (the runner is lost, the retry raid follows).
var boss: bool = false
## SY32 (C8, page `offer.tbl`): the offer-table context {type, tier} of a payload reward (lever rarity5Rule); a reroll and a second
## PACK RAT offer roll the same row. {} = the old weighted draw.
var tbl: Dictionary = {}
## FWB16 (G1b): a four-wedge fight's reward: {enemy, elite}. The cards are four-wedge card ids rolled from that enemy's loot table (a
## reroll and a second PACK RAT offer roll the same table); taking one adds it to the operative's `fw_cards`. {} = a Takeover offer.
var loot: Dictionary = {}
# shop
var buy: PackedStringArray = PackedStringArray()
var free_used: bool = false
var free_ok: bool = false
var imp_sale: String = ""
var patches: int = 0
## Card ids changed by a transform: [[old key, new key]].
var transformed: Array = []
# event
var imp: String = ""
var ups: Array[int] = []
## SY32 (C8, page `offer.ev` / `offer.evNew`): the event row of this node (lever eventData); `ev_new` = a row other than EV_STASH, played
## through the ev:OPTION[:CARDID] moves (EV_STASH keeps the TERMINAL moves above).
var ev: String = ""
var ev_new: bool = false


## The page's offer object for the digest (only the keys the page's offer of this kind has).
func digest() -> Dictionary:
	match kind:
		K_LOST:
			var ld: Dictionary = {"cards": [], "imps": [], "cardTaken": true, "impTaken": true, "lost": true, "saved": saved}
			if boss:
				ld["boss"] = true
			return ld
		K_SHOP:
			var d: Dictionary = {"mf": true, "buy": Array(buy), "freeUsed": free_used, "freeOk": free_ok, "impSale": imp_sale if imp_sale != "" else null,
				"patches": patches, "free": null}
			if not transformed.is_empty():
				d["transformed"] = transformed.duplicate(true)
			return d
		K_EVENT:
			if ev_new:
				return {"ev": ev, "evNew": true, "street": true}
			var e: Dictionary = {"imp": imp if imp != "" else null, "ups": ups.duplicate(), "street": true}
			if ev != "":
				e["ev"] = ev
			return e
	var r: Dictionary = {"powerPick": power_pick, "forOp": for_op, "forCs": for_cs, "forCls": for_cls, "cards": Array(cards), "imps": Array(imps),
		"cardTaken": card_taken, "impTaken": imp_taken, "rich": rich, "rerolls": rerolls,
		"uq": {"opts": uq["opts"], "chance": uq["chance"], "roll": uq["roll"], "idx": uq["idx"], "done": uq["done"]} if not uq.is_empty() else null}
	if pack_n >= 0:
		r["packN"] = pack_n
	if supply:
		r["supply"] = true
	if not tbl.is_empty():
		r["tbl"] = tbl.duplicate()
	if not loot.is_empty():
		r["loot"] = loot.duplicate()  # FWB16: only a four-wedge fight's reward writes it
	return r
