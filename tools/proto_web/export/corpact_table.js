#!/usr/bin/env node
/* CORPACT report (page v78-1): numbers only, NO tuning. Three parts, one node process:
   1. opening rule: openingCheck() with corpAllAct 1 vs 0 (violations and rows);
   2. no forced health loss: per reference deck (every build, OK and STRONG, a tier 1 street fight), the first OPEN_TURNS END TURNs played by the page's fight search; a turn where the best line the
      search finds still loses run health is listed (lever 0 vs 1);
   3. the table: reference decks (OK, STRONG; the 12 builds rotate over the seeds) x normal / elite / final-rack fights of a tier 1, 2, 3 street (a real street fight: the street of site A<tier>,
      first FIGHT node, first ELITE node, the last RACK node), SEEDS seeds per cell, played by the fight search (TKB.best): win % and mean run health lost, lever 0 vs 1.
   node tools/proto_web/export/corpact_table.js [seeds=20] [--md out.md]        (env PART=1,2,3 to run a subset) */
"use strict";
const path = require("path"), fs = require("fs");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.FCS.bot = 1; X.TKB.setCap(400);
const TK = X.TK, CL = X.CL, CMA = X.CMA;
const SEEDS = +process.argv[2] || 20; const mdI = process.argv.indexOf("--md"), OUT = mdI > 0 ? process.argv[mdI + 1] : null;
const PARTS = (process.env.PART || "1,2,3").split(",");
const out = []; const P = s => { out.push(s); console.log(s); };
const pct = (a, b) => b ? Math.round(1000 * a / b) / 10 : 0, mean = a => a.length ? Math.round(10 * a.reduce((x, y) => x + y, 0) / a.length) / 10 : 0;
function fightBot(s, maxTurns) { let n = 0; while (!s.outcome && s.turn < (maxTurns || 200)) { const [, p] = X.TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; }
const BUILDS = TK.BUILDS.map(b => b.id);

if (PARTS.includes("1")) {
  P("## 1. Opening rule (sequence_check): violations, corpAllAct 1 vs 0");
  for (const on of [0, 1]) { CL.corpAllAct = on; const oc = X.openingCheck(); P("corpAllAct " + on + ": " + oc.rows.length + " rows, max loss allowed " + oc.maxLoss + ", violations " + oc.violations.length + (oc.violations.length ? "\n" + oc.violations.map(v => "  " + JSON.stringify(v).slice(0, 220)).join("\n") : "")); }
}

if (PARTS.includes("2")) {
  P("\n## 2. Forced health loss in the opening (tier 1 street fight, first 3 END TURNs, the fight search's best line per turn)");
  const OPEN_TURNS = 3; const rows = [];
  for (const on of [0, 1]) { CL.corpAllAct = on;
    for (const band of ["OK", "STRONG"]) for (const b of BUILDS) { const r = X.refDeck(b, band, "t1"); const lost = [];
      for (let sd = 1; sd <= 3; sd++) { CMA.dev.exact(true); CMA.scenario({ kind: "street", site: "A1", seed: 4000 + sd, cls: r.cls, level: 2, deck: r.deck, implants: r.implants }); const C = X.getCUR(); const n = C.run.sg.layers[0].find(q => q.type === "fight");
        if (!X.enterNode(C, n)) continue; const S = C.S; for (let t = 1; t <= OPEN_TURNS && !S.outcome; t++) { const h0 = S.rhp; const cap = S.turn + 1; let k = 0; while (!S.outcome && S.turn < cap) { const [, p] = X.TKB.best(S); if (p.length && k < 30) { const [hi, tg] = p[0]; if (TK.play(S, hi, tg)) { k++; continue; } } k = 0; TK.endTurn(S); } lost.push([t, h0 - S.rhp]); } }
      rows.push({ on, band, b, loss: lost.filter(x => x[1] > 0).map(x => "T" + x[0] + "-" + x[1]) }); } }
  for (const on of [0, 1]) { const rr = rows.filter(x => x.on === on); const bad = rr.filter(x => x.loss.length); P("corpAllAct " + on + ": " + bad.length + " of " + rr.length + " (build x band) decks lose run health in one of the first " + OPEN_TURNS + " turns on at least one of 3 seeds under the search's best line" + (bad.length ? ":\n" + bad.map(x => "  " + x.band + " " + x.b + ": " + x.loss.join(" ")).join("\n") : "")); }
}

if (PARTS.includes("3")) {
  P("\n## 3. Reference decks (OK, STRONG) x normal / elite / final rack, tier 1-3 streets, " + SEEDS + " seeds per cell: win %, mean run health lost (corpAllAct 0 -> 1)");
  const cellOf = T => ["t1", "t2", "t3a"][T - 1]; const kinds = ["normal", "elite", "rack"]; const lines = [];
  for (const band of ["OK", "STRONG"]) for (const kind of kinds) for (const T of [1, 2, 3]) { const res = {};
    for (const on of [0, 1]) { CL.corpAllAct = on; let w = 0, n = 0; const lost = [];
      for (let sd = 1; sd <= SEEDS; sd++) { const b = BUILDS[(sd - 1) % BUILDS.length], r = X.refDeck(b, band, cellOf(T)); CMA.dev.exact(true);
        try { CMA.scenario({ kind: "street", site: "A" + T, seed: 5000 + sd, cls: r.cls, level: T === 1 ? 2 : 3, deck: r.deck, implants: r.implants }); const C = X.getCUR(), L = C.run.sg.layers;
          const node = kind === "rack" ? L[L.length - 1].find(q => q.type === "rack") : L.flat().find(q => q.type === (kind === "elite" ? "elite" : "fight")); if (!node || !X.enterNode(C, node)) continue;
          const S = C.S, h0 = S.rhp; fightBot(S, 120); n++; if (S.outcome === "won") w++; lost.push(h0 - S.rhp); } catch (e) { /* a seed whose street has no such node is skipped */ } }
      res[on] = { w, n, lost: mean(lost) }; }
    lines.push("| " + band + " | " + kind + " | tier " + T + " | " + res[0].n + " | " + pct(res[0].w, res[0].n) + " -> " + pct(res[1].w, res[1].n) + " | " + res[0].lost + " -> " + res[1].lost + " |"); console.log(lines[lines.length - 1]); }
  P("\n| band | fight | street | fights | win % (0 -> 1) | mean run health lost (0 -> 1) |\n|---|---|---|---|---|---|\n" + lines.join("\n"));
}
CL.corpAllAct = 1;
if (OUT) fs.writeFileSync(OUT, out.join("\n") + "\n");
