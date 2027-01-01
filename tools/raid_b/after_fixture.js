// Writes down what the browser makes of a finished raid, to hold RaidBAfter, RaidBBuild and RaidBKeep against: campaigns played by the browser's
// own bot, the netruns counted as won, and after every raid: how the campaign stood, how the raid ended, how the campaign stands then, which plays
// are offered, what each choice leaves, and whether works drawn by dice of its own could be built and what they would take.
// Nothing in the browser build is changed.
// Usage: node tools/raid_b/after_fixture.js <first seed> <last seed> <out.json> [raids a campaign] [folder of the browser build]
// The committed set: node tools/raid_b/after_fixture.js 4 6 tests/fixtures/raid_b/after_raids.json 6
'use strict';
const fs = require('fs'), path = require('path'), web = path.resolve(process.argv[6] || path.join(__dirname, '../proto_web/joined2'));
const A = require(path.join(web, 'node_api.js')), G = A.core(), S = G.S, W = S.G, B = require(path.join(web, 'raid_bot.js')), K = require(path.join(web, 'camp_bot.js'))(G, B);
const [from, to, out] = [+process.argv[2], +process.argv[3], process.argv[4]], RAIDS = +(process.argv[5] || 6), clean = v => JSON.parse(JSON.stringify(v));
const WORKS = ['DEAD', 'STEEL', 'ONEWAY', 'RUBBLE', 'GRID'];
const standOf = (j, c) => clean({ held: c.held, open: c.open, wanted: c.next, hit: c.hit, raids: j.raids, extra: j.extra, late: j.late, lasting: c.lasting, crew: c.crew.map(q => ({ sign: q.sign, kind: q.kind })), upgrades: c.power, burned: c.gone, locks: Object.fromEntries(Object.keys(j.locks).map(k => [k, j.locks[k].d])), hq: c.hq, pack: G.cell('PACK'), builds: c.shape.builds, scorch: c.shape.scorch, standing: c.standing });
/** How the raid ended: what is read of it afterwards, with the numbers of its own streets. */
const endOf = s => clean({ blocks: s.blocks, traps: s.traps.map(q => ({ n: q.n, kind: q.kind, twin: !!q.twin, who: q.who || '', sprung: !!q.sprung, buy: !!q.buy })), hired: s.hired || [], wrecks: s.wrecks, goals: s.goals ? s.goals.map(g => ({ n: g.n, d: g.d, kind: g.kind, fell: g.fell })) : [], who: s.who || '', left: s.left.map(q => ({ sign: q.sign, kind: q.kind, i: q.i })), gone: s.gone, result: s.result, acts: s.acts.map(q => Object.assign({}, q, { name: undefined, combos: undefined })) });
const playOf = (c, q) => clean({ kind: q.kind, score: q.score, n: q.n, e: q.e, next: q.next, name: S.playName(q), say: S.playSay(q), at: q.at });
/** The streets of a raid with every corner in play as the works stand now. */
const streetsOf = (c, b) => b && clean(Object.assign({}, b, { corners: W.drawStreets(W.worldOf(c.seed), c.held, c.open, b, c.lasting).corners }));
function asked(c, r) {
  const g = W.groundOf(W.worldOf(c.seed), c.held, c.open), of = l => l[Math.floor(r() * l.length)], e = W.CITY.edges, mine = e.filter(x => g.streets[x.i] === W.YOURS), l = [];
  for (let i = 0; i < 24; i++) { const x = r() < 0.15 ? of(e) : of(mine), kind = WORKS[i % 5], q = kind === 'RUBBLE' || kind === 'GRID' ? { kind, n: r() < 0.5 ? x.a : x.b } : kind === 'ONEWAY' ? { kind, e: x.i, from: r() < 0.5 ? x.a : x.b } : { kind, e: x.i }; l.push([q, S.noWork(c, q), S.whole(c, q)]); }
  mine.filter(x => (g.corners[x.a] === W.YOURS) !== (g.corners[x.b] === W.YOURS)).slice(0, 4).forEach(x => { const q = { kind: 'STEEL', e: x.i }; l.push([q, S.noWork(c, q), S.whole(c, q)]); });
  c.lasting.slice(0, 2).forEach(q => { const x = q.n !== undefined ? { kind: q.kind, n: q.n } : { kind: q.kind, e: q.e, from: q.from }; l.push([x, S.noWork(c, x), null]); }); return clean(l);
}
function campaign(seed) {
  const g = new A.Game({ seed }), j = g.j, c = j.c, rows = []; let n = 0, guard = 0; G.game = j; const r = W.rng(seed * 7919 + 1);
  while (G.phase() !== 'end' && guard++ < 600 && n < RAIDS) {
    const p = G.phase(); if (p === 'net') { const x = g.apply({ type: 'skip' }); if (!x.ok) throw new Error('skip: ' + x.why); continue; }
    if (p !== 'raid') { K.step(); continue; }
    const row = { kind: c.raid, hard: !!c.hard, base: streetsOf(c, c.base), stand: standOf(j, c), more: !!j.after }; if (n % 3 === 1) c.power = row.stand.upgrades = ['NIGHT', 'LIFT', 'LIFT']; // an upgrade to lose, and ranks
    c.hq = row.stand.hq = n % 3 === 2 ? 60 : 100;
    // the bot rarely burns everything, so every other raid ends as if it had: the rules after a raid read nothing but its end
    B.play('careful', c.s, seed * 10 + n, { quick: true, tries: 1 }); if (n % 2 && !c.s.result.stayed) { c.s.ev = 0; c.s.result = Object.assign({}, c.s.result, S.fate(c.s, 0), { left: 0, clean: true }); } n++; row.end = endOf(c.s); const took = c.power.length; const no = S.closeRaid(c); if (no) throw new Error('close: ' + no);
    const res = c.results[c.results.length - 1]; row.then = standOf(j, c); row.then.wanted = c.next; Object.assign(row, { took: res.took || '', rank: res.tookRank, works: res.works, wrecks: res.wrecks, wreckGone: res.wreckGone, up: res.up, heldBlocks: res.held, over: c.hq <= 0, nextKind: c.raid, nextBase: c.hq > 0 ? streetsOf(c, c.base) : null });
    let k = 0; while (['gain'].includes(G.phase()) && k++ < 9) K.step(); if (G.phase() === 'work') {
      row.lasting = clean(c.lasting); row.builds = c.builds; row.plays = c.plays.map(q => playOf(c, q)); row.asked = asked(c, r); row.leaves = []; row.keepsPower = c.power;
      while (G.phase() === 'work' && k++ < 20) { const leave = c.plays[Math.floor(r() * c.plays.length)], q = Object.assign({}, leave.at); delete q.own; if (S.leave(c, q)) throw new Error('leave'); row.leaves.push(clean({ q, lasting: c.lasting[c.lasting.length - 1], plays: c.plays.map(x => playOf(c, x)) })); }
    } rows.push(clean(row));
  } return { seed: c.seed, rows };
}
const l = []; for (let s = from; s <= to; s++) l.push(campaign(s)); fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, JSON.stringify({ campaigns: l }).replace(/\{"kind":(\d)/g, '\n{"kind":$1') + '\n');
const met = {}, add = k => { met[k] = (met[k] || 0) + 1; }; l.forEach(c => c.rows.forEach(r => { add('raid ' + r.kind); [r.end.result.clean && 'clean', r.took && 'took', r.wrecks && 'wrecks', r.wreckGone && 'wreck ' + r.wreckGone, r.end.left.length && 'left', r.then.crew.length < r.stand.crew.length && 'gone', r.works && 'works lost', r.then.standing.blocks.length && 'blocks stand', r.then.standing.traps.length && 'traps lie', r.over && 'over', r.builds > 1 && 'two', r.end.goals.some(g => g.fell) && 'fell'].filter(x => x).forEach(add); (r.plays || []).forEach(q => add((q.at.own ? 'own ' : 'other ') + q.kind)); (r.asked || []).forEach(q => add('no: ' + q[1])); }));
console.log(l.length + ' campaigns, ' + l.reduce((v, c) => v + c.rows.length, 0) + ' raids, ' + Math.round(fs.statSync(out).size / 1024) + ' KB', JSON.stringify(met, null, 1));
