#!/usr/bin/env node
/* SY6b (Campaign B port, prototype v47 raid routes): route probes for the Godot route tests, read from the page WITHOUT
   changing it (the loaded copy only; hook_proof.js unaffected).
     node tools/proto_web/export/route_fixture.js [out file, default tests/fixtures/b_raid/routes.json]
   For every golden raid with a route (data/golden/raids, levers applied) and every raid inside the campaign goldens:
   - begin: at each raid briefing of stop 1, the plain campaign snapshot the raid side reads (as raid_fixture.js site_raids)
     and the page's routeStops(target) (= C.rctx.stops);
   - next: at each `continue` that moves a fallen stop on (routeNext), the raid state and the last round (C.rev.units)
     before it, the evacuation flag, and after it the carry, the stop log, the used supporters and the fallen sites;
   - stop: at the `deploy` of each later stop, the page's raidSeed, the AM.newState arguments and raw state, and the raid
     state right after deploy (applyCarry's units and waves), plus the moves after that deploy up to the next deploy or the
     aftermath (for test_raid_golden's stop replay).
   The Godot tests (tests/unit/test_raid_route.gd, test_raid_golden.gd) compare the port's RaidRoute against these. */
"use strict";
const fs = require("fs"), path = require("path"), VM = require("vm");
const cgLayout = require("./cg_layout.js");
/* SY10: a stop played on a city grid (gspec.cg) carries that grid as gspec.generated (cg_layout.js) so the Godot replay builds the same grid */
const withCg = (st, AMx) => { if (st.gspec && st.gspec.cg) { const L = cgLayout(AMx, st.gspec); st.gspec.generated = { id: L.id, name: L.name, W: L.W, H: L.H, hq: L.hq, paths: L.paths, sites: L.sites, noBuild: L.noBuild, spur: L.spur } } return st };
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_raid", "routes.json");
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
const snapOf = c => { const C = c.CMA.C, S = VM.runInContext("stn(CMA.C)", c);
  return plain({ heat: C.heat, st: C.rctx.st, purge: !!C.rctx.purge, raidNo: (C.rctx && C.rctx.raidNo) || C.raids.length + 1, away: C.rctx.awayCs || null,
    city: { nCh: C.city.nCh, ourRow: C.city.ourRow, sites: C.city.sites.map(s => ({ id: s.id, col: s.col, row: s.row, state: s.state, claimedAt: s.claimedAt || 0 })) },
    launches: S.launches, at: S.at, crew: C.crew.map(o => ({ id: o.id, cs: o.cs })), supUsed: (C.rctx.supUsed || []).slice() }) };
const lvOf = c => plain(VM.runInContext("({routeMaxStops:CL.routeMaxStops,routeLeakCarry:CL.routeLeakCarry,routeCarryPct:CL.routeCarryPct,routeNextWavePct:CL.routeNextWavePct,routeMinRounds:CL.routeMinRounds,routeRule:CL.routeRule})", c));
const begins = [], nexts = [], stops = [];
/* one run: `apply(i)` plays move i; the probes look at the page before and after each move */
function probeRun(c, label, moves, apply) {
  let stopRec = null;
  for (let i = 0; i < moves.length; i++) {
    const m = moves[i]; const C = c.CMA.C;
    const pre = { screen: C.screen, idx: C.rctx && C.rctx.stops ? C.rctx.stopIdx : -1, had: !!(C.rctx && C.rctx.stops) };
    let preRaid = null;
    if (m === "continue" && C.screen === "raid" && C.rs && C.rs.result && C.rctx && C.rctx.stops) preRaid = { rs: plain(C.rs), rev: C.rev ? plain(C.rev.units) : null, evacd: !!C.rctx.evacd };
    if (/^evac:/.test(m) && C.screen === "brief" && C.rctx && C.rctx.stops) preRaid = { rs: null, rev: null, evacd: true };
    let calls = [];
    const AM = c.AM, orig = AM.newState;
    const isDep = /^deploy(:|$)/.test(m) && C.screen === "brief" && C.rctx && C.rctx.stops && C.rctx.stopIdx > 0;
    if (isDep) AM.newState = function (seed, opt) { const s = orig.call(this, seed, opt); calls.push({ seed, opt: plain(JSON.parse(JSON.stringify(opt || {}))), raw: plain(s) }); return s };
    const raidSeed = isDep ? VM.runInContext("raidSeed(CMA.C)", c) : null;
    const ok = apply(i);
    AM.newState = orig;
    if (ok === false) throw new Error(label + ": move " + i + " refused: " + m);
    const C2 = c.CMA.C;
    if (stopRec && (isDep || C2.screen === "after")) { stopRec.moves_end = i; stopRec = null }
    if (C2.rctx && C2.rctx.stops && !pre.had && C2.screen === "brief") begins.push({ label: label + " move " + i, snap: snapOf(c), stops: C2.rctx.stops.slice(), lv: lvOf(c) });
    if (preRaid && C2.screen === "brief" && C2.rctx && C2.rctx.stops && C2.rctx.stopIdx > pre.idx)
      nexts.push({ label: label + " move " + i, lv: lvOf(c), pre: preRaid, carry: plain(C2.rctx.carry), slog: plain(C2.rctx.slog), sup_used: C2.rctx.supUsed.slice(), fell: C2.rctx.fell.slice(), stop_idx: C2.rctx.stopIdx, stops: C2.rctx.stops.slice(),
        snap: snapOf(c), target: C2.rctx.sr.target, kind: C2.rctx.sr.kind, sr_why: C2.rctx.sr.why });
    if (isDep && calls.length) { const last = calls[calls.length - 1];
      stopRec = { label: label + " move " + i, file: label, at: i, raid_seed: raidSeed, stop_idx: C2.rctx.stopIdx, carry: plain(C2.rctx.carry), lv: lvOf(c), new_state: last, start: withCg(plain(C2.rs), c.AM),
        site_raid: C2.rctx.route.sr ? plain({ kind: C2.rctx.route.sr.kind, target: C2.rctx.route.sr.target, why: C2.rctx.route.sr.why, n: C2.rctx.route.sr.n, core: C2.rctx.route.sr.core, lanes: C2.rctx.route.sr.lanes.map(l => [l.side, l.from, !!l.far]) }) : null };
      stops.push(stopRec) }
  }
}
const GOLD = path.join(HERE, "data", "golden", "raids");
for (const f of fs.readdirSync(GOLD).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(GOLD, f), "utf8"));
  const c = RG.loadPage(); RG.startRun(c, g.scenario || g.spec, g.levers);
  if (!c.CMA.C.rctx || !c.CMA.C.rctx.stops) { /* the briefing is open at the start: a stop-1 begin probe */ }
  else begins.push({ label: f + " start", snap: snapOf(c), stops: c.CMA.C.rctx.stops.slice(), lv: lvOf(c) });
  probeRun(c, f, g.moves, i => { const r = c.CMA.move(g.moves[i]); return (r && typeof r === "object") ? r.ok !== false : !!r });
}
const CG = path.join(HERE, "data", "golden", "campaigns");
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); if (g.levers) require("vm").runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* SY9: header levers of a stress golden */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed);
  probeRun(c, f, g.moves, i => { const m = g.moves[i];
    if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c); return true }
    if (m === "bot:raid_setup") { const B = c.AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) } return true }
    const r = c.CMA.move(m); return (r && typeof r === "object") ? r.ok !== false : !!r });
}
fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, JSON.stringify({ about: "v47 raid route probes (slice SY6b), written by tools/proto_web/export/route_fixture.js from the golden raids and campaigns; do not edit", begins, nexts, stops }) + "\n");
console.log("wrote", begins.length, "begins,", nexts.length, "stop transitions,", stops.length, "later stops to", OUT);
