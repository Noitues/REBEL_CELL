#!/usr/bin/env node
/* V56: campaign table + coverage over N campaigns (what each bot campaign saw: cards, talents, weapons, implants, relics, doctrines, enemy plans, raid units, devices, mods).
     node tools/proto_web/balance/cover.js [--seeds 40] [--jobs 4] [--out dir] [--lever k=v,...]
   Workers run seed chunks; the parent merges into <out>/cover.json and cover.md. */
"use strict";
const path = require("path"), fs = require("fs"), cp = require("child_process");
const a = process.argv.slice(2); const arg = (k, d) => { const i = a.indexOf(k); return i >= 0 ? a[i + 1] : d; };
if (a[0] === "__w") {
  const X = require("./load.js"); const [s0, s1] = [+a[1], +a[2]]; const lv = a[3] ? JSON.parse(a[3]) : {}; for (const k of Object.keys(lv)) X.CL[k] = lv[k];
  const out = [];
  for (let seed = s0; seed <= s1; seed++) {
    const seen = { cards: {}, tal: {}, trait: {}, wpn: {}, mod: {}, imp: {}, relic: {}, doc: {}, arch: {}, dev: {}, proc: {}, nr: {}, unit: {} };
    const inc = (m, k) => { if (k != null) m[k] = (m[k] || 0) + 1; };
    const rinfo = {}; let lastNr = null, lastScr = "", flags = new Set();
    const C = X.newCampaign(seed); const pair = X.CMA_BOT.PAIRS[(seed - 1) % X.CMA_BOT.PAIRS.length];
    X.doMove0(C, "op:" + pair[0]); X.doMove0(C, "op:" + pair[1]); X.doMove0(C, "start");
    const have = (set, k) => { if (!set.has(k)) { set.add(k); return true; } return false; };
    const cs = new Set();
    const stop = c => {
      if (c.screen === lastScr && c.screen !== "raid" && c.screen !== "nreward") return false;
      if (c.screen === "nreward" && lastScr !== "nreward") for (const e of c.nr) inc(seen.nr, "offer_" + e.kind);
      lastScr = c.screen;
      for (const o of c.crew) { for (const d of o.deck) if (have(cs, o.id + "|" + d.k)) inc(seen.cards, d.k); for (const t of o.tal) if (have(cs, o.id + "t" + t)) inc(seen.tal, t); for (const t of o.traits) if (have(cs, o.id + "r" + t)) inc(seen.trait, t); for (const w of o.starters) if (have(cs, o.id + "s" + w)) inc(seen.wpn, w); }
      for (const k of c.imps) if (have(cs, "i" + k)) inc(seen.imp, k);
      for (const k of Object.keys(c.kit)) if (c.kit[k] && have(cs, "k" + k)) inc(seen.relic, k);
      if (c.screen === "raid" && c.rs) { const s = c.rs; if (s.ops && s.ops.length && !rinfo[c.raids.length]) { try { const o0 = s.ops[0]; rinfo[c.raids.length] = { free: X.AM.allSpots(s).filter(q => X.AM.spotFree(s, q, o0)).length, grid: s.gspec && s.gspec.cg ? JSON.stringify(s.gspec.cg) : "gen" }; } catch (e) { rinfo[c.raids.length] = { free: null }; } } for (const w of s.wpns || []) { if (have(cs, "w" + w.id)) inc(seen.wpn, w.k); if (w.mod && have(cs, "m" + w.id + w.mod)) inc(seen.mod, w.mod); } for (const d of s.dev || []) if (have(cs, "d" + d.id)) inc(seen.dev, d.k || d.kind || d.id); for (const t of Object.keys(s.assets || {})) if (have(cs, "a" + s.raidNo + t)) inc(seen.unit, "asset_" + t); }
      return false;
    };
    const r = X.CMA_BOT.runOne(seed, { C, ops: pair, stop });
    for (const f of C.fights) inc(seen.arch, f.arch || f.type);
    for (const k of Object.keys((C.rstat && C.rstat.procs) || {})) inc(seen.proc, k);
    if (C.cell) for (const w of Object.keys(C.cell.doc)) inc(seen.doc, C.cell.doc[w].replace("b_cell_doctrine_", ""));
    out.push({ seed, won: r.won, endKind: r.endKind, opsLost: r.opsLost, hqLeft: r.hqLeft, hqMax: C.hqMax, netruns: C.streetLog.length, cracks: C.cell ? C.cell.rootHits : 0, credEnd: r.credEnd, buys: r.buys, relics: r.relics, imps: r.impList,
      raids: r.raids.map((x, ri) => ({ free: rinfo[ri] ? rinfo[ri].free : null, grid: rinfo[ri] ? rinfo[ri].grid : null, fell: x.fell, nStops: x.nStops, hqReach: x.hqReach, heat: x.heat, grade: x.grade, hqDmg: x.hqDmg, taken: !!x.taken, st: x.st, nCrew: (x.crew || "").split("+").filter(Boolean).length })), seen, moves: r.moves, stuck: r.stuck || null });
  }
  process.stdout.write(JSON.stringify(out)); process.exit(0);
}
const N = +arg("--seeds", 40), J = Math.min(4, +arg("--jobs", 4)), OUT = arg("--out", "D:/rc_tmp/v56/cover"); fs.mkdirSync(OUT, { recursive: true });
const lev = {}; for (const kv of (arg("--lever", "") || "").split(",").filter(Boolean)) { const [k, v] = kv.split("="); lev[k] = isNaN(+v) ? v : +v; }
const chunks = []; for (let s = 1; s <= N; s += 2) chunks.push([s, Math.min(N, s + 1)]);
const rows = []; let live = 0, i = 0;
function next() { while (live < J && i < chunks.length) { const [s0, s1] = chunks[i++]; live++; const p = cp.spawn(process.execPath, [__filename, "__w", s0, s1, JSON.stringify(lev)], { stdio: ["ignore", "pipe", "inherit"] }); let buf = ""; p.stdout.on("data", d => buf += d); p.on("close", () => { try { rows.push(...JSON.parse(buf)); } catch (e) { console.error("chunk", s0, "failed"); } live--; if (i >= chunks.length && !live) fin(); else next(); }); } }
function fin() { rows.sort((x, y) => x.seed - y.seed); fs.writeFileSync(path.join(OUT, "cover.json"), JSON.stringify(rows)); console.log("done", rows.length); }
next();
