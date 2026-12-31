// Writes what the browser's rules say about the ground of campaigns, to hold the game's own rules (scripts/core/raid_b) against:
// districts, tiers, whose ground it is, and the streets of six raids each while the ground changes hands, with lasting works in the streets.
// Usage: node tools/raid_b/ground_fixture.js <first seed> <last seed> <out.json>
// The committed set is seeds 1 to 4: node tools/raid_b/ground_fixture.js 1 4 tests/fixtures/raid_b/ground.json
'use strict';
const fs = require('fs'), path = require('path'), web = path.join(__dirname, '../proto_web/joined2');
const { Game } = require(path.join(web, 'node_api.js')), game = new Game({ seed: 1 }), G = game.G, W = G.S.G, RAIDS = 6, DEEP = [[0, 1], [0, 3], [1, 0], [1, 3], [3, 2]] /* then raids of the kind [1] with all but so many districts [0] ours: where nothing fits at first */;
/** A list of whole numbers as one number and its length. */
const sum = l => { let h = 7; for (const v of l) h = (h * 31 + v + 11) % 2147483647; return [l.length, h]; };
const dice = W.rng, pick = (l, r) => l[Math.floor(r() * l.length)];

/** Works as a player could have left them: on our ground, of every kind. */
function worksOf(g, r) {
  const own = W.CITY.edges.filter(e => g.streets[e.i] === W.YOURS && !['tunnel'].includes(e.kind)).map(e => e.i), corners = W.CITY.nodes.map((_, n) => n).filter(n => g.corners[n] === W.YOURS && W.CITY.adj[n].length > 2), border = own.filter(e => (g.corners[W.CITY.edges[e].a] === W.YOURS) !== (g.corners[W.CITY.edges[e].b] === W.YOURS) && W.CITY.edges[e].kind !== 'alley'), out = [];
  for (let k = Math.floor(r() * 4); k > 0; k--) {
    const kind = pick(['RUBBLE', 'ONEWAY', 'STEEL', 'DEAD', 'GRID'], r), n = pick(corners, r), e = pick(own, r);
    if (kind === 'RUBBLE') out.push({ kind, n, all: W.CITY.adj[n].map(l => l.e) }); if (kind === 'ONEWAY') out.push({ kind, e, from: W.CITY.edges[e].a, all: [[e, W.CITY.edges[e].a]] });
    if (kind === 'STEEL') out.push({ kind, e: pick(border, r) }); if (kind === 'DEAD') out.push({ kind, e, all: [e] }); if (kind === 'GRID') out.push({ kind, n, all: [n].concat(W.CITY.adj[n].map(l => l.to)).slice(0, 4) });
  } return out;
}
const told = (b, w, held, open, lasting) => { if (!b) return null; const s = W.drawStreets(w, held, open, b, lasting), o = { start: b.start, from: b.from, target: b.target, site: b.site, house: b.house, way: b.way, out: b.out, works: b.works, box: b.box, lines: b.lines, gates: b.gates, joins: b.joins, comes: b.comes, loose: b.loose, corners: sum(s.corners) }; return b.last ? Object.assign(o, { goals: b.goals, pair: b.pair, aims: b.aims, legs: b.legs, view: b.view }) : o; };

function campaign(seed) {
  const w = W.worldOf(seed), r = dice(seed * 7 + 3), out = { seed, home: w.home, start: w.start, corp: [w.districts[G.CORP].site, w.districts[G.CORP].house], districts: w.districts.map(d => ({ site: d.site, house: d.house, kind: d.kind || 'HQ', next: d.next, blocks: sum(d.lots) })), raids: [] };
  const t = G.cityOf(seed), powers = G.N.FW.BOSS[t.boss].abilities; out.tiers = { seed: t.seed, tier: Object.keys(t.tier).map(d => [+d, t.tier[d]]), takes: Object.keys(t.off).map(d => [+d, powers.indexOf(t.off[d])]) };
  let held = w.start.slice(), open = [], hit = [];
  const raid = (kind, walls) => {
    const g = W.groundOf(w, held, open), lasting = worksOf(g, r).concat(walls || []), sd = G.S.raidSeed(seed, kind), left = held.filter(d => !hit.includes(d)), aim = held.length ? W.drawSite(w, held, sd, left) : w.home, c = game.j.c;
    c.seed = seed; c.lasting = lasting; c.next = aim; game.j.ways = {}; G.game = game.j; const q = G.streets(held, open, kind, 0), row = { held, open, lasting, seed: sd, kind, among: left, aim, ours: g.count, hold: [sum(g.lots), sum(g.corners), sum(g.streets)], found: Object.assign({ target: q.next, dropped: q.dropped, open: q.open }, { streets: told(q.base, w, held, q.open, lasting.slice(0, lasting.length - q.dropped)) }) };
    const pairs = W.lastPairs(w, held, sd); row.pairs = [pairs.length, pairs.slice(0, 3).map(p => p.pair.concat(p.view))]; if (pairs.length) { const p = pairs[pairs.length > 1 ? 1 : 0]; row.last = told(W.drawLast(w, held, open, sd, p.pair, { lasting, view: p.view }), w, held, open, lasting); } return { row, aim };
  };
  for (let k = 0; k < RAIDS; k++) {
    const { row, aim } = raid(k % 4);
    const mine = [w.home].concat(held), near = w.districts.filter(d => !mine.includes(d.i) && d.next.some(i => mine.includes(i))); if (near.length) { const d = pick(near, r).i, n = W.after(w, held, open, d); row.run = d; row.after = [n.held, n.open]; held = n.held; open = n.open; }
    out.raids.push(row); if (k % 2 && held.includes(aim)) { held = held.filter(d => d !== aim); if (r() < 0.6) open = open.concat(aim); hit.push(aim); }
  }
  for (const [free, kind] of DEEP) { const all = w.districts.map(d => d.i).filter(d => d !== w.home), left = W.deal(all, free, r); held = all.filter(d => !left.includes(d)); open = kind === 0 ? left.slice(0, 1) : []; hit = []; out.raids.push(raid(kind).row); }
  // with one site and with none, and with both places walled in by our own works, which then have to be lifted
  const wall = d => ({ kind: 'DEAD', n: w.districts[d].site, all: W.CITY.adj[w.districts[d].site].map(l => l.e) }); open = []; held = w.start.slice(0, 1); out.raids.push(raid(3).row, raid(1, [wall(w.home), wall(held[0])]).row); held = []; out.raids.push(raid(2).row);
  return out;
}
const [from, to, file] = [+process.argv[2], +process.argv[3], process.argv[4]], l = []; for (let s = from; s <= to; s++) l.push(campaign(s));
fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, JSON.stringify({ build: G.BUILD, dice: [1, 89, 4099, 123456789].map(s => { const r = dice(s); return [s, r(), r(), r()]; }), campaigns: l }).replace(/\{"seed"/g, '\n{"seed"').replace(/\{"held"/g, '\n {"held"') + '\n'); console.log(l.length + ' campaigns, ' + l.reduce((n, c) => n + c.raids.length, 0) + ' raids: ' + file);
