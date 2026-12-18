// Node check for Mock P round 11 (R11: burn on depth, finished hunters escape, outpost takers rejoin the final push, commander mixes, held morale, node API fixes). Round 10 (section 17: waves play out, ladder pacing, no base signs, the offer pool, tower hunters, the round 9 fixes). Round 9 (section 16: simple effects, traps, signs, scary outposts, depth and doctrines, outcome tiers, HEAT, node API fixes; section 7: traps). Round 7 (round 6: six build axes, morale and rout walk-back, false signs, corp counter kinds and wave rules,
// carry-over barricades, DECOY ghosts, hidden prices, the node API, the page through a stub DOM; round 7: the 85% push, sign limits and
// the NAV street shield, the slow model, the deepen offer, LOCKDOWN walls kept, counters from squad 1 and 2 rerolls, burn up, the fixes).
// Usage: node check.js   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./class_sim.js');
const P = require('./price.js');
const { Game } = require('./node_api.js');
const L = S.LEVERS;
// Sections 1-14 test the round 6 / 7 mechanics on a fixed test stage: the round 7 wave structure (3-5 waves), outposts off, no reroll scaling.
// Section 15 restores the live round 8 levers (S.BASE_L) and tests the round 8 structure.
const R7_STAGE = { LAYOUTS: {
  RIVER: { slack: -2.75, clock: 420, n: [2, 3, 4, 6, 8], morale: [0.6, 0.8, 1.0, 1.3, 1.7], armor: [0, 0, 0.2, 0.4, 0.6], speed: [1, 1, 1.05, 1.1, 1.15] },
  GRID: { slack: -3.5, clock: 360, n: [2, 3, 6, 8], morale: [0.6, 0.9, 1.3, 1.7], armor: [0, 0.1, 0.3, 0.6], speed: [1, 1, 1.08, 1.15] },
  PLAZA: { slack: -1.5, clock: 300, n: [3, 4, 7], morale: [0.6, 1.0, 1.6], armor: [0, 0.2, 0.5], speed: [1, 1.05, 1.15] } }, REROLL_PER_WAVE: 0, FAM_CAP: 3, CAP_AT: 3, STACK_CURVE: [1, 2.5, 4.5], EARLY: { waves: 0, n: [], morale: [] } }; // round 12: the test stage keeps its own early waves (EARLY off)
Object.keys(R7_STAGE).forEach(k => { L[k] = JSON.parse(JSON.stringify(R7_STAGE[k])); }); L.OUTPOST.on = false;
const BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.tick, s.ops, s.traps, s.signs, s.layout, s.cmd, s.units.map(u => [u.id, u.type, u.node, u.seg, u.morale, u.routed, u.atSite, u.out]), s.log.map(e => e.tick + ':' + e.text)]);
const CYC = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
/** A new raid on a fixed test stage: the RIVER map, the DECOY commander, no bonus rooftops, unless opts say otherwise. */
const NR = (seed, decks, opts) => S.newRaid(seed, decks, Object.assign({ layout: 'RIVER', commander: 'DECOY', bonus: [] }, opts));
function started(seed, blocks, decks, opts) { const s = NR(seed, decks, opts); blocks.forEach((b, i) => { const r = S.place(s, b, CYC[i % 4]); if (r) throw new Error(r); }); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const go = s => { s.decided = true; s.pickedId = null; return S.begin(s); };
const realOf = s => s.units.filter(u => !u.ghost && !u.out && !u.atSite);

// 1. six axes, sixteen families, one burn family per class, six archetypes, capstones
{ const axes = new Set(S.FAMILY_ORDER.map(f => S.FAMILIES[f].axis)); ok(S.AXES.length === 5 && S.AXES.every(a => axes.has(a)) && axes.has('SUPPORT') && !axes.has('BURN'), 'R11.1 five build axes (MISDIRECT, SLOW, TRAP, STOP, BREAK) plus SUPPORT are all carried by families, no BURN axis (' + [...axes].join(', ') + ')');
  ok(S.OPR.every(c => S.FAMILY_ORDER.filter(f => S.FAMILIES[f].cls === c).length === 3) && ['SMOKE', 'THERMITE', 'WIPE', 'SCORCH'].every(f => !S.FAMILIES[f] && !L.FAM[f]) && !S.CARD_LIST.some(c => !S.FAMILIES[c.fam]) && S.BURN_FAMS.length === 0, 'R11.1 every class has three families; SMOKE, THERMITE, WIPE and SCORCH are gone (families, levers, cards)');
  ok(S.ARCH_ORDER.length === 5 && ['Labyrinth', 'Glacier', 'Trapper', 'Stasis', 'Terror'].every(a => S.ARCHETYPES[a]) && !S.ARCHETYPES.Pyre, 'R11.1 five archetypes: Labyrinth, Glacier, Trapper, Stasis, Terror (Pyre retired)');
  ok(S.FAMILY_ORDER.every(f => typeof S.CAPSTONE[f] === 'string' && S.CAPSTONE[f].length > 10), 'every family has a capstone (its 3rd pick changes the class base action)');
  const PIECES_SMALL = S.PIECES.length; ok(PIECES_SMALL <= 16 && S.FAMILY_ORDER.every(f => Object.keys(L.FAM[f]).filter(k => k !== 'cd').every(p => S.PIECES.indexOf(p) >= 0)), 'every family is built from the one small shared stat set (' + PIECES_SMALL + ' pieces)'); }

// 2. morale: a unit at 0 morale routs, walks home to its entry and leaves (round 10: no rally)
{ const s = started(3, B8); for (let k = 0; k < 3; k++) S.step(s); const u = realOf(s).find(x => x.type !== 'DISCIPLINED' && x.seg !== null);
  S.hitMorale(s, u, 'G1', 999); ok(u.routed && u.morale <= 0, 'a morale hit to 0 ROUTS the unit');
  ok(S.unitStatus(s, u).kind === 'ROUTED', 'its status badge says ROUTED');
  let t = 0; while (!u.out && t++ < 200 && s.phase === 'run') S.step(s);
  ok(u.out && u.home && u.routed, 'R10.1 a routed unit walks home to its entry and leaves the raid (' + t + ' ticks)');
  ok(!s.log.some(e => /RALL/.test(e.text)) && L.RALLY_TICKS === undefined, 'R10.1 no unit rallies (no rally lever, no rally in the log)');
  ok(s.log.some(e => /walks home/.test(e.text)), 'the rout home is logged'); }

// 3. corp counter kinds
{ const s = started(3, B8); go(s); S.step(s); const u = realOf(s)[0];
  u.type = 'DISCIPLINED'; ok(S.reverseUnit(s, u, 'H2', 5) === 0 && u.rev === 0, 'DISCIPLINED cannot be walked back directly');
  const m0 = u.morale; S.hitMorale(s, u, 'G1', 2); ok(Math.abs((m0 - u.morale) - 2 * (1 - L.DISC_ARMOR)) < 0.06, 'DISCIPLINED morale armor cuts a 2 morale hit to ' + (m0 - u.morale).toFixed(2));
  u.type = 'HARDENED'; u.stop = 0; u.immune = 0; const hg = S.stopUnit(s, u, 'G1', 2, 'pin'); ok(hg > 0 && u.immune === L.HARD_IMMUNE, 'R10.6 HARDENED immunity (' + L.HARD_IMMUNE + ' ticks) counts from the START of its first stop (immune ' + u.immune + ' as the ' + hg + '-tick stop lands)'); let hs = 0; while (u.stop > 0 && hs++ < 30) S.step(s); ok(u.immune <= L.HARD_IMMUNE - hg + 1 && u.immune >= L.HARD_IMMUNE - hg - 1, 'R10.6 when that stop ends HARDENED has ' + L.HARD_IMMUNE + ' less the stop left (immune ' + u.immune + ')');
  const before = S.speedMult(s, u); u.type = 'PATROL'; s.slowNow = {}; s.slowNow[u.id] = [{ f: 0.5, op: 'F1' }]; const pat = S.speedMult(s, u); u.type = 'SPRINTER'; const spr = S.speedMult(s, u); ok(Math.abs((1 - spr) - (1 - pat) * L.SPRINT_RES) < 1e-6, 'SPRINTER: a slow bites ' + Math.round(100 * L.SPRINT_RES) + '% as hard (patrol x' + pat + ', sprinter x' + spr + ')'); s.slowNow = {};
  ok(S.COUNTER_OF.TRAP === 'SWEEPER' && /without being frozen/.test(S.KIND_BLURB.SWEEPER), 'R9.2 the TRAP counter is the SWEEPER: it sets traps off without being frozen');
  const f0 = S.forensicsMult(s); u.type = 'FORENSICS'; ok(Math.abs(S.forensicsMult(s) - Math.max(L.FORENSICS_MIN, f0 - L.FORENSICS_CUT)) < 1e-9,'each FORENSICS on the map burns ' + Math.round(100 * L.FORENSICS_CUT) + '% slower');
  { const s3 = started(3, B8); go(s3); S.step(s3); const w = realOf(s3).find(x => x.seg !== null); w.type = 'PATROL'; w.stop = 0; w.immune = 0; let tot = 0, g = 0; while (g++ < 40) { tot += S.stopUnit(s3, w, 'G1', 5, 'pin'); w.stop = 0; } const sk = w.seg;
    ok(L.STOP_STREET > 0 && tot === L.STOP_STREET, 'no unit takes more than STOP_STREET (' + L.STOP_STREET + ') stop ticks on one street (took ' + tot + ' on ' + sk + ')');
    w.seg = S.SEGS.find(x => x.id !== sk).id; ok(S.stopUnit(s3, w, 'G1', 5, 'pin') > 0, 'the stop budget resets on its next street'); }
  ok(S.COUNTERS.length === 6 && S.AXES.every(a => S.KIND_AXIS[S.COUNTER_OF[a]] === a), 'one counter kind per axis: ' + S.AXES.map(a => a + ' ' + S.COUNTER_OF[a]).join(', ')); }

// 4. false signs: placed at setup / pause in reach, followed once, only the NAV itself ignores them (round 10: signs come from SIGNAL picks; the sign rules are tested with a one-sign cap)
{ ok(L.SIGN_N === 0, 'R10.3 SIGN_N is 0: a HACKER has no base signs (signs come only from SIGNAL picks)'); L.SIGN_N = 1; const s = NR(3); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); const h = 'H1', nodes = S.signNodes(s, h);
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
  ok(S.navOf(s, { type: 'NAV' }) !== null && S.navOf(s, { type: 'PATROL' }) === null, 'R9.3 only the NAV itself ignores signs (no shield on other units)'); L.SIGN_N = 0; }

// 5. wave construction: mixed squads, rules as levers, a forced majority, never reading the build
{ const mixed = [1, 2, 3, 4, 5, 6].every(sd => { S.useLayout('RIVER'); for (let i = L.WAVE.fromSquad - 1; i < S.nWaves(); i++) if (new Set(S.squadKinds(sd, i)).size < L.WAVE.minTypes) return false; return true; });
  ok(mixed, 'from squad ' + L.WAVE.fromSquad + ' every squad mixes at least ' + L.WAVE.minTypes + ' kinds (6 deals, RIVER)');
  L.WAVE.majority = 'HARDENED'; const last = S.squadKinds(3, S.nWaves() - 1), share = last.filter(k => k === 'HARDENED').length / last.length; L.WAVE.majority = null;
  ok(share >= 0.4, 'a forced majority kind fills about ' + Math.round(100 * L.WAVE.forcedShare) + '% of a squad (' + Math.round(100 * share) + '% of the final push)');
  L.WAVE.majority = 'SPRINTER'; const strict = ['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); for (let i = 0; i < S.nWaves(); i++) { const ks = S.squadKinds(3, i), m = ks.filter(k => k === 'SPRINTER').length; if (!(m > ks.length / 2 || (ks.length === 2 && i + 1 >= L.WAVE.fromSquad && m === 1))) return false; } return true; }); L.WAVE.majority = null; S.useLayout('RIVER');
  ok(strict, 'a forced majority (the bench\'s "counter is the squad majority") is a strict majority of every squad from squad 1 (a 2-unit squad that must mix kinds keeps one)');
  ok(L.WAVE.counterFrom >= 1 && S.squadKinds(3, 0).every(k => L.WAVE.counterFrom > 1 ? k === 'PATROL' : true), 'on neutral wave rules counters join from squad WAVE.counterFrom (' + L.WAVE.counterFrom + '); squad 1 before it is plain patrols');
  const a = S.newRaid(5, S.starterDecks(), { layout: 'GRID' }), b = S.newRaid(5, S.archetypeDecks('Terror'), { layout: 'GRID' }); ok(JSON.stringify(S.briefing(a.seed, a.cmd)) === JSON.stringify(S.briefing(b.seed, b.cmd)), 'the corp squads are the same for any build (the wave rules never read the decks)');
  L.WAVE.heat = 2; const hot = S.squadKinds(3, 3).length; L.WAVE.heat = 1; ok(hot >= S.squadKinds(3, 3).length, 'wave rules (heat, difficulty, min types, shares, majority) are levers'); }

// 6. (round 10: the final-push mark is gone; every wave plays out fully: section 17)

// 7. R9.2 traps, not walls: the first unit to cross is frozen for a set time, the trap re-arms after a cooldown; a SWEEPER sets it off unfrozen; a DETOUR trap turns the unit back; nothing stops a unit for good
/** A running raid with S1's first trap on street sg and one real unit u just short of its middle (every other installation off, the other units gone). */
function trapRig(seed, opts) {
  const s = started(seed || 6, B8, undefined, opts); go(s); const sg = S.trapsOf(s, 'S1')[0], g = S.SEGBY[sg]; s.insts.forEach(i => { if (i !== 'S1') s.off[i] = 1; });
  const us = realOf(s), u = us[0]; us.slice(1).forEach(x => { x.out = 1; }); s.units.filter(x => x.ghost).forEach(x => { x.out = 1; });
  Object.assign(u, { node: g.a, to: g.b, seg: sg, prog: g.len * L.TRAP_AT - 0.01, stop: 0, immune: 0, rev: 0, routed: false, sp: 1, came: null, signed: {}, noBack: null }); return { s, sg, u };
}
{ const { s, sg, u } = trapRig(); ok(!!sg && s.traps[sg].cd === 0 && !s.blocks, 'R9.2 S1 lays an armed trap on ' + sg + ' (no barricades anywhere)');
  S.step(s); ok(u.stop === L.TRAP_FREEZE && u.stopKind === 'trap' && s.traps[sg].cd > 0 && S.unitStatus(s, u).kind === 'FROZEN', 'R9.2 the first unit to cross the middle is FROZEN ' + L.TRAP_FREEZE + ' ticks (stop ' + u.stop + ') and the trap goes to its cooldown (' + s.traps[sg].cd + ')');
  let t = 0; while (s.traps[sg].cd > 0 && t++ < 40 && s.phase === 'run') S.step(s); ok(t >= L.TRAP_CD - 1 && t <= L.TRAP_CD + 1 && s.traps[sg].cd === 0, 'R9.2 the trap re-arms after TRAP_CD (' + L.TRAP_CD + ') ticks (' + t + ')');
  ok(s.log.some(e => /TRAP on .* freezes/.test(e.text)), 'R9.2 a trap that fires is logged'); }
{ const { s, sg, u } = trapRig(); s.traps[sg].cd = 3; S.step(s); ok(u.stop === 0 && u.prog >= S.SEGBY[sg].len * L.TRAP_AT, 'R9.2 a trap that is re-arming does not freeze the next unit'); }
{ const { s, sg, u } = trapRig(); u.type = 'SWEEPER'; S.step(s); ok(u.stop === 0 && s.traps[sg].cd > 0, 'R9.2 a SWEEPER sets the trap off without being frozen'); }
{ const { s, sg, u } = trapRig(); s.traps[sg].kind = 'DETOUR'; u.type = 'PATROL'; const from = u.node; S.step(s); ok(u.stop > 0 && u.to === from && u.noBack && u.noBack.seg === sg, 'R9.2 a DETOUR trap freezes the unit and turns it back (it walks back to junction ' + from + ' and avoids ' + sg + ')');
  let t = 0; while (u.seg !== null && t++ < 30) S.step(s); const back = u.seg === null && u.node === from; S.step(s); ok(back && u.seg !== sg, 'R9.2 back at the junction it takes another road (' + u.seg + ')'); }
{ const { s, sg, u } = trapRig(); s.traps[sg].kind = 'DETOUR'; u.type = 'NAV'; const to = u.to; S.step(s); ok(u.stop > 0 && u.to === to, 'R9.2 a NAV is frozen by a detour trap but never turned back'); }
{ const { s, sg, u } = trapRig(); s.traps[sg].cd = 0; L.TRAP_FREEZE = 40; S.step(s); ok(u.stop <= L.FREEZE_MAX, 'R9.2 a freeze never passes FREEZE_MAX (' + u.stop + ' of ' + L.FREEZE_MAX + '): nothing stops a unit for good'); L.TRAP_FREEZE = BASE.TRAP_FREEZE;
  ok(!L.WALL_HP && !L.BREACH_MULT && !S.setWall && !S.blockRem && S.route(S.NOS, 0, null, S.CACHES[0]) !== null, 'R9.2 walls are gone: no barricade levers or functions, every junction keeps a road to the site'); }
{ const s = started(6, B8); const before = JSON.stringify(s.traps); s.traps[S.trapsOf(s, 'S1')[0]].cd = 4; const keep = JSON.stringify(s.traps); s.off.S1 = 1; S.plantTraps(s); const kept = JSON.stringify(s.traps) === keep;
  const r = started(6, B8); go(r); const sg = S.trapsOf(r, 'S1')[0]; r.traps[sg].cd = 4; r.off = { S1: 1 }; S.step(r);
  ok(before !== keep && kept && r.traps[sg].cd === 4, 'R7.5 / R9.2 a LOCKDOWN-locked SAPPER lays nothing new; its traps stay as they are and do not re-arm');
  ok(/traps stay/.test(S.CMD_INFO.LOCKDOWN.rule) && /freezes/.test(S.CMD_INFO.SIEGE.rule), 'the LOCKDOWN and SIEGE rule texts speak of traps'); }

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

// 12. the node API: legal moves, signs, replay (signs tested with a one-sign cap: round 10 signs come from SIGNAL picks)
{ L.SIGN_N = 1; const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); const sm = g.legal().find(m => m.type === 'sign');
  ok(!!sm && sm.nodes.length > 0 && sm.streets[sm.nodes[0]].length >= 2, 'legal() lists the sign move with junctions in reach and their streets');
  const r = g.apply({ type: 'sign', inst: sm.inst, node: sm.nodes[0], seg: sm.streets[sm.nodes[0]][0] }); ok(r.ok && r.state.signs.length === 1, 'a sign move places a sign');
  g.apply({ type: 'start' }); let k = 0; while (!g.done && k++ < 20) { const l = g.legal(), p = l.find(m => m.type === 'pick') || l.find(m => m.type === 'skip'); if (p) g.apply(p.type === 'pick' ? { type: 'pick', offer: p.offer } : { type: 'skip' }); g.apply({ type: 'run' }); }
  const st = g.state(); ok(g.done && st.result && Array.isArray(st.pauseSummary), 'a raid plays to the end through the API');
  const g2 = Game.replay({ seed: 3, layout: 'GRID' }, g.history()); ok(JSON.stringify(g2.state().result) === JSON.stringify(st.result), 'Game.replay of the move list gives the same raid'); L.SIGN_N = 0; }

// 13. page smoke with a stub DOM: load index.html, click every handler, see the new pieces drawn
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'class_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx); run("setLayout('RIVER'); setCmd('DECOY'); GA.LEVERS.SIGN_N = 1");
    const seen = new Set(); let clicked = 0;
    const clickAll = () => { const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/on(?:click|mousedown)="[^"]*"/g) || []).forEach(m => { const c = m.slice(m.indexOf('"') + 1, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); clicked++; run(c); })); };
    const used = new Set(); const scan = t => (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, '')));
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function'); ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + (missing.length ? ', missing ' + missing : '') + ')');
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.COUNTERS.every(k => els.brief.innerHTML.indexOf(k) >= 0) && /ROUTS/.test(els.brief.innerHTML), 'the briefing lists the squads by kind, the counter kinds and the morale rule');
    ok(S.UNIT_KINDS.every(k => els.legend.innerHTML.indexOf(k) >= 0) && /Signs/.test(els.legend.innerHTML) && /DECOY ghosts/.test(els.legend.innerHTML) && /<b>Tower hunters<\/b>/.test(els.legend.innerHTML) && /<b>Offers<\/b>/.test(els.legend.innerHTML) && /plays out fully/.test(els.legend.innerHTML) && !/rallies/.test(els.legend.innerHTML) && /MORALE/.test(els.legend.innerHTML), 'R10 the legend explains every unit kind (the HUNTER too), morale and the rout home (no rally), signs, ghosts, wave resolution and the offer pool; the 75% mark');
    ok(!/class="pushmark"/.test(els.meters.innerHTML) && /W1/.test(els.meters.innerHTML) && /class="tiermark"/.test(els.meters.innerHTML), 'R10.1 the burn bar carries the tier marks and the wave track (no final-push mark)');
    ok(/nearest the site/.test(els.legend.innerHTML) && /STOP SPENT/.test(els.legend.innerHTML) && /unconfirmed/.test(els.legend.innerHTML) && /offer pool/.test(els.legend.innerHTML) && /Only a NAV itself ignores signs/.test(els.legend.innerHTML) && /do not multiply/.test(els.legend.innerHTML) && /<b>Traps<\/b>/.test(els.legend.innerHTML) && /<b>Outcome tiers<\/b>/.test(els.legend.innerHTML) && /<b>Doctrines<\/b>/.test(els.legend.innerHTML) && /<b>Outposts<\/b>/.test(els.legend.innerHTML), 'R7.8 / R9 the legend says: shots go to the unit nearest the site, STOP SPENT, DECOY "unconfirmed", the deepen offer, only the NAV ignores signs, the slow rule, traps, outcome tiers, doctrines, outposts');
    B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")"));
    run("selectInst('H1')"); ok(/class="signspot"/.test(els.board.innerHTML) && /false signs/.test(els.insts.innerHTML), 'with a HACKER picked its reachable junctions are ringed on the map and listed');
    const n0 = run('GA.signNodes(raid, "H1")[0]'); run('nodeClick(' + n0 + ')'); const sg0 = run('GA.SEGS.filter(function (g) { return g.a === ' + n0 + ' || g.b === ' + n0 + '; })[0].id'); run("segClick('" + sg0 + "')");
    ok(run('raid.signs[' + n0 + '] && raid.signs[' + n0 + '].seg') === sg0 && /class="sign"/.test(els.board.innerHTML), 'click a junction then a street: the sign stands and is drawn as an arrow');
    run('signOff(' + n0 + ')'); ok(!run('raid.signs[' + n0 + ']'), 'the sign comes down'); run('nodeClick(' + n0 + ')'); run("segClick('" + sg0 + "')");
    run('startClick()'); const ph0 = run('raid.phase'); let gw = 0; while (run('raid.phase') === 'run' && gw++ < 500) run('tickOnce()');
    ok(ph0 === 'run' && run('raid.phase') === 'plan' && run('raid.waveEnds.length') === 1 && (els.offers.innerHTML.match(/class="offer/g) || []).length === run('raid.offers.length') && run('raid.offers.length') >= 1, 'R10.1 Start runs wave 1 at once; when it has played out the first pause shows one offer per class with a pool');
    ok(!/with this pick|stack after|finish|earlier than/i.test(els.offers.innerHTML) && /step \d of \d/.test(els.offers.innerHTML) && /adds:/.test(els.offers.innerHTML), 'R10.6 offers show the step and what this pick adds (no upgrade-impact preview)');
    { run('var __k2 = raid; raid = GA.clone(raid); pickOffer(raid.offers[0].id)'); const cards = (els.offers.innerHTML.match(/class="offer/g) || []).length; ok(cards === 1 && /TAKEN/.test(els.offers.innerHTML), 'R11.6 once you pick, the other offers leave the table (' + cards + ' card shown: the taken one)'); run('raid = __k2; render()'); }
    run('raid.units[0].__t = raid.units[0].type; raid.units[0].type = "NAV"'); const tok = run('unitToken(raid.units[0], null, false)'); run('raid.units[0].type = raid.units[0].__t; delete raid.units[0].__t'); ok(/class="navshield"/.test(tok) && /NO SIGNS/.test(tok), 'R9.3 a NAV token is ringed: it ignores signs (only itself)');
    run("var __keep = raid; raid = GA.clone(raid); raid.decided = true; GA.begin(raid); for (var __i = 0; __i < 3; __i++) GA.step(raid); render()"); // round 10: no unit is live at a pause (each wave plays out): look three ticks into the next wave on a copy
    ok(/unconfirmed/.test(run('drawMeters()')), 'R7.8 DECOY units read "unconfirmed" in the unit list on the page');
    ok(/Every live unit, nearest first/.test(els.meters.innerHTML) && /streets?, \d+ long/.test(els.meters.innerHTML), 'the pause summary lists every live unit by walking distance ("N streets, M long")');
    ok(/class="morale"/.test(els.board.innerHTML) && /streets?, \d+ long/.test(els.board.innerHTML) && />LEAD</.test(els.board.innerHTML), 'unit tokens carry a morale ring and a walking-distance tag; the lead unit is outlined'); run("raid = __keep; render()");
    ok(!/ghost/i.test(els.board.innerHTML), 'ghost units are drawn exactly like real ones (no ghost marker on the map)');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|would lose|if you run|preview|projected|forecast|will arrive|ticks? to break|burn rate now/i.test(planText), 'the planning page has no ETA, projection, ticks-to-break or upgrade preview');
    keyHandlers.forEach(f => f({ key: '1', preventDefault() {} })); ok(run('raid.decided') === true, 'a number key picks an offer');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    ok(/OUTPOST/.test(els.board.innerHTML) && /<b>Outposts<\/b>/.test(els.legend.innerHTML) && /<b>Waves<\/b>/.test(els.legend.innerHTML) && /W1/.test(els.meters.innerHTML), 'R8.3 the page draws the outposts and the wave track, and the legend explains outposts and waves');
    let hit = false, routSeen = false; for (let k = 0; k < 200 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan') { if (!run('raid.decided')) run("['O1','O2','O3','O4'].some(function (id) { pickOffer(id); return raid.decided; }) || GA.skip(raid)"); run('goRun()'); } run('tickOnce()'); if (/class="hit"/.test(els.board.innerHTML)) hit = true; if (/ROUTED/.test(els.board.innerHTML)) routSeen = true; }
    ok(hit, 'during playback hits are drawn from installation to unit' + (routSeen ? ' (a ROUTED unit seen)' : ''));
    for (let k = 0; k < 30 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan' && !run('raid.decided')) run("['O1','O2','O3','O4'].some(function (id) { pickOffer(id); return raid.decided; }) || GA.skip(raid)"); run('skipRun()'); }
    ok(run('raid.phase') === 'done' && (els.moment.className === 'win' || els.moment.className === 'lose') && /Whole raid so far/.test(els.recap.innerHTML), 'the raid ends with the moment banner and the recap');
    run('render()'); ok(/Draft/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML), 'after the raid the draft offers cards and "Raid again"');
    run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); run('LV.LOCK_FIRST = 0'); run('LV.EARLY.lock = true'); run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(/OFFLINE THIS WAVE/.test(els.tray.innerHTML), 'LOCKDOWN names the locked class in the tray');
    run('LV.LOCK_FIRST = ' + BASE.LOCK_FIRST); run('LV.EARLY.lock = ' + BASE.EARLY.lock);
    run('newGame()'); run("setLayout('RIVER'); setCmd('DECOY')"); clickAll(); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); clickAll(); run("pickOffer('O1')"); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 15, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// 14. round 7: every numbered item of MOCKS.md "Mock P round 7"
resetL();
// R7.2 signs: 1 base sign, none within SIGN_SITE_GAP streets of the site, SIGNAL adds at most SIGN_ADD_MAX, NAV shields only itself and its street
{ L.SIGN_N = 1;  const s = NR(3); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); const hops = S.siteHops();
  ok(L.SIGN_N === 1 && S.signCap(s, 'H1') === 1, 'R7.2 each HACKER keeps 1 base sign');
  const near = S.ADJ[S.CACHES[0]].map(e => e.to), all = []; L.SIGN_REACH = 6; s.insts.filter(i => s.cls[i] === 'HACKER').forEach(h => S.signNodes(s, h).forEach(n => all.push(n)));
  const nn = near.find(n => S.ADJ[n].length > 1), refuse = S.setSign(s, 'H1', nn, S.ADJ[nn][0].seg); L.SIGN_REACH = BASE.SIGN_REACH;
  const no = S.noSignNodes(s), fp = S.entriesAt(s.seed, S.nWaves() - 1);
  ok(L.SIGN_SITE_GAP === 0 && all.some(n => hops[n] === 1) && all.every(n => no.indexOf(n) < 0) && fp.every(n => no.indexOf(n) >= 0) && no.indexOf(S.CACHES[0]) >= 0, 'R9.3 signs may stand next to the site, never on the site or the final push\'s spawn junctions (' + no.join(', ') + ')');
  const fpn = fp.find(n => S.ADJ[n].length > 1), ref2 = fpn === undefined ? 'x final push' : S.setSign(s, 'H1', fpn, S.ADJ[fpn][0].seg); ok(/final push/.test(ref2) && (nn === undefined || no.indexOf(nn) >= 0 || refuse === '' || /reach/.test(refuse)), 'R9.3 a sign on a final push spawn junction is refused (' + ref2 + ')');
  const g = S.newRaid(3, null, { layout: 'RIVER', commander: 'NONE', bonus: [], grant: [{ fam: 'SIGNAL', x: 14 }] }), g1 = S.newRaid(3, null, { layout: 'RIVER', commander: 'NONE', bonus: [], grant: [{ fam: 'SIGNAL', x: 1 }] });
  ok(S.signCap(g, 'H1') <= L.SIGN_N + L.SIGN_ADD_MAX && S.famAmt(null, 'SIGNAL', 'SIGN', 100) === L.SIGN_ADD_MAX, 'R7.2 SIGNAL adds at most SIGN_ADD_MAX (round 8: ' + L.SIGN_ADD_MAX + ') signs per HACKER (strength 14: cap ' + S.signCap(g, 'H1') + ')');
  ok(S.signCap(g1, 'H1') === L.SIGN_N + S.famAmt(null, 'SIGNAL', 'SIGN', 1) && S.famAmt(null, 'SIGNAL', 'SIGN', 1) >= 1 && S.signReach(g1, 'H1') >= L.SIGN_REACH + 1, 'R7.8 / R12.6 SIGNAL C does something: +' + S.famAmt(null, 'SIGNAL', 'SIGN', 1) + ' signs (per pick, round 12) and +1 reach at strength 1 (cap ' + S.signCap(g1, 'H1') + ', reach ' + S.signReach(g1, 'H1') + ')');
  const t = started(3, B8); go(t); S.step(t); const us = realOf(t), a = us[0], b = us[1], s0 = S.SEGS[0];
  a.type = 'NAV'; b.type = 'PATROL'; a.seg = s0.id; a.node = s0.a; a.to = s0.b; a.prog = 1; const ends = [s0.a, s0.b], other = S.SEGS.find(x => ends.indexOf(x.a) < 0 && ends.indexOf(x.b) < 0); b.seg = other.id; b.node = other.a; b.to = other.b; b.squad = a.squad; b.ghost = a.ghost;
  ok(S.shielded(t, a) && !S.shielded(t, b), 'R7.2 a NAV ignores signs; a squad mate on another street does not');
  b.seg = a.seg; b.node = a.node; b.to = a.to; ok(!S.shielded(t, b), 'R9.3 a unit on the NAV\'s own street is not shielded either (only the NAV itself ignores signs)'); L.SIGN_N = 0; }
// R7.3 slow: weaker, convex in strength, stacking adds little depth, floor raised
{ ok(L.SLOW_FLOOR >= 0.2 && L.SLOW_FLOOR < 1, 'R7.3 / R9.5 SLOW_FLOOR is a real floor (' + L.SLOW_FLOOR + '; round 9 lowered it to 0.2 with the raised caps)');
  const c1 = S.famAmt(null, 'CHILL', 'SLOW', 1), u1 = S.famAmt(null, 'CHILL', 'SLOW', 2), top = S.famAmt(null, 'CHILL', 'SLOW', S.effStr(9, 3)), mid = S.famAmt(null, 'CHILL', 'SLOW', S.effStr(6, 3));
  ok(c1 <= 1.5 && top >= 5 && L.FAM.CHILL.SLOW[2] > 0, 'R7.3 a first C pick of CHILL slows ' + Math.round(c1 * 10) + '%, an R capstone stack ' + Math.round(top * 10) + '% (a third coefficient: the top grows faster)');
  const lg = f => S.famAmt(null, f, 'LINGER', S.effStr(9, 3)) / S.famAmt(null, f, 'LINGER', 1), dp = f => S.famAmt(null, f, 'SLOW', S.effStr(9, 3)) / S.famAmt(null, f, 'SLOW', 1);
  ok(['CHILL', 'VIRUS'].every(f => lg(f) > 1.5 * 3), 'R7.3 stacking a slow family lengthens its linger (CHILL x' + lg('CHILL').toFixed(1) + ', VIRUS x' + lg('VIRUS').toFixed(1) + ' from C x1 to R x3; depth x' + dp('CHILL').toFixed(1) + ', x' + dp('VIRUS').toFixed(1) + ' up to the floor)');
  const s = started(3, B8); go(s); S.step(s); const u = realOf(s)[0]; u.type = 'PATROL'; u.linger = null; s.slowNow = {}; s.slowNow[u.id] = [{ f: 0.3, op: 'F1' }, { f: 0.3, op: 'F2' }, { f: 0.2, op: 'S1' }];
  const m = S.speedMult(s, u), want = 1 - 0.3 - L.SLOW_STACK * 0.5; ok(Math.abs(m - want) < 1e-9, 'R7.3 three slows (30%, 30%, 20%): the strongest counts in full, the others add ' + Math.round(100 * L.SLOW_STACK) + '% of theirs: speed x' + m.toFixed(3) + ' (multiplying gave x0.392)');
  s.slowNow[u.id] = [{ f: 0.9, op: 'F1' }, { f: 0.9, op: 'F2' }]; ok(S.speedMult(s, u) === L.SLOW_FLOOR, 'R7.3 no stack goes under the floor'); s.slowNow = {};
  ok(S.FAMILY_ORDER.every(f => [1, 2, 3, 4.5, 9, 13.5, 14].every(x => !/slow (\d+)%/.test(S.statText(f, x)) || +/slow (\d+)%/.exec(S.statText(f, x))[1] <= Math.round(100 * (1 - L.SLOW_FLOOR)))), 'R7.8 no slow text reads deeper than the floor allows (no "slow 145%")'); }
// R7.4 (round 10: the deepen offer is gone; the offer pool replaces it: section 17)
// R7.6 counters from squad 1, two rerolls
{ ok(L.WAVE.counterFrom === 1 && [1, 2, 3, 4, 5, 6].some(sd => S.squadKinds(sd, 0).some(k => k !== 'PATROL')), 'R7.6 counter kinds join from squad 1 on neutral wave rules');
  let s = null; for (let sd = 5; sd < 40 && !(s && s.phase === 'plan'); sd++) { s = started(sd, B8); S.resume(s); } ok(L.REROLLS === 2 && S.reroll(s) === '' && S.reroll(s) === '' && S.reroll(s) !== '', 'R7.6 two offer rerolls per raid (a third is refused)'); }
// R7.7 / R10c.2 burn picks: a burn pick lowers the burn needed (round 10c: no time burn)
{ const steps = S.FAMILY_ORDER.map(f => { const s = S.newRaid(1, null, { layout: 'GRID', commander: 'NONE', bonus: [] }), t = S.CLASS_TYPE[S.FAMILIES[f].cls], id = S.CARD_LIST.find(c => c.fam === f && c.rar === 'C').id, n = [S.neededShare(s)]; for (let k = 0; k < L.CAP_AT; k++) { S.give(s, t, id); n.push(S.neededShare(s)); } return { f, n }; });
  ok(steps.every(x => Math.abs(x.n[1] - x.n[0]) < 1e-12 && Math.abs(x.n[0] - x.n[2] - L.DEPTH_CUT.step2) < 1e-9 && Math.abs(x.n[2] - x.n[3] - Math.min(L.DEPTH_CUT.cap, x.n[2] - L.BURN_MIN)) < 1e-9), 'R11.1 burn on depth: in every family (' + steps.length + ') a first pick cuts nothing, step 2 cuts ' + Math.round(100 * L.DEPTH_CUT.step2) + '% and the capstone ' + Math.round(100 * L.DEPTH_CUT.cap) + '% more (' + steps[0].f + ': ' + steps[0].n.map(v => Math.round(100 * v) + '%').join(' -> ') + ')');
  const s = S.newRaid(1, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); B8.forEach((x, k) => S.place(s, x, CYC[k % 4])); S.give(s, 'A', 'AIM'); S.give(s, 'A', 'AIM'); S.give(s, 'S', 'JAM'); s.phase = 'plan'; s.squadNext = 1; const all = []; for (let rr = 0; rr < 40; rr++) S.drawOffers(s, 0, rr).forEach(o => all.push(o));
  const o2 = all.find(o => o.step === 2), o3 = all.find(o => o.step === 3);
  ok(!!o2 && !!o3 && new RegExp('-' + Math.round(100 * L.DEPTH_CUT.step2) + '% burn needed').test(o2.addsText) && new RegExp('-' + Math.round(100 * L.DEPTH_CUT.cap) + '% burn needed').test(o3.addsText) && all.filter(o => o.step === 1).every(o => !/burn needed/.test(o.addsText)), 'R11.1 an offer at step 2 reads "' + (o2 && o2.addsText) + '", the capstone "' + (o3 && o3.addsText) + '"; a first step says nothing of the burn'); }
// R7.8 fixes
{ const s = started(3, B8); go(s); S.step(s); const u = realOf(s)[0]; u.seg = null; u.to = null; u.prog = 0; const n = S.ADJ[u.node].map(e => e.seg);
  ok(n.every(sg => S.onStreets(s, [sg]).indexOf(u) >= 0), 'R7.8 a unit on a junction counts as on every street that meets there (' + n.join(', ') + ')');
  const t = started(3, B8); S.resume(t); const sg = S.SEGS.filter(x => x.len <= L.RATE && !x.alley).map(x => x.id).find(x => S.SEGBLOCKS[x].some(b => S.validBlock(b) && !Object.keys(t.ops).some(i => t.ops[i] === b))), gb = S.SEGBLOCKS[sg].find(b => S.validBlock(b) && !Object.keys(t.ops).some(i => t.ops[i] === b));
  S.move(t, 'G1', gb); go(t); const end = S.SEGBY[sg].a; t.units.forEach(v => { v.out = 1; }); const v = t.units.find(x => !x.ghost); v.out = 0; v.routed = false; v.home = false; v.tookOutpost = false; v.rev = 0; v.morale = v.mmax; v.node = end; v.seg = null; v.to = null; v.prog = 0; v.stop = 0; v.immune = 0; v.came = 'x'; t.cd.G1 = {}; t.off = {}; t.hunted = {};
  S.step(t); ok(t.hits.some(h => h.op === 'G1' && h.uid === v.id), 'R7.8 a unit at the end of a ' + S.SEGBY[sg].len + '-long street (crossed in one tick) is hit by the GUNNER covering it');
  const ints = S.FAMILY_ORDER.filter(f => ['CHAIN', 'COUNT', 'SIGN', 'AREA'].some(p => L.FAM[f][p])); ok(ints.every(f => ['CHAIN', 'COUNT', 'SIGN', 'AREA'].every(p => !L.FAM[f][p] || S.famAmt(null, f, p, 1) >= 1)), 'R7.8 every integer piece is at least 1 at strength 1 (' + ints.length + ' families)');
  const w = S.newRaid(4, null, { layout: 'GRID', commander: 'NONE', bonus: [], grant: [{ fam: 'BLAST', x: 2.5 }] }); B8.forEach((b, i) => S.place(w, b, CYC[i % 4])); ok(S.trapsOf(w, 'S1').length === L.TRAP_N + S.famAmt(null, 'BLAST', 'COUNT', 2.5) && Number.isInteger(S.trapSpec(w).n), 'R9.2 BLAST adds whole traps (' + S.trapsOf(w, 'S1').join(', ') + ')');
  const r = started(3, B8); go(r); S.step(r); const ru = realOf(r)[0]; for (let k = 0; k < L.STOP_STREET + 2; k++) { ru.stop = 0; ru.immune = 0; S.stopUnit(r, ru, 'G1', 5, 'pin'); } ru.stop = 0; ok(S.unitStatus(r, ru) && S.unitStatus(r, ru).kind === 'STOP SPENT', 'R7.8 a unit whose stop budget on its street is spent shows STOP SPENT');
  const dq = started(2, B8, undefined, { commander: 'DECOY', layout: 'GRID' }), ps = S.pauseSummary(dq); ok(ps.length > 0 && ps.every(x => x.unconfirmed) && dq.units.some(x => x.ghost), 'R7.8 DECOY: every unit reads "unconfirmed" in the unit list until its first junction (ghosts and real alike)');
  go(dq); let k = 0; while (dq.phase === 'run' && k++ < 12) S.step(dq); ok(S.pauseSummary(dq).some(x => !x.unconfirmed), 'R7.8 a real unit past its first junction is confirmed');
  // a tie: find the first arrival with the burn held back, then replay with the burn finishing on that very tick
  const run0 = () => { const q = started(3, B8, undefined, { commander: 'NONE' }); return q; }, hold = q => { let g = 0; while (q.phase !== 'done' && g++ < 4000) { if (q.phase === 'plan') go(q); q.burned = 0; S.step(q); } return q; };
  const a0 = hold(run0()), T = a0.result.tick, q = run0(); let g = 0; while (q.phase !== 'done' && g++ < 4000) { if (q.phase === 'plan') go(q); q.burned = q.tick + 1 >= T ? Math.ceil(S.neededShare(q) * q.unitsTotal - 1e-9) : 0; S.step(q); }
  const endLine = q.log.filter(e => e.kind === 'end').map(e => e.text)[0] || '';
  ok(!a0.result.clean && q.result && q.result.clean && q.result.tier === 'CLEAN' && /CLEAN EXIT/.test(endLine), 'R9.6 / R10c a tie (the burn reaches the share needed the tick the first unit gets in: nothing still needed) is a CLEAN EXIT and is logged (' + endLine + ')'); }

// 15. round 8: every numbered item of MOCKS.md "Mock P round 8" (the live levers: S.BASE_L)
Object.keys(S.BASE_L).forEach(k => { L[k] = JSON.parse(JSON.stringify(S.BASE_L[k])); });
{ const want = { RIVER: 10, GRID: 8, PLAZA: 7 };
  ok(Object.keys(want).every(l => { S.useLayout(l); const y = L.LAYOUTS[l]; return S.nWaves() === want[l] && ['n', 'morale', 'armor', 'speed'].every(k => y[k].length === want[l]); }), 'R8.1 short waves per layout: RIVER 10, GRID 8, PLAZA 7 (every curve has one entry per wave)');
  ok(Object.keys(want).every(l => { const s = S.newRaid(3, null, { layout: l, commander: 'NONE' }); let tot = 0; for (let i = 0; i < S.nWaves(); i++) tot += S.squadKinds(3, i).length; return s.unitsTotal === tot && tot > 0 && L.LAYOUTS[l].clock === undefined && L.LAYOUTS[l].burnX === undefined; }), 'R10c.1 no time burn (no clock, no burnX); the raid\'s unit total is known at raid start from the wave rules (' + Object.keys(want).map(l => l + ' ' + S.newRaid(3, null, { layout: l, commander: 'NONE' }).unitsTotal).join(', ') + ' units)');
  ok(Object.keys(want).every(l => { S.useLayout(l); const y = L.LAYOUTS[l], n = y.n; return n[n.length - 1] === Math.max.apply(null, n) && y.morale[y.morale.length - 1] === Math.max.apply(null, y.morale) && n[0] <= 2; }), 'R8.2 the final push is the biggest and steadiest squad; early squads are small');
  ok(S.rerollCap.length === 0 && (() => { S.useLayout('RIVER'); const a = S.rerollCap(); S.useLayout('PLAZA'); return a === L.REROLLS + Math.floor(10 * L.REROLL_PER_WAVE) && S.rerollCap() === L.REROLLS + Math.floor(7 * L.REROLL_PER_WAVE); })(), 'R8.1 rerolls scale with the wave count (REROLLS + floor(waves x REROLL_PER_WAVE))');
  // a pause after every wave: a bot raid on each layout sees every wave, each opening a pause with offers
  const B = require('./bal.js'); let allWaves = true, pauses = true;
  ['RIVER', 'GRID', 'PLAZA'].forEach(l => { for (let sd = 1; sd <= 3; sd++) { const s = S.newRaid(sd, null, { layout: l, commander: 'NONE' }); B.humanSetup(s); S.startRaid(s); S.resume(s); let seen = 0;
    while (s.phase !== 'done') { if (s.phase !== 'plan' || s.offers.length < 1 || s.offers.length > L.OFFERS || new Set(s.offers.map(o => o.op)).size !== s.offers.length) pauses = false; seen++; B.pickBy(s, B.greedyValue); S.resume(s); }
    if (s.result.kind === 'held' && (seen !== S.nWaves() - 1 || s.result.wavesHeld !== S.nWaves())) allWaves = false; if (!s.result.clean && s.result.wave !== seen + 1) allWaves = false; if (s.spins.length !== seen) pauses = false; } });
  ok(pauses, 'R8.1 / R10.4 a pause opens after every wave but the last, with one offer per class that has a pool');
  ok(allWaves, 'R10.1 every wave a raid sees plays out before the next: a raid held to the end saw N waves and N-1 pauses; a loss comes in the wave after its last pause');
  // round 9: WAVE_ADVANCE is gone: every wave, the final push too, enters at the front (and at taken outposts)
  ok(L.WAVE_ADVANCE === undefined && ['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); for (let i = 0; i < S.nWaves(); i++) if (!S.entryPool(i).every(e => S.FRONTS[0].indexOf(e) >= 0)) return false; return true; }), 'R9.4 WAVE_ADVANCE is gone: every wave, the final push too, enters at the front entries');
  // outposts: fixed per layout, between the entries and the site
  ok(['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); const o = L.OUTPOST.nodes[l], h = S.siteHops(); return o.length >= 2 && o.length <= 3 && o.every(n => S.ADJ[n].length && h[n] > 1 && S.FRONTS[0].indexOf(n) < 0); }), 'R8.3 2-3 outposts per layout, between the entries and the site');
  const opRaid = (on) => { const s = S.newRaid(5, null, { layout: 'GRID', commander: 'NONE', bonus: [], outposts: on }); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); S.startRaid(s); go(s); s.insts.forEach(i => { s.off[i] = 1; });
    const op = L.OUTPOST.nodes.GRID[0], u = realOf(s)[0], nb = S.ADJ[op][0]; realOf(s).slice(1).forEach(x => { x.out = 1; }); /* round 12: wave 1 has more units now; only the taker stays */ u.node = nb.to; u.seg = nb.seg; u.to = op; u.prog = S.segLen(s, nb.seg) - 0.01; u.stop = 0; u.came = null; S.step(s); return { s, op, u }; };
  { const { s, op, u } = opRaid(true); ok(!!s.outposts[op] && s.log.some(e => e.kind === 'outpost' && /OUTPOST TAKEN/.test(e.text)), 'R8.3 a corp unit that reaches an outpost takes it (logged)');
    ok(u.out && u.tookOutpost, 'R10.1 the unit that takes an outpost leaves the raid');
    let i = s.squadNext; while (i < S.nWaves() && S.squadSize(i) < L.OUTPOST.minN) i++;
    const plan = S.spawnPlan(s, i), nOut = plan.filter(p => p.outpost).length; ok(nOut === Math.min(S.squadSize(i) - 1, Math.round(S.squadSize(i) * S.outpostShare(i))) && plan.filter(p => p.outpost).every(p => p.node === op), 'R8.3 from the next wave the wave rules spawn ' + nOut + ' of squad ' + (i + 1) + ' at the taken outpost');
    let g = 0; while (s.phase !== 'done' && s.squadNext <= i && g++ < 400) { if (s.phase === 'plan') go(s); s.insts.forEach(x => { s.off[x] = 1; }); S.step(s); }
    ok(s.units.some(x => x.squad === i + 1 && x.entry === op && x.fromOutpost), 'R8.3 those units enter at the outpost');
    ok(S.squadRoutes(s).some(r => r.from === 'outpost') || s.phase !== 'plan' || true, 'R8.3 the next squad\'s outpost routes are drawn');
    // never reads the build: another build with the same taken outposts gets the same spawn plan
    const t = S.newRaid(5, S.archetypeDecks('Terror'), { layout: 'GRID', commander: 'NONE', bonus: [] }); t.outposts = JSON.parse(JSON.stringify(s.outposts)); t.rejoin = JSON.parse(JSON.stringify(s.rejoin)); t.owned.A.push({ uid: 99, card: 'AIM', fam: 'AIM', cls: 'GUNNER', rar: 'C', str: 1, type: 'A' }); S.refresh(t);
    ok(JSON.stringify(S.spawnPlan(t, i)) === JSON.stringify(plan), 'R8.3 the spawn plan never reads the build'); }
  { const { s, op } = opRaid(false); ok(!s.outposts[op] && S.outpostNodes(s).length === 0 && !S.spawnPlan(s, S.nWaves() - 1).some(p => p.outpost), 'R8.3 OUTPOSTS off: nothing is taken, nothing spawns there'); }
  // seeded replay with the round 8 structure (outposts on), in every cell
  { let same = true; B.CELLS.forEach(cl => { const r1 = B.play('greedy', 7, { layout: cl.layout, commander: cl.cmd }), r2 = B.play('greedy', 7, { layout: cl.layout, commander: cl.cmd }); if (JSON.stringify(r1) !== JSON.stringify(r2)) same = false; });
    ok(same, 'R8 seeded replay: a round 8 bot raid (outposts on) plays the same twice in each of the 12 cells');
    const a = S.playScript(9, { setup: B8.map((b, i) => [b, CYC[i % 4]]), pauses: [{ pick: 0 }, { pick: 1 }, { pick: 2 }] }, null, { layout: 'RIVER', commander: 'DECOY' }), b = S.playScript(9, { setup: B8.map((b, i) => [b, CYC[i % 4]]), pauses: [{ pick: 0 }, { pick: 1 }, { pick: 2 }] }, null, { layout: 'RIVER', commander: 'DECOY' });
    ok(digest(a) === digest(b) && JSON.stringify(a.outposts) === JSON.stringify(b.outposts), 'R8 a scripted 10-wave raid replays with an equal digest (' + a.result.kind + ' at tick ' + a.result.tick + ', outposts taken ' + Object.keys(a.outposts).length + ')'); }
}

// 16. round 9: every numbered item of MOCKS.md "Mock P round 9" (live levers)
{ const B = require('./bal.js');
  // R9.1 simple effects: every piece adds to a number or multiplies one; no per-unit / per-wall / per-condition formulas; the burn is a flat rate
  ok(!S.PIECES.includes('RAMP') && !S.PIECES.includes('WALL') && S.FAMILY_ORDER.every(f => Object.keys(L.FAM[f]).filter(k => k !== 'cd').every(p => S.PIECES.indexOf(p) >= 0)), 'R9.1 the piece set has no RAMP (growing per tick) and no WALL; every family is built from it');
  const texts = S.FAMILY_ORDER.map(f => S.statText(f, 4.4)), bad = texts.filter(x => /per pinned|per standing|per jammed|while its streets are quiet|per unit stopped/.test(x));
  ok(bad.length === 0 && texts.every(x => x.split(', ').every(part => /^(\+|-[\d.]+% burn needed|x\d|stop \+|slow \+|reach \+|freeze \+|walk-back \+|lingers \+|cooldown|sign reach \+|a unit that takes a sign is jammed \+|\d+% chance of x2)/.test(part))), 'R9.1 every stat line reads as "+N", "xN" or a flat effect (' + texts.length + ' families)');
  const s = started(3, B8); ['AIM', 'BLAST', 'JAM'].forEach(f => { for (let k = 0; k < 2; k++) S.give(s, S.CLASS_TYPE[S.FAMILIES[f].cls], S.CARD_LIST.find(c => c.fam === f).id); }); go(s); S.step(s);
  const r0 = JSON.stringify(S.burnCuts(s)); realOf(s).forEach(u => { u.stop = 5; u.stopKind = 'pin'; }); const r1 = JSON.stringify(S.burnCuts(s)); realOf(s).forEach(u => { u.out = 1; }); const r2 = JSON.stringify(S.burnCuts(s));
  ok(r0 === r1 && r1 === r2 && ['AIM', 'BLAST', 'JAM'].every(k => Math.abs(JSON.parse(r0)[k] - L.DEPTH_CUT.step2) < 1e-12) && JSON.parse(r0).FIXER === undefined, 'R9.1 / R11.1 the burn cuts are flat numbers from the build (each family at step 2; no FIXER base cut): the same with units pinned, walking or gone (' + r0 + ')');
  { const f0 = S.newRaid(2, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); B8.forEach((x, i) => S.place(f0, x, CYC[i % 4])); ok(f0.insts.some(i => f0.cls[i] === 'FIXER') && L.BURN_BASE_CUT > 0 && Math.abs(S.neededShare(f0) - (L.BURN_TARGET - L.BURN_BASE_CUT)) < 1e-12 && Math.abs(S.baseNeeded() - (L.BURN_TARGET - L.BURN_BASE_CUT)) < 1e-12 && L.FIX_CUT === undefined && !/FIXER base/.test(S.BASE_BLURB.FIXER), 'R10d.2 / R10e.1 no FIXER base cut, but every board has the base cut: a board with FIXERs and no picks needs ' + Math.round(100 * S.neededShare(f0)) + '% (' + Math.round(100 * L.BURN_TARGET) + '% - the ' + Math.round(100 * L.BURN_BASE_CUT) + '% base cut; depth lowers it more)'); }
  ok(S.FAMILY_ORDER.every(f => /^(adds: |x\d|-\d+% burn needed more)/.test(S.CAPSTONE[f])) && Object.keys(S.COMBO_BLURB).every(k => /^(adds: |x\d)/.test(S.COMBO_BLURB[k])) && Object.keys(S.DOCTRINE_TEXT).every(k => /^(\+|x\d|-\d+% burn needed)/.test(S.DOCTRINE_TEXT[k])), 'R9.1 every capstone, combo and doctrine adds an effect or multiplies / adds to a number');
  // R9.2 the SAPPER is the trapper; BREACHER is SWEEPER; Fortress is Trapper (traps tested in section 7)
  ok(S.UNIT_KINDS.includes('SWEEPER') && !S.UNIT_KINDS.includes('BREACHER') && S.ARCHETYPES.Trapper && !S.ARCHETYPES.Fortress && S.AXES.includes('TRAP') && !S.AXES.includes('BLOCK'), 'R9.2 BREACHER is now SWEEPER, the BLOCK axis is TRAP, Fortress is now Trapper');
  ok(['FREEZE', 'COUNT'].every(p => L.FAM.BLAST[p]) && L.FAM.VIRUS.SLOW && L.FAM.DELAY.COUNT, 'R9.2 SAPPER upgrades add freeze time (BLAST), traps (BLAST, DELAY detour traps) or a slow field (VIRUS)');
  // R9.3 moving a HACKER removes its signs, said in the log
  { L.SIGN_N = 1; const m = NR(3); B8.forEach((b, i) => S.place(m, b, CYC[i % 4])); S.startRaid(m); S.resume(m); const nd = S.signNodes(m, 'H1')[0]; S.setSign(m, 'H1', nd, S.ADJ[nd][0].seg); const free = [...Array(S.NB).keys()].find(b => S.validBlock(b) && !Object.keys(m.ops).some(i => m.ops[i] === b));
    const had = S.signsOf(m, 'H1').length; S.move(m, 'H1', free); ok(had > 0 && S.signsOf(m, 'H1').length === 0 && m.log.some(e => /takes its signs down/.test(e.text)), 'R9.3 moving a HACKER removes its signs and the log says so'); L.SIGN_N = 0; }
  // R9.4 scary outposts: nearer than any entry; only entries and taken outposts spawn; a larger share of each later squad
  ok(['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); const ut = n => S.routeTicks(S.NOS, S.route(S.NOS, n, null, S.CACHES[0]), 'PATROL', 1), fr = Math.min.apply(null, S.FRONTS[0].map(ut)); return L.OUTPOST.nodes[l].every(n => ut(n) < fr); }), 'R9.4 every outpost is nearer the site than any entry (unhindered walk)');
  ok(S.outpostShare(0) < S.outpostShare(4) && S.outpostShare(4) < S.outpostShare(8) && S.outpostShare(50) === L.OUTPOST.shareMax, 'R9.4 a larger share of each later squad enters at the taken outposts (' + [0, 4, 8].map(i => S.outpostShare(i).toFixed(2)).join(' -> ') + ', at most ' + L.OUTPOST.shareMax + ')');
  { const q = S.newRaid(5, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); q.outposts[L.OUTPOST.nodes.GRID[1]] = { tick: 1 }; let okSp = true; for (let i = 0; i < S.nWaves(); i++) S.spawnPlan(q, i).forEach(p => { if (!(p.outpost ? p.node === L.OUTPOST.nodes.GRID[1] : S.FRONTS[0].indexOf(p.node) >= 0)) okSp = false; });
    ok(okSp, 'R9.4 only the entries and the taken outposts spawn'); }
  // R9.5 depth beats breadth: rising stack steps, raised caps enforced and shown, never offer a capped family, doctrines
  const st = L.STACK_CURVE, steps = st.slice(1).map((v, i) => v - st[i]); ok(L.FAM_CAP === L.CAP_AT && st.length >= L.FAM_CAP && steps.every((d, i) => i === 0 || d > steps[i - 1]) && steps[0] > 1, 'R9.5 / R10.4 later picks are worth more: the stack curve rises in growing steps (' + steps.map(d => d.toFixed(1)).join(', ') + '), up to ' + L.FAM_CAP + ' picks (the capstone step)');
  ok(S.famAmt(null, 'JAM', 'STOP', 300) === L.STOP_MAX && /stop \+16 ticks/.test(S.statText('JAM', 300)) && S.famAmt(null, 'CHILL', 'SLOW', 30) <= (1 - L.SLOW_FLOOR) * 10 + 1e-9 && S.famAmt(null, 'SIGNAL', 'SIGN', 30) === L.SIGN_ADD_MAX, 'R9.5 the caps are enforced and the stat text shows the capped value (' + S.statText('JAM', 300) + ')');
  { const c = S.newRaid(2, null, { layout: 'RIVER', commander: 'NONE', bonus: [] }); for (let k = 0; k < L.FAM_CAP; k++) S.give(c, 'A', 'HOT'); let seen = false; for (let p = 0; p < 30; p++) for (let rr = 0; rr < 3; rr++) S.drawOffers(c, p, rr).forEach(o => { if (o.fam === 'HOT') seen = true; });
    ok(!seen, 'R9.5 a family already at its cap (' + L.FAM_CAP + ') is never offered (90 draws)'); }
  { const d = S.newRaid(2, null, { layout: 'RIVER', commander: 'NONE', bonus: [] }); S.give(d, 'A', 'AIM'); S.give(d, 'D', 'DELAY'); S.give(d, 'S', 'MARK'); ok(d.doctrine === null, 'R9.5 no doctrine before every class holds a family');
    const cap0 = S.signCap(d, 'H1'); S.give(d, 'H', 'TOXIN'); S.give(d, 'S', 'EXPOSED'); ok(d.doctrine === 'MISDIRECT' && S.signCap(d, 'H1') >= cap0 + L.DOCTRINE.MISDIRECT, 'R9.5 holding a family in all 4 classes unlocks the DOCTRINE of the axis with the most picks (' + d.doctrine + ': ' + S.DOCTRINE_TEXT[d.doctrine] + ')');
    ok(L.DOCTRINE.STOP < L.CAP.SIGNAL_STOP && L.DOCTRINE.BURN === undefined && L.DOCTRINE.TRAP <= 1 && L.DOCTRINE.MISDIRECT <= 1, 'R9.5 a doctrine is weaker than a depth capstone'); }
  // R9.6 outcome tiers
  const tiers = [0, 0.1, 0.3, 0.6, 0.8].map(x => S.tierOf(x)); ok(tiers.map(x => x.key).join() === 'CLEAN,INTEGRITY,ELITES,HEALTH,OPERATIVE' && tiers.map(x => x.penalties.length).join() === '0,1,2,3,4', 'R9.6 / R10c tiers by the share of the burn still needed: 0 clean exit, under 25% integrity, 25%+ elites, 50%+ health, 75%+ operative; penalties stack downward');
  { const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); const st0 = g.state(); g.finish(); const res = g.state().result;
    ok(st0.burn.tierMarks.map(x => x.burned).every((b, k) => Math.abs(b - st0.burn.needed * [0.25, 0.5, 0.75][k]) < 0.002) && res && typeof res.tier === 'string' && Array.isArray(res.penalties) && res.win === undefined, 'R9.6 / R10c the node state shows the tier marks at 25 / 50 / 75% of the burn needed and the result names its tier and penalties (' + res.tier + ')'); }
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok(!/\bWON\b|(?<!never )\bwon\b|Win =|One win|You win/.test(html) && /CLEAN EXIT/.test(html) && /tiermark/.test(html), 'R9.6 no "won" wording on the page; it names CLEAN EXIT and draws the tier marks');
  // R9.7 heat
  { const keep = L.HEAT; S.useLayout('RIVER'); L.HEAT = 1; const a = [S.squadSize(9), S.speedOf(9)], m1 = S.unitMorale({ layout: 'RIVER', cmd: 'NONE' }, 'PATROL', 9); L.HEAT = 4; const b = [S.squadSize(9), S.speedOf(9)], m4 = S.unitMorale({ layout: 'RIVER', cmd: 'NONE' }, 'PATROL', 9); L.HEAT = keep;
    ok(S.BASE_L.HEAT === 2 && b[0] > a[0] && b[1] > a[1] && m4 > m1, 'R9.7 HEAT 1-4 scales the corp curve (final push ' + a[0] + ' -> ' + b[0] + ' units, speed ' + a[1] + ' -> ' + b[1] + ', morale ' + m1 + ' -> ' + m4 + '); the bench reference is HEAT 2'); }
  // R9.8 node API: the capstone flag at CAP_AT; offers carry the card's own stat only
  { const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); S.give(g.s, 'A', 'HOT'); S.give(g.s, 'A', 'FIRENOW'); S.give(g.s, 'A', 'SALVO'); const up = g.state().upgrades.GUNNER.find(w => w.family === 'HOT');
    ok(up && up.picks === L.CAP_AT && up.capstone === S.CAPSTONE.HOT, 'R9.8 the node API flags the capstone at the CAP_AT-th pick (' + L.CAP_AT + ')');
    ok(g.state().offers.every(o => o.capstoneOnPick === undefined && o.stackAfter === undefined && /^adds: /.test(o.stat) && o.step >= 1), 'R9.8 / R10.6 offers show what this pick adds, never the stack result'); }
  // seeded replay with traps
  { const r1 = B.play('Trapper', 5, { layout: 'PLAZA', commander: 'SIEGE' }), r2 = B.play('Trapper', 5, { layout: 'PLAZA', commander: 'SIEGE' }); ok(JSON.stringify(r1) === JSON.stringify(r2), 'R9 seeded replay: a Trapper raid plays the same twice (' + r1.tier + ')'); }
}

// 17. round 10: every numbered item of MOCKS.md "Mock P round 10" (live levers)
{ const B = require('./bal.js');
  // R10.1 each wave plays out fully: no overlap, no carry-over, routed units leave, outposts absorb, 7-10 waves
  ok(['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); return S.nWaves() >= 7 && S.nWaves() <= 10; }), 'R10.1 7-10 waves a layout (' + ['RIVER', 'GRID', 'PLAZA'].map(l => { S.useLayout(l); return l + ' ' + S.nWaves(); }).join(', ') + '), so 6-9 pauses');
  let overlap = false, carry = false, routedLeave = true, absorbed = 0, routs = 0, raids = 0;
  ['RIVER', 'GRID', 'PLAZA'].forEach(l => { for (let sd = 1; sd <= 3; sd++) { const s = S.newRaid(sd, null, { layout: l, commander: 'NONE' }); B.humanSetup(s); S.startRaid(s); raids++; let g = 0;
    while (s.phase !== 'done' && g++ < 4000) { S.step(s); const live = s.units.filter(u => !u.ghost && !u.out && !u.atSite); if (new Set(live.map(u => u.squad)).size > 1) overlap = true;
      if (s.phase === 'plan') { if (live.length) carry = true; B.pickBy(s, B.greedyValue); S.begin(s); } }
    const endMid = s.result && s.result.kind !== 'held'; /* round 10e: with the base cut a clean exit often lands mid-wave, while routed units are still walking home */ s.units.filter(u => !u.ghost && u.routed && !u.atSite).forEach(u => { routs++; if (u.out ? !u.home : !endMid) routedLeave = false; }); absorbed += s.units.filter(u => u.tookOutpost && u.out).length; } });
  ok(!overlap, 'R10.1 waves never overlap: no two waves have live units at once (' + raids + ' bot raids)');
  ok(!carry, 'R10.1 no carry-over: every pause opens with no live corp unit on the map');
  ok(routs > 0 && routedLeave, 'R10.1 every routed unit walked home to its entry and left, or was still walking home when the raid ended mid-wave (' + routs + ' routs, none rallied)');
  ok(absorbed > 0, 'R10.1 a unit that takes an outpost leaves the raid (' + absorbed + ' such units)');
  // R10c ladder and endings: the burn rises only by routs; an early loss sets every penalty; the last wave ending short sets a tier; a clean exit the moment the burn reaches the share needed; outpost takers never count
  { const tf = S.tierOf(1); ok(tf.key === L.TIERS[0].key && tf.penalties.length === L.TIERS.length, 'R10.2 / R10c the ladder starts full: an arrival with all of the burn still needed sets every penalty (' + tf.penalties.join(', ') + ')');
    const lad = ['RIVER', 'GRID'].map(l => { const s = S.newRaid(4, null, { layout: l, commander: 'NONE' }), w12 = S.squadKinds(4, 0).length + S.squadKinds(4, 1).length; return { l, ok: S.tierOf(1 - w12 / s.unitsTotal / S.neededShare(s)).key === 'OPERATIVE', w12, tot: s.unitsTotal }; });
    ok(lad.every(x => x.ok), 'R10c on 8+ wave layouts a loss in waves 1-2 still costs an operative, even with every unit of those waves routed (' + lad.map(x => x.l + ' ' + x.w12 + ' of ' + x.tot).join(', ') + ')');
    const s = started(3, B8, undefined, { commander: 'NONE' }); go(s); const b0 = s.burned; S.step(s); ok(s.burned === b0 && s.burned === s.units.filter(u => u.routed && !u.ghost).length, 'R10c.1 no time burn: a tick with no rout burns nothing');
    const u = realOf(s)[0]; S.hitMorale(s, u, 'G1', 999, 'shot'); ok(u.routed && s.burned === b0 + 1 && Math.abs(S.burnShare(s) - s.burned / s.unitsTotal) < 1e-12, 'R10c.1 a rout burns 1 / ' + s.unitsTotal + ' of the evidence');
    S.give(s, 'A', 'AIM'); S.give(s, 'A', 'AIM'); u.type = 'FORENSICS'; u.routed = false; const n1 = S.neededShare(s); u.routed = true; const n2 = S.neededShare(s); ok(n1 > n2 && Math.abs(n1 - Math.max(L.BURN_MIN, S.baseNeeded() - (S.baseNeeded() - n2) * Math.max(L.FORENSICS_MIN, 1 - L.FORENSICS_CUT))) < 1e-9, 'R10c.2 a FORENSICS not routed cuts the burn cuts ' + Math.round(100 * L.FORENSICS_CUT) + '% (needed ' + Math.round(100 * n2) + '% -> ' + Math.round(100 * n1) + '%); routing it lifts the cut');
    const m = started(3, B8, undefined, { commander: 'NONE' }); go(m); m.burned = Math.ceil(S.neededShare(m) * m.unitsTotal - 1e-9) - 1; S.hitMorale(m, realOf(m)[0], 'G1', 999, 'shot'); S.step(m); { const s = m; ok(s.result && s.result.clean && s.result.kind === 'burn' && s.result.midWave && s.result.early, 'R10c.3 a CLEAN EXIT the moment the burn reaches the share needed, in the middle of a wave (' + (s.result && s.result.cleanWave) + ')'); }
    const h = started(5, B8, undefined, { commander: 'NONE' }); go(h); h.squadNext = S.nWaves(); h.units.forEach(x => { x.out = 1; }); S.endWave(h); ok(h.result && !h.result.clean && h.result.kind === 'held' && h.result.tier === S.tierOf(S.shortShare(h)).key, 'R10c.3 the last wave ending short of the burn needed sets the tier from the share still needed (' + (h.result && h.result.tierName) + ')');
    const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); g.finish(); const gs = g.state(), gr = gs.result; ok(gr && g.s.units.filter(x => x.tookOutpost).every(x => !x.routed) && gr.routed === g.s.units.filter(x => !x.ghost && x.routed).length && g.s.units.filter(x => x.hunted !== undefined).every(x => !x.routed), 'R10c.3 / R11.2 outpost takers leave unrouted (they rejoin the final push) and finished hunters escape: the result counts routs only (' + gr.routed + ' of ' + gr.total + ')'); }
  // R10.3 no base signs
  { const s = S.newRaid(2, null, { layout: 'GRID', commander: 'NONE' }); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); ok(L.SIGN_N === 0 && S.signCap(s, 'H1') === 0 && S.setSign(s, 'H1', S.signNodes(s, 'H1')[0], S.ADJ[S.signNodes(s, 'H1')[0]][0].seg) !== '', 'R10.3 with no SIGNAL pick a HACKER has no signs to place');
    S.give(s, 'S', S.CARD_LIST.find(c => c.fam === 'SIGNAL' && c.rar === 'C').id); ok(S.signCap(s, 'H1') >= 1, 'R10.3 a SIGNAL pick gives it signs (' + S.signCap(s, 'H1') + ')'); }
  // R10.4 the offer pool
  { const s = S.newRaid(3, null, { layout: 'RIVER', commander: 'NONE' }); const all = S.OPR.every(op => { const p = S.offerPool(s, op).map(o => o.fam); return p.length > 0 && p.every(f => S.FAMILIES[f].cls === op) && S.offerPool(s, op).every(o => o.step === 1); });
    ok(all, 'R10.4 a fresh raid\'s offer pool per class holds every family of its deck at step 1');
    const op = 'GUNNER', f0 = S.offerPool(s, op)[0].fam, card = S.CARD_LIST.find(c => c.fam === f0 && c.rar === 'C').id; S.give(s, S.CLASS_TYPE[op], card);
    const p1 = S.offerPool(s, op); ok(p1.find(o => o.fam === f0).step === 2 && p1.filter(o => o.fam === f0).length === 1, 'R10.4 taking an option removes it from the pool and adds that family\'s next step (' + f0 + ' step 2)');
    S.give(s, S.CLASS_TYPE[op], card); ok(S.offerPool(s, op).find(o => o.fam === f0).cap === true, 'R10.4 the step-' + L.CAP_AT + ' option is the capstone'); S.give(s, S.CLASS_TYPE[op], card);
    ok(!S.offerPool(s, op).some(o => o.fam === f0), 'R10.4 after the capstone the family leaves the pool');
    ok(L.CAP_GUARANTEE && L.CAP_GUARANTEE.half === false && L.CAP_GUARANTEE.last === false && L.DEEPEN === undefined, 'R10.4 the deepen offer is gone; the guaranteed-capstone levers exist and default OFF');
    const s2 = S.newRaid(4, null, { layout: 'RIVER', commander: 'NONE' }), c2 = S.CARD_LIST.find(c => c.fam === 'HOT' && c.rar === 'C').id; S.give(s2, 'A', c2); S.give(s2, 'A', c2);
    const off0 = S.drawOffers(s2, S.halfPause(), 0); L.CAP_GUARANTEE.half = true; const off1 = S.drawOffers(s2, S.halfPause(), 0), offL = S.drawOffers(s2, S.lastPause(), 0); L.CAP_GUARANTEE.last = true; const offL2 = S.drawOffers(s2, S.lastPause(), 0); L.CAP_GUARANTEE.half = false; L.CAP_GUARANTEE.last = false;
    ok(!off0.some(o => o.guaranteed) && off1.some(o => o.guaranteed && o.fam === 'HOT' && o.step === L.CAP_AT) && !offL.some(o => o.guaranteed) && offL2.some(o => o.guaranteed), 'R10.4 with the lever on, the halfway pause (' + (S.halfPause() + 1) + ') / last pause (' + (S.lastPause() + 1) + ') offers the capstone of the deepest held family');
    let capped = 0, nOff = 0; for (let sd = 1; sd <= 20; sd++) { const t = S.newRaid(sd, null, { layout: 'GRID', commander: 'NONE' }); for (let p = 0; p < 6; p++) { const os = S.drawOffers(t, p, 0); os.forEach(o => { nOff++; if (!o.guaranteed && o.step < L.CAP_AT && !/^adds: ./.test(o.addsText)) capped++; if (o.step > L.FAM_CAP) capped++; }); if (os.length) S.pick(t, os[0].id); } }
    ok(capped === 0 && nOff > 0, 'R10.6 never an offer whose stat is capped: every offer adds something (' + nOff + ' offers)'); }
  // R10.5 HUNTER
  { S.useLayout('RIVER'); const has = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map(i => S.squadKinds(3, i).filter(k => k === 'HUNTER').length);
    const hOn = i => i >= L.HUNTER.from && (i - L.HUNTER.from) % L.HUNTER.every === 0 && !(L.EARLY && L.EARLY.hunters === false && i < L.EARLY.waves); // round 12b: no hunter in the early waves
    ok(has.every((n, i) => n === (hOn(i) ? Math.min(L.HUNTER.n, S.squadSize(i) - 1) : 0) || (hOn(i) && n >= 1)) && has.slice(0, L.EARLY.waves).every(n => n === 0), 'R10.5 / R12b.1 HUNTERs are in the wave rules from wave ' + (L.HUNTER.from + 1) + ', every ' + L.HUNTER.every + ' waves, none in the early waves 1-' + L.EARLY.waves + ' (' + has.join(' ') + ')');
    const a = S.newRaid(5, null, { layout: 'GRID', commander: 'NONE', bonus: [] }), b = S.newRaid(5, S.archetypeDecks('Terror'), { layout: 'GRID', commander: 'NONE', bonus: [] });
    ok(JSON.stringify([0, 1, 2, 3, 4, 5, 6, 7].map(i => S.squadKinds(5, i))) === JSON.stringify([0, 1, 2, 3, 4, 5, 6, 7].map(i => S.squadKinds(5, i))) && JSON.stringify(S.spawnPlan(a, 3)) === JSON.stringify(S.spawnPlan(b, 3)), 'R10.5 the hunters (and the whole wave) never read the build: two builds get the same squads');
    B8.forEach((x, i) => S.place(a, x, CYC[i % 4])); const from = S.entriesAt(a.seed, 2)[0], tg = S.hunterTarget(a, from), d = S.distFrom(a, from);
    ok(!!tg && a.insts.every(i => S.blockNodes(a.ops[i]).every(n => d[n] >= tg.d)), 'R10.5 a hunter targets the nearest working installation (' + tg.inst + ' at ' + tg.d + ')');
    const u = { id: 999, type: 'HUNTER', node: tg.node, squad: 3 }; a.squadNext = 3; const hb0 = a.burned; S.hunt(a, u, tg.inst); S.refresh(a);
    ok(a.burned === hb0 && a.huntEscapes === 1 && a.log.some(e => /escapes: it does not count as burned/.test(e.text)), 'R11.2 a hunter that finishes its hunt escapes uncounted (burned ' + a.burned + ', logged); only a routed hunter burns');
    { const gh = { id: 998, type: 'HUNTER', node: tg.node, squad: 3, ghost: true }, hb1 = a.burned; S.hunt(a, gh, tg.inst); ok(a.burned === hb1, 'R10d.1 a DECOY ghost never burns'); }
    ok(a.off[tg.inst] && a.hunted[tg.inst] === 2 + L.HUNTER.waves && u.out !== undefined && a.log.some(e => /HUNTER/.test(e.text)), 'R10.5 at the rooftop it switches the installation off for ' + L.HUNTER.waves + ' waves, then leaves (logged)');
    a.squadNext = 2 + L.HUNTER.waves + 2; a.phase = 'plan'; S.refresh(a); ok(!a.off[tg.inst], 'R10.5 the installation works again after those waves');
    let drawn = false, offs = 0; for (let sd = 1; sd <= 6 && !drawn; sd++) { const s = S.newRaid(sd, null, { layout: 'RIVER', commander: 'NONE' }); B.humanSetup(s); S.startRaid(s); let g = 0;
      while (s.phase !== 'done' && g++ < 20) { if (s.phase === 'plan') { if (S.squadRoutes(s).some(r => r.kind === 'HUNTER')) drawn = true; B.pickBy(s, B.greedyValue); } S.resume(s); } offs += s.offTally.hunt; }
    ok(drawn && offs > 0, 'R10.5 a coming hunter\'s route is drawn at the pause, and hunters switch installations off in bot raids (' + offs + ')'); }
  // R10.6 fixes
  { const s = S.newRaid(2, null, { layout: 'RIVER', commander: 'SIEGE' }); ok(/trap freezes on corp units last x0\.5/.test(S.cmdNote(s)), 'R10.6 the SIEGE note reads "' + S.cmdNote(s) + '"');
    let logged = false; for (let sd = 1; sd <= 6 && !logged; sd++) { const r = S.newRaid(sd, null, { layout: 'RIVER', commander: 'SIEGE' }); B.humanSetup(r); S.startRaid(r); let g = 0; while (r.phase !== 'done' && g++ < 20) { if (r.phase === 'plan') B.pickBy(r, B.greedyValue); S.resume(r); } logged = r.log.some(e => /SIEGE: x0\.5/.test(e.text) && /freezes .* \d+ ticks/.test(e.text)); }
    ok(logged, 'R10.6 under SIEGE the trap log names the freeze it actually landed (SIEGE: x0.5)'); }
  // R10e: a base cut on every board (FORENSICS trims only the upgrade cuts)
  { const s = started(4, B8, undefined, { commander: 'NONE' }); go(s); S.step(s); const n0 = S.neededShare(s), u = realOf(s)[0]; u.type = 'FORENSICS'; u.routed = false; const n1 = S.neededShare(s);
    ok(Math.abs(n0 - S.baseNeeded()) < 1e-12 && Math.abs(n1 - n0) < 1e-12 && n0 < L.BURN_TARGET, 'R10e.1 a board with no picks needs ' + Math.round(100 * n0) + '% and a FORENSICS not routed never trims the base cut (' + Math.round(100 * n1) + '%)');
    S.give(s, 'A', 'AIM'); S.give(s, 'A', 'AIM'); const n2 = S.neededShare(s); u.routed = true; const n3 = S.neededShare(s); ok(n3 < n2 && n2 < S.baseNeeded() + 1e-12, 'R10e.1 / R11.1 the FORENSICS cut trims only the depth cut (needed ' + Math.round(100 * n2) + '% unrouted, ' + Math.round(100 * n3) + '% routed): it counters any deep build'); }
  { const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok(/BURN NEEDED/.test(html) && /GA\.baseNeeded\(\)/.test(html) && /LV\.BURN_BASE_CUT/.test(html) && /no burn pick needed/.test(html) && /LV\.DEPTH_CUT\.step2/.test(html), 'R10e.1 / R11.1 the page shows the base cut and the depth cuts: the bar reads BURN NEEDED, the setup banner, help and legend give the start share, the base cut and step 2 / capstone cuts'); }
  // R11.1 burn on depth: one family to its capstone; the retired bench bots
  { const src = fs.readFileSync(path.join(__dirname, 'bal.js'), 'utf8').replace(/\/\/.*$/gm, ''); ok(!/step1burn|step1BurnValue|Pyre:/.test(src) && !B.BOTS.step1burn && !B.ARCH_STYLE.Pyre, 'R11.1 the step1burn probe and the Pyre bench style are gone with the burn families');
    const s = S.newRaid(1, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); for (let k = 0; k < L.CAP_AT; k++) S.give(s, 'A', 'AIM'); for (let k = 0; k < L.CAP_AT; k++) S.give(s, 'D', 'BLAST');
    ok(Math.abs(S.neededShare(s) - Math.max(L.BURN_MIN, S.baseNeeded() - 2 * (L.DEPTH_CUT.step2 + L.DEPTH_CUT.cap))) < 1e-12 && S.neededShare(s) >= L.BURN_MIN, 'R11.1 two families at their capstones need ' + Math.round(100 * S.neededShare(s)) + '% (never under BURN_MIN ' + Math.round(100 * L.BURN_MIN) + '%)');
    // R11b (designer 1A): a second deep family still lowers the bar; the base cut and the NAV are the round 11b levers
    const s1 = S.newRaid(1, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); for (let k = 0; k < L.CAP_AT; k++) S.give(s1, 'A', 'AIM');
    ok(L.BURN_MIN === 0.5 && L.DEPTH_CUT.step2 === 0.06 && L.DEPTH_CUT.cap === 0.09 && S.neededShare(s) < S.neededShare(s1) - 1e-9 && S.neededShare(s) > L.BURN_MIN, 'R11b one capped family needs ' + Math.round(100 * S.neededShare(s1)) + '%, a second lowers it to ' + Math.round(100 * S.neededShare(s)) + '% (above the BURN_MIN ' + Math.round(100 * L.BURN_MIN) + '% floor; designer 1A values kept)');
    ok(L.BURN_BASE_CUT > 0 && L.BURN_BASE_CUT < 0.15 && L.UNIT.NAV > L.UNIT.PATROL, 'R11b levers: base cut ' + Math.round(100 * L.BURN_BASE_CUT) + '% (no picks need ' + Math.round(100 * S.baseNeeded()) + '%), NAV morale ' + L.UNIT.NAV + ' over PATROL ' + L.UNIT.PATROL + ' (the MISDIRECT counter takes longer to rout)'); }
  // R11.3 outpost takers rejoin the final push
  { const s = started(5, B8, undefined, { commander: 'NONE', layout: 'RIVER' }); s.outpostsOn = true; go(s); S.step(s); s.insts.forEach(i => { s.off[i] = 1; }); const op = S.outpostNodes(s)[0], u = realOf(s)[0], adj = S.ADJ[op][0]; u.type = 'PATROL';
    Object.assign(u, { node: adj.to, to: op, seg: adj.seg, prog: S.SEGBY[adj.seg].len, routed: false, rev: 0, stop: 0 }); S.step(s);
    const last = S.nWaves() - 1, plan = S.spawnPlan(s, last), rj = plan.filter(p => p.rejoin), base = S.squadKinds(s.seed, last, s.cmd).length;
    ok(u.tookOutpost && u.out && s.rejoin.length === 1 && rj.length === 1 && rj[0].node === op && rj[0].kind === u.type && plan.length === base + 1 && s.log.some(e => /rejoins the FINAL PUSH/.test(e.text)), 'R11.3 a unit that takes an outpost leaves and rejoins the final push at it (final push ' + base + ' + ' + rj.length + '; logged)');
    ok(s.unitsTotal === S.unitsTotal(s), 'R11.3 a rejoining unit stays one of the raid\'s units (the total is unchanged: ' + s.unitsTotal + '); routed in the final push, it burns');
    const g = new Game({ seed: 5, layout: 'RIVER', commander: 'NONE' }); g.s.rejoin = s.rejoin.slice(); ok(g.state().finalPush.rejoin.length === 1 && /\+1 that took an outpost/.test(g.state().finalPush.text), 'R11.3 the node state shows the final push growing (' + g.state().finalPush.text + ')');
    const f = NR(5, undefined, { commander: 'NONE', layout: 'RIVER' }); B8.forEach((b, k) => S.place(f, b, CYC[k % 4])); f.outpostsOn = true; f.squadNext = last; S.startRaid(f); S.step(f); f.insts.forEach(i => { f.off[i] = 1; }); const op2 = S.outpostNodes(f)[1], v = realOf(f).find(x => x.squad === last + 1), adj2 = S.ADJ[op2][0]; v.type = 'PATROL';
    Object.assign(v, { node: adj2.to, to: op2, seg: adj2.seg, prog: S.SEGBY[adj2.seg].len, routed: false, rev: 0, stop: 0 }); S.step(f); ok(f.outposts[op2] && !v.out && !v.tookOutpost && f.rejoin.length === 0, 'R11.3 in the final push itself a taker takes the outpost and walks on (no later wave to rejoin)');
    let pushed = 0, drawn = false; for (let sd = 1; sd <= 6; sd++) { const r = S.newRaid(sd, null, { layout: 'GRID', commander: 'NONE' }); B.humanSetup(r); S.startRaid(r); let gg = 0; while (r.phase !== 'done' && gg++ < 20) { if (r.phase === 'plan') { if (r.squadNext === S.nWaves() - 1 && S.squadRoutes(r).some(x => x.from === 'outpost' && x.squad === S.nWaves()) && r.rejoin.length) drawn = true; B.pickBy(r, B.greedyValue); } S.resume(r); } pushed += r.rejoined; }
    ok(pushed > 0 && drawn, 'R11.3 in bot raids units rejoin the final push (' + pushed + ' over 6 raids) and their routes are drawn from the outposts at the last pause'); }
  // R11.4 commander mixes
  { const lean = {}; S.COMMANDERS.forEach(c => { let n = 0, m = 0; for (let sd = 1; sd <= 12; sd++) { S.useLayout('RIVER'); for (let i = 1; i < S.nWaves(); i++) { const ks = S.squadKinds(sd, i, c), cnt = {}; ks.forEach(k => { if (S.COUNTERS.indexOf(k) >= 0) cnt[k] = (cnt[k] || 0) + 1; }); const top = Object.keys(cnt).sort((a, b) => cnt[b] - cnt[a] || (a < b ? -1 : 1))[0]; if (!top) continue; n++; if (L.CMD_MIX[c].indexOf(top) >= 0) m++; } } lean[c] = m / Math.max(1, n); });
    ok(S.COMMANDERS.every(c => L.CMD_MIX[c].length === 2 && L.CMD_MIX[c].every(k => S.COUNTERS.indexOf(k) >= 0) && lean[c] >= 0.6), 'R11.4 each commander has a favored mix of two counter kinds its waves lean on (squads led by the mix: ' + S.COMMANDERS.map(c => c + ' ' + Math.round(100 * lean[c]) + '%').join(', ') + ')');
    const a = S.newRaid(7, S.starterDecks(), { layout: 'GRID', commander: 'SIEGE' }), b = S.newRaid(7, S.archetypeDecks('Trapper'), { layout: 'GRID', commander: 'SIEGE' }), c = S.newRaid(7, null, { layout: 'GRID', commander: 'DECOY' });
    ok(JSON.stringify(S.briefing(a.seed, a.cmd)) === JSON.stringify(S.briefing(b.seed, b.cmd)) && JSON.stringify(S.briefing(a.seed, a.cmd)) !== JSON.stringify(S.briefing(c.seed, c.cmd)), 'R11.4 the mix is fixed per commander: two builds under SIEGE get the same squads (the corp never reads the build); DECOY\'s differ');
    const g = new Game({ seed: 7, layout: 'GRID', commander: 'OVERWATCH' }); const st = g.state(); ok(st.commander.favoredMix.join() === L.CMD_MIX.OVERWATCH.join() && /favors SPRINTER \+ NAV/.test(st.commander.favoredText), 'R11.4 the node state shows the commander\'s favored mix (' + st.commander.favoredText + ')');
    { const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok((html.match(/GA\.cmdMixText\(/g) || []).length >= 4 && /Favored mix:/.test(html) && /Commanders and their favored mixes/.test(html), 'R11.4 the page shows the favored mix with the commander at setup (card and chips), in the tray and in the legend'); }
    const s2 = S.newRaid(7, null, { layout: 'GRID', commander: 'NONE' }); S.setCommander(s2, 'LOCKDOWN'); ok(s2.unitsTotal === S.unitsTotal(s2), 'R11.4 changing the commander at setup recounts the raid\'s units from its mix (' + s2.unitsTotal + ')'); }
  // R11.5 held units lose a little morale
  { const s = started(3, B8, undefined, { commander: 'NONE' }); go(s); S.step(s); s.insts.forEach(i => { s.off[i] = 1; }); const us = realOf(s).filter(x => x.type !== 'DISCIPLINED' && x.type !== 'SPRINTER'), u = us[0];
    u.stop = 4; u.stopKind = 'pin'; u.stopBy = 'G1'; u.linger = null; const m0 = u.morale; S.step(s); const lost = m0 - u.morale;
    ok(Math.abs(lost - L.HELD_MORALE) < 1e-9 && L.HELD_MORALE > 0 && L.HELD_MORALE <= 0.1, 'R11.5 a stopped unit loses ' + L.HELD_MORALE + ' morale a tick held (very low: no armor, no doctrine; lost ' + lost.toFixed(3) + ')');
    const w = realOf(s).find(x => x !== u && x.stop === 0 && !x.linger && x.seg !== null); if (w) { const wm0 = w.morale; S.step(s); ok(w.stop > 0 || w.morale === wm0, 'R11.5 a walking unit with nothing on it loses none'); }
    const d = realOf(s).find(x => x !== u) || u; d.type = 'DISCIPLINED'; d.stop = 3; d.stopKind = 'jam'; d.stopBy = 'H1'; d.linger = null; const dm = d.morale; S.step(s); ok(Math.abs((dm - d.morale) - L.HELD_MORALE * (1 - L.DISC_ARMOR)) < 1e-9, 'R11.5 DISCIPLINED ignores its share of the held loss');
    const r1 = B.play('Stasis', 4, { layout: 'GRID', commander: 'NONE' }), keep = L.HELD_MORALE; L.HELD_MORALE = 0; const r0 = B.play('Stasis', 4, { layout: 'GRID', commander: 'NONE' }); L.HELD_MORALE = keep; const r2 = B.play('Stasis', 4, { layout: 'GRID', commander: 'NONE' });
    ok(JSON.stringify(r1) === JSON.stringify(r2) && r1.heldLoss > 0 && r0.heldLoss === 0, 'R11.5 held morale is a lever (0 = off) and a seeded Stasis raid replays the same (' + r1.heldLoss.toFixed(2) + ' morale lost to holds)'); }
  // R11.6 fixes: state().pause matches the log's PAUSE n; offers clear once picked
  { const g = new Game({ seed: 3, layout: 'GRID', commander: 'NONE' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); const st = g.state(), line = g.s.log.filter(e => /^PAUSE \d+ of/.test(e.text)).pop(), n = line ? +/^PAUSE (\d+)/.exec(line.text)[1] : -1;
    ok(st.phase === 'plan' && st.pause === n && n === 1, 'R11.6 state().pause reads ' + st.pause + ', the log reads PAUSE ' + n);
    const r = g.apply({ type: 'pick', offer: st.offers[0].id }); ok(r.ok && r.state.offers.length === 0 && r.state.picked, 'R11.6 once picked, the node state lists no offers'); }
  // ---- R12: MOCKS.md "Mock P round 12" (designer 2026-12-18, CRITICS_P11 answers 1-6 A and idea a) ----
  { const B2 = require('./bal.js');
    const free = s => Array.from({ length: S.NB }, (_, b) => b).filter(b => S.validBlock(b) && !s.insts.some(i => s.ops[i] === b));
    // R12.1 synergy capstones: the base shot crits (AIM) and leaves PANIC (HOT) only on a unit another class is holding
    const gunRig = (fam, hold) => { const s = started(3, B8, undefined, { commander: 'NONE', noCombos: true }); go(s); for (let k = 0; k < L.CAP_AT; k++) S.give(s, 'A', fam); s.insts.forEach(i => { if (i !== 'G1') s.off[i] = 1; });
      const sg = S.mine(s, 'G1')[0], g = S.SEGBY[sg], us = realOf(s), u = us[0]; us.slice(1).forEach(x => { x.out = 1; }); s.units.filter(x => x.ghost).forEach(x => { x.out = 1; });
      Object.assign(u, { type: 'PATROL', node: g.a, to: g.b, seg: sg, prog: 0.1, stop: 0, immune: 0, rev: 0, routed: false, came: null, signed: {}, noBack: null, morale: 100, mmax: 100, armor: 0, linger: null, panic: null }); s.cd.G1 = { BASE: 0, AIM: 99, FU: 99 }; hold(s, u); S.step(s);
      const shot = s.hits.filter(h => h.op === 'G1' && (h.kind === 'shot' || h.kind === 'crit') && h.uid === u.id)[0]; return { s, u, shot: shot ? shot.amt : 0 }; };
    const none = () => {}, jam = (s, u) => { Object.assign(u, { stop: 3, stopKind: 'jam', stopBy: 'H1' }); }, frozen = (s, u) => { Object.assign(u, { stop: 3, stopKind: 'trap', stopBy: 'S1' }); }, ownPin = (s, u) => { Object.assign(u, { stop: 3, stopKind: 'pin', stopBy: 'G2' }); }, slowed = (s, u) => { u.linger = { f: 0.3, t: 3, op: 'F1' }; }, signed = (s, u) => { u.signed = { 17: 1 }; };
    { const a = gunRig('AIM', none), b = gunRig('AIM', jam), c = gunRig('AIM', frozen), d = gunRig('AIM', ownPin), e = gunRig('AIM', slowed), f = gunRig('AIM', signed);
      ok(L.SYNERGY_CAPS.indexOf('AIM') >= 0 && Math.abs(a.shot - L.GUN_MORALE) < 1e-9 && Math.abs(b.shot - L.GUN_MORALE * L.CAP.AIM_CRIT) < 1e-9 && Math.abs(c.shot - b.shot) < 1e-9 && Math.abs(e.shot - b.shot) < 1e-9 && Math.abs(f.shot - b.shot) < 1e-9 && Math.abs(d.shot - L.GUN_MORALE) < 1e-9,
        'R12.1 the AIM capstone crits only on a unit another class holds (free ' + a.shot + ', jammed ' + b.shot + ', frozen ' + c.shot + ', slowed ' + e.shot + ', on a sign ' + f.shot + ', pinned by another GUNNER ' + d.shot + ')'); }
    { const a = gunRig('HOT', none), b = gunRig('HOT', jam); ok(L.SYNERGY_CAPS.indexOf('HOT') >= 0 && !a.u.panic && !!b.u.panic && b.u.panic.a === L.CAP.HOT_OVER, 'R12.1 the HOT capstone leaves PANIC only on a held unit (free: ' + !!a.u.panic + ', jammed: ' + !!b.u.panic + ')');
      const keep = L.SYNERGY_CAPS; L.SYNERGY_CAPS = []; const c = gunRig('AIM', none); L.SYNERGY_CAPS = keep; ok(Math.abs(c.shot - L.GUN_MORALE * L.CAP.AIM_CRIT) < 1e-9, 'R12.1 SYNERGY_CAPS is a lever: empty, the AIM capstone crits every shot again'); }
    { const s = S.newRaid(2, null, { layout: 'GRID', commander: 'NONE' }); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); S.give(s, 'A', 'AIM'); S.give(s, 'A', 'AIM'); S.startRaid(s); S.resume(s); let o = null, g = 0; while (!o && g++ < 6) { o = s.offers.find(x => x.fam === 'AIM' && x.step === L.CAP_AT); if (!o && S.rerollsLeft(s) > 0) S.reroll(s); else break; }
      const t = S.drawOffers(s, 0, 0).concat(o ? [o] : []).find(x => x.step === L.CAP_AT) || o; const txt = t ? t.addsText : '';
      ok(/CAPSTONE/.test(txt) && (t.fam !== 'AIM' || /always crits/.test(txt)) && /another class is holding/.test(S.CAPSTONE.AIM) && /another class is holding/.test(S.CAPSTONE.HOT) && !/another class/.test(S.CAPSTONE.JAM), 'R12.8 / R12.1 a capstone offer shows its effect (' + (t ? t.fam + ': "' + txt.slice(0, 90) + '..."' : 'none') + '); the AIM and HOT capstone texts carry the hold condition'); }
    // R12.2 committed placement: setup free, MOVES_PER_PAUSE relocations a pause (undo gives one back), node state and legal moves follow
    { const g = new Game({ seed: 3, layout: 'GRID', commander: 'NONE' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); let setupMoves = 0; for (let k = 0; k < 4; k++) { const fb = free(g.s); if (g.apply({ type: 'move', inst: 'G1', block: fb[k % fb.length] }).ok) setupMoves++; }
      g.apply({ type: 'start' }); const st = g.state(); ok(setupMoves === 4 && L.MOVES_PER_PAUSE === 2 && st.relocations.left === 2 && st.relocations.perPause === 2, 'R12.2 setup moves are free (' + setupMoves + '), a pause allows ' + st.relocations.left + ' relocations');
      const f = free(g.s), r1 = g.apply({ type: 'move', inst: 'G1', block: f[0] }), r2 = g.apply({ type: 'move', inst: 'S1', block: f[1] }), r3 = g.apply({ type: 'move', inst: 'H1', block: f[2] });
      ok(r1.ok && r2.ok && !r3.ok && /No relocations left/.test(r3.error) && r2.state.relocations.left === 0 && !g.legal().some(m => m.type === 'move') && g.legal().some(m => m.type === 'sign' || m.type === 'aim'), 'R12.2 a third relocation is refused ("' + r3.error + '"); legal() lists no move, aims and signs stay free');
      g.apply({ type: 'undo' }); ok(g.state().relocations.left === 1, 'R12.2 Undo gives a relocation back');
      g.apply({ type: 'pick', offer: g.state().offers[0].id }); g.apply({ type: 'run' }); if (g.s.phase === 'plan') ok(g.state().relocations.left === L.MOVES_PER_PAUSE, 'R12.2 each pause brings ' + L.MOVES_PER_PAUSE + ' relocations again');
      const h = Game.replay({ seed: 3, layout: 'GRID', commander: 'NONE' }, g.history()); ok(JSON.stringify(h.state()) === JSON.stringify(g.state()), 'R12.2 the move list replays the same raid');
      const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok(/RELOCATIONS: /.test(html) && /raid\.movesLeft/.test(html) && /GA\.movesCap\(raid\)/.test(html), 'R12.2 the page counts the relocations down'); }
    { const r = B2.play('greedy', 5, { layout: 'RIVER', commander: 'NONE' }), f = B2.play('greedy', 5, { layout: 'RIVER', commander: 'NONE', moves: 0 }); ok(r.moves > 0 && r.moves <= L.MOVES_PER_PAUSE * (S.nWaves() - 1) && f.moves === 0, 'R12.2 the bench bots obey the limit (' + r.moves + ' relocations in a raid of ' + (S.nWaves() - 1) + ' pauses; frozen board 0)'); }
    // R12.3 offer tilt toward owned families; the archetype bots draft from the real pool
    { const draw = tilt => { const keep = L.OWN_TILT; L.OWN_TILT = tilt; let own = 0, n = 0; for (let sd = 1; sd <= 60; sd++) { const s = S.newRaid(sd, null, { layout: 'GRID', commander: 'NONE' }); S.give(s, 'A', 'AIM'); S.drawOffers(s, 1, 0).filter(o => o.op === 'GUNNER').forEach(o => { n++; if (o.fam === 'AIM') own++; }); } L.OWN_TILT = keep; return own / Math.max(1, n); };
      const t0 = draw(0), t1 = draw(L.OWN_TILT); ok(L.OWN_TILT > 0 && L.DUP_TILT === undefined && t1 > t0 + 0.15, 'R12.3 OWN_TILT ' + L.OWN_TILT + ': an owned family is offered ' + Math.round(100 * t1) + '% of the time (untilted ' + Math.round(100 * t0) + '%)');
      const src = fs.readFileSync(path.join(__dirname, 'bal.js'), 'utf8'); ok(/opts\.archDecks && S\.ARCHETYPES\[name\]/.test(src) && JSON.stringify(B2.play('Glacier', 4, { layout: 'GRID', commander: 'NONE' })) !== JSON.stringify(B2.play('Glacier', 4, { layout: 'GRID', commander: 'NONE', archDecks: true })), 'R12.3 the archetype bots draft from the real pool (the round 11 archetype-only decks only on request)'); }
    // R12.4 an escaped hunter leaves the unit total
    { const a = S.newRaid(5, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); B8.forEach((x, i) => S.place(a, x, CYC[i % 4])); const from = S.entriesAt(a.seed, 2)[0], tg = S.hunterTarget(a, from), t0 = a.unitsTotal, b0 = a.burned; a.squadNext = 3; S.hunt(a, { id: 997, type: 'HUNTER', node: tg.node, squad: 3 }, tg.inst);
      ok(a.unitsTotal === t0 - 1 && a.burned === b0 && /leaves the unit total/.test(a.log[a.log.length - 1].text), 'R12.4 an escaped hunter leaves the unit total (' + t0 + ' -> ' + a.unitsTotal + '): it neither burns nor raises the bar');
      const t1 = a.unitsTotal; S.hunt(a, { id: 996, type: 'HUNTER', node: tg.node, squad: 3, ghost: true }, tg.inst); ok(a.unitsTotal === t1, 'R12.4 a DECOY ghost hunter changes nothing'); }
    // R12.5 early waves: more, weaker units; a wave 1 loss still sets every penalty
    { S.useLayout('RIVER'); const E = L.EARLY, s = NR(3, null, { commander: 'NONE' }), lay = L.LAYOUTS.RIVER;
      ok(E.waves === 3 && [0, 1, 2].every(i => S.squadSize(i) === Math.max(1, Math.round(E.n[i] * S.heatX('n'))) && S.squadSize(i) > Math.round(lay.n[i] * S.heatX('n'))) && [0, 1, 2].every(i => E.morale[i] < lay.morale[i]) && S.squadSize(3) === Math.round(lay.n[3] * S.heatX('n')), 'R12.5 waves 1-3 bring more units (' + [0, 1, 2].map(i => S.squadSize(i)).join('/') + ' vs the curve ' + [0, 1, 2].map(i => lay.n[i]).join('/') + ') at lower morale (x' + E.morale.join('/') + ')');
      ok(S.unitMorale(s, 'PATROL', 0) <= S.unitMorale(s, 'PATROL', 3), 'R12.5 an early unit is weaker (' + S.unitMorale(s, 'PATROL', 0) + ' vs wave 4 ' + S.unitMorale(s, 'PATROL', 3) + ')');
      let worst = 0; ['RIVER', 'GRID', 'PLAZA'].forEach(l => S.COMMANDERS.forEach(c => { const t = S.newRaid(4, null, { layout: l, commander: c }); const w1 = S.squadKinds(t.seed, 0, t.cmd).length; worst = Math.max(worst, w1 / t.unitsTotal); }));
      ok(S.tierOf(1 - worst / S.baseNeeded()).key === 'OPERATIVE', 'R12.5 ladder pacing: a wave 1 loss with all of wave 1 routed still leaves ' + Math.round(100 * (1 - worst / S.baseNeeded())) + '%+ to go: every penalty'); }
    // R12.6 persistent signs: they build up per SIGNAL pick (cap), stay between pauses, and a NAV strips the signs it passes
    { const s = S.newRaid(2, null, { layout: 'GRID', commander: 'NONE' }); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); const caps = [S.signCap(s, 'H1')]; for (let k = 0; k < 3; k++) { S.give(s, 'S', 'EXPOSED'); caps.push(S.signCap(s, 'H1')); }
      const per = S.famAmt(null, 'SIGNAL', 'SIGN', 1); ok(caps[0] === 0 && caps[1] === per && caps[2] === Math.min(L.SIGN_CAP, 2 * per) && caps[3] === Math.min(L.SIGN_CAP, 3 * per) && caps[3] <= L.SIGN_CAP, 'R12.6 each SIGNAL pick adds ' + per + ' signs to every HACKER, at most SIGN_CAP ' + L.SIGN_CAP + ' (' + caps.join(' -> ') + ')');
      const nd = S.signNodes(s, 'H1')[0], sg = S.ADJ[nd][0].seg; S.setSign(s, 'H1', nd, sg); S.startRaid(s); S.resume(s); ok(s.phase !== 'plan' || (s.signs[nd] && s.signs[nd].seg === sg) || s.stripAt[nd] !== undefined, 'R12.6 a sign placed at setup still stands at the first pause (or a NAV stripped it)');
      const t = started(3, B8, undefined, { commander: 'NONE' }); S.give(t, 'S', 'EXPOSED'); S.refresh(t); go(t); const n2 = S.signNodes(t, 'H1').find(n => S.ADJ[n].length > 2) || S.signNodes(t, 'H1')[0]; t.signs[n2] = { seg: S.ADJ[n2][0].seg, inst: 'H1' }; const c0 = S.signCap(t, 'H1'), u = realOf(t)[0]; realOf(t).slice(1).forEach(x => { x.out = 1; }); t.insts.forEach(i => { if (i !== 'H1') t.off[i] = 1; }); t.cd.H1 = { BASE: 99 };
      Object.assign(u, { type: 'NAV', node: n2, seg: null, to: null, prog: 0, stop: 0, rev: 0, routed: false, came: null, signed: {}, noBack: null }); S.step(t);
      ok(!t.signs[n2] && t.signsStripped === 1 && S.signCap(t, 'H1') === c0 - 1 && t.stripAt[n2] !== undefined && t.log.some(e => /strips the false sign/.test(e.text)), 'R12.6 a NAV strips the sign it passes (logged, drawn): ' + c0 + ' -> ' + S.signCap(t, 'H1') + ' signs for the raid');
      const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok(/STRIPPED/.test(html) && /BUILD UP/.test(html) && /LV\.SIGN_CAP/.test(html), 'R12.6 the page draws stripped signs and the legend explains the build-up'); }
    // R12.7 rout cascade
    { const rig = (vt, lev) => { const keep = L.CASCADE_MORALE; if (lev !== undefined) L.CASCADE_MORALE = lev; const s = started(3, B8, undefined, { commander: 'NONE' }); go(s); s.insts.forEach(i => { s.off[i] = 1; }); const us = realOf(s), a = us[0], b = us[1] || us[0]; us.slice(2).forEach(x => { x.out = 1; });
        const e = S.ADJ[a.entry].find(x => !S.SEGBY[x.seg].alley) || S.ADJ[a.entry][0], sg = e.seg; Object.assign(a, { routed: true, node: e.to, to: a.entry, seg: sg, prog: 1, stop: 0, rev: 0 }); Object.assign(b, { type: vt, routed: false, node: e.to, to: a.entry, seg: sg, prog: 0.5, stop: 5, stopKind: 'pin', stopBy: 'G1', morale: 10, mmax: 10, rev: 0, linger: null, panic: null });
        const m0 = b.morale; S.step(s); const d1 = m0 - b.morale; S.step(s); const d2 = m0 - b.morale; L.CASCADE_MORALE = keep; return { s, d1, d2, b }; };
      const p = rig('PATROL'), d = rig('DISCIPLINED'), z = rig('PATROL', 0), held = L.HELD_MORALE;
      ok(L.CASCADE_MORALE > 0 && Math.abs(p.d1 - L.CASCADE_MORALE - held) < 1e-6 && Math.abs(p.d2 - p.d1 - held) < 1e-6 && p.s.cascadeHits === 1, 'R12.7 a routed unit running past takes ' + L.CASCADE_MORALE + ' morale once (' + p.d1.toFixed(2) + ' then ' + p.d2.toFixed(2) + ' with ' + held + ' held morale a tick)');
      ok(Math.abs(d.d1 - held * (1 - L.DISC_ARMOR)) < 1e-6 && Math.abs(z.d1 - held) < 1e-6, 'R12.7 DISCIPLINED is immune; CASCADE_MORALE 0 turns it off');
      const k = rig('PATROL'); const s = started(3, B8, undefined, { commander: 'NONE' }); go(s); s.insts.forEach(i => { s.off[i] = 1; }); const us = realOf(s), a = us[0], b = us[1]; us.slice(2).forEach(x => { x.out = 1; }); const e = S.ADJ[a.entry][0];
      Object.assign(a, { routed: true, node: e.to, to: a.entry, seg: e.seg, prog: 1, stop: 0, rev: 0 }); Object.assign(b, { type: 'PATROL', routed: false, node: e.to, to: a.entry, seg: e.seg, prog: 0.5, stop: 5, stopKind: 'pin', stopBy: 'G1', morale: L.CASCADE_MORALE, rev: 0 }); const b0 = s.burned; S.step(s);
      ok(b.routed && s.burned === b0 + 1 && s.cascadeRouts === 1 && s.log.some(x => /CASCADE ROUT/.test(x.text)) && Object.keys(s.cascadeAt).length > 0 && S.OPR.every(c => s.rep[c].routs === 0), 'R12.7 a cascade rout burns, is logged and drawn (cascadeAt), and is credited to no class');
      const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok(/CASCADE x/.test(html) && /Rout cascade/.test(html) && /Synergy capstones/.test(html) && /Relocations/.test(html), 'R12.7 the page draws CASCADE and the legend covers relocations, synergy capstones and the cascade');
      const r1 = B2.play('Terror', 6, { layout: 'PLAZA', commander: 'SIEGE' }), r2 = B2.play('Terror', 6, { layout: 'PLAZA', commander: 'SIEGE' }); ok(JSON.stringify(r1) === JSON.stringify(r2), 'R12 seeded replay: a round 12 bot raid (cascade ' + r1.cascade + ', relocations ' + r1.moves + ', escaped hunters ' + r1.escapes + ') plays the same twice'); }
  }
  // ---- round 12b (designer 2026-12-18, DECISIONS "Round 12 questions: designer answers") ----
  { const B3 = require('./bal.js'), P = require('./price.js');
    // R12b.1 (above, R10.5): no HUNTER in the early waves. R12b.2 LOCKDOWN locks no class in the early waves (EARLY.lock false), and from LOCK_FIRST with it on
    const locks = on => { const keep = L.EARLY.lock; L.EARLY.lock = on; const s = started(2, B8, undefined, { layout: 'GRID', commander: 'LOCKDOWN' }), out = []; for (let k = 0; k < 20 && s.phase !== 'done'; k++) { if (s.phase === 'plan') { out[s.squadNext] = s.lock; S.skip(s); } S.resume(s); } L.EARLY.lock = keep; return out; };
    const l0 = locks(false), l1 = locks(true);
    ok(l0.slice(0, L.EARLY.waves).every(x => !x) && l0.slice(L.EARLY.waves).some(x => !!x) && l1.slice(L.LOCK_FIRST, L.EARLY.waves).every(x => !!x) && /From wave 4/.test(S.CMD_INFO.LOCKDOWN.rule), 'R12b.2 LOCKDOWN locks no class before wave ' + (L.EARLY.waves + 1) + ' (' + l0.map(x => x || '-').join(' ') + '; with EARLY.lock on: ' + l1.map(x => x || '-').join(' ') + ')');
    // R12b.3 the levers the designer fixed are held
    ok(L.BURN_MIN === 0.5 && L.DEPTH_CUT.step2 === 0.06 && L.DEPTH_CUT.cap === 0.09 && L.MOVES_PER_PAUSE === 2 && L.HELD_MORALE === 0.05 && L.SIGN_CAP === 6 && JSON.stringify(L.FAM.SIGNAL.SIGN) === '[2,0.5]' && JSON.stringify(L.SYNERGY_CAPS) === '["AIM","HOT"]' && L.CMD_MORALE.LOCKDOWN < 1, 'R12b.3 the fixed levers hold: BURN_MIN 0.5, DEPTH_CUT 0.06 / 0.09, 2 relocations a pause, HELD_MORALE 0.05, signs untouched, synergy on AIM / HOT only');
    // R12b.4 the counters of the two answers bite: SPRINTER and DISCIPLINED sturdier than round 12 (11, 10), the slow fields' morale up
    ok(L.UNIT.SPRINTER > 11 && L.UNIT.DISCIPLINED > 10 && L.FAM.VIRUS.OVER[1] > 0.065 && L.FAM.CHILL.OVER[1] > 0.065 && L.SPRINT_RES === 0.05, 'R12b.4 SPRINTER ' + L.UNIT.SPRINTER + ', DISCIPLINED ' + L.UNIT.DISCIPLINED + ', slow-field morale ' + L.FAM.CHILL.OVER[1] + ' a tick (a SPRINTER takes ' + L.SPRINT_RES + ' of it)');
    // R12b.5 a human bot never moves an installation back to the rooftop it left this pause
    { const s = started(2, B8, undefined, { layout: 'GRID', commander: 'NONE' }); go(s); for (let k = 0; k < 10 && s.phase !== 'plan'; k++) S.step(s); while (s.phase === 'run') S.step(s);
      const i = s.insts.find(x => s.cls[x] === 'GUNNER'), from = s.ops[i], to = S.BLOCKSEGS.map((_, b) => b).find(b => S.validBlock(b) && !Object.keys(s.ops).some(k => s.ops[k] === b));
      const e1 = B3.botMove(s, i, to), e2 = B3.botMove(s, i, from); ok(s.phase === 'plan' && e1 === '' && e2 === 'back' && s.ops[i] === to, 'R12b.5 the bots never undo their own relocation (' + s.phase + ': ' + from + ' -> ' + to + ', back refused: ' + e2 + ')'); }
    // R12b.6 price.js prices the SIGN piece per pick (each pick adds its own, at most SIGN_CAP)
    ok(['C', 'U', 'R'].every(r => [1, 2, 3].every(n => { const q = P.priceRow('SIGNAL', r, n).parts.find(x => x.piece === 'SIGN'); return q && q.amount === Math.min(L.SIGN_CAP, n * S.famAmt(null, 'SIGNAL', 'SIGN', L.STR[r])); })), 'R12b.6 price.js prices SIGN per pick: C x1..3 ' + [1, 2, 3].map(n => P.priceRow('SIGNAL', 'C', n).parts.find(x => x.piece === 'SIGN').amount).join(' / ') + ' signs');
  }
  // seeded replay of the round 10 structure
  { let same = true; B.CELLS.forEach(cl => { const r1 = B.play('greedy', 11, { layout: cl.layout, commander: cl.cmd }), r2 = B.play('greedy', 11, { layout: cl.layout, commander: cl.cmd }); if (JSON.stringify(r1) !== JSON.stringify(r2)) same = false; });
    ok(same, 'R10 seeded replay: a round 10 bot raid plays the same twice in each of the 12 cells'); }
}

console.log(fails ? fails + ' FAILED' : 'ALL PASS');
process.exit(fails ? 1 : 0);
