import json, sys, re, collections, csv, os
d, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
def L(f): return json.load(open(os.path.join(d, f), encoding="utf-8"))
def clean(s):
    s = s or ""
    s = re.sub(r"\[energy:\d+\]", " energy ", s); s = re.sub(r"\[star:\d+\]", " star ", s)
    s = re.sub(r"\[/?[a-z]+\]", "", s)
    return re.sub(r"\s+", " ", s).strip()
objs = []
for c in L("cards.json"): objs.append(("card", c["id"], clean(c["description"]) + " " + clean(c.get("upgrade_description"))))
for r in L("relics.json"): objs.append(("relic", r["id"], clean(r["description"])))
for p in L("powers.json"): objs.append(("power", p["id"], clean(p["description"])))
for p in L("potions.json"): objs.append(("potion", p["id"], clean(p["description"])))
for e in L("enchantments.json"): objs.append(("enchant", e["id"], clean(e["description"]) + " " + (e.get("applicable_to") or "") + " " + (e.get("card_type") or "")))
for o in L("orbs.json"): objs.append(("orb", o["id"], clean(o["description"])))
for a in L("afflictions.json"): objs.append(("affliction", a["id"], clean(a["description"])))
for m in L("modifiers.json"): objs.append(("modifier", m["id"], clean(m["description"])))
for ev in L("events.json"):
    t = " ".join(clean(o.get("description") if isinstance(o, dict) else str(o)) for o in (ev.get("options") or []))
    objs.append(("event", ev["id"], t))
asc = json.load(open(os.path.join(os.path.dirname(d.rstrip("/")), "api", "ascensions.json"), encoding="utf-8"))
for a in asc: objs.append(("ascension", a["id"], clean(a["description"])))

TRIG = [
 ("on_play_card_filtered", r"\b(whenever|when|each time|every time|the first time|after) you play (a|an|\d+|your)\b"),
 ("turn_start", r"\bat the start of (your|each) turn|start of your turn|at the start of each of your turns"),
 ("turn_end", r"\bat the end of (your|each|this)? ?turn|end of your turn|end of each of its turns"),
 ("combat_start", r"\bat the start of (each )?combat|start each combat|start of combat|start the next combat"),
 ("combat_end", r"\bat the end of combat|after combat|end of combat"),
 ("first_n_per_combat", r"\bthe first (time|\d+ times?)|first turn|once per combat"),
 ("every_nth", r"\bevery (\d+|\w+) (times?|cards?|attacks?|skills?|turns?)|every time you play \d+"),
 ("on_draw", r"\bwhenever you draw|when (this card is|you) draw"),
 ("on_exhaust", r"\bwhenever (a card is|you) exhaust"),
 ("on_discard", r"\bwhenever (a card is|you) discard|is discarded|if this card is discarded"),
 ("on_shuffle", r"\bwhenever you shuffle|shuffle your draw pile"),
 ("on_lose_hp", r"\bwhenever you lose hp|when you lose hp|whenever you take damage|unblocked"),
 ("on_gain_block", r"\bwhenever you gain block"),
 ("on_apply_status", r"\bwhenever you apply|card that debuffs|apply a debuff"),
 ("on_kill", r"\b(enemy|monster) dies\b|\bkills?\b|\bfatal\b|\bis killed\b"),
 ("on_enemy_action", r"\bwhenever (an|the) enemy|when attacked|whenever you are attacked|whenever .* attacks you"),
 ("on_pickup", r"\bupon pickup|when you obtain|whenever you (obtain|add) a card"),
 ("on_room", r"\b(rest site|merchant|treasure|elite|boss|unknown room|enter a|shop|campfire)"),
 ("on_potion", r"\bpotion"),
 ("on_upgrade", r"\bupgrade"),
 ("on_resource_threshold", r"\bif you have|while you have|if your hp|if an enemy has|if the enemy"),
 ("on_channel_evoke", r"\bchannel|evoke"),
 ("on_heal", r"\bwhenever you heal|heal"),
 ("on_energy", r"\bwhenever you (spend|gain) energy|unspent energy|if you have unused"),
 ("delayed_timer", r"\bnext turn|in \d+ turns|at the end of \d+ turns"),
]
SCALE = [
 ("per_count", r"\bfor (each|every)\b"),
 ("equal_to", r"\bequal to\b"),
 ("x_cost", r"\bX\b"),
 ("multiply", r"\b(double|triple|twice|times)\b|\d+%"),
 ("permanent_growth", r"\bpermanently|this combat|increase this card"),
 ("stacking", r"\bgain \d+ (strength|dexterity|focus)|stack"),
]
FILT = [
 ("type:Attack", r"\battacks?\b"), ("type:Skill", r"\bskills?\b"), ("type:Power", r"\bpowers?\b"),
 ("type:Status", r"\bstatus(es)?\b"), ("type:Curse", r"\bcurses?\b"),
 ("tag:Strike", r"\bstrikes?\b"), ("tag:Defend", r"\bdefends?\b"), ("tag:Shiv", r"\bshivs?\b"),
 ("tag:Minion/Osty", r"\b(minion|osty)\b"), ("tag:Soul", r"\bsouls?\b"),
 ("kw:Exhaust", r"\bexhaust"), ("kw:Ethereal", r"\bethereal\b"), ("kw:Retain", r"\bretain"), ("kw:Innate", r"\binnate\b"), ("kw:Sly", r"\bsly\b"), ("kw:Replay", r"\breplay\b"),
 ("cost:0/X", r"\b(costs? 0|0-cost|cost 0|x-cost)\b"), ("cost:any", r"\bcosts?\b"),
 ("rarity", r"\b(common|uncommon|rare|basic|ancient|colorless)\b"),
 ("upgraded", r"\bupgraded\b"),
 ("pile:hand", r"\bhand\b"), ("pile:draw", r"\bdraw pile\b"), ("pile:discard", r"\bdiscard pile\b"), ("pile:exhaust", r"\bexhaust pile\b"),
 ("status:debuff", r"\b(debuff|vulnerable|weak|frail|poison|doom|confused)\b"), ("status:buff", r"\b(strength|dexterity|focus|plating|thorns|artifact|intangible|vigor)\b"),
 ("resource:block", r"\bblock\b"), ("resource:energy", r"\benergy\b"), ("resource:hp", r"\b(hp|max hp)\b"), ("resource:gold", r"\bgold\b"), ("resource:star", r"\bstars?\b"),
 ("orb", r"\b(orb|lightning|frost|dark|plasma|glass)\b"),
 ("target:all", r"\ball enemies|ALL enemies\b"), ("target:random", r"\brandom enemy\b"),
]
rows = []
trig_c, scale_c, filt_c = collections.Counter(), collections.Counter(), collections.Counter()
by_type = collections.defaultdict(collections.Counter)
pair_c = collections.Counter()
for kind, oid, text in objs:
    t = text
    trigs = [n for n, p in TRIG if re.search(p, t, re.I)]
    scales = [n for n, p in SCALE if re.search(p, t)]  # case-sensitive for X
    scales = [n for n, p in SCALE if (re.search(p, t) if n == "x_cost" else re.search(p, t, re.I))]
    filts = [n for n, p in FILT if re.search(p, t, re.I)]
    for x in trigs: trig_c[x] += 1; by_type[kind]["T:" + x] += 1
    for x in scales: scale_c[x] += 1; by_type[kind]["S:" + x] += 1
    for x in filts: filt_c[x] += 1; by_type[kind]["F:" + x] += 1
    for a in trigs:
        for b in filts: pair_c[(a, b)] += 1
    for a in scales:
        for b in filts: pair_c[("scale:" + a, b)] += 1
    rows.append((kind, oid, ";".join(trigs), ";".join(scales), ";".join(filts)))
with open(os.path.join(out, "sts_hook_rows.csv"), "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f); w.writerow(["object_type", "id", "triggers", "scalers", "filters"]); w.writerows(rows)
kinds = collections.Counter(k for k, _, _ in objs)
with open(os.path.join(out, "sts_hook_counts.csv"), "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f); w.writerow(["pattern"] + sorted(kinds))
    allp = sorted(set(k for c in by_type.values() for k in c))
    for p in allp: w.writerow([p] + [by_type[k][p] for k in sorted(kinds)])
print("objects", dict(kinds))
print("TRIGGERS", trig_c.most_common())
print("SCALERS", scale_c.most_common())
print("FILTERS", filt_c.most_common())
print("TOP PAIRS", pair_c.most_common(40))
