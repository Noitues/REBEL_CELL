// Plays raids of the browser build with its own rules and writes what a raid board has to draw, frame by frame.
//   node tools/raid_board_lab/export_fixtures.js <folder with the browser build's .js files> <output folder> [raids | turn | dark | orders | wall | drop | found | burned]
// Output: city.json (streets, blocks, buildings, river: the same for every raid) and one raid_*.json per raid.
// The frames follow RaidBoardModel (scripts/ui/raid_board/raid_board_model.gd). The GDScript core has to fill the
// same fields later, so these files are also its first golden record.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const src = path.resolve(process.argv[2]), out = path.resolve(process.argv[3]);
const ctx = vm.createContext({ console, Date, performance });
vm.runInContext('var self = globalThis, window = globalThis;', ctx);
['growth', 'raid', 'fw', 'streetgen', 'street', 'joined'].forEach(f => vm.runInContext(fs.readFileSync(path.join(src, f + '.js'), 'utf8') + (f === 'fw' ? '\n;globalThis.FW = FW;' : ''), ctx, { filename: f + '.js' }));
const S = ctx.SlowBurn, J = ctx.Joined(S, ctx.Street(ctx.FW, ctx.StreetGen, ctx.Growth), ctx.Growth), C = S.CITY;

const ONLY = process.argv[4], wants = k => !ONLY || ONLY === k;
const BOARD_PAD = 900; // metres of city round a raid's streets

function city() {
  return {
    build: J.BUILD, kinds: ['street', 'avenue', 'alley', 'bridge', 'overpass', 'tunnel'],
    nodes: [].concat(...C.nodes), streets: C.edges.map(e => [e.a, e.b, ['street', 'avenue', 'alley', 'bridge', 'overpass', 'tunnel'].indexOf(e.kind)].concat(e.via)),
    blocks: S.LOTS.map(l => [].concat(...l.pts)), buildings: C.buildings, river: C.river, decks: C.decks,
  };
}

function board(s, name) {
  const m = S.mapOf(s), w = S.G.worldOf(s.world), g = S.G.groundOf(w, s.streets.held || [], s.streets.open || []), site = w.districts[s.places[0].d];
  const xs = m.nodes.map(n => n.x), ys = m.nodes.map(n => n.y), mine = [w.home].concat(s.streets.held || []);
  const start = m.nodes[m.entry], house = w.districts.find(d => C.nodes[d.site][0] === start.x && C.nodes[d.site][1] === start.y);
  return {
    name, build: J.BUILD, seed: s.seed, raid: s.raid, hard: s.hard, last: !!s.goals, pad: BOARD_PAD,
    box: [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)], blocks: Array.from(g.lots),
    corners: m.nodes.map(n => [n.x, n.y, m.zone[n.i], n.tunnel >= 0 ? 1 : 0]), streets: m.edges.map(e => ({ a: e.a, b: e.b, kind: e.kind, city: e.city, zone: m.lane[e.i] })),
    entry: m.entry, joins: m.joins, start: house ? S.siteName(s.world, house.i) : '',
    targets: s.goals ? s.goals.map(q => ({ corner: q.n, kind: q.kind, name: S.siteName(s.world, q.d) })).concat({ corner: m.exit, kind: 'HQ', name: 'HQ' }) : [{ corner: m.exit, kind: site.kind, name: S.siteName(s.world, site.i) }],
    sites: mine.map(d => ({ x: C.nodes[w.districts[d].site][0], y: C.nodes[w.districts[d].site][1], kind: d === w.home ? 'HQ' : w.districts[d].kind, name: S.siteName(s.world, d), who: Object.keys(s.at).filter(k => s.at[k] === d) })),
    crew: s.crew.map(q => ({ sign: q.sign, cls: q.kind })), features: m.features.map(f => ({ type: f.type, street: f.edges[0] })), steel: [...m.steel],
    evidence: s.start, bands: S.bandsOf(s),
  };
}

const areas = l => l.filter(z => z.len === undefined || z.len > 0).map(z => ({ at: z.n, area: z.area, left: z.len === undefined ? 0 : z.len }));
/** The corners a unit that was sent back still walks, nearest first. */
const wayBack = u => { const l = []; for (let t = u.trail && u.trail.p; t && l.length < u.back; t = t.p) l.push(t.n); return l; };
function frame(s, ev, did) {
  const m = S.mapOf(s), shut = o => Object.keys(o).filter(k => o[k] > 0).map(k => [+k, o[k]]), lead = S.front(s), P = S.live(s);
  const rush = u => s.phase === 'done' && s.safe && !u.out && u.n >= 0; // all burned: they still run on to the site
  const where = u => ({
    id: u.id, kind: u.kind, group: u.from, corner: rush(u) ? m.exit : u.n, came: u.trail && u.trail.p ? u.trail.p.n : -1, wait: u.n < 0 ? (u.from > s.round ? -1 : u.wait) : 0, out: !!u.out, hold: u.hold, by: u.by || '', back: u.back || 0,
    ...(u.back > 0 ? { way_back: wayBack(u) } : {}), ...(rush(u) ? { way_in: S.route(s, u).slice(1) } : {}),
    slow: u.goo || 0, smash: u.smash ? u.smash.e : -1, dark: u.n >= 0 && s.dark.some(z => z.area.includes(u.n)), cuts: !!u.cut, next: (() => { if (u.out || u.n < 0) return -1; const r = S.route(s, u); return r.length > 1 ? r[1] : -1; })(),
  });
  const heads = [lead].concat(s.goals ? [1, 2].map(g => P.find(u => u.from === g && u.n >= 0)) : []).filter((u, i, l) => u && l.indexOf(u) === i);
  return {
    phase: s.phase, round: s.round, step: s.steps, evidence: s.ev, stock: { roadblocks: S.blocksLeft(s), traps: Object.assign({}, s.kit) }, routes: heads.map(u => S.route(s, u)),
    units: s.units.map(where), roadblocks: s.blocks.slice(), traps: s.traps.map(t => ({ corner: t.n, kind: t.kind, wired: !!t.wired, cool: t.cool || 0, twin: !!t.twin, found: !!t.found })), used: s.used.slice(), wrecks: s.wrecks.slice(), containers: s.shut.slice(),
    closed_corners: shut(s.closedN), closed_streets: shut(s.closedE), jams: areas(s.jams.concat(s.doors)), foams: areas(s.foams), fires: areas(s.fires), dark: areas(s.dark).map((z, i) => Object.assign(z, { left: z.left - (s.dark[i].age || 0) })),
    slots: s.phase === 'plan' ? m.nodes.filter(n => !s.traps.some(t => t.n === n.i) && !S.noTrap(s, n.i, 'FOAM')).map(n => n.i) : [], open_streets: s.phase === 'plan' ? m.edges.filter(e => !S.noNewBlock(s, e.i)).map(e => e.i) : [],
    fell: s.goals ? s.goals.map(g => g.fell ? 1 : 0) : [], did: did || '', combos: (ev || []).filter(e => e.type === 'combo').map(e => ({ kind: e.combo.kind, word: S.isNamed(e.combo.kind) ? S.COMBO[e.combo.kind].name : '', corner: e.combo.n === undefined ? -1 : e.combo.n, street: e.combo.e === undefined ? -1 : e.combo.e, us: e.combo.us })), result: s.phase === 'done' ? { left: s.ev, share: s.result.cost, back: s.result.back || 0, clean: s.result.clean, late: !!s.result.late, stayed: s.result.stayed, who: s.who || '', gone: !!s.result.gone } : {},
  };
}

/** A plain player: roadblocks where they lengthen the way most, traps on the way ahead, each sprung when it reaches the most. */
function play(s) {
  const f = [], shot = (ev, did) => f.push(frame(s, ev, did)); if (s.phase === 'crew') s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  shot(null, '');
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'stay') { S.stay(s, false); shot(null, 'stay'); continue; }
    if (s.phase === 'plan') {
      for (let k = 0; k < 6; k++) { const b = S.bestStreet(s), e = b && (b.street !== undefined ? b.street : b.e); if (e === undefined || e === null || S.block(s, e)) break; shot(null, 'roadblock'); }
      const u = S.front(s), way = u ? S.route(s, u) : [], kinds = ['FOAM', 'JAM', 'DARK', 'FIRE', 'ORDERS']; let laid = 0;
      for (let i = 3; i < way.length - 1 && laid < 3; i += 2) { const k = kinds.find(q => s.kit[q] > 0 && !s.traps.some(t => t.kind === q)) || kinds.find(q => s.kit[q] > 0); if (k && !S.trap(s, way[i], k)) { laid++; shot(null, 'trap'); } }
      if (S.start(s)) break; shot(null, 'start'); continue;
    }
    const w = S.watch(s).map(q => ({ q, v: S.worthNow(s, q.x).first + q.us.length })).sort((a, b) => b.v - a.v)[0];
    if (w && w.v >= 3) { const had = (s.combo || []).length; if (!S.fire(s, w.q.x).err) { shot((s.combo || []).slice(had).map(c => ({ type: 'combo', combo: c })), w.q.x.trap !== undefined ? 'trap_sprung' : 'feature'); if (s.phase !== 'run') continue; } }
    const ev = S.step(s); shot(ev, 'step');
  }
  return f;
}

fs.mkdirSync(out, { recursive: true });
const write = (n, o) => { fs.writeFileSync(path.join(out, n), JSON.stringify(o)); console.log(n, fs.statSync(path.join(out, n)).size); };
if (wants('raids')) write('city.json', city());

/** Raid number `raid` (0 to 3) on the ground and with the crew a campaign has at `jump` (false, 'raid2' or 'last'). */
function setUp(seed, jump, raid) {
  const c = J.begin(seed, jump).c, w = S.G.worldOf(c.seed); let base, target = S.G.drawSite(w, c.held, c.seed);
  if (raid === S.LEVERS.RAIDS - 1) {
    for (const q of S.G.lastPairs(w, c.held, c.seed)) { base = S.G.drawLast(w, c.held, c.open, c.seed, q.pair, { lasting: c.lasting, view: q.view }); if (base) break; }
    if (!base) return null; target = base.pair[0];
  }
  return S.newRaid(S.raidSeed(c.seed, raid), { raid, hard: raid > 0, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target, base, crew: c.crew, standing: c.standing, hq: c.hq });
}
// Three points of a campaign: the first raid, a middle raid and the last one (two sites, then the HQ). Of the seeds
// tried, the one whose raid shows the most combos, named ones first, is kept: the board has to be able to show them.
const SEEDS = 12;
if (wants('raids')) [['first', false, 0], ['middle', 'raid2', 1], ['last', 'last', 3]].forEach(([name, jump, raid]) => {
  let best = null;
  for (let seed = 1; seed <= SEEDS; seed++) {
    let s; try { s = setUp(seed, jump, raid); } catch (e) { continue; } /* a seed whose streets let nobody through */ if (!s) continue;
    const frames = play(s), kinds = new Set([].concat(...frames.map(q => q.combos.map(c => c.kind)))), worth = [...kinds].reduce((n, k) => n + (S.isNamed(k) ? 3 : 1), 0);
    if (!best || worth > best.worth) best = { seed, s, frames, kinds, worth };
  }
  const o = board(best.s, name); o.campaign_seed = best.seed; o.frames = best.frames; write('raid_' + name + '.json', o);
  const e = o.frames[o.frames.length - 1]; console.log('  campaign seed', best.seed, '|', o.frames.length, 'frames, ends', e.phase, '| evidence', e.evidence, 'of', o.evidence, '| combos', [...best.kinds].join(' '));
});

/** One whole turn for the mock (raid_turn_mock.gd): FOAM on corner `at` of their way, CAR FIRE on the next, each sprung with units in it. */
function turn(s, at) {
  const f = [], shot = (ev, did) => f.push(frame(s, ev, did)), combos = n => (s.combo || []).slice(n).map(c => ({ type: 'combo', combo: c }));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); }); shot(null, '');
  for (let k = 0; k < 2; k++) { const b = S.bestStreet(s), e = b && (b.street !== undefined ? b.street : b.e); if (e === undefined || e === null || S.block(s, e)) break; shot(null, 'roadblock'); }
  const way = S.route(s, S.front(s)); S.trap(s, way[at], 'FOAM'); shot(null, 'trap'); S.trap(s, way[at + 1], 'FIRE'); shot(null, 'trap'); S.start(s); shot(null, 'start');
  const spring = kind => { const t = s.traps.find(q => q.kind === kind), n = (s.combo || []).length; S.fire(s, { trap: t.n }); shot(combos(n), 'trap_sprung'); };
  for (let g = 0, burns = 0; g < 60 && s.phase === 'run' && burns < 5; g++) {
    if (s.traps.length === 2) { const w = S.watch(s).find(q => q.x.trap !== undefined && s.traps.find(t => t.n === q.x.trap).kind === 'FOAM'); if (w && w.us.length >= 2) spring('FOAM'); }
    else if (s.traps.length === 1) spring('FIRE');
    if (!s.traps.length) burns++;
    shot(S.step(s), 'step');
  }
  return f;
}
if (wants('turn')) { const s = setUp(1, false, 0), f = turn(s, 5), o = board(s, 'turn'); o.campaign_seed = 1; o.frames = f; write('raid_turn.json', o); console.log('  combos', [].concat(...f.map(q => q.combos.map(c => c.kind))).join(' ')); }

/** A short turn for the look of two traps: `first` on corner `at` of their way, `then` `gap` corners on; the second springs `wait` steps after the first. Null when `combo` does not come of it. */
function pair(s, first, then, at, gap, wait, combo, most) {
  const f = [], shot = (ev, did) => f.push(frame(s, ev, did));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  if (s.phase !== 'plan') return null; const way = S.route(s, S.front(s)); if (!way[at + gap] || S.trap(s, way[at], first) || S.trap(s, way[at + gap], then)) return null; if (S.start(s)) return null; shot(null, 'start');
  let sprung = -1;
  for (let g = 0; g < most && s.phase === 'run'; g++) {
    const t = s.traps.find(q => q.kind === (sprung < 0 ? first : then)), w = t && S.watch(s).find(q => q.x.trap === t.n), n = (s.combo || []).length;
    if (sprung < 0 && w && w.us.length >= 2) { S.fire(s, { trap: t.n }); sprung = g; shot(null, 'trap_sprung'); }
    else if (sprung >= 0 && g === sprung + wait) { if (!w) return null; S.fire(s, { trap: t.n }); const l = (s.combo || []).slice(n); if (!l.some(c => c.kind === combo)) return null; shot(l.map(c => ({ type: 'combo', combo: c })), 'trap_sprung'); for (let k = 0; k < 6; k++) shot(S.step(s), 'step'); return f; }
    shot(S.step(s), 'step');
  }
  return null;
}
/** The frames round the first one of a plain player's raid for which `is` (frame, the one before) holds. */
function round(s, is, before, after) { const f = play(s), i = f.findIndex((q, k) => k && is(q, f[k - 1])); return i < before ? null : f.slice(i - before, i + after); }
/** A truck rams a roadblock open: it is still there afterwards. */
const rammed = (q, p) => q.did === 'step' && p.units.some(u => u.kind === 'TRUCK' && u.smash >= 0 && !u.out && !q.units[u.id].out && !q.roadblocks.includes(u.smash) && !q.containers.includes(u.smash));
const outs = (q, p) => q.units.filter(u => u.out && !p.units[u.id].out);
/** A container comes down on units. */
const crushed = (q, p) => q.did === 'feature' && q.containers.length > p.containers.length && outs(q, p).length > 0;
/** The end of a raid, `is` its result. */
const ended = (s, is) => { const f = play(s), q = f[f.length - 1]; return q.phase === 'done' && is(q.result) ? f.slice(-7) : null; };
const kindsNear = l => { const q = l.find(x => x.did === 'trap_sprung' && x.combos.length) || l[Math.min(6, l.length - 1)]; return new Set(q.units.filter(u => u.corner >= 0 && !u.out && (u.hold || u.back || u.smash >= 0)).map(u => u.kind)).size * 10 + q.units.filter(u => u.hold || u.back).length; };
/** Of the campaigns tried, the turn with the most kinds of units in it. */
function pick(name, run) {
  if (!wants(name)) return;
  let best = null; const t0 = Date.now();
  for (const [jump, raid] of (run.first ? [[false, 0]] : []).concat([['raid2', 1], ['raid2', 2]])) for (let seed = 1; seed <= run.seeds; seed++) for (const how of run.ways) {
    let s, f; try { s = setUp(seed, jump, raid); f = s && run.go(s, how); } catch (e) { continue; } if (!f) continue;
    const v = kindsNear(f) + (run.worth ? run.worth(f) : 0); if (!best || v > best.v) best = { v, seed, s, f, how, raid };
  }
  if (!best) return console.log(name, 'nothing'); const o = board(best.s, name); o.campaign_seed = best.seed; o.frames = best.f; write('raid_' + name + '.json', o);
  console.log('  seed', best.seed, 'raid', best.raid, 'way', best.how.join(), 'worth', best.v, '|', best.f.map(q => q.did + (q.combos.length ? ':' + q.combos.map(c => c.kind) : '')).join(' '), (Date.now() - t0) + 'ms');
}
const WAYS = []; for (const at of [4, 6]) for (const gap of [-1, 1, 2]) for (const wait of [1, 2]) WAYS.push([at, gap, wait]);
pick('dark', { seeds: 5, ways: WAYS, go: (s, w) => pair(s, 'DARK', 'JAM', w[0], w[1], w[2], 'PINNED', 24) });
pick('orders', { seeds: 5, ways: WAYS, go: (s, w) => pair(s, 'JAM', 'ORDERS', w[0], w[1], w[2], 'STAMPEDE', 24) });
const ONCE = [[0]];
pick('wall', { seeds: 5, ways: ONCE, go: s => round(s, rammed, 6, 4) });
pick('drop', { seeds: 8, ways: ONCE, go: s => round(s, crushed, 4, 5), worth: f => outs(f[4], f[3]).length * 100 });
pick('found', { seeds: 5, ways: ONCE, go: s => ended(s, r => !r.clean && !r.stayed) });
pick('burned', { seeds: 12, ways: ONCE, first: true, go: s => ended(s, r => r.clean) });
