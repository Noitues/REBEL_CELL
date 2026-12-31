/* Ops merge for the prototype export (slice S1b). Reads tools/proto_web/export/ops/*.ops.json and the vocabulary,
   validates every op against the vocabulary (unknown op / param / selector / condition / lever / enum value fails),
   expands per-tier arrays into base / up1 / up2 lists, checks text staleness (every number in a text must be a value of
   that tier's ops, a lever the entry names, a derived amount, or a stated text_fixed), and writes the merged `ops` field
   into the exported rows. Used by export_proto.js (mergeOps step); also runnable alone on data/*.json:
     node tools/proto_web/export/ops_merge.js        (checks and rewrites data/ in place)
   Throws "EXPORT FAILED: ..." with every problem listed. Deterministic: key order follows the input files. */
"use strict";
const fs = require("fs"), path = require("path");
const HERE = __dirname, OPS = path.join(HERE, "ops");
const MOJIBAKE = /[ÃÂ]|â€/;
const TIERS = ["base", "up1", "up2"];

function load(f) { return JSON.parse(fs.readFileSync(path.join(OPS, f), "utf8")); }

function mergeOps(D) {
  const V = load("vocabulary.json");
  const ERR = [], WARNS = [], STALE_KNOWN = [];
  let lever = {}; for (const r of D["levers.json"].levers) if (!(r.id in lever)) lever[r.id] = r.default;
  const leverRaid = {}; for (const r of D["levers.json"].levers) if (r.domain === "raid" || !(r.id in leverRaid)) leverRaid[r.id] = r.default;
  const cards = D["cards.json"].cards, cardIds = new Set(cards.map(c => c.id));
  const kinds = new Set(cards.map(c => c.kind)); for (const k of ["POWER", "ATTACK", "DELAY", "MARK"]) kinds.add(k);
  const stIds = new Set(D["statuses.json"].statuses.map(s => s.id).concat(Object.keys(V.internal_statuses || {})));
  const types = new Set(D["protocols.json"].types.map(t => t.id));
  const lists = { hooks: new Set(V.hooks), rules: new Set(Object.keys(V.rules)), flags: new Set(V.flags), named_ops: new Set(Object.keys(V.named_ops)), powers: cardIds, raid_fields: new Set(Object.keys(V.raid_fields)) };
  const sels = new Set(Object.keys(V.selectors)), conds = new Set(V.conditions), counts = new Set(V.counts);
  const condP = new Set(V.cond_params), countP = new Set(V.count_params), selP = V.sel_params, opMods = V.op_mods;
  const used = {};

  function isTier(v) { return Array.isArray(v) && v.length >= 2 && v.length <= 3 && v.every(x => typeof x === "number" || typeof x === "boolean" || (x && typeof x === "object" && !Array.isArray(x) && !("op" in x) && !("c" in x))); }
  function pick(v, t) { return isTier(v) ? v[Math.min(t, v.length - 1)] : v; }
  function enumOk(spec, val) { const L = spec.slice(5); if (lists[L]) return lists[L].has(val); return L.split(",").includes(val); }

  /* walk(value, type, tier, where) -> expanded value; pushes errors */
  function walk(v, type, t, w) {
    if (type === "ops") { if (!Array.isArray(v)) { ERR.push(w + ": ops list expected"); return []; } return v.map((o, i) => walkOp(o, t, w + "[" + i + "]")); }
    if (type === "cond") return walkCond(v, t, w);
    if (type === "amt") return walkAmt(v, t, w);
    if (type.startsWith("list:")) { const et = type.slice(5); if (!Array.isArray(v)) { ERR.push(w + ": list expected"); return v; } return v.map((x, i) => walk(x, et, t, w + "[" + i + "]")); }
    v = pick(v, t);
    const bad = () => ERR.push(w + ": bad " + type + " value " + JSON.stringify(v));
    if (type === "int") { if (typeof v !== "number") bad(); }
    else if (type === "bool") { if (typeof v !== "boolean") bad(); }
    else if (type === "sel") { if (!sels.has(v)) bad(); }
    else if (type === "st") { if (!stIds.has(v)) bad(); }
    else if (type === "kind") { if (!kinds.has(v)) bad(); }
    else if (type === "type") { if (!types.has(v)) bad(); }
    else if (type === "card") { if (!cardIds.has(v)) bad(); }
    else if (type === "str") { if (typeof v !== "string") bad(); }
    else if (type === "dict") { if (!v || typeof v !== "object") bad(); }
    else if (type.startsWith("enum:")) { if (!enumOk(type, v)) bad(); }
    else ERR.push(w + ": vocabulary type unknown " + type);
    return v;
  }
  function walkAmt(v, t, w) {
    v = pick(v, t);
    if (typeof v === "number") return v;
    if (!v || typeof v !== "object" || Array.isArray(v)) { ERR.push(w + ": bad amt " + JSON.stringify(v)); return v; }
    const o = {};
    if ("lv" in v || "cfg" in v) {
      if ("lv" in v) { if (!(v.lv in lever)) ERR.push(w + ": unknown lever " + v.lv); o.lv = v.lv; }
      else { if (!(v.cfg in V.cfg_values)) ERR.push(w + ": unknown cfg value " + v.cfg); o.cfg = v.cfg; }
      for (const k of Object.keys(v)) if (k !== "lv" && k !== "cfg") { if (k !== "add" && k !== "mul") ERR.push(w + ": unknown amt key " + k); else o[k] = walkAmt(v[k], t, w + "." + k); }
    } else if ("count" in v) {
      if (!counts.has(v.count)) ERR.push(w + ": unknown count " + v.count);
      for (const k of Object.keys(v)) { if (!countP.has(k)) { ERR.push(w + ": unknown count key " + k); continue; }
        o[k] = k === "count" ? v[k] : k === "sel" ? walk(v[k], "sel", t, w + ".sel") : k === "st" ? walk(v[k], "st", t, w + ".st") : k === "floor0" ? v[k] : walkAmt(v[k], t, w + "." + k); }
    } else if ("sum" in v) { o.sum = v.sum.map((x, i) => walkAmt(x, t, w + ".sum[" + i + "]")); if ("cap" in v) o.cap = walkAmt(v.cap, t, w + ".cap"); for (const k of Object.keys(v)) if (k !== "sum" && k !== "cap") ERR.push(w + ": unknown amt key " + k); }
    else if ("if" in v) { o.if = walkCond(v.if, t, w + ".if"); o.then = walkAmt(v.then, t, w + ".then"); o.else = walkAmt(v.else, t, w + ".else"); }
    else ERR.push(w + ": amt form unknown " + JSON.stringify(v));
    return o;
  }
  function walkCond(c, t, w) {
    if (Array.isArray(c) && !isTier(c)) return c.map((x, i) => walkCond(x, t, w + "[" + i + "]"));
    c = pick(c, t);
    if (!c || typeof c !== "object" || !conds.has(c.c)) { ERR.push(w + ": unknown condition " + JSON.stringify(c && c.c)); return c; }
    const o = {};
    for (const k of Object.keys(c)) {
      if (!condP.has(k)) { ERR.push(w + ": unknown condition param " + k); continue; }
      const x = c[k];
      o[k] = k === "sel" ? walk(x, "sel", t, w + ".sel") : k === "st" ? walk(x, Array.isArray(x) && x.length && typeof x[0] === "string" ? "list:st" : "st", t, w + ".st") : k === "types" ? walk(x, "list:type", t, w + ".types")
        : k === "n" ? walkAmt(x, t, w + ".n") : k === "if" ? walkCond(x, t, w + ".if") : k === "kind" || k === "or_kind" ? walk(x, "kind", t, w + "." + k) : pick(x, t);
    }
    return o;
  }
  function walkOp(o, t, w) {
    if (!o || typeof o !== "object" || !(o.op in V.ops)) { ERR.push(w + ": unknown op " + JSON.stringify(o && o.op)); return o; }
    used[o.op] = (used[o.op] || 0) + 1;
    let decl = V.ops[o.op].params;
    const out = { op: o.op };
    const hasSel = Object.values(decl).some(x => x === "sel");
    for (const k of Object.keys(o)) {
      if (k === "op") continue;
      let type = decl[k];
      if (o.op === "named" && k === "args") {
        const nd = V.named_ops[o.id]; if (!nd) { ERR.push(w + ": unknown named op " + o.id); continue; }
        const a = {}; for (const ak of Object.keys(o.args || {})) { if (!(ak in nd.params)) ERR.push(w + ": named " + o.id + " unknown arg " + ak); else a[ak] = walk(o.args[ak], nd.params[ak], t, w + ".args." + ak); }
        out.args = a; continue;
      }
      if (type === undefined && k in opMods) type = k === "if" ? "cond" : k === "if_tier" ? "bool" : "str";
      if (type === undefined && hasSel && k in selP) type = { n_sel: "amt", unmarked: "bool", types: "list:type", st: "st", wall: "bool", hp_max: "amt", reach: "amt", snap: "any", order: "enum:index,round_robin", skip_sealed: "bool", hp_over: "amt" }[k];
      if (type === undefined) { ERR.push(w + ": op " + o.op + " unknown param " + k); continue; }
      out[k] = type === "any" ? pick(o[k], t) : walk(o[k], type, t, w + "." + k);
    }
    return out;
  }
  function expand(list, t, w) {
    const r = walk(list || [], "ops", t, w);
    return r.filter(o => !(o && o.if_tier === false)).map(o => { if (o && "if_tier" in o) { const c = Object.assign({}, o); delete c.if_tier; return c; } return o; });
  }

  /* ---- staleness: the numbers a tier's ops can show */
  function nums(v, acc) {
    if (typeof v === "number") { acc.add(Math.abs(v)); return; }
    if (Array.isArray(v)) { v.forEach(x => nums(x, acc)); return; }
    if (!v || typeof v !== "object") return;
    for (const e of evalAll(v)) acc.add(Math.abs(e));
    if (v.lv in lever) acc.add(Math.abs(lever[v.lv]));
    if ("count" in v && !("mul" in v)) acc.add(1);  /* a count without mul is "1 per ..." */
    for (const k of Object.keys(v)) if (k !== "lv") nums(v[k], acc);
  }
  /* every value an amt can take (an if gives both branches; a sum every combination); [] when it reads live state */
  function evalAll(v) {
    if (typeof v === "number") return [v];
    if (!v || typeof v !== "object" || Array.isArray(v)) return [];
    if ("if" in v) return evalAll(v.then).concat(evalAll(v.else));
    if ("sum" in v) { let r = [0]; for (const x of v.sum) { const e = evalAll(x); if (!e.length) return []; const n = []; for (const a of r) for (const b of e) n.push(a + b); r = n.slice(0, 64); } return r; }
    const e = evalAmt(v); return e == null ? [] : [e];
  }
  function evalAmt(v) {
    if (typeof v === "number") return v;
    if (!v || typeof v !== "object") return null;
    if ("lv" in v) { const b = lever[v.lv]; if (typeof b !== "number") return null; const m = "mul" in v ? evalAmt(v.mul) : 1, a = "add" in v ? evalAmt(v.add) : 0; return m == null || a == null ? null : b * m + a; }
    if ("sum" in v) { let s = 0; for (const x of v.sum) { const e = evalAmt(x); if (e == null) return null; s += e; } return s; }
    return null;
  }
  function textNums(s) { return s ? (String(s).match(/\d+/g) || []).map(Number) : []; }
  function stale(kind, id, slot, text, opsList, entry, extra) {
    if (!text) return;
    const acc = new Set(); nums(opsList, acc);
    for (const l of (entry.text_levers || []).concat(extra.levers || [])) { if (!(l in lever)) ERR.push(kind + " " + id + ": text_levers unknown lever " + l); else acc.add(Math.abs(lever[l])); }
    const ta = entry.text_amts; const tl = Array.isArray(ta) ? ta : ta && ta[slot] ? ta[slot] : [];
    for (const a of tl) { const e = evalAmt(walkAmt(a, extra.tier || 0, kind + " " + id + ".text_amts")); if (e == null) ERR.push(kind + " " + id + ": text_amts not evaluable"); else acc.add(Math.abs(e)); }
    for (const n of extra.nums || []) if (typeof n === "number") acc.add(Math.abs(n));
    const fixed = entry.text_fixed || {};
    const known = (entry.text_known_stale || {})[slot] || {};
    for (const n of textNums(text)) {
      if (String(n) in known) { STALE_KNOWN.push(kind + " " + id + " " + slot + " " + n + ": " + known[String(n)]); continue; }
      if (acc.has(n) || String(n) in fixed) continue;
      ERR.push("STALE " + kind + " " + id + " " + slot + ": text number " + n + " is in no op param, lever or text_fixed (" + String(text).slice(0, 90) + ")");
    }
  }
  function mojibake(kind, id, obj) { const s = JSON.stringify(obj); if (MOJIBAKE.test(s)) ERR.push("MOJIBAKE " + kind + " " + id); }

  /* ---- cards (+ the U_* rows from uniques.ops.json) */
  const CO = load("cards.ops.json"), UO = load("uniques.ops.json"), JO = load("junk.ops.json").junk, PWO = load("powers.ops.json").powers;
  const junkRow = {}; for (const r of D["junk.json"].junk) junkRow[r.id] = r;
  const riders = {}; for (const k of Object.keys(CO.riders)) riders[k] = CO.riders[k];
  for (const c of cards) {
    const uq = c.id.startsWith("U_"); const ue = UO.uniques[c.id];
    const e = uq ? (ue ? Object.assign({}, ue, { ops: ue.card }) : null) : CO.cards[c.id];
    /* what else the card's text describes: a unique's power rows, a junk card's in-hand rule */
    const pw = !uq && c.kind === "POWER" ? PWO[c.id] : null;
    const side = uq && ue ? ue.power : c.junk && JO[c.id] ? JO[c.id].ops : pw ? pw.power : [];
    const sideE = c.junk && JO[c.id] ? JO[c.id] : {};
    const jr = junkRow[c.id]; const jl = jr ? (typeof jr.levers === "string" ? jr.levers.split(/,\s*/) : jr.levers || []) : [];
    if (!e) { ERR.push("card " + c.id + ": $fn " + (c.code && c.code.fn) + " has no ops entry"); continue; }
    if (c.has_ok_rule && !uq && !e.ok && !e.ok_note) ERR.push("card " + c.id + ": $fn " + c.code.ok + " has no ok list");
    const out = {};
    TIERS.forEach((tn, t) => {
      let L = expand(e.ops, t, "card " + c.id + "." + tn);
      if (t === 2 && c.up2_rider) { if (!riders[c.up2_rider]) ERR.push("card " + c.id + ": unknown rider " + c.up2_rider); else L = L.concat(expand(riders[c.up2_rider], 2, "rider " + c.up2_rider)); }
      out[tn] = L;
      const ok = e.ok ? walkCond(e.ok, t, "card " + c.id + ".ok") : [];
      const uqCost = uq && c.unique_def && c.unique_def.cost ? [c.unique_def.cost.n] : [];
      const thm = e.tgt_hp_max != null ? walkAmt(e.tgt_hp_max, t, "card " + c.id + ".tgt_hp_max") : null;
      const sideL = expand(side, t, "card " + c.id + ".side");
      stale("card", c.id, tn, c["text_" + tn], [L, ok, sideL, thm], Object.assign({}, sideE, e, { text_fixed: Object.assign({}, sideE.text_fixed, e.text_fixed) }), { tier: t, nums: [c.cost, c.cost_up1, c.cost_up2].concat(uqCost), levers: jl });
    });
    c.ops = out;
    if (!uq && c.kind === "POWER") { if (!pw) ERR.push("power card " + c.id + ": no entry in powers.ops.json"); else c.ops_power = expand(pw.power, 0, "card " + c.id + ".power"); }
    if (e.ok) c.ops_ok = TIERS.map((tn, t) => walkCond(e.ok, t, "card " + c.id + ".ok"));
    if (e.tags) c.ops_tags = e.tags.slice();
    if (e.tgt_hp_max != null) c.ops_tgt_hp_max = TIERS.map((tn, t) => walkAmt(e.tgt_hp_max, t, "card " + c.id + ".tgt_hp_max"));
    mojibake("card", c.id, c);
  }
  for (const id of Object.keys(CO.cards)) if (!cardIds.has(id)) ERR.push("cards.ops.json: unknown card " + id);
  for (const id of Object.keys(PWO)) if (!cardIds.has(id) || id.startsWith("U_")) ERR.push("powers.ops.json: not a non-unique card: " + id);

  /* ---- uniques */
  for (const u of D["uniques.json"].uniques) {
    const e = UO.uniques[u.id]; if (!e) { ERR.push("unique " + u.id + ": no ops entry"); continue; }
    const P = expand(e.power, 0, "unique " + u.id + ".power"); u.ops = { power: P };
    const cardRow = cards.find(c => c.id === u.id) || {};
    ["base", "up1"].forEach((tn, t) => stale("unique", u.id, tn, u["text_" + tn], [P, expand(e.card, t, "unique " + u.id + ".card")], e, { tier: t, nums: [u.cost_def && u.cost_def.n, cardRow.cost, cardRow.cost_up1], levers: [] }));
    stale("unique", u.id, "base", u.effect_text, [P, expand(e.card, 0, "u")], e, { nums: [], levers: [] });
    mojibake("unique", u.id, u);
  }
  /* ---- statuses */
  const SO = load("statuses.ops.json").statuses;
  for (const s of D["statuses.json"].statuses) {
    const e = SO[s.id]; if (!e) { ERR.push("status " + s.id + ": no ops entry"); continue; }
    s.ops = { base: expand(e.ops, 0, "status " + s.id) };
    stale("status", s.id, "base", s.text, s.ops.base, e, { levers: s.levers || [] }); mojibake("status", s.id, s);
  }
  /* ---- implants + build riders */
  const IO = load("implants.ops.json"), IJ = D["implants.json"];
  for (const id of Object.keys(IJ.iupb)) {
    const e = IO.iupb[id], r = IJ.iupb[id]; if (!e) { ERR.push("iupb " + id + ": $fn " + r.fn + " has no ops entry"); continue; }
    r.ops = { base: expand(e.ops, 0, "iupb " + id) }; stale("iupb", id, "base", r.tx, r.ops.base, e, { levers: [] });
  }
  for (const r of IJ.implants) {
    if (r.fw_only) continue; /* v80-2 FWPERKS: no old-core rule, no ops */
    const e = IO.implants[r.id]; if (!e) { ERR.push("implant " + r.id + ": no ops entry"); continue; }
    r.ops = { base: expand(e.ops, 0, "implant " + r.id) }; stale("implant", r.id, "base", r.text, r.ops.base, e, { levers: [] });
    if (r.build && IJ.iupb[r.build] && IJ.iupb[r.build].ops) stale("implant", r.id, "plus", r.plus, IJ.iupb[r.build].ops.base, {}, { levers: [] });
    mojibake("implant", r.id, r);
  }
  /* ---- junk */
  /* JO loaded with the cards */
  for (const r of D["junk.json"].junk) {
    const e = JO[r.id]; if (!e) { ERR.push("junk " + r.id + ": no ops entry"); continue; }
    r.ops = { base: expand(e.ops, 0, "junk " + r.id) };
    for (const f of ["text", "why"]) stale("junk", r.id, "base", r[f], r.ops.base, e, { levers: typeof r.levers === "string" ? r.levers.split(/,\s*/) : r.levers || [], nums: [r.cost] });
    mojibake("junk", r.id, r);
  }
  /* ---- protocols */
  const PO = load("protocols.ops.json");
  for (const r of D["protocols.json"].types) {
    const e = PO.types[r.id]; if (!e) { ERR.push("protocol " + r.id + ": no ops entry"); continue; }
    r.ops = { proto: expand(e.proto, 0, "protocol " + r.id + ".proto"), fire: expand(e.fire, 0, "protocol " + r.id + ".fire"), passive: expand(e.passive, 0, "protocol " + r.id + ".passive") };
    stale("protocol", r.id, "protocol_text", r.protocol_text, [r.ops.proto, r.ops.passive], e, { levers: [] });
    stale("protocol", r.id, "fire_text", r.fire_text, [r.ops.fire, r.ops.passive], e, { levers: [] });
    mojibake("protocol", r.id, r);
  }
  D["protocols.json"].wheel_rows = { retake: expand(PO.wheel_rows.retake, 0, "protocol wheel retake") };
  /* ---- plan steps + boss variants */
  const QO = load("plan_steps.ops.json"), PJ = D["plans.json"];
  for (const r of PJ.steps) { const e = QO.steps[r.id]; if (!e) { ERR.push("plan step " + r.id + ": no ops entry"); continue; } r.ops = { base: expand(e.ops, 0, "step " + r.id) }; }
  for (const id of Object.keys(QO.steps)) if (!PJ.steps.some(r => r.id === id)) ERR.push("plan_steps.ops.json: unknown step " + id);
  const VV = {};
  for (const k of Object.keys(QO.variants)) { const e = QO.variants[k]; const o = { name: e.name, every: walkAmt(e.every, 0, "variant " + k + ".every") };
    if (e.if) o.if = walkCond(e.if, 0, "variant " + k + ".if"); if (e.append_step) { if (!QO.steps[e.append_step]) ERR.push("variant " + k + ": unknown step"); o.append_step = e.append_step; }
    o.ops = expand(e.ops || [], 0, "variant " + k); for (const l of e.text_levers || []) if (!(l in lever)) ERR.push("variant " + k + ": unknown lever " + l); VV[k] = o; }
  PJ.boss_variants = VV;
  /* ---- raid kinds (slice S1x): talents, traits, synergies, weapons, mods, devices, units, doctrines, chains, emplacements, roles.
     Raid levers prefer the raid domain (7 ids exist in two domains). Every row names its ops (or an empty list) and the page place. */
  lever = leverRaid;
  const txt = x => (x && typeof x === "object" ? x.text : x);
  const flat = o => Object.keys(o).map(k => o[k]);
  const rowNums = (r, keys) => keys.map(k => r[k]).filter(x => typeof x === "number");
  /* slots: [[slot, entry key, text]]; one stale check per slot over the union of the row's op lists */
  function raid(kind, rows, ents, idOf, slotsOf, numsOf, setOps) {
    for (const r of rows) {
      const id = idOf(r), e = ents[id];
      if (!e) { ERR.push(kind + " " + id + ": no ops entry"); continue; }
      if (!Array.isArray(e.engine) || !e.engine.length) ERR.push(kind + " " + id + ": engine place missing");
      const sl = slotsOf(r), ops = {};
      for (const [slot, key] of sl) ops[slot] = expand(e[key], 0, kind + " " + id + "." + slot);
      for (const [slot, key, text] of sl) if (text) stale(kind, id, slot, txt(text), ["base", "star3", "star4"].includes(slot) ? ["base", "star3", "star4"].slice(0, ["base", "star3", "star4"].indexOf(slot) + 1).map(k => ops[k]) : flat(ops), e, { nums: numsOf ? numsOf(r, slot) : [], levers: [] });
      setOps(r, ops); mojibake(kind, id, r);
    }
    for (const id of Object.keys(ents)) if (!rows.some(r => idOf(r) === id)) ERR.push(kind + ": ops entry for unknown id " + id);
  }
  const TO = load("talents.ops.json").talents, RO = load("traits.ops.json");
  raid("talent", D["talents.json"].talents, TO, r => r.id, r => [["base", "ops", r.tx]], null, (r, o) => { r.ops = o; });
  raid("trait", D["traits.json"].traits, RO.traits, r => r.id, r => [["base", "ops", r.tx]], null, (r, o) => { r.ops = o; });
  raid("synergy", D["traits.json"].synergies, RO.synergies, r => r.id, r => [["base", "ops", r.tx]], null, (r, o) => { r.ops = o; });
  const WN = ["cost", "shots", "damage", "reach", "wall", "blast", "spikes", "jam", "slick", "pay"];
  raid("weapon", D["weapons.json"].weapons, load("weapons.ops.json").weapons, r => r.id,
    r => [["base", "base", r.text], ["star3", "star3", r.star3_rider && r.star3_rider.tx], ["star4", "star4", r.star4_rider && r.star4_rider.tx]], (r, slot) => rowNums(r, WN).concat(slot === "star3" ? [3] : slot === "star4" ? [4] : []), (r, o) => { r.ops = o; });
  raid("mod", D["mods.json"].mods, load("mods.ops.json").mods, r => r.id, r => [["base", "ops", r.tx]], r => rowNums(r, ["cost", "rar"]), (r, o) => { r.ops = o; });
  const DO = load("devices.ops.json");
  raid("device", D["devices.json"].devices, DO.devices, r => r.id, r => [["base", "ops", r.tx]], r => rowNums(r, ["rar"]).concat([lever[r.hp], lever[r.cost]]), (r, o) => { r.ops = o; });
  const LE = D["devices.json"].link_effects, LEK = Object.keys(LE);
  raid("link_effect", LEK.map(k => Object.assign({ key: k }, LE[k])), DO.link_effects, r => r.key, r => [["base", "ops", r.tx]], null, (r, o) => { LE[r.key].ops = o; });
  raid("unit", D["units.json"].units, load("units.ops.json").units, r => r.id, r => [["base", "ops", r.tx], ["tell", "ops", r.tell]], r => rowNums(r, ["spd", "br", "smash", "armor", "hp_value"]), (r, o) => { r.ops = { base: o.base }; });
  raid("doctrine", D["doctrines.json"].doctrines, load("doctrines.ops.json").doctrines, r => r.id, r => [["base", "ops", r.tx]], null, (r, o) => { r.ops = o; });
  raid("chain", D["chains.json"].chains, load("chains.ops.json").chains, r => r.id, r => [["base", "ops", r.text]], null, (r, o) => { r.ops = o; });
  const EJ = D["emplacements.json"], EO = load("emplacements.ops.json").emplacements; EJ.ops = {};
  raid("emplacement", EJ.kinds.map(k => ({ id: k })), EO, r => r.id, r => [["asset", "asset", EJ.asset_text[r.id]], ["slot", "slot", EJ.slot_text[r.id]]], null, (r, o) => { EJ.ops[r.id] = o; });
  const RLJ = D["roles.json"], RLO = load("roles.ops.json").roles;
  raid("role", Object.keys(RLJ.roles).map(k => ({ id: k })), RLO, r => r.id, r => [["base", "ops", null]], null, (r, o) => { RLJ.roles[r.id].ops = o; });
  if (ERR.length) throw new Error("EXPORT FAILED: ops merge, " + ERR.length + " problem(s):\n  " + ERR.join("\n  "));
  return { used, stale_known: STALE_KNOWN, vocabulary: V };
}

const FILES = ["levers.json", "cards.json", "uniques.json", "statuses.json", "implants.json", "junk.json", "protocols.json", "plans.json", "talents.json", "traits.json", "weapons.json", "mods.json", "devices.json", "units.json", "doctrines.json", "chains.json", "emplacements.json", "roles.json"];
module.exports = { mergeOps, FILES };

if (require.main === module) {
  const DATA = path.join(HERE, "data"); const D = {};
  for (const f of FILES) D[f] = JSON.parse(fs.readFileSync(path.join(DATA, f), "utf8"));
  const r = mergeOps(D);
  console.log("ops merge ok; ops used:", Object.keys(r.used).length, "; known stale texts:", r.stale_known.length);
  for (const s of r.stale_known) console.log("KNOWN STALE", s);
  if (process.argv.includes("--write")) { for (const f of FILES) if (f !== "levers.json") fs.writeFileSync(path.join(DATA, f), JSON.stringify(D[f], null, 1) + "\n"); }
}
