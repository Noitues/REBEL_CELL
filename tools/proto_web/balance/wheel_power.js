#!/usr/bin/env node
/* V54: raid power per level 1-5 for each class, the flat talent list against the talent wheel (the bot's greedy placement and the best joint placement of the
   same picks). Raid power = AM.WH.power (page opPower): static damage per round of the operative's calcs + reach + wall-hp auras; no unit state.
   One operative (class starter weapon, no traits) in a fresh raid state per seed; levels 2..5 each roll the real offer (flat: rollOffer, wheel: the wheel roll on the raid
   stream), the bot picks (AMR_BOT.talents: flat = its value table, wheel = greedy by power, ties by entry then lowest slot text); `best` = the same entries
   placed in the best of all joint placements (6 per ring), ties to the lowest text.
   node tools/proto_web/balance/wheel_power.js [seeds=20] [--out file.md] */
"use strict";
const path = require("path"), fs = require("fs");
const X = require(path.join(__dirname, "load.js")); X.FCS.bot = 1;
const AM = X.AM, W = AM.WH;
const SEEDS = +(process.argv[2] && /^\d+$/.test(process.argv[2]) ? process.argv[2] : 20);
const OUT = process.argv.includes("--out") ? process.argv[process.argv.indexOf("--out") + 1] : null;
const STARTER = { SAPPER: "SMG", HACKER: "LANCE", GUNNER: "RAIL", FIXER: "BARRIER" };
const CLASSES = ["SAPPER", "HACKER", "GUNNER", "FIXER"];
const mk = (seed, cls, wheel) => AM.newState(seed, { lv: { wheelRule: wheel }, roster: [{ cs: "Op", cls, traits: [], lv: 1, xp: 0, tal: [], offers: [], starters: [STARTER[cls]], sst: [1], smod: [null] }] });
/* climb to level 5; returns power per level (index 1..5) and, for a wheel, the picked entries */
function climb(seed, cls, wheel) {
  const s = mk(seed, cls, wheel), o = s.ops[0], P = [null, W.power(s, o)], picked = [];
  for (let L = 2; L <= 5; L++) {
    o.lv = L; const off = AM.rollOffer(s, o); if (off.length) o.offers.push(off);
    if (wheel && o.offers.length) { const e = o.offers[0]; const before = JSON.stringify(o.wheel); AM.BOT.talents(s); picked.push(JSON.parse(JSON.stringify({ off: e, now: o.wheel, before }))); }
    else AM.BOT.talents(s);
    P[L] = W.power(s, o);
  }
  return { P, s, o };
}
/* the best joint placement of the entries the bot chose (re-derived: the entry whose stickers match the bot's wheel ring) */
function best(seed, cls) {
  const r = climb(seed, cls, 1), s = r.s, o = r.o, w = o.wheel; const out = [null, r.P[1], null, null, null, null];
  /* sheets as the bot took them: ring k holds MAJOR + 2 MINORs (a set); the core is the signature */
  const rings = [0, 1, 2].map(k => { const cells = [0, 1, 2].map(i => w.seg[W.cell(k, i)]).filter(x => x); return cells.length === 3 ? cells : null });
  const core = w.core;
  const w0 = JSON.parse(JSON.stringify(o.wheel)), t0 = o.tal.slice();
  const ev = (segs) => { o.wheel = { core, seg: segs }; o.tal = [core, ...segs.filter(x => x)]; return W.power(s, o) };
  const perms = W.perms(3);
  const bestAt = (n) => { let b = -1; const rec = (k, segs) => { if (k === n) { const v = ev(segs); if (v > b + 1e-9) b = v; return } for (const pl of perms) { const sg = segs.slice(); rings[k].forEach((st, j) => { sg[W.cell(k, +pl[j])] = st }); rec(k + 1, sg) } }; rec(0, W.empty().seg); return b };
  out[2] = core ? ev(W.empty().seg) : r.P[2];
  for (let L = 3; L <= 5; L++) out[L] = rings.slice(0, L - 2).every(x => x) ? bestAt(L - 2) : r.P[L];
  o.wheel = w0; o.tal = t0; return out;
}
const mean = a => a.reduce((x, y) => x + y, 0) / a.length;
const rows = [], res = {};
for (const cls of CLASSES) {
  const F = [], B = [], Z = [];
  for (let seed = 1; seed <= SEEDS; seed++) { F.push(climb(seed, cls, 0).P); B.push(climb(seed, cls, 1).P); Z.push(best(seed, cls)) }
  for (let L = 1; L <= 5; L++) { const f = mean(F.map(p => p[L])), b = mean(B.map(p => p[L])), z = mean(Z.map(p => p[L])); res[`${cls}.${L}`] = { flat: f, bot: b, best: z }; rows.push([cls, L, f.toFixed(2), b.toFixed(2), z.toFixed(2), (b - f >= 0 ? "+" : "") + (b - f).toFixed(2)]) }
}
let md = `Raid power per level (AM.WH.power = static damage per round + reach + wall-hp auras of the operative's calcs; mean of ${SEEDS} seeds; one operative, class starter weapon ${JSON.stringify(STARTER)}, no traits)\n\n| class | level | flat list | wheel, bot placement | wheel, best placement | wheel (bot) - flat |\n|---|---|---|---|---|---|\n`;
md += rows.map(r => "| " + r.join(" | ") + " |").join("\n") + "\n";
/* the 60 reference crews: flat list vs wheel (sum of the three operatives' power) */
{
  const per = {};
  for (const line of Object.keys(AM.RREF_LINES)) for (const str of AM.RREF_STR) for (const heat of AM.RREF_HEATS) {
    const sp = AM.rrefSpec(line, str, heat); let f = 0, w = 0;
    for (const c of sp.crew) {
      const w0 = c.weapons[0], ro = (tal, wheel) => ({ cs: "Ref", cls: c.cls, traits: (c.traits || []).slice(), lv: c.lv, xp: 0, tal, offers: [], ...(wheel ? { wheel } : {}), starters: [w0.k], sst: [w0.st], smod: [w0.mod || null] });
      const s1 = AM.newState(1, { roster: [ro(c.talents.slice())] }); f += W.power(s1, s1.ops[0]);
      const s2 = AM.newState(1, { roster: [ro([c.wheel.core, ...c.wheel.seg].filter(x => x), c.wheel)] }); w += W.power(s2, s2.ops[0]);
    }
    const k = heat + "/" + str; (per[k] = per[k] || []).push([f, w]);
  }
  md += "\nReference crews (the 5 role lines pooled, sum of the 3 operatives' raid power; flat list -> wheel)\n\n| Heat | strength | flat | wheel | difference |\n|---|---|---|---|---|\n";
  for (const heat of AM.RREF_HEATS) for (const str of AM.RREF_STR) { const a = per[heat + "/" + str]; const f = mean(a.map(x => x[0])), w = mean(a.map(x => x[1])); md += `| ${heat} | ${str} | ${f.toFixed(2)} | ${w.toFixed(2)} | ${(w - f >= 0 ? "+" : "") + (w - f).toFixed(2)} |\n` }
}
console.log(md); if (OUT) fs.writeFileSync(OUT, md);
