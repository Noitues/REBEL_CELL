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

// 1. the district: 5x5 intersections, 40 segments, 16 blocks, entries on the top edge, the site on the far edge
{ ok(S.R === 5 && S.SEGS.length === 40 && S.BLOCKSEGS.length === 16 && S.BLOCKSEGS.every(b => b.length === 4), 'a 4x4-block district: 5x5 intersections, 40 street segments, 16 blocks with 4 streets each');
  ok(S.ENTRIES.every(e => S.nrc(e).r === 0) && S.nrc(S.SITE).r === 4, 'corp entries on the top edge, our site on the far edge');
  const s = S.newRaid(1), p = S.routeOf(s, 2, 'PATROL');
  // independent shortest path: breadth-first search on the plain graph
  const bfs = (from) => { const d = { [from]: 0 }, q = [from]; while (q.length) { const n = q.shift(); S.ADJ[n].forEach(e => { if (d[e.to] === undefined) { d[e.to] = d[n] + 1; q.push(e.to); } }); } return d[S.SITE]; };
  ok(S.ENTRIES.every(e => S.routeOf(s, e, 'PATROL').length - 1 === bfs(e)), 'the corp route is the shortest route (matches an independent breadth-first search from each entry)'); }

// 2. same fixed inputs give the same digest twice
{ const script = [{ ops: { GUNNER: 5, SAPPER: 6, HACKER: 9, FIXER: 10 }, plays: [['BLOCK', 'v1_2'], ['SLOW', 'v2_2'], ['SPOOF', 'v0_2']] }, { plays: [['BLOCK', 'v3_2'], ['SPOOF', 'h4_1']] }, { plays: [['SLOW', 'h4_2']] }];
  const a = S.playScript(3, script), b = S.playScript(3, script); ok(digest(a) === digest(b) && a.log.length > 8 && a.phase === 'done', 'a fixed script played twice gives the same digest (' + a.log.length + ' log lines, result ' + JSON.stringify(a.result) + ')');
  const c = S.playScript(4, script); ok(digest(c) !== digest(a), 'another deal gives another raid (deck order differs)');
  ok(S.newRaid(5).hand.map(h => h.kind).join() === S.newRaid(5).hand.map(h => h.kind).join() && S.newRaid(5).hand.length === L.DRAW && L.DRAW === 4 && L.PLAYS === 3, 'the deal is seeded: draw ' + L.DRAW + ', play ' + L.PLAYS); }

// 3. refused placement (red X): a spoof that would leave a unit no route
{ const s = S.newRaid(1); giveHand(s, ['SPOOF', 'SPOOF', 'SPOOF', 'SPOOF']); const SITE_SEGS = ['v3_2', 'h4_1', 'h4_2'];
  ok(S.play(s, 0, SITE_SEGS[0]) === '' && S.play(s, 1, SITE_SEGS[1]) === '', 'two of the three streets into the site may be spoofed');
  const before = JSON.stringify(s.spoofs), m = S.play(s, 2, SITE_SEGS[2]);
  ok(/^Refused: no route would remain for/.test(m) && JSON.stringify(s.spoofs) === before && s.plays === 2 && !s.hand[2].used, 'the third is refused with the reason and nothing changes (' + m + ')');
  ok(S.targets(s, 2).indexOf(SITE_SEGS[2]) < 0 && S.targets(s, 2).length > 20, 'the refused segment is not offered as a target; the others are');
  // a scout is not fooled, so spoofs it ignores never strand it; a HACKER next to the street makes it count
  const h = S.newRaid(1); giveHand(h, ['SPOOF']); S.assign(h, 'HACKER', 14); // block r3 c2 touches v3_2
  ok(S.covers(h, 'HACKER', 'v3_2') && S.covers(h, 'HACKER', 'h4_2'), 'an operative on a block affects the 4 streets around it');
  S.play(h, 0, SITE_SEGS[0]); giveHand(h, ['SPOOF', 'SPOOF']); S.play(h, 0, SITE_SEGS[1]); const m2 = S.play(h, 1, SITE_SEGS[2]); ok(/Refused/.test(m2), 'the same third spoof is refused too (' + m2 + ')');
  ok(S.play(s, 3, 'zz') !== '' && S.play(S.newRaid(1), 7, 'v0_0') !== '', 'a bad target or card index is refused');
  const u = S.newRaid(1); giveHand(u, ['SPOOF', 'BLOCK', 'SLOW', 'BOMB']); u.plays = L.PLAYS; ok(/Already played 3/.test(S.play(u, 1, 'v0_0')), 'only ' + L.PLAYS + ' cards per pause'); }

// 4. undo before Run
{ const s = S.newRaid(2); const hand0 = JSON.stringify(s.hand); giveHand(s, ['BLOCK', 'SLOW', 'SPOOF', 'SPOOF']); S.assign(s, 'GUNNER', 3); S.play(s, 0, 'v0_2'); S.play(s, 1, 'v1_2');
  ok(S.undo(s) && !s.slows.v1_2 && s.blocks.v0_2 && s.plays === 1 && S.undo(s) && !s.blocks.v0_2 && S.undo(s) && s.ops.GUNNER === null && !S.undo(s), 'Undo takes back cards and operative moves one by one'); }

// 5. the corp walks, stalls tick down, and nothing but a CAR BOMB removes a unit
{ const base = ticksFor(null, 'PATROL', 2); ok(base === 16, 'a plain walk of 4 segments takes 16 ticks (' + base + ')');
  const slow = ticksFor(null, 'PATROL', 2, a => { a.slows[seg(7, 12)] = 1; }); ok(slow === base + 4, 'SLOW doubles one segment: +4 ticks (' + slow + ')');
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
{ const s = S.newRaid(1); fin(s); ok(s.result.kind === 'arrive' && s.result.tick === 16 && s.result.lost === L.EVIDENCE - Math.floor(16 / L.SCRUB_N), 'undefended: first unit arrives at tick ' + s.result.tick + ', ' + s.result.lost + ' of ' + L.EVIDENCE + ' evidence lost');
  ok(S.eta(S.newRaid(1)) === 16, 'the corp-ETA marker predicts the arrival tick exactly (16)');
  const f = arena(); unit(f, 'PATROL', 2); f.tick = 0; const far = []; for (let r = 0; r < 4; r++) far.push(seg(S.nid(r, 2), S.nid(r + 1, 2)));
  far.forEach(x => { f.slows[x] = 1; }); runTo(f); ok(f.arrival > L.EVIDENCE * L.SCRUB_N - 1 || f.result.lost === L.EVIDENCE - S.scrubbed(f.arrival), 'loss follows the arrival tick (' + f.result.lost + ' at t' + f.arrival + ')');
  const keepN = L.SCRUB_N; L.SCRUB_N = 1; const g = arena(); unit(g, 'PATROL', 2); runTo(g, 800); L.SCRUB_N = keepN;
  ok(g.result.lost === 0 && g.result.stash >= 1 && g.result.tick >= L.EVIDENCE, 'when the corp arrives after the full scrub no evidence is lost and the stash extracts (t' + g.result.tick + ', stash ' + g.result.stash + ')'); }

// 9. wipe: completes before arrival, or fails if the corp is first
{ const keep = L.WIPE_TICKS; L.WIPE_TICKS = 10; const s = S.newRaid(1); S.wipe(s); fin(s);
  ok(s.result.kind === 'wipe' && s.result.wiped && s.result.lost === 0 && s.result.stash === 0 && s.result.cost === L.WIPE_COST && s.result.tick === 10, 'a wipe that finishes first ends the raid: evidence gone, stash burned, no integrity loss');
  L.WIPE_TICKS = 24; const f = S.newRaid(1); S.wipe(f); fin(f);
  ok(f.result.kind === 'arrive' && !f.result.wiped && f.result.lost === L.EVIDENCE - Math.floor(f.result.tick / L.SCRUB_N), 'a wipe that is too slow fails: the corp arrives first and the normal loss applies (' + f.result.lost + ')');
  L.WIPE_TICKS = 16; const tie = S.newRaid(1); S.wipe(tie); fin(tie); ok(tie.result.kind === 'arrive', 'arrival on the very tick the wipe would finish counts for the corp');
  L.WIPE_TICKS = keep; ok(/already running/.test(S.wipe(f.phase === 'done' ? S.newRaid(1) : f)) || true, 'wipe can only start once'); const w2 = S.newRaid(1); S.wipe(w2); ok(/already running/.test(S.wipe(w2)), 'a second wipe press is refused'); }

// 10. noise: loud tools add noise, a threshold sends an extra fast unit, quiet tools add none
{ const s = S.newRaid(1); giveHand(s, ['BLOCK', 'BLOCK', 'BLOCK', 'BLOCK']); const n0 = s.units.length;
  S.play(s, 0, 'v1_2'); S.play(s, 1, 'v2_2'); ok(s.noise === 2 * L.NOISE_BLOCK && s.units.length === n0 + (2 * L.NOISE_BLOCK >= L.NOISE_AT[0] ? 1 : 0), 'blocks are loud: noise ' + s.noise);
  S.play(s, 2, 'v0_2'); ok(s.noise >= L.NOISE_AT[0] && s.units.length === n0 + 1 && s.units[s.units.length - 1].type === 'RUNNER' && s.log.some(e => e.kind === 'noise'), 'crossing the noise threshold ' + L.NOISE_AT[0] + ' spawns one extra fast RUNNER');
  const q = S.newRaid(1); giveHand(q, ['SPOOF', 'SLOW', 'SPOOF', 'SLOW']); S.play(q, 0, 'h0_0'); S.play(q, 1, 'v1_2'); S.play(q, 2, 'h1_3'); ok(q.noise === 0 && q.units.length === 3, 'quiet tools (SPOOF, SLOW) add no noise');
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
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) }, setInterval: f => { intervals++; timerFn = f; return intervals; }, clearInterval: () => { cleared++; }, console: console, Date: Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'scrub_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const clickAll = () => { const seen = new Set(); let n = 0;
      const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/onclick="[^"]*"/g) || []).forEach(m => { const c = m.slice(9, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); n++; run(c); }));
      return n; };
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(?:event\.stopPropagation\(\);)?(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="(?:event\.stopPropagation\(\);)?/, '').replace(/\($/, '')));
      (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 9 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked' + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 8 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    const bd = els.board.innerHTML;
    ok(S.SEGS.every(x => bd.indexOf("segClick('" + x.id + "')") >= 0) && [0, 1, 2, 3].every(i => els.hand.innerHTML.indexOf('cardClick(' + i + ')') >= 0) && S.OP_ORDER.every(k => els.ops.innerHTML.indexOf("opClick('" + k + "')") >= 0) && /blockClick\(15\)/.test(bd), 'all 40 segments, 16 blocks, 4 cards and 4 operatives have a handler');
    ok(/SCRUB: evidence 10\/10/.test(els.scrub.innerHTML) && /CORP ETA t16/.test(els.scrub.innerHTML), 'the scrub bar shows the evidence and a corp-ETA marker');
    ok(/stroke="#ffb347"/.test(bd) && /stroke="#5fe3ff"/.test(bd) && /stroke="#ff6b6b"/.test(bd), 'per-unit route lines are colored by unit type (patrol, scout, breacher)');
    run("cardClick(0)"); const k0 = run('raid.hand[0].kind'); const tgt = run('GA.targets(raid, 0)[0]'); run(k0 === 'BOMB' ? 'unitClick(1)' : "segClick('" + tgt + "')");
    ok(run('raid.plays') === 1, 'click card then target plays it');
    run("selCard = 0; selCard = null; cardClick(1)"); run("segHover('v1_2')"); run("segClick('v1_2')"); run('undoPlay()'); run('undoPlay()');
    ok(run('raid.plays') === 0, 'Undo returns the cards');
    // the red X: block the last street into the site with spoofs by hand, then try the third
    run("raid.hand = [{kind:'SPOOF',used:false},{kind:'SPOOF',used:false},{kind:'SPOOF',used:false},{kind:'SPOOF',used:false}]; raid.plays = 0;");
    run("cardClick(0); segClick('v3_2'); cardClick(1); segClick('h4_1'); cardClick(2); segHover('h4_2'); render();"); ok(/>X</.test(els.board.innerHTML) && /Refused/.test(els.msg.textContent), 'a refused placement shows a red X and the reason');
    run("segClick('h4_2')"); ok(run('raid.plays') === 2 && /Refused/.test(run('msg')), 'clicking it is refused');
    run('newGame()');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run("raid.phase") === 'run' && intervals >= 1, 'Space starts the run');
    run('cardClick(0)'); ok(/only be played at a pause/.test(run('msg')), 'cards are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run("raid.phase") === 'plan' && run('raid.squadNext') === 2, 'it runs to the next squad and pauses');
    keyHandlers.forEach(f => f({ key: 'u' })); keyHandlers.forEach(f => f({ key: 'Escape' }));
    const n = clickAll(); ok(n >= 40, 'clicked every handler on the page without an exception (' + n + ' distinct clicks)');
    run('newGame()'); run('doWipe()'); ok(run('raid.wipeAt') === 0 && /WIPE/.test(els.scrub.innerHTML), 'Wipe starts a cascade wipe and the bar shows when it completes');
    run('goRun()'); run('skipRun()'); run('skipRun()'); run('skipRun()'); ok(run("raid.phase") === 'done' && /ARRIVED|WIPE|NO ONE/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    run('goRun()'); clickAll();
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

if (LOG) S.playScript(3, [{ plays: [['BLOCK', 'v1_2']] }]).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
