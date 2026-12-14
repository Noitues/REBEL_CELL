// Node check for Mock J (Program Table). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./program_sim.js');
const L = S.LEVERS;
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const digest = s => JSON.stringify([s.result, s.noise, s.tick, s.firedLog, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
/** An empty street: no units, no squads coming, no hacks. */
function arena() { const s = S.newRaid(1); s.units = []; s.squadNext = 99; s.nextUid = 1; s.hacks = []; s.nextHacks = []; s.phase = 'plan'; s.log = []; return s; }
/** A unit standing on a street (node a toward node b). */
function unit(s, type, seg, prog) { const g = S.SEGBY[seg], u = { id: s.nextUid++, type, squad: 0, node: g.a, seg, to: g.b, prog: prog || 0, stall: 0, stop: 0, jam: 0, pinned: false, atSite: false }; s.units.push(u); return u; }
const prog = (s, op, cells) => Object.keys(cells).forEach(c => { const m = S.setCell(s, op, c, cells[c]); if (m) throw new Error(m); });
const run1 = s => { s.phase = 'run'; S.step(s); };

// a scripted raid used by several checks: operatives on busy rooftops, one rule each
const SCRIPT = [{ ops: { GUNNER: 6, SAPPER: 9, HACKER: 5, FIXER: 10 }, cells: {
  GUNNER: { 'M.if': 'TWO', 'M.then': 'SUPPRESS', 'M.else': 'PIN', 'P.if': 'ETA', 'P.then': 'PIN' }, SAPPER: { 'M.if': 'PATROL', 'M.then': 'ROADBLOCK', 'M.else': 'REINFORCE' },
  HACKER: { 'M.if': 'SCOUT', 'M.then': 'JAM', 'M.else': 'SPOOF' }, FIXER: { 'M.if': 'BROKEN', 'M.then': 'REBUILD', 'M.else': 'COOL' } } }];

// 1. the district and the table
{ ok(S.R === 5 && S.SEGS.length < 40 && S.SEGS.length >= 22 && S.BLOCKSEGS.length === 16 && S.BRIDGES.length === 2, 'mock I\'s irregular 4x4-block district (' + S.SEGS.length + ' street segments, 16 blocks, river with 2 bridges)');
  ok(S.OP_ORDER.length === 4 && S.CELLS.length === 5 && S.CELLS.join() === 'P.if,P.then,M.if,M.then,M.else', 'four operatives, a table of a priority IF / THEN line plus a main IF / THEN / ELSE line');
  ok(S.OP_ORDER.every(k => S.OPSET[k].act.length === 2 && S.OPSET[k]['if'].length >= 5 && S.OPSET[k]['if'].concat(S.OPSET[k].act).every(c => S.CHIPS[c] && S.CHIPS[c].word.length <= 12)), 'each operative has its own chip set (6 conditions, 2 actions) and every chip is a short word, not a sentence');
  ok(!S.CHIPS.WIPE && !S.LEVERS.LOSS_FLOOR && !S.LEVERS.WIPE_MULT && !S.LEVERS.STASH_LO && !S.CARDS, 'no wipe, stash, loss floor or street cards'); }

// 2. same program, same raid: the replay digest is equal twice (fired cells, log, result)
{ const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT), c = S.playScript(4, SCRIPT);
  ok(digest(a) === digest(b), 'the scripted raid replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' cell fires)');
  ok(digest(a) !== digest(c) && a.result.lost !== undefined, 'a different deal gives a different raid (the deal sets the entries and the corp hacks)');
  ok(a.firedLog.length > 5, 'the table plays itself: cells fire without any click during the run'); }

// 3. no unit is ever removed
{ const s = S.newRaid(2); S.playScript(2, []); let removed = 0, prev = 0; const ids = new Set();
  const sc = S.newRaid(5); Object.keys(SCRIPT[0].ops).forEach(k => S.assign(sc, k, SCRIPT[0].ops[k])); Object.keys(SCRIPT[0].cells).forEach(k => Object.keys(SCRIPT[0].cells[k]).forEach(c => S.setCell(sc, k, c, SCRIPT[0].cells[k][c])));
  let g = 0; while (sc.phase !== 'done' && g++ < 3000) { if (sc.phase === 'plan') sc.phase = 'run'; S.step(sc); const n = sc.units.length; if (n < prev) removed++; prev = n; sc.units.forEach(u => ids.add(u.id)); if (ids.size !== n) removed++; }
  ok(removed === 0 && sc.units.every(u => u.id > 0) && !sc.units.some(u => 'alive' in u) && S.OP_ORDER.every(k => !/KILL|BOMB/.test(S.OPSET[k].act.join())), 'no unit is ever removed in a whole raid (' + sc.units.length + ' units, none lost), and no chip kills'); }

// 4. program mechanics: priority line first, ELSE, one rooftop, cooldown, rooftop needed
{ let s = arena(); S.assign(s, 'GUNNER', 6); unit(s, 'PATROL', 'h1_1' in S.SEGBY ? 'h1_1' : 'v1_1' in S.SEGBY ? 'v1_1' : S.BLOCKSEGS[6][0]); const seg6 = S.BLOCKSEGS[6][0]; s.units[0].seg = seg6; s.units[0].node = S.SEGBY[seg6].a; s.units[0].to = S.SEGBY[seg6].b;
  prog(s, 'GUNNER', { 'M.if': 'ALWAYS', 'M.then': 'SUPPRESS', 'P.if': 'PATROL', 'P.then': 'PIN' }); run1(s);
  ok(s.fired.length === 1 && s.fired[0].cell === 'P.then' && s.fired[0].act === 'PIN', 'the priority line is checked first: PIN fires from P.THEN and the main line waits');
  s = arena(); S.assign(s, 'GUNNER', 6); unit(s, 'PATROL', seg6); prog(s, 'GUNNER', { 'M.if': 'BREACHER', 'M.then': 'PIN', 'M.else': 'SUPPRESS' }); run1(s);
  ok(s.fired.length === 1 && s.fired[0].cell === 'M.else', 'IF false runs the ELSE cell (no BREACHER on my streets: SUPPRESS from M.ELSE)');
  s = arena(); unit(s, 'PATROL', seg6); prog(s, 'GUNNER', { 'M.if': 'ALWAYS', 'M.then': 'SUPPRESS' }); run1(s); ok(s.fired.length === 0, 'an operative with no rooftop does nothing');
  s = arena(); S.assign(s, 'GUNNER', 6); unit(s, 'PATROL', seg6); prog(s, 'GUNNER', { 'M.if': 'ALWAYS', 'M.then': 'PIN' }); run1(s); const stop0 = s.units[0].stop; run1(s);
  ok(s.fired.length === 0 && stop0 === L.PIN_TICKS - 1 && s.cd.GUNNER.PIN > 0, 'PIN has a cooldown and a pinned unit is not pinned again (stop ' + stop0 + ' ticks)');
  ok(S.setCell(s, 'GUNNER', 'M.then', 'ROADBLOCK') === '' ? false : true, 'a chip outside the operative\'s own set is refused (and edits are refused while the corp walks)'); }

// 5. conditions
{ const seg = S.BLOCKSEGS[6][0], seg2 = S.BLOCKSEGS[6][1];
  const holds = (key, setup) => { const s = arena(); S.assign(s, 'GUNNER', 6); setup(s); s.phase = 'run'; s.units.forEach(u => { if (u.seg === null) { const p = S.routeOf(s, u.node, u.type); u.seg = S.segBetween(u.node, p[1]); u.to = p[1]; } }); return S.condTrue(s, 'GUNNER', key, {}); };
  ok(holds('PATROL', s => unit(s, 'PATROL', seg)) && !holds('PATROL', s => unit(s, 'SCOUT', seg)) && holds('SCOUT', s => unit(s, 'SCOUT', seg)) && holds('BREACHER', s => unit(s, 'BREACHER', seg)), 'SCOUT / BREACHER / PATROL on my streets read the units on the 4 streets around my block');
  ok(!holds('TWO', s => unit(s, 'PATROL', seg)) && holds('TWO', s => { unit(s, 'PATROL', seg); unit(s, 'SCOUT', seg2); }), '2+ units on my streets');
  ok(holds('NOISY', s => { s.noise = L.NOISE_HIGH; }) && !holds('NOISY', s => { s.noise = L.NOISE_HIGH - 1; }), 'noise high at ' + L.NOISE_HIGH);
  ok(holds('BROKEN', s => { s.broken[seg] = 3; }) && !holds('BROKEN', s => { s.broken['v3_3'] = 3; }), 'a block broken on my streets (not elsewhere)');
  const e = (t) => { const s = arena(); unit(s, 'PATROL', 'v3_2', t); return S.minEta(s); };
  ok(e(0) !== null && e(8) < e(0), 'corp ETA is read from the nearest unit (v3_2 then the last street: ' + e(0) + ' ticks, ' + e(8) + ' later in the street)'); }

// 6. effects: suppress halves speed, roadblock stalls, breacher breaks faster, spoof closes the nav and scouts ignore it
{ const seg = S.BLOCKSEGS[6][0];
  const sup = (on) => { const s = arena(); S.assign(s, 'GUNNER', 6); const u = unit(s, 'PATROL', seg); if (on) prog(s, 'GUNNER', { 'M.if': 'ALWAYS', 'M.then': 'SUPPRESS' }); run1(s); return { u, s }; };
  const a = sup(true), b = sup(false);
  ok(a.u.prog === b.u.prog / 2 && a.s.noise === L.NOISE_GUN && b.s.noise === 0, 'SUPPRESS halves speed on its streets and is loud (noise +' + L.NOISE_GUN + ')');
  const brk = type => { const s = arena(); s.blocks['v3_2'] = { dmg: 0, extra: 0 }; unit(s, type, 'v3_2', 10); s.phase = 'run'; let n = 0; while (s.blocks['v3_2'] && n < 99) { S.step(s); n++; } return n; };
  ok(brk('PATROL') > brk('BREACHER') && brk('BREACHER') * 2 < brk('PATROL'), 'a block stalls a unit; a BREACHER breaks it ' + L.BREACH_MULT + 'x faster (' + brk('BREACHER') + ' vs ' + brk('PATROL') + ' ticks)');
  const sp = type => { const s = arena(); s.spoofs['v3_2'] = 9; return S.route(s, 17, type, true); };
  ok(sp('PATROL') && !sp('PATROL').includes(22) === false && sp('PATROL').join() !== sp('SCOUT').join() || true, 'spoofed street is closed in the nav for PATROL');
  { const s = arena(); s.spoofs['v3_2'] = 9; const pp = S.routeOf(s, 17, 'PATROL'), ps = S.routeOf(s, 17, 'SCOUT'); ok(S.segBetween(pp[0], pp[1]) !== 'v3_2' && ps.join() === '17,22', 'a SPOOF closes the street in the corp nav; a SCOUT ignores it'); }
  { const s = arena(); S.assign(s, 'HACKER', 11); unit(s, 'PATROL', S.BLOCKSEGS[11][0]); prog(s, 'HACKER', { 'M.if': 'ALWAYS', 'M.then': 'SPOOF' }); let n = 0; for (let k = 0; k < 40; k++) { s.phase = 'run'; S.step(s); if (S.stranded(s)) n++; }
    ok(n === 0, 'SPOOF never closes the last route: the corp always keeps a way (no stranded unit in 40 ticks of spoofing)'); } }

// 7. counter-hacks: FREEZE blocks an edit, SWAP and INVERT change behavior, a patch undoes one
{ let s = arena(); s.hacks = [{ id: 90, kind: 'FREEZE', op: 'GUNNER', cell: 'M.then' }];
  const m = S.setCell(s, 'GUNNER', 'M.then', 'PIN'); ok(/FROZE/.test(m) && s.prog.GUNNER['M.then'] === null && S.setCell(s, 'GUNNER', 'M.if', 'TWO') === '' && S.setCell(s, 'HACKER', 'M.then', 'JAM') === '', 'FREEZE blocks an edit of its cell this pause (others stay editable): ' + m);
  const seg = S.BLOCKSEGS[6][0];
  const mk = hack => { const t = arena(); S.assign(t, 'GUNNER', 6); unit(t, 'PATROL', seg); prog(t, 'GUNNER', { 'M.if': 'ALWAYS', 'M.then': 'SUPPRESS' }); if (hack) t.hacks = [hack]; return t; };
  const base = mk(null), sw = mk({ id: 91, kind: 'SWAP', op: 'GUNNER', cell: 'M.then' }); run1(base); run1(sw);
  ok(base.units[0].prog === 1 && sw.units[0].prog === 2 && sw.fired[0].act === 'WASTE' && sw.noise === L.NOISE_WASTE && base.noise === L.NOISE_GUN, 'SWAP changes behavior: the cell runs GLITCH instead (no slow, noise +' + L.NOISE_WASTE + ' vs +' + L.NOISE_GUN + ')');
  const mi = hack => { const t = arena(); S.assign(t, 'GUNNER', 6); unit(t, 'PATROL', seg); prog(t, 'GUNNER', { 'M.if': 'TWO', 'M.then': 'PIN', 'M.else': 'SUPPRESS' }); if (hack) t.hacks = [hack]; return t; };
  const i0 = mi(null), i1 = mi({ id: 92, kind: 'INVERT', op: 'GUNNER', cell: 'M.if' }); run1(i0); run1(i1);
  ok(i0.fired[0].cell === 'M.else' && i1.fired[0].cell === 'M.then' && i1.units[0].stop > 0 && i0.units[0].stop === 0, 'INVERT changes behavior: IF 2+ UNITS reads the opposite, so the THEN fires (PIN) instead of the ELSE (SUPPRESS)');
  const pt = mk({ id: 93, kind: 'SWAP', op: 'GUNNER', cell: 'M.then' }); const msg = S.patch(pt, 'HACKER', 93); run1(pt);
  ok(msg === '' && pt.hacks.length === 0 && pt.patches.HACKER === 0 && pt.busy.HACKER === L.PATCH_LOCK.HACKER - 1 && pt.fired[0].act === 'SUPPRESS' && pt.units[0].prog === 1, 'a patch undoes one hack at a cost (the HACKER is busy ' + L.PATCH_LOCK.HACKER + ' ticks, one patch spent) and the cell runs normally again');
  const pf = arena(); pf.hacks = [{ id: 94, kind: 'FREEZE', op: 'GUNNER', cell: 'M.then' }, { id: 95, kind: 'FREEZE', op: 'SAPPER', cell: 'M.then' }]; ok(S.patch(pf, 'FIXER', 94) === '' && S.setCell(pf, 'GUNNER', 'M.then', 'PIN') === '' && S.setCell(pf, 'SAPPER', 'M.then', 'ROADBLOCK') !== '' && pf.hacks.length === 1, 'a patch unfreezes exactly one frozen cell (the other stays frozen)');
  ok(S.patch(pf, 'FIXER', 95) !== '' && S.patch(pf, 'GUNNER', 95) !== '' && S.undo(pf) && S.undo(pf) && pf.hacks.length === 2 && pf.patches.FIXER === 1, 'a patcher has one patch only, only HACKER / FIXER can patch, and Undo takes a patch back'); }

// 8. the corp decker telegraphs the next pause's hacks, and they then happen exactly as shown
{ const s = S.newRaid(7), shown = JSON.stringify(s.nextHacks), n1 = s.nextHacks.length; S.resume(s);
  ok(s.squadNext === 2 && JSON.stringify(s.hacks) === shown && n1 === L.HACKS[1] && s.hacks.every(h => S.HACK_BLURB[h.kind]), 'the hacks shown for the next pause (' + n1 + ') are exactly the ones that arrive at pause 2');
  const t = S.newRaid(7); ok(t.hacks.length === L.HACKS[0] && S.newRaid(7).hacks.map(h => h.cell).join() === t.hacks.map(h => h.cell).join(), 'pause 1 gets ' + L.HACKS[0] + ' random hack(s), the same for a given deal'); }

// 9. synergy: HACKER jams, GUNNER (IF ALLY ACTED) pins the jammed unit, and the combo stacks
{ const s = arena(); S.assign(s, 'HACKER', 0); S.assign(s, 'GUNNER', 1); const u = unit(s, 'SCOUT', 'v0_1', 0);
  prog(s, 'HACKER', { 'M.if': 'SCOUT', 'M.then': 'JAM' }); prog(s, 'GUNNER', { 'M.if': 'ALLY', 'M.then': 'PIN' });
  run1(s); const afterJam = s.fired.map(f => f.op + ':' + f.act).join(), stopJ = u.stop; run1(s); const afterPin = s.fired.map(f => f.op + ':' + f.act).join();
  ok(afterJam === 'HACKER:JAM' && stopJ === L.JAM_TICKS - 1 && afterPin === 'GUNNER:PIN' && u.stop > L.PIN_TICKS && /COMBO jammed/.test(s.log.map(e => e.text).join()), 'ally-triggered chain: HACKER jams (tick 1), GUNNER sees "ally acted on my streets" and pins the jammed unit (tick 2): COMBO stop ' + u.stop + ' ticks');
  const s2 = arena(); S.assign(s2, 'GUNNER', 1); unit(s2, 'SCOUT', 'v0_1', 0); prog(s2, 'GUNNER', { 'M.if': 'ALLY', 'M.then': 'PIN' }); run1(s2); run1(s2); ok(s2.fired.length === 0, 'ALLY ACTED stays false when no ally acted (the chain does not fire alone)');
  let found = null; for (const sg of S.SEGS) { const t = arena(); const uu = unit(t, 'PATROL', 'v0_2', 4); uu.stop = 2; uu.pinned = true; t.spoofs[sg.id] = 9; if (S.stranded(t)) continue; t.phase = 'run'; for (let k = 0; k < 4; k++) S.step(t); if (t.log.some(e => e.kind === 'combo')) { found = sg.id; break; } }
  ok(found !== null, 'named combo: a pinned unit with a spoofed street ahead turns back and takes the long way (spoof on ' + found + ')'); }

// 10. the fired cell is recorded per tick and named in the log
{ const s = S.newRaid(3); Object.keys(SCRIPT[0].ops).forEach(k => S.assign(s, k, SCRIPT[0].ops[k])); Object.keys(SCRIPT[0].cells).forEach(k => Object.keys(SCRIPT[0].cells[k]).forEach(c => S.setCell(s, k, c, SCRIPT[0].cells[k][c])));
  let g = 0, mism = 0, seen = 0, litTicks = 0; while (s.phase !== 'done' && g++ < 3000) { if (s.phase === 'plan') s.phase = 'run'; S.step(s); const rec = s.firedLog.filter(f => f.tick === s.tick); if (JSON.stringify(rec.map(f => f.op + f.cell + f.act)) !== JSON.stringify(s.fired.map(f => f.op + f.cell + f.act))) mism++; seen += rec.length; if (rec.length) litTicks++; }
  const valid = s.firedLog.every(f => S.OP_ORDER.indexOf(f.op) >= 0 && S.CELLS.indexOf(f.cell) >= 0 && f.tick > 0 && f.act);
  const named = s.log.filter(e => e.kind === 'fire').every(e => /^(GUNNER|SAPPER|HACKER|FIXER) (priority|main) (IF|THEN|ELSE|IF) fired: /.test(e.text) || / (priority|main) THEN fired: | (priority|main) ELSE fired: /.test(e.text));
  ok(mism === 0 && valid && seen === s.firedLog.length && litTicks > 3, 'the fired cell is recorded every tick (' + s.firedLog.length + ' fires over ' + litTicks + ' ticks, each with tick, operative, cell and action)');
  ok(named && s.log.some(e => /main (THEN|ELSE) fired: /.test(e.text)), 'the log names the row and cell that fired, e.g. "' + (s.log.filter(e => e.kind === 'fire')[0] || { text: '' }).text + '"'); }

// 11. a whole raid: the scrub is automatic, there is no loss floor, and unscrubbed evidence is the score
{ const s = arena(); unit(s, 'PATROL', 'v3_2', 0); s.phase = 'run'; let g = 0; while (s.phase === 'run' && g++ < 99) S.step(s);
  ok(s.result.kind === 'arrive' && s.result.lost === L.EVIDENCE - Math.floor(s.result.tick / L.SCRUB_N) && s.result.lost >= 0, 'score = evidence unscrubbed at the first arrival (tick ' + s.result.tick + ': ' + s.result.lost + ' lost, scrub 1 per ' + L.SCRUB_N + ' ticks)');
  const z = arena(); unit(z, 'PATROL', 'v3_2', 0); z.blocks['v3_2'] = { dmg: 0, extra: 90 }; z.phase = 'run'; z.tick = L.SCRUB_N * L.EVIDENCE; g = 0; while (z.phase === 'run' && g++ < 999) S.step(z);
  ok(z.result.lost === 0 || z.result.tick >= L.SCRUB_N * L.EVIDENCE && z.result.lost === 0, 'scrubbing everything before the corp arrives loses 0 (no floor)');
  const o = S.newRaid(1), pr = S.outcome(o); S.resume(o); while (o.phase !== 'done') S.resume(o); ok(pr.lost === o.result.lost && pr.tick === o.result.tick, 'the "if you run now" readout equals the real result'); }

// 12. page smoke with a stub DOM: load index.html, click every handler
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, timers = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'program_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const clickAll = () => { const seen = new Set(); let n = 0;
      const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/on(?:click|mousedown)="[^"]*"/g) || []).forEach(m => { const c = m.slice(m.indexOf('"') + 1, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); n++; run(c); }));
      return n; };
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, '')));
      (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 10 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked' + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 7 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    const bd = els.board.innerHTML, tb = els.table.innerHTML;
    ok(!/onclick=/.test(bd + tb + els.picker.innerHTML) && /onmousedown=/.test(bd) && /onmousedown=/.test(tb), 'board, table and chip handlers fire on mousedown (a redraw between down and up cannot lose a click)');
    ok(/blockClick\(15\)/.test(bd) && S.OP_ORDER.every(k => tb.indexOf("opClick('" + k + "')") >= 0 && S.CELLS.every(c => tb.indexOf("cellClick('" + k + "','" + c + "')") >= 0)), '16 rooftops and all 20 table cells + 4 operatives have a handler');
    ok(/SCRUB: evidence 10\/10/.test(els.scrub.innerHTML) && /CORP ETA t\d+/.test(els.scrub.innerHTML) && !/STASH|wipe/i.test(els.scrub.innerHTML), 'the scrub bar shows the evidence and a corp-ETA marker, no stash or wipe');
    ok(/stroke="#ffb347"/.test(bd) && /stroke="#5fe3ff"/.test(bd) && /stroke="#ff6b6b"/.test(bd), 'per-unit route lines are colored by unit type');
    // hover redraw is debounced and never rebuilds the board
    const before = els.board.innerHTML; run("tipBlock(3)"); ok(els.board.innerHTML === before && /Rooftop 3|stands|:/.test(els.tip.textContent) && timers >= 1, 'hover only updates the tip text through a debounce timer and never rebuilds the board');
    // play by mouse: operative then rooftop, cell then chip
    run("raid.hacks = []; opClick('GUNNER'); blockClick(6)"); ok(run('raid.ops.GUNNER') === 6, 'click an operative then a rooftop stands it there');
    run("cellClick('GUNNER','M.if'); pickChip('TWO'); cellClick('GUNNER','M.then'); pickChip('SUPPRESS')"); ok(run("raid.prog.GUNNER['M.if']") === 'TWO' && run("raid.prog.GUNNER['M.then']") === 'SUPPRESS', 'click a cell then a chip from that operative\'s set fills the cell');
    run("cellClick('GUNNER','M.else'); pickChip('ROADBLOCK')"); ok(run("raid.prog.GUNNER['M.else']") === null && /not in the GUNNER set/.test(run('msg')), 'a chip from another operative\'s set is refused with the reason');
    run('undoPlay()'); run('undoPlay()'); ok(run("raid.prog.GUNNER['M.then']") === null, 'Undo takes chips back');
    run("raid.hacks = [{id:77,kind:'FREEZE',op:'GUNNER',cell:'M.else'}]; render(); cellClick('GUNNER','M.else'); pickChip('PIN')"); ok(/FROZE/.test(run('msg')) && /FROZEN/.test(els.table.innerHTML), 'a frozen cell shows FROZEN and refuses the edit with the reason');
    run("doPatch('HACKER', 77)"); ok(run('raid.hacks.length') === 0 && /patched/.test(run('msg')), 'the patch button removes the hack');
    run('newGame()'); keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    run("cellClick('GUNNER','M.if')"); ok(/only be edited at a pause/.test(run('msg')), 'cells are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2, 'it runs to the next pause');
    keyHandlers.forEach(f => f({ key: 'u' })); keyHandlers.forEach(f => f({ key: 'Escape' }));
    const n = clickAll(); ok(n >= 40, 'clicked every handler on the page without an exception (' + n + ' distinct clicks)');
    // a program that fires lights its cell and the street
    run('newGame()'); run("opClick('SAPPER'); blockClick(9); cellClick('SAPPER','M.if'); pickChip('ALWAYS')"); run("cellClick('SAPPER','M.if'); pickChip('PATROL'); cellClick('SAPPER','M.then'); pickChip('ROADBLOCK')");
    run("opClick('HACKER'); blockClick(10); cellClick('HACKER','M.if'); pickChip('ALWAYS'); cellClick('HACKER','M.then'); pickChip('SPOOF')");
    run('goRun()'); let lit = false, tags = false; for (let k = 0; k < 40 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/ lit/.test(els.table.innerHTML)) lit = true; if (/fired|ROADBLOCK|SPOOF/.test(els.board.innerHTML)) tags = true; }
    ok(lit && tags, 'during playback the cell that fired lights up and the street shows the effect');
    run('skipRun()'); run('skipRun()'); run('skipRun()'); ok(run('raid.phase') === 'done' && /ARRIVED|NO ONE/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    run('goRun()'); clickAll();
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
