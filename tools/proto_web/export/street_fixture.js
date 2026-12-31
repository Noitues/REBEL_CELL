#!/usr/bin/env node
/* Slice S5 (Campaign B port): street fixtures for the Godot street tests, read from the page WITHOUT changing it (no hooks; hook_proof.js unaffected).
     node tools/proto_web/export/street_fixture.js [out dir, default tests/fixtures/b_street]
   Writes
   - street_gen.json: the page's streetGen(seed, st, opt) over a seed list x site tier x site kind (street / heat / reclaim / hq boss / hq PLANS);
   - streets_seed<S>.json for every campaign golden: the campaign replayed move by move (as replay_golden.js does); at every street start
     (the move that leaves screen "map" for "netrun" with a run) a snapshot of what the street reads, then one row per street move
     (`d` = the street digest after the move; fight moves carry no digest except the fight's first and last state).
   The Godot test (tests/unit/test_street_golden.gd) starts each street from its snapshot and compares every row. */
"use strict";
const fs = require("fs"), path = require("path"), vm = require("vm");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_street");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage,startRun,digestOf,canon};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
const RG = M.exports;
const tag = c => c.id + ":" + c.k + (c.up === 2 ? "++" : c.up ? "+" : "");
const sorted = o => { const r = {}; for (const k of Object.keys(o || {}).sort()) r[k] = o[k]; return r };
const nodeStr = n => [n.id, n.row, n.type, n.arch || "", n.tier, n.links.join("."), n.pv || ""].join(":");
const sgOut = sg => ({ st: sg.st, seed: sg.seed, depth: sg.depth, places: sg.places, layers: sg.layers.map(L => L.map(nodeStr)) });

function offerOut(o) {
  if (!o) return null;
  const r = {};
  for (const k of Object.keys(o).sort()) {
    const v = o[k];
    if (k === "uq") r.uq = v ? { opts: v.opts.slice(), chance: v.chance, roll: v.roll, idx: v.idx, done: v.done } : null;
    else if (typeof v !== "function") r[k] = v === undefined ? null : JSON.parse(JSON.stringify(v));
  }
  return r;
}
function runOut(R) {
  if (!R) return null;
  return { pos: R.pos, path: R.path.slice(), hp: R.hp, max_hp: R.maxHp, unb_credits: R.unb.credits, unb_fights: R.unb.fights.length, unb_held: R.unb.fights.map(f => sorted(f.held)), racks: R.racks, done: R.done,
    dead: !!R.dead, banked: Object.keys(R.banked).sort(), fight_n: R.fightN, hp_at: sorted(R.hpAt), deck0: R.deck0.map(tag), no: R.no, op: R.op };
}
function crewOut(C) {
  return C.crew.map(o => ({ id: o.id, cs: o.cs, cls: o.cls, lv: o.lv, xp: o.xp, traits: (o.traits || []).slice(), tal: (o.tal || []).slice(), deck: o.deck.map(tag), use: sorted(o.use) }));
}
/* what the street owns (compared after every street move) */
function streetDigest(c) {
  const C = c.CMA.C;
  return { screen: C.screen, credits: C.credits, heat: C.heat, safety_net: C.safetyNet, imps: C.imps.slice(), imp_up: C.impUp.slice(), uid: C.uid, rng: C.rng,
    crew: crewOut(C), lost_ops: C.lostOps.map(x => x.cs), fights_n: C.fights.length, run: runOut(C.run), offer: C.screen === "fight" ? null : offerOut(C.offer),
    uq: { sites: C.uq.sites.slice(), found: C.uq.found ? C.uq.found.k : null, skips: C.uq.skips || 0 }, power_picked: !!C.powerPicked, raid_q: C.raidQ.slice(),
    last: C.last ? { outcome: C.last.outcome, over: C.last.over, cred_over: C.last.credOver, heat: C.last.heat, net_used: !!C.last.netUsed, runner_lost: !!C.last.runnerLost, turns: C.last.turns } : null };
}
function snapshot(c) {
  const C = c.CMA.C, D = C.D;
  return { seed: C.seed, rng: C.rng, uid: C.uid, credits: C.credits, heat: C.heat, hq: [C.hqHp, C.hqMax], safety_net: C.safetyNet, imps: C.imps.slice(), imp_up: C.impUp.slice(),
    hacks: C.hacks.slice(), ban: [...C.ban].sort(), kit: sorted(C.kit), fights_n: C.fights.length, power_picked: !!C.powerPicked, fired: Object.keys(C.fired).map(Number).sort((a, b) => a - b),
    raid_q: C.raidQ.slice(), uq: { sites: C.uq.sites.slice(), found: C.uq.found ? C.uq.found.k : null, skips: C.uq.skips || 0 }, crew: crewOut(C), runner: C.run.op,
    lost_ops: C.lostOps.map(x => x.cs), ops: C.ops.slice(),
    district: { st: D.st, seed: D.seed, street_no: D.streetNo, boss: !!D.boss, reclaim: !!D.reclaim, hq: !!D.hq, patrol: !!D.patrol, name: D.name, site: D.site ? D.site.id : null,
      site_tier: D.site ? D.site.tier : null, site_state: D.site ? D.site.state : null, fights: D.fights.map(f => sorted(f.held)) },
    street: sgOut(C.run.sg), run: runOut(C.run), last: streetDigest(c).last };
}
const inStreet = C => !!C.run && ["netrun", "fight", "reward", "safe", "event"].includes(C.screen);

function campaignFile(file) {
  const g = JSON.parse(fs.readFileSync(path.join(HERE, "data", "golden", "campaigns", file), "utf8"));
  const c = RG.loadPage(); if (g.levers) vm.runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* V55: honor the golden header levers */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed);
  const streets = []; let cur = null;
  for (let i = 0; i < g.moves.length; i++) {
    const m = g.moves[i];
    const C0 = c.CMA.C; const was = inStreet(C0);
    if (m === "bot:brief_slots") vm.runInContext("botSlots(CMA.C)", c);
    else if (m === "bot:raid_setup") { const B = c.AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) } }
    else { const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(file + " move " + i + " refused: " + m) }
    const C = c.CMA.C;
    if (!was && inStreet(C)) { cur = { at: i, move: m, start: snapshot(c), steps: [] }; streets.push(cur); continue }
    if (!cur) continue;
    const row = { i, m };
    const S = C.S;
    if (C.screen === "fight" && S) {
      if (/^go:/.test(m)) row.f0 = RG.digestOf(c);
      if (S.outcome) row.f1 = RG.digestOf(c);
    } else row.d = streetDigest(c);
    cur.steps.push(row);
    if (!inStreet(C)) { cur.end = { i, screen: C.screen }; cur = null }
  }
  return { file, seed: g.seed, moves: g.moves.length, streets };
}

function genFile() {
  const c = RG.loadPage();
  const CL = vm.runInContext("CL", c);
  const seeds = [];
  for (let k = 1; k <= 12; k++) seeds.push(k);
  for (let k = 1; k <= 12; k++) seeds.push(Math.imul(k, 0x9E3779B1) | 0);
  const kinds = [
    { kind: "street", tiers: [1, 2, 3, 4], opt: () => ({ depth: CL.streetDepth, boss: false, dom: [], noElite: false, elitePct: CL.elitePct }) },
    { kind: "heat", tiers: [1, 2, 3], opt: () => ({ depth: CL.streetDepth, boss: false, dom: [], noElite: false, elitePct: CL.elitePct + CL.heatElitePlus }) },
    { kind: "reclaim", tiers: [1, 2, 3], opt: () => ({ depth: CL.reclaimDepth, boss: false, dom: [], noElite: false, elitePct: CL.elitePct }) },
    { kind: "hq", tiers: [4], opt: () => ({ depth: CL.hqDepth, boss: true, dom: [], noElite: false, elitePct: CL.elitePct }) },
    { kind: "hq_plans", tiers: [4], opt: () => ({ depth: CL.hqDepth, boss: true, dom: [], noElite: true, elitePct: CL.elitePct }) },
  ];
  const rows = [];
  c.__opt = null;
  for (const K of kinds) for (const st of K.tiers) for (const seed of seeds) {
    const opt = K.opt();
    c.__opt = opt;
    const sg = vm.runInContext(`streetGen(${seed},${st},__opt)`, c);
    rows.push({ kind: K.kind, seed, st, opt: { depth: opt.depth, boss: opt.boss, no_elite: opt.noElite, elite_pct: opt.elitePct }, street: sgOut(sg) });
  }
  return { note: "streetGen(seed, st, opt) of the page (tools/proto_web/campaign_auto.html, read-only); nodes are id:row:type:arch:tier:links(dot-joined):pv", rows };
}

fs.mkdirSync(OUT, { recursive: true });
const w = (name, obj) => { fs.writeFileSync(path.join(OUT, name), JSON.stringify(obj) + "\n"); console.log("wrote", name) };
w("street_gen.json", genFile());
for (const f of fs.readdirSync(path.join(HERE, "data", "golden", "campaigns")).sort()) {
  const r = campaignFile(f);
  const steps = r.streets.reduce((a, s) => a + s.steps.length, 0);
  console.log(f, "streets", r.streets.length, "street moves", steps);
  w("streets_seed" + r.seed + ".json", r);
}
