#!/usr/bin/env node
/* C6 sanity table (designer 2026-12-01 B6: no win-rate benches until the content is in place): each new weapon ALONE, star 1, one level-3 operative on the
   reference spot (cell 27, next to the path entry), ten entries of ONE unit in one wave (the Scrap Swarm brings 3 bodies an entry: 30), eight ticks, the C5 / C6
   rules on, one round; the number is kills. A weapon with a 0 row has no job on this line; a weapon that is best on every column would be best against everything.
   node tools/proto_web/balance/c6_kill_table.js [--md]    (SMG and the Pulse Beam are printed as two references) */
"use strict";
const path = require("path");
const X = require(path.join(__dirname, "load.js"));
const AM = X.AM;
const NEW = ["EMP", "WORMP", "GAUSS", "SONIC", "CRYO", "THERM", "TESLA", "PRISM"], REF = ["SMG", "PULSE"];
const UN = ["T", "B", "H", "R", "D", "S", "W", "M", "F", "E", "A", "Z", "K", "N"];
function kills(wk, u) {
  const s = AM.newState(7, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk], sst: [1], smod: [null] }], lv: { rDmgType: 1, rShield: 1, rBehavior: 1, rWeapon6: 1 } });
  s.hpPct = 100; s.ops[0].spot = 27; s.ops[0].last = 27; s.waves[0] = []; for (let i = 0; i < 10; i++) s.waves[0].push({ k: u, cut: false, lane: 1 });
  return AM.resolveRound(s).kills.length;
}
const rows = REF.concat(NEW).map(w => [w, ...UN.map(u => kills(w, u))]);
const best = UN.map((u, j) => Math.max(...NEW.map(w => rows.find(r => r[0] === w)[j + 1])));
const out = [];
out.push(["weapon", ...UN].join(process.argv.includes("--md") ? " | " : "\t"));
for (const r of rows) out.push(r.map((v, j) => j && NEW.includes(r[0]) && v === best[j - 1] && v > 0 ? v + "*" : v).join(process.argv.includes("--md") ? " | " : "\t"));
console.log(out.join("\n")); console.log("* = the most kills among the eight new weapons on that unit (ties starred)");
const jobs = NEW.map(w => [w, UN.filter((u, j) => { const r = rows.find(q => q[0] === w); return r[j + 1] > 0 && r[j + 1] === best[j]; }).length]);
console.log("columns each new weapon is best on: " + jobs.map(j => j[0] + " " + j[1]).join(", "));
