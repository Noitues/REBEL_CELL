// Bots and feel checks for Mock Q. Usage: node bal.js [--deals 60] [--jobs 4] [--bots low,random,greedy,look,quiet,loud] [--log file]
// Every bot plays the same deals on the same maze (the planner's), so the numbers compare play during the raid only.
'use strict';
const S = require('./sim.js'); const L = S.LEVERS;
const ALL = ['low', 'random', 'greedy', 'look', 'quiet', 'loud'];

// ---- the maze planner: hill climb on route lengths, which are facts the screen shows ----
/** Turns until each squad of the deal would reach the site, alone. */
function arrivals(s) { return s.due.map(d => d.at + S.routeDue(s, d).turns); }
function mazeScore(s) { const a = arrivals(s); return 10 * Math.min.apply(null, a) + a.reduce((x, y) => x + y, 0) / a.length; }
function planMaze(s) {
  const m = S.mapOf(s), where = { closure: m.edges.filter(e => !e.alley).map(e => e.i), light: m.nodes.map(n => n.id), address: m.nodes.map(n => n.id) }, slots = [];
  Object.keys(L.TRICKS).forEach(k => { for (let i = 0; i < L.TRICKS[k]; i++) slots.push({ k, at: -1 }); });
  let best = mazeScore(s), moved = true, pass = 0;
  while (moved && pass++ < 4) {
    moved = false;
    for (const sl of slots) {
      const was = sl.at; if (was >= 0) S.untrick(s, sl.k, was);
      let bw = was, bs = was >= 0 ? best : -1;
      for (const w of where[sl.k]) { if (S.trick(s, sl.k, w)) continue; const v = mazeScore(s); if (v > bs + 1e-9) { bs = v; bw = w; } S.untrick(s, sl.k, w); }
      if (bw >= 0) S.trick(s, sl.k, bw); if (bw !== was) moved = true; sl.at = bw; best = bs;
    }
  }
  return best;
}

const memo = new Map();
/** A squad's walk to the site, remembered: the same streets, tricks and squad state always give the same walk. */
function walked(s, q, wait, sig) {
  if (q.kind === 'ANALYST' && s.scenes.length) return S.walk(s, q, wait);
  const k = sig + (q.kind === 'TRUCK' ? 'T' : 'w') + q.n + '.' + q.stop + '.' + q.call + '.' + q.lit + '.' + q.seenA + '.' + wait; let w = memo.get(k);
  if (!w) { w = S.walk(s, q, wait); if (memo.size > 200000) memo.clear(); memo.set(k, w); } return w;
}
const sigOf = s => s.map + s.site + '/' + s.close + '/' + s.lights + '/' + s.addr + '/' + s.fires.map(f => f.e + (f.fire ? 'f' : 'b') + f.t) + '/';

// ---- how good a position is: the evidence left if nobody touches the squads again ----
const V = { wary: 0.5, led: 0.3 }; // a trick a squad still falls for, and a turn it would still chase, are worth keeping
function value(s) {
  if (s.phase === 'done') return s.result.kind === 'clean' ? 2 : -1.6 * s.result.left - 1;
  let worst = 0, sum = 0, sur = 0, near = 0; const m = S.mapOf(s), paths = [], sig = sigOf(s);
  const one = (q, wait) => { const w = walked(s, q, wait, sig), d = Math.max(0, s.ev + w.ev - L.BURN * w.turns); sum += d; if (d > worst) worst = d; if (!d) sur += Math.min(3, w.turns - s.ev / L.BURN); if (!wait) paths.push(w.path); };
  for (const q of s.squads) { one(q, 0); near += V.wary * ((q.wary & 1) + (q.wary >> 1 & 1) + (q.wary >> 2 & 1)) + V.led * Math.min(q.led, L.PATIENCE); }
  for (const d of s.due) one(S.freshSquad(d), d.at - s.turn);
  for (const c of s.cells) { if (c.out) { near += 8; continue; } let b = 9; for (const p of paths) for (let k = 0; k < 4 && k < p.length; k++) { const h = m.hop[c.n][p[k]]; if (h < b) b = h; } near += 0.25 * Math.max(0, b - 1); }
  return -worst - 0.12 * sum + 0.05 * sur - near;
}
/** Plays a set of orders on a copy and the corp's turn after it. */
function after(s, set) { const c = S.clone(s); c.log = null; for (const o of set) if (o) give(c, o); S.endTurn(c); return c; }
/** Gives one order; one that an earlier order this turn made impossible becomes LIE LOW. */
function give(s, o) { const e = o.t === 'move' ? S.doMove(s, o.i, o.n) : o.t === 'low' ? S.doLow(s, o.i) : S.doStrike(s, o.i, o.at, o.loud, o.fade, o.to); if (e) S.doLow(s, o.i); return e; }

// ---- orders to think about ----
function options(s, i, opt) {
  const c = s.cells[i], out = [{ i, t: 'low' }]; if (c.out) return [null];
  S.movesOf(s, i).forEach(n => out.push({ i, t: 'move', n }));
  const route = {}; if (c.cls === 'SAPPER') s.squads.forEach(q => { if (q.kind === 'TRUCK') return; const p = S.routeOf(s, q).path; for (let k = 0; k + 1 < p.length && k < 5; k++) route[Math.min(p[k], p[k + 1]) + '_' + Math.max(p[k], p[k + 1])] = 1; });
  [false, true].forEach(loud => {
    if (opt.only === 'quiet' && loud || opt.only === 'loud' && !loud) return;
    S.targets(s, i, loud).forEach(at => {
      let tos = [undefined];
      if (c.cls === 'SAPPER') { const e = S.mapOf(s).edges[at]; if (!route[Math.min(e.a, e.b) + '_' + Math.max(e.a, e.b)]) return; }
      if (c.cls === 'GUNNER') { const q0 = S.squad(s, at); if (q0.stop || q0.steady || loud && s.squads.some(q => q.n === q0.n && q.id < q0.id && !q.stop && !q.steady)) return; }
      if (c.cls === 'HACKER') { const z = loud ? S.zone(S.mapOf(s), at) : [at]; if (!s.squads.some(q => z.indexOf(q.n) >= 0 && !q.stop && !q.steady)) return; }
      if (c.cls === 'FIXER') { const q = S.squad(s, at), q2 = Object.assign({}, q); tos = S.callSpots(s, q, loud).map(n => { q2.call = n; return { n, v: S.walk(s, q2, 0).turns }; }).sort((a, b) => b.v - a.v || a.n - b.n).slice(0, 2).map(x => x.n); }
      tos.forEach(to => S.fadesOf(s, i).forEach(fade => out.push({ i, t: 'strike', at, loud, fade, to })));
    });
  });
  return out;
}
/** What kind of turn a set of orders is: which cells strike, how loud, and whom the corp will chase. */
function kindOf(s, set, c) { const a = set.filter(o => o && o.t === 'strike').map(o => s.cells[o.i].cls[0] + (o.loud ? 'L' : 'q')); const led = c.squads.filter((q, k) => q.mode === 'chase' && s.squads.some(p => p.id === q.id)).length; return a.join('') + (led ? '+lead' : ''); }
/** The best order sets this turn, best first, at most one of each kind: climbs one cell at a time. */
function bestSets(s, opt, keep) {
  const opts = s.cells.map((c, i) => options(s, i, opt)), found = new Map();
  let set = opts.map(o => o[0]); const rate = st => { const c = after(s, st), v = value(c), k = kindOf(s, st, c), f = found.get(k); if (!f || v > f.v) found.set(k, { v, k, set: st.slice(), c }); return v; };
  let best = rate(set);
  for (let pass = 0; pass < (opt.passes || 2); pass++) { let moved = false; for (let i = 0; i < 4; i++) { let bo = set[i]; for (const o of opts[i]) { const st = set.slice(); st[i] = o; const v = rate(st); if (v > best + 1e-9) { best = v; bo = o; moved = true; } } set[i] = bo; } if (!moved) break; }
  return Array.from(found.values()).sort((a, b) => b.v - a.v || (a.k < b.k ? -1 : 1)).slice(0, keep);
}
/** Looks `depth` turns ahead with a narrowing beam; returns the order sets with what they lead to, best first. */
function look(s, opt, depth, width) {
  const l = bestSets(s, opt, width);
  if (depth > 1) l.forEach(x => { if (x.c.phase === 'raid') x.v = look(x.c, opt, depth - 1, Math.max(1, width >> 1))[0].v; });
  return l.sort((a, b) => b.v - a.v || (a.k < b.k ? -1 : 1));
}

// ---- plays: used when they save about a turn right now, for less late in the raid ----
function playOptions(s, p) {
  const m = S.mapOf(s), st = m.nodes.filter(n => !n.yard && S.live(m, n.id)).map(n => [n.id]);
  if (p === 'SWAP') return [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]]; if (p === 'DECOY') return st; if (p === 'WIPE') return s.scenes.map((x, i) => [i]);
  if (p === 'CLOSE') { const o = {}; s.squads.forEach(q => { if (q.kind !== 'TRUCK') { const pa = S.routeOf(s, q).path; for (let k = 0; k + 1 < pa.length; k++) { const e = m.adj[pa[k]].find(a => a.to === pa[k + 1]); if (e) o[e.e] = 1; } } }); return Object.keys(o).map(x => [+x]); }
  if (p === 'RUN') { const o = []; s.cells.forEach((c, i) => { if (!c.out && c.hot) m.nodes.forEach(n => { if (m.hop[c.n][n.id] <= L.RUN && n.id !== c.n) o.push([i, n.id]); }); }); return o; }
  if (p === 'FRESH') return s.squads.filter(q => q.wary).map(q => [q.n]); return [[]];
}
function tryPlays(s, set) {
  const c0 = S.clone(s); c0.log = null; set.forEach(o => o && give(c0, o)); const e0 = S.clone(c0); e0.log = null; S.endTurn(e0); const v0 = value(e0), late = s.ev <= 36; let best = null;
  for (const p of s.plays) for (const a of playOptions(c0, p)) { const c = S.clone(c0); c.log = null; if (S.play(c, p, a[0], a[1])) continue; S.endTurn(c); const g = value(c) - v0; if (g > (late ? 1.5 : 4) && (!best || g > best.g)) best = { g, p, a }; }
  return best;
}

// ---- one raid ----
const LOOK = { depth: 3, width: 4 };
function rng(seed) { let x = (seed * 2654435761 + 99) >>> 0; return n => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return Math.floor(x / 4294967296 * n); }; }
/** The three plays a deal gets: every play turns up equally often. */
function dealPicks(seed) { const P = S.PLAY_ORDER; return [P[seed % 8], P[(seed * 3 + 1) % 8], P[(seed * 5 + 3) % 8]].filter((x, i, a) => a.indexOf(x) === i).concat(P).filter((x, i, a) => a.indexOf(x) === i).slice(0, L.PICKS); }
function setup(seed, map) { const s = S.newRaid(seed, map); planMaze(s); dealPicks(seed).forEach(p => S.pick(s, p)); S.start(s); return s; }
function raid(bot, seed, map, trace) {
  const s = setup(seed, map), r = rng(seed), st = { bot, seed, map, strikes: { G: 0, S: 0, H: 0, F: 0 }, quiet: 0, loud: 0, led: 0, low: 0, move: 0, plays: [], close: 0, turnsN: 0, multi: 0, idle: 0, longIdle: 0 }; let idleRun = 0;
  while (s.phase === 'raid' && s.turn < 90) {
    let set = [];
    if (bot === 'low') set = [0, 1, 2, 3].map(i => ({ i, t: 'low' }));
    else if (bot === 'random') set = s.cells.map((c, i) => { const o = options(s, i, {}); if (!o[0]) return null; const ks = ['low', 'move', 'strike'].filter(k => o.some(x => x.t === k)), k = ks[r(ks.length)], l = o.filter(x => x.t === k); return l[r(l.length)]; });
    else {
      const opt = { only: bot === 'quiet' || bot === 'loud' ? bot : null }, l = bot === 'greedy' ? look(s, opt, 1, 3) : look(s, opt, LOOK.depth, LOOK.width); set = l[0].set;
      if (s.plays.indexOf('COLD') >= 0 && l[0].v < -3) { const c = S.clone(s); c.log = null; S.play(c, 'COLD'); const l2 = look(c, opt, 1, 1), l1 = look(s, opt, 1, 1); if (l2[0].v - l1[0].v > 4) { S.play(s, 'COLD'); st.plays.push('COLD'); set = l2[0].set; } }
      if (bot === 'look') { st.turnsN++; const alt = l.find(x => x.k !== l[0].k); if (alt && l[0].v - alt.v <= 3) st.close++; }
    }
    set.forEach(o => { if (!o) return; if (give(s, o)) st.low++; else if (o.t === 'strike') { st.strikes[s.cells[o.i].cls[0]]++; st[o.loud ? 'loud' : 'quiet']++; } else st[o.t]++; });
    const struck = set.some(o => o && o.t === 'strike'); if (bot !== 'low' && bot !== 'random') { const p = tryPlays(S.clone(Object.assign({}, s)), []); if (p) { S.play(s, p.p, p.a[0], p.a[1]); st.plays.push(p.p); } }
    const ids = s.squads.map(q => q.id); if (trace) trace(s, set); S.endTurn(s); const led = s.squads.filter(q => ids.indexOf(q.id) >= 0 && q.mode === 'chase').length; st.led += led;
    if (!struck && !led) { st.idle++; idleRun++; st.longIdle = Math.max(st.longIdle, idleRun); } else idleRun = 0;
  }
  if (!s.result) s.result = { kind: 'endless', left: s.ev, burned: Math.max(0, 100 - s.ev), turns: s.turn, caught: 0 };
  st.left = s.result.left; st.burned = s.result.burned; st.clean = s.result.kind === 'clean'; st.turns = s.result.turns; st.caught = s.result.caught; return st;
}

// ---- the bench ----
const mean = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0, pct = x => Math.round(100 * x) + '%';
function report(rows, bots, say) {
  const by = b => rows.filter(r => r.bot === b), B = {};
  say('bot      burned  clean  left turns  caught  strikes quiet/loud  led  moves  low');
  bots.forEach(b => { const l = by(b); B[b] = { burned: mean(l.map(r => r.burned)), clean: mean(l.map(r => +r.clean)) }; const av = k => mean(l.map(r => r[k])).toFixed(1); say(b.padEnd(8) + pct(B[b].burned / 100).padStart(6) + pct(B[b].clean).padStart(7) + av('left').padStart(6) + av('turns').padStart(6) + av('caught').padStart(7) + (av('quiet') + '/' + av('loud')).padStart(14) + av('led').padStart(10) + av('move').padStart(6) + av('low').padStart(6)); });
  S.MAP_ORDER.forEach(m => say(m.padEnd(9) + bots.map(b => { const l = by(b).filter(r => r.map === m); return b + ' ' + Math.round(mean(l.map(r => r.burned))) + ' (' + pct(mean(l.map(r => +r.clean))) + ')'; }).join('  ')));
  const chk = (ok, t) => say((ok ? 'MET    ' : 'MISSED ') + t);
  if (B.low) chk(B.low.burned >= 45 && B.low.burned <= 55, 'the maze alone burns 45-55%: ' + B.low.burned.toFixed(1));
  if (B.greedy) chk(B.greedy.burned >= 62 && B.greedy.burned <= 78, 'one-step greedy about 70%: ' + B.greedy.burned.toFixed(1));
  if (B.look) chk(B.look.clean >= 0.5 && B.look.clean <= 0.7, 'look-ahead ends clean in 50-70%: ' + pct(B.look.clean));
  if (B.random && B.low) chk(B.random.burned < B.low.burned, 'random does worse than lying low: ' + B.random.burned.toFixed(1) + ' vs ' + B.low.burned.toFixed(1));
  ['quiet', 'loud'].forEach(k => { if (B[k] && B.look) chk(B.look.burned - B[k].burned >= 10 || B.look.clean - B[k].clean >= 0.1, k + ' only is worse by 10+: evidence ' + (B.look.burned - B[k].burned).toFixed(1) + ', clean ' + Math.round(100 * (B.look.clean - B[k].clean)) + ' points'); });
  if (B.look) {
    const g = by('look').filter(r => r.left < 25), sh = f => mean(g.map(r => +f(r))), u = { gunner: sh(r => r.strikes.G > 0), sapper: sh(r => r.strikes.S > 0), hacker: sh(r => r.strikes.H > 0), fixer: sh(r => r.strikes.F > 0), 'leading': sh(r => r.led > 1), quiet: sh(r => r.quiet > 0), loud: sh(r => r.loud > 0) };
    chk(Object.keys(u).every(k => u[k] >= 0.5), 'all used in half of good raids (' + g.length + '): ' + Object.keys(u).map(k => k + ' ' + pct(u[k])).join(', '));
    say('       strikes a good raid: ' + ['G', 'S', 'H', 'F'].map(k => k + ' ' + mean(g.map(r => r.strikes[k])).toFixed(1)).join(', ') + '; squad-turns led ' + mean(g.map(r => r.led)).toFixed(1) + '; turns with no strike and no chase ' + mean(g.map(r => r.idle)).toFixed(1) + ', longest run ' + mean(g.map(r => r.longIdle)).toFixed(1));
    const l = by('look'); chk(mean(l.map(r => r.close / r.turnsN)) >= 0.5, 'two best sets close (3 evidence) but different in kind: ' + pct(mean(l.map(r => r.close / r.turnsN))) + ' of turns');
    say('       plays used: ' + S.PLAY_ORDER.map(p => p + ' ' + l.filter(r => r.plays.indexOf(p) >= 0).length + '/' + l.filter(r => dealPicks(r.seed).indexOf(p) >= 0).length).join(', '));
  }
}
function main() {
  const A = process.argv.slice(2), arg = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; }, bots = arg('bots', ALL.join(',')).split(','), deals = +arg('deals', 60), jobs = Math.min(4, +arg('jobs', 4)), set = arg('set', '');
  if (set) { const o = JSON.parse(set); Object.keys(o).forEach(k => { L[k] = typeof o[k] === 'object' && !Array.isArray(o[k]) ? Object.assign(L[k], o[k]) : o[k]; }); }
  const list = []; for (let d = 0; d < deals; d++) bots.forEach(b => list.push([b, 1 + Math.floor(d / 3), S.MAP_ORDER[d % 3]]));
  if (process.send) { const k = +arg('part', 0); list.forEach((x, i) => { if (i % jobs === k) process.send(raid(x[0], x[1], x[2])); }); process.disconnect(); return; }
  const t0 = Date.now(), rows = []; let open = jobs;
  for (let k = 0; k < jobs; k++) { const c = require('child_process').fork(__filename, A.concat(['--part', k, '--jobs', jobs])); c.on('message', r => rows.push(r)); c.on('exit', code => { if (code) { console.log('a worker failed'); process.exitCode = 1; } if (!--open) { report(rows, bots, t => console.log(t)); console.log(rows.length + ' raids in ' + Math.round((Date.now() - t0) / 1000) + ' s'); } }); }
}
module.exports = { planMaze, arrivals, value, options, look, bestSets, raid, setup, give, dealPicks, tryPlays };
if (require.main === module) main();
