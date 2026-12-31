#!/usr/bin/env node
/* Slice S7 part 2 (Campaign B port): page probes of the raid planning moves, read from the page WITHOUT changing it.
     node tools/proto_web/export/raid_plan_fixture.js [out dir, default tests/fixtures/b_campaign]
   Writes raid_plan.json: the campaign goldens are replayed from move 0 (the page's bots at the pseudo-moves, as
   replay_golden.js does); at every `bot:raid_setup`, on the raid state before the bot and after it, a set of planning
   moves (buy, reroll, sell, equip, unequip, merge, place, bench, talent, rare, mbuy, mfit, mstrip, train, fort, dbuy,
   dplace, dpick, clay; legal and refused ones) is applied one at a time through the page's own move entry (doMove0 on
   the raid screen) to a copy of that state: `cases` = {state (index into `states`), move, ok, after (the top-level keys
   of the raid state a legal move changed, with their new values; every other key is unchanged)}. A crafted copy of the
   state after the bot (three star-1 copies of a shop weapon, then also of the crew's starter) carries the merge cases.
   At most CAP cases per state. The Godot test applies the same move to the same state and compares. */
const CAP = 40;
"use strict";
const fs = require("fs"), path = require("path"), VM = require("vm");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_campaign");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage,startRun,digestOf,canon};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
const RG = M.exports;
function plain(v) {
  if (v === null || v === undefined) return null;
  if (typeof v === "function") return undefined;
  if (Array.isArray(v)) return v.map(x => { const y = plain(x); return y === undefined ? null : y });
  if (typeof v === "object") { const r = {}; for (const k of Object.keys(v).sort()) { if (k === "gk") continue; const y = plain(v[k]); if (y !== undefined) r[k] = y } return r }
  if (typeof v === "number" && !Number.isFinite(v)) return null;
  return v;
}
/* the moves tried on one state: every shop slot, a few of each weapon / operative / device move, a few refusals */
function movesFor(s, AM) {
  const m = [];
  (s.shop || []).forEach((k, i) => m.push("buy:" + i));
  m.push("buy:9", "reroll");
  /* SY3 (v40): on a docking raid, dock each held weapon on its first two sockets and one far cell, undock it, and place a beacon (refused) */
  if (AM.dockOn(s)) for (const w of s.wpns.filter(x => x.hold !== null).slice(0, 3)) { const o = s.ops.find(x => x.id === w.hold); const sk = AM.socketsOf(s, o);
    for (const n of sk.slice(0, 2)) m.push("dock:" + w.id + "@" + n); m.push("dock:" + w.id + "@0", "undock:" + w.id, "place:" + o.id + "@" + AM.GR(s).spotCells[0]) }
  for (const w of s.wpns.slice(0, 6)) { m.push("sell:" + w.id); if (w.hold !== null) m.push("unequip:" + w.id); for (const o of s.ops.slice(0, 2)) m.push("equip:" + w.id + ":" + o.id) }
  const seen = new Set(); for (const w of s.wpns) { const key = w.k + ":" + w.st; if (!seen.has(key)) { seen.add(key); m.push("merge:" + key) } }
  for (const o of s.ops) { m.push("train:" + o.id, "bench:" + o.id); if (o.offers && o.offers.length) m.push("talent:" + o.id + "@0", "talent:" + o.id + "@2", "talent:" + o.id + "@7") }
  m.push("rare", "fort", "train:99");
  (s.mshop || []).forEach((k, i) => m.push("mbuy:" + i));
  (s.dshop || []).forEach((k, i) => m.push("dbuy:" + i));
  for (const x of (s.minv || []).slice(0, 2)) for (const w of s.wpns.slice(0, 2)) m.push("mfit:" + x.id + "@" + w.id);
  for (const w of s.wpns) if (w.mod) m.push("mstrip:" + w.id);
  for (const d of s.dev) m.push("dpick:" + d.id);
  const g = AM.GR(s); const road = g.cells.filter(c => c.road && !c.hq && c.entry < 0).map(c => c.id);
  for (const c of road.slice(0, 2)) m.push("clay:" + c);
  for (const d of s.dinv.slice(0, 2)) for (const c of road.slice(1, 3)) m.push("dplace:" + d.id + "@" + c);
  for (const o of s.ops.slice(0, 2)) for (const c of g.spotCells.slice(0, 2)) m.push("place:" + o.id + "@" + c);
  return m;
}
const CG = path.join(HERE, "data", "golden", "campaigns");
const states = [], cases = [];
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed); const AM = c.AM;
  const probe = (label) => {
    const C = c.CMA.C, orig = AM.clone(C.rs), moves0 = C.moves, undo0 = C.rundo, log0 = C.rlog;
    const run = (base, lab, list) => {
      const si = states.length; const pb = plain(base); states.push({ label: lab, state: pb }); let n = 0, nOk = 0;
      for (const mv of list) {
        C.rs = AM.clone(base); C.rundo = []; C.rlog = [];
        let ok = false; try { ok = !!VM.runInContext("doMove0(CMA.C," + JSON.stringify(mv) + ")", c) } catch (e) { ok = "throw" }
        if (ok === "throw") continue;
        if (n >= CAP || (!ok && n - nOk >= CAP / 2)) continue;
        let after = null; if (ok) { const pa = plain(C.rs); after = {}; for (const k of new Set([...Object.keys(pa), ...Object.keys(pb)])) if (JSON.stringify(pa[k]) !== JSON.stringify(pb[k])) after[k] = pa[k] === undefined ? null : pa[k] }
        cases.push({ state: si, move: mv, ok, after }); n++; if (ok) nOk++;
      } };
    run(orig, label, movesFor(orig, AM));
    if (/after$/.test(label) && orig.ops.length) {
      const k0 = (orig.shop || []).find(Boolean); const sw = orig.wpns.find(w => w.own);
      for (const key of [k0, sw && sw.k].filter(Boolean)) { const s2 = AM.clone(orig); for (let j = 0; j < 3; j++) s2.wpns.push({ id: s2.wid++, k: key, st: 1, hold: null }); s2.credits += 20;
        run(s2, label + " crafted merge " + key, ["merge:" + key + ":1", "merge:" + key + ":2", "merge:" + key + ":0", "sell:" + (s2.wid - 1), "equip:" + (s2.wid - 1) + ":" + s2.ops[0].id]) }
      /* SY4b: the v42 campaigns fit no mod, so a crafted copy gives the first weapon the first shop mod (strip it, twice) */
      const mk = (orig.mshop || []).find(Boolean) || ((orig.minv || [])[0] || {}).k;
      if (mk && orig.wpns.length && !orig.wpns.some(w => w.mod)) { const s3 = AM.clone(orig); s3.wpns[0].mod = mk; s3.credits += 20;
        run(s3, label + " crafted mod " + mk, ["mstrip:" + s3.wpns[0].id, "mstrip:" + s3.wpns[0].id + "9"]) } }
    C.rs = orig; C.moves = moves0; C.rundo = undo0; C.rlog = log0;
  };
  for (let i = 0; i < g.moves.length; i++) {
    const m = g.moves[i];
    if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c); continue }
    if (m === "bot:raid_setup") { probe(f + " move " + i + " before");
      const B = AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) }
      probe(f + " move " + i + " after"); continue }
    const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(f + ": move " + i + " refused: " + m);
  }
}
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "raid_plan.json"), JSON.stringify({ about: "raid planning-move probes of slice S7 part 2, written by tools/proto_web/export/raid_plan_fixture.js; do not edit", states, cases }) + "\n");
const by = {}; for (const x of cases) { const a = x.move.split(":")[0]; by[a] = by[a] || [0, 0]; by[a][x.ok ? 0 : 1]++ }
console.log("wrote", states.length, "states,", cases.length, "cases:", JSON.stringify(by));
