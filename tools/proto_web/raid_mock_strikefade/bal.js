// Bots and feel checks for Mock Q. Usage: node bal.js [--deals 60] [--from 1] [--jobs 3] [--bots low,look,nohunt] [--set '{"CAUGHT":12}']
// Every bot plays the same deals with the same planner, so the numbers compare play during the raid only. The variants are the look-ahead bot with one thing changed.
'use strict';
const S = require('./sim.js'); const L = S.LEVERS;
const VARIANT = { nohunt: { HUNT: false, SEARCH: false }, nochase: { HUNT: false }, nosearch: { SEARCH: false }, allsix: { HELD: 0 }, noG: { cell: 0 }, noS: { cell: 1 }, noH: { cell: 2 }, noF: { cell: 3 } };
const ALL = ['low', 'random', 'greedy', 'look'].concat(Object.keys(VARIANT));

// ---- the maze planner: hill climb on route lengths, which are facts the screen shows ----
/** Turns until each squad of the deal would reach the site. */
function arrivals(s) { const p = S.project(s); return s.due.map(d => p[d.id].turns); }
function mazeScore(s) { const a = arrivals(s); return 10 * Math.min.apply(null, a) + a.reduce((x, y) => x + y, 0) / a.length; }
/** Plans all six tricks, then takes back the HELD ones that matter least before the raid. */
function planMaze(s) {
  const m = S.mapOf(s), where = { closure: m.edges.filter(e => !e.alley).map(e => e.i), light: m.nodes.map(n => n.id), address: m.nodes.map(n => n.id) }, slots = [], held = L.HELD;
  Object.keys(L.TRICKS).forEach(k => { for (let i = 0; i < L.TRICKS[k]; i++) slots.push({ k, at: -1 }); });
  let best = mazeScore(s), moved = true, pass = 0; L.HELD = 0;
  while (moved && pass++ < 4) {
    moved = false;
    for (const sl of slots) {
      const was = sl.at; if (was >= 0) S.untrick(s, sl.k, was);
      let bw = was, bs = was >= 0 ? best : -1;
      for (const w of where[sl.k]) { if (S.trick(s, sl.k, w)) continue; const v = mazeScore(s); if (v > bs + 1e-9) { bs = v; bw = w; } S.untrick(s, sl.k, w); }
      if (bw >= 0) S.trick(s, sl.k, bw); if (bw !== was) moved = true; sl.at = bw; best = bs;
    }
  }
  for (let h = 0; h < held; h++) { let b = null, bv = -1; for (const sl of slots) { if (sl.at < 0) continue; S.untrick(s, sl.k, sl.at); const v = mazeScore(s); if (v > bv) { bv = v; b = sl; } S.trick(s, sl.k, sl.at); } S.untrick(s, b.k, b.at); b.at = -1; }
  L.HELD = held;
}

const memo = new Map();
/** Every squad's walk to the site, remembered: the same streets, tricks and squads always give the same walks. */
function projected(s) {
  const more = coming(s), an = s.burnt.length && s.squads.concat(s.due).some(q => q.kind === 'ANALYST');
  let k = s.map + s.site + '/' + s.close + '/' + s.lights + '/' + s.addr + '/' + s.close.map(x => s.uses['closure' + x]) + s.lights.map(x => s.uses['light' + x]) + s.addr.map(x => s.uses['address' + x]) + '/' + s.fires.map(f => f.e + (f.fire ? 'f' : 'b') + f.t) + '/' + s.due.map(d => d.id + '.' + d.kind[0] + d.entry + '.' + (d.at - s.turn)) + '/' + more.map(d => d.entry + '.' + (d.at - s.turn)) + '/' + (an ? s.burnt.map(b => b.n + '.' + b.ev) : '');
  for (const q of s.squads) k += '/' + q.id + q.kind[0] + q.n + '.' + q.stop + '.' + q.call + '.' + q.lit + q.seenA + '.' + q.search + '.' + q.back + '.' + q.sign;
  let w = memo.get(k); if (!w) { w = S.project(s, more); if (memo.size > 60000) memo.clear(); memo.set(k, w); } return w;
}
/** A column that is called out but not here yet. */
function coming(s) { const e = S.warned(s).find(x => x.kind === 'COLUMN'), o = []; if (e) for (let i = 0; i < L.COLUMN; i++) o.push({ id: 30 + i, kind: 'PATROL', at: e.at, entry: e.arg }); return o; }
/** Turns until the first squad reaches the site if nobody touches any of them. */
function firstIn(s) { const p = projected(s); return Math.min.apply(null, Object.keys(p).map(k => p[k].turns)); }

// ---- how good a position is: the evidence left if nobody touches the squads again ----
const V = { wary: 0.5, led: 0.3, hot: 1, out: 6, far: 0.25 }; // a trick a squad still falls for, a turn it would still chase, a cell that is hunted, a cell that is lost, each street between a cell and the routes
function value(s) {
  if (s.phase === 'done') return s.result.kind === 'clean' ? 2 : -1.6 * s.result.left - 1;
  let worst = 0, sum = 0, sur = 0, near = 0; const m = S.mapOf(s), paths = [], ev = S.total(s), pr = projected(s);
  for (const id in pr) { const w = pr[id], d = Math.max(0, ev + w.ev - L.BURN * w.turns); sum += d; if (d > worst) worst = d; if (!d) sur += Math.min(3, w.turns - ev / L.BURN); }
  for (const q of s.squads) { paths.push(pr[q.id].path); near += V.wary * ((q.wary & 1) + (q.wary >> 1 & 1) + (q.wary >> 2 & 1)) + V.led * Math.min(q.led, L.PATIENCE); }
  for (const c of s.cells) { if (c.out) { near += V.out; continue; } if (c.hot && S.exposed(s, c)) near += V.hot; let b = 9; for (const p of paths) for (let k = 0; k < 4 && k < p.length; k++) { const h = m.hop[c.n][p[k]]; if (h < b) b = h; } near += V.far * Math.max(0, b - 1); }
  return -worst - 0.12 * sum + 0.05 * sur - near;
}
const SEQ = [3, 1, 0, 2]; // the order the bots give their orders in: calls and fires first, then the pins, then the dark
/** Plays a set of orders on a copy and the corp's turn after it. */
function after(s, set) { const c = S.clone(s); c.log = null; for (const i of SEQ) if (set[i]) give(c, set[i]); S.endTurn(c); return c; }
/** Gives one order; one that an earlier order this turn made impossible becomes LIE LOW. */
function give(s, o) { const e = o.t === 'move' ? S.doMove(s, o.i, o.n) : o.t === 'low' ? S.doLow(s, o.i) : S.doStrike(s, o.i, o.at, o.loud, o.fade, o.to); if (e) S.doLow(s, o.i); return e; }

// ---- orders to think about ----
function options(s, i) {
  const c = s.cells[i], out = [{ i, t: 'low' }], m = S.mapOf(s); if (c.out) return [null];
  S.movesOf(s, i).forEach(n => out.push({ i, t: 'move', n }));
  const route = {}, fades = S.fadesOf(s, i), warm = s.squads.map(q => q.n).concat(s.cells.filter(x => x.hot && !x.out).map(x => x.n));
  if (c.cls === 'SAPPER') s.squads.forEach(q => { if (q.kind === 'TRUCK') return; const p = S.walk(s, q).path; for (let k = 0; k + 1 < p.length && k < 5; k++) route[Math.min(p[k], p[k + 1]) + '_' + Math.max(p[k], p[k + 1])] = 1; });
  [false, true].forEach(loud => {
    S.targets(s, i, loud).forEach(at => {
      let tos = [undefined];
      if (c.cls === 'SAPPER') { const e = m.edges[at]; if (!route[Math.min(e.a, e.b) + '_' + Math.max(e.a, e.b)]) return; }
      if (c.cls === 'GUNNER') { const q0 = S.squad(s, at); if (!S.pinFor(s, q0, loud) || loud && s.squads.some(q => q.n === q0.n && q.id < q0.id && S.pinFor(s, q, loud))) return; }
      if (c.cls === 'HACKER') { const z = loud ? S.zone(m, at) : [at]; if (!warm.some(n => z.indexOf(n) >= 0) && fades.indexOf(at) < 0) return; }
      if (c.cls === 'FIXER') { const q = S.squad(s, at), q2 = Object.assign({}, q); if (loud && s.squads.some(x => x.n === q.n && x.id < q.id && S.callSpots(s, x, true).length)) return; tos = S.callSpots(s, q, loud).map(n => { q2.call = n; q2.back = -1; return { n, v: S.walk(s, q2).turns }; }).sort((a, b) => b.v - a.v || a.n - b.n).slice(0, 2).map(x => x.n); }
      tos.forEach(to => fades.forEach(fade => out.push({ i, t: 'strike', at, loud, fade, to })));
    });
  });
  return out;
}
/** What kind of turn a set of orders is: which cells strike, how loud, and whether the corp will chase. */
function kindOf(s, set, c) { const a = set.filter(o => o && o.t === 'strike').map(o => s.cells[o.i].cls[0] + (o.loud ? 'L' : 'q')); const led = c.squads.filter(q => q.mode === 'chase' && s.squads.some(p => p.id === q.id)).length; return a.join('') + (led ? '+lead' : ''); }
/** The best order sets this turn, best first, at most one of each kind: climbs one cell at a time. */
function bestSets(s, keep) {
  const opts = s.cells.map((c, i) => options(s, i)), found = new Map();
  let set = opts.map(o => o[0]); const rate = st => { const c = after(s, st), v = value(c), k = kindOf(s, st, c), f = found.get(k); if (!f || v > f.v) found.set(k, { v, k, set: st.slice(), c }); return v; };
  let best = rate(set);
  for (let pass = 0; pass < 2; pass++) { let moved = false; for (let i = 0; i < 4; i++) { let bo = set[i]; for (const o of opts[i]) { const st = set.slice(); st[i] = o; const v = rate(st); if (v > best + 1e-9) { best = v; bo = o; moved = true; } } set[i] = bo; } if (!moved) break; }
  return Array.from(found.values()).sort((a, b) => b.v - a.v || (a.k < b.k ? -1 : 1)).slice(0, keep);
}
/** Looks `depth` turns ahead with a narrowing beam; returns the order sets with what they lead to, best first. */
function look(s, depth, width) {
  const l = bestSets(s, width);
  if (depth > 1) l.forEach(x => { if (x.c.phase === 'raid') x.v = look(x.c, depth - 1, Math.max(1, width >> 1))[0].v; });
  return l.sort((a, b) => b.v - a.v || (a.k < b.k ? -1 : 1));
}

// ---- files, held tricks and plays ----
const costOf = (f, want) => S.FILES[f].cost * (f === want ? 2 : 1);
/** The file the corp will want in the end, as far as the screen says. */
function wantAt(s) { const e = S.warned(s).find(x => x.kind === 'WANT'); return e ? e.arg : s.want; }
const FILE = { hope: 1.4 }; // how much longer than the bare routes a bot expects the raid to last
/** The file to burn now: the dearest set that still fits the time, its best bargain first. */
function bestFile(s) {
  const room = firstIn(s) * L.BURN * FILE.hope, want = wantAt(s), open = [0, 1, 2, 3, 4].filter(f => s.left[f] > 0); let best = null;
  for (let b = 1; b < 1 << open.length; b++) { const set = open.filter((f, i) => b >> i & 1), t = set.reduce((x, f) => x + s.left[f], 0), c = set.reduce((x, f) => x + costOf(f, want), 0); if (t <= room && (!best || c > best.c || c === best.c && t < best.t)) best = { set, t, c }; }
  return (best ? best.set : open).slice().sort((x, y) => costOf(y, want) / s.left[y] - costOf(x, want) / s.left[x] || x - y)[0];
}
const TRICK = { early: 2.5, late: 0.5, soon: 4 }; // evidence a held trick must save to be set now; less when a squad is this near the site
/** The best place for a held trick this turn, if it is worth setting now. */
function tryTrick(s) {
  if (!S.handLeft(s)) return null; const m = S.mapOf(s), spots = {}, v0 = value(after(s, [])), need = firstIn(s) <= TRICK.soon ? TRICK.late : TRICK.early; let best = null;
  s.squads.concat(s.due.map(S.freshSquad)).forEach(q => { const p = S.walk(s, q).path; for (let k = 0; k + 1 < p.length && k < 6; k++) { const e = m.adj[p[k]].find(a => a.to === p[k + 1]); if (e) spots['closure ' + e.e] = 1; spots['light ' + p[k + 1]] = 1; spots['address ' + p[k + 1]] = 1; m.adj[p[k + 1]].forEach(a => { spots['address ' + a.to] = 1; }); } });
  Object.keys(spots).sort().forEach(x => { const a = x.split(' '), c = S.clone(s); c.log = null; if (S.trick(c, a[0], +a[1])) return; const g = value(after(c, [])) - v0; if (g >= need && (!best || g > best.g + 1e-9)) best = { g, kind: a[0], at: +a[1] }; });
  return best;
}
function playOptions(s, p) {
  const m = S.mapOf(s), st = m.nodes.filter(n => !n.yard && S.live(m, n.id)).map(n => [n.id]);
  if (p === 'SWAP') return [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]]; if (p === 'DECOY') return st; if (p === 'WIPE') return s.burnt.map((x, i) => [i]);
  if (p === 'CLOSE') { const o = {}; s.squads.forEach(q => { if (q.kind !== 'TRUCK') { const pa = S.walk(s, q).path; for (let k = 0; k + 1 < pa.length; k++) { const e = m.adj[pa[k]].find(a => a.to === pa[k + 1]); if (e) o[e.e] = 1; } } }); return Object.keys(o).map(x => [+x]); }
  if (p === 'RUN') { const o = []; s.cells.forEach((c, i) => { if (!c.out && c.hot) m.nodes.forEach(n => { if (m.hop[c.n][n.id] <= L.BIKES && n.id !== c.n) o.push([i, n.id]); }); }); return o; }
  if (p === 'FRESH') return s.squads.filter(q => q.wary).map(q => [q.n]); return [[]];
}
/** A play on top of the orders given, when it saves about a turn right now; for less late in the raid. */
function tryPlays(s) {
  const c0 = S.clone(s); c0.log = null; const e0 = S.clone(c0); e0.log = null; S.endTurn(e0); const v0 = value(e0), late = S.total(s) <= 25; let best = null;
  for (const p of s.plays) for (const a of playOptions(c0, p)) { const c = S.clone(c0); c.log = null; if (S.play(c, p, a[0], a[1])) continue; S.endTurn(c); const g = value(c) - v0; if (g > (late ? 1.5 : 4) && (!best || g > best.g)) best = { g, p, a }; }
  return best;
}

// ---- one raid ----
const LOOK = { depth: 3, width: 4 };
function rng(seed) { let x = (seed * 2654435761 + 99) >>> 0; return n => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return Math.floor(x / 4294967296 * n); }; }
/** The three plays a deal gets: every play turns up equally often. */
function dealPicks(seed) { const P = S.PLAY_ORDER; return [P[seed % 8], P[(seed * 3 + 1) % 8], P[(seed * 5 + 3) % 8]].concat(P).filter((x, i, a) => a.indexOf(x) === i).slice(0, L.PICKS); }
function setup(seed, map) { const s = S.newRaid(seed, map); planMaze(s); dealPicks(seed).forEach(p => S.pick(s, p)); S.start(s); return s; }
function raid(bot, seed, map, trace) {
  const v = VARIANT[bot], was = {}; if (v) Object.keys(v).forEach(k => { if (k !== 'cell') { was[k] = L[k]; L[k] = v[k]; } });
  try { return raidWith(bot, v ? 'look' : bot, seed, map, trace, v && v.cell); } finally { Object.assign(L, was); }
}
function raidWith(name, bot, seed, map, trace, without) {
  const s = setup(seed, map), r = rng(seed), st = { bot: name, seed, map, strikes: { G: 0, S: 0, H: 0, F: 0 }, quiet: 0, loud: 0, led: 0, away: 0, search: 0, low: 0, move: 0, tricks: 0, plays: [], close: 0, turnsN: 0, idle: 0, longIdle: 0, flow: [] }; let idleRun = 0;
  if (without !== undefined) s.cells[without].out = true;
  while (s.phase === 'raid' && s.turn < 60) {
    let set = [], did = false; const f = bestFile(s); if (f !== S.burning(s)) S.choose(s, f);
    if (bot !== 'random') { const t = tryTrick(s); if (t) { S.trick(s, t.kind, t.at); st.tricks++; did = true; } }
    if (bot === 'low') set = [0, 1, 2, 3].map(i => ({ i, t: 'low' }));
    else if (bot === 'random') set = s.cells.map((c, i) => { const o = options(s, i); if (!o[0]) return null; const ks = ['low', 'move', 'strike'].filter(k => o.some(x => x.t === k)), k = ks[r(ks.length)], l = o.filter(x => x.t === k); return l[r(l.length)]; });
    else {
      const l = bot === 'greedy' ? look(s, 1, 3) : look(s, LOOK.depth, LOOK.width); set = l[0].set;
      if (s.plays.indexOf('COLD') >= 0 && l[0].v < -3) { const c = S.clone(s); c.log = null; S.play(c, 'COLD'); const l2 = look(c, 1, 1), l1 = look(s, 1, 1); if (l2[0].v - l1[0].v > 4) { S.play(s, 'COLD'); st.plays.push('COLD'); set = l2[0].set; } }
      st.turnsN++; const alt = l.find(x => x.k !== l[0].k); if (alt && l[0].v - alt.v <= 3) st.close++;
    }
    SEQ.forEach(i => { const o = set[i]; if (!o) return; if (give(s, o)) st.low++; else if (o.t === 'strike') { did = true; st.strikes[s.cells[o.i].cls[0]]++; st[o.loud ? 'loud' : 'quiet']++; st.flow.push(['s', L.LEAVES[o.loud ? 'loud' : 'quiet']]); } else { st[o.t]++; if (o.t === 'move') did = true; } });
    if (bot !== 'low' && bot !== 'random') { const p = tryPlays(s); if (p) { if (p.p === 'WIPE') st.flow.push(['b', Math.min(L.WIPE, s.burnt[p.a[0]].ev)]); S.play(s, p.p, p.a[0], p.a[1]); st.plays.push(p.p); did = true; } }
    const m0 = s.squads.map(q => [q.id, S.field(s, s.site, 0).dist[q.n]]); if (trace) trace(s, set); const rec = S.endTurn(s); let led = 0;
    s.squads.forEach(q => { const b = m0.find(x => x[0] === q.id); if (!b) return; if (q.mode === 'chase') { led++; if (S.field(s, s.site, 0).dist[q.n] > b[1]) st.away++; } if (q.mode === 'search') st.search++; }); st.led += led;
    rec.forEach(x => { if (x.k === 'burn') st.flow.push(['b', L.BURN]); else if (x.k === 'scene') st.flow.push(['s', x.ev]); else if (x.k === 'caught') st.flow.push(['r', x.ev]); });
    if (!did && !led) { st.idle++; idleRun++; st.longIdle = Math.max(st.longIdle, idleRun); } else idleRun = 0;
  }
  const res = s.result || { kind: 'endless', left: S.total(s), turns: s.turn, caught: 0 }; st.size = s.size; st.want = s.want;
  st.left = res.left; st.burned = Math.max(0, 100 * (1 - res.left / s.size.reduce((a, b) => a + b, 0))); st.clean = res.kind === 'clean'; st.endless = res.kind === 'endless'; st.turns = res.turns; st.caught = res.caught - (without !== undefined ? 1 : 0); st.files = s.left.filter(x => x > 0).length;
  st.cost = s.left.reduce((a, x, f) => a + (x > 0 ? costOf(f, s.want) : 0), 0); return st;
}

// ---- the file order, replayed: the order never changes what the corp does, so every fixed order can be tried on the same raid ----
const PERMS = (function p(a) { return a.length < 2 ? [a] : [].concat.apply([], a.map((x, i) => p(a.slice(0, i).concat(a.slice(i + 1))).map(r => [x].concat(r)))); })([0, 1, 2, 3, 4]);
function fixedCost(st, order) {
  const left = st.size.slice(), cur = () => { for (const f of order) if (left[f] > 0) return f; return order[0]; };
  st.flow.forEach(x => { if (x[0] === 's') left[cur()] += x[1]; else if (x[0] === 'r') left[0] += x[1]; else { let n = x[1]; for (const f of order) { const k = Math.min(n, left[f]); left[f] -= k; n -= k; } } });
  return left.reduce((a, v, f) => a + (v > 0 ? costOf(f, st.want) : 0), 0);
}

// ---- the bench ----
const mean = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0, pct = x => Math.round(100 * x) + '%';
function report(rows, bots, say) {
  const by = b => rows.filter(r => r.bot === b), B = {};
  say('bot      burned  clean  left  files  turns  caught  quiet/loud  led/away  search  moves  tricks');
  bots.forEach(b => { const l = by(b); B[b] = { burned: mean(l.map(r => r.burned)), clean: mean(l.map(r => +r.clean)) }; const av = k => mean(l.map(r => r[k])).toFixed(1); say(b.padEnd(8) + pct(B[b].burned / 100).padStart(6) + pct(B[b].clean).padStart(7) + av('left').padStart(6) + av('files').padStart(7) + av('turns').padStart(7) + av('caught').padStart(8) + (av('quiet') + '/' + av('loud')).padStart(12) + (av('led') + '/' + av('away')).padStart(10) + av('search').padStart(8) + av('move').padStart(7) + av('tricks').padStart(8) + (l.some(r => r.endless) ? '  ENDLESS ' + l.filter(r => r.endless).length : '')); });
  S.MAP_ORDER.forEach(m => say(m.padEnd(9) + bots.map(b => b + ' ' + pct(mean(by(b).filter(r => r.map === m).map(r => +r.clean)))).join('  ')));
  const chk = (ok, t) => say((ok ? 'MET    ' : 'MISSED ') + t), K = B.look, gap = b => Math.round(100 * (B[b].clean - K.clean)), lk = by('look');
  if (!K) return;
  const away = mean(lk.map(r => +(r.away > 0)));
  if (B.nohunt) chk(gap('nohunt') >= 15 && away >= 0.5, '1 hunt off raises clean by 15+: ' + gap('nohunt') + ' points' + (B.nochase ? ' (only chases off ' + gap('nochase') + ')' : '') + (B.nosearch ? ' (only searches off ' + gap('nosearch') + ')' : '') + '; squads led away in ' + pct(away) + ' of raids');
  const idle = mean(lk.map(r => r.idle / r.turns)), tn = lk.map(r => r.turns).sort((a, b) => a - b);
  chk(mean(tn) >= 12 && mean(tn) <= 16 && idle < 0.2, '2 raids take 12-16 turns, under 20% empty: ' + mean(tn).toFixed(1) + ' turns (' + tn[Math.floor(tn.length * 0.1)] + '-' + tn[Math.floor(tn.length * 0.9)] + '), ' + pct(idle) + ' empty, longest empty run ' + Math.max.apply(null, lk.map(r => r.longIdle)));
  if (B.low && B.greedy) chk(B.low.burned >= 45 && B.low.burned <= 55 && K.clean >= 0.5 && K.clean <= 0.7 && gap('greedy') <= -20, '3 maze alone burns 45-55%: ' + B.low.burned.toFixed(0) + '; look-ahead clean 50-70%: ' + pct(K.clean) + '; greedy 20+ behind: ' + gap('greedy'));
  if (B.noG) { const d = ['noG', 'noS', 'noH', 'noF'].map(b => -gap(b)); chk(d.every(x => x >= 10 && x <= 35), '4 removing one cell costs 10-35 points: Gunner ' + d[0] + ', Sapper ' + d[1] + ', Hacker ' + d[2] + ', Fixer ' + d[3]); }
  { const un = rows.filter(r => !r.clean && !r.endless && ['low', 'greedy', 'look'].indexOf(r.bot) >= 0), T = un.map(r => PERMS.map(p => fixedCost(r, p))), avg = PERMS.map((p, k) => mean(T.map(t => t[k]))), b = avg.indexOf(Math.min.apply(null, avg)), differs = mean(T.map(t => +(Math.min.apply(null, t) < t[b]))), mine = mean(un.map(r => r.cost));
    chk(differs >= 0.4 && mine < avg[b], '5 the best file order differs between deals: the best fixed order (' + PERMS[b].map(f => S.FILES[f].key[0] + S.FILES[f].key[1]).join(' ') + ') is wrong in ' + pct(differs) + ' of ' + un.length + ' unfinished raids; penalty chosen ' + mine.toFixed(2) + ', best fixed ' + avg[b].toFixed(2) + ', as listed ' + avg[0].toFixed(2)); }
  if (B.allsix) chk(gap('allsix') <= -8, '6 held-back tricks are worth 8+ points: ' + -gap('allsix'));
  const cl = mean(lk.map(r => r.close / r.turnsN)); chk(cl >= 0.6, '7 the two best turns are close (3 evidence) but different in kind on 60%+ of turns: ' + pct(cl));
  if (B.random && B.low) say('       random burns ' + B.random.burned.toFixed(0) + '%, the maze alone ' + B.low.burned.toFixed(0) + '%');
  say('       strikes a raid: ' + ['G', 'S', 'H', 'F'].map(k => k + ' ' + mean(lk.map(r => r.strikes[k])).toFixed(1)).join(', ') + '; plays used: ' + S.PLAY_ORDER.map(p => p + ' ' + lk.filter(r => r.plays.indexOf(p) >= 0).length + '/' + lk.filter(r => dealPicks(r.seed).indexOf(p) >= 0).length).join(', '));
}
function main() {
  const A = process.argv.slice(2), arg = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; }, bots = arg('bots', ALL.join(',')).split(','), deals = +arg('deals', 60), from = +arg('from', 1), jobs = Math.min(3, +arg('jobs', 3)), set = arg('set', '');
  if (set) { const o = JSON.parse(set), into = { V, TRICK, FILE, LOOK }; Object.keys(o).forEach(k => { if (into[k]) Object.assign(into[k], o[k]); else if (!(k in L)) throw new Error('no lever ' + k); else L[k] = typeof o[k] === 'object' && !Array.isArray(o[k]) ? Object.assign(L[k], o[k]) : o[k]; }); }
  const list = []; for (let d = from - 1; d < from - 1 + deals; d++) bots.forEach(b => list.push([b, 1 + Math.floor(d / 3), S.MAP_ORDER[d % 3]]));
  if (process.send) { const k = +arg('part', 0); list.forEach((x, i) => { if (i % jobs === k) process.send(raid(x[0], x[1], x[2])); }); process.disconnect(); return; }
  const t0 = Date.now(), rows = []; let open = jobs;
  for (let k = 0; k < jobs; k++) { const c = require('child_process').fork(__filename, A.concat(['--part', k, '--jobs', jobs])); c.on('message', r => rows.push(r)); c.on('exit', code => { if (code) { console.log('a worker failed'); process.exitCode = 1; } if (!--open) { report(rows, bots, t => console.log(t)); console.log(rows.length + ' raids in ' + Math.round((Date.now() - t0) / 1000) + ' s'); } }); }
}
module.exports = { planMaze, raid, dealPicks, look, bestFile, tryTrick, tryPlays, give, setup, SEQ, LOOK };
if (require.main === module) main();
