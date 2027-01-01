#!/usr/bin/env node
/* BOSS1 (page v61-1): the AUTOCLAVE HQ boss prototype, reference decks vs the boss at 0 / 3 / 5 tier 3 sites held, played by the page's fight search (TKB.best), seeds 3001..3000+N.
     node tools/proto_web/balance/boss1.js [--seeds 30] [--jobs 4] [--bands OK,STRONG] [--held 0,3,5] [--builds BLOCK,CHAIN,...] [--lever k=v,k=v] [--out file.md] [--json file.json]
   Which sites are held (fixed): 0 = none, 3 = A3 B3 C3, 5 = all five (the first N of A3 B3 C3 D3 E3). The scenario is built exactly like the dev scenarios (kind boss, heat BOSS_HEAT, boss1 spec).
   Lever overrides (--lever) go to the netrun levers (boss1*) or the campaign levers (bossProto ...), as bench.js does. At most 4 workers. Output: a table per band (win %, mean turns, mean run health lost, build x held) and the pooled means. */
"use strict";
const path = require("path"), fs = require("fs"), cp = require("child_process");
const a = process.argv.slice(2);
const arg = (k, d) => { const i = a.indexOf(k); return i >= 0 ? a[i + 1] : d };

const SEEDS = +arg("--seeds", 30), JOBS = Math.min(4, +arg("--jobs", 4)), BANDS = arg("--bands", "OK,STRONG").split(","), HELD = arg("--held", "0,3,5").split(",").map(Number);
const LEVERS = {}; for (const kv of (arg("--lever", "") || "").split(",").filter(Boolean)) { const [k, v] = kv.split("="); LEVERS[k] = +v; }
const SITES = ["A3", "B3", "C3", "D3", "E3"];
function fightBot(TK, TKB, s) { let n = 0; while (!s.outcome && s.turn < 200) { const [, p] = TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; }
function applyLevers(X, lv) { for (const k of Object.keys(lv || {})) { const v = lv[k]; if (k in X.CL) X.CL[k] = v; else if (X.TK && X.TK.LV && k in X.TK.LV) X.TK.LV[k] = v; else throw new Error("unknown lever " + k); } }
function worker(p) {
  const X = require("./load.js"); applyLevers(X, p.levers); X.TKB.setCap(400);
  const r = X.refDeck(p.build, p.band, "boss"), rows = [];
  for (let k = 1; k <= p.seeds; k++) {
    const row = { build: p.build, band: p.band, held: p.held, k };
    try {
      const C = X.DEV.scenarioBuild({ kind: "boss", seed: 3000 + k, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss1: { held: SITES.slice(0, p.held) } });
      const S = C.S, h0 = S.rhp; fightBot(X.TK, X.TKB, S);
      row.won = S.outcome === "won" ? 1 : 0; row.turns = S.turn; row.lost = h0 - Math.max(0, S.rhp); row.bp = S.bp;
    } catch (e) { row.err = String(e.stack).split("\n").slice(0, 2).join(" / "); }
    rows.push(row);
  }
  process.stdout.write("@@" + JSON.stringify(rows) + "\n");
}
if (a[0] === "--worker") { worker(JSON.parse(Buffer.from(a[1], "base64").toString("utf8"))); process.exit(0); }
const X0 = require("./load.js");
const BUILDS = (arg("--builds", "") || X0.TK.BUILDS.map(b => b.id).join(",")).split(",");
const jobs = []; for (const band of BANDS) for (const h of HELD) for (const b of BUILDS) jobs.push({ build: b, band, held: h, seeds: SEEDS, levers: LEVERS });
const results = []; let next = 0, live = 0;
function launch() {
  while (live < JOBS && next < jobs.length) {
    const j = jobs[next++]; live++;
    const c = cp.spawn(process.execPath, [__filename, "--worker", Buffer.from(JSON.stringify(j)).toString("base64")], { stdio: ["ignore", "pipe", "inherit"], env: process.env });
    let out = ""; c.stdout.on("data", d => out += d);
    c.on("close", () => { live--; const m = out.match(/@@(.*)/); if (m) results.push(...JSON.parse(m[1])); else console.error("job failed", JSON.stringify(j)); if (next >= jobs.length && live === 0) done(); else launch(); });
  }
}
const pct = (n, d) => d ? Math.round(1000 * n / d) / 10 : 0, mean = v => v.length ? Math.round(10 * v.reduce((x, y) => x + y, 0) / v.length) / 10 : 0;
function done() {
  const ok = results.filter(r => !r.err), errs = results.filter(r => r.err);
  let md = "# BOSS1 AUTOCLAVE bench (build " + X0.BUILD_ID + (Object.keys(LEVERS).length ? ", levers " + JSON.stringify(LEVERS) : "") + ", " + SEEDS + " seeds per cell)\n\nWin % per build, sites held 0 / 3 / 5 (held: 0 = none, 3 = A3 B3 C3, 5 = all).\n\n";
  for (const band of BANDS) {
    md += "## " + band + " deck\n\n| build | " + HELD.map(h => "held " + h + " win %").join(" | ") + " | turns (held 3) | health lost (held 3) |\n|---|" + HELD.map(() => "---").join("|") + "|---|---|\n";
    for (const b of BUILDS) { const cells = HELD.map(h => ok.filter(r => r.build === b && r.band === band && r.held === h)); const c3 = ok.filter(r => r.build === b && r.band === band && r.held === 3); md += "| " + b + " | " + cells.map(c => pct(c.filter(r => r.won).length, c.length)).join(" | ") + " | " + mean(c3.map(r => r.turns)) + " | " + mean(c3.map(r => r.lost)) + " |\n"; }
    md += "| **all builds** | " + HELD.map(h => { const c = ok.filter(r => r.band === band && r.held === h); return "**" + pct(c.filter(r => r.won).length, c.length) + "**"; }).join(" | ") + " | " + mean(ok.filter(r => r.band === band && r.held === 3).map(r => r.turns)) + " | " + mean(ok.filter(r => r.band === band && r.held === 3).map(r => r.lost)) + " |\n\n";
  }
  if (errs.length) md += "errors: " + errs.length + " (first: " + errs[0].err + ")\n";
  console.log(md); const o = arg("--out", ""); if (o) fs.writeFileSync(o, md); const j = arg("--json", ""); if (j) fs.writeFileSync(j, JSON.stringify(results));
}
launch();
