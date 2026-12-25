#!/usr/bin/env node
// Measurements of the joined campaign by its bots. Nothing is tuned here; it shows what happens.
//   node bal.js campaigns [--from 1] [--deals 12] [--jobs 4] [--jump raid4|last] [--out file.json]     whole campaigns: the careful bot of Slow Burn 13 for the raids and the map, the strong bot for the streets
//   node bal.js streets [--from 1] [--deals 12] [--jobs 4] [--out file.json]                           the strength of the netrun bots: streets of every tier, starter and reference decks, both bots on the same seeds
//   node bal.js table file.json
'use strict';
const fs = require('fs'), path = require('path'), { fork } = require('child_process');

// ---- one whole campaign ----
/** Who runs: whoever has the most cards and implants (the first of the crew when they are alike). */
const pickRunner = C => C.crew.slice().sort((a, b) => b.deck.length + 2 * b.imps.length - a.deck.length - 2 * a.imps.length)[0];
function campaign(seed, jump) {
  const A = require('./node_api.js'), G = A.core(), S = G.S, B = require('../raid_mock_slowburn13/bal.js'), t0 = Date.now(), j = G.begin(seed, jump || false), c = j.c, C = j.C, lost = [], nets = [], raids = []; let guard = 0, streetMs = 0;
  while (G.phase() !== 'end' && guard++ < 80) {
    const p = G.phase(), adds = k => { const d = B.swapFor(c, k); return d === 'none' ? -1 : 0; };
    if (p === 'gain') { const k = c.offer.slice().sort((x, y) => adds(y) - adds(x))[0], d = B.swapFor(c, k); S.pick(c, d === 'none' ? null : k, d === 'none' ? undefined : d); }
    else if (p === 'work') { const no = S.leave(c, B.bestWork(c) || B.anyWork(c)); if (no) throw new Error(no); }
    else if (p === 'map') { const i = c.runs.map((q, k) => ({ k, v: B.worthRun(c, k) })).sort((x, y) => y.v - x.v || x.k - y.k)[0].k; const no = S.run(c, i, c.runs[i].power ? B.swapFor(c, c.runs[i].power) : undefined); if (no) throw new Error(no); }
    else if (p === 'raid') { const was = c.crew.map(q => q.sign), raid = c.results.length + 1, places = c.s.goals ? c.s.goals.length : 0; B.play('careful', c.s, seed * 10 + c.raid + j.again, { quick: true }); S.closeRaid(c); was.filter(q => !c.crew.some(x => x.sign === q)).forEach(() => lost.push('raid ' + raid)); const r = c.results[c.results.length - 1]; raids.push({ raid, places, left: r.left, cost: r.cost, hq: c.hq, stayed: r.behind.length + (r.stayed ? 1 : 0) }); }
    else if (p === 'runner') {
      const who = pickRunner(C), n0 = C.fights.length, m0 = j.moves.length, d0 = who.deck.length, i0 = who.imps.length, k0 = C.credits, last = G.isLast(), t = Date.now(); G.move('runner', who.cs); A.playStreet(G); streetMs += Date.now() - t;
      const q = j.nets[j.nets.length - 1], fs_ = C.fights.slice(n0), end = fs_[fs_.length - 1]; if (!q.won) lost.push(last ? 'HQ netrun' : 'netrun ' + q.tier); nets.push({ tier: q.tier, won: q.won, cls: who.cls, fam: G.N.familyOf(who), layer: q.layer, by: q.won ? '' : end && end.enemy, had: d0, fights: fs_.length, moves: j.moves.length - m0, turns: fs_.reduce((a, f) => a + f.turns, 0), cards: who.deck.length - d0, imps: who.imps.length - i0, credits: C.credits - k0, hp: end ? end.to : 0 });
    } else if (p === 'hand') G.move('on');
  }
  const s = JSON.parse(JSON.stringify(G.saved())), d = G.digest(), t1 = Date.now(); G.replay(s); return { kind: 'campaign', seed, end: j.end, stuck: !j.end, hq: c.hq, raids, nets, lost, crew: c.crew.length, tries: j.tries, credits: C.credits, decks: C.crew.map(o => o.deck.length + '+' + o.imps.length), fights: C.fights.length, moves: j.moves.reduce((a, e) => a + (e.m === 'net' ? 1 : 0), 0), same: G.digest() === d, load: Date.now() - t1, s: Math.round((t1 - t0) / 1000), netS: Math.round(streetMs / 1000) };
}

// ---- the strength of the netrun bots ----
/** Reference decks: what somebody who won the streets before this one carries, chosen by hand: the family's own cards and a few plain implants. The starter deck is what everybody begins with. */
const REF = { 1: { grow: 2, more: [], imps: [] }, 2: { grow: 4, more: ['BATTERY'], imps: ['I_BALLAST'] }, 3: { grow: 4, more: ['BATTERY', 'SIG'], imps: ['I_BALLAST', 'I_CORTEX'] }, 4: { grow: 4, more: ['BATTERY', 'SIG', 'OVERCLOCK'], imps: ['I_BALLAST', 'I_CORTEX', 'I_PLATED'] } };
/** One street: {tier 1 to 4 (4: the corp HQ), seed, deck: starter | ref, bot}. The seed settles who runs (every family in turn), the street, its fights and what it offers. */
function streetOf(q) {
  const A = require('./node_api.js'), N = A.core().N, FW = N.FW, fams = Object.keys(FW.FAMILIES), f = fams[q.seed % fams.length], F = FW.FAMILIES[f], t0 = Date.now(), mates = ['HACKER', 'GUNNER', 'FIXER', 'SAPPER'].filter(k => k !== F.cls).slice(0, 2);
  const C = N.cell(q.seed, [{ sign: 'ONE', kind: F.cls }, { sign: 'TWO', kind: mates[0] }, { sign: 'SIX', kind: mates[1] }]), o = C.crew[0]; o.wheel.core = Object.keys(FW.SIGNATURES).find(k => FW.SIGNATURES[k] === f); o.deck = FW.STARTER(F.sig); if (q.deck === 'ref') { const r = REF[q.tier]; o.deck = o.deck.concat(F.grow.slice(0, r.grow), r.more.map(k => k === 'SIG' ? F.sig : k)); o.imps = r.imps.slice(); } C.credits = 0;
  const d0 = o.deck.length, i0 = o.imps.length; N.quiet(true); N.start(C, 'ONE', q.tier > 3 ? { hq: true, name: 'CORP HQ', seed: 4099 } : { name: 'STREET', tier: q.tier, seed: q.seed * 16 + q.tier }); A.bots().street(C, q.bot); const e = C.fights[C.fights.length - 1];
  return Object.assign({}, q, { kind: 'street', fam: f, won: C.jn.won, layer: C.jn.layer, by: C.jn.won ? '' : e ? e.enemy : '', fights: C.fights.length, turns: C.fights.reduce((a, x) => a + x.turns, 0), hurt: C.fights.reduce((a, x) => a + x.from - x.to, 0), cards: C.jn.won ? o.deck.length - d0 : 0, imps: C.jn.won ? o.imps.length - i0 : 0, credits: C.credits, s: (Date.now() - t0) / 1000 });
}

// ---- tables ----
const avg = l => l.length ? l.reduce((a, b) => a + b, 0) / l.length : 0, f1 = v => v.toFixed(1), pc = (a, b) => a + ' of ' + b + (b ? ' (' + Math.round(100 * a / b) + '%)' : ''), tally = l => { const m = {}; l.forEach(k => { m[k] = (m[k] || 0) + 1; }); return Object.keys(m).sort((a, b) => m[b] - m[a] || (a < b ? -1 : 1)).map(k => k + ' ' + m[k]).join(', ') || '-'; };
function streetTable(rows) {
  const out = ['| tier | deck | simple bot | strong bot | fights won, simple | fights won, strong | strong: lost to | turns a fight, simple / strong |', '| --- | --- | --- | --- | --- | --- | --- | --- |'], won = l => l.reduce((a, r) => a + r.fights - (r.won ? 0 : 1), 0), all = l => l.reduce((a, r) => a + r.fights, 0);
  [1, 2, 3, 4].forEach(t => ['starter', 'ref'].forEach(d => { const g = b => rows.filter(r => r.tier === t && r.deck === d && r.bot === b), a = g('simple'), b = g('strong'); if (!a.length && !b.length) return; const T = l => f1(l.reduce((x, r) => x + r.turns, 0) / Math.max(1, all(l))); out.push('| ' + (t > 3 ? 'corp HQ' : t) + ' | ' + (d === 'ref' ? 'reference' : d) + ' | ' + pc(a.filter(r => r.won).length, a.length) + ' | ' + pc(b.filter(r => r.won).length, b.length) + ' | ' + pc(won(a), all(a)) + ' | ' + pc(won(b), all(b)) + ' | ' + tally(b.filter(r => !r.won).map(r => r.by)) + ' | ' + T(a) + ' / ' + T(b) + ' |'); }));
  const w = rows.filter(r => r.bot === 'strong' && r.won && r.tier < 4 && r.deck === 'starter'); out.push('', 'A street won by the strong bot with a starter deck brings ' + f1(avg(w.map(r => r.cards))) + ' cards, ' + f1(avg(w.map(r => r.imps))) + ' implants, ' + f1(avg(w.map(r => r.credits))) + ' credits, in ' + f1(avg(w.map(r => r.fights))) + ' fights; ' + f1(avg(w.map(r => r.s))) + ' s to play.'); return out.join('\n');
}
function table(rows) {
  if (rows[0].kind === 'street') return streetTable(rows); const N = rows.flatMap(r => r.nets), out = [], line = (a, b) => out.push('| ' + a + ' | ' + b + ' |'); line('what', rows.length + ' campaigns, seeds ' + rows[0].seed + '-' + rows[rows.length - 1].seed); line('---', '---');
  line('campaigns won', pc(rows.filter(r => r.end && r.end.won).length, rows.length)); [1, 2, 3].forEach(t => { const l = N.filter(q => q.tier === t); line('netrun ' + t + ' (tier ' + t + ') won', pc(l.filter(q => q.won).length, l.length) + '; lost to ' + tally(l.filter(q => !q.won).map(q => q.by + ' on step ' + q.layer))); });
  const last = N.filter(q => q.tier === 4), came = rows.filter(r => r.nets.some(q => q.tier === 4)); line('came to the corp HQ', pc(came.length, rows.length)); line('won there', pc(came.filter(r => r.end.won).length, came.length) + ' campaigns, ' + pc(last.filter(q => q.won).length, last.length) + ' tries; lost to ' + tally(last.filter(q => !q.won).map(q => q.by + ' on step ' + q.layer))); line('won at try', tally(came.filter(r => r.end.won).map(r => 'try ' + r.nets.filter(q => q.tier === 4).length)));
  line('how campaigns end', tally(rows.map(r => r.stuck ? 'STUCK' : r.end.won ? 'won' : r.end.why === 'hq' ? 'the HQ is gone in raid ' + r.raids.length : 'nobody left after ' + (r.nets.length > r.raids.length - 1 && r.nets[r.nets.length - 1] && !r.nets[r.nets.length - 1].won ? 'a netrun' : 'raid ' + r.raids.length)))); line('people lost', tally(rows.flatMap(r => r.lost)) + '; ' + f1(avg(rows.map(r => r.lost.length))) + ' a campaign'); line('stayed behind', tally(rows.flatMap(r => r.raids).flatMap(q => Array(q.stayed).fill('raid ' + q.raid))));
  const most = Math.max(...rows.map(r => r.raids.length)); for (let k = 1; k <= most; k++) { const l = rows.flatMap(r => r.raids).filter(q => q.raid === k); line('raid ' + k + (k > 4 ? ' (after a lost try)' : ''), l.length + ' played, HQ -' + f1(avg(l.map(q => q.cost))) + '% on average, HQ after it ' + f1(avg(l.map(q => q.hq))) + '%' + (k > 3 ? '; places besides the HQ: ' + tally(l.map(q => String(q.places))).replace(/(\d+) (\d+)/g, '$1 in $2') : '')); }
  line('fights a campaign', f1(avg(rows.map(r => r.fights))) + ' (' + f1(avg(N.map(q => q.fights))) + ' a netrun, ' + f1(avg(N.filter(q => q.fights).map(q => q.turns / q.fights))) + ' turns a fight)'); line('netrun moves a campaign', f1(avg(rows.map(r => r.moves)))); [1, 2, 3].forEach(t => { const l = N.filter(q => q.won && q.tier === t); if (l.length) line('a won street of tier ' + t + ' brings', f1(avg(l.map(q => q.cards))) + ' cards, ' + f1(avg(l.map(q => q.imps))) + ' implants, ' + f1(avg(l.map(q => q.credits))) + ' credits'); }); line('credits never spent', f1(avg(rows.map(r => r.credits))));
  const by = {}; N.forEach(q => { const k = by[q.fam] = by[q.fam] || [0, 0]; k[1]++; if (q.won) k[0]++; }); line('netruns won by family', Object.keys(by).sort().map(k => k + ' ' + by[k][0] + '/' + by[k][1]).join(', ')); line('crashes, dead ends', rows.filter(r => r.stuck).length + '; replay the same in ' + rows.filter(r => r.same).length + ' of ' + rows.length + ', at most ' + Math.max(...rows.map(r => r.load)) + ' ms'); line('time', f1(avg(rows.map(r => r.s))) + ' s a campaign, ' + f1(avg(rows.map(r => r.netS))) + ' s of it the streets'); return out.join('\n');
}
const said = r => r.kind === 'street' ? 'tier ' + r.tier + ' ' + r.deck + ' ' + r.bot + ' seed ' + r.seed + ' (' + r.fam + '): ' + (r.won ? 'won' : 'lost on ' + r.layer + ' to ' + r.by) + ', ' + f1(r.s) + ' s' : 'seed ' + r.seed + ': ' + (r.end ? r.end.won ? 'won' : 'lost, ' + r.end.why : 'STUCK') + ', HQ ' + r.hq + '%, ' + r.nets.map(q => (q.tier > 3 ? 'HQ ' : 'T' + q.tier + ' ') + (q.won ? 'won' : 'lost on ' + q.layer)).join(', ') + ', ' + r.s + ' s (' + r.netS + ' s streets)';
/** Each job in a process of its own, at most four at a time, one line of progress each. */
function runAll(todo, jobs, out) {
  const rows = [], N = todo.length; let open = 0, broke = 0; const order = r => r.kind === 'street' ? r.seed * 100 + r.tier * 10 + (r.deck === 'ref' ? 2 : 0) + (r.bot === 'strong' ? 1 : 0) : r.seed;
  const next = () => { while (open < Math.min(4, jobs) && todo.length) { const q = todo.shift(), p = fork(__filename, ['worker']); let got = false; open++; p.send(q); p.on('message', l => { got = true; l.forEach(r => { if (r.error) { broke++; console.log('CRASHED ' + JSON.stringify(q) + ': ' + r.error); } else { rows.push(r); console.log(rows.length + ': ' + said(r)); } }); if (out) fs.writeFileSync(out, JSON.stringify(rows.sort((a, b) => order(a) - order(b)))); }); p.on('exit', () => { open--; if (!got) { broke++; console.log('CRASHED without a word: ' + JSON.stringify(q)); } if (!open && !todo.length) { rows.sort((a, b) => order(a) - order(b)); if (rows.length) console.log(table(rows)); process.exitCode = broke || rows.some(r => r.stuck) ? 1 : 0; } else next(); }); } }; next(); return N;
}
module.exports = { campaign, streetOf, table, REF };
if (require.main === module) {
  const cmd = process.argv[2]; if (cmd === 'worker') process.on('message', m => { let r; try { r = m.what === 'streets' ? m.list.map(streetOf) : [campaign(m.seed, m.jump)]; } catch (e) { r = [{ error: e.stack }]; } process.send(r, () => process.disconnect()); });
  else if (cmd === 'table') console.log(table(JSON.parse(fs.readFileSync(process.argv[3], 'utf8'))));
  else if (cmd !== 'campaigns' && cmd !== 'streets') console.log('node bal.js campaigns | streets [--from 1] [--deals 12] [--jobs 4] [--out file.json] | table file.json');
  else {
    const a = { from: 1, deals: 12, jobs: 4, out: '', jump: '', bots: 'simple,strong', tiers: '1,2,3,4' }; for (let i = 3; i < process.argv.length; i += 2) a[process.argv[i].slice(2)] = process.argv[i + 1]; const seeds = Array.from({ length: +a.deals }, (_, i) => +a.from + i), T = a.tiers.split(',').map(Number);
    runAll(cmd === 'campaigns' ? seeds.map(seed => ({ seed, jump: a.jump })) : seeds.flatMap(seed => a.bots.split(',').map(bot => ({ what: 'streets', list: T.flatMap(tier => ['starter', 'ref'].map(deck => ({ tier, seed, deck, bot }))) }))), +a.jobs, a.out);
  }
}
