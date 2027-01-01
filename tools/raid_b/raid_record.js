// The judge of the raid's port: plays raids with the browser's own rules and bots and writes, move by move, what the raid then is,
// to hold the game's rules (scripts/core/raid_b) against. Nothing in the browser build is changed.
// Usage: node tools/raid_b/raid_record.js <out folder> [--campaigns 1-4] [--alone 1-4] [--only <name>[,<name>]] [--slice 1]
//   --slice: only what the port has by then (docs/handoff/raid_reintegration/PORT_PLAN.md 4): 1 nobody places anything, 3 only roadblocks and gates. No upgrades, talents or leftovers, and dice play. Without it: all.
//   --campaigns: every raid of these campaigns, their netruns counted as won: lasting works, locked posts, talents, the last raid.
//   --aimed: tries these seeds until every combo of --want (HIJACK,WRONGWAY,MUD) has come up three times, with dice that look for it: what dice alone never do. Only raids that show one are written.
//   --skilled: tries these seeds until every talent of --skill (all) has mattered three times: the whole crew has it, and dice lay its trap round their posts and set it off when that comes out otherwise than without the talent.
//   --warn: also what the page asks before a click (whose way gets shorter, what nobody would pass any more, what a piece combines with ...).
//   --early: the upgrade EARLY, which only changes the picture (with --board).
//   --alone: for each of these seeds the four kinds of raid by themselves, with upgrades and talents dealt by the seed; the seed settles who plays: one of the browser's two bots, or dice.
//   --board: also what the board draws after each move, by the functions of tools/raid_board_lab/export_fixtures.js: `ground` and `frame` of a raid's file. Large, so in no slice's set by itself.
// One file a raid, <name>.json:
//   {name, bot, seed, opts: what newRaid is given (base: its streets as they were in the end), first: the raid before the first move, moves: [[move, ...arguments]],
//    then: for each move {no: why it was refused, if it was, ev: what a step tells the board, was: the fields it changed, asks: [[question, ...arguments, answer]]}}
// A field is what `told` below says; a unit is a field of its own (u0, u1 ...). null: the field is gone or nothing; what is false or nothing is left out, for the game has no third state. Names, reports and other words are left out,
// but for the reasons in `asks`. Moves a bot was refused, or took back, are left out too (not those of the dice); that the rest gives the same raid is checked here.
'use strict';
const fs = require('fs'), path = require('path'), web = path.join(__dirname, '../proto_web/joined2');
const A = require(path.join(web, 'node_api.js')), G = A.core(), S = G.S, GR = S.GROW, W = S.G, B = require(path.join(web, 'raid_bot.js')), K = require(path.join(web, 'camp_bot.js'))(G, B);
const arg = (k, none) => { const i = process.argv.indexOf('--' + k); return i < 0 ? none : process.argv[i + 1]; }, span = x => { if (!x) return []; const [a, b] = x.split('-').map(Number), l = []; for (let i = a; i <= (b || a); i++) l.push(i); return l; };
const OUT = process.argv[2], SLICE = +arg('slice', 99), ONLY = (arg('only', '') || '').split(',').filter(x => x);

const MOVES = ['guard', 'post', 'block', 'trap', 'undo', 'twin', 'wire', 'gate', 'aim', 'start', 'step', 'fire', 'sacrifice', 'drive', 'rearm', 'rewire', 'stay', 'spring', 'settle']; // the last two: how the bots set off two pieces at once
const own = {}; MOVES.forEach(k => { own[k] = S[k]; });
/** Left out: what is only words, a cache, the bots' or the same all raid long. */
const NOT = new Set(['units', 'undo', 'streets', 'said', 'works', 'lk', 'acts', 'talents', 'packs', 'seed', 'world', 'power', 'places', 'old', 'aims', 'c8', 'way8', 'wasOpen', 'lines', 'small', 'was', 'late', 'told', 'seen', 'off', 'blind', 'ghost', 'stone', 'early', 'bought', 'more', 'given', 'raid', 'hard', 'hq']);
/** A list of whole numbers as its length and one number, as in ground_fixture.js. */
const sum = l => { let h = 7; for (const v of l) h = (h * 31 + v + 11) % 2147483647; return [l.length, h]; };
/** A value with its keys in order, with no empty fields; a trail as `sum` of its corners from now back. */
function plain(v, k) {
  if (v === undefined || v === null || v === false || v === '' || (k === 'goo' || k === 'hand') && !v) return null; if (k === 'trail' || k === 'tr') { const l = []; for (let t = v; t; t = t.p) l.push(t.n); return sum(l); }
  if (v instanceof Set) return [...v].sort((a, b) => a - b); if (Array.isArray(v) || ArrayBuffer.isView(v)) return Array.from(v, x => plain(x)); if (typeof v !== 'object') { if (typeof v === 'number' && !Number.isInteger(v)) throw new Error('not whole: ' + k + ' ' + v); return v; }
  const o = {}; Object.keys(v).sort().forEach(q => { const x = plain(v[q], q); if (x !== null) o[q] = x; }); return o;
}
/** What a raid is now: {field: value}. lines: per talent the corners where it works; plays: what each act bought, with no words; ahead: when each unit gets there and when all is burned, if nothing more is done. */
function told(s) {
  const o = {}; Object.keys(s).sort().forEach(k => { if (!NOT.has(k)) o[k] = plain(s[k], k); }); s.units.forEach(u => { o['u' + u.id] = plain(u); });
  const on = m => m ? Object.fromEntries(Object.keys(m).sort().map(k => [k, Array.from(m[k]).map((v, n) => v ? [n, +v] : null).filter(x => x)])) : null; o.lines = on(s.lines); o.small = on(s.small);
  o.plays = s.acts.map(a => plain(Object.assign({}, a, { name: undefined }))); if (s.phase !== 'done' && s.phase !== 'crew') { const p = S.prospect(s); o.ahead = { at: plain(S.arrivals(s)), eta: p.eta, falls: p.falls.map(x => x === undefined ? -1 : x), val: p.val, burns: S.burnTime(s) }; } else o.ahead = null; return o;
}
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const change = (a, b) => { const o = {}; [...new Set(Object.keys(a).concat(Object.keys(b)))].sort().forEach(k => { if (!same(a[k], b[k])) o[k] = b[k] === undefined ? null : b[k]; }); return o; };

/** Questions about places drawn by dice of their own: whether a piece may go there and why not. */
function asks(s, r) {
  if (s.phase !== 'plan' && s.phase !== 'run') return []; const m = S.mapOf(s), of = l => l[Math.floor(r() * l.length)], n = of(m.nodes).i, e = of(m.edges).i, kind = of(S.KINDS), o = [['noTrap', n, kind, S.noTrap(s, n, kind)], ['canBlock', e, S.canBlock(s, e)], ['kitAt', n, kind, S.kitAt(s, n, kind)]];
  if (SLICE < 4) { const l = o.filter(q => q[0] === 'canBlock'); if (s.blocks.length) { const b = of(s.blocks); l.push(['noMove', b, S.noMove(s, b)]); } return l; }
  if (s.phase === 'run') { S.ready(s).forEach(x => o.push(['why', x, S.why(s, x), [...new Set(S.affected(s, x).map(u => u.id))]])); if (s.sites.FREIGHT) o.push(['why', { yard: e }, S.why(s, { yard: e }), []]); if (s.blocks.length) o.push(['noMove', of(s.blocks), '']); const q = o[o.length - 1]; if (q[0] === 'noMove') q[2] = S.noMove(s, q[1]); } return o;
}

/** What the page asks before a click, with dice of their own. */
function warns(s, r) {
  if (s.phase !== 'plan' && s.phase !== 'run') return []; const m = S.mapOf(s), of = l => l[Math.floor(r() * l.length)], u = of(s.units.filter(q => !q.out).concat(null)), way = u ? S.route(s, u) : [], i = Math.floor(r() * (way.length - 1)), on = way.length > 1 && r() < 0.7 ? m.adj[way[i]].find(l => l.to === way[i + 1]).e : of(m.edges).i, from = s.blocks.length && r() < 0.5 ? of(s.blocks) : undefined, free = !s.blocks.includes(on) || on === from, piece = of(S.KINDS.concat('BOX', 'WALL')), n = of(m.nodes).i, o = [];
  if (free) o.push(['shorter', on, from === undefined ? -1 : from, S.shorter(s, on, from).map(q => [q.u.id, q.by])], ['missed', on, from === undefined ? -1 : from, S.missed(s, { street: on, from })]); if (!s.shut.includes(on)) o.push(['missedShut', on, S.missed(s, { yard: on })]);
  const P = S.partners(s, piece, [m.nodes[n].x, m.nodes[n].y], 3); o.push(['partners', piece, n, [P.traps, P.streets, P.kinds.filter(S.isNamed).sort()]]);
  s.traps.forEach(t => { const c = S.silenced(s, t.n); o.push(['silenced', t.n, c ? c.id : -1], ['lasts', t.n, [S.lastsSay(s, t.n).trim(), S.notSay(s, t.kind)].filter(x => x).join(' ')]); });
  if ((s.combo || []).length) o.push(['tally', S.tally(s.combo).map(q => [q.kind, q.times, s.combo.indexOf(q.best)])]); return o;
}

/** Plays raid s with that bot; its moves on the raid itself, without those it took back and those it was refused. all: with them, for the dice. */
function movesOf(s, play, all) {
  const l = []; MOVES.forEach(k => { S[k] = (...a) => { const real = a[0] === s, keep = real ? JSON.parse(JSON.stringify(a.slice(1).filter(x => typeof x !== 'function'))) : null, was = real ? s.undo.length : 0, out = own[k](...a); if (real && all) l.push([k].concat(keep)); else if (real && !(typeof out === 'string' && out) && !(out && out.err)) { if (k === 'undo') l.pop(); else l.push([k].concat(keep)); } return out; }; });
  try { play(); } finally { MOVES.forEach(k => { S[k] = own[k]; }); } return l;
}
/** What RUN stops for after that move, as the page asks for it: [what, where, the words]. */
const WHAT = { near: 'NEAR', move: 'MOVE', swap: 'SWAP', voice: 'VOICE', door: 'DOOR', fell: 'FELL', combo: 'COMBO', sprung: 'SPRUNG', broke: 'BROKE' };
let fell = []; // places that fell in the step before they were asked: told after the answer, so that its words are compared too
function stops(s, k, ev) {
  if (k === 'step') fell = ev.filter(e => e.type === 'fell'); const late = (SLICE > 9 ? fell : []).concat(s.late || []); if (k === 'stay' && s.phase !== 'stay') fell = [];
  const l = k === 'step' ? S.halt(s, ev) : k === 'stay' ? S.halt(s, late) : k === 'start' ? S.news(s) : S.urgent(s); if (k !== 'step' && k !== 'stay') S.tell(s, l);
  return l.map(w => [w.cutter ? 'CUT' : WHAT[w.key] || 'PIECE', plain(w.x), w.combo && SLICE < 10 ? '' : w.say]);
}
/** What the page says of that move: the report of an act while they walk, and what talents did since the last one. */
function words(o, s, k, out) {
  if (['fire', 'sacrifice'].includes(k) && !out.err) o.say = [out.line, out.news, out.spared, out.bought]; else if (s.said) o.say = [s.said.line, s.said.line, '', s.said.bought]; s.said = null;
  if (s.works && s.works.length) o.works = s.works.map(w => [w.id, w.who, w.say, w.step, w.n === undefined ? -1 : w.n, w.e === undefined ? -1 : w.e]); if (s.works) s.works = [];
}
/** The board's own export, without its campaign (what an ending does to that) and its files. Numbers with a point are written as thousandths. */
const BOARD = process.argv.includes('--board') ? (() => {
  const text = fs.readFileSync(path.join(__dirname, '../raid_board_lab/export_fixtures.js'), 'utf8'), from = text.indexOf('let mineOf = []'), to = text.indexOf('/** A plain player:'), src = text.slice(from, to).replace(', ...ending(s)', '');
  if (from < 0 || to < 0 || src.length === to - from) throw new Error('export_fixtures.js reads otherwise than it did'); return new Function('S', 'J', 'C', 'camp', 'BOARD_PAD', src + '; RICH = true; return { board, frame };')(S, { BUILD: 0 }, S.CITY, null, 0);
})() : null;
const fine = v => Array.isArray(v) || ArrayBuffer.isView(v) ? Array.from(v, fine) : v && typeof v === 'object' ? Object.fromEntries(Object.entries(v).map(([k, x]) => [k, fine(x)])) : typeof v === 'number' && !Number.isInteger(v) ? 'x' + Math.round(v * 1000) : v;
/** The ground without what the board does not read, or belongs to the campaign; what is only a set in order. */
function landOf(s) {
  const g = BOARD.board(s, 'live'); ['build', 'pad', 'known'].forEach(k => { delete g[k]; }); const w = g.works; w.rubble.sort((a, b) => a - b); w.grid.sort((a, b) => a - b); w.oneway.sort((a, b) => a[0] - b[0]);
  Object.keys(g.trap_words).forEach(k => { g.trap_words[k] = g.trap_words[k].replace(/ ?More on their ground: [^.]*\./, ''); }); return plain(fine(g));
}
/** A frame; the combos of an act count as its events. */
function shot(s, k, ev, had) { const l = ['step', 'stay'].includes(k) ? ev : (s.combo || []).slice(had).map(c => ({ type: 'combo', combo: c })); return plain(fine(BOARD.frame(s, l, ''))); }
/** The raid played again from its moves, written down. */
function record(name, bot, seed, opts, moves, end) {
  if (process.argv.includes('--early')) opts = Object.assign({}, opts, { early: true });
  const copy = JSON.parse(JSON.stringify(opts)), s = S.newRaid(seed, JSON.parse(JSON.stringify(opts))), r = W.rng(seed * 97 + 31), r2 = W.rng(seed * 89 + 7), then = []; let was = told(s); const first = was, land = BOARD && landOf(s); let seen = BOARD && shot(s, '', [], 1e9);const frame0 = seen;
  moves.forEach(([k, ...a]) => { const asked = k === 'stay' && s.asks.length, had = (s.combo || []).length, no = own[k](s, ...a), now = told(s), o = { was: change(was, now), asks: SLICE < 3 ? [] : asks(s, r).concat(process.argv.includes('--warn') ? warns(s, r2) : []) }; if (k === 'step') o.ev = no.filter(e => e.type !== 'combo').map(e => plain(e)); else if (k === 'stay') o.ev = !asked ? [] : (s.late || []).filter(e => e.type !== 'combo').map(e => plain(e)); if (typeof no === 'string' && no) o.no = no; else if (no && no.err) o.no = no.err; if (SLICE > 8 && s.phase === 'run' || SLICE > 8 && ['step', 'stay'].includes(k)) o.stops = stops(s, k, no); if (SLICE > 9) words(o, s, k, no); if (BOARD) { const f = shot(s, k, k === 'step' ? no : !asked ? [] : s.late || [], had); o.frame = change(seen, f); seen = f; } then.push(o); was = now; }); if (!same(was, end)) throw new Error(name + ': played again it is another raid: ' + JSON.stringify(change(was, end)).slice(0, 600));
  const { lasting, held, open, world, map, ...base } = s.streets, text = JSON.stringify(Object.assign({ name, bot, seed, opts: Object.assign(copy, { base }), first, moves, then }, SLICE > 9 ? { words: true } : {}, BOARD ? { ground: land, frame: frame0 } : {})); fs.writeFileSync(path.join(OUT, name + '.json'), text.replace(/\{"was"/g, '\n{"was"') + '\n'); return { name, bot, moves: moves.length, size: text.length, s };
}
/** What is given to a raid of this slice: no more than is ported by then. */
const cut = o => SLICE > 9 ? o : Object.assign({}, o, SLICE < 7 ? { power: [] } : {}, SLICE < 8 ? { talents: {} } : {}, SLICE < 4 ? { standing: { blocks: SLICE < 3 || !o.standing ? [] : o.standing.blocks, traps: [] } } : {});
/** A player that plays by dice alone: any move there is, on any place there is. For what the bots never do: gates, REROUTE, a HAGGLER, the cards. */
function dicePlay(s, seed, want, skill) {
  const still = SLICE < 3, walls = SLICE === 3;
  const r = W.rng(seed * 53 + 7), of = l => l[Math.floor(r() * l.length)], m = S.mapOf(s), near = () => { const u = of(S.live(s)); return u ? of(S.route(s, u).slice(0, 12)) : of(m.nodes).i; }, street = () => { const n = near(), l = of(m.adj[n]); return l ? l.e : 0; };
  const place = () => { const x = walls ? 0.94 * +(r() < 0.1) : r(); if (x < 0.4) S.block(s, street()); else if (x < 0.85) S.trap(s, near(), of(S.KINDS)); else if (x < 0.9 && s.traps.length) S.twin(s, of(s.traps).n); else if (x < 0.93 && s.traps.length) S.wire(s, of(s.traps).n); else if (x < 0.96 && s.gates.length) S.gate(s, of(of(s.gates).es)); else if (s.traps.length) { const t = of(s.traps), l = S.sides(s, t.n); if (l.length) S.aim(s, t.n, of(l)); } };
  const act = () => {
    if (walls) { const x = r(); if (x < 0.45 || !s.blocks.length) place(); else if (x < 0.9) S.drive(s, of(s.blocks), r() < 0.5 ? street() : of(m.adj[m.edges[of(s.blocks)].a]).e); else if (s.gates.length) S.gate(s, of(of(s.gates).es)); return; }
    const x = r(), ready = S.ready(s).filter(q => !S.why(s, q)); if (x < 0.4) { if (ready.length) S.fire(s, of(ready)); } else if (x < 0.5) place(); else if (x < 0.6 && s.blocks.length) S.drive(s, of(s.blocks), street()); else if (x < 0.65 && s.gates.length) S.gate(s, of(of(s.gates).es));
    else if (x < 0.72 && s.fired.length) S.rearm(s, of(s.fired).n); else if (x < 0.8 && s.traps.length) S.rewire(s, of(s.traps).n, near()); else if (x < 0.88 && s.cards.length) S.sacrifice(s, of(s.cards)); else if (s.yard > 0) { const e = street(), w = S.why(s, { yard: e }), off = /^Choose/.test(w) ? of(S.openers(s, e)) : undefined; if (!w || off !== undefined) S.fire(s, off === undefined ? { yard: e } : { yard: e, off }); }
  };
  // aimed: the traps of the combo beside each other on somebody's way, and whatever makes it come up now or in the next steps
  const lay = () => {
    const l = S.live(s), big = l.filter(u => u.kind === 'TRUCK'), u = of(want === 'HIJACK' && big.length ? big : l), way = u ? S.route(s, u).slice(0, 14) : [], muddy = n => m.adj[n].some(x => m.slow.has(x.e)), one = n => m.adj[n].some(x => m.one.has(x.e));
    const fit = want === 'MUD' ? way.filter(n => m.adj[n].some(x => muddy(x.to)) || muddy(n)) : want === 'WRONGWAY' ? way.filter((n, i) => i && (one(n) || one(way[i - 1]))) : way, n = of(fit.length ? fit : way); if (n === undefined) return; const by = of(m.adj[n]).to;
    if (want === 'MUD') S.trap(s, n, 'FOAM'); else { if (!s.traps.some(x => x.n === n)) S.trap(s, n, 'ORDERS'); if (want === 'HIJACK' && !s.traps.some(x => x.n === by)) S.trap(s, by, 'FOAM'); }
  };
  const shows = l => { const c = S.copy(s); c.combo = []; c.undo = []; for (const x of l) { if (S.why(c, x)) return false; S.spring(c, x); } for (let k = 0; k < 4 && !c.combo.some(x => x.kind === want); k++) S.advance(c); return c.combo.some(x => x.kind === want); };
  const seek = () => { const l = S.ready(s), two = []; l.forEach(x => { two.push([x]); l.forEach(y => { if (x !== y) two.push([x, y]); }); }); const hit = two.sort((a, b) => a.length - b.length).find(shows); if (hit) hit.forEach(x => S.fire(s, x)); return !!hit; };
  // skilled: the traps talent `skill` changes, where it works, on somebody's way; set off when it makes a difference
  const works = n => !!s.lines && !!s.lines[skill] && !!s.lines[skill][n], kinds = skill && ({ CHAINB: ['FOAM', 'FIRE'], RESON: ['FOAM', 'FIRE'], AFTER: ['FOAM', 'JAM'], W_LINES: ['ORDERS', 'JAM', 'FOAM'] }[skill] || [GR.LINES_OF[skill].kind]).map(k => S.KINDS.includes(k) ? k : of(S.KINDS));
  const teach = () => { const u = of(S.live(s)), way = u ? S.route(s, u).slice(2, 22).filter(works) : [], n = of(way); if (n === undefined) return; S.trap(s, n, kinds[0]); if (kinds.length > 1) S.trap(s, of(m.adj[n]).to, of(kinds.slice(1))); };
  const differs = x => { if (S.why(s, x)) return false; const c = S.copy(s), d = S.copy(s); d.lines = Object.assign({}, s.lines); delete d.lines[skill]; [c, d].forEach(q => { S.spring(q, x); for (let k = 0; k < 6; k++) S.advance(q); }); return !same(told8(c), told8(d)); };
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'crew') { const p = s.places.filter(q => !S.staffed(s, q.d)), q = s.crew.filter(x => s.at[x.sign] === undefined); if (p.length && q.length) S.post(s, (s.goals && p.find(x => x.must) || p[0]).d, of(q).sign); else S.guard(s, of(s.crew).sign); if (r() < 0.2) S.post(s, of(s.places).d); continue; }
    if (s.phase === 'stay') { S.stay(s, r() < 0.4); continue; } if (s.phase === 'plan') { if (!still) { if (skill === 'TRANSF' && s.round) s.traps.forEach(q => { if (r() < 0.5) S.trap(s, q.n, q.kind); }); if (skill) for (let k = 0; k < (skill === 'QUICK' ? 1 : 20); k++) teach(); if (want) for (let k = 0; k < 12; k++) lay(); for (let k = 0; k < (want || skill ? 2 : 14); k++) place(); if (r() < 0.3) S.undo(s); } S.start(s); continue; }
    if (skill && s.phase === 'run') { const x = S.ready(s).find(q => q.trap !== undefined && differs(q)); if (x) { if (!S.fire(s, x).err) s.shown8 = (s.shown8 || 0) + 1; } else { if (kinds.length > 1 && r() < 0.3) { const y = S.ready(s).find(q => q.trap !== undefined && s.traps.some(z => z.n === q.trap && z.kind !== kinds[0]) && !S.why(s, q)); if (y) S.fire(s, y); } if (r() < 0.12) act(); else if (r() < (skill === 'QUICK' ? 0.5 : 0.1)) teach(); } }
    else if (want && s.phase === 'run' && !(s.combo || []).some(x => x.kind === want)) { if (!seek() && r() < 0.03) act(); } else for (let k = 0; k < 3 && s.phase === 'run' && !still; k++) if (r() < 0.45) act(); if (s.phase === 'run') S.step(s);
  } if (s.phase !== 'done') throw new Error('it does not end: ' + s.phase);
}
/** What a raid played on comes to, without names and notes: to tell whether a talent mattered. */
const told8 = s => [s.units.map(u => plain(u)), s.closedN, s.closedE, s.dark, s.fires, s.foams];
const all = [], playing = (which, s, seed) => () => which === 'dice' ? dicePlay(s, seed) : B.play(which, s, seed, { quick: which === 'careful', tries: 1 });
const BOTS = ['plain', 'careful', 'dice'];
function one(name, bot, seed, opts, s, play) {
  if (SLICE < 99 && (!ONLY.length || ONLY.includes(name))) { const o = cut(opts), q = S.newRaid(seed, JSON.parse(JSON.stringify(o))), moves = movesOf(q, playing('dice', q, seed), true); all.push(record(name, 'dice', seed, o, moves, told(q))); play(); return; }
  if (ONLY.length && !ONLY.includes(name)) { play(); return; } const moves = movesOf(s, play, bot === 'dice'); all.push(record(name, bot, seed, opts, moves, told(s))); }

/** The lasting works two of the combos need: side streets of their way under RUBBLE, or ONE WAY. */
function ground(s, k, seed) {
  if (k === 'HIJACK') return []; const m = S.mapOf(s), r = W.rng(seed * 61 + 9), way = S.route(s, s.units[0]).slice(4, -2), on = new Set(way), n = W.deal(way, 1, r)[0], l = m.adj[n].filter(x => !on.has(x.to) && m.edges[x.e].city !== undefined);
  const c = s.streets.corners[n], all = l.map(x => m.edges[x.e].city); return !all.length ? [] : [k === 'MUD' ? { kind: 'RUBBLE', n: c, all } : { kind: 'ONEWAY', e: all[0], from: c, all: all.map(e => [e, c]) }];
}
/** Raids by themselves, as bal.js raids: what somebody has by then, dealt by the seed; every seed another bot. */
const HAVE = [[1, 1, 0], [3, 2, 1], [5, 3, 2], [6, 3, 4]];
/** What was bought for a raid (J2.13), dealt by the seed: every third raid without. */
function bought(seed) { const r = W.rng(seed * 83 + 11); return seed % 3 === 0 ? null : { blocks: Math.floor(r() * (GR.BUY.wall[2] + 1)), traps: Array.from({ length: Math.floor(r() * (GR.BUY.trap[2] + 1)) }, () => S.KINDS[Math.floor(r() * S.KINDS.length)]) }; }
function alone(seed, want) {
  for (let raid = 0; raid < 3; raid++) {
    const r = W.rng(seed * 57 + raid), [powers, sigs, majors] = HAVE[raid], power = W.deal(S.POWERS, 4, r).concat(W.deal(S.POWERS, 4, r)).slice(0, powers), crew = [0, 1, 2].map(k => ({ sign: S.signOf(seed, k), kind: S.CLASSES[(seed + k) % 4] })), talents = {}; crew.forEach((x, k) => { talents[x.sign] = k < sigs ? W.deal(GR.SIGS.filter(i => GR.LINES_OF[i].cls === x.kind), 1, r) : []; });
    for (let i = 0; i < majors; i++) { const x = crew[i % 3]; talents[x.sign].push(W.deal(GR.MAJORS_OF[x.kind].filter(k => !talents[x.sign].includes(k)), 1, r)[0]); } crew.forEach(x => talents[x.sign].push(W.deal(GR.MINOR, 1, r)[0]));
    const w = W.worldOf(seed), sd = S.raidSeed(seed, raid), more = w.districts.map(d => d.i).filter(d => d !== w.home && !w.start.includes(d) && w.districts[d].next.some(i => w.start.includes(i))), held = w.start.concat(W.deal(more, raid, r)), target = W.drawSite(w, held, sd), base = W.drawBase(w, held, [], sd, target, { lasting: [] }), opts = { raid, hard: seed % 3 > 0 && raid > 0, power, world: seed, held, target, base, crew, talents, bought: bought(seed + raid), more: GR.WAVE.EVIDENCE[raid] }, bot = BOTS[(seed + raid) % 3], s = S.newRaid(sd, opts);
    if (want) { for (const k of want) if ((found[k] || 0) < 3) { const o = Object.assign(cut(opts), { lasting: ground(s, k, seed) }), copy = () => S.newRaid(sd, JSON.parse(JSON.stringify(o))), t = copy(); dicePlay(t, seed, k); if (!t.combo.some(c => c.kind === k)) continue; found[k] = (found[k] || 0) + 1; const q = copy(), moves = movesOf(q, () => dicePlay(q, seed, k), true); all.push(record('aimed_' + k + '_' + seed + '_' + raid, 'dice', sd, o, moves, told(q))); } continue; }
    one('alone_' + seed + '_' + raid, bot, sd, opts, s, playing(bot, s, seed));
  }
}
/** Talents that do not change what a trap does to whom: here the browser's own notes say whether they did anything. */
const HAND = ['FORT', 'TRANSF', 'OVERSEER', 'QUICK', 'HAGGLE', 'W_FOREMAN'];
/** Raids by themselves for the talents that hardly ever matter when dice alone play: the whole crew has the talent and brings its traps. */
function skilled(seed, ids) {
  ids.forEach((id, i) => {
    if ((shown[id] || 0) >= +arg('shows', 3)) return; const raid = seed % 3, w = W.worldOf(seed), sd = S.raidSeed(seed, raid), r = W.rng(seed * 71 + i), cls = GR.LINES_OF[id].cls, crew = [0, 1, 2].map(k => ({ sign: S.signOf(seed, k), kind: k < 2 ? cls : S.CLASSES[(seed + k) % 4] })), talents = {}, held = w.start.slice(), target = W.drawSite(w, held, sd), base = W.drawBase(w, held, [], sd, target, { lasting: [] });
    crew.forEach(x => { talents[x.sign] = [id, W.deal(GR.MINOR, 1, r)[0]]; }); const opts = { raid, hard: seed % 2 > 0 && raid > 0, power: W.deal(S.POWERS, raid * 2, r), world: seed, held, target, base, crew, talents, bought: bought(seed + i), more: GR.WAVE.EVIDENCE[raid] }, copy = () => S.newRaid(sd, JSON.parse(JSON.stringify(opts)));
    const t = copy(); dicePlay(t, seed, null, id); if (!t.shown8 && !(HAND.includes(id) && t.works.some(q => q.id === id))) return; shown[id] = (shown[id] || 0) + 1; const q = copy(), moves = movesOf(q, () => dicePlay(q, seed, null, id), true); delete q.shown8; all.push(record('skilled_' + id + '_' + seed, 'dice', sd, opts, moves, told(q)));
  });
}
/** Every raid of a campaign; the netruns are won with an average haul. */
function campaign(seed) {
  const g = new A.Game({ seed }), j = g.j, c = j.c, make = S.newRaid; G.game = j; let n = 0, guard = 0;
  while (G.phase() !== 'end' && guard++ < 300 && n < 7) {
    const p = G.phase(); if (p === 'net') { const r = g.apply({ type: 'skip' }); if (!r.ok) throw new Error('skip: ' + r.why); continue; } if (p !== 'raid') { K.step(); continue; }
    let at = null; S.newRaid = (sd, o) => { o.bought = o.bought || bought(seed + n); at = [sd, o]; return make(sd, o); }; c.s = G.again(); S.newRaid = make; const bot = BOTS[(seed + n) % 3]; one('campaign_' + seed + '_' + n, bot, at[0], at[1], c.s, playing(bot, c.s, seed * 10 + n)); n++; const no = S.closeRaid(c); if (no) throw new Error('close: ' + no);
  }
}
fs.mkdirSync(OUT, { recursive: true }); span(arg('campaigns')).forEach(campaign); span(arg('alone')).forEach(x => alone(x)); const shown = {}, skills = (arg('skill', '') || '').split(',').filter(x => x); span(arg('skilled')).forEach(x => skilled(x, skills.length ? skills : GR.SIGS.concat(GR.MAJORS).filter(k => GR.LINES_OF[k].kind && !['EXEC', 'OVERRIDE', 'REFIT'].includes(k)))); const found = {}, wanted = (arg('want', 'HIJACK,WRONGWAY,MUD')).split(','); span(arg('aimed')).forEach(x => { if (wanted.some(k => (found[k] || 0) < 3)) alone(x, wanted); });
// what was met: what no raid here shows is not compared
const met = {}, see = (k, x) => { met[k] = met[k] || {}; met[k][x] = (met[k][x] || 0) + 1; }; all.forEach(q => { const s = q.s; see('raid', s.raid + (s.hard ? ' hard' : '')); see('bot', q.bot); (s.combo || []).forEach(c => see('combo', c.kind)); s.power.forEach(k => see('upgrade', k)); Object.values(s.talents || {}).flat().forEach(k => see('talent', k)); Object.keys(s.sites).forEach(k => see('site', k)); s.crew.forEach(x => see('class', x.kind)); see('end', s.result.clean ? 'clean' : s.result.stayed ? 'stayed' : 'left'); s.gone.forEach(k => see('card', k)); });
all.forEach(q => JSON.parse(fs.readFileSync(path.join(OUT, q.name + '.json'))).moves.forEach(m => see('move', m[0])));
const none = (k, l) => l.filter(x => !(met[k] || {})[x]).join(' ') || '-'; console.log(all.length + ' raids, ' + all.reduce((v, q) => v + q.moves, 0) + ' moves, ' + Math.round(all.reduce((v, q) => v + q.size, 0) / 1024) + ' KB'); console.log(JSON.stringify(met)); if (arg('skilled')) console.log('talents that mattered: ' + JSON.stringify(shown)); console.log('never: combos ' + none('combo', S.COMBOS || Object.keys(S.COMBO)) + ' | upgrades ' + none('upgrade', S.POWERS) + ' | talents ' + none('talent', GR.SIGS.concat(GR.MAJORS)) + ' | sites ' + none('site', S.SITES || Object.keys(S.SITE)) + ' | cards ' + none('card', Object.keys(S.CARDS)) + ' | moves ' + none('move', MOVES.filter(k => k !== 'undo')));
