#!/usr/bin/env node
/* Power Growth Audit v2 (2026-12-01): per-object dump of game-v2's current power growers on the tag template.
   Read-only on the prototype tree. Usage:
     node audit_v2_dump.js <game-v2 checkout> <out.jsonl>
   One line per object: type, id, name, class, rarity, family, scope, hook, makes (states / verbs), reads (families it
   names, via the prototype's own tags_derive.readsOf), ref builds (builds.json / rbuilds.json by id), text. */
"use strict";
const fs = require("fs"), path = require("path");
const G = process.argv[2], OUT = process.argv[3];
const EXP = path.join(G, "tools", "proto_web", "export");
const TD = require(path.join(EXP, "tags_derive.js"));
const D = f => JSON.parse(fs.readFileSync(path.join(EXP, "data", f + ".json"), "utf8"));
const cards = D("cards"), uq = D("uniques"), imp = D("implants"), wpn = D("weapons"), tal = D("talents"), tw2 = D("talent_wheel2"),
  doc = D("cell_doctrine"), asr = D("assists"), builds = D("builds"), rbuilds = D("rbuilds");

/* reference builds an id sits in */
const inB = {};
const put = (id, b) => { (inB[id] = inB[id] || new Set()).add(b); };
for (const b of builds.builds) for (const k of ["cards", "imps", "tal", "payoff", "scaling", "setup", "answers"]) for (const id of b[k] || []) put(id, "fight:" + b.id);
for (const b of rbuilds.rbuilds) for (const k of ["tal", "wpn", "syn", "mod", "dev", "tr"]) for (const id of b[k] || []) put(id, "raid:" + b.id);

/* states / verbs an ops tree makes */
function makes(ops) {
  const st = new Set(), verbs = new Set();
  const walk = x => {
    if (Array.isArray(x)) return x.forEach(walk);
    if (!x || typeof x !== "object") return;
    if (x.op) { verbs.add(x.op); if (x.st) st.add(x.st); if (x.status) st.add(x.status); if (x.kind && x.op.startsWith("charge")) st.add("CHARGED:" + x.kind); }
    for (const v of Object.values(x)) if (v && typeof v === "object") walk(v);
  };
  walk(ops);
  return { states: [...st].sort(), ops: [...verbs].sort() };
}
const fam = r => (r && r.family) || [];
const reads = o => { try { const r = TD.readsOf(o); return [...r.family].sort(); } catch (e) { return ["?"]; } };
const rows = [];
const add = (type, id, name, row, text, extra) => {
  const m = makes(row.ops || row);
  rows.push(Object.assign({ type, id, name, cls: row.class || (row.classes || []).join("/") || "", rarity: row.rarity5 || row.rarity || row.grower_tier || "",
    family: fam(row), scope: row.scope || "", hook: row.hook || null, makes: m.states, ops: m.ops, reads: reads(row), builds: [...(inB[id] || [])].sort(), text }, extra || {}));
};
for (const c of cards.cards) add(c.junk ? "JUNK" : "CARD", c.id, c.name, c, c.text_base, { cost: c.cost, kind: c.card_kind, in_pool: c.in_pool, up2: c.up2_rider || null });
for (const u of uq.uniques) add("UNIQUE", u.id, u.name || u.n || u.id, u, u.text || u.tx || u.text_base || "");
for (const i of imp.implants) add("IMPLANT", i.id, i.name, i, i.text, { price: i.price_credits, carrier: i.carrier, plus: i.plus });
const talOps = {}; for (const t of tal.talents) talOps[t.id] = t;
for (const r of tw2.rows) {
  const old = talOps[r.id] || talOps[r.cross_of] || {};
  add("TALENT", r.id, r.display_name, Object.assign({}, old, { class: r.class_id || "ANY", grower_tier: r.kind }), "N: " + r.text_netrun + " | R: " + r.text_raid,
    { kind2: r.kind, bench: !!r.bench_major, cross_of: r.cross_of || null, plus_to: r.plus_to || null });
}
for (const d of doc.rows) add("CELL_DOCTRINE", d.proto_id, d.display_name, d, d.text, { campaign_tag: d.campaign_tag });
for (const a of asr.rows) add("ASSIST", a.id, a.class + " assist", a, a.netrun_line, {});
for (const w of wpn.weapons) add("WEAPON", w.id, w.name, w, w.text, { roles: w.roles, fire: w.fire_pattern, dtype: w.damage_type, dtags: w.damage_tags, strong_vs: w.strong_vs, rare: w.rarity, s3: w.star3_rider && w.star3_rider.tx, new: !!w.new_1201 });
fs.writeFileSync(OUT, rows.map(r => JSON.stringify(r)).join("\n") + "\n");
const by = {}; for (const r of rows) by[r.type] = (by[r.type] || 0) + 1;
console.log("rows", rows.length, JSON.stringify(by));
