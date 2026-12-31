"""StS2 (Spire Codex export) tag census: per tag, how many objects carry / produce it and how many hook on it.
Aggregate counts only. Run: python -I sts_census.py <eng_dir> <api_dir> <out_dir>
"""
import sys, json, os, re, csv, collections

sys.stdout.reconfigure(encoding="utf-8")
D, API, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)
L = lambda f: json.load(open(os.path.join(D, f), encoding="utf-8"))


def clean(s):
    s = s or ""
    s = re.sub(r"\[energy:\d+\]", " energy ", s)
    s = re.sub(r"\[star:\d+\]", " star ", s)
    s = re.sub(r"\[/?[a-z]+\]", "", s)
    return re.sub(r"\s+", " ", s).strip()


cards = L("cards.json")
texts = []  # (kind, id, text)
for c in cards:
    texts.append(("card", c["id"], clean(c["description"]) + " " + clean(c.get("upgrade_description"))))
for k, f in (("relic", "relics.json"), ("power", "powers.json"), ("potion", "potions.json"), ("enchant", "enchantments.json"),
             ("orb", "orbs.json"), ("affliction", "afflictions.json"), ("modifier", "modifiers.json")):
    for x in L(f):
        texts.append((k, x["id"], clean(x.get("description")) + " " + (x.get("applicable_to") or "") + " " + (x.get("card_type") or "")))

# axis value counts (cards) -------------------------------------------------------------
axes = collections.OrderedDict()
for key in ("type", "rarity", "color", "target", "cost"):
    axes["card." + key] = collections.Counter(str(c.get(key)) for c in cards)
axes["card.keywords"] = collections.Counter(k for c in cards for k in (c.get("keywords") or []))
axes["card.tags"] = collections.Counter(k for c in cards for k in (c.get("tags") or []))
axes["card.x_cost"] = collections.Counter(str(bool(c.get("is_x_cost"))) for c in cards)
axes["card.star_cost"] = collections.Counter(str(c.get("star_cost") is not None) for c in cards)
axes["card.spawns_cards (any)"] = collections.Counter(str(bool(c.get("spawns_cards"))) for c in cards)
axes["card.powers_applied (any)"] = collections.Counter(str(bool(c.get("powers_applied"))) for c in cards)
axes["card.upgrade (any)"] = collections.Counter(str(bool(c.get("upgrade"))) for c in cards)
axes["card.multiplayer_only"] = collections.Counter(str(bool(c.get("multiplayer_only"))) for c in cards)
rel = L("relics.json")
axes["relic.rarity"] = collections.Counter(r["rarity_key"] or "None" for r in rel)
axes["relic.pool"] = collections.Counter(r["pool"] for r in rel)
pot = L("potions.json")
axes["potion.rarity"] = collections.Counter(p["rarity"] for p in pot)
axes["potion.pool"] = collections.Counter(p["pool"] for p in pot)
pw = L("powers.json")
axes["power.type"] = collections.Counter(p["type"] for p in pw)
axes["power.stack_type"] = collections.Counter(str(p["stack_type"]) for p in pw)
en = L("enchantments.json")
axes["enchant.card_type"] = collections.Counter(str(e["card_type"]) for e in en)
axes["enchant.applicable_to (restricted)"] = collections.Counter(str(bool(e["applicable_to"])) for e in en)
mods = L("modifiers.json")
axes["modifier.kind"] = collections.Counter(m["kind"] for m in mods)
ev = L("events.json")
axes["event.type"] = collections.Counter(e["type"] for e in ev)
axes["monster.type"] = collections.Counter(m["type"] for m in L("monsters.json"))
axes["encounter.room_type"] = collections.Counter(e["room_type"] for e in L("encounters.json"))
axes["ascension.levels"] = collections.Counter({"levels": len(json.load(open(os.path.join(API, "ascensions.json"), encoding="utf-8")))})
with open(os.path.join(OUT, "sts_axes.csv"), "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["axis", "value", "count"])
    for a, cnt in axes.items():
        for v, n in sorted(cnt.items(), key=lambda kv: -kv[1]):
            w.writerow([a, v, n])

# carriers vs hookers -------------------------------------------------------------------
TAGS = {  # tag -> (carrier predicate over a card, text regex for a hook)
    "type:Attack": (lambda c: c["type"] == "Attack", r"\battacks?\b"),
    "type:Skill": (lambda c: c["type"] == "Skill", r"\bskills?\b"),
    "type:Power": (lambda c: c["type"] == "Power", r"\bpowers?\b"),
    "type:Status": (lambda c: c["type"] == "Status", r"\bstatus(es)?\b"),
    "type:Curse": (lambda c: c["type"] == "Curse", r"\bcurses?\b"),
    "tag:Strike": (lambda c: "Strike" in (c.get("tags") or []), r"\bstrikes?\b"),
    "tag:Defend": (lambda c: "Defend" in (c.get("tags") or []), r"\bdefends?\b"),
    "tag:Shiv": (lambda c: "Shiv" in (c.get("tags") or []) or "SHIV" in (c.get("spawns_cards") or []), r"\bshivs?\b"),
    "tag:Minion/Osty": (lambda c: bool({"Minion", "OstyAttack"} & set(c.get("tags") or [])), r"\b(minion|osty)\b"),
    "tag:Soul": (lambda c: "SOUL" in (c.get("spawns_cards") or []), r"\bsouls?\b"),
    "kw:Exhaust": (lambda c: "Exhaust" in (c.get("keywords") or []), r"\bexhaust"),
    "kw:Ethereal": (lambda c: "Ethereal" in (c.get("keywords") or []), r"\bethereal\b"),
    "kw:Retain": (lambda c: "Retain" in (c.get("keywords") or []), r"\bretain"),
    "kw:Innate": (lambda c: "Innate" in (c.get("keywords") or []), r"\binnate\b"),
    "kw:Sly": (lambda c: "Sly" in (c.get("keywords") or []), r"\bsly\b"),
    "cost:0": (lambda c: c.get("cost") == 0, r"\b(costs? 0|0-cost|cost 0)\b"),
    "cost:X": (lambda c: bool(c.get("is_x_cost")), r"\bX\b"),
    "rarity:Rare": (lambda c: c["rarity"] == "Rare", r"\brare\b"),
    "rarity:Basic": (lambda c: c["rarity"] == "Basic", r"\bbasic\b"),
    "color:colorless": (lambda c: c["color"] == "colorless", r"\bcolorless\b"),
    "upgraded": (lambda c: True, r"\bupgraded\b"),
    "res:Block": (lambda c: c.get("block") is not None, r"\bblock\b"),
    "res:Stars": (lambda c: c.get("star_cost") is not None, r"\bstars?\b"),
    "res:Orbs": (lambda c: bool(re.search(r"channel", c["description"], re.I)), r"\b(orbs?|lightning|frost|dark|plasma|glass)\b"),
}
STATUS = ["Strength", "Dexterity", "Focus", "Vulnerable", "Weak", "Frail", "Poison", "Doom", "Vigor", "Thorns", "Plating", "Artifact"]
for s in STATUS:
    TAGS["status:" + s] = (lambda c, s=s: bool(re.search(r"\b(apply|gain)\b[^.]*\b" + s, clean(c["description"]), re.I)), r"\b" + s + r"\b")
rows = []
for t, (pred, rx) in TAGS.items():
    carry = sum(1 for c in cards if pred(c))
    hook = collections.Counter(k for k, _, tx in texts if re.search(rx, tx) if (t == "cost:X") or re.search(rx, tx, re.I))
    hook = collections.Counter(k for k, _, tx in texts if (re.search(rx, tx) if t == "cost:X" else re.search(rx, tx, re.I)))
    rows.append((t, carry, sum(hook.values()), " ".join(f"{k}:{v}" for k, v in sorted(hook.items()))))
with open(os.path.join(OUT, "sts_tag_census.csv"), "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["tag", "cards_carrying_or_producing", "objects_naming_it", "naming_by_type"])
    w.writerows(rows)
for r in rows:
    print(r)
print("AXES", {a: len(c) for a, c in axes.items()})
