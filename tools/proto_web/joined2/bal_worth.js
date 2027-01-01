#!/usr/bin/env node
// What a card or an implant is worth to each class, as worth.json has it: points of 100, the health of a fight saved by one more of it in a middling deck (a lost fight counts as all of it). The same fights with and without.
//   node bal_worth.js [--from 1] [--deals 4] [--jobs 2] [--out rows.json]     measures and saves its rows as they come
//   node bal_worth.js write rows.json [--old 0.5]                             into worth.json; old: how much of what stood there stays (those numbers came from other seeds)
'use strict';
const fs = require('fs'), path = require('path'), { fork } = require('child_process'), FILE = path.join(__dirname, 'worth.json'), EIDS = ['dish', 'trial', 'blood', 'centrifuge', 'codeblue', 'billing'];
/** One item for one family: [{fam, k, eid, seed, hurt}]. k '' = without any. */
function fightsOf(q) {
  const A = require('./node_api.js'), G = A.core(), N = G.N, FW = N.FW, B = A.bots(), GR = G.GR, F = FW.FAMILIES[q.fam], chip = !!FW.PERKS[q.k], deck = FW.STARTER(F.sig).concat(F.grow.slice(0, 2)), help = Object.keys(N.RULES.HP).filter(c => c !== F.cls).slice(0, 2).map((c, i) => N.helpOf({ cs: 'H' + i, cls: c, level: 2 })), out = [];
  for (let seed = q.from; seed < q.from + q.deals; seed++) EIDS.forEach((eid, k) => { const s = B.duel({ eid, seed: (seed * 97 + k) * 7919 + 13, fam: q.fam, deck: deck.concat(q.k && !chip ? q.k : []), opt: { mode: 'block', integ: N.RULES.SCALE, perks: chip ? [q.k] : [], bench: help, corpDamage: ({ GUNNER: 0, FIXER: 1 })[F.cls] === undefined ? 4 : ({ GUNNER: 0, FIXER: 1 })[F.cls], corpHpBonus: 6, wait: GR.CORP_WAITS, toll: GR.WEDGE_COST, shields: GR.SHIELDS } }, 'strong', 60), won = s.outcome === 'win' && !s.down; out.push({ fam: q.fam, k: q.k, eid, seed, hurt: won ? N.RULES.SCALE - s.integ : N.RULES.SCALE }); }); return out;
}
/** {family: {item: points}} of rows. */
function points(rows) { const base = {}, o = {}; rows.filter(r => !r.k).forEach(r => { base[r.fam + r.eid + r.seed] = r.hurt; }); rows.filter(r => r.k).forEach(r => { const q = o[r.fam] = o[r.fam] || {}; (q[r.k] = q[r.k] || []).push(base[r.fam + r.eid + r.seed] - r.hurt); }); Object.keys(o).forEach(f => Object.keys(o[f]).forEach(k => { o[f][k] = 100 / 15 * o[f][k].reduce((a, b) => a + b, 0) / o[f][k].length; })); return o; }
if (process.argv[2] === 'worker') process.on('message', q => { let r; try { r = fightsOf(q); } catch (e) { r = [{ error: q.k + ': ' + e.stack }]; } process.send(r); });
else if (process.argv[2] === 'write') {
  const p = points(JSON.parse(fs.readFileSync(process.argv[3], 'utf8'))), old = process.argv[4] === '--old' ? +process.argv[5] : 0.5, was = JSON.parse(fs.readFileSync(FILE, 'utf8')), out = {};
  Object.keys(p).sort().forEach(f => { out[f] = {}; Object.keys(p[f]).sort().forEach(k => { const w = was[f] && was[f][k]; out[f][k] = Math.round(10 * (w === undefined ? p[f][k] : old * w + (1 - old) * p[f][k])) / 10; }); }); fs.writeFileSync(FILE, JSON.stringify(out) + '\n'); console.log(Object.keys(out).map(f => f + ' ' + Object.keys(out[f]).length).join(', '));
} else if (require.main === module) {
  const a = { from: 1, deals: 4, jobs: 2, out: '' }; for (let i = 2; i < process.argv.length; i += 2) a[process.argv[i].slice(2)] = process.argv[i + 1]; const G = require('./node_api.js').core(), N = G.N, todo = [], rows = [];
  Object.keys(G.GR.ON_STREET.CARD).forEach(cls => { const fam = G.GR.ON_STREET.CARD[cls]; [''].concat(N.POOL[cls], N.CHIPS).forEach(k => todo.push({ fam, k, from: +a.from, deals: +a.deals })); }); let open = 0; const n = todo.length;
  for (let i = 0; i < Math.min(4, +a.jobs); i++) { const p = fork(__filename, ['worker']); open++; const next = () => todo.length ? p.send(todo.shift()) : p.disconnect(); p.on('message', l => { l.forEach(r => r.error ? console.log('CRASHED ' + r.error) : rows.push(r)); if (a.out) fs.writeFileSync(a.out, JSON.stringify(rows)); next(); }); p.on('exit', () => { if (!--open) { const p = points(rows); Object.keys(p).forEach(f => console.log(f + ': ' + Object.entries(p[f]).sort((x, y) => y[1] - x[1]).map(([k, v]) => k + ' ' + v.toFixed(0)).join(', '))); console.log(n + ' items'); } }); next(); }
}
