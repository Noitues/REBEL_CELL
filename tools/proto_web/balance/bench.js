/* Balance bench for campaign_auto.html (node only; no browser, no Godot).
   node tools/proto_web/balance/bench.js <site|spread|role|purge|campaign|fights|all> [--seeds N] [--seedlist 7,11,14] [--jobs N<=4] [--lever k=v ...] [--out dir] [--tag name]
   node tools/proto_web/balance/bench.js compare <dirA> <dirB>
   See README.md. Deterministic: seeds are fixed (raids 800+37k, campaigns 1..N). */
"use strict";
const fs = require("fs"), path = require("path"), { spawn } = require("child_process");
const LINES = ["BOMBARD", "SNIPE", "SHRED", "REDIRECT", "SUPPORT"];
const HEATS3 = [25, 50, 75];
let HEATS = [25, 50, 75]; /* v47: site and spread also get a Heat 100 column unless --lever routeRule=0 (Heat 100 is then the recalled PURGE, see `purge`) */
const CFGS = [["alone", 1, { defender: 1, supporters: 0 }], ["+1", 2, { defender: 1, supporters: 1 }], ["+2", 3, { defender: 1, supporters: 2 }], ["dormant", 1, { defender: 0, supporters: 0 }]];
const TARGETS = { site: { alone: [85, 65, 40], "+1": [95, 85, 65], "+2": [100, 92, 80], dormant: ["<=50", "<=10", "0"] }, purge: [85, 65, 40] };

/* ------------------------------------------------------------------ worker side */
function applyLevers(X, lv) {
  for (const k of Object.keys(lv || {})) {
    const v = lv[k];
    if (k in X.CL) X.CL[k] = v;
    else if (X.AM && X.AM.LVDEF && k in X.AM.LVDEF) X.AM.LVDEF[k] = v;
    else if (X.TK && X.TK.LV && k in X.TK.LV) X.TK.LV[k] = v;
    else throw new Error("unknown lever " + k);
  }
}
function raidSpec(X, o) {
  const sp = X.AM.rrefSpec(o.line, o.str || "ok", o.heat);
  if (o.kind === "purge") {
    const spec = { kind: "raid", seed: 800 + 37 * o.k, heat: 100, doctrine: "STANDARD", site: { target: "B2", defender: 0, supporters: 0, claimNeighbors: [] }, ...JSON.parse(JSON.stringify(sp)) };
    if (o.n === 4) spec.crew.push(JSON.parse(JSON.stringify(spec.crew[1])));
    spec.crew = spec.crew.slice(0, o.n);
    return spec;
  }
  const c = CFGS.find(x => x[0] === o.cfg);
  if (o.kind === "route") {
    /* v47: target B2 with its defender and 0 / 1 / 2 supporters (A2, B3); the route is [B2, HQ] (nothing else claimed on its way) or [B2, C1, HQ] (C1 claimed, routeMaxStops 2); one OK operative waits at HQ or nobody */
    const sup = c[2].supporters;
    const spec = { kind: "raid", seed: 800 + k37(o.k), heat: o.heat, doctrine: "STANDARD", site: { target: "B2", claimNeighbors: ["A2", "B3"], defender: 1, supporters: sup }, territory: o.two ? ["B2", "A2", "B3", "C1"] : ["B2", "A2", "B3"], ...JSON.parse(JSON.stringify(sp)) };
    const want = 1 + sup + (o.hqOp ? 1 : 0); while (spec.crew.length < want) spec.crew.push(JSON.parse(JSON.stringify(spec.crew[1])));
    spec.crew = spec.crew.slice(0, want); return spec;
  }
  const spec = { kind: "raid", seed: 800 + k37(o.k), heat: o.heat, doctrine: "STANDARD", site: { target: "B2", claimNeighbors: ["A2"], ...c[2] }, ...JSON.parse(JSON.stringify(sp)) };
  spec.crew = spec.crew.slice(0, c[1]);
  return spec;
}
const k37 = k => 37 * k;
const X_RR = () => !(process.argv.join(" ").match(/routeRule=0/));
function runRaidJob(p) {
  const X = require("./load.js"); X.FCS.bot = 1; applyLevers(X, p.levers);
  const rows = [];
  for (let k = 0; k < p.seeds; k++) {
    const r = { k };
    try {
      const spec = raidSpec(X, { ...p, k });
      const C = X.DEV.scenarioBuild(spec); const ok = X.doMove0(C, "deploy:0"); r.ok = ok;
      if (ok && C.rs && C.rs.ops && C.rs.ops.length) { const s0 = C.rs, o0 = s0.ops[0]; r.free = X.AM.allSpots(s0).filter(c => X.AM.spotFree(s0, c, o0)).length; r.grid = JSON.stringify(s0.gspec.cg || s0.gspec.layout || "gen"); } /* V55: free cells at stop 1 = the cells beside the road an operative may stand on (spotCells that are free for the first operative) */
      if (ok) {
        X.CMA_BOT.raid(C); if (C.screen === "raid" && C.rs && C.rs.result) X.doMove0(C, "continue");
        /* v47: a raid that falls moves on; every later stop is deployed with no campaign credits and played by the bot */
        let g = 0; while (C.screen === "brief" && g++ < 8) { if (!X.doMove0(C, "deploy:0")) break; X.CMA_BOT.raid(C); if (C.screen === "raid" && C.rs && C.rs.result) X.doMove0(C, "continue"); }
        const rec = C.raids[C.raids.length - 1];
        if (rec) { const lost = rec.stops ? !!rec.stops[0].lost : rec.site ? rec.site.lost : null; r.held = (lost === false || (lost !== true && rec.grade !== "overrun")) ? 1 : 0; r.hq = rec.hqDmg || 0; r.mism = C.mism || 0; r.grade = rec.grade;
          if (rec.stops) { const hs = rec.stops.find(s => s.kind === "hq"); r.nstops = rec.stops.length; r.fell = (rec.fell || []).length; r.hqStop = hs ? 1 : 0; r.reach = hs && hs.leaked > 0 ? 1 : 0; r.later = (rec.stops[0].lost && !r.reach) ? 1 : 0; } }
      }
    } catch (e) { r.err = String(e.stack).split("\n").slice(0, 3).join(" / "); }
    rows.push(r);
  }
  return { build: X.BUILD_ID, rows };
}
/* v58: the shield table. One cell = one defense row x one Heat, p.seeds raids on B2 (seed 800 + 37 k, the role line cycles through the five lines, so a crew row is mixed roles). Rows: assets (no operative at the site; the one operative waits at HQ),
   alone (the defender, no bots), bots (the defender + 2 bots on even k, 3 on odd k), crew3 (defender + 2 supporters from A2 and B3, no bots). The Heat 0 column of the designer table is not measured: the game has no raid below Heat 25 (the scenario builder reads heat 0 as 50). */
const SHIELD_ROWS = ["assets", "alone", "bots", "mix3", "two3", "one3"];
/* v58-3: crew rows. mix3 = three operatives from three different role lines, two3 = from two lines, one3 = the three of one line (the v58 crew3). Devices: device i comes from the line of operative i. */
const CREWLINES = { mix3: [0, 1, 2], two3: [0, 1, 0], one3: [0, 0, 0] };
function runShieldJob(p) {
  const X = require("./load.js"); X.FCS.bot = 1; applyLevers(X, p.levers);
  const rows = [];
  for (let k = 0; k < p.seeds; k++) {
    const r = { k };
    try {
      const line = LINES[k % LINES.length];
      const sp = X.AM.rrefSpec(line, "ok", p.heat === 0 ? 25 : p.heat);
      const sup = CREWLINES[p.row] ? 2 : 0;
      const spec = { kind: "raid", seed: 800 + 37 * k, heat: p.heat === 0 ? 1 : p.heat, doctrine: "STANDARD", site: { target: "B2", claimNeighbors: ["A2", "B3"], defender: p.row === "assets" ? 0 : 1, supporters: sup }, ...JSON.parse(JSON.stringify(sp)) };
      spec.crew = spec.crew.slice(0, 1 + sup);
      if (CREWLINES[p.row]) { const cl = CREWLINES[p.row].map(o => X.AM.rrefSpec(LINES[(k + o) % LINES.length], "ok", p.heat)); spec.crew = cl.map((s, i) => JSON.parse(JSON.stringify(s.crew[i]))); spec.devices = cl.map((s, i) => s.devices[i]); }
      X.CL.botCount = p.row === "bots" ? 2 + (k % 2) : 0;
      /* v65 (C5): env ALONE=<unit id> makes every site raid set of every tier that one unit (behaviorRule 1): the unit alone against each defense row */
      if (process.env.ALONE) { X.CL.behaviorRule = 1; for (const t of [25, 50, 75, 100]) { X.RAID_MIX_C5[t] = X.RAID_MIX_C5[t] || {}; for (let i = 0; i < X.RAID_MIX[t].length; i++) X.RAID_MIX_C5[t][i] = [process.env.ALONE]; } }
      const C = X.DEV.scenarioBuild(spec); C.rosterOn = true;
      /* v64 (C4): env SHIMP=line gives each fielded operative the raid-half implant of its role line (BOMBARD SHAPED, SNIPE MARKSMAN, SHRED ACIDTIP, SUPPORT NEURAL; REDIRECT has none; a line already carried is skipped); nothing with implantRaid 0 */
      if (process.env.SHIMP === "line" && X.CL.implantRaid) { const LI = { BOMBARD: "SHAPED", SNIPE: "MARKSMAN", SHRED: "ACIDTIP", SUPPORT: "NEURAL" }; C.impOwn = {}; C.imps = C.imps || []; C.crew.forEach((o, i) => { const ln = CREWLINES[p.row] ? LINES[(k + CREWLINES[p.row][i]) % LINES.length] : LINES[k % LINES.length]; const im = LI[ln]; if (im && !C.imps.includes(im)) { C.imps.push(im); C.impOwn[im] = o.id; } }); }
      { const cf = (process.env.CELLFX || "").split(",").map(x => x.trim()).filter(Boolean); if (cf.length) { C.cellOn = 1; C.cell = X.cellNew(); cf.forEach((id, w) => { C.cell.doc[w] = "b_cell_doctrine_" + id; }); X.cellRefresh(C); } }   /* v62: env CELLFX puts those cell doctrine stickers on /root for every raid (a raid scenario has no cell layer of its own): wsLv then adds their raid levers */
      const ok = X.doMove0(C, "deploy:0"); r.ok = ok;
      if (ok) {
        X.CMA_BOT.raid(C); if (C.screen === "raid" && C.rs && C.rs.result) X.doMove0(C, "continue");
        let g = 0; while (C.screen === "brief" && g++ < 8) { if (!X.doMove0(C, "deploy:0")) break; X.CMA_BOT.raid(C); if (C.screen === "raid" && C.rs && C.rs.result) X.doMove0(C, "continue"); }
        const rec = C.raids[C.raids.length - 1];
        if (rec) { r.held = rec.stops ? (rec.stops[0].lost ? 0 : 1) : (rec.grade !== "overrun" ? 1 : 0); r.hq = rec.hqDmg || 0; r.fell = (rec.fell || []).length; r.nstops = rec.stops ? rec.stops.length : 1; r.reach = rec.stops && rec.stops.some(s => s.kind === "hq" && s.leaked > 0) ? 1 : 0; r.units = rec.stops ? rec.stops[0].units : rec.units; r.killed = rec.stops ? rec.stops[0].killed : rec.killed; }
      }
    } catch (e) { r.err = String(e.stack).split("\n").slice(0, 3).join(" / "); }
    rows.push(r);
  }
  return { build: X.BUILD_ID, rows };
}
function runCampaignJob(p) {
  const X = require("./load.js"); applyLevers(X, p.levers);
  const out = [];
  for (let seed = p.s0; seed <= p.s1; seed++) {
    const t = Date.now();
    const C = X.newCampaign(seed); const pair = X.CMA_BOT.PAIRS[(seed - 1) % X.CMA_BOT.PAIRS.length];
    X.doMove0(C, "op:" + pair[0]); X.doMove0(C, "op:" + pair[1]); X.doMove0(C, "start");
    let nl0 = 0;
    const r = X.CMA_BOT.runOne(seed, { C, ops: pair, stop: c => { if (c.screen === "map" && !c.adv) { if (!X.legal(c).some(m => m.id)) nl0++; } return false; } });
    const S = C.stn || {}; const n = S.n || {};
    out.push({
      seed, won: !!r.won, endKind: r.endKind, opsLost: r.opsLost, hqLeft: r.hqLeft, takenN: r.takenN, noLegal: nl0, ms: Date.now() - t,
      raids: r.raids.map(x => ({ heat: x.heat, grade: x.grade, hqDmg: x.hqDmg, taken: !!x.taken, retaken: !!x.retaken, small: !!x.small, rr: x.rr || 0, fell: x.fell || 0, nStops: x.nStops || 1, hqStop: x.hqStop || 0, hqReach: x.hqReach || 0, hqOps: x.hqOps == null ? null : x.hqOps, wHeld: x.wHeld, wStars: x.wStars, nCrew: (x.crew || '').split('+').filter(Boolean).length, bring: x.bring, cBefore: x.cBefore })),
      cell: C.cellOn ? { docs: Object.keys(C.cell.doc).map(Number).sort((a, b) => a - b).map(w => C.cell.doc[w].replace('b_cell_doctrine_', '')), cracks: C.cell.rootHits, scorch: C.cell.scorch, held: C.cell.held, runs: C.cell.runs, ms: C.cell.ms.length } : null,
      launch: n.launch || 0, remote: n.remote || 0, moves: (n.moveHeat || 0) + (n.moveCr || 0) + (n.moveFree || 0), moveHeat: n.moveHeat || 0, advance: n.advance || 0, fallback: n.fallback || 0
    });
  }
  return { build: X.BUILD_ID, rows: out };
}
/* fights (v45): the netrun reference decks (OK band, builds BLOCK / CHAIN / VIRUS = FIXER / GUNNER / SAPPER) against a set of wheels at each strength cell, played by the page's fight search (TKB.best), seeds 1..N. Win % and run health lost per cell and per wheel. Use --lever planRule=0 for the v44 seeded fights. */
const FCELLS = [["t1", 2], ["t2", 2], ["t3a", 3], ["t3b", 3], ["boss", 3]];
const FWHEELS = { t1: ["firewall", "swarm", "gyro", "tracer", "berserk", "shatter"], t2: ["firewall", "swarm", "gyro", "tracer", "berserk", "shatter"], t3a: ["firewall", "gyro", "bunker", "noise", "piledriver", "tsunami"], t3b: ["firewall", "gyro", "bunker", "noise", "piledriver", "tsunami"], boss: ["boss"] };
/* v59: env FX=null,failover adds those wheels to the tier 3 cells (the counter wheels of POWER / DISABLE, rolled at lever cnt3Pct; the headline rows of a table leave them out unless FX is set) */
if (process.env.FX) for (const c of ["t3a", "t3b"]) FWHEELS[c] = FWHEELS[c].concat(process.env.FX.split(",").filter(Boolean));
const FBUILDS = (process.env.FBUILDS || "BLOCK,CHAIN,VIRUS").split(",");
function fightBot(TK, TKB, s) { let n = 0; while (!s.outcome && s.turn < 200) { const [, p] = TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; }
function runFightsJob(p) {
  const X = require("./load.js"); applyLevers(X, p.levers); X.TKB.setCap(p.cap || 400);
  const r = X.refDeck(p.build, process.env.FBAND || "OK", p.cell); const lvl = FCELLS.find(c => c[0] === p.cell)[1]; const rows = [];
  /* v53: env CELLFX=ghost,scorched puts those cell doctrine stickers on /root for every fight (the fight-side effects: GHOST PROTOCOL, SCORCHED EARTH = the HQ boss integrity bonus drops by CELLSCORCH, default 2 sites lost) */
  const cf = (process.env.CELLFX || "").split(",").map(x => x.trim()).filter(Boolean); const cellSpec = cf.length ? { cellDoc: cf.map(x => "b_cell_doctrine_" + x), scorch: +(process.env.CELLSCORCH || 2) } : {};
  /* v63 (C2): env TALS=FORT,DMG gives the runner those talents in every fight (the netrun face of talentBoth: their fight-opening bonuses; nothing with talentBoth 0) */
  { const tl = (process.env.TALS || "").split(",").map(x => x.trim()).filter(Boolean); if (tl.length && X.CL.talentBoth) { const f0 = X.streetCfg; const keys = require("vm").runInContext("c2Keys(c2Open([{tal:" + JSON.stringify(tl) + "}]))", X); X.streetCfg = function () { const cfg = f0.apply(this, arguments); cfg.talOpen = keys.slice(); return cfg; }; } }
  for (const arch of FWHEELS[p.cell].filter(a => !process.env.FW || process.env.FW.split(",").includes(a))) for (let k = 1; k <= p.seeds; k++) {
    const row = { arch, k };
    try {
      const spec = p.cell === "boss" ? { kind: "boss", seed: 3000 + k, cls: r.cls, level: lvl, deck: r.deck, implants: r.implants, ...cellSpec } : { kind: "fight", seed: 3000 + k, arch, tier: r.tier, cls: r.cls, level: lvl, deck: r.deck, implants: r.implants, ...cellSpec };
      const C = X.DEV.scenarioBuild(spec); const S = C.S; const h0 = S.rhp; fightBot(X.TK, X.TKB, S);
      row.won = S.outcome === "won" ? 1 : 0; row.turns = S.turn; row.lost = h0 - Math.max(0, S.rhp); row.plan = S.cfg.planKey || "";
    } catch (e) { row.err = String(e.stack).split("\n").slice(0, 2).join(" / "); }
    rows.push(row);
  }
  return { build: X.BUILD_ID, rows };
}
function workerMain() {
  const p = JSON.parse(Buffer.from(process.argv[3], "base64").toString("utf8"));
  const res = p.kind === "shield" ? runShieldJob(p) : p.kind === "campaign" ? runCampaignJob(p) : p.kind === "fights" ? runFightsJob(p) : runRaidJob(p);
  process.stdout.write("\n@@RESULT " + JSON.stringify(res) + "\n");
}

/* ------------------------------------------------------------------ orchestrator */
function runPool(jobs, nProc, capMs, log) {
  return new Promise(resolve => {
    const results = new Map(); let next = 0, live = 0, done = 0;
    const launch = () => {
      while (live < nProc && next < jobs.length) {
        const j = jobs[next++]; live++;
        const child = spawn(process.execPath, [__filename, "__job", Buffer.from(JSON.stringify(j.p)).toString("base64")], { env: process.env, stdio: ["ignore", "pipe", "pipe"] });
        let out = ""; child.stdout.on("data", d => { out += d; }); child.stderr.on("data", d => { out += d; });
        const timer = setTimeout(() => { child.kill(); }, capMs);
        child.on("close", () => {
          clearTimeout(timer); live--; done++;
          const m = out.match(/@@RESULT (.*)/);
          results.set(j.key, m ? JSON.parse(m[1]) : { error: "no result: " + out.slice(-300) });
          if (log) process.stderr.write(`  [${done}/${jobs.length}] ${j.key}\n`);
          if (done === jobs.length) resolve(results); else launch();
        });
      }
    };
    if (!jobs.length) resolve(results); else launch();
  });
}
const pct = (a, n) => n ? Math.round(100 * a / n) : null;
function parseArgs(argv) {
  const o = { levers: {}, seeds: null, jobs: 4, out: null, tag: "" };
  const pos = [];
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--seeds") o.seeds = +argv[++i];
    else if (a === "--jobs") o.jobs = Math.max(1, Math.min(4, +argv[++i]));
    else if (a === "--out") o.out = argv[++i];
    else if (a === "--tag") o.tag = argv[++i];
    else if (a === "--seedlist") o.seedlist = argv[++i].split(",").map(Number);
    else if (a === "--lever") { for (const kv of argv[++i].split(",")) { const [k, v] = kv.split("="); o.levers[k] = isNaN(+v) ? v : +v; } }
    else pos.push(a);
  }
  o.pos = pos; return o;
}
function jobKey(p) { return JSON.stringify(p); }

function buildJobs(tables, o) {
  const jobs = new Map(); const add = p => { p.levers = o.levers; const key = jobKey(p); if (!jobs.has(key)) jobs.set(key, { key, p }); return key; };
  const S = o.seeds || 10; const plan = {};
  const raidSet = (name, strs, cfgs, hs) => { plan[name] = []; for (const str of strs) for (const h of (hs || HEATS)) for (const c of cfgs) for (const line of LINES) plan[name].push(add({ kind: "site", str, heat: h, cfg: c, line, seeds: S })); };
  if (tables.includes("site")) raidSet("site", ["ok"], ["alone", "+1", "+2", "dormant"]);
  if (tables.includes("spread")) raidSet("spread", ["weak", "ok", "strong"], ["alone", "+1", "+2", "dormant"]);
  if (tables.includes("role")) raidSet("role", ["ok"], ["alone", "+1"], HEATS3);
  if (tables.includes("route")) { plan.route = []; for (const heat of [25, 50, 75, 100]) for (const cfg of ["alone", "+1", "+2"]) for (const two of [0, 1]) for (const hqOp of [0, 1]) for (const line of LINES) plan.route.push(add({ kind: "route", heat, cfg, two, hqOp, line, str: "ok", seeds: S })); }
  if (tables.includes("shield")) { plan.shield = []; for (const row of SHIELD_ROWS.filter(r => !process.env.ROWS || process.env.ROWS.split(",").includes(r))) for (const heat of [25, 50, 75, 100]) plan.shield.push(add({ kind: "shield", row, heat, seeds: o.seeds || 30 })); }
  if (tables.includes("purge")) { plan.purge = []; for (const n of [4, 3, 2]) for (const line of LINES) plan.purge.push(add({ kind: "purge", n, line, str: "ok", heat: 100, seeds: S })); }
  if (tables.includes("fights")) { plan.fights = []; for (const [cell] of FCELLS.filter(c => !process.env.FC || process.env.FC.split(",").includes(c[0]))) for (const b of FBUILDS) plan.fights.push(add({ kind: "fights", cell, build: b, seeds: o.seeds || 20 })); }
  if (tables.includes("campaign") && o.seedlist) { plan.campaign = o.seedlist.map(sd => add({ kind: "campaign", s0: sd, s1: sd })); }
  else if (tables.includes("campaign")) { const N = o.seeds || 20; plan.campaign = []; const chunk = Math.max(1, Math.ceil(N / 4)); for (let s = 1; s <= N; s += chunk) plan.campaign.push(add({ kind: "campaign", s0: s, s1: Math.min(N, s + chunk - 1) })); }
  return { jobs: [...jobs.values()], plan };
}
const cellOf = (res, keys) => { let n = 0, held = 0, hq = 0, err = 0, mism = 0; for (const k of keys) { const r = res.get(k); if (!r || !r.rows) { err++; continue; } for (const x of r.rows) { if (x.err || !x.ok) { err++; continue; } n++; held += x.held || 0; hq += x.hq || 0; mism += x.mism || 0; } } return { n, held, pct: pct(held, n), hq: n ? Math.round(10 * hq / n) / 10 : 0, err, mism }; };
/* V55: held % by free cells at stop 1 (buckets 1-2, 3-4, 5+), per Heat, over every raid of the given job keys */
const freeBuckets = (res, keys) => { const B = [[1, 2], [3, 4], [5, 1e9]].map(([a, b]) => ({ a, b, n: 0, held: 0 })); const all = []; for (const k of keys) { const r = res.get(k); if (!r || !r.rows) continue; for (const x of r.rows) { if (x.err || !x.ok || x.free == null) continue; all.push(x.free); const b = B.find(q => x.free >= q.a && x.free <= q.b); if (b) { b.n++; b.held += x.held || 0; } } } all.sort((p, q) => p - q); return { B, min: all[0], med: all[all.length >> 1], mean: all.length ? Math.round(100 * all.reduce((p, q) => p + q, 0) / all.length) / 100 : null, max: all[all.length - 1] }; };
const routeCell = (res, keys) => { let n = 0, s1 = 0, later = 0, reach = 0, hq = 0, fell = 0, err = 0, mism = 0; for (const k of keys) { const r = res.get(k); if (!r || !r.rows) { err++; continue; } for (const x of r.rows) { if (x.err || !x.ok) { err++; continue; } n++; s1 += x.held || 0; later += x.later || 0; reach += x.reach || 0; hq += x.hq || 0; fell += x.fell || 0; mism += x.mism || 0; } } return { n, err, mism, s1: pct(s1, n), later: pct(later, n), reach: pct(reach, n), hq: n ? Math.round(100 * hq / n) / 100 : null, hqWhen: reach ? Math.round(10 * hq / reach) / 10 : null, fell: n ? Math.round(100 * fell / n) / 100 : null }; };
const sub = (res, plan, filter) => plan.filter(k => filter(JSON.parse(k)));

function mdTable(head, rows) { return "| " + head.join(" | ") + " |\n|" + head.map(() => "---").join("|") + "|\n" + rows.map(r => "| " + r.join(" | ") + " |").join("\n") + "\n"; }
const show = c => c.pct === null ? "-" : c.pct + "%" + (c.err ? " (err " + c.err + ")" : "") + (c.mism ? " (mism " + c.mism + ")" : "");

function render(table, res, plan, o, build) {
  const metrics = {}; let md = `## ${table} (build ${build}${Object.keys(o.levers).length ? ", levers " + JSON.stringify(o.levers) : ""}, ${o.seeds || (table === "campaign" || table === "fights" ? 20 : 10)} ${table === "campaign" ? "campaign seeds" : table === "fights" ? "seeds per wheel x 3 builds" : "seeds x 5 lines per cell"})\n\n`;
  if (table === "site" || table === "spread") {
    for (const str of table === "site" ? ["ok"] : ["weak", "ok", "strong"]) {
      const rows = [];
      for (const [cn] of CFGS) {
        const cells = HEATS.map(h => cellOf(res, sub(res, plan, p => p.str === str && p.heat === h && p.cfg === cn)));
        cells.forEach((c, i) => { metrics[`${table}.${str}.${cn}.${HEATS[i]}`] = c.pct; });
        rows.push([cn, ...cells.map(show)]);
      }
      if (table === "site") rows.push(["target", ...[0, 1, 2].map(i => TARGETS.site.alone[i] + " / " + TARGETS.site["+1"][i] + " / " + TARGETS.site["+2"][i] + " / " + TARGETS.site.dormant[i] + " (alone/+1/+2/dormant)")]);
      md += `Held %, crew strength ${str.toUpperCase()}\n\n` + mdTable(["config", ...HEATS.map(x => "Heat " + x)], rows.map(r => r[0] === "target" ? [...r, ...HEATS.slice(3).map(() => "-")] : r)) + "\n";
    }
    if (table === "site") { const rows = []; const lab = ["1-2", "3-4", "5+"]; const per = HEATS.map(h => freeBuckets(res, sub(res, plan, p => p.str === "ok" && p.heat === h))); for (let i = 0; i < 3; i++) rows.push([lab[i], ...per.map((c, hi) => { const b = c.B[i]; metrics[`site.free.${lab[i]}.${HEATS[hi]}`] = pct(b.held, b.n); return b.n ? `${b.held}/${b.n} (${pct(b.held, b.n)}%)` : "- (0 raids)"; })]);
      rows.push(["free cells min / median / mean / max", ...per.map((c, hi) => { metrics[`site.freeMedian.${HEATS[hi]}`] = c.med; return `${c.min} / ${c.med} / ${c.mean} / ${c.max}`; })]);
      md += "Held % by free cells at the stop (stop 1 of the raid; free cells = spot cells beside the road that are free for the first operative at the plan of round 1; every config and role line pooled)\n\n" + mdTable(["free cells", ...HEATS.map(x => "Heat " + x)], rows) + "\n"; }
  } else if (table === "role") {
    const rows = [];
    for (const line of LINES) for (const cn of ["alone", "+1"]) {
      const cells = HEATS3.map(h => cellOf(res, sub(res, plan, p => p.line === line && p.heat === h && p.cfg === cn)));
      cells.forEach((c, i) => { metrics[`role.${line}.${cn}.${HEATS3[i]}`] = c.pct; });
      rows.push([line, cn, ...cells.map(c => c.pct === null ? "-" : `${c.held}/${c.n} (${c.pct}%)`)]);
    }
    md += "Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)\n\n" + mdTable(["role", "config", "Heat 25", "Heat 50", "Heat 75"], rows) + "\n";
  } else if (table === "route") {
    for (const two of [0, 1]) { const rows = [];
      for (const heat of [25, 50, 75, 100]) for (const cfg of ["alone", "+1", "+2"]) for (const hqOp of [0, 1]) { const c = routeCell(res, sub(res, plan, p => p.heat === heat && p.cfg === cfg && p.two === two && p.hqOp === hqOp)); const key = `route.${two ? "site2" : "site1"}.${hqOp ? "hqop" : "hqempty"}.${cfg}.${heat}`; metrics[key + ".stop1"] = c.s1; metrics[key + ".later"] = c.later; metrics[key + ".reach"] = c.reach; metrics[key + ".hq"] = c.hq; metrics[key + ".fell"] = c.fell;
        rows.push([heat, cfg, hqOp ? "1 OK" : "empty", c.n + (c.err ? ` (err ${c.err})` : "") + (c.mism ? ` (mism ${c.mism})` : ""), c.s1 + "%", c.later + "%", c.reach + "%", c.hq, c.hqWhen === null ? "-" : c.hqWhen, c.fell]); }
      md += `Route ${two ? "[site, site, HQ] (B2, C1, HQ)" : "[site, HQ] (B2, HQ)"}: stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid\n\n` + mdTable(["Heat", "target", "at HQ", "raids", "stopped at stop 1", "stopped later", "reached HQ", "HQ dmg / raid", "HQ dmg when reached", "sites lost"], rows) + "\n"; }
    md += "Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.\n\n";
  } else if (table === "shield") {
    const med = a => { const s = a.slice().sort((x, y) => x - y); return s.length ? (s.length % 2 ? s[s.length >> 1] : (s[s.length / 2 - 1] + s[s.length / 2]) / 2) : 0; };
    const f1 = x => Math.round(10 * x) / 10;
    const T = { assets: [50, 25, 0, 0], alone: ["<=30", "<=30", 0, 0], bots: [90, 60, 30, 0], mix3: [95, 85, 50, 15], two3: ["< mix", "< mix", "< mix", "< mix"], one3: ["< mix", "< mix", "< mix", "< mix"] };
    const NM = { assets: "Site assets only (no operative at the site)", alone: "One operative alone (no bots)", bots: "One operative + 2-3 bots", mix3: "Crew of 3, mixed roles (3 role lines)", two3: "Crew of 3, two role lines", one3: "Crew of 3, one role line" };
    const heats = [25, 50, 75, 100]; const rowsH = [], rowsQ = [], rowsK = [];
    for (const row of SHIELD_ROWS.filter(r => !process.env.ROWS || process.env.ROWS.split(",").includes(r))) {
      const cs = heats.map(h => { const ks = sub(res, plan, p => p.row === row && p.heat === h); const rr = []; for (const k of ks) { const r = res.get(k); if (r && r.rows) rr.push(...r.rows); } const ok = rr.filter(x => !x.err && x.ok && x.held != null); return { n: ok.length, err: rr.length - ok.length, kill: (() => { const u = ok.reduce((a, x) => a + (x.units || 0), 0); return u ? Math.round(100 * ok.reduce((a, x) => a + (x.killed || 0), 0) / u) : null; })(), killedAny: ok.filter(x => x.killed > 0).length, held: pct(ok.filter(x => x.held).length, ok.length), hq: f1(ok.reduce((a, x) => a + x.hq, 0) / Math.max(1, ok.length)), hqMed: med(ok.map(x => x.hq)), clean: pct(ok.filter(x => x.hq === 0).length, ok.length), cleanSite: pct(ok.filter(x => x.hq === 0 && x.held).length, ok.length), reach: pct(ok.filter(x => x.reach).length, ok.length), fell: f1(ok.reduce((a, x) => a + x.fell, 0) / Math.max(1, ok.length)) }; });
      cs.forEach((c, i) => { const m = `shield.${row}.${heats[i]}.`; Object.assign(metrics, { [m + "held"]: c.held, [m + "hq"]: c.hq, [m + "hqMed"]: c.hqMed, [m + "clean"]: c.clean, [m + "reach"]: c.reach, [m + "kill"]: c.kill }); });
      rowsH.push([NM[row], ...cs.map(c => (c.held === null ? "-" : c.held + "%") + (c.err ? " (err " + c.err + ")" : ""))]); rowsH.push(["  target", ...T[row].map(x => x === "-" ? "-" : (typeof x === "number" ? x : x) + (x === "-" ? "" : "%"))]);
      rowsK.push([NM[row], ...cs.map(c => (c.kill === null ? "-" : c.kill + "%") + " (" + c.killedAny + "/" + c.n + ")")]);
      rowsQ.push([NM[row], ...cs.map(c => `${c.hq} / ${c.hqMed} / ${c.clean}% / ${c.reach}%`)]);
    }
    md += "Site hold % (stop 1: the site was not lost), 30 seeds per cell, crew OK, role line cycles through the five lines\n\n" + mdTable(["defense", ...heats.map(h => "Heat " + h)], rowsH) + "\nHQ integrity lost per raid: mean / median / share of raids with 0 HQ integrity lost / share of raids where a unit reached the HQ stop\n\n" + mdTable(["defense", ...heats.map(h => "Heat " + h)], rowsQ) + "\n" + (process.env.ALONE ? "Unit " + process.env.ALONE + " alone: share of its bodies killed (raids in which at least one was killed / raids)\n\n" + mdTable(["defense", ...heats.map(h => "Heat " + h)], rowsK) + "\n" : "");
  } else if (table === "purge") {
    const rows = [];
    for (const n of [4, 3, 2]) { const c = cellOf(res, sub(res, plan, p => p.n === n)); metrics[`purge.${n}.held`] = c.pct; metrics[`purge.${n}.hq`] = c.hq; rows.push([n + " recalled", show(c), String(c.hq), TARGETS.purge[[4, 3, 2].indexOf(n)] + "%"]); }
    md += mdTable(["recalled", "held %", "HQ damage (mean)", "target held"], rows) + "\n";
  } else if (table === "fights") {
    const rows = [], rows2 = [];
    for (const [cell] of FCELLS.filter(c => !process.env.FC || process.env.FC.split(",").includes(c[0]))) {
      const all = []; for (const k of plan.filter(k => JSON.parse(k).cell === cell)) { const r = res.get(k); if (r && r.rows) all.push(...r.rows); }
      const ok = all.filter(x => !x.err), er = all.length - ok.length; const m = a => a.length ? Math.round(10 * a.reduce((x, y) => x + y, 0) / a.length) / 10 : 0;
      metrics[`fights.${cell}.win`] = pct(ok.filter(x => x.won).length, ok.length); metrics[`fights.${cell}.lost`] = m(ok.map(x => x.lost)); metrics[`fights.${cell}.turns`] = m(ok.map(x => x.turns));
      rows.push([cell, ok.length + (er ? ` (err ${er})` : ""), pct(ok.filter(x => x.won).length, ok.length) + "%", m(ok.map(x => x.lost)), m(ok.map(x => x.turns))]);
      for (const arch of FWHEELS[cell].filter(a => !process.env.FW || process.env.FW.split(",").includes(a))) { const w = ok.filter(x => x.arch === arch); metrics[`fights.${cell}.${arch}.win`] = pct(w.filter(x => x.won).length, w.length); metrics[`fights.${cell}.${arch}.lost`] = m(w.map(x => x.lost)); rows2.push([cell, arch, w.length, pct(w.filter(x => x.won).length, w.length) + "%", m(w.map(x => x.lost)), m(w.map(x => x.turns))]); }
    }
    md += "Reference decks (OK band; BLOCK / CHAIN / VIRUS) played by the fight search: win % and run health lost per strength cell\n\n" + mdTable(["cell", "fights", "won", "health lost (mean)", "turns (mean)"], rows) + "\nPer wheel\n\n" + mdTable(["cell", "wheel", "fights", "won", "health lost", "turns"], rows2) + "\n";
  } else if (table === "campaign") {
    const all = []; for (const k of plan) { const r = res.get(k); if (r && r.rows) all.push(...r.rows); }
    all.sort((a, b) => a.seed - b.seed);
    const by = { 25: [0, 0], 50: [0, 0], 75: [0, 0], 100: [0, 0] }; const hqT = { 25: 0, 50: 0, 75: 0, 100: 0 }; let reachHq = 0, hqStops = 0, hqStopEmpty = 0, fellN = 0, routedRaids = 0; let pg = [0, 0], hq = 0, taken = 0, lost = 0, launches = 0, remote = 0, moves = 0, nl = 0, won = 0; const lostA = [], heatAt = { 25: [], 50: [], 75: [] };
    for (const r of all) {
      if (r.won) won++;
      for (const x of r.raids) { if (x.rr) { const k = x.heat >= 100 ? 100 : x.heat >= 75 ? 75 : x.heat >= 50 ? 50 : 25; by[k][1]++; if (x.grade !== "overrun") by[k][0]++; heatAt[k] = heatAt[k] || []; heatAt[k].push(x.heat); hq += x.hqDmg || 0; hqT[k] += x.hqDmg || 0; reachHq += x.hqReach; hqStops += x.hqStop; if (x.hqStop && x.hqOps === 0) hqStopEmpty++; fellN += x.fell; routedRaids++; } else if (x.heat >= 100) { pg[1]++; if (x.grade !== "overrun") pg[0]++; hq += x.hqDmg || 0; } else { const k = x.heat >= 75 ? 75 : x.heat >= 50 ? 50 : 25; by[k][1]++; if (x.grade !== "overrun") by[k][0]++; heatAt[k].push(x.heat); } if (x.rr) taken += x.fell; else if (x.taken || x.retaken) taken++; /* v48: with routes every fallen stop of the route counts (v47 counted only a raid's last site, so it read 0) */ }
      lost += r.opsLost; lostA.push(r.opsLost); launches += r.launch; remote += r.remote; moves += r.moves; nl += r.noLegal;
    }
    const sorted = lostA.slice().sort((a, b) => a - b); let mx = 0, mxSeed = 0; for (const r of all) if (r.opsLost > mx) { mx = r.opsLost; mxSeed = r.seed; }
    const mean = a => a.length ? Math.round(10 * a.reduce((x, y) => x + y, 0) / a.length) / 10 : 0;
    const row = { campaigns: all.length, won, held25: by[25].join("/"), held50: by[50].join("/"), held75: by[75].join("/"), held100: by[100].join("/"), purge: pg.join("/"), hqDamage: hq, taken, opsLost: lost, opsLostMedian: sorted[sorted.length >> 1], opsLostMax: mx + " (seed " + mxSeed + ")", launches, remoteLaunches: remote, restationMoves: moves, noLegalMove: nl, heatAtRaid: [25, 50, 75].map(k => mean(heatAt[k])).join("/") };
    Object.assign(metrics, { "campaign.won": won, "campaign.held25": pct(by[25][0], by[25][1]), "campaign.held50": pct(by[50][0], by[50][1]), "campaign.held75": pct(by[75][0], by[75][1]), "campaign.purge": pct(pg[0], pg[1]), "campaign.hqDamage": hq, "campaign.taken": taken, "campaign.opsLost": lost, "campaign.launches": launches, "campaign.remote": remote, "campaign.moves": moves, "campaign.noLegal": nl });
    md += `Routed raids (routeRule 1): HQ damage by raid tier ${[25, 50, 75, 100].map(k => k + ": " + hqT[k]).join(", ")}; raids that reached HQ (a unit got through) ${reachHq} of ${routedRaids}; HQ stops fought ${hqStops} (${hqStopEmpty} with nobody at HQ); sites lost on a route ${fellN}\n\n`;
    Object.assign(metrics, { "campaign.hqT25": hqT[25], "campaign.hqT50": hqT[50], "campaign.hqT75": hqT[75], "campaign.hqT100": hqT[100], "campaign.reachHq": reachHq, "campaign.hqStops": hqStops, "campaign.hqStopEmpty": hqStopEmpty, "campaign.fell": fellN, "campaign.held100": pct(by[100][0], by[100][1]) });
    md += mdTable(["campaigns", "won", "held 25 (held/raids)", "held 50", "held 75", "held 100 (routed) / PURGE held", "HQ damage", "sites taken back", "operatives lost", "median", "max seed", "launches", "remote launches", "restation moves", "no-legal-move states", "mean Heat at raid 25/50/75"],
      [[row.campaigns, row.won, row.held25, row.held50, row.held75, row.held100 + " / " + row.purge, row.hqDamage, row.taken, row.opsLost, row.opsLostMedian, row.opsLostMax, row.launches, row.remoteLaunches, row.restationMoves, row.noLegalMove, row.heatAtRaid]]) + "\n";
    md += "Per seed: " + all.map(r => `${r.seed}:${r.won ? "W" : "L"}/${r.launch}l/${r.opsLost}x`).join(" ") + "\n\n";
    {/* v53 cell layer: /root cracks, doctrine stickers picked (the bot's picks), held site raids, scorch */ const cs = all.filter(r => r.cell); if (cs.length) { const ids = [...new Set(cs.flatMap(r => r.cell.docs))].sort(); const sm2 = a => a.length ? Math.round(10 * a.reduce((x, y) => x + y, 0) / a.length) / 10 : 0;
      Object.assign(metrics, { "campaign.cell.cracks": cs.reduce((a, r) => a + r.cell.cracks, 0), "campaign.cell.scorch": cs.reduce((a, r) => a + r.cell.scorch, 0), "campaign.cell.held": cs.reduce((a, r) => a + r.cell.held, 0) }); for (const id of ids) metrics["campaign.cell.pick." + id] = cs.filter(r => r.cell.docs.includes(id)).length;
      md += `Cell layer (cellRule 1): /root cracks per campaign (mean) ${sm2(cs.map(r => r.cell.cracks))}, campaigns with a crack ${cs.filter(r => r.cell.cracks > 0).length} of ${cs.length}; netruns completed (mean) ${sm2(cs.map(r => r.cell.runs))}; milestones reached (mean) ${sm2(cs.map(r => r.cell.ms))}; stickers placed (mean) ${sm2(cs.map(r => r.cell.docs.length))}; site raids held ${cs.reduce((a, r) => a + r.cell.held, 0)}; SCORCHED EARTH integrity banked ${cs.reduce((a, r) => a + r.cell.scorch, 0)}. Doctrine picked (campaigns of ${cs.length} that placed it): ${ids.map(id => id + " " + cs.filter(r => r.cell.docs.includes(id)).length).join(", ")}.\n\n`; } }
    {/* crew strength at each raid vs the OK reference crew (v43): weapons held and stars at the end of the raid, per fighting operative; credits available before the raid (min / median over every raid) */
      const XR = require("./load.js"); const roles = ["BOMBARD", "SNIPE", "SHRED", "REDIRECT", "SUPPORT"]; const sm = (a) => a.length ? Math.round(10 * a.reduce((x, y) => x + y, 0) / a.length) / 10 : 0; const med = (a) => { const s = a.slice().sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };
      const rows = []; for (const k of [25, 50, 75, 100]) { const rs = []; for (const r of all) for (const x of r.raids) { const t = x.heat >= 100 ? 100 : x.heat >= 75 ? 75 : x.heat >= 50 ? 50 : 25; if (t === k && x.nCrew) rs.push(x); }
        const refs = k < 100 ? roles.map(l => XR.AM.rrefSpec(l, "ok", k)) : []; const refOps = refs.length ? sm(refs.map(s => 1)) : "-";
        const refW = refs.length ? sm(refs.map(s => s.crew[0].weapons.length)) : "-", refS = refs.length ? sm(refs.map(s => s.crew[0].weapons.reduce((a, w) => a + w.st, 0))) : "-", refC = refs.length ? sm(refs.map(s => s.raidCredits)) : "-";
        rows.push([k === 100 ? (X_RR() ? "Heat 100" : "PURGE") : "Heat " + k, rs.length, sm(rs.map(x => x.nCrew)), sm(rs.map(x => x.wHeld || 0)), sm(rs.map(x => x.wStars || 0)), sm(rs.map(x => (x.wHeld || 0) / x.nCrew)), sm(rs.map(x => x.bring || 0)), refW + " / " + refS + " / " + refC + " (1 operative)"]);
        metrics["crew." + k + ".wHeldPerOp"] = sm(rs.map(x => (x.wHeld || 0) / x.nCrew)); metrics["crew." + k + ".wStars"] = sm(rs.map(x => x.wStars || 0)); }
      const cb = []; for (const r of all) for (const x of r.raids) if (x.cBefore != null) cb.push(x.cBefore);
      md += "Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)\n\n" + mdTable(["raids at", "n", "mean fighting operatives", "mean weapons held", "mean stars held", "weapons per operative", "mean raid credits brought", "OK reference"], rows) + "\n";
      md += `Credits available before each raid: min ${cb.length ? Math.min(...cb) : 0}, median ${med(cb)}, mean ${sm(cb)} (n ${cb.length})\n\n`; metrics["credBefore.min"] = cb.length ? Math.min(...cb) : 0; metrics["credBefore.median"] = med(cb); }
    metrics.perSeed = all.map(r => ({ seed: r.seed, won: r.won, launches: r.launch, remote: r.remote, moves: r.moves, opsLost: r.opsLost }));
  }
  return { md, metrics };
}

async function main() {
  const argv = process.argv.slice(2);
  if (argv[0] === "__job") return workerMain();
  if (argv[0] === "compare") return compare(argv[1], argv[2]);
  const o = parseArgs(argv); const t = o.pos[0]; HEATS = o.levers.routeRule === 0 ? [25, 50, 75] : [25, 50, 75, 100];
  if (!["site", "spread", "role", "route", "purge", "campaign", "fights", "shield", "all"].includes(t)) { console.error("usage: bench.js <site|spread|role|route|purge|campaign|fights|all> [--seeds N] [--jobs N] [--lever k=v] [--out dir] [--tag name] | compare dirA dirB"); process.exit(2); }
  const order = t === "all" ? ["site", "spread", "role", "route", "campaign"] : [t];
  const build = (fs.readFileSync(process.env.HTML || path.resolve(__dirname, "..", "campaign_auto.html"), "utf8").match(/BUILD_ID="([^"]+)"/) || [0, "unknown"])[1].split(" ")[0];
  const out = o.out || path.join("D:/rc_tmp/bench", build); fs.mkdirSync(out, { recursive: true });
  const tag = o.tag || (Object.keys(o.levers).length ? "_" + Object.keys(o.levers).map(k => k + o.levers[k]).join("_") : "");
  const all = []; const T0 = Date.now();
  for (const table of order) {
    const t0 = Date.now();
    const { jobs, plan } = buildJobs([table], o);
    const res = await runPool(jobs, o.jobs, table === "campaign" || table === "fights" ? 90 * 60 * 1000 : 30 * 60 * 1000, true);
    const r = render(table, res, plan[table], o, build);
    const secs = Math.round((Date.now() - t0) / 1000);
    console.log(r.md + `wall time ${secs} s (${jobs.length} jobs, ${o.jobs} at a time)\n`);
    fs.writeFileSync(path.join(out, table + tag + ".json"), JSON.stringify({ table, build, levers: o.levers, seeds: o.seeds, secs, metrics: r.metrics }, null, 1));
    fs.writeFileSync(path.join(out, table + tag + ".md"), r.md + `wall time ${secs} s\n`);
    all.push(r.md + `wall time ${secs} s\n`);
  }
  if (t === "all") fs.writeFileSync(path.join(out, "all" + tag + ".md"), `# Bench ${build}\n\n` + all.join("\n"));
  console.log("total wall time", Math.round((Date.now() - T0) / 1000), "s; files in", out);
}
function compare(a, b) {
  const rd = d => { const m = {}; for (const f of fs.readdirSync(d).filter(f => f.endsWith(".json"))) { const j = JSON.parse(fs.readFileSync(path.join(d, f), "utf8")); for (const k of Object.keys(j.metrics)) if (k !== "perSeed") m[k] = j.metrics[k]; } return m; };
  const A = rd(a), B = rd(b); const keys = [...new Set([...Object.keys(A), ...Object.keys(B)])].sort();
  const rows = keys.map(k => { const x = A[k], y = B[k]; const d = (typeof x === "number" && typeof y === "number") ? (y - x > 0 ? "+" : "") + Math.round(10 * (y - x)) / 10 : ""; return [k, x === undefined ? "-" : x, y === undefined ? "-" : y, d]; });
  console.log(mdTable(["metric", path.basename(a), path.basename(b), "delta"], rows));
}
main();
