// Bots and feel checks for Mock R. Usage: node bal.js [--deals 60] [--from 1] [--jobs 4] [--bots truth,lies,random,greedy,look,always,first,far,stay] [--look depth,width] [--set JSON] [--detail 1]
'use strict';
const S = require('./sim.js'), L = S.LEVERS;
const ALL = ['truth', 'lies', 'random', 'greedy', 'look', 'always', 'first', 'far', 'stay'];
const NVAL = S.TRAITS.map(t => t.vals.length);

// ---- what a bot may know: only what the screen shows ----
/** A copy with the leads beyond the shown ones put in trait order and the complications not announced yet left out. */
function seen(s) { const c = S.clone(s); c.log = null; const a = c.queue.slice(0, L.SHOWN), b = c.queue.slice(L.SHOWN).sort((x, y) => x.t - y.t); c.queue = a.concat(b); c.events = c.events.filter(e => e.done || e.at - s.turn <= L.WARN); return c; }

// ---- how good a position is: play it on with two simple habits and no crew, and see what evidence is left ----
/** The cover habit: the answer that keeps your building off the list and the most others on it. */
function cover(s) {
  const q = S.lead(s); if (!q) return null; const tr = S.truth(s, q.t); if (q.locked) return tr; let best = tr, bs = -1e9;
  for (let v = 0; v < NVAL[q.t]; v++) { let n = 0, home = false; for (const b of S.suspects(s)) if (s.b[b].tr[q.t] === v || s.dark && s.dark.t === q.t) { if (b === s.home) home = true; else if (s.b[b].kind !== 'friend') n++; } const x = (n ? Math.min(n, 7) : -3) - (home ? 3 : 0) - (v === tr ? 0 : 1); if (x > bs) { bs = x; best = v; } }
  return best;
}
function playOn(s, habit) { const c = S.clone(s); c.log = null; let g = 0; while (c.phase === 'raid' && g++ < 80) { c.ans = habit === 'cover' ? cover(c) : null; S.endTurn(c); } return c.phase === 'raid' ? -c.ev : c.result.kind === 'clean' ? 6 : -c.result.left; }
function value(s) { if (s.phase === 'done') return s.result.kind === 'clean' ? 8 : -s.result.left - 2; const a = playOn(s, 'truth'), b = playOn(s, 'cover'); return 0.75 * Math.max(a, b) + 0.25 * Math.min(a, b); }

/** Greedy's guess: what is left if it tells only the truth from here on, with no crew. */
function glance(s) { return s.phase === 'done' ? value(s) : playOn(s, 'truth'); }

// ---- the choices of a turn: an answer and a crew move ----
function crewMoves(s) {
  const o = [null], list = S.suspects(s);
  s.teams.forEach(q => [false, true].forEach(loud => o.push({ type: 'jam', loud, team: q.id })));
  if (list.length <= 8) list.forEach(b => { if (b === s.home) return; s.teams.forEach(q => { if (q.target !== b) o.push({ type: 'tip', loud: false, team: q.id, b }); }); o.push({ type: 'tip', loud: true, b }); });
  const q = S.lead(s), vs = q ? (q.locked ? [S.truth(s, q.t)] : [...Array(NVAL[q.t]).keys()]) : [-1], did = {};
  s.b.forEach(b => {
    if (b.off || b.id === s.home) return;
    vs.forEach(v => { const bad = s.leads.filter(l => b.tr[l.t] !== l.v).map(l => [l.t, l.v]); if (v >= 0 && b.tr[q.t] !== v) bad.push([q.t, v]); if (!bad.length || bad.length > 2 || bad.some(x => !S.TRAITS[x[0]].dress)) return; const k = b.id + ':' + bad; if (did[k]) return; did[k] = 1; o.push({ type: 'dress', loud: bad.length === 2, b: b.id, ch: bad }); });
  });
  [false, true].forEach(loud => o.push({ type: 'source', loud }));
  return o.filter(m => !m || !S.whyNot(s, m));
}
function kindOf(s, m, v) { const q = S.lead(s); return (!q ? 'quiet day' : v === null || v === S.truth(s, q.t) ? 'truth' : 'lie ' + v) + (m ? '+' + m.type : ''); }
/** Every answer with every crew move, rated one turn on; best first, at most one of each kind. */
function rated(s, opt) {
  const found = new Map();
  (opt.nocrew ? [null] : crewMoves(s)).forEach(m => {
    const c0 = S.clone(s); c0.log = null; if (m) { S.crew(c0, m); c0.undo = null; } const q = S.lead(c0), tr = q && S.truth(c0, q.t);
    let vs = !q ? [null] : q.locked ? [tr] : [...Array(NVAL[q.t]).keys()]; if (opt.always && q && !q.locked) vs = vs.filter(v => v !== tr); if (opt.lie0 && q && !q.locked && !s.heard) vs = vs.filter(v => v !== tr);
    vs.forEach(v => { const c = S.clone(c0); c.ans = v; const k = kindOf(c0, m, v); S.endTurn(c); const x = opt.glance ? glance(c) : value(c), f = found.get(k); if (!f || x > f.x) found.set(k, { x, k, m, v, c }); });
  });
  return Array.from(found.values()).sort((a, b) => b.x - a.x || (a.k < b.k ? -1 : 1));
}
/** Looks `depth` turns ahead with a narrowing beam. */
function look(s, opt, depth, width) { const l = rated(s, opt); if (depth > 1) { l.length = Math.min(l.length, width); l.forEach(o => { if (o.c.phase === 'raid') o.x = look(o.c, opt, depth - 1, Math.max(2, width >> 1))[0].x; }); } return l.sort((a, b) => b.x - a.x || (a.k < b.k ? -1 : 1)); }

// ---- one raid ----
const LOOK = { depth: 4, width: 6 };
function rng(seed) { let x = (seed * 2654435761 + 99) >>> 0; return n => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return Math.floor(x / 4294967296 * n); }; }
/** "Always point at the farthest building": answers with the traits of the suspect farthest from the teams. */
function farthest(s) { const n = S.net(s); let b = -1, d = -1; S.suspects(s).forEach(i => { if (i === s.home) return; const x = Math.min.apply(null, s.teams.map(q => n.dist[i][q.n])); if (x > d) { d = x; b = i; } }); return b; }
function raid(bot, seed, trace) {
  const s = S.newRaid(seed), r = rng(seed), st = { bot, seed, close: 0, turnsN: 0, dull: 0, longDull: 0, truth: 0, lie: 0, jam: 0, tip: 0, dress: 0, source: 0, quiet: 0, loud: 0, none: 0, toss: 0, tossTrue: 0, feud: 0, friend: 0, obvious: 0, forced: 0, won: 0, list: 0, many: 0 }; let run = 0;
  while (s.phase === 'raid' && s.turn < 80) {
    const k = seen(s), q = S.lead(s); let m = null, v = null, l = null;
    if (bot === 'lies') { if (q && !q.locked) v = r(NVAL[q.t]); }
    else if (bot === 'random') { const ms = crewMoves(k), ty = ['none', 'jam', 'tip', 'dress', 'source'].filter(t => ms.some(x => (x ? x.type : 'none') === t)), t = ty[r(ty.length)], c = ms.filter(x => (x ? x.type : 'none') === t); m = c[r(c.length)]; if (q && !q.locked) v = r(NVAL[q.t]); }
    else if (bot === 'far') { if (q && !q.locked) { const b = farthest(s); if (b >= 0) v = s.b[b].tr[q.t]; } }
    else if (bot !== 'truth') { const opt = { glance: bot === 'greedy', always: bot === 'always', lie0: bot === 'first', nocrew: bot === 'stay' }; l = bot === 'greedy' ? rated(k, opt) : look(k, opt, LOOK.depth, LOOK.width); m = l[0].m; v = l[0].v; }
    st.list += S.suspects(s).length; st.many += S.suspects(s).length > 1;
    if (bot === 'look') {
      st.turnsN++; const near = l.filter(x => l[0].x - x.x <= 5); if (near.length > 1) st.close++; if (l.length < 2 || l[0].x - l[1].x > 15) st.obvious++;
      const flat = l.length < 2 || l[0].x - l[l.length - 1].x < 2, dull = flat && l[l.length - 1].x < 4; if (flat && !dull) st.won++; if (dull) { st.dull++; st.longDull = Math.max(st.longDull, ++run); } else run = 0; if (!q || q.locked) st.forced++;
    }
    if (trace) trace(s, m, v, l); if (m) { const e = S.crew(s, m); if (e) throw Error(e); st[m.type]++; st[m.loud ? 'loud' : 'quiet']++; } else st.none++;
    const q2 = S.lead(s); if (q2) { if (v !== null && v !== S.truth(s, q2.t) && !q2.locked) { s.ans = v; st.lie++; } else st.truth++; }
    S.endTurn(s, true).forEach(() => 0);
  }
  s.log.forEach(x => { if (/throws out/.test(x.text)) { st.toss++; if (/was true/.test(x.text)) st.tossTrue++; } if (/feud/.test(x.text)) st.feud++; if (/friend/.test(x.text)) st.friend++; });
  if (!s.result) s.result = { kind: 'endless', left: s.ev, burned: 0, turns: s.turn };
  st.left = s.result.left; st.burned = s.result.burned; st.clean = s.result.kind === 'clean'; st.turns = s.result.turns; st.endless = s.result.kind === 'endless'; st.events = s.events.filter(e => e.done).map(e => e.kind); return st;
}

// ---- the bench ----
const mean = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0, pct = x => Math.round(100 * x) + '%';
function report(rows, bots, say) {
  const by = b => rows.filter(r => r.bot === b), B = {};
  say('bot     burned  clean  left turns (min-max)  truth  lies   jam   tip dress source  quiet/loud  feud friend thrown (true)');
  bots.forEach(b => { const l = by(b), av = k => mean(l.map(r => r[k])).toFixed(1); B[b] = { burned: mean(l.map(r => r.burned)), clean: mean(l.map(r => +r.clean)), turns: mean(l.map(r => r.turns)) }; const t = l.map(r => r.turns);
    say(b.padEnd(8) + B[b].burned.toFixed(1).padStart(5) + pct(B[b].clean).padStart(7) + av('left').padStart(6) + av('turns').padStart(6) + (' (' + Math.min.apply(null, t) + '-' + Math.max.apply(null, t) + ')').padEnd(9) + ['truth', 'lie', 'jam', 'tip', 'dress', 'source'].map(k => av(k).padStart(6)).join('') + (av('quiet') + '/' + av('loud')).padStart(12) + av('feud').padStart(6) + av('friend').padStart(6) + (av('toss') + ' (' + av('tossTrue') + ')').padStart(12)); });
  const chk = (ok, t) => say((ok ? 'MET    ' : 'MISSED ') + t), f = x => x.toFixed(1);
  if (B.truth) chk(B.truth.burned >= 30 && B.truth.burned <= 40, 'telling only the truth burns 30-40%: ' + f(B.truth.burned));
  if (B.greedy) chk(B.greedy.burned >= 62 && B.greedy.burned <= 78, 'one-step greedy burns about 70%: ' + f(B.greedy.burned));
  if (B.look) chk(B.look.clean >= 0.5 && B.look.clean <= 0.7, 'look-ahead ends clean in 50-70%: ' + pct(B.look.clean));
  if (B.lies && B.truth) chk(B.lies.burned <= B.truth.burned + 2, 'random lies do no better than the truth: ' + f(B.lies.burned) + ' vs ' + f(B.truth.burned) + (B.random ? ' (with random crew moves ' + f(B.random.burned) + ')' : ''));
  [['always', 'always lie'], ['first', 'always lie on the first lead'], ['far', 'always point at the farthest']].forEach(x => { if (B[x[0]] && B.look) { const a = B.look.burned - B[x[0]].burned, c = 100 * (B.look.clean - B[x[0]].clean); chk(a >= 15 || c >= 15, x[1] + ' is 15+ worse than look-ahead: evidence ' + f(a) + ', clean ' + Math.round(c) + ' points'); } });
  if (B.stay && B.look) say('       look-ahead without crew moves: burned ' + f(B.stay.burned) + ', clean ' + pct(B.stay.clean));
  if (B.look) {
    const l = by('look'), g = l.filter(r => r.left < 25), sh = k => mean(g.map(r => +(r[k] > 0))), ks = ['truth', 'lie', 'jam', 'tip', 'dress', 'source', 'quiet', 'loud'];
    chk(ks.every(k => sh(k) >= 0.5), 'all used in half of good raids (' + g.length + '): ' + ks.map(k => k + ' ' + pct(sh(k))).join(', '));
    chk(mean(l.map(r => r.close / r.turnsN)) >= 0.6, 'best two choices within 5 evidence but different in kind: ' + pct(mean(l.map(r => r.close / r.turnsN))) + ' of turns; one choice better by 15+: ' + pct(mean(l.map(r => r.obvious / r.turnsN))));
    chk(l.every(r => r.longDull <= 3), 'no run of more than 3 turns where nothing matters: longest ' + Math.max.apply(null, l.map(r => r.longDull)) + ', such turns a raid ' + f(mean(l.map(r => r.dull))) + ' (and ' + f(mean(l.map(r => r.won))) + ' already safe whatever you do)' + '; turns with no answer to pick ' + f(mean(l.map(r => r.forced))) + '; turns with 2 or more suspects ' + pct(mean(l.map(r => r.many / r.turnsN))));
    chk(B.look.turns >= 12 && B.look.turns <= 22, 'a raid takes 12-22 turns: mean ' + f(B.look.turns) + ', inside ' + pct(mean(l.map(r => +(r.turns >= 12 && r.turns <= 22)))) + ' of raids');
  }
}
function main() {
  const A = process.argv.slice(2), arg = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; }, bots = arg('bots', ALL.join(',')).split(','), deals = +arg('deals', 60), from = +arg('from', 1), jobs = Math.min(4, +arg('jobs', 4)), set = arg('set', '');
  if (set) Object.assign(L, JSON.parse(set)); const lk = arg('look', ''); if (lk) { LOOK.depth = +lk.split(',')[0]; LOOK.width = +lk.split(',')[1]; } const list = []; for (let d = 0; d < deals; d++) bots.forEach(b => list.push([b, from + d]));
  if (process.send) { const k = +arg('part', 0); list.forEach((x, i) => { if (Math.floor(i / bots.length) % jobs === k) process.send(raid(x[0], x[1])); }); process.disconnect(); return; }
  const t0 = Date.now(), rows = []; let open = jobs;
  for (let k = 0; k < jobs; k++) { const c = require('child_process').fork(__filename, A.concat(['--part', k, '--jobs', jobs])); c.on('message', r => rows.push(r)); c.on('exit', code => { if (code) { console.log('a worker failed'); process.exitCode = 1; } if (!--open) { report(rows, bots, t => console.log(t)); if (arg('detail', '')) rows.filter(r => r.bot === 'look').sort((a, b) => a.seed - b.seed).forEach(r => console.log(r.seed + ': ' + (r.clean ? 'clean' : r.left + ' left') + ', turn ' + r.turns + ', ' + r.events)); console.log(rows.length + ' raids in ' + Math.round((Date.now() - t0) / 1000) + ' s'); } }); }
}
module.exports = { seen, cover, playOn, value, crewMoves, rated, look, raid, LOOK };
if (require.main === module) main();
