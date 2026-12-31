#!/usr/bin/env node
/* V57: forced-first doctrine runs and policy variants. Several campaign configs x seeds, 4 workers at most.
     node tools/proto_web/balance/doc_runs.js --seeds 1-4 --cfg name=<json levers> [--cfg ...] [--jobs 4] [--out file.json]
   Output: one line per config (wins, mean HQ left, operatives lost, SCORCHED EARTH banked, benched runs, sticker coverage, aimed repairs, raids held %) and the raw rows in --out. */
"use strict";
const fs = require("fs"), cp = require("child_process");
const a = process.argv.slice(2);
if (a[0] === "__w") {
  const X = require("./load.js"); const job = JSON.parse(Buffer.from(a[1], "base64").toString());
  for (const k of Object.keys(job.lv)) X.CL[k] = job.lv[k];
  const r = X.CMA_BOT.runOne(job.seed, {});
  const held = r.raids.filter(x => x.grade !== "overrun").length;
  process.stdout.write(JSON.stringify({ name: job.name, seed: job.seed, won: r.won, endKind: r.endKind, hq: r.hqLeft, lost: r.opsLost, scorch: r.scorch, docEnd: r.docEnd, combos: r.combos, benchRuns: r.benchRuns, aim: r.aim, raids: r.raids.length, held, netruns: r.netruns, taken: r.takenN, tal: r.tal }) + "\n"); process.exit(0);
}
const arg = (k, d) => { const i = a.indexOf(k); return i >= 0 ? a[i + 1] : d; };
const sr = (arg("--seeds", "1-4")).split("-").map(Number); const seeds = []; for (let s = sr[0]; s <= (sr[1] || sr[0]); s++) seeds.push(s);
const cfgs = []; a.forEach((x, i) => { if (x === "--cfg") { const [n, ...r] = a[i + 1].split("="); cfgs.push({ name: n, lv: JSON.parse(r.join("=") || "{}") }); } });
const jobs = []; for (const c of cfgs) for (const s of seeds) jobs.push({ name: c.name, lv: c.lv, seed: s });
const J = Math.min(4, +arg("--jobs", 4)); const rows = []; let next = 0, live = 0;
function pump() {
  while (live < J && next < jobs.length) {
    const j = jobs[next++]; live++;
    const ch = cp.spawn(process.execPath, [__filename, "__w", Buffer.from(JSON.stringify(j)).toString("base64")], { stdio: ["ignore", "pipe", "inherit"] });
    let out = ""; ch.stdout.on("data", d => out += d); ch.on("close", () => { live--; try { rows.push(JSON.parse(out.trim().split("\n").pop())); } catch (e) { rows.push({ name: j.name, seed: j.seed, err: 1 }); } pump(); });
  }
  if (!live && next >= jobs.length) done();
}
function done() {
  const o = arg("--out", ""); if (o) fs.writeFileSync(o, JSON.stringify(rows, null, 1));
  let md = "| config | n | won | HQ left | ops lost | SCORCHED banked | benched runs | raids held % | aimed / differs | stickers at end |\n|---|---|---|---|---|---|---|---|---|---|\n";
  for (const c of cfgs) { const r = rows.filter(x => x.name === c.name && !x.err); const n = r.length || 1; const sum = f => r.reduce((p, x) => p + (f(x) || 0), 0);
    const st = {}; for (const x of r) for (const d of (x.docEnd || "").split("+").filter(Boolean)) st[d.replace("b_cell_doctrine_", "")] = (st[d.replace("b_cell_doctrine_", "")] || 0) + 1;
    md += `| ${c.name} | ${r.length} | ${sum(x => x.won ? 1 : 0)} | ${(sum(x => x.hq) / n).toFixed(1)} | ${(sum(x => x.lost) / n).toFixed(2)} | ${(sum(x => x.scorch) / n).toFixed(2)} | ${(sum(x => x.benchRuns) / n).toFixed(1)} | ${Math.round(100 * sum(x => x.held) / Math.max(1, sum(x => x.raids)))} | ${sum(x => x.aim && x.aim.aimN)} / ${sum(x => x.aim && x.aim.aimDiff)} | ${JSON.stringify(st)} |\n`; }
  console.log(md);
}
pump();
