#!/usr/bin/env node
/* G4 counts (page v71-1): free implants per netrun, implants bought per campaign, implants per operative lifetime, with implFree2 0 (the v70-1 rule) and 1 (G4), the same bot campaigns.
   COUNTS ONLY (designer: no win-rate benches here).   node tools/proto_web/export/g4_counts.js [seeds=1,2,3,4,5,6,7,8] [minutes=25]
   One process, seeds in order, until the time budget is spent (a seed runs both levers; a seed is reported only when both finished). */
"use strict";
const path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.FCS.bot = 1;
const seeds = (process.argv[2] || "1,2,3,4,5,6,7,8").split(",").map(Number), budget = (+process.argv[3] || 25) * 60000, t0 = Date.now();
function run(sd, lever) { X.CL.implFree2 = lever; const C = X.newCampaign(sd); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6])) X.doMove(C, m);
  const nets = new Map(); let n = 0; const own = {}; let bought = 0, free = 0, start = 0, other = 0; const ops = new Set(C.crew.map(o => o.id));
  const oldPre = X.DEV.LOG.pre, oldPost = X.DEV.LOG.post;
  X.DEV.LOG.pre = (Cc, id) => ({ screen: Cc.screen, ids: Cc.imps.slice(), ref: Cc.run || (Cc.D && Cc.D.hq ? Cc.D : null) });
  X.DEV.LOG.post = function (Cc, id, ok, p) { if (ok && p && Cc.imps.length > p.ids.length) for (const k of Cc.imps) { if (p.ids.includes(k)) continue; const o = Cc.impOwn ? Cc.impOwn[k] : 0; own[o] = (own[o] || 0) + 1;
      if (/^imp:|^implant$/.test(id)) { free++; if (p.ref) { if (!nets.has(p.ref)) nets.set(p.ref, 0); nets.set(p.ref, nets.get(p.ref) + 1) } } else if (/^buyimp:/.test(id) || (p.screen === "nreward")) bought++; else if (p.screen === "pick" || /^start|^op:/.test(id)) start++; else other++ }
    return oldPost.apply(this, arguments) };
  let err = null; try { X.CMA_BOT.runOne(sd, { C }) } catch (e) { err = String(e.stack).split("\n").slice(0, 2).join(" | ") } X.DEV.LOG.pre = oldPre; X.DEV.LOG.post = oldPost;
  const runs = C.streetLog ? C.streetLog.length : nets.size; const per = [...nets.values()]; const op = Object.values(own);
  return { sd, lever, result: C.result, err, free, start, bought, other, netrunsWithFree: per.length, maxPerNet: per.reduce((a, b) => Math.max(a, b), 0), streets: runs, opMean: op.length ? op.reduce((a, b) => a + b, 0) / op.length : 0, opMax: op.reduce((a, b) => Math.max(a, b), 0), ops: op.length, fights: C.fights.length }; }
const out = [];
for (const sd of seeds) { if (Date.now() - t0 > budget) { console.log("budget spent before seed " + sd); break; } const a = run(sd, 0), b = run(sd, 1); out.push([a, b]); console.log(JSON.stringify(a)); console.log(JSON.stringify(b)); }
const S = (L, f) => L.reduce((s, r) => s + f(r), 0), N = out.length;
if (N) { const row = i => { const L = out.map(p => p[i]); return { seeds: N, free_per_street: +(S(L, r => r.free) / Math.max(1, S(L, r => r.streets))).toFixed(2), free_total: S(L, r => r.free), streets: S(L, r => r.streets), max_free_in_one_netrun: Math.max(...L.map(r => r.maxPerNet)), bought_per_campaign: +(S(L, r => r.bought) / N).toFixed(2), start_pair_per_campaign: +(S(L, r => r.start) / N).toFixed(2), per_operative_mean: +(S(L, r => r.opMean) / N).toFixed(2), per_operative_max: Math.max(...L.map(r => r.opMax)), other: S(L, r => r.other), errors: L.filter(r => r.err).length } };
  console.log("BEFORE (implFree2 0): " + JSON.stringify(row(0))); console.log("AFTER  (implFree2 1): " + JSON.stringify(row(1))); }
console.log("done in " + Math.round((Date.now() - t0) / 1000) + " s");
