// Writes down what the browser gives a campaign's next raid, to hold RaidBNext against: campaigns played by the browser's own bot, the netruns
// counted as won, and at every stop at the HQ, at every map (for each netrun offered, won and lost) and in every raid the question and the answer.
// Nothing in the browser build is changed.
// Usage: node tools/raid_b/next_fixture.js <first seed> <last seed> <out.json> [raids a campaign]
// The committed set: node tools/raid_b/next_fixture.js 2 3 tests/fixtures/raid_b/raids_of_campaigns.json 5
'use strict';
const fs = require('fs'), path = require('path'), web = path.join(__dirname, '../proto_web/joined2');
const A = require(path.join(web, 'node_api.js')), G = A.core(), S = G.S, W = S.G, B = require(path.join(web, 'raid_bot.js')), K = require(path.join(web, 'camp_bot.js'))(G, B);
const [from, to, out] = [+process.argv[2], +process.argv[3], process.argv[4]], RAIDS = +(process.argv[5] || 6), make = S.newRaid, clean = v => JSON.parse(JSON.stringify(v));
/** A list of whole numbers as its length and one number. */
const sum = l => { let h = 7; for (const v of l) h = (h * 31 + v + 11) % 2147483647; return [l.length, h]; };
/** What `ask` gives a new raid: [seed, options]. */
const given = ask => { let at = null; S.newRaid = (sd, o) => { at = [sd, o]; return make(sd, o); }; try { ask(); } finally { S.newRaid = make; } return at; };
function campaign(seed) {
  const g = new A.Game({ seed }), j = g.j, c = j.c, rows = []; let n = 0, guard = 0, last = ''; G.game = j;
  const see = (how, d, ask) => {
    const stand = clean({ held: c.held, open: c.open, wanted: c.next, hit: c.hit, raids: j.raids, extra: j.extra, late: j.late, lasting: c.lasting, crew: c.crew.map(q => ({ sign: q.sign, kind: q.kind })), upgrades: c.power, burned: c.gone, locks: Object.fromEntries(Object.keys(j.locks).map(k => [k, j.locks[k].d])), hq: c.hq, pack: G.cell('PACK') });
    const at = given(ask); if (!at) return; if (how === 'drawn' && d >= 0) stand.lost = n % 2 > 0; const [sd, o] = at, b = o.base;
    const row = { how, d, stand, kind: o.raid, hard: !!o.hard, seed: sd, target: o.target, held: o.held, open: o.open, works: o.lasting.length, more: o.more, dealt: o.dealt, hq: o.hq, locks: o.locks, gone: o.gone, power: o.power, crew: o.crew.map(q => q.sign), base: { start: b.start, from: b.from, target: b.target, site: b.site, way: b.way, works: b.works, lines: b.lines, gates: b.gates, joins: b.joins, comes: b.comes, loose: b.loose, corners: sum(W.drawStreets(W.worldOf(o.world), o.held, o.open, b, o.lasting).corners), pair: b.pair || [], aims: b.aims || [] } }, text = JSON.stringify(row);
    if (text !== last) rows.push(clean(row)); last = text;
  };
  while (G.phase() !== 'end' && guard++ < 400 && n < RAIDS) {
    const p = G.phase(); if (p === 'net') { const r = g.apply({ type: 'skip' }); if (!r.ok) throw new Error('skip: ' + r.why); continue; }
    if (p === 'map') c.runs.forEach((q, i) => { see('won', q.d, () => G.ahead(i, false)); see('lost', q.d, () => G.ahead(i, true)); });
    if (p === 'map' && c.runs.length) { const was = [c.next, j.extra, j.late]; c.next = -9; j.extra = 1 + n % 2; j.late = n % 3; see('drawn', c.runs[0].d, () => G.ahead(0, n % 2 > 0)); [c.next, j.extra, j.late] = was; } // nobody wanted yet, and raids more than the bar draws
    if (p === 'stop') see('coming', -1, () => G.coming());
    if (p !== 'raid') { K.step(); continue; }
    see('raid', -1, () => G.again()); B.play('plain', c.s, seed * 10 + n, { quick: true, tries: 1 }); n++; const no = S.closeRaid(c); if (no) throw new Error('close: ' + no);
  } return { seed: c.seed, rows };
}
const l = []; for (let s = from; s <= to; s++) l.push(campaign(s)); fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, JSON.stringify({ build: G.BUILD, campaigns: l }).replace(/\{"how"/g, '\n{"how"') + '\n');
const met = {}; l.forEach(c => c.rows.forEach(r => { [r.how, 'kind ' + r.kind, r.hard ? 'hard' : '', r.dealt ? 'pack' : '', r.stand.extra ? 'extra' : '', r.stand.late ? 'late' : '', r.works < r.stand.lasting.length ? 'dropped' : '', Object.keys(r.locks).length ? 'locks' : '', r.stand.lasting.length ? 'lasting' : '', r.stand.held.includes(r.stand.wanted) ? 'wanted' : 'drawn', r.how === 'won' && r.held.length ? '' : ''].filter(x => x).forEach(k => { met[k] = (met[k] || 0) + 1; }); }));
console.log(l.length + ' campaigns, ' + l.reduce((v, c) => v + c.rows.length, 0) + ' questions, ' + Math.round(fs.statSync(out).size / 1024) + ' KB', JSON.stringify(met));
