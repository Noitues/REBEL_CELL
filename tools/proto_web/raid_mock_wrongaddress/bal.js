// Bots and feel checks for Mock R. Usage: node bal.js [--deals 60] [--from 1] [--jobs 3] [--bots look,keep,free,...|core|picks|crew|all] [--look depth,width] [--set JSON] [--detail bot]
'use strict';
const S = require('./sim.js'), L = S.LEVERS;
// look: free to do anything, knows the case. keep: the same, but never takes back what it told. free: the same search, free to take back, blind to the case.
// fixed: one frame, one story, no changes. near / away / rival: look with a fixed frame pick. nodress ..: look without one crew move.
const SETS = { core: ['look', 'keep', 'free', 'fixed', 'greedy', 'truth', 'random'], picks: ['near', 'away', 'rival'], crew: ['nodress', 'noplant', 'nojam', 'nohold'] };
SETS.all = SETS.core.concat(SETS.picks, SETS.crew);
const OPT = { look: {}, keep: { keep: 1 }, free: { free: 1 }, fixed: { keep: 1, fixed: 1 }, greedy: { glance: 1 }, near: { pick: 'near' }, away: { pick: 'away' }, rival: { pick: 'rival' }, nodress: { no: 'dress' }, noplant: { no: 'plant' }, nojam: { no: 'jam' }, nohold: { no: 'hold' } };
const LOOK = { depth: 3, width: 5 };
const NV = S.TRAITS.map(t => t.vals.length), range = n => [...Array(n).keys()];

// ---- what a bot may know: only what the screen shows ----
/** A copy without the complications not announced yet. */
function seen(s) { const c = S.clone(s); c.log = null; c.events = c.events.filter(e => e.done || e.at - s.turn <= L.WARN); return c; }

// ---- how good a position is: play it on with simple habits and see how it ends ----
/** Keeps your building off the list and as many others as possible on it; `keep`: never takes an answer back. */
function cover(s, keep) {
  const t = s.ask, tr = S.truth(s, t); if (S.known(s, t)) return tr; if (keep && s.says[t] >= 0) return s.says[t];
  let best = tr, bx = -1e9; const m = S.listed(s, t);
  for (let v = 0; v < NV[t]; v++) { const k = m & s.m[t * 3 + v], home = k >> s.home & 1, n = S.bits(k) - home, x = (n ? Math.min(n, 7) : -3) - 3 * home - S.price(s, v).ev / 3; if (x > bx) { bx = x; best = v; } }
  return best;
}
/** Points every answer at the frame; without one it keeps its cover. */
function story(s) { return s.frame < 0 || S.known(s, s.ask) ? cover(s, true) : s.says[s.ask] >= 0 && s.says[s.ask] !== s.tr[s.frame][s.ask] && s.marks[s.ask] + 1 >= L.MARKS ? s.says[s.ask] : s.tr[s.frame][s.ask]; }
const HABITS = { truth: s => S.truth(s, s.ask), flip: s => cover(s, false), cover: s => cover(s, true), story };
/** The habit's crew move: jam a team about to reach your building (or the frame), else plant under the weakest lead. */
function helper(s, plan, no) {
  const n = S.net(s); if (no !== 'jam') for (const q of s.teams) if (q.target >= 0 && (q.target === s.home || plan && q.target === s.frame) && !q.jammed && !q.stop && !S.there(q) && n.dist[q.target][q.n] <= L.SPEED) return { type: 'jam', loud: true, team: q.id };
  if (plan && no !== 'plant') for (const t of S.doubt(s)) if (S.fitsFrame(s, t) && !S.backed(s, t)) return { type: 'plant', loud: false, t };
  return null;
}
function playOn(s, habit, no) {
  const c = S.clone(s); let g = 0; c.log = null;
  while (c.phase === 'raid' && g++ < 40) { if (habit !== 'truth' && !c.crew) { const m = helper(c, habit === 'story', no); if (m) S.crew(c, m, true); } if (c.ask >= 0) c.ans = HABITS[habit](c); S.endTurn(c); }
  return c.phase === 'raid' ? -c.ev : worth(c) - (c.result.kind === 'found' ? 0 : 2);
}
/** What an ending is worth: evidence left counts against it; a framed friend costs a little. */
function worth(s) { const r = s.result; return r.kind === 'found' ? -r.left - 2 : r.kind === 'framed' && s.kind[s.frame] === 'friend' ? 0 : 8; }
function value(s, opt) {
  if (s.phase === 'done') return worth(s); if (opt.glance) return playOn(s, 'truth');
  const l = (opt.fixed ? ['story'] : opt.free ? ['truth', 'flip', 'cover'] : opt.keep ? ['cover', 'story'] : ['flip', 'cover', 'story']).map(h => playOn(s, h, opt.no)); return 0.75 * Math.max(...l) + 0.25 * l.reduce((a, b) => a + b, 0) / l.length;
}

// ---- the choices of a turn: an answer, and a crew move or a new frame ----
function crewMoves(s, opt) {
  const o = [null], n = S.net(s), add = m => { if (m.type !== opt.no && !S.whyNot(s, m)) o.push(m); }, both = [false, true];
  s.teams.forEach(q => { if (q.target >= 0) both.forEach(loud => add({ type: 'jam', loud, team: q.id })); });
  S.doubt(s).forEach(t => both.forEach(loud => { if (!loud || s.sup[t] + 1 < L.BACK) add({ type: 'plant', loud, t }); }));
  add({ type: 'hold', loud: false }); for (let t = 0; t < 6; t++) add({ type: 'hold', loud: true, t });
  // dress the frame into the story, or toward your own look where nothing was heard
  if (s.frame >= 0) { const f = s.tr[s.frame], off = range(6).filter(t => S.TRAITS[t].dress && s.says[t] >= 0 && f[t] !== s.says[t] && !S.backed(s, t)).map(t => [t, s.says[t]]), own = range(6).filter(t => s.says[t] < 0 && f[t] !== S.truth(s, t)).map(t => [t, S.truth(s, t)]); off.concat(own).forEach(c => add({ type: 'dress', loud: false, b: s.frame, ch: [c] })); if (off.length > 1) add({ type: 'dress', loud: true, b: s.frame, ch: off.slice(0, 2) }); }
  // dress another building onto the list for each answer: the ones farthest from the teams
  const did = {}, vs = s.ask < 0 ? [-1] : range(NV[s.ask]);
  vs.forEach(v => { const c = []; s.tr.forEach((x, b) => { if (b === s.home || b === s.frame || s.off >> b & 1) return; const ch = []; for (let t = 0; t < 6; t++) { const w = t === s.ask ? v : s.says[t]; if (w >= 0 && x[t] !== w) ch.push([t, w]); } if (!ch.length || ch.length > 2 || ch.some(y => !S.TRAITS[y[0]].dress)) return; c.push({ b, ch, x: (ch.length === 1 ? 8 : 0) + Math.min(...s.teams.map(q => n.dist[b][q.n])) + (s.kind[b] === 'rival' ? 6 : s.kind[b] === 'friend' ? -8 : 0) }); }); c.sort((a, b) => b.x - a.x || a.b - b.b).slice(0, 3).forEach(y => { const k = y.b + ':' + y.ch; if (!did[k]) { did[k] = 1; add({ type: 'dress', loud: y.ch.length === 2, b: y.b, ch: y.ch }); } }); });
  if (!s.moved && !opt.fixed && !opt.free && !opt.pick) carry(s).slice(0, 2).forEach(b => o.push({ type: 'move', b })); return o;
}
/** The buildings a new frame would carry the most support to. */
function carry(s) { const x = b => { let n = 0; for (let t = 0; t < 6; t++) if (s.says[t] >= 0) n += s.tr[b][t] === s.says[t] ? s.sup[t] : -2; return n; }; return range(S.NB).filter(b => !S.whyNotFrame(s, b)).sort((a, b) => x(b) - x(a) || a - b); }
function doMove(s, m, fast) { return m.type === 'move' ? S.frame(s, m.b, fast) : S.crew(s, m, fast); }
function answers(s, opt) { const t = s.ask; if (t < 0) return [null]; if (S.known(s, t)) return [S.truth(s, t)]; if (opt.fixed) return [opt.tale[t]]; if (opt.keep && s.says[t] >= 0) return [s.says[t]]; return range(NV[t]); }
function kindOf(s, m, v) { return (s.ask < 0 ? 'quiet day' : s.says[s.ask] >= 0 && s.says[s.ask] !== v ? 'change' : v === S.truth(s, s.ask) ? 'truth' : 'lie ' + v) + (m ? '+' + m.type : ''); }
/** Every answer with every crew move, rated one turn on; best first, at most one of each kind. */
function rated(s, opt) {
  const found = new Map();
  crewMoves(s, opt).forEach(m => {
    const c0 = S.clone(s); if (m) doMove(c0, m, true);
    answers(c0, opt).forEach(v => { const c = S.clone(c0); c.ans = v; const k = kindOf(c0, m, v); S.endTurn(c); const x = value(c, opt), f = found.get(k); if (!f || x > f.x) found.set(k, { x, k, m, v, c }); });
  });
  return Array.from(found.values()).sort((a, b) => b.x - a.x || (a.k < b.k ? -1 : 1));
}
/** Looks `depth` turns ahead with a narrowing beam. */
function look(s, opt, depth, width) { const l = rated(s, opt); if (depth > 1) { l.length = Math.min(l.length, width); l.forEach(o => { if (o.c.phase === 'raid') o.x = look(o.c, opt, depth - 1, Math.max(2, width >> 1))[0].x; }); } return l.sort((a, b) => b.x - a.x || (a.k < b.k ? -1 : 1)); }

// ---- the frame pick ----
function steps(s, b) { const n = S.net(s); return Math.min(...s.teams.map(q => n.dist[b][q.n])); }
/** A fixed habit, or the best of the 23: a glance at each, then a look ahead at the best six. */
function pickFrame(s, bot, opt) {
  const l = range(S.NB).filter(b => b !== s.home), like = b => S.apart(s.tr[b], s.tr[s.home]);
  if (bot === 'near') return l.sort((a, b) => like(a) - like(b) || a - b)[0]; if (bot === 'away') return l.sort((a, b) => steps(s, b) - steps(s, a) || a - b)[0]; if (bot === 'rival') return l.filter(b => s.kind[b] === 'rival').sort((a, b) => steps(s, b) - steps(s, a) || a - b)[0];
  const k = seen(s), at = b => { const c = S.clone(k); S.frame(c, b, true); return c; }, r = l.map(b => ({ b, x: playOn(at(b), 'story') + steps(s, b) / 10 })).sort((a, b) => b.x - a.x || a.b - b.b); if (opt.glance) return r[0].b;
  return r.slice(0, 6).map(o => { const o2 = opt.fixed ? { ...opt, tale: s.tr[o.b] } : opt; return { b: o.b, x: look(at(o.b), o2, 2, 4)[0].x }; }).sort((a, b) => b.x - a.x || a.b - b.b)[0].b;
}

// ---- one raid ----
function rng(seed) { let x = (seed * 2654435761 + 99) >>> 0; return n => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return Math.floor(x / 4294967296 * n); }; }
const COUNTS = ['truth', 'lie', 'same', 'change', 'dress', 'plant', 'jam', 'hold', 'move', 'loud'];
function raid(bot, seed, trace) {
  const s = S.newRaid(seed), r = rng(seed), opt = { ...(OPT[bot] || {}) }, st = { bot, seed, close: 0, n: 0, dull: 0, obvious: 0, toss: 0, broke: 0 }; COUNTS.forEach(k => { st[k] = 0; });
  S.frame(s, bot === 'random' ? (s.home + 1 + r(S.NB - 1)) % S.NB : pickFrame(s, bot, opt)); const f0 = s.frame; opt.tale = s.tr[f0].slice(); st.kind = s.kind[f0]; st.apart = S.apart(s.tr[f0], s.tr[s.home]); st.steps = steps(s, f0);
  while (s.phase === 'raid' && s.turn < 60) {
    const k = seen(s); let m = null, v = s.ask < 0 ? null : S.truth(s, s.ask), l = null;
    if (bot === 'random') { const ms = crewMoves(k, opt), ty = ['none', 'jam', 'dress', 'plant', 'hold'].filter(t => ms.some(x => (x ? x.type : 'none') === t)), t = ty[r(ty.length)], c = ms.filter(x => (x ? x.type : 'none') === t); m = c[r(c.length)]; }
    else if (bot !== 'truth') { l = bot === 'greedy' ? rated(k, opt) : look(k, opt, LOOK.depth, LOOK.width); m = l[0].m; v = l[0].v; }
    if (l) { st.n++; const near = l.filter(x => l[0].x - x.x <= 5); if (near.length > 1) st.close++; if (l.length < 2 || l[0].x - l[1].x > 15) st.obvious++; if (l.length < 2 || l[0].x - l[l.length - 1].x < 2) st.dull++; }
    if (trace) trace(s, m, v, l); if (m) { const e = doMove(s, m); if (e) throw Error(e); st[m.type]++; if (m.loud) st.loud++; }
    if (bot === 'random' && s.ask >= 0) v = S.known(s, s.ask) ? S.truth(s, s.ask) : r(NV[s.ask]);
    if (s.ask >= 0) { s.ans = v; const p = S.price(s, v); st[p.contra ? 'change' : p.same ? 'same' : v === S.truth(s, s.ask) ? 'truth' : 'lie']++; }
    const f = s.frame, t0 = s.log.length; S.endTurn(s); if (f >= 0 && s.frame < 0) st.broke++; st.toss += s.log.slice(t0).filter(x => /goes: "|throws out/.test(x.text)).length;
  }
  const z = s.result || { kind: 'endless', left: s.ev, turns: s.turn }; st.left = z.left; st.end = z.kind; st.turns = z.turns; st.clean = z.kind === 'burned' || z.kind === 'framed'; st.friend = z.kind === 'framed' && s.kind[s.frame] === 'friend'; return st;
}

// ---- the bench ----
const mean = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0, pct = x => Math.round(100 * x) + '%';
function report(rows, bots, say) {
  const by = b => rows.filter(r => r.bot === b), B = {};
  say('bot      clean burned framed  left turns (min-max) ' + COUNTS.map(k => k.padStart(6)).join('') + ' thrown broke');
  bots.forEach(b => { const l = by(b), av = k => mean(l.map(r => r[k])), t = l.map(r => r.turns), c = l.filter(r => r.clean); B[b] = { clean: 100 * av('clean'), framed: mean(c.map(r => +(r.end === 'framed'))), turns: av('turns') };
    say(b.padEnd(8) + pct(av('clean')).padStart(6) + pct(mean(l.map(r => +(r.end === 'burned')))).padStart(7) + pct(mean(l.map(r => +(r.end === 'framed')))).padStart(7) + av('left').toFixed(1).padStart(6) + av('turns').toFixed(1).padStart(6) + (' (' + Math.min(...t) + '-' + Math.max(...t) + ')').padEnd(10) + COUNTS.concat(['toss', 'broke']).map(k => av(k).toFixed(1).padStart(6)).join('')); });
  const chk = (ok, t) => say((ok ? 'MET    ' : 'MISSED ') + t), f = x => x.toFixed(0), has = (...a) => a.every(x => B[x]);
  if (has('keep', 'free')) chk(B.keep.clean - B.free.clean >= 15, '1 keeping the story beats changing it freely by 15+ clean points: ' + f(B.keep.clean) + ' vs ' + f(B.free.clean) + (has('look') ? ' (free to change AND sees the case: ' + f(B.look.clean) + ')' : ''));
  if (has('keep', 'free', 'fixed')) chk(B.fixed.clean < Math.min(B.keep.clean, B.free.clean), '1 never adapting is worse than both: ' + f(B.fixed.clean));
  if (has('look')) {
    const l = by('look'), per = k => mean(l.map(r => r[k] / r.n));
    chk(B.look.framed >= 0.3 && B.look.framed <= 0.7, '2 each way out is 30-70% of clean raids: the case ' + pct(B.look.framed) + ' (friend framed in ' + l.filter(r => r.friend).length + ')');
    chk(B.look.turns >= 12 && B.look.turns <= 16 && per('dull') < 0.15, '3 12-16 turns: ' + B.look.turns.toFixed(1) + ' (inside ' + pct(mean(l.map(r => +(r.turns >= 12 && r.turns <= 16)))) + '), nothing to decide in ' + pct(per('dull')));
    chk(B.look.clean >= 50 && B.look.clean <= 70 && (!has('greedy', 'truth', 'random') || B.look.clean - B.greedy.clean >= 20 && B.truth.clean <= 5 && B.random.clean <= 5), '4 look-ahead clean 50-70%: ' + f(B.look.clean) + (has('greedy', 'truth', 'random') ? ', greedy ' + f(B.greedy.clean) + ', truth ' + f(B.truth.clean) + ', random ' + f(B.random.clean) : ''));
    SETS.picks.forEach(b => { if (B[b]) chk(B.look.clean - B[b].clean >= 10, '5 choosing the frame beats always "' + b + '" by 10+: ' + f(B.look.clean - B[b].clean)); });
    SETS.crew.forEach(b => { if (B[b]) { const d = B.look.clean - B[b].clean; chk(d >= 5 && d <= 35, '6 ' + b + ' costs 5-35 points: ' + f(d)); } });
    chk(per('close') >= 0.45, '7 two close best choices of different kinds in 45%+ of turns: ' + pct(per('close')) + ' (one clearly best: ' + pct(per('obvious')) + ')');
    say('       frames picked: rival ' + l.filter(r => r.kind === 'rival').length + ', friend ' + l.filter(r => r.kind === 'friend').length + ' of ' + l.length + '; traits off yours ' + mean(l.map(r => r.apart)).toFixed(1) + '; steps from the teams ' + mean(l.map(r => r.steps)).toFixed(1));
  }
}
function main() {
  const A = process.argv.slice(2), arg = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; }, b = arg('bots', 'core'), bots = SETS[b] || b.split(','), deals = +arg('deals', 60), from = +arg('from', 1), jobs = Math.min(3, +arg('jobs', 3)), set = arg('set', ''), lk = arg('look', '');
  if (set) Object.assign(L, JSON.parse(set)); if (lk) { LOOK.depth = +lk.split(',')[0]; LOOK.width = +lk.split(',')[1]; } const list = []; for (let d = 0; d < deals; d++) bots.forEach(x => list.push([x, from + d]));
  if (process.send) { const k = +arg('part', 0); list.forEach((x, i) => { if (Math.floor(i / bots.length) % jobs === k) process.send(raid(x[0], x[1])); }); process.disconnect(); return; }
  const t0 = Date.now(), rows = [], det = arg('detail', ''); let open = jobs;
  for (let k = 0; k < jobs; k++) { const c = require('child_process').fork(__filename, A.concat(['--part', k, '--jobs', jobs])); c.on('message', r => rows.push(r)); c.on('exit', code => { if (code) { console.log('a worker failed'); process.exitCode = 1; } if (!--open) { report(rows, bots, t => console.log(t)); if (det) rows.filter(r => r.bot === det).sort((x, y) => x.seed - y.seed).forEach(r => console.log(r.seed + ': ' + r.end + (r.left ? ' ' + r.left + ' left' : '') + ', turn ' + r.turns + ', frame ' + (r.kind || 'plain') + ' ' + r.apart + ' off')); console.log(rows.length + ' raids in ' + Math.round((Date.now() - t0) / 1000) + ' s'); } }); }
}
module.exports = { seen, cover, playOn, value, crewMoves, rated, look, pickFrame, raid, LOOK, OPT };
if (require.main === module) main();
