#!/usr/bin/env node
/* BOSS4 (page v79-1): INFORMED CONSENT HQ boss prototype, reference decks vs the boss at 0 / 3 / 5 tier 3 sites held, played by the page's fight search (TKB.best), seeds 3001..3000+N, ONE node process (no workers).
     node tools/proto_web/balance/boss4.js [--seeds 20] [--bands OK,STRONG] [--held 0,3,5] [--builds BLOCK,CHAIN,...] [--lever k=v,k=v] [--out file.md] [--json file.json]
   The offers are answered by an ANSWER VECTOR (entry k = the k-th offer made: 1 accept, 0 decline). The search tries the vectors in order of how many offers they accept (none, then every one-accept vector, ...) and stops at the first
   one that wins: the cell's "least help" line. A cell no vector wins is a loss. Which sites are held (fixed): 0 = none, 3 = A3 B3 C3, 5 = all five. The scenario is built exactly like the dev scenarios (kind boss, heat BOSS_HEAT, boss4 spec).
   Nothing is tuned to the table: it is a report. Output: a table per band (win %, tries, build x held), the share of winning searches by the number of offers accepted, the longest fight. */
"use strict";
const fs = require("fs");
const a = process.argv.slice(2);
const arg = (k, d) => { const i = a.indexOf(k); return i >= 0 ? a[i + 1] : d; };
const SEEDS = +arg("--seeds", 20), BANDS = arg("--bands", "OK,STRONG").split(","), HELD = arg("--held", "0,3,5").split(",").map(Number);
const LEVERS = {}; for (const kv of (arg("--lever", "") || "").split(",").filter(Boolean)) { const [k, v] = kv.split("="); LEVERS[k] = +v; }
const SITES = ["A3", "B3", "C3", "D3", "E3"];
const X = require("./load.js"); X.TKB.setCap(400);
for (const k of Object.keys(LEVERS)) { if (k in X.CL) X.CL[k] = LEVERS[k]; else if (k in X.TK.LV) X.TK.LV[k] = LEVERS[k]; else throw new Error("unknown lever " + k); }
/** the fight search with an answer vector for the offers (vec[k] for the k-th offer made); a search turn is the page's TKB.best, an offer is answered when it opens */
function fightVec(TK, TKB, s, vec) { let n = 0; while (!s.outcome && s.turn < 200) { if (s.b4 && s.b4.open) { TK.b4Offer(s, !!vec[s.b4.offN - 1]); continue; } const [, p] = TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; }
/** every answer vector of length n, fewest accepts first (ties in numeric order of the bits, offer 1 = bit 0) */
function vectors(n) { const V = []; for (let m = 0; m < (1 << n); m++) V.push(Array.from({ length: n }, (_, k) => (m >> k) & 1)); return V.sort((p, q) => p.reduce((x, y) => x + y, 0) - q.reduce((x, y) => x + y, 0) || (p.join("") < q.join("") ? -1 : 1)); }
const BUILDS = (arg("--builds", "") || X.TK.BUILDS.map(b => b.id).join(",")).split(",");
const results = [];
for (const band of BANDS) for (const h of HELD) for (const b of BUILDS) {
  const r = X.refDeck(b, band, "boss");
  for (let k = 1; k <= SEEDS; k++) {
    const row = { build: b, band, held: h, k };
    try {
      const mk = () => X.DEV.scenarioBuild({ kind: "boss", seed: 3000 + k, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss4: { held: SITES.slice(0, h) } }).S;
      const nOff = mk().b4.off.length; row.offers = nOff; let tries = 0, last = null;
      for (const vec of vectors(nOff)) { const S = mk(), h0 = S.rhp; tries++; fightVec(X.TK, X.TKB, S, vec); last = { S, vec, h0 }; if (S.outcome === "won") break; }
      const S = last.S; row.tries = tries; row.won = S.outcome === "won" ? 1 : 0; row.acc = row.won ? last.vec.reduce((x, y) => x + y, 0) : -1; row.vec = last.vec.join(""); row.turns = S.overTurn || S.turn; row.lost = last.h0 - Math.max(0, S.rhp); row.bp = S.bp; row.ended = S.outcome ? 1 : 0;
    } catch (e) { row.err = String(e.stack).split("\n").slice(0, 2).join(" / "); }
    results.push(row);
  }
}
const pct = (n, d) => d ? Math.round(1000 * n / d) / 10 : 0, mean = v => v.length ? Math.round(10 * v.reduce((x, y) => x + y, 0) / v.length) / 10 : 0;
const ok = results.filter(r => !r.err), errs = results.filter(r => r.err);
let md = "# BOSS4 INFORMED CONSENT bench (build " + X.BUILD_ID + (Object.keys(LEVERS).length ? ", levers " + JSON.stringify(LEVERS) : "") + ", " + SEEDS + " seeds per cell)\n\nWin % per build, sites held 0 / 3 / 5 (held: 0 = none, 3 = A3 B3 C3, 5 = all). Fight search over the answer vectors (fewest accepted offers first: a win = some line wins); nothing tuned.\n\n";
for (const band of BANDS) {
  md += "## " + band + " deck\n\n| build | " + HELD.map(h => "held " + h + " win %").join(" | ") + " | turns (held 3) | health lost (held 3) |\n|---|" + HELD.map(() => "---").join("|") + "|---|---|\n";
  for (const b of BUILDS) { const cells = HELD.map(h => ok.filter(r => r.build === b && r.band === band && r.held === h)); const c3 = ok.filter(r => r.build === b && r.band === band && r.held === 3); md += "| " + b + " | " + cells.map(c => pct(c.filter(r => r.won).length, c.length)).join(" | ") + " | " + mean(c3.map(r => r.turns)) + " | " + mean(c3.map(r => r.lost)) + " |\n"; }
  md += "| **all builds** | " + HELD.map(h => { const c = ok.filter(r => r.band === band && r.held === h); return "**" + pct(c.filter(r => r.won).length, c.length) + "**"; }).join(" | ") + " | " + mean(ok.filter(r => r.band === band && r.held === 3).map(r => r.turns)) + " | " + mean(ok.filter(r => r.band === band && r.held === 3).map(r => r.lost)).toString() + " |\n\n";
}
md += "## Offers accepted by the least-help winning line (share of all searches, a loss = no vector wins)\n\n| band | held | offers made (mean) | accept 0 | accept 1 | accept 2 | accept 3 | no winning line |\n|---|---|---|---|---|---|---|---|\n";
for (const band of BANDS) for (const h of HELD) { const c = ok.filter(r => r.band === band && r.held === h); md += "| " + band + " | " + h + " | " + mean(c.map(r => r.offers)) + " | " + [0, 1, 2, 3].map(n => pct(c.filter(r => r.won && r.acc === n).length, c.length)).join(" | ") + " | " + pct(c.filter(r => !r.won).length, c.length) + " |\n"; }
md += "\nsearches " + ok.length + ", fights played " + ok.reduce((x, r) => x + r.tries, 0) + ", ended " + ok.filter(r => r.ended).length + ", longest " + Math.max(...ok.map(r => r.turns)) + " turns, reached phase 3 " + ok.filter(r => r.bp === 3).length + "\n";
if (errs.length) md += "errors: " + errs.length + " (first: " + errs[0].err + ")\n";
console.log(md); const o = arg("--out", ""); if (o) fs.writeFileSync(o, md); const j = arg("--json", ""); if (j) fs.writeFileSync(j, JSON.stringify(results));
