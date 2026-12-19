// Rule tests for Mock R, plus the page's drawing and handlers on a stub DOM. Usage: node check.js  (exit 0 = pass)
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./sim.js'), B = require('./bal.js'), { Game } = require('./node_api.js'); const L = S.LEVERS, T = S.TRAITS;
let fails = 0; function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const key = s => JSON.stringify(s, (k, v) => k === 'undo' || k === 'rec' ? undefined : v);
const BANK = 0, HEIGHT = 1, POWER = 2, ROOF = 3, USE = 4, LIGHT = 5;
/** A bare raid: yours is building 0 (low, low power, garden, homes, dark, west); every other building differs from it in every trait it can. */
function rig(looks, opt) {
  const s = S.newRaid(1); s.home = 0; s.events = []; s.bridges = [0, 3];
  s.b.forEach(b => { b.kind = ''; b.tr = [b.id % S.COLS < 3 ? 0 : 1, 1, 1, 2, 2, 1]; b.off = false; }); s.b[0].kind = 'home'; s.b[0].tr = [0, 0, 0, 0, 0, 0];
  Object.keys(looks || {}).forEach(i => { s.b[i].tr = looks[i]; }); s.teams[0].n = S.jn(3, 7); s.teams[1].n = S.jn(3, 7); s.queue = [1, 2, 3, 4, 5, 0].map(t => ({ t, locked: false, again: false })); return Object.assign(s, opt || {});
}
const turn = (s, v) => { if (v !== undefined) s.ans = v; return S.endTurn(s, true); };

// ---- the deal ----
{ ok(key(S.newRaid(5)) === key(S.newRaid(5)), 'the same seed deals the same raid');
  const all = [...Array(200).keys()].map(d => S.newRaid(d + 1)); ok(all.every(s => { const h = s.b[s.home].tr, d = s.b.filter(b => b.id !== s.home).map(b => S.apart(b.tr, h)); return d.filter(x => x === 1).length >= L.NEAR.one && d.filter(x => x <= 2).length >= L.NEAR.two && !d.includes(0); }), 'always look-alikes of your building, never a twin');
  ok(all.every(s => T.every((t, k) => t.vals.every((x, v) => s.b.filter(b => b.tr[k] === v).length >= L.EACH))), 'every answer fits at least ' + L.EACH + ' buildings on the map');
  ok(all.every(s => s.b.filter(b => b.kind === 'rival').length === 2 && s.b.filter(b => b.kind === 'friend').length === 2 && s.events.length === 2 && s.events[0].kind !== s.events[1].kind && s.b.every(b => b.tr[BANK] === (b.id % S.COLS < 3 ? 0 : 1))), 'two rivals, two friends, two different complications, river banks as drawn');
  ok(all.every(s => s.b.every(b => s.teams.every(q => S.net(s).dist[b.id][q.n] < 30))), 'every building can be reached'); }
// ---- leads, suspects, doubt ----
{ const s = rig({ 1: [0, 0, 1, 2, 2, 1] }); S.answer(s, 0); const p = S.preview(s); turn(s); ok(S.suspects(s).join() === '0,1' && p.list.join() === '0,1' && s.ev === 95, 'the list is the buildings that fit every lead; a truth is free and ' + L.BURN + ' burns a turn');
  const z = rig(); z.ans = null; turn(z); ok(!z.leads[0].lie, 'with no answer the corp hears the truth');
  const y = rig(); turn(y, 1); ok(y.ev === 95 + L.LIE && S.lieCost(y, HEIGHT) === L.LIE + L.LIE_STEP && S.suspects(y).indexOf(0) < 0, 'a lie leaves ' + L.LIE + ', ' + L.LIE_STEP + ' more each time the corp asks again, and takes your building off the list'); }
{ // 1 and 2 fit "a tower"; nothing fits "a tower" with low power; without "a tower" only yours fits low power, without low power 23 fit
  const s = rig(); turn(s, 1); const ev = s.ev, p = S.preview(s, 0); turn(s, 0); ok(p.empty && p.tossed.length === 1 && p.tossed[0].t === POWER && s.leads.length === 1 && s.leads[0].t === HEIGHT && s.queue[0].t === POWER && s.queue[0].again && s.ev === ev - L.BURN, 'nothing fits: the lead whose removal brings back the most is thrown out, a true one is asked again first, at no cost');
  const t = rig(); for (let i = 3; i < 24; i++) t.b[i].tr = [i % 6 < 3 ? 0 : 1, 0, 0, 2, 2, 1]; t.b[1].tr = [0, 1, 1, 2, 2, 1]; t.b[2].tr = [0, 1, 1, 2, 2, 1]; turn(t, 1); const e2 = t.ev; turn(t, 0); ok(!t.leads.some(l => l.t === HEIGHT) && t.ev === e2 - L.BURN + L.CAUGHT && t.burned[0] === HEIGHT, 'a lie thrown out leaves ' + L.CAUGHT + ' more and burns the source');
  turn(t); const h = t.leads.find(l => l.t === HEIGHT); ok(h && h.sealed && !h.lie && h.v === 0 && !t.queue.some(q => q.t === HEIGHT), 'a burned source tells the truth next turn, checked, and is never asked again'); }
{ const s = rig({ 1: [0, 0, 1, 2, 2, 1], 2: [0, 1, 0, 2, 2, 1] }); for (let i = 3; i < 24; i++) s.b[i].off = true; s.leads = [{ t: HEIGHT, v: 0, lie: false, sealed: false, no: 1 }, { t: POWER, v: 0, lie: false, sealed: false, no: 2 }, { t: ROOF, v: 2, lie: true, sealed: false, no: 3 }, { t: USE, v: 2, lie: true, sealed: false, no: 4 }]; s.b[0].off = false;
  const d = S.doubt(s); ok(S.suspects(s).length === 0 && d.back === 1 && d.lead.t === POWER, 'ties in doubt go to the newest lead'); s.leads[1].sealed = true; ok(S.doubt(s).lead.t === HEIGHT, 'a checked lead is never doubted'); }
{ const s = rig(); for (let i = 0; i < 2; i++) turn(s, 0); const q = s.queue.map(x => x.t); ok(q.length >= L.SHOWN, 'the leads of this turn and the next 2 are always known');
  const z = rig(); z.asked[HEIGHT] = L.CHECKED - 1; turn(z, 0); ok(z.leads[0].sealed && S.checked(z, HEIGHT), 'asking number ' + L.CHECKED + ': the truth is checked'); z.asked[POWER] = L.CHECKED - 1; turn(z, 1); ok(!S.checked(z, POWER) && S.lieCost(z, POWER) === L.LIE + L.LIE_STEP * L.CHECKED, 'a lie never is'); const w = rig(); w.leads = T.map((t, i) => ({ t: i, v: 0, lie: false, sealed: i > 3, no: 9 - i })); w.heard = 9; w.last = [9, 8, 7, 6, 5, 4]; w.queue = []; w.teams.forEach(t => { t.stop = 9; }); turn(w); ok(w.queue.map(x => x.t).join() === '3,2,1', 'with nothing new it asks again, the longest ago first, never about a checked trait'); }
// ---- teams ----
{ const s = rig({ 23: [1, 0, 0, 0, 0, 0] }); s.leads = [{ t: HEIGHT, v: 0, lie: false, sealed: false, no: 1 }]; s.heard = 1; s.teams[1].stop = 99; s.queue = [{ t: BANK }, { t: BANK }, { t: BANK }]; s.ans = 1; const at = S.net(s).dist[23][s.teams[0].n]; turn(s); ok(at <= L.SPEED && s.teams[0].n === S.door(23), 'with ' + L.SUSPECT_LIMIT + ' suspects or fewer a team drives up to ' + L.SPEED + ' steps to its nearest');
  let k = 0; while (!s.b[23].off && k++ < 9) turn(s, 1); ok(k === L.SEARCH && s.b[23].off, 'a search takes ' + L.SEARCH + ' turns, then the building is crossed off');
  const w = rig(); w.b.forEach(b => { b.tr[HEIGHT] = 0; }); turn(w, 0); ok(w.teams.every(q => q.target < 0 && q.n === S.jn(3, 7)), 'with more suspects the teams wait');
  const h = rig(); h.leads = [{ t: HEIGHT, v: 0, lie: false, sealed: false, no: 1 }]; h.teams[0].n = S.door(0); h.teams[0].target = 0; h.teams[0].search = L.SEARCH - 1; const ev = h.ev; turn(h, 0); ok(h.phase === 'done' && h.result.kind === 'found' && h.result.left === ev - L.BURN && h.result.tier === 'OPERATIVE', 'a search of your building ends the raid with what is left');
  const l = rig(); l.leads = h.leads.slice(); l.teams[0].n = S.door(0); l.teams[0].target = 0; l.teams[0].search = L.SEARCH - 1; l.queue[0].t = HEIGHT; turn(l, 1); ok(l.phase === 'raid' && l.teams[0].target !== 0, 'a new story pulls a team off your building before it is done');
  const c = rig(); c.ev = L.BURN; turn(c, 0); ok(c.result.kind === 'clean' && c.result.left === 0, 'evidence at 0: you vanish before the teams move');
  const u = rig(); u.leads = T.map((t, i) => ({ t: i, v: 0, lie: false, sealed: true, no: i })); u.queue = []; ok(S.sure(u) && S.speed(u) === L.SPEED * L.SURE, 'all six checked: the corp is sure and drives ' + L.SURE + ' times as fast'); let n = 0; while (u.phase === 'raid' && n++ < 20) turn(u); ok(u.result.kind === 'found' && n <= 4, 'and needs no search (' + n + ' turns across the map)'); }
// ---- rivals, friends ----
{ const go = (kind, leads) => { const s = rig({ 23: [1, 0, 0, 0, 0, 0] }); s.b[23].kind = kind; s.leads = [HEIGHT, POWER, ROOF].slice(0, leads).map((t, i) => ({ t, v: 0, lie: false, sealed: false, no: i + 1 })); s.leads.push({ t: BANK, v: 1, lie: true, sealed: false, no: 9 }); s.heard = 9; s.queue = [{ t: USE }, { t: LIGHT }, { t: HEIGHT }]; s.teams[0].n = S.door(23); s.teams[0].target = 23; s.teams[0].search = L.SEARCH - 1; turn(s, 0); return s; };
  const r = go('rival', 2); ok(r.teams.every(q => q.stop === L.FEUD), 'a rival searched with ' + L.FEUD_LEADS + '+ leads: every team stops ' + L.FEUD + ' turns'); const q = go('rival', 0); ok(q.teams.every(x => x.stop === 0), 'with fewer leads nothing happens'); const e = go('', 2).ev; ok(go('friend', 2).ev === e + L.FRIEND, 'a friend searched: +' + L.FRIEND + ' evidence'); }
// ---- crew moves ----
{ const four = { 1: [0, 0, 1, 2, 2, 1], 22: [1, 0, 1, 2, 2, 1], 23: [1, 0, 1, 2, 2, 1] }, mk = () => { const s = rig(four); turn(s, 0); return s; };
  let s = mk(), b4 = key(s); ok(!S.crew(s, { type: 'jam', loud: false, team: 1 }) && s.teams[0].stop === L.JAM[0] && s.ev === 95 + L.COST.jam[0], 'a jam stops a team ' + L.JAM[0] + ' turns, ' + L.JAM[1] + ' when loud'); ok(S.crew(s, { type: 'jam', loud: false, team: 2 }) !== '', 'one crew move a turn'); ok(S.undo(s) && key(s) === b4, 'undo takes it back'); S.crew(s, { type: 'jam', loud: true, team: 1 }); const n0 = s.teams[0].n; for (let i = 0; i < L.JAM[1]; i++) turn(s); ok(s.teams[0].n === n0 && S.whyNot(s, { type: 'jam', loud: false, team: 1 }) !== '', 'the team stands still that long and falls for it once per search'); ok(!S.undo(s), 'undo never crosses a turn');
  s = mk(); ok(S.whyNot(s, { type: 'tip', team: 1, b: 0 }) && S.whyNot(s, { type: 'tip', team: 1, b: 9 }), 'a tip needs a building on the list, not yours'); S.crew(s, { type: 'tip', loud: true, b: 1 }); s.queue[0] = { t: HEIGHT }; turn(s, 0); ok(s.teams.every(q => q.target === 1), 'a loud tip sends every team');
  s = mk(); ok(S.whyNot(s, { type: 'dress', b: 0, ch: [[ROOF, 1]] }) && S.whyNot(s, { type: 'dress', b: 1, ch: [[HEIGHT, 1]] }) && S.whyNot(s, { type: 'dress', b: 1, ch: [[ROOF, 1], [USE, 1]] }), 'dress: not your own building, not height or bank, one trait when quiet'); s.leads.push({ t: POWER, v: 0, lie: false, sealed: false, no: 5 }); const n = S.suspects(s).length; S.crew(s, { type: 'dress', loud: false, b: 1, ch: [[POWER, 0]] }); ok(S.suspects(s).length === n + 1, 'a dressed building joins the list'); s = mk(); s.leads[0].sealed = true; s.leads.push({ t: ROOF, v: 0, lie: false, sealed: true, no: 6 }); ok(/checked/.test(S.whyNot(s, { type: 'dress', b: 1, ch: [[ROOF, 0]] })), 'a checked trait cannot be dressed');
  s = mk(); const q = s.queue.map(x => x.t); S.crew(s, { type: 'source', loud: false }); ok(s.queue[0].t === q[1] && s.queue[1].t === q[0], 'a quiet source move swaps the next two leads'); s = mk(); S.crew(s, { type: 'source', loud: true }); ok(S.lead(s) === null && s.queue[s.queue.length - 1].t === q[0], 'a loud one leaves the corp nothing today'); const h = s.heard; turn(s); ok(s.heard === h, 'and it hears nothing'); }
// ---- complications ----
{ const ev = (kind, arg) => { const s = rig({ 1: [0, 0, 1, 2, 2, 1] }); s.events = [{ kind, at: 2, arg, done: false }]; return s; };
  let s = ev('INFORMANT', HEIGHT); ok(S.warned(s).length === 1, 'complications are announced ' + L.WARN + ' turns ahead'); turn(s, 1); turn(s, 1); turn(s, 2); ok(s.leads.find(l => l.t === HEIGHT).sealed && !s.leads.find(l => l.t === HEIGHT).lie, 'the informant replaces your lie with a checked truth');
  s = ev('AUDITOR', 0); turn(s, 0); turn(s, 1); turn(s, 2); ok(s.leads.find(l => l.t === HEIGHT).sealed && !s.queue.some(q => q.t === HEIGHT), 'the auditor confirms a true oldest lead'); s = ev('AUDITOR', 0); turn(s, 1); turn(s, 1); turn(s, 2); ok(!s.leads.some(l => l.t === HEIGHT && l.lie), 'and throws out a lie');
  s = ev('TEAM', 0); turn(s, 1); turn(s, 1); turn(s, 2); ok(s.teams.length === L.TEAMS + 1, 'an extra team arrives'); s = ev('BLACKOUT', HEIGHT); turn(s, 0); s.events[0].at = 1; turn(s, 1); ok(s.dark && s.dark.t === HEIGHT && S.suspects(s).length > 2, 'in a blackout the trait does not count'); for (let i = 0; i < L.BLACKOUT && s.phase === 'raid'; i++) turn(s, 0); ok(!s.dark, 'for ' + L.BLACKOUT + ' turns'); }
// ---- preview = result, replay, undo, no hidden state ----
{ let same = true, undoOk = true, replay = true, ends = true, blind = true, turns = 0, r = 7; const rnd = n => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return (r >>> 8) % n; };
  for (let d = 1; d <= 40; d++) {
    const g = new Game({ seed: d });
    while (g.s.phase === 'raid' && g.s.turn < 90) {
      turns++; const b4 = key(g.s), says = g.legal().filter(m => m.type === 'say'), crew = g.legal().filter(m => !['say', 'end', 'undo'].includes(m.type)); if (crew.length && rnd(3)) { g.apply(crew[rnd(crew.length)]); if (rnd(3) === 0) { g.apply({ type: 'undo' }); if (key(g.s) !== b4) undoOk = false; } }
      if (says.length && S.lead(g.s)) { const x = g.legal().filter(m => m.type === 'say'); g.apply(x[rnd(x.length)]); }
      // the corp's move must not change when the player's marks are hidden from it
      const p = S.preview(g.s); g.apply({ type: 'end' }); const s = g.s; if (s.phase === 'raid') { p.teams.forEach(t => { const q = S.team(s, t.id); if (!t.stop && t.path.length > 1 && !t.search) { const want = t.path[Math.min(t.path.length - 1, S.speed(p.state))]; if (q.n !== want && !s.log.some(l => l.turn === s.turn && /feud|sure/.test(l.text))) same = false; } }); const now = S.suspects(s), off = p.list.filter(b => !s.b[b].off); if (off.length && JSON.stringify(now) !== JSON.stringify(off)) same = false; }
    }
    if (!g.s.result) ends = false; const g2 = new Game({ seed: d }); g.moves.forEach(m => g2.apply(m)); if (key(g2.s) !== key(g.s)) replay = false;
    const a = rig(), b = rig(); b.b[5].kind = 'friend'; b.b[6].kind = 'rival'; a.leads = [{ t: HEIGHT, v: 1, lie: true, sealed: false, no: 1 }]; b.leads = [{ t: HEIGHT, v: 1, lie: false, sealed: false, no: 1 }]; S.aim(a); S.aim(b); if (JSON.stringify(a.teams) !== JSON.stringify(b.teams) || S.doubt(a).lead.t !== S.doubt(b).lead.t) blind = false;
  }
  ok(same, 'the shown list and routes are what happens (40 raids, ' + turns + ' turns)'); ok(undoOk, 'undo restores the turn exactly'); ok(replay, 'the same moves give the same raid'); ok(ends, 'every raid ends'); ok(blind, 'the corp never uses which lead is a lie, or who is a friend'); }
{ const rows = [1, 2, 3, 4, 5, 6, 7, 8].map(d => B.raid('truth', d)), m = rows.reduce((a, r) => a + r.burned, 0) / 8; ok(m >= 25 && m <= 45, 'the truth alone burns about a third: ' + rows.map(r => r.burned).join(', ')); const s = S.newRaid(3), c = B.seen(s); ok(c.events.length === 0 && c.queue.slice(0, L.SHOWN).every((q, i) => q.t === s.queue[i].t), 'the bots know only the shown leads and announced complications'); }

// ---- the page on a stub DOM ----
{ const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), js = html.split('<script>')[1].split('</script>')[0], els = {}, timers = []; let onkey = null;
  const el = id => els[id] || (els[id] = { id, innerHTML: '', className: '', value: '', setAttribute() { } });
  const ctx = { console, document: { getElementById: el, addEventListener: (t, f) => { if (t === 'keydown') onkey = f; } }, setTimeout: f => { timers.push(f); return timers.length; }, clearTimeout: () => { timers.length = 0; }, parseInt, Math, JSON, Object, String, Array }; ctx.window = ctx; vm.createContext(ctx);
  vm.runInContext(fs.readFileSync(path.join(__dirname, 'sim.js'), 'utf8'), ctx); vm.runInContext(js, ctx);
  const IDS = ['top', 'tick', 'story', 'board', 'side', 'crew', 'legend'], all = () => IDS.map(i => el(i).innerHTML).join(''), clean = () => !/undefined|NaN|\[object|>null|"null| null /.test(all());
  const acts = ev => { const o = [], re = new RegExp('<(\\w+)([^>]*?)on' + ev + '="([^"]+)"', 'g'); let m; const h = all(); while ((m = re.exec(h))) if (!/ disabled/.test(m[2])) o.push(m[3]); return o; };
  const run = a => vm.runInContext(a, ctx), st = () => ctx.UI.state(), press = k => onkey({ key: k, target: {}, preventDefault() { } }), flush = () => { let k = 0; while (timers.length && k++ < 900) { timers.shift()(); if (!clean()) return false; } return k < 900; };
  ok(/<svg/.test(el('board').innerHTML) && clean(), 'the page draws the first turn'); let bad = 0, n = 0, done = 0, r = 5; const rnd = k => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return (r >>> 8) % k; };
  for (let d = 1; d <= 8; d++) {
    run('UI.seed(' + d + ')'); let guard = 0;
    while (st().s.phase === 'raid' && guard++ < 90) { for (let k = 0; k < 7; k++) { const ev = rnd(4) ? 'mousedown' : 'mouseover', a = acts(ev).filter(x => !/end\(|again|same/.test(x)); if (a.length) run(a[rnd(a.length)]); n++; if (!clean()) bad++; } press(' '); if (!flush() || !clean()) bad++; }
    if (st().s.phase === 'done' && /vanish clean|found you/.test(el('side').innerHTML)) done++;
  }
  ok(bad === 0, 'every button, mark and hover runs and draws cleanly (' + n + ' actions)'); ok(done === 8, '8 raids play start to end on the page'); ok(!/onclick=/.test(html), 'clicks are handled on mouse down');
  run('UI.seed(4)'); press('w'); const ans = st().s.ans; press('1'); const act = st().act; press('1'); const loud = st().act; press('escape'); ok(ans === 1 && act.type === 'jam' && !act.loud && loud.loud && !st().act, 'keys: Q W E answer, 1-4 crew (again for loud), Esc cancels'); press('4'); ok(st().s.crew, '4 moves the source'); press('z'); ok(!st().s.crew, 'Z takes it back');
  const t0 = st().s.turn; press(' '); ok(st().busy, 'Space ends the turn and plays it step by step'); press(' '); ok(!st().busy && st().s.turn === t0 + 1 && clean(), 'Space again skips'); }
console.log(fails ? fails + ' FAILED' : 'ALL PASS'); process.exit(fails ? 1 : 0);
