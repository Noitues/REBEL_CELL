#!/usr/bin/env node
// What each talent is worth alone, on the street and in a raid: the same fights and the same raids with it and without it. Nothing is tuned here.
//   node bal_talents.js raids  [--from 1] [--deals 40] [--kinds 1,2,3] [--only CQB,FORT] [--jobs 4] [--set file.json] [--out file.json]   its owner holds the site under attack; the quicker careful bot
//   node bal_talents.js fights [--from 1] [--deals 2] [--only ...] [--health 8] [--jobs 4] [--out file.json]                                 tier 3 enemies, reference decks of every family, two helpers of level 3; the strong bot
//   node bal_talents.js table file.json
'use strict';
const fs = require('fs'), { fork } = require('child_process'), avg = l => l.length ? l.reduce((a, b) => a + b, 0) / l.length : 0;

/** One raid, seed and kind, played for each class without any talent and once for each talent: [{id, cls, seed, raid, left, cost, start, credits}]. */
function raidsOf(q) {
  const S = require('./raid_rules.js'), B = require('./raid_bot.js'), GR = S.GROW, W = S.G, r = W.rng(q.seed * 57 + q.raid), power = W.deal(S.POWERS, 4, r).concat(W.deal(S.POWERS, 4, r)).slice(0, [1, 3, 5, 6][q.raid]), out = [];
  const world = W.worldOf(q.seed), sd = S.raidSeed(q.seed, q.raid), play = (cls, id) => {
    const others = S.CLASSES.filter(c => c !== cls), crew = [cls, others[q.seed % 3], others[(q.seed + 1) % 3]].map((kind, k) => ({ sign: S.signOf(q.seed, k), kind })), me = crew[0].sign, o = { raid: q.raid, hard: q.raid > 0, power, world: q.seed, crew, who: null, talents: id ? { [me]: [id] } : null, more: +q.more || 0 }, p = S.newRaid(sd, o), d = p.places[0].d, s = S.newRaid(sd, Object.assign(o, { locks: { [me]: d } })), t = B.play('careful', s, q.seed, { quick: true, tries: 1 }), hunted = id === 'HEAD' && s.units.some(u => u.out && u.n >= 0 && S.lineAt(s, 'HEAD', u.n));
    out.push({ kind: 'raid', id: id || '', cls, seed: q.seed, raid: q.raid, left: t.left, cost: t.cost, start: s.start, hunted });
  };
  S.CLASSES.forEach(c => play(c, '')); q.ids.forEach(id => play(GR.LINES_OF[id] && GR.LINES_OF[id].cls || S.CLASSES[q.seed % 4], id)); return out;
}
/** Fights of one family and one round of enemies: without a talent and with each: [{id, fam, eid, won, hurt, turns}]. */
function fightsOf(q) {
  const A = require('./node_api.js'), G = A.core(), N = G.N, FW = N.FW, B = A.bots(), GR = G.GR, F = FW.FAMILIES[q.fam], R = require('./bal.js').REF[3], out = [], help = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'].filter(c => c !== F.cls).slice(0, 2).map((c, i) => ({ id: 'H' + i, c, lv: 3 })), helpers = up => help.map(h => Object.assign(N.helpOf({ cs: h.id, cls: h.c, level: h.lv + up }), {}));
  const deck = FW.STARTER(F.sig).concat(F.grow.slice(0, R.grow), R.more.map(k => k === 'SIG' ? F.sig : k));
  ['dish', 'trial', 'blood', 'centrifuge', 'codeblue', 'billing'].forEach((eid, k) => [''].concat(q.ids).forEach(id => {
    const own = GR.SIGS.includes(id), s = B.duel({ eid, seed: (q.seed * 97 + k) * 7919 + 13, fam: q.fam, deck: deck.concat(own || id === 'CROSS' ? F.sig : []), opt: { mode: 'block', integ: N.RULES.SCALE, perks: (own || !id || !FW.PERKS[id] || FW.PERKS[id].st !== 'FIGHT' ? [] : [id]).concat(R.imps), holster: id === 'HOLSTER' ? F.sig : '', bench: helpers(id === 'TRAINER' && GR.ON_STREET ? GR.ON_STREET.TRAINER : 0), corpDamage: 0, corpHpBonus: q.health, toll: GR.WEDGE_COST, shields: GR.SHIELDS } }, 'strong', 60), won = s.outcome === 'win' && !s.down;
    out.push({ kind: 'fight', id, fam: q.fam, cls: F.cls, eid, seed: q.seed, won, hurt: won ? N.RULES.SCALE - s.integ : N.RULES.SCALE, turns: s.turn });
  })); return out;
}
function table(rows) {
  const ids = [...new Set(rows.map(r => r.id))].filter(k => k), out = [], f = (v, n) => (v >= 0 ? '+' : '') + v.toFixed(n === undefined ? 1 : n), se = l => { const m = avg(l); return Math.sqrt(avg(l.map(v => (v - m) ** 2)) / Math.max(1, l.length - 1)); };
  if (rows[0].kind === 'raid') { const base = new Map(rows.filter(r => !r.id).map(r => [r.cls + r.seed + '/' + r.raid, r])), l = ids.map(id => { const g = rows.filter(r => r.id === id), d = g.map(r => base.get(r.cls + r.seed + '/' + r.raid).left - r.left), c = g.map(r => base.get(r.cls + r.seed + '/' + r.raid).cost - r.cost); return { id, n: g.length, d: avg(d), se: se(d), c: avg(c), ce: se(c), hunted: g.filter(r => r.hunted).length }; }).sort((a, b) => b.d - a.d), mid = l.length ? l[Math.floor(l.length / 2)].d : 0; const z = rows.filter(r => !r.id); out.push('Without: ' + avg(z.map(r => r.left)).toFixed(1) + ' of ' + avg(z.map(r => r.start)).toFixed(1) + ' evidence left, HQ -' + avg(z.map(r => r.cost)).toFixed(1) + '%. The middle one: ' + mid.toFixed(1) + ' evidence.', '', '| talent | raids | more evidence burned | HQ health saved, % |', '| --- | --- | --- | --- |'); l.forEach(q => out.push('| ' + q.id + (q.hunted ? ' (paid in ' + q.hunted + ')' : '') + ' | ' + q.n + ' | ' + f(q.d) + ' (± ' + q.se.toFixed(1) + ') | ' + f(q.c) + ' (± ' + q.ce.toFixed(1) + ') |')); }
  else { const base = new Map(rows.filter(r => !r.id).map(r => [r.fam + r.eid + r.seed, r])), l = ids.map(id => { const g = rows.filter(r => r.id === id), d = g.map(r => base.get(r.fam + r.eid + r.seed).hurt - r.hurt); return { id, n: g.length, w: g.filter(r => r.won).length - g.filter(r => base.get(r.fam + r.eid + r.seed).won).length, d: avg(d), se: se(d) }; }).sort((a, b) => b.d - a.d), z = rows.filter(r => !r.id); out.push('Without: won ' + z.filter(r => r.won).length + ' of ' + z.length + ', ' + avg(z.map(r => r.hurt)).toFixed(1) + ' health lost (a lost fight counts as 15).', '', '| talent | fights | more won | less health lost |', '| --- | --- | --- | --- |'); l.forEach(q => out.push('| ' + q.id + ' | ' + q.n + ' | ' + f(q.w, 0) + ' (' + f(100 * q.w / q.n) + '%) | ' + f(q.d, 2) + ' (± ' + q.se.toFixed(2) + ') |')); }
  return out.join('\n');
}
if (process.argv[2] === 'worker') process.on('message', q => { let r; try { require('./growth.js').set(q.set); r = q.what === 'raids' ? raidsOf(q) : fightsOf(q); } catch (e) { r = [{ error: e.stack }]; } process.send(r, () => process.disconnect()); });
else if (process.argv[2] === 'table') console.log(table(JSON.parse(fs.readFileSync(process.argv[3], 'utf8'))));
else if (require.main === module) {
  const what = process.argv[2], a = { from: 1, deals: what === 'raids' ? 40 : 2, kinds: '1,2,3', more: 0, only: '', health: 8, jobs: 4, set: '', out: '' }; for (let i = 3; i < process.argv.length; i += 2) a[process.argv[i].slice(2)] = process.argv[i + 1]; const GR = require('./growth.js'), rows = [], todo = [], set = a.set ? JSON.parse(fs.readFileSync(a.set, 'utf8')) : null, seeds = Array.from({ length: +a.deals }, (_, i) => +a.from + i), ids = a.only ? a.only.split(',') : GR.SIGS.concat(GR.MAJORS, what === 'fights' ? GR.MINOR : GR.SMALL ? Object.keys(GR.SMALL).map(k => GR.MINOR.find(q => GR.MINOR_RAID[q] === k)) : []) /* in a raid one minor stands for all of its kind */;
  if (what === 'raids') seeds.forEach(seed => a.kinds.split(',').forEach(k => todo.push({ what, seed, raid: +k, more: a.more, ids: ids.filter(k => !GR.LINES_OF[k] || GR.LINES_OF[k].at === 'area' && k !== 'CROSS'), set }))); else Object.keys(require('./fw.js').FAMILIES).forEach(fam => seeds.forEach(seed => todo.push({ what, fam, seed, health: +a.health, ids, set })));
  let open = 0; const next = () => { while (open < Math.min(4, +a.jobs) && todo.length) { const p = fork(__filename, ['worker']); open++; p.send(todo.shift()); p.on('message', l => { l.forEach(r => r.error ? console.log('CRASHED ' + r.error) : rows.push(r)); if (a.out) fs.writeFileSync(a.out, JSON.stringify(rows)); }); p.on('exit', () => { open--; if (!open && !todo.length) console.log(table(rows)); else next(); }); } }; next();
}
