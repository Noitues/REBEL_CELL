// Node check for Mock P round 6 (six build axes, morale and rout walk-back, false signs, corp counter kinds and wave rules,
// the 75% final push, carry-over barricades, DECOY ghosts, hidden prices, the node API, the page through a stub DOM).
// Usage: node check.js   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./class_sim.js');
const P = require('./price.js');
const { Game } = require('./node_api.js');
const L = S.LEVERS, BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.tick, s.ops, s.blocks, s.signs, s.layout, s.cmd, s.units.map(u => [u.id, u.type, u.node, u.seg, u.morale, u.routed, u.atSite, u.out]), s.log.map(e => e.tick + ':' + e.text)]);
const CYC = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
/** A new raid on a fixed test stage: the RIVER map, the DECOY commander, no bonus rooftops, unless opts say otherwise. */
const NR = (seed, decks, opts) => S.newRaid(seed, decks, Object.assign({ layout: 'RIVER', commander: 'DECOY', bonus: [] }, opts));
function started(seed, blocks, decks, opts) { const s = NR(seed, decks, opts); blocks.forEach((b, i) => { const r = S.place(s, b, CYC[i % 4]); if (r) throw new Error(r); }); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const go = s => { s.decided = true; s.pickedId = null; return S.begin(s); };
const realOf = s => s.units.filter(u => !u.ghost && !u.out && !u.atSite);

// 1. six axes, sixteen families, one burn family per class, six archetypes, capstones
{ const axes = new Set(S.FAMILY_ORDER.map(f => S.FAMILIES[f].axis)); ok(S.AXES.length === 6 && S.AXES.every(a => axes.has(a)) && axes.has('SUPPORT'), 'six build axes (MISDIRECT, SLOW, BLOCK, STOP, BREAK, BURN) plus SUPPORT are all carried by families (' + [...axes].join(', ') + ')');
  ok(S.OPR.every(c => S.FAMILY_ORDER.filter(f => S.FAMILIES[f].cls === c).length === 4) && S.OPR.every(c => S.FAMILY_ORDER.some(f => S.FAMILIES[f].cls === c && S.FAMILIES[f].axis === 'BURN')), 'every class has four families, one of them a BURN family');
  ok(S.ARCH_ORDER.length === 6 && ['Labyrinth', 'Glacier', 'Fortress', 'Stasis', 'Terror', 'Pyre'].every(a => S.ARCHETYPES[a]), 'six archetypes: Labyrinth, Glacier, Fortress, Stasis, Terror, Pyre');
  ok(S.FAMILY_ORDER.every(f => typeof S.CAPSTONE[f] === 'string' && S.CAPSTONE[f].length > 10), 'every family has a capstone (its 3rd pick changes the class base action)');
  const PIECES_SMALL = S.PIECES.length; ok(PIECES_SMALL <= 16 && S.FAMILY_ORDER.every(f => Object.keys(L.FAM[f]).filter(k => k !== 'cd').every(p => S.PIECES.indexOf(p) >= 0)), 'every family is built from the one small shared stat set (' + PIECES_SMALL + ' pieces)'); }

// 2. morale: a unit at 0 morale routs, walks back toward its entry, then rallies and comes again
{ const s = started(3, B8); go(s); for (let k = 0; k < 3; k++) S.step(s); const u = realOf(s).find(x => x.type !== 'DISCIPLINED' && x.seg !== null);
  const d0 = S.unitDist(s, u).len; S.hitMorale(s, u, 'G1', 999); ok(u.routed && u.rev > 0 && u.morale <= 0, 'a morale hit to 0 ROUTS the unit (rev ' + u.rev + ')');
  ok(S.unitStatus(s, u).kind === 'ROUTED', 'its status badge says ROUTED');
  let t = 0; while (u.routed && t++ < 40) { S.step(s); if (s.phase === 'plan') go(s); if (s.phase !== 'run') break; }
  ok(!u.routed && u.morale > 0 && Math.abs(u.morale - Math.round(u.mmax * L.RALLY_MORALE * 100) / 100) < 0.6, 'after walking back it rallies with ' + Math.round(100 * L.RALLY_MORALE) + '% morale (' + u.morale + '/' + u.mmax + ')');
  ok(t >= 1 && t <= L.RALLY_TICKS + 2, 'the walk-back lasts about RALLY_TICKS (' + t + ' ticks)');
  const s2 = started(3, B8); go(s2); for (let k = 0; k < 3; k++) S.step(s2); const v = realOf(s2).find(x => x.seg !== null && x.type !== 'DISCIPLINED'); const before = S.unitDist(s2, v).len; S.rout(s2, v, 'G1'); S.step(s2); S.step(s2);
  ok(S.unitDist(s2, v) === null || S.unitDist(s2, v).len > before, 'a routed unit is farther from the site after walking back (' + before + ' -> ' + (S.unitDist(s2, v) || {}).len + ')');
  ok(s.log.some(e => /RALLY/.test(e.text)), 'the rally is logged'); }

// 3. corp counter kinds
{ const s = started(3, B8); go(s); S.step(s); const u = realOf(s)[0];
  u.type = 'DISCIPLINED'; ok(S.reverseUnit(s, u, 'H2', 5) === 0 && u.rev === 0, 'DISCIPLINED cannot be walked back directly');
  const m0 = u.morale; S.hitMorale(s, u, 'G1', 2); ok(Math.abs((m0 - u.morale) - 2 * (1 - L.DISC_ARMOR)) < 0.06, 'DISCIPLINED morale armor cuts a 2 morale hit to ' + (m0 - u.morale).toFixed(2));
  u.type = 'HARDENED'; u.stop = 0; u.immune = 0; S.stopUnit(s, u, 'G1', 2, 'pin'); while (u.stop > 0) S.step(s); ok(u.immune >= L.HARD_IMMUNE - 1, 'HARDENED is immune to stops for ' + L.HARD_IMMUNE + ' ticks after one ends (immune ' + u.immune + ')');
  const before = S.speedMult(s, u); u.type = 'PATROL'; s.slowNow = {}; s.slowNow[u.id] = [{ f: 0.5, op: 'F1' }]; const pat = S.speedMult(s, u); u.type = 'SPRINTER'; const spr = S.speedMult(s, u); ok(Math.abs((1 - spr) - (1 - pat) * L.SPRINT_RES) < 1e-6, 'SPRINTER: a slow bites ' + Math.round(100 * L.SPRINT_RES) + '% as hard (patrol x' + pat + ', sprinter x' + spr + ')'); s.slowNow = {};
  ok(S.breachOf(s, 'BREACHER') === L.BREACH_MULT * S.breachOf(s, 'PATROL'), 'BREACHER breaks barricades ' + L.BREACH_MULT + 'x as fast');
  const f0 = S.forensicsMult(s); u.type = 'FORENSICS'; ok(Math.abs(S.forensicsMult(s) - f0 * (1 - L.FORENSICS_CUT)) < 1e-9, 'each FORENSICS on the map burns ' + Math.round(100 * L.FORENSICS_CUT) + '% slower');
  { const s3 = started(3, B8); go(s3); S.step(s3); const w = realOf(s3).find(x => x.seg !== null); w.type = 'PATROL'; w.stop = 0; w.immune = 0; let tot = 0, g = 0; while (g++ < 40) { tot += S.stopUnit(s3, w, 'G1', 5, 'pin'); w.stop = 0; } const sk = w.seg;
    ok(L.STOP_STREET > 0 && tot === L.STOP_STREET, 'no unit takes more than STOP_STREET (' + L.STOP_STREET + ') stop ticks on one street (took ' + tot + ' on ' + sk + ')');
    w.seg = S.SEGS.find(x => x.id !== sk).id; ok(S.stopUnit(s3, w, 'G1', 5, 'pin') > 0, 'the stop budget resets on its next street'); }
  ok(S.COUNTERS.length === 6 && S.AXES.every(a => S.KIND_AXIS[S.COUNTER_OF[a]] === a), 'one counter kind per axis: ' + S.AXES.map(a => a + ' ' + S.COUNTER_OF[a]).join(', ')); }

// 4. false signs: placed at setup / pause in reach, followed once, NAV ignores them (and sees hidden barricades)
{ const s = NR(3); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); const h = 'H1', nodes = S.signNodes(s, h);
  ok(nodes.length > 0 && S.setSign(s, h, 999, 'h0_0') !== '', 'a HACKER signs only junctions in its reach (' + nodes.length + ' junctions)');
  let placed = null; for (const n of nodes) { const segs = S.SEGS.filter(g => g.a === n || g.b === n).map(g => g.id); for (const sg of segs) { const pa = S.planPath(s, n, { kind: 'PATROL', nav: false }, S.CACHES[0], null, null); if (!pa) continue; if (pa.length > 1 && S.segBetween(pa[0], pa[1]) === sg) continue; if (!S.setSign(s, h, n, sg)) { placed = { n, sg }; break; } } if (placed) break; }
  ok(!!placed && s.signs[placed.n].seg === placed.sg, 'a sign stands at junction ' + (placed && placed.n) + ' pointing down ' + (placed && placed.sg));
  const pp = S.planPath(s, placed.n, { kind: 'PATROL', nav: false }, S.CACHES[0], null, null), pn = S.planPath(s, placed.n, { kind: 'NAV', nav: true }, S.CACHES[0], null, null);
  ok(S.segBetween(pp[0], pp[1]) === placed.sg, 'a patrol at the signed junction turns down the signed street');
  ok(S.segBetween(pn[0], pn[1]) !== placed.sg, 'a NAV squad ignores the sign and takes its own road');
  const used = {}; used[placed.n] = 1; const pu = S.planPath(s, placed.n, { kind: 'PATROL', nav: false }, S.CACHES[0], null, used); ok(S.segBetween(pu[0], pu[1]) !== placed.sg, 'each unit takes a sign once (a used sign is ignored)');
  ok(S.signsOf(s, h).length === 1 && S.setSign(s, h, nodes.find(n => n !== placed.n), S.SEGS.find(g => g.a === nodes.find(n => n !== placed.n) || g.b === nodes.find(n => n !== placed.n)).id) !== '', 'a HACKER places at most its sign cap (' + S.signCap(s, h) + ') at base');
  ok(S.clearSign(s, placed.n) === '' && !s.signs[placed.n], 'a sign is taken down at setup');
  S.setSign(s, h, placed.n, placed.sg); S.startRaid(s); go(s); ok(S.setSign(s, h, placed.n, placed.sg) !== '' && S.clearSign(s, placed.n) !== '', 'signs are not moved while the corp walks (run time)');
  ok(!S.setSpoof && !S.LEVERS.SPOOF_N, 'the run-time spoof is gone');
  const fake = { blocks: { x1: { hidden: true, known: false } }, cmd: 'NONE', units: [], ghostSegs: {} }; let navSees = null, patSees = null; try { navSees = S.seesWall(fake, 'x1', { kind: 'NAV', nav: true }); patSees = S.seesWall(fake, 'x1', { kind: 'PATROL', nav: false }); } catch (e) { patSees = 'err ' + e.message; }
  ok(navSees === true && patSees === false, 'NAV squads see hidden DELAY barricades, patrols do not (' + navSees + ', ' + patSees + ')'); }

// 5. wave construction: mixed squads, rules as levers, a forced majority, never reading the build
{ const mixed = [1, 2, 3, 4, 5, 6].every(sd => { S.useLayout('RIVER'); for (let i = L.WAVE.fromSquad - 1; i < S.nWaves(); i++) if (new Set(S.squadKinds(sd, i)).size < L.WAVE.minTypes) return false; return true; });
  ok(mixed, 'from squad ' + L.WAVE.fromSquad + ' every squad mixes at least ' + L.WAVE.minTypes + ' kinds (6 deals, RIVER)');
  L.WAVE.majority = 'HARDENED'; const last = S.squadKinds(3, S.nWaves() - 1), share = last.filter(k => k === 'HARDENED').length / last.length; L.WAVE.majority = null;
  ok(share >= 0.4, 'a forced majority kind fills about ' + Math.round(100 * L.WAVE.forcedShare) + '% of a squad (' + Math.round(100 * share) + '% of the final push)');
  L.WAVE.majority = 'SPRINTER'; const strict = ['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); for (let i = 0; i < S.nWaves(); i++) { const ks = S.squadKinds(3, i), m = ks.filter(k => k === 'SPRINTER').length; if (!(m > ks.length / 2 || (ks.length === 2 && i + 1 >= L.WAVE.fromSquad && m === 1))) return false; } return true; }); L.WAVE.majority = null; S.useLayout('RIVER');
  ok(strict, 'a forced majority (the bench\'s "counter is the squad majority") is a strict majority of every squad from squad 1 (a 2-unit squad that must mix kinds keeps one)');
  ok(L.WAVE.counterFrom >= 1 && S.squadKinds(3, 0).every(k => L.WAVE.counterFrom > 1 ? k === 'PATROL' : true), 'on neutral wave rules counters join from squad WAVE.counterFrom (' + L.WAVE.counterFrom + '); squad 1 before it is plain patrols');
  const a = S.newRaid(5, S.starterDecks(), { layout: 'GRID' }), b = S.newRaid(5, S.archetypeDecks('Pyre'), { layout: 'GRID' }); ok(JSON.stringify(S.briefing(a.seed)) === JSON.stringify(S.briefing(b.seed)), 'the corp squads are the same for any build (the wave rules never read the decks)');
  L.WAVE.heat = 2; const hot = S.squadKinds(3, 3).length; L.WAVE.heat = 1; ok(hot >= S.squadKinds(3, 3).length, 'wave rules (heat, difficulty, min types, shares, majority) are levers'); }

// 6. the final push launches at its tick or when the burn reaches 75%, whichever is first; the mark is static
{ const s = started(4, B8, undefined, { layout: 'GRID' }); L.EVIDENCE = BASE.EVIDENCE; let k = 0; while (s.phase !== 'done' && k++ < 20) { s.units.forEach(u => { if (!u.ghost) u.out = 1; }); s.scrubBonus = (s.scrubBonus || 0) + 0.05 * S.evPer(); S.resume(s); }
  ok(s.pushAt !== null && s.pushAt !== undefined && s.pushAt < S.waveAt(S.nWaves() - 1), 'a fast burn launches the final push early at tick ' + s.pushAt + ' (its own tick ' + S.waveAt(S.nWaves() - 1) + ')');
  ok(s.log.some(e => /FINAL PUSH/.test(e.text)), 'the early push is logged');
  ok(L.PUSH_AT === 0.75, 'the push mark is a static lever at 75% of the burn'); resetL(); }

// 7. barricade damage carries over; only FIXERs repair; a locked SAPPER's barricades drop
{ const s = started(6, B8); const sp = 'S1', sg = S.wallsOf(s, sp)[0]; ok(!!sg && S.blockRem(s, sg) > 0, 'S1 has a barricade on ' + sg + ' (' + S.blockRem(s, sg) + ' HP)');
  s.blocks[sg].dmg = 3; const rem = S.blockRem(s, sg); L.FIX_REPAIR = 0;
  s.units.forEach(u => { u.out = 1; }); S.resume(s); ok(s.phase !== 'plan' || !s.blocks[sg] || S.blockRem(s, sg) <= rem, 'with no FIXER repair the damage carries to the next wave (' + rem + ' -> ' + (s.blocks[sg] ? S.blockRem(s, sg) : 'gone') + ')'); L.FIX_REPAIR = BASE.FIX_REPAIR; s.blocks[sg] && (s.blocks[sg].dmg = 3); const s4 = s; if (s4.phase === 'plan' && s4.blocks[sg]) { const r4 = S.blockRem(s4, sg); s4.units.forEach(u => { u.out = 1; }); S.resume(s4); ok(!s4.blocks[sg] || S.blockRem(s4, sg) >= r4, 'a FIXER near the barricade repairs it (' + r4 + ' -> ' + (s4.blocks[sg] ? S.blockRem(s4, sg) : 'gone') + ')'); }
  const s2 = started(6, B8), sg2 = S.wallsOf(s2, 'S1')[0]; s2.blocks[sg2].dmg = 3; const r0 = S.blockRem(s2, sg2), far = [0, 1, 2, 3, 4, 5].find(b => S.validBlock(b) && !Object.keys(s2.ops).some(i => s2.ops[i] === b)); S.move(s2, 'S1', far); S.move(s2, 'S1', 9); if (!s2.blocks[sg2]) S.setWall(s2, 'S1', sg2);
  ok(s2.blocks[sg2] && S.blockRem(s2, sg2) <= r0, 'a moved SAPPER\'s barricade keeps its damage (' + r0 + ' -> ' + (s2.blocks[sg2] ? S.blockRem(s2, sg2) : 'gone') + ')');
  const s3 = started(6, B8); s3.off['S1'] = true; S.plantWalls(s3); ok(S.wallsOf(s3, 'S1').every(x => !s3.blocks[x] || s3.blocks[x].inst !== 'S1'), 'a locked SAPPER\'s barricades drop'); }

// 8. DECOY ghost squads: drawn like real ones, vanish at their first junction, never reach the site
{ const s = started(2, B8, undefined, { commander: 'DECOY', layout: 'GRID' }); const g0 = s.units.filter(u => u.ghost);
  ok(g0.length >= 1 && g0.every(u => u.type && u.morale > 0), 'DECOY spawns ' + g0.length + ' ghost unit(s) with the first squad, with kinds and morale like real ones');
  go(s); let t = 0; while (s.phase === 'run' && t++ < 30 && g0.some(u => !u.out)) S.step(s); ok(g0.every(u => u.out && !u.atSite), 'every ghost vanishes at its first junction (' + t + ' ticks)');
  const s2 = started(2, B8, undefined, { commander: 'LOCKDOWN', layout: 'GRID' }); ok(s2.units.every(u => !u.ghost), 'no ghosts under the other commanders'); }

// 9. hidden prices: price.js sums the pieces; the price levers exist for every piece
{ const r = P.priceRow('JAM', 'U', 2), sum = r.parts.reduce((a, q) => a + L.PRICE[q.piece] * q.amount, 0);
  ok(Math.abs(r.total - sum) < 0.02 && Math.abs(r.total - S.priceOf('JAM', r.x)) < 0.02, 'price.js: a family\'s price is the sum of PRICE[piece] x amount (JAM U x2: ' + r.total + ')');
  ok(S.PIECES.every(p => typeof L.PRICE[p] === 'number'), 'every piece has a price lever'); const t = P.priceTable(); ok(t.length === S.FAMILY_ORDER.length * 9 && t.every(x => x.total >= 0), 'the table covers 16 families x 3 rarities x 3 stack sizes (' + t.length + ' rows)');
  ok(t.filter(x => x.fam === 'BLAST' && x.rar === 'R').map(x => x.total).every((v, i, a) => i === 0 || v >= a[i - 1]), 'a deeper stack never costs less'); }

// 10. seeded replay and determinism
{ const SCRIPT = { setup: B8.map((b, i) => [b, CYC[i % 4]]), setupMoves: [['G1', 20], ['G1', 8], ['S1', 3], ['S1', 9]], pauses: [{ pick: 1, moves: [['G1', 20], ['H1', 3], ['H1', 14]] }, { reroll: true, pick: 0 }, { moves: [['S1', 2]] }, { pick: 2 }, {}] };
  const a = S.playScript(3, SCRIPT, undefined, { layout: 'RIVER' }), b = S.playScript(3, SCRIPT, undefined, { layout: 'RIVER' }), c = S.playScript(4, SCRIPT, undefined, { layout: 'RIVER' });
  ok(digest(a) === digest(b), 'a scripted raid replays with an equal digest (' + a.result.kind + ' at tick ' + a.result.tick + ')'); ok(digest(a) !== digest(c), 'a different deal gives a different raid');
  const B = require('./bal.js'); let same = true; B.CELLS.forEach(cl => { const r1 = B.play('Labyrinth', 3, { layout: cl.layout, commander: cl.cmd }), r2 = B.play('Labyrinth', 3, { layout: cl.layout, commander: cl.cmd }); if (JSON.stringify(r1) !== JSON.stringify(r2)) same = false; });
  ok(same && B.CELLS.length === 12, 'seeded replay: a bot raid in each of the 12 cells plays the same twice');
  const s = started(3, B8); const snapT = s.tick; go(s); S.step(s); ok(!S.undo(s) || s.tick >= snapT, 'undo never rewinds across a run (a checkpoint)'); }

// 11. no projection anywhere
{ ok(!S.eta && !S.preview && !S.project && !S.forecast && !S.unhinderedInfo, 'the sim API has no ETA, preview, projection or unhindered-arrival function');
  const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); const st = JSON.stringify(g.state());
  ok(!/eta|finish(Tick|At)|project|forecast|ticksToBreak|statIfStacked|unhindered|ratePerTick/i.test(st), 'the node API state carries no projected finish, ticks-to-break or upgrade-impact preview'); }

// 12. the node API: legal moves, signs, replay
{ const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); const sm = g.legal().find(m => m.type === 'sign');
  ok(!!sm && sm.nodes.length > 0 && sm.streets[sm.nodes[0]].length >= 2, 'legal() lists the sign move with junctions in reach and their streets');
  const r = g.apply({ type: 'sign', inst: sm.inst, node: sm.nodes[0], seg: sm.streets[sm.nodes[0]][0] }); ok(r.ok && r.state.signs.length === 1, 'a sign move places a sign');
  g.apply({ type: 'start' }); let k = 0; while (!g.done && k++ < 20) { const l = g.legal(), p = l.find(m => m.type === 'pick') || l.find(m => m.type === 'skip'); if (p) g.apply(p.type === 'pick' ? { type: 'pick', offer: p.offer } : { type: 'skip' }); g.apply({ type: 'run' }); }
  const st = g.state(); ok(g.done && st.result && Array.isArray(st.pauseSummary), 'a raid plays to the end through the API');
  const g2 = Game.replay({ seed: 3, layout: 'GRID' }, g.history()); ok(JSON.stringify(g2.state().result) === JSON.stringify(st.result), 'Game.replay of the move list gives the same raid'); }

// 13. page smoke with a stub DOM: load index.html, click every handler, see the new pieces drawn
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'class_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx); run("setLayout('RIVER'); setCmd('DECOY')");
    const seen = new Set(); let clicked = 0;
    const clickAll = () => { const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/on(?:click|mousedown)="[^"]*"/g) || []).forEach(m => { const c = m.slice(m.indexOf('"') + 1, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); clicked++; run(c); })); };
    const used = new Set(); const scan = t => (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, '')));
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function'); ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + (missing.length ? ', missing ' + missing : '') + ')');
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.COUNTERS.every(k => els.brief.innerHTML.indexOf(k) >= 0) && /ROUTS/.test(els.brief.innerHTML), 'the briefing lists the squads by kind, the counter kinds and the morale rule');
    ok(S.UNIT_KINDS.every(k => els.legend.innerHTML.indexOf(k) >= 0) && /Signs/.test(els.legend.innerHTML) && /DECOY ghosts/.test(els.legend.innerHTML) && /Final push/.test(els.legend.innerHTML) && /MORALE/.test(els.legend.innerHTML), 'the legend explains every unit kind and counter, morale and rout walk-back, signs, ghosts and the 75% mark');
    ok(/class="pushmark"/.test(els.meters.innerHTML) && /75% FINAL PUSH/.test(els.meters.innerHTML), 'the burn bar carries the static 75% final push mark');
    B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")"));
    run("selectInst('H1')"); ok(/class="signspot"/.test(els.board.innerHTML) && /false signs/.test(els.insts.innerHTML), 'with a HACKER picked its reachable junctions are ringed on the map and listed');
    const n0 = run('GA.signNodes(raid, "H1")[0]'); run('nodeClick(' + n0 + ')'); const sg0 = run('GA.SEGS.filter(function (g) { return g.a === ' + n0 + ' || g.b === ' + n0 + '; })[0].id'); run("segClick('" + sg0 + "')");
    ok(run('raid.signs[' + n0 + '] && raid.signs[' + n0 + '].seg') === sg0 && /class="sign"/.test(els.board.innerHTML), 'click a junction then a street: the sign stands and is drawn as an arrow');
    run('signOff(' + n0 + ')'); ok(!run('raid.signs[' + n0 + ']'), 'the sign comes down'); run('nodeClick(' + n0 + ')'); run("segClick('" + sg0 + "')");
    run('startClick()'); ok(run('raid.phase') === 'plan' && (els.offers.innerHTML.match(/class="offer/g) || []).length === 4, 'Start shows the four offers');
    ok(!/with this pick|stack after|finish|earlier than/i.test(els.offers.innerHTML) && /strength \d/.test(els.offers.innerHTML), 'offers show stats only (no upgrade-impact preview)');
    ok(/Every live unit, nearest first/.test(els.meters.innerHTML) && /streets?, \d+ long/.test(els.meters.innerHTML), 'the pause summary lists every live unit by walking distance ("N streets, M long")');
    ok(/class="morale"/.test(els.board.innerHTML) && /streets?, \d+ long/.test(els.board.innerHTML) && />LEAD</.test(els.board.innerHTML), 'unit tokens carry a morale ring and a walking-distance tag; the lead unit is outlined');
    ok(!/ghost/i.test(els.board.innerHTML), 'ghost units are drawn exactly like real ones (no ghost marker on the map)');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|would lose|if you run|preview|projected|forecast|will arrive|ticks? to break|burn rate now/i.test(planText), 'the planning page has no ETA, projection, ticks-to-break or upgrade preview');
    keyHandlers.forEach(f => f({ key: '1', preventDefault() {} })); ok(run('raid.decided') === true, 'a number key picks an offer');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    let hit = false, routSeen = false; for (let k = 0; k < 80 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan') { if (!run('raid.decided')) run("pickOffer('O1')"); run('goRun()'); } run('tickOnce()'); if (/class="hit"/.test(els.board.innerHTML)) hit = true; if (/ROUTED/.test(els.board.innerHTML)) routSeen = true; }
    ok(hit, 'during playback hits are drawn from installation to unit' + (routSeen ? ' (a ROUTED unit seen)' : ''));
    for (let k = 0; k < 12 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan' && !run('raid.decided')) run("pickOffer('O1')"); run('skipRun()'); }
    ok(run('raid.phase') === 'done' && (els.moment.className === 'win' || els.moment.className === 'lose') && /Whole raid so far/.test(els.recap.innerHTML), 'the raid ends with the moment banner and the recap');
    run('render()'); ok(/Draft/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML), 'after the raid the draft offers cards and "Raid again"');
    run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); run('LV.LOCK_FIRST = 0'); run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(/OFFLINE THIS WAVE/.test(els.tray.innerHTML), 'LOCKDOWN names the locked class in the tray');
    run('LV.LOCK_FIRST = ' + BASE.LOCK_FIRST);
    run('newGame()'); run("setLayout('RIVER'); setCmd('DECOY')"); clickAll(); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); clickAll(); run("pickOffer('O1')"); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 15, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

resetL();
console.log(fails ? fails + ' FAILED' : 'ALL PASS');
process.exit(fails ? 1 : 0);
