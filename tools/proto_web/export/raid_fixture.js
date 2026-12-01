#!/usr/bin/env node
/* Slice S6 (Campaign B port): raid fixtures for the Godot raid tests, read from the page WITHOUT changing it (no page hooks:
   AM.newState is wrapped on the loaded copy only; hook_proof.js unaffected).
     node tools/proto_web/export/raid_fixture.js [out dir, default tests/fixtures/b_raid]
   Writes raids.json, campaign_rounds.json and (S6b) site_raids.json. raids.json: for every golden raid (data/golden/raids, in file order)
   - file, the golden file name;
   - new_state: {seed, opt} = the arguments the page's makeRaid passed to AM.newState on the `deploy` move, and `raw` = the state AM.newState
     returned (before makeRaid's campaign-side adjustments: station auto-place, site-raid trim, hp scaling, deploy's credits);
   - start: the raid state right after `deploy` (what the Godot raid starts from; the campaign side that builds it is slice S7);
   - moves: the golden's moves after `deploy` (place / dplace / round / continue / relic).
   The Godot test (tests/unit/test_raid_golden.gd) injects `start`, replays `moves` and compares the golden's own digests. */
"use strict";
const fs = require("fs"), path = require("path");
const cgLayout = require("./cg_layout.js");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_raid");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage,startRun,digestOf,canon};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
const RG = M.exports;
/* a plain JSON copy of a raid state: functions and the grid cache key dropped, keys sorted (stable bytes) */
function plain(v) {
  if (v === null || v === undefined) return null;
  if (typeof v === "function") return undefined;
  if (Array.isArray(v)) return v.map(x => { const y = plain(x); return y === undefined ? null : y });
  if (typeof v === "object") { const r = {}; for (const k of Object.keys(v).sort()) { if (k === "gk") continue; const y = plain(v[k]); if (y !== undefined) r[k] = y } return r }
  if (typeof v === "number" && !Number.isFinite(v)) return null;
  return v;
}
const GOLD = path.join(HERE, "data", "golden", "raids");
/* SY3 (v40 dock): the page's junctions, every operative's sockets and the dockWhy short code of every weapon on every cell (or, with
   only=sockets, on the cells that are some beacon's sockets) of a docking raid state; null when the raid does not dock */
function dockProbe(AMx, R, all) { if (!AMx.dockOn(R)) return null; const G = AMx.GR(R); const socks = R.ops.map(o => [o.id, AMx.socketsOf(R, o)]);
  const cells = all ? AMx.allCells(R) : [...new Set(socks.flatMap(x => x[1]))].sort((a, b) => a - b);
  return plain({ junctions: [...AMx.dockJunctions(G)].sort((a, b) => a - b), sockets: socks, why: R.wpns.flatMap(w => cells.map(n => { const r = AMx.dockWhy(R, w.id, n); return [w.id, n, r ? r.s : ""] })) }) }
/* SY4a (v41 supporter levers): for a docking site raid with a supporter, the page under the levers flipped on (dockSupSide 1,
   dockSupMax 1, dockSupKeep 1): every operative's sockets, the dockWhy short code of every weapon on every cell, supTag of every
   operative; and canEquip of every weapon on every operative with dockSupKeep 1 and 0. The raid's own levers are restored after. */
const SUP_LV = ["dockSupSide", "dockSupReach", "dockSupMax", "dockSupKeep", "dockSupPct"];
function supProbe(AMx, R) { if (!AMx.dockOn(R) || R.lv.dockHq || !R.ops.some(o => o.stn && o.stn.kind === "support")) return null;
  const keep = {}; for (const k of SUP_LV) keep[k] = R.lv[k]; const out = { levers: keep };
  try { R.lv.dockSupSide = 1; R.lv.dockSupMax = 1; R.lv.dockSupKeep = 1; const cells = AMx.allCells(R);
    out.sockets = R.ops.map(o => [o.id, AMx.socketsOf(R, o)]);
    out.why = R.wpns.flatMap(w => cells.map(n => { const r = AMx.dockWhy(R, w.id, n); return [w.id, n, r ? r.s : ""] }));
    out.tag = R.ops.map(o => [o.id, AMx.supTag(R, o, false), AMx.supTag(R, o, true)]);
    out.equip = [1, 0].map(k => { R.lv.dockSupKeep = k; return R.wpns.flatMap(w => R.ops.map(o => [w.id, o.id, AMx.canEquip(R, w.id, o.id) ? 1 : 0])) });
  } finally { Object.assign(R.lv, keep) }
  return plain(out) }
/* SY4b (v42 route slots): for a docking raid state, the page under slotRule / slotShare = 0/0 (v41), 1/0, 1/1 and 1/2: every
   operative's sockets; the dockWhy short code of every weapon on every slot and device cell; whyDev of every street device (inventory
   or placed) on every slot cell; and wallCellFor from every slot cell (a BUILD wall skips a weapon's slot). The raid's own levers are
   restored after. */
const SLOT_MODES = [[0, 0], [1, 0], [1, 1], [1, 2]];
function slotProbe(AMx, R) { if (!AMx.dockOn(R)) return null;
  const keep = { slotRule: R.lv.slotRule, slotShare: R.lv.slotShare }; const out = { levers: keep, modes: [] };
  try { for (const [rule, share] of SLOT_MODES) { R.lv.slotRule = rule; R.lv.slotShare = share; const G = AMx.GR(R);
      const sockets = R.ops.map(o => [o.id, AMx.socketsOf(R, o)]);
      const slots = [...new Set(sockets.flatMap(x => x[1]).concat(R.dev.filter(d => d.cell != null).map(d => d.cell)))].sort((a, b) => a - b);
      const roadDevs = R.dinv.concat(R.dev).filter(d => AMx.ROADDEV.has(d.k));
      out.modes.push({ rule, share, sockets,
        why: R.wpns.flatMap(w => slots.map(n => { const r = AMx.dockWhy(R, w.id, n); return [w.id, n, r ? r.s : ""] })),
        dev: roadDevs.flatMap(d => slots.map(n => [d.id, n, AMx.whyDev(R, d.id, n) || ""])),
        wall: slots.map(n => [n, AMx.wallCellFor(R, G, n)]) }) }
  } finally { Object.assign(R.lv, keep) }
  return plain(out) }
const out = [];
for (const f of fs.readdirSync(GOLD).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(GOLD, f), "utf8"));
  const c = RG.loadPage(); RG.startRun(c, g.scenario || g.spec, g.levers);
  const AM = c.AM; const orig = AM.newState; let calls = [];
  AM.newState = function (seed, opt) { const s = orig.call(this, seed, opt); calls.push({ seed, opt: JSON.parse(JSON.stringify(opt || {})), raw: plain(s) }); return s };
  const di = g.moves.indexOf("deploy"); if (di < 0) throw new Error(f + ": no deploy");
  for (let i = 0; i < di; i++) c.CMA.move(g.moves[i]);
  calls = []; const r = c.CMA.move("deploy"); if (r && r.ok === false) throw new Error(f + ": deploy refused");
  AM.newState = orig;
  const C = c.CMA.C; if (!C.rs || !calls.length) throw new Error(f + ": no raid state after deploy");
  const last = calls[calls.length - 1];
  const d = RG.digestOf(c); if (RG.canon(d) !== RG.canon(g.steps[di].digest)) throw new Error(f + ": deploy digest differs from the golden");
  const start = plain(C.rs);
  /* a raid without a library layout runs on the generator's layout (AM.genLayout of its gspec, ENGINE_ORDER E8): carried as gspec.generated so the
     Godot grid builds without the generator (its own test replays layouts.json generator samples) */
  if (!start.gspec.layout) { const cg = !!C.rs.gspec.cg, L = cg ? cgLayout(AM, C.rs.gspec) : AM.__export.genLayout(C.rs.gspec); start.gspec.generated = plain({ id: L.id, name: L.name, W: L.W, H: L.H, hq: L.hq, paths: L.paths.map(p => ({ cells: p.cells })), sites: L.sites || [], noBuild: cg ? L.noBuild : [], spur: cg ? L.spur : [] }) }
  const sr = C.rctx && C.rctx.route && C.rctx.route.sr ? plain({ kind: C.rctx.route.sr.kind, target: C.rctx.route.sr.target, why: C.rctx.route.sr.why, n: C.rctx.route.sr.n, core: C.rctx.route.sr.core, lanes: C.rctx.route.sr.lanes.map(l => [l.side, l.from, !!l.far]) }) : null;
  out.push({ file: f, new_state: { seed: last.seed, opt: plain(last.opt), raw: last.raw }, start, site_raid: sr, moves: g.moves.slice(di + 1), deploy_step: di, dock: dockProbe(AM, C.rs, true), sup: supProbe(AM, C.rs), slot: slotProbe(AM, C.rs) });
}
/* the raid rounds inside the campaign goldens: the raid state right after each `bot:raid_setup` (the AMR_BOT setup the port does not port) and the
   page's raid digest after the `round` move that follows it */
const campRounds = [];
const withGen = (C, AMx) => { const st = plain(C.rs); if (!st.gspec.layout) { const cg = !!C.rs.gspec.cg, L = cg ? cgLayout(AMx, C.rs.gspec) : AMx.__export.genLayout(C.rs.gspec); st.gspec.generated = plain({ id: L.id, name: L.name, W: L.W, H: L.H, hq: L.hq, paths: L.paths.map(p => ({ cells: p.cells })), sites: L.sites || [], noBuild: cg ? L.noBuild : [], spur: cg ? L.spur : [] }) } return st };
const srOf = C => C.rctx && C.rctx.route && C.rctx.route.sr ? plain({ kind: C.rctx.route.sr.kind, target: C.rctx.route.sr.target, why: C.rctx.route.sr.why, n: C.rctx.route.sr.n, core: C.rctx.route.sr.core, lanes: C.rctx.route.sr.lanes.map(l => [l.side, l.from, !!l.far]) }) : null;
const CG = path.join(HERE, "data", "golden", "campaigns");
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); if (g.levers) require("vm").runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* SY9: a stress golden carries CL overrides in its header (as campaign_fixture.js, SY8) */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed); let pending = null, raidNo = 0, lastRaids = 0;
  for (let i = 0; i < g.moves.length; i++) {
    const m = g.moves[i];
    if (m === "bot:brief_slots") { require("vm").runInContext("botSlots(CMA.C)", c); continue }
    if (m === "bot:raid_setup") { const B = c.AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) }
      pending = { file: f, at: i + 1, pre: withGen(c.CMA.C, c.AM), site_raid: srOf(c.CMA.C), dock: dockProbe(c.AM, c.CMA.C.rs, false), sup: supProbe(c.AM, c.CMA.C.rs), slot: slotProbe(c.AM, c.CMA.C.rs) }; continue }
    const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(f + ": move " + i + " refused: " + m);
    if (m === "round" && pending) { pending.digest = RG.digestOf(c); campRounds.push(pending); pending = null }
  }
}
/* Slice S6b: the site-raid builder's fixtures (site_raids.json). For every site raid (the golden raids' site-raid scenarios and the site
   raids inside the campaign goldens), right before `deploy`: `input` = the plain campaign-state snapshot the raid side reads (Heat, the
   city's sites, the station launches and stations, the crew, the operative away, the raid's street tier, PURGE flag, the raid number);
   `expect` = what the page builds from it: the route (siteRaidRoute: layout, lanes, core, target), the roster (siteRosterOf), the
   option record and raw state of AM.newState, the raid state after deploy (makeRaid's trim, unit health, auto-place), and, on a copy of the
   page, the result of evacuating the target's operative (smallEvacEnd) when one stands there. */
const VM = require("vm");
const snapOf = c => { const C = c.CMA.C, S = VM.runInContext("stn(CMA.C)", c);
  return plain({ heat: C.heat, st: C.rctx.st, purge: !!C.rctx.purge, raidNo: (C.rctx && C.rctx.raidNo) || C.raids.length + 1, away: C.rctx.awayCs || null,
    city: { nCh: C.city.nCh, ourRow: C.city.ourRow, sites: C.city.sites.map(s => ({ id: s.id, col: s.col, row: s.row, state: s.state, claimedAt: s.claimedAt || 0 })) },
    launches: S.launches, at: S.at, crew: C.crew.map(o => ({ id: o.id, cs: o.cs })), raidSeed: VM.runInContext("raidSeed(CMA.C)", c) }) };
const expectOf = c => { const C = c.CMA.C, rt = C.rctx.route;
  return plain({ route: { layout: rt.layout, sr: rt.sr, lanes: rt.lanes, names: rt.names, sites: rt.sites }, roster: VM.runInContext("siteRosterOf(CMA.C,CMA.C.rctx.route.sr.target,CMA.C.rctx.awayCs)", c) }) };
const siteOut = [];
function siteDeploy(c, label, moves, di) {
  const C = c.CMA.C; if (!C.rctx || !C.rctx.route || !C.rctx.route.sr) return false;
  /* SY6b (v47 routes): only the first stop is built from the snapshot; a later stop's start comes from the carry (route_fixture.js) */
  if (C.rctx.stops && C.rctx.stopIdx > 0) return false;
  const rec = { label, input: snapOf(c), expect: expectOf(c) };
  /* evacuation on a fresh copy of the page at the same point */
  const tgt = C.rctx.route.sr.target, S = VM.runInContext("stn(CMA.C)", c), op = C.crew.find(o => S.at[o.id] === tgt);
  if (op) { const c2 = RG.loadPage(); const g0 = moves.g; if (g0.scenario || g0.spec) RG.startRun(c2, g0.scenario || g0.spec, g0.levers); else { c2.CMA.dev.exact(true); c2.CMA.newCampaign(g0.seed) }
    for (let i = 0; i < di; i++) { const m = moves.list[i]; if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c2); continue } if (m.startsWith("bot:")) continue; c2.CMA.move(m) }
    /* the loaded copy's aftermath is wrapped to read the evacuated raid's result before the campaign takes it over (the page is unchanged) */
    VM.runInContext("var __aft=aftermath;aftermath=function(C){globalThis.__evac=globalThis.__evac||JSON.parse(JSON.stringify({result:C.rs.result,waves:C.rs.waves}));return __aft(C)};var __rn=routeNext;routeNext=function(C){if(C.rs&&C.rs.result&&!globalThis.__evac)globalThis.__evac=JSON.parse(JSON.stringify({result:C.rs.result,waves:C.rs.waves}));return __rn(C)}", c2);
    const r = c2.CMA.move("evac:" + op.id); const ev = VM.runInContext("globalThis.__evac||null", c2); if (r && r.ok !== false && ev) rec.expect.evac = { op: op.id, result: plain(ev.result), waves: plain(ev.waves) } }
  const AM = c.AM, orig = AM.newState; let last = null;
  AM.newState = function (seed, opt) { const s = orig.call(this, seed, opt); last = { seed, opt: plain(JSON.parse(JSON.stringify(opt || {}))), raw: plain(s) }; return s };
  rec.deploy = () => { AM.newState = orig; rec.expect.new_state = last; rec.expect.start = plain(C.rs); delete rec.deploy };
  siteOut.push(rec); return true }
for (const f of fs.readdirSync(GOLD).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(GOLD, f), "utf8")); if (!/siteraid/.test(f)) continue;
  const c = RG.loadPage(); RG.startRun(c, g.scenario || g.spec, g.levers); const di = g.moves.indexOf("deploy");
  for (let i = 0; i < di; i++) c.CMA.move(g.moves[i]);
  if (siteDeploy(c, f, { g, list: g.moves }, di)) { c.CMA.move("deploy"); siteOut[siteOut.length - 1].deploy() } }
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); if (g.levers) require("vm").runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* SY9: header levers of a stress golden */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed);
  for (let i = 0; i < g.moves.length; i++) { const m = g.moves[i];
    if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c); continue }
    if (m === "bot:raid_setup") { const B = c.AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) } continue }
    const isDep = /^deploy(:|$)/.test(m) && c.CMA.C.screen === "brief" && siteDeploy(c, f + " move " + i, { g, list: g.moves }, i);
    const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(f + ": move " + i + " refused: " + m);
    if (isDep) siteOut[siteOut.length - 1].deploy() } }
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "site_raids.json"), JSON.stringify({ about: "site-raid builder fixtures of slice S6b (campaign snapshot -> the raid the page builds), written by tools/proto_web/export/raid_fixture.js; do not edit", raids: siteOut }) + "\n");
console.log("wrote", siteOut.length, "site raids");
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "campaign_rounds.json"), JSON.stringify({ about: "raid rounds of the campaign goldens (slice S6), written by tools/proto_web/export/raid_fixture.js; do not edit", rounds: campRounds }) + "\n");
console.log("wrote", campRounds.length, "campaign raid rounds");
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "raids.json"), JSON.stringify({ about: "raid fixtures of slice S6, written by tools/proto_web/export/raid_fixture.js from the golden raids; do not edit", raids: out }) + "\n");
console.log("wrote", out.length, "raids to", path.join(OUT, "raids.json"));
