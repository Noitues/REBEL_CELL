"""Inventory of REBEL_CELL Campaign B power growers, their carried tags, produced states and hooks.

Reads tools/proto_web/export/data/*.json (read-only). Writes CSV/JSON tables to an output folder.
Run: python -I our_inventory.py <export_data_dir> <out_dir>
"""
import sys, json, os, re, csv, collections

sys.stdout.reconfigure(encoding="utf-8")
D, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
J = lambda f: json.load(open(os.path.join(D, f), encoding="utf-8"))

FIGHT_TAGS = ["BLOCK", "CHAIN", "DELAY", "DISABLE", "DRAW", "ENERGY", "FIRE", "MARK", "POINTER", "POWER", "SPLASH", "VIRUS"]

# --- maps from op vocabulary to (axis, tag) --------------------------------------------------
# Netrun state hooks: selector / condition / count / trigger ids -> fight tag or mechanic.
HOOK_MAP = [
    (r"mark", ("fight_tag", "MARK")),
    (r"infect|virus|corrode", ("fight_tag", "VIRUS")),
    (r"exposed", ("state", "EXPOSED")),
    (r"bomb|charge", ("fight_tag", "DELAY")),
    (r"guard", ("fight_tag", "BLOCK")),
    (r"chain", ("fight_tag", "CHAIN")),
    (r"power", ("fight_tag", "POWER")),
    (r"ptr|pointer|landing|lands", ("fight_tag", "POINTER")),
    (r"take|taken|took", ("mechanic", "TAKE")),
    (r"drawn|hand_size|discard|draw_junk|has_junk|junk", ("fight_tag", "DRAW")),
    (r"energy", ("fight_tag", "ENERGY")),
    (r"switched_off|disabled|stun|scrambl|lockon|psealed|wall_bound|armed_type", ("fight_tag", "DISABLE")),
    (r"type|gun|spawner|cache", ("mechanic", "SEGMENT_TYPE")),
    (r"overkill", ("mechanic", "OVERKILL")),
    (r"hp_le|weakest|lost_hp", ("mechanic", "LOW_INTEGRITY")),
    (r"area_hit|aoe|spill", ("fight_tag", "SPLASH")),
    (r"^x$", ("mechanic", "X_COST")),
    (r"enrage|adapt", ("state", "CORP_BUFF")),
]
CARD_TAG_MAP = {"aoe": ("fight_tag", "SPLASH"), "nudge": ("fight_tag", "POINTER"), "disabler": ("fight_tag", "DISABLE"),
                "splice": ("mechanic", "TAKE")}
STATUS_FIGHT = {"CORRODE": "VIRUS", "EXPOSED": "VIRUS", "PLATING": "BLOCK", "THORNS": "BLOCK", "SHROUD": "BLOCK",
                "FOCUS": "FIRE", "WEAKENED": "DISABLE", "STUN": "DISABLE", "TEMPO": "ENERGY", "BRITTLE": "SPLASH",
                "TETHER": "SPLASH"}
# Netrun ops that produce a state.
PRODUCE_OP = {"virus": ("fight_tag", "VIRUS"), "virus_spread": ("fight_tag", "VIRUS"), "mark": ("fight_tag", "MARK"),
              "mark_spread": ("fight_tag", "MARK"), "guard": ("fight_tag", "BLOCK"), "charge": ("fight_tag", "DELAY"),
              "power": ("fight_tag", "POWER"), "nudge": ("fight_tag", "POINTER"), "fire": ("fight_tag", "FIRE"),
              "draw": ("fight_tag", "DRAW"), "draw_to": ("fight_tag", "DRAW"), "draw_until_kind": ("fight_tag", "DRAW"),
              "energy": ("fight_tag", "ENERGY"), "take": ("mechanic", "TAKE"), "lockon": ("fight_tag", "DISABLE"),
              "scramble": ("fight_tag", "DISABLE"), "disarm_type": ("fight_tag", "DISABLE"), "seal_own": ("fight_tag", "BLOCK"),
              "wall_own": ("fight_tag", "BLOCK"), "heal": ("mechanic", "INTEGRITY"), "junk_exhaust": ("fight_tag", "DRAW"),
              "replay_card": ("fight_tag", "FIRE"), "stack_mul": ("mechanic", "STACK_MUL")}
SPLASH_SELS = {"target_and_corp_nb", "target_corp_nb", "target_nb_corp_raw", "target_within_2_corp", "corp_all",
               "target_corp_nb_post", "self_corp_nb", "self_and_corp_nb"}

# Raid r_act fields -> list of (kind, axis, tag). kind in carry/produce/hook_filter/hook_trigger/hook_scale.
RFIELD = {
    "skeet_dmg": [("hook_filter", "target_kind", "FAST_AIR")], "tank_dmg": [("hook_filter", "target_kind", "ARMORED")],
    "vs_jam_dmg": [("hook_filter", "target_state", "JAMMED")], "vs_jam_mul": [("hook_filter", "target_state", "JAMMED")],
    "vs_hurt_dmg": [("hook_filter", "target_state", "HURT")], "vs_held_dmg": [("hook_filter", "target_state", "HELD")],
    "near_dmg": [("hook_filter", "range_band", "NEAR")], "far_dmg": [("hook_filter", "range_band", "FAR")],
    "band_pct": [("hook_filter", "range_band", "BAND")], "cross_dmg": [("hook_filter", "position", "CROSSING")],
    "cross_splash": [("hook_filter", "position", "CROSSING"), ("produce", "damage_shape", "AREA")],
    "pointman": [("hook_filter", "target_kind", "LEAD_UNIT")], "exec": [("hook_filter", "target_state", "LOW_HP")],
    "ap": [("carry", "damage_kind", "PIERCE_ARMOR")], "pierce_line": [("carry", "damage_kind", "PIERCE_LINE")],
    "pierce_behind": [("carry", "damage_kind", "PIERCE_LINE")], "breacher": [("carry", "damage_kind", "PIERCE_ARMOR")],
    "shred": [("produce", "target_state", "EXPOSED")], "jam": [("produce", "target_state", "JAMMED")],
    "jam_dmg": [("hook_filter", "target_state", "JAMMED")], "wired_hits": [("produce", "target_state", "JAMMED")],
    "slick": [("produce", "target_state", "HELD")], "blackout": [("hook_filter", "target_state", "JAMMED")],
    "splash": [("produce", "damage_shape", "AREA")], "splash_add": [("hook_filter", "damage_shape", "AREA")],
    "splash_mul": [("hook_filter", "damage_shape", "AREA")], "splash_behind": [("produce", "damage_shape", "AREA")],
    "splash_ahead": [("produce", "damage_shape", "AREA")], "splash_radius": [("produce", "damage_shape", "AREA")],
    "blast": [("produce", "damage_shape", "AREA")], "blast_radius": [("produce", "damage_shape", "AREA")],
    "reson": [("hook_scale", "target_kind", "CROWD")], "crowd": [("hook_scale", "target_kind", "CROWD")],
    "kill_pay": [("hook_trigger", "trigger", "ON_KILL"), ("produce", "resource", "CREDITS")],
    "head_pay": [("hook_trigger", "trigger", "ON_KILL"), ("produce", "resource", "CREDITS")],
    "pay": [("hook_trigger", "trigger", "ON_KILL"), ("produce", "resource", "CREDITS")],
    "chain": [("hook_trigger", "trigger", "ON_KILL")], "chain_any": [("hook_trigger", "trigger", "ON_KILL")],
    "knock": [("hook_trigger", "trigger", "ON_KILL"), ("produce", "target_state", "HELD")],
    "t1extra": [("hook_trigger", "trigger", "ROUND_START")], "energy_turn1": [("hook_trigger", "trigger", "TURN_1")],
    "opener_mul": [("hook_trigger", "trigger", "FIRST_SHOT")], "cool": [("hook_trigger", "trigger", "FIRST_SHOT")],
    "spikes": [("hook_trigger", "trigger", "ON_SMASH"), ("hook_filter", "raid_role", "BLOCK")],
    "reflect": [("hook_trigger", "trigger", "ON_SMASH"), ("hook_filter", "raid_role", "BLOCK")],
    "wall_mend": [("hook_filter", "raid_role", "BLOCK"), ("produce", "raid_role", "MEND")],
    "wall_hp": [("hook_filter", "raid_role", "BLOCK")], "wall": [("produce", "raid_role", "BLOCK")],
    "star_add": [("hook_scale", "weapon_star", "STAR")], "silent_mul": [("hook_filter", "weapon_type", "SILENT")],
    "akimbo": [("hook_filter", "weapon_type", "AUTO")], "hose": [("hook_filter", "weapon_type", "AUTO")],
    "vol_shots": [("hook_filter", "weapon_type", "AUTO")], "armor_sup": [("carry", "defense", "SUPPRESSION_ARMOR")],
    "tinker": [("hook_filter", "item_kind", "DEVICE")], "nogo_ok": [("carry", "position", "NO_GO")],
    "slots": [("carry", "kit", "WEAPON_SLOT")], "sup_order_last": [("carry", "defense", "SUPPRESSION_ORDER")],
}
RULE_RAID = {"r_dev_wall": ("raid_role", "BLOCK"), "r_dev_cover_armor": ("raid_role", "BLOCK"), "r_dev_beacon": ("raid_role", "SUPPORT"),
             "r_dev_decoy": ("raid_role", "SUPPORT"), "r_dev_gate": ("raid_role", "REDIRECT"), "r_dev_lure": ("raid_role", "REDIRECT"),
             "r_dev_mine": ("damage_shape", "AREA"), "r_dev_sentry": ("raid_role", "SNIPE"), "r_dev_shock": ("damage_shape", "AREA"),
             "r_dev_tar": ("target_state", "HELD"), "r_link": ("position", "LINK")}

# Netrun rule mods that amplify a fight-tag state (a rule hook: "your X works differently / more").
RULE_NR = {"guard_keep": ("fight_tag", "BLOCK"), "guard_extra": ("fight_tag", "BLOCK"), "chain_keep": ("fight_tag", "CHAIN"),
           "charge_repeat": ("fight_tag", "DELAY"), "delay_add": ("fight_tag", "DELAY"), "charge_dmg_add": ("fight_tag", "DELAY"),
           "power_mul": ("fight_tag", "POWER"), "energy_turn_add": ("fight_tag", "ENERGY"), "energy_carry": ("fight_tag", "ENERGY"),
           "reach_add": ("fight_tag", "FIRE"), "marks_kept": ("fight_tag", "MARK"), "splice_any_hp": ("mechanic", "TAKE"),
           "hand_size_set": ("fight_tag", "DRAW"), "hand_add": ("fight_tag", "DRAW"), "pointer_fire_times": ("fight_tag", "POINTER"),
           "nudge_size": ("fight_tag", "POINTER"), "nudge_snap": ("fight_tag", "POINTER"), "ghost_pointer": ("fight_tag", "POINTER"),
           "tag_target_virus": ("fight_tag", "VIRUS"), "start_owned_opposite": ("mechanic", "TAKE"), "status_block": ("fight_tag", "DISABLE")}

objs = []  # dict(type, id, name, scope, rarity, cls, carry:set((axis,tag)), produce:set, hooks:set((kind,axis,tag)))


def new(typ, oid, name, rarity="", cls=(), scope=""):
    o = dict(type=typ, id=oid, name=name, rarity=rarity, cls=set(cls), scope=scope, carry=set(), produce=set(), hooks=set(),
             netrun_ops=0, raid_ops=0, campaign=False, text="")
    objs.append(o)
    return o


def map_hook_id(s):
    s = str(s)
    for pat, ax in HOOK_MAP:
        if re.search(pat, s):
            return ax
    return None


def walk(o, x):
    if isinstance(x, dict):
        op = x.get("op")
        if op:
            if op.startswith("r_") or str(x.get("rule", "")).startswith("r_"):
                o["raid_ops"] += 1
            else:
                o["netrun_ops"] += 1
            if op in PRODUCE_OP:
                o["produce"].add(PRODUCE_OP[op])
            if op in ("hit", "status") and x.get("sel") in SPLASH_SELS:
                o["produce"].add(("fight_tag", "SPLASH"))
            if op in ("status", "start_status", "status_set") and x.get("st"):
                st = x["st"]
                o["produce"].add(("status", st))
                if st in STATUS_FIGHT:
                    o["produce"].add(("fight_tag", STATUS_FIGHT[st]))
            if op == "trigger" and x.get("on"):
                o["hooks"].add(("hook_trigger", "trigger", "NR:" + str(x["on"]).upper()))
                ax = map_hook_id(x["on"])
                if ax:
                    o["hooks"].add(("hook_trigger",) + ax)
            sel = x.get("sel")
            if isinstance(sel, str) and sel not in ("target", "runner", "self", "it", "ours_all", "corp_all", "attacker", "wheel", "taken"):
                ax = map_hook_id(sel)
                if ax:
                    o["hooks"].add(("hook_filter",) + ax)
            if op == "r_act" and x.get("field") in RFIELD:
                for k, a, t in RFIELD[x["field"]]:
                    (o["carry"] if k == "carry" else o["produce"] if k == "produce" else o["hooks"]).add(
                        (a, t) if k in ("carry", "produce") else (k, a, t))
            if op == "rule_mod" and x.get("rule") in RULE_RAID:
                o["produce"].add(RULE_RAID[x["rule"]])
            if op == "rule_mod" and x.get("rule") in RULE_NR:
                o["hooks"].add(("hook_rule",) + RULE_NR[x["rule"]])
        c = x.get("c")
        if isinstance(c, str):
            if c == "card_has_tag" and x.get("tag") in CARD_TAG_MAP:
                o["hooks"].add(("hook_filter",) + CARD_TAG_MAP[x["tag"]])
            elif c == "card_targets_corp":
                o["hooks"].add(("hook_filter", "fight_tag", str(x.get("arch", "")).upper()))
            elif c == "played_kind":
                o["hooks"].add(("hook_filter", "card_kind", x.get("kind")))
            elif c == "r_tag":
                o["hooks"].add(("hook_filter", "weapon_type", x.get("tag")))
            elif c == "r_has":
                f = x.get("field")
                ax = {"splash": ("damage_shape", "AREA"), "blast": ("damage_shape", "AREA"), "jam": ("target_state", "JAMMED"),
                      "wall": ("raid_role", "BLOCK"), "silent_mul": ("weapon_type", "SILENT")}.get(f, ("weapon_field", f))
                o["hooks"].add(("hook_filter",) + ax)
            elif c in ("FIXER", "GUNNER", "HACKER", "SAPPER"):
                o["cls"].add(c)
                o["hooks"].add(("hook_filter", "class", c))
            elif c in ("r_alone", "r_solo_weapon", "r_near_x"):
                o["hooks"].add(("hook_filter", "position", {"r_alone": "ALONE", "r_solo_weapon": "ONE_WEAPON", "r_near_x": "CROSSING"}[c]))
            elif c in ("seg_has_status", "runner_has_status", "seg_status_le"):
                st = x.get("st")
                o["hooks"].add(("hook_filter", "status", st))
                if st in STATUS_FIGHT:
                    o["hooks"].add(("hook_filter", "fight_tag", STATUS_FIGHT[st]))
            elif c not in ("always", "never", "exists", "power_absent", "phase_is", "flag_unset", "prev_gt0", "never_nested",
                           "card_is", "card_is_not", "src_is"):
                ax = map_hook_id(c)
                if ax:
                    o["hooks"].add(("hook_filter",) + ax)
            if c == "exists" and isinstance(x.get("sel"), str):
                ax = map_hook_id(x["sel"])
                if ax:
                    o["hooks"].add(("hook_filter",) + ax)
            if c == "card_is":
                o["hooks"].add(("hook_filter", "card_name", x.get("id")))
        cnt = x.get("count")
        if isinstance(cnt, str):
            if cnt == "status_stacks":
                o["hooks"].add(("hook_scale", "status", x.get("st")))
                if x.get("st") in STATUS_FIGHT:
                    o["hooks"].add(("hook_scale", "fight_tag", STATUS_FIGHT[x["st"]]))
            elif cnt == "r_auto_ops_near":
                o["hooks"].add(("hook_scale", "weapon_type", "AUTO"))
            elif cnt == "r_star_above_1":
                o["hooks"].add(("hook_scale", "weapon_star", "STAR"))
            else:
                ax = map_hook_id(cnt)
                if ax:
                    o["hooks"].add(("hook_scale",) + ax)
        for v in x.values():
            walk(o, v)
    elif isinstance(x, list):
        for v in x:
            walk(o, v)


# ---- netrun growers --------------------------------------------------------------------
cards = J("cards.json")["cards"]
for c in cards:
    typ = "junk_card" if c.get("junk") else ("unique_card" if c.get("unique") else "card")
    o = new(typ, c["id"], c["name"], c["rarity"], c.get("classes") or [], "netrun")
    if c.get("neutral"):
        o["carry"].add(("class", "NEUTRAL"))
    for b in c.get("builds") or []:
        o["carry"].add(("fight_tag", b))
    o["carry"].add(("card_kind", c["kind"]))
    o["carry"].add(("card_archetype", c["archetype"]))
    o["carry"].add(("card_target", c["target"]))
    o["carry"].add(("cost", str(c["cost"])))
    for k, t in (("exhaust", "EXHAUST"), ("inn", "INNATE"), ("one_per_cell", "ONE_PER_CELL")):
        if c.get(k):
            o["carry"].add(("keyword", t))
    o["text"] = c.get("text_base", "")
    for m in re.findall(r"Partners: ([A-Z ,\-]+)\.", o["text"]):
        for p in m.split(","):
            o["hooks"].add(("hook_named", "card_name", p.strip()))
    walk(o, c.get("ops"))
    walk(o, c.get("ops_ok"))  # playable-when conditions are filters too
for u in J("uniques.json")["uniques"]:
    o = new("unique", u["id"], u["name"], "unique", [u["class"]], "netrun")
    if u["build"] in FIGHT_TAGS:
        o["carry"].add(("fight_tag", u["build"]))
    o["text"] = u.get("effect_text") or u.get("text_base") or ""
    walk(o, u.get("ops"))
for im in J("implants.json")["implants"]:
    o = new("implant", im["id"], im["name"], im["rarity"], [], "netrun")
    o["carry"].add(("fight_tag", im["build"]))
    if im.get("spike"):
        o["carry"].add(("keyword", "SPIKE"))
    o["text"] = im["text"]
    walk(o, im.get("ops"))
# ---- raid growers ----------------------------------------------------------------------
roles = J("roles.json")
RT = roles["role_tab"]
twc = J("talent_wheel_config.json")["config"]["pool"]
for t in J("talents.json")["talents"]:
    tier = twc.get(t["id"], {}).get("tier", "MAJOR")
    o = new("talent", t["id"], t["n"], tier, [], "raid")
    tag = twc.get(t["id"], {}).get("tag")
    for r in ([tag] if tag else []) + RT["T"].get(t["id"], []):
        o["carry"].add(("raid_role", r))
    o["text"] = t["tx"]
    walk(o, t.get("ops"))
for t in J("talent_wheel.json")["talents"]:
    o = new("talent", t["proto_id"], t["display_name"], t["tier"] or "SEAM", [t["class_id"]] if t["class_id"] else [], "raid")
    if t["tag"]:
        o["carry"].add(("raid_role", t["tag"]))
        if t["tier"] == "MINOR":
            o["hooks"].add(("hook_scale", "raid_role", t["tag"]))  # +1 per same-tag talent touched
    if t["proto_id"] == "W_CHAIN":
        o["hooks"].add(("hook_scale", "raid_role", "ANY_CHAIN_PAIR"))
    o["text"] = t["text"]
    walk(o, t.get("ops"))
for w in J("weapons.json")["weapons"]:
    o = new("weapon", w["id"], w["name"], w["rarity"], w.get("starter_bias_classes") or [], "raid")
    for tt in w["type_tags"]:
        o["carry"].add(("weapon_type", tt))
    for r in w.get("roles") or []:
        o["carry"].add(("raid_role", r))
    o["carry"].add(("cost", str(w["cost"])))
    o["text"] = w["text"]
    walk(o, w.get("ops"))
for x in J("devices.json")["devices"]:
    o = new("device", x["id"], x["n"], {1: "common", 2: "uncommon", 3: "rare"}.get(x["rar"], str(x["rar"])),
            x.get("signature_for_classes") or [], "raid")
    for r in x.get("roles") or []:
        o["carry"].add(("raid_role", r))
    o["carry"].add(("item_kind", "DEVICE"))
    o["text"] = x["tx"]["text"] if isinstance(x["tx"], dict) else str(x["tx"])
    walk(o, x.get("ops"))
for x in J("mods.json")["mods"]:
    o = new("mod", x["id"], x["n"], {1: "common", 2: "uncommon", 3: "rare"}.get(x["rar"], str(x["rar"])), [], "raid")
    for r in RT["M"].get(x["id"], []):
        o["carry"].add(("raid_role", r))
    o["text"] = x["tx"]["text"] if isinstance(x["tx"], dict) else str(x["tx"])
    walk(o, x.get("ops"))
tr = J("traits.json")
sig = {t: c for c, ts in tr["class_signature"].items() for t in ts}
for x in tr["traits"]:
    o = new("trait", x["id"], x["n"], "trait", [sig[x["id"]]] if x["id"] in sig else [], "raid")
    o["carry"].add(("trait", x["id"]))
    for r in RT["R"].get(x["id"], []):
        o["carry"].add(("raid_role", r))
    o["text"] = x["tx"]
    walk(o, x.get("ops"))
for x in tr["synergies"]:
    o = new("trait_synergy", x["id"], x["id"], "synergy", [], "raid")
    o["hooks"].add(("hook_filter", "weapon_type", x["g"]))
    o["hooks"].add(("hook_filter", "trait", x["t"]))
    o["text"] = x["tx"]
    walk(o, x.get("ops"))
for x in J("chains.json")["chains"]:
    o = new("chain_seam", x["id"], x["id"], "seam", [], "raid")
    for side in x["need"]:
        for r in side:
            o["hooks"].add(("hook_filter", "raid_role", r))
    o["text"] = x["text"]
    walk(o, x.get("ops"))
for k, v in roles["engine_tables"]["relic_effects"].items():
    o = new("raid_relic", k.upper(), k, "relic", [], "raid")
    o["text"] = json.dumps(v)
    if "shop_weapon" in v:
        o["hooks"].add(("hook_filter", "weapon_name", v["shop_weapon"]))
    if "income" in v:
        o["produce"].add(("resource", "CREDITS"))
    if "merge_n" in v:
        o["hooks"].add(("hook_scale", "weapon_star", "STAR"))
    if "claymore" in v:
        o["produce"].add(("damage_shape", "AREA"))
em = J("emplacements.json")
for k in em["kinds"]:
    o = new("site_asset", k, k, "asset", [], "raid")
    o["text"] = em["asset_text"][k]
    walk(o, em["ops"][k])
# ---- campaign growers ------------------------------------------------------------------
DOC_SCOPE = {"bench_xp_pct": "campaign", "raid_lever": "raid", "first_fight_wedge": "netrun", "route_preview": "campaign",
             "reward_cards": "campaign", "scorch": "campaign"}
for x in J("cell_doctrine.json")["rows"]:
    o = new("cell_doctrine", x["proto_id"], x["display_name"], "combo" if x["combo_of"] else "sticker", [], DOC_SCOPE.get(x["effect"], "campaign"))
    for t in x["tags"]:
        o["carry"].add(("campaign_tag", t))
    if x["lever"] == "devBarHp":
        o["hooks"].add(("hook_filter", "raid_role", "BLOCK"))
    if x["effect"] == "raid_lever" and "DUG IN" in x["text"]:
        o["hooks"].add(("hook_filter", "position", "DUG_IN"))
    o["text"] = x["text"]
for x in J("classes.json")["classes"]:
    o = new("class", x["id"], x["name"], "class", [x["id"]], "both")
    for r in x["class_roles"]:
        o["carry"].add(("raid_role", r))
    o["carry"].add(("card_archetype", x["netrun_archetype"]))
    o["text"] = x["netrun_passive"]
cws = roles["engine_tables"]["class_weapon_syn"]

# ---- scope ------------------------------------------------------------------------------
for o in objs:
    if o["type"] == "talent" and re.search(r"Netrun:", o["text"]):
        o["scope"] = "both"
    o["cls"] = sorted(c for c in o["cls"] if c)
    for c in o["cls"]:
        o["carry"].add(("class", c))
    if o["rarity"]:
        o["carry"].add(("rarity", o["rarity"]))

# ---- reference build membership ------------------------------------------------------
bl = J("builds.json")
rbl = J("rbuilds.json")
member = collections.defaultdict(set)
for b in bl["builds"]:
    for k in ("cards", "imps", "payoff", "setup", "scaling", "tal"):
        for i in b.get(k) or []:
            member[i].add("NR:" + b["id"])
    member[b.get("capstone", "")].add("NR:" + b["id"])
for b in rbl["rbuilds"]:
    for k in ("wpn", "dev", "mod", "tal", "tr", "syn", "asset", "kit", "tr0"):
        for i in b.get(k) or []:
            member[str(i).upper()].add("RD:" + b["id"])
for bid, v in rbl["rb19"].items():
    for k, ids in v.items():
        for i in ids:
            member[str(i).upper()].add("RD:" + bid)
UQ_BUILD = {u["id"]: u["build"] for u in J("uniques.json")["uniques"]}
for o in objs:
    o["builds"] = sorted(member.get(o["id"], set()) | member.get(o["id"].upper(), set()))

# ---- tag census --------------------------------------------------------------------------
# ---- corp side: what enemy content carries (targets for hooks; not growers) ---------------
CORP = collections.defaultdict(set)
ut = roles["engine_tables"]["unit_tags"]
for u in ut.get("skeet", []):
    CORP[("target_kind", "FAST_AIR")].add("unit:" + u)
for u in ut.get("tank", []):
    CORP[("target_kind", "ARMORED")].add("unit:" + u)
for x in J("units.json")["units"]:
    CORP[("target_kind", "CROWD")].add("unit:" + x["id"])
    CORP[("target_kind", "LEAD_UNIT")].add("unit:" + x["id"])
    CORP[("target_state", "HURT")].add("unit:" + x["id"])
    CORP[("target_state", "LOW_HP")].add("unit:" + x["id"])
    for opx in x["ops"]["base"]:
        r = opx.get("rule", "")
        tag = {"r_unit_air": "AIR", "r_unit_armor": "ARMORED", "r_unit_ranged": "RANGED", "r_unit_flank": "FLANKER", "r_unit_wreck": "WRECKER"}.get(r)
        if tag:
            CORP[("target_kind", tag)].add("unit:" + x["id"])
for x in J("protocols.json")["types"]:
    CORP[("mechanic", "SEGMENT_TYPE")].add("seg:" + x["id"])
    CORP[("mechanic", "LOW_INTEGRITY")].add("seg:" + x["id"])
for x in J("statuses.json")["statuses"]:
    if x["holder"] == "wheel":
        CORP[("state", "CORP_BUFF")].add("status:" + x["id"])
# Axes whose source is the engine itself (events, placement, any damage): never "orphaned" by missing makers.
ENGINE_AXES = {"trigger", "position", "range_band", "weapon_star"}

GROWER = {"card", "unique", "implant", "talent", "weapon", "device", "mod", "trait", "trait_synergy",
          "chain_seam", "raid_relic", "site_asset", "cell_doctrine", "class"}
census = collections.defaultdict(lambda: {"carry": collections.Counter(), "produce": collections.Counter(), "hook": collections.Counter(),
                                          "carry_ids": set(), "produce_ids": set(), "hook_ids": set()})
SKIP_AXES = {"cost", "card_target", "card_name", "weapon_name", "weapon_field", "rarity", "card_archetype"}
for o in objs:
    if o["type"] not in GROWER:
        continue
    for a, t in o["carry"]:
        if a in SKIP_AXES:
            continue
        census[(a, t)]["carry"][o["type"]] += 1
        census[(a, t)]["carry_ids"].add(o["id"])
    for a, t in o["produce"]:
        census[(a, t)]["produce"][o["type"]] += 1
        census[(a, t)]["produce_ids"].add(o["id"])
    for k, a, t in o["hooks"]:
        if a in SKIP_AXES or k == "hook_named" or str(t).startswith("NR:"):
            continue
        census[(a, t)]["hook"][o["type"]] += 1
        census[(a, t)]["hook_ids"].add(o["id"])


def status_of(c, key=None):
    nc, npd, nh = len(c["carry_ids"]), len(c["produce_ids"]), len(c["hook_ids"])
    src = nc + npd
    if key and key[0] in ENGINE_AXES and nh > 0:
        return "ENGINE (event / placement, always available)"
    if key and nh > 0 and src == 0 and CORP.get(key):
        return "CORP-ONLY (read on enemies; no grower makes it)"
    if nh == 0 and src > 0:
        return "ORPHAN (label only, nothing hooks it)" if npd == 0 else "ONE-SIDED (made, never read)"
    if nh > 0 and src == 0:
        return "ONE-SIDED (read, never made/carried)"
    if nh == 1 or src == 1:
        return "THIN (1 on one side)"
    return "LINKED"


with open(os.path.join(OUT, "our_tag_census.csv"), "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["axis", "tag", "carried_by", "produced_by", "hooked_by", "n_carry", "n_produce", "n_hook", "n_corp", "status", "hook_ids"])
    for (a, t), c in sorted(census.items(), key=lambda kv: (kv[0][0], str(kv[0][1]))):
        fmt = lambda cn: " ".join(f"{k}:{v}" for k, v in sorted(cn.items()))
        w.writerow([a, t, fmt(c["carry"]), fmt(c["produce"]), fmt(c["hook"]), len(c["carry_ids"]), len(c["produce_ids"]),
                    len(c["hook_ids"]), len(CORP.get((a, t), ())), status_of(c, (a, t)), " ".join(sorted(c["hook_ids"]))[:400]])
    for (a, t), ids in sorted(CORP.items()):
        if (a, t) not in census:
            w.writerow([a, t, "", "", "", 0, 0, 0, len(ids), "UNANSWERED (corp carries it, no grower reads it)", " ".join(sorted(ids))])
            print("UNANSWERED", a, t, sorted(ids))

# ---- per-object partner count (structural build proxy) -----------------------------------
partners = {}
for o in objs:
    if o["type"] not in GROWER:
        continue
    p = set()
    for a, t in (o["carry"] | o["produce"]):
        c = census.get((a, t))
        if c:
            p |= c["hook_ids"]
    for k, a, t in o["hooks"]:
        c = census.get((a, t))
        if c:
            p |= c["carry_ids"] | c["produce_ids"]
    p.discard(o["id"])
    partners[o["id"] + "|" + o["type"]] = p
    o["corp_targets"] = sorted({f"{a}={t}" for k, a, t in o["hooks"] if CORP.get((a, t))})
    o["engine_hooks"] = sorted({f"{a}={t}" for k, a, t in o["hooks"] if a in ENGINE_AXES})
    o["named"] = sorted({t for k, a, t in o["hooks"] if k == "hook_named"})


def verdict(o):
    np = len(partners[o["id"] + "|" + o["type"]])
    if np >= 3 and o["builds"]:
        return "OK (2+ links, in a reference build)"
    if np >= 3:
        return "LINKED, NO REF BUILD"
    if o["builds"] and (np > 0 or o["corp_targets"] or o["named"]):
        return "THIN (ref build, few tag links)"
    if o["builds"]:
        return "REF BUILD ONLY (no tag link)"
    if o["corp_targets"] or o["engine_hooks"]:
        return "STANDALONE (counter / event only)"
    return "NONE"

with open(os.path.join(OUT, "our_objects.csv"), "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["type", "id", "name", "scope", "rarity", "class", "carried", "produces", "hooks", "n_partners", "corp_targets", "named_partners", "ref_builds", "build_verdict", "netrun_ops", "raid_ops"])
    for o in objs:
        if o["type"] not in GROWER:
            continue
        fmt = lambda s: "; ".join(sorted(f"{a}={t}" for a, t in s if a not in ("rarity", "class")))
        hk = "; ".join(sorted(f"{k.replace('hook_', '')}:{a}={t}" for k, a, t in o["hooks"]))
        np = len(partners.get(o["id"] + "|" + o["type"], ())) if o["type"] in GROWER else ""
        w.writerow([o["type"], o["id"], o["name"], o["scope"], o["rarity"], " ".join(o["cls"]), fmt(o["carry"]), fmt(o["produce"]), hk,
                    np, " ".join(o["corp_targets"]), " ".join(o["named"]), " ".join(o["builds"]), verdict(o), o["netrun_ops"], o["raid_ops"]])
print("VERDICTS", collections.Counter((o["type"], verdict(o)) for o in objs if o["type"] in GROWER).most_common())
print("VERDICT LISTS")
for v in ("NONE", "STANDALONE (counter / event only)", "REF BUILD ONLY (no tag link)", "LINKED, NO REF BUILD", "THIN (ref build, few tag links)"):
    print(" ", v, [f"{o['type']}:{o['id']}" for o in objs if o["type"] in GROWER and verdict(o) == v])

# ---- summaries to stdout -----------------------------------------------------------------
tc = collections.Counter(o["type"] for o in objs)
print("OBJECTS", dict(tc))
sc = collections.Counter((o["type"], o["scope"]) for o in objs if o["type"] in GROWER)
print("SCOPE", sorted(sc.items()))
st = collections.Counter(status_of(c, k) for k, c in census.items())
print("TAG STATUS", dict(st), "of", len(census))
for a in sorted({a for a, _ in census}):
    rows = [(t, len(c["carry_ids"]), len(c["produce_ids"]), len(c["hook_ids"]), len(CORP.get((aa, t), ())), status_of(c, (aa, t))) for (aa, t), c in census.items() if aa == a]
    print("AXIS", a, sorted(rows, key=lambda r: str(r[0])))
weak = [(o["type"], o["id"], len(partners[o["id"] + "|" + o["type"]]), " ".join(o["builds"])) for o in objs if o["type"] in GROWER]
zero = [x for x in weak if x[2] == 0]
thin = [x for x in weak if 0 < x[2] <= 2]
nob = [x for x in weak if not x[3]]
print("ZERO PARTNERS", len(zero), zero)
print("THIN (1-2)", len(thin), thin)
print("NOT IN ANY REF BUILD", len(nob), collections.Counter(x[0] for x in nob))
print("NO PARTNER AND NO REF BUILD", [x[:2] for x in zero if not x[3]])
