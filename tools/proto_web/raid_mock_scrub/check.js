// Node check for Mock I (Scrub). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./scrub_sim.js');
const L = S.LEVERS;
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const digest = s => JSON.stringify([s.result, s.noise, s.tick, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
function giveHand(s, kinds) { s.hand = kinds.map(k => ({ kind: k, used: false })); s.plays = 0; s.snaps = []; }
function arena() { const s = S.newRaid(1); s.units = []; s.squadNext = 99; s.nextUid = 1; return s; } // an empty street, no squads coming
function unit(s, type, node) { const u = { id: s.nextUid++, type, squad: 0, node, seg: null, to: null, prog: 0, stall: 0, alive: true, atSite: false }; s.units.push(u); return u; }
function runTo(s, max) { s.phase = 'run'; let g = 0; while (s.phase === 'run' && g++ < (max || 500)) S.step(s); return s; }
function ticksFor(s, type, node, setup) { const a = arena(); if (setup) setup(a); const u = unit(a, type, node); runTo(a); return a.arrival; }
const fin = s => { while (s.phase !== 'done') S.resume(s); return s; };
const seg = (a, b) => S.segBetween(a, b);

// 1. the district: irregular (river, big lots, dead ends, alleys), entries on the top edge, the site on the far edge
{ const deg = {}; S.SEGS.forEach(g => { deg[g.a] = (deg[g.a] || 0) + 1; deg[g.b] = (deg[g.b] || 0) + 1; });
  ok(S.R === 5 && S.SEGS.length < 40 && S.SEGS.length >= 22 && S.BLOCKSEGS.length === 16, 'an irregular 4x4-block district: not every lattice street exists (' + S.SEGS.length + ' street segments, 16 blocks)');
  const crossings = S.SEGS.filter(g => !g.alley && Math.floor(g.a / S.R) === S.RIVER_ROW && Math.floor(g.b / S.R) === S.RIVER_ROW + 1).map(g => g.id).sort();
  ok(crossings.join() === S.BRIDGES.slice().sort().join() && crossings.length === 2, 'one river with exactly 2 crossings (' + crossings + ')');
  let lots = 0; for (let b = 0; b < 16; b++) { const r = Math.floor(b / 4), c = b % 4; if (c < 3 && !S.SEGBY['v' + r + '_' + (c + 1)]) lots++; if (r < 3 && !S.SEGBY['h' + (r + 1) + '_' + c]) lots++; }
  ok(lots >= 3, 'blocks merged into big lots (' + lots + ' neighboring block pairs with no street between them)');
  const dead = Object.keys(deg).filter(k => deg[k] === 1).length, alleys = S.SEGS.filter(g => g.alley).length;
  ok(dead >= 2 && alleys >= 2 && alleys <= 3, 'dead ends (' + dead + ') and alleys (' + alleys + ')');
  ok(new Set(S.SEGS.map(g => g.len)).size >= 3 && S.BLOCKSEGS.every(b => b.length >= 2), 'streets have uneven lengths, and every block has at least 2 streets for its operative');
  ok(S.ENTRIES.every(e => S.nrc(e).r === 0) && S.nrc(S.SITE).r === 4, 'corp entries on the top edge, our site on the far edge');
  const s = S.newRaid(1), p = S.routeOf(s, 2, 'PATROL');
  // independent shortest path: Dijkstra over the plain street list, in ticks
  const dj = from => { const d = {}; for (let i = 0; i < 25; i++) d[i] = Infinity; d[from] = 0; const q = new Set([...Array(25).keys()]); while (q.size) { let u = -1; q.forEach(n => { if (u < 0 || d[n] < d[u]) u = n; }); q.delete(u); S.SEGS.forEach(g => { const o = g.a === u ? g.b : (g.b === u ? g.a : -1); if (o >= 0 && d[u] + Math.ceil(g.len / L.RATE) < d[o]) d[o] = d[u] + Math.ceil(g.len / L.RATE); }); } return d[S.SITE]; };
  ok(S.ENTRIES.every(e => S.routeTicks(s, S.routeOf(s, e, 'PATROL'), 'PATROL') === dj(e)), 'the corp route is the shortest route (ticks match an independent Dijkstra from each entry)'); }

// 1b. most single placements on the opening board change some unit's ETA (counted, printed)
{ const kinds = ['SPOOF', 'BLOCK', 'SLOW']; let total = 0, changed = 0, mism = 0; const per = {};
  kinds.forEach(k => { const s = S.newRaid(1); giveHand(s, [k]); let n = 0, c = 0;
    S.SEGS.forEach(g => { if (S.why(s, 0, g.id)) return; const pr = S.preview(s, 0, g.id); n++; if (pr.changed) c++;
      const real = S.clone(s); S.play(real, 0, g.id); if (S.eta(real) !== pr.eta1 || S.outcome(real).lost !== pr.lost1) mism++; });
    per[k] = c + '/' + n; total += n; changed += c; });
  ok(changed * 2 > total, 'most single placements on the opening board change at least one unit\'s ETA: ' + changed + ' of ' + total + ' (' + JSON.stringify(per) + ')');
  ok(mism === 0, 'the hover preview equals the real result for every single placement (first arrival and evidence lost)');
  const s = S.newRaid(1); giveHand(s, ['BLOCK']); const pr = S.preview(s, 0, 'v1_2'); ok(pr.deltas.length > 0 && pr.deltas.every(d => d.from !== d.to) && S.preview(s, 0, 'zz') === null, 'a preview lists which unit trips change, and refuses what the placement would refuse'); }

// 2. same fixed inputs give the same digest twice
{ const script = [{ ops: { GUNNER: 5, SAPPER: 6, HACKER: 9, FIXER: 10 }, plays: [['BLOCK', 'v1_2'], ['SLOW', 'v2_2'], ['SPOOF', 'v0_2']] }, { plays: [['BLOCK', 'v3_2'], ['SPOOF', 'h4_1']] }, { plays: [['SLOW', 'h4_2']] }];
  const a = S.playScript(3, script), b = S.playScript(3, script); ok(digest(a) === digest(b) && a.log.length > 8 && a.phase === 'done', 'a fixed script played twice gives the same digest (' + a.log.length + ' log lines, result ' + JSON.stringify(a.result) + ')');
  const c = S.playScript(4, script); ok(digest(c) !== digest(a), 'another deal gives another raid (deck order differs)');
  ok(S.newRaid(5).hand.map(h => h.kind).join() === S.newRaid(5).hand.map(h => h.kind).join() && S.newRaid(5).hand.length === L.DRAW && L.DRAW === 6 && L.PLAYS === 4, 'the deal is seeded: draw ' + L.DRAW + ', play ' + L.PLAYS); }

// 3. refused placement (red X): a spoof that would leave a unit no route
{ const s = S.newRaid(1); giveHand(s, ['SPOOF', 'SPOOF', 'SPOOF', 'SPOOF']); const SITE_SEGS = ['v3_2', 'h4_1', 'h4_2'];
  ok(S.play(s, 0, SITE_SEGS[0]) === '' && S.play(s, 1, SITE_SEGS[1]) === '', 'two of the three streets into the site may be spoofed');
  const before = JSON.stringify(s.spoofs), m = S.play(s, 2, SITE_SEGS[2]);
  ok(/^Refused: no route would remain for/.test(m) && JSON.stringify(s.spoofs) === before && s.plays === 2 && !s.hand[2].used, 'the third is refused with the reason and nothing changes (' + m + ')');
  ok(S.targets(s, 2).indexOf(SITE_SEGS[2]) < 0 && S.targets(s, 2).length > 15, 'the refused segment is not offered as a target; the others are');
  // a scout is not fooled, so spoofs it ignores never strand it; a HACKER next to the street makes it count
  const h = S.newRaid(1); giveHand(h, ['SPOOF']); S.assign(h, 'HACKER', 14); // block r3 c2 touches v3_2
  ok(S.covers(h, 'HACKER', 'v3_2') && S.covers(h, 'HACKER', 'h4_2'), 'an operative on a block affects the 4 streets around it');
  S.play(h, 0, SITE_SEGS[0]); giveHand(h, ['SPOOF', 'SPOOF']); S.play(h, 0, SITE_SEGS[1]); const m2 = S.play(h, 1, SITE_SEGS[2]); ok(/Refused/.test(m2), 'the same third spoof is refused too (' + m2 + ')');
  ok(S.play(s, 3, 'zz') !== '' && S.play(S.newRaid(1), 7, 'v0_0') !== '', 'a bad target or card index is refused');
  const u = S.newRaid(1); giveHand(u, ['SPOOF', 'BLOCK', 'SLOW', 'BOMB']); u.plays = L.PLAYS; ok(new RegExp('Already played ' + L.PLAYS).test(S.play(u, 1, 'v0_0')), 'only ' + L.PLAYS + ' cards per pause'); }

// 4. undo before Run
{ const s = S.newRaid(2); const hand0 = JSON.stringify(s.hand); giveHand(s, ['BLOCK', 'SLOW', 'SPOOF', 'SPOOF']); S.assign(s, 'GUNNER', 3); S.play(s, 0, 'v0_2'); S.play(s, 1, 'v1_2');
  ok(S.undo(s) && !s.slows.v1_2 && s.blocks.v0_2 && s.plays === 1 && S.undo(s) && !s.blocks.v0_2 && S.undo(s) && s.ops.GUNNER === null && !S.undo(s), 'Undo takes back cards and operative moves one by one'); }

// 5. the corp walks, stalls tick down, and nothing but a CAR BOMB removes a unit
{ const base = ticksFor(null, 'PATROL', 2), s0 = S.newRaid(1); ok(base === S.routeTicks(s0, S.routeOf(s0, 2, 'PATROL'), 'PATROL') && base > 0, 'a plain walk takes the route\'s ticks (' + base + ')');
  const slow = ticksFor(null, 'PATROL', 2, a => { a.slows[seg(7, 12)] = 1; }); ok(slow === base + Math.ceil(S.SEGBY[seg(7, 12)].len / L.RATE), 'SLOW doubles one segment: +its own walk time (' + slow + ' vs ' + base + ')');
  // a block on the only short route: the unit may go around (cost 2 detour segments = 8 ticks) or break it (6 ticks), it picks the cheaper
  const blk = ticksFor(null, 'PATROL', 2, a => { a.blocks[seg(17, 22)] = { dmg: 0 }; a.slows[seg(21, 22)] = 1; a.slows[seg(23, 22)] = 1; }); ok(blk === base + L.BREAK_K, 'a BLOCK stalls a unit for ' + L.BREAK_K + ' ticks (' + blk + ')');
  const br = ticksFor(null, 'BREACHER', 2, a => { a.blocks[seg(17, 22)] = { dmg: 0 }; a.slows[seg(21, 22)] = 1; a.slows[seg(23, 22)] = 1; }); ok(br === base + Math.ceil(L.BREAK_K / L.BREACH_MULT), 'a BREACHER breaks it ' + L.BREACH_MULT + 'x faster (' + br + ')');
  const sap = ticksFor(null, 'PATROL', 2, a => { a.blocks[seg(17, 22)] = { dmg: 0 }; a.slows[seg(21, 22)] = 1; a.slows[seg(23, 22)] = 1; a.ops.SAPPER = 14; }); ok(sap === base + Math.ceil(L.BREAK_K * L.SAPPER_MULT), 'a SAPPER makes blocks around it take +50% (' + sap + ')');
  const gun = ticksFor(null, 'PATROL', 2, a => { a.ops.GUNNER = 13; }); ok(gun > base && gun <= base + 16, 'GUNNER fire halves speed on its streets (' + gun + ' vs ' + base + ')');
  const run = ticksFor(null, 'RUNNER', 2); ok(run < base, 'a RUNNER (noise unit) is fast (' + run + ')');
  // no kills: heavy play of every non-bomb tool never removes a unit
  const a = S.newRaid(2); giveHand(a, ['BLOCK', 'SLOW', 'BLOCK', 'SLOW']); S.assign(a, 'GUNNER', 13); S.assign(a, 'SAPPER', 14); S.assign(a, 'FIXER', 10);
  S.play(a, 0, 'v1_2'); S.play(a, 1, 'v2_2'); S.play(a, 2, 'v0_2'); const n0 = a.units.length; let removed = 0; S.resume(a);
  while (a.phase !== 'done') { S.resume(a); }
  removed = a.units.filter(u => !u.alive).length; ok(removed === 0 && a.bombs === 0 && S.liveUnits(a).length + a.units.filter(u => u.atSite).length === a.units.length, 'blocks, slows, spoofs and gunner fire never remove a unit (' + a.units.length + ' units, ' + removed + ' removed)');
  const b = S.newRaid(1); giveHand(b, ['BOMB']); const target = b.units[1].id; ok(S.play(b, 0, target) === '' && !b.units[1].alive && b.bombs === 1 && b.noise === L.NOISE_BOMB, 'CAR BOMB removes the unit you click, and is loud (noise +' + L.NOISE_BOMB + ')');
  ok(S.play(b, 0, target) !== '' && /already/.test(S.play(b, 0, target)), 'a card is single use'); }

// 6. spoofs: patrols obey, scouts see through, a hacker fools scouts
{ const base = ticksFor(null, 'PATROL', 2), cutC = a => { a.spoofs[seg(17, 22)] = 1; };
  const pat = ticksFor(null, 'PATROL', 2, cutC), sc = ticksFor(null, 'SCOUT', 2, cutC), hk = ticksFor(null, 'SCOUT', 2, a => { cutC(a); a.ops.HACKER = 14; });
  ok(pat > base && sc === base && hk === pat, 'a SPOOF reroutes a patrol (' + base + ' -> ' + pat + '), a SCOUT ignores it (' + sc + '), a HACKER beside it fools the scout too (' + hk + ')'); }

// 7. FIXER rebuilds one broken block, once
{ const a = arena(); a.blocks[seg(17, 22)] = { dmg: 0 }; a.slows[seg(21, 22)] = 1; a.slows[seg(23, 22)] = 1; a.ops.FIXER = 14; unit(a, 'PATROL', 2); unit(a, 'PATROL', 2); runTo(a);
  ok(a.fixerUsed && a.log.filter(e => e.kind === 'fix').length === 1 && a.log.filter(e => e.kind === 'break').length >= 1, 'FIXER rebuilds a broken block once (log: ' + a.log.filter(e => e.kind === 'fix').length + ' rebuild)'); }

// 8. scrub: the raid ends when the FIRST unit reaches the site; unscrubbed evidence comes off
{ const s = S.newRaid(1); fin(s); ok(s.result.kind === 'arrive' && s.result.lost === Math.max(L.LOSS_FLOOR, L.EVIDENCE - Math.floor(s.result.tick / L.SCRUB_N)), 'undefended: first unit arrives at tick ' + s.result.tick + ', ' + s.result.lost + ' of ' + L.EVIDENCE + ' evidence lost');
  ok(S.eta(S.newRaid(1)) === s.result.tick, 'the corp-ETA marker predicts the arrival tick exactly (' + s.result.tick + ')');
  const f = arena(); unit(f, 'PATROL', 2); f.tick = 0; const far = []; for (let r = 0; r < 4; r++) far.push(seg(S.nid(r, 2), S.nid(r + 1, 2)));
  far.forEach(x => { f.slows[x] = 1; }); runTo(f); ok(f.arrival > L.EVIDENCE * L.SCRUB_N - 1 || f.result.lost === Math.max(L.LOSS_FLOOR, L.EVIDENCE - Math.floor(f.arrival / L.SCRUB_N)), 'loss follows the arrival tick (' + f.result.lost + ' at t' + f.arrival + ')');
  const keepN = L.SCRUB_N; L.SCRUB_N = 1; const g = arena(); unit(g, 'PATROL', 2); runTo(g, 800); L.SCRUB_N = keepN;
  ok(g.result.lost === L.LOSS_FLOOR && g.result.stash === g.stash && g.result.tick >= L.EVIDENCE, 'when the corp arrives after the full scrub only the floor is lost (' + L.LOSS_FLOOR + ': the site always falls) and the stash is kept (t' + g.result.tick + ', stash ' + g.result.stash + ')'); }

// 9. wipe: the scrub runs WIPE_MULT times faster from the press and the stash is burned; the score is evidence only
{ const T = ticksFor(null, 'PATROL', 2), mk = () => { const a = arena(); a.stash = 7; unit(a, 'PATROL', 2); return a; };
  const plain = mk(); runTo(plain); const w0 = mk(); S.wipe(w0); runTo(w0); const wm = mk(); wm.phase = 'run'; for (let i = 0; i < 10; i++) S.step(wm); S.wipe(wm); runTo(wm);
  ok(plain.pts === T && w0.pts === L.WIPE_MULT * T && wm.pts === 10 + L.WIPE_MULT * (T - 10), 'scrub points: ' + T + ' plain, ' + w0.pts + ' wiped at tick 0, ' + wm.pts + ' wiped at tick 10 (' + L.WIPE_MULT + 'x from the press only)');
  ok(w0.result.kind === 'arrive' && w0.result.tick === T && plain.result.tick === T, 'a wipe does not end the raid: the first arrival still does, at the same tick');
  ok(w0.result.lost < plain.result.lost || plain.result.lost === L.LOSS_FLOOR, 'the wipe saves evidence (' + plain.result.lost + ' -> ' + w0.result.lost + ')');
  ok(plain.result.stash === 7 && w0.result.stash === 0 && wm.result.stash === 0 && w0.result.wiped && !plain.result.wiped, 'the stash (7 credits) is kept without a wipe and burned (0) with one');
  const hi = mk(); hi.stash = 3; runTo(hi); const hw = mk(); hw.stash = 3; S.wipe(hw); runTo(hw); ok(hi.result.lost === plain.result.lost && hw.result.lost === w0.result.lost, 'score excludes the stash: evidence lost is the same with a 3 or a 7 credit stash');
  const sa = S.newRaid(1), sb = S.newRaid(1); sb.stash = 99; fin(sa); fin(sb); ok(sa.result.lost === sb.result.lost, 'a different stash does not change the evidence result of a whole raid');
  const w2 = S.newRaid(1); S.wipe(w2); ok(/already running/.test(S.wipe(w2)), 'a second wipe press is refused'); ok(L.WIPE_MULT === 3 && !('WIPE_COST' in L) && !('WIPE_TICKS' in L), 'the wipe is 3x scrub speed; WIPE_COST and WIPE_TICKS are gone'); }

// 10. noise: loud tools add noise, a threshold sends an extra fast unit, quiet tools add none
{ const s = S.newRaid(1); giveHand(s, ['BLOCK', 'BLOCK', 'BLOCK', 'BLOCK']); const n0 = s.units.length;
  S.play(s, 0, 'v1_2'); S.play(s, 1, 'v2_2'); ok(s.noise === 2 * L.NOISE_BLOCK && s.units.length === n0 + (2 * L.NOISE_BLOCK >= L.NOISE_AT[0] ? 1 : 0), 'blocks are loud: noise ' + s.noise);
  S.play(s, 2, 'v0_2'); ok(s.noise >= L.NOISE_AT[0] && s.units.length === n0 + 1 && s.units[s.units.length - 1].type === 'RUNNER' && s.log.some(e => e.kind === 'noise'), 'crossing the noise threshold ' + L.NOISE_AT[0] + ' spawns one extra fast RUNNER');
  const q = S.newRaid(1); giveHand(q, ['SPOOF', 'SLOW', 'SPOOF', 'SLOW']); S.play(q, 0, 'h0_1'); S.play(q, 1, 'v1_2'); S.play(q, 2, 'h1_3'); ok(q.noise === 0 && q.units.length === 3, 'quiet tools (SPOOF, SLOW) add no noise');
  const g = S.newRaid(1); S.assign(g, 'GUNNER', 13); fin(g); ok(g.noise > 0, 'gunner fire is loud: noise ' + g.noise + ' after a run'); }

// 11. squads arrive staggered and the raid pauses for each
{ const s = S.newRaid(1); ok(s.phase === 'plan' && s.units.length === 3 && s.tick === 0, 'the raid opens paused with squad 1 at the entries');
  const t = S.newRaid(1); giveHand(t, ['SLOW', 'SLOW', 'SLOW', 'SLOW']); ['v0_2', 'v1_2', 'v2_2'].forEach((x, i) => S.play(t, i, x)); S.resume(t);
  ok(t.phase === 'plan' && t.tick === L.SQUAD_AT[1] && t.squadNext === 2 && t.hand.length === L.DRAW && t.units.length === 6, 'it pauses when squad 2 appears at tick ' + t.tick + ', with a fresh hand of ' + t.hand.length); }

// 12. page smoke with a stub DOM: load index.html, click every button
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, cleared = 0, timerFn = null;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) }, setInterval: f => { intervals++; timerFn = f; return intervals; }, clearInterval: () => { cleared++; }, setTimeout: f => { f(); return 1; }, clearTimeout: () => {}, console: console, Date: Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'scrub_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const clickAll = () => { const seen = new Set(); let n = 0;
      const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/on(?:click|mousedown)="[^"]*"/g) || []).forEach(m => { const c = m.slice(m.indexOf("\"") + 1, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); n++; run(c); }));
      return n; };
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(?:event\.stopPropagation\(\);)?(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="(?:event\.stopPropagation\(\);)?/, '').replace(/\($/, '')));
      (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 9 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked' + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 8 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    const bd = els.board.innerHTML;
    ok(S.SEGS.every(x => bd.indexOf("segClick('" + x.id + "')") >= 0) && [0, 1, 2, 3, 4, 5].every(i => els.hand.innerHTML.indexOf('cardClick(' + i + ')') >= 0) && S.OP_ORDER.every(k => els.ops.innerHTML.indexOf("opClick('" + k + "')") >= 0) && /blockClick\(15\)/.test(bd), 'all ' + S.SEGS.length + ' segments, 16 blocks, ' + L.DRAW + ' cards and 4 operatives have a handler');
    ok(/SCRUB: evidence 10\/10/.test(els.scrub.innerHTML) && new RegExp('CORP ETA t' + S.eta(S.newRaid(1))).test(els.scrub.innerHTML) && /STASH/.test(els.scrub.innerHTML), 'the scrub bar shows the evidence, a corp-ETA marker and the stash as its own number');
    ok(/stroke="#ffb347"/.test(bd) && /stroke="#5fe3ff"/.test(bd) && /stroke="#ff6b6b"/.test(bd), 'per-unit route lines are colored by unit type (patrol, scout, breacher)');
    run("cardClick(0)"); const k0 = run('raid.hand[0].kind'); const tgt = run('GA.targets(raid, 0)[0]'); run(k0 === 'BOMB' ? 'unitClick(1)' : "segClick('" + tgt + "')");
    ok(run('raid.plays') === 1, 'click card then target plays it');
    run("selCard = 0; selCard = null; cardClick(1)"); run("segHover('v1_2')"); run("segClick('v1_2')"); run('undoPlay()'); run('undoPlay()');
    ok(run('raid.plays') === 0, 'Undo returns the cards');
    // the red X: block the last street into the site with spoofs by hand, then try the third
    run("raid.hand = [{kind:'SPOOF',used:false},{kind:'SPOOF',used:false},{kind:'SPOOF',used:false},{kind:'SPOOF',used:false}]; raid.plays = 0;");
    run("cardClick(0); segClick('v3_2'); cardClick(1); segClick('h4_1'); cardClick(2); segHover('h4_2'); render();"); ok(/>X</.test(els.board.innerHTML) && /Refused/.test(els.msg.textContent), 'a refused placement shows a red X and the reason');
    run("segClick('h4_2')"); ok(run('raid.plays') === 2 && /Refused/.test(run('msg')), 'clicking it is refused');
    run("newGame(); raid.hand = [{kind:'BLOCK',used:false},{kind:'SLOW',used:false},{kind:'SPOOF',used:false}]; raid.plays = 0; cardClick(0); segHover('v1_2'); render();"); ok(/first corp arrival/.test(els.msg.textContent) && /evidence lost/.test(els.msg.textContent) && /Unit trips/.test(els.msg.textContent) && /if placed: ETA/.test(els.scrub.innerHTML), 'hovering a segment with a card shows the ETA change (text and a ghost marker on the scrub bar) before placing');
    run("segClick('v1_2'); cardClick(1); segClick('v2_2'); cardClick(2); segClick('h1_3'); render();"); { const b2 = els.board.innerHTML; ok(/ic-block/.test(b2) && /ic-slow/.test(b2) && /ic-spoof/.test(b2) && /#7a3a1e/.test(b2) && /#4a3566/.test(b2) && /#6b5a1a/.test(b2), 'blocked, slowed and spoofed segments show an icon and a street tint on the board'); }
    run('newGame()');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run("raid.phase") === 'run' && intervals >= 1, 'Space starts the run');
    run('cardClick(0)'); ok(/only be played at a pause/.test(run('msg')), 'cards are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run("raid.phase") === 'plan' && run('raid.squadNext') === 2, 'it runs to the next squad and pauses');
    keyHandlers.forEach(f => f({ key: 'u' })); keyHandlers.forEach(f => f({ key: 'Escape' }));
    const n = clickAll(); ok(n >= 40, 'clicked every handler on the page without an exception (' + n + ' distinct clicks)');
    run('newGame()'); run('doWipe()'); ok(run('raid.wipeAt') === 0 && /with the wipe/.test(els.scrub.innerHTML) && /burned/.test(els.scrub.innerHTML), 'Wipe starts a cascade wipe: the bar shows the faster scrub and the burned stash');
    run('goRun()'); run('skipRun()'); run('skipRun()'); run('skipRun()'); ok(run("raid.phase") === 'done' && /ARRIVED|NO ONE/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    run('goRun()'); clickAll();
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

if (LOG) S.playScript(3, [{ plays: [['BLOCK', 'v1_2']] }]).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
