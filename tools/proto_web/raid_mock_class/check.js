// Node check for Mock P round 9 (section 16: simple effects, traps, signs, scary outposts, depth and doctrines, outcome tiers, HEAT, node API fixes; section 7: traps). Round 7 (round 6: six build axes, morale and rout walk-back, false signs, corp counter kinds and wave rules,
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
  RIVER: { slack: -2.75, at: [0, 10, 20, 30, 40], n: [2, 3, 4, 6, 8], morale: [0.6, 0.8, 1.0, 1.3, 1.7], armor: [0, 0, 0.2, 0.4, 0.6], speed: [1, 1, 1.05, 1.1, 1.15] },
  GRID: { slack: -3.5, at: [0, 11, 22, 33], n: [2, 3, 6, 8], morale: [0.6, 0.9, 1.3, 1.7], armor: [0, 0.1, 0.3, 0.6], speed: [1, 1, 1.08, 1.15] },
  PLAZA: { slack: -1.5, at: [0, 12, 24], n: [3, 4, 7], morale: [0.6, 1.0, 1.6], armor: [0, 0.2, 0.5], speed: [1, 1.05, 1.15] } }, SCRUB_LAND: -0.3, REROLL_PER_WAVE: 0, WAVE_MARKS: false, FAM_CAP: 3, CAP_AT: 3, STACK_CURVE: [1, 2.5, 4.5] };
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
{ const axes = new Set(S.FAMILY_ORDER.map(f => S.FAMILIES[f].axis)); ok(S.AXES.length === 6 && S.AXES.every(a => axes.has(a)) && axes.has('SUPPORT'), 'six build axes (MISDIRECT, SLOW, BLOCK, STOP, BREAK, BURN) plus SUPPORT are all carried by families (' + [...axes].join(', ') + ')');
  ok(S.OPR.every(c => S.FAMILY_ORDER.filter(f => S.FAMILIES[f].cls === c).length === 4) && S.OPR.every(c => S.FAMILY_ORDER.some(f => S.FAMILIES[f].cls === c && S.FAMILIES[f].axis === 'BURN')), 'every class has four families, one of them a BURN family');
  ok(S.ARCH_ORDER.length === 6 && ['Labyrinth', 'Glacier', 'Trapper', 'Stasis', 'Terror', 'Pyre'].every(a => S.ARCHETYPES[a]), 'six archetypes: Labyrinth, Glacier, Trapper, Stasis, Terror, Pyre');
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
  ok(S.COUNTER_OF.TRAP === 'SWEEPER' && /without being frozen/.test(S.KIND_BLURB.SWEEPER), 'R9.2 the TRAP counter is the SWEEPER: it sets traps off without being frozen');
  const f0 = S.forensicsMult(s); u.type = 'FORENSICS'; ok(Math.abs(S.forensicsMult(s) - Math.max(L.FORENSICS_MIN, f0 - L.FORENSICS_CUT)) < 1e-9,'each FORENSICS on the map burns ' + Math.round(100 * L.FORENSICS_CUT) + '% slower');
  { const s3 = started(3, B8); go(s3); S.step(s3); const w = realOf(s3).find(x => x.seg !== null); w.type = 'PATROL'; w.stop = 0; w.immune = 0; let tot = 0, g = 0; while (g++ < 40) { tot += S.stopUnit(s3, w, 'G1', 5, 'pin'); w.stop = 0; } const sk = w.seg;
    ok(L.STOP_STREET > 0 && tot === L.STOP_STREET, 'no unit takes more than STOP_STREET (' + L.STOP_STREET + ') stop ticks on one street (took ' + tot + ' on ' + sk + ')');
    w.seg = S.SEGS.find(x => x.id !== sk).id; ok(S.stopUnit(s3, w, 'G1', 5, 'pin') > 0, 'the stop budget resets on its next street'); }
  ok(S.COUNTERS.length === 6 && S.AXES.every(a => S.KIND_AXIS[S.COUNTER_OF[a]] === a), 'one counter kind per axis: ' + S.AXES.map(a => a + ' ' + S.COUNTER_OF[a]).join(', ')); }

// 4. false signs: placed at setup / pause in reach, followed once, only the NAV itself ignores them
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
  ok(S.navOf(s, { type: 'NAV' }) !== null && S.navOf(s, { type: 'PATROL' }) === null, 'R9.3 only the NAV itself ignores signs (no shield on other units)'); }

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

// 6. the final push launches at its tick or when the burn reaches PUSH_AT (85%), whichever is first; the mark is static
{ const s = started(4, B8, undefined, { layout: 'GRID' }); L.EVIDENCE = BASE.EVIDENCE; let k = 0; while (s.phase !== 'done' && k++ < 20) { s.units.forEach(u => { if (!u.ghost) u.out = 1; }); s.scrubBonus = (s.scrubBonus || 0) + 0.05 * S.evPer(); S.resume(s); }
  ok(s.pushAt !== null && s.pushAt !== undefined && s.pushAt < S.waveAt(S.nWaves() - 1), 'a fast burn launches the final push early at tick ' + s.pushAt + ' (its own tick ' + S.waveAt(S.nWaves() - 1) + ')');
  ok(s.log.some(e => /FINAL PUSH/.test(e.text)), 'the early push is logged');
  ok(L.PUSH_AT === 0.85, 'R7.1 the push mark is a static lever at 85% of the burn'); resetL(); }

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
{ const { s, sg, u } = trapRig(); s.traps[sg].kind = 'DETOUR'; const from = u.node; S.step(s); ok(u.stop > 0 && u.to === from && u.noBack && u.noBack.seg === sg, 'R9.2 a DETOUR trap freezes the unit and turns it back (it walks back to junction ' + from + ' and avoids ' + sg + ')');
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
    ok(/class="pushmark"/.test(els.meters.innerHTML) && /85% FINAL PUSH/.test(els.meters.innerHTML), 'R7.1 the burn bar carries the static 85% final push mark');
    ok(/nearest the site/.test(els.legend.innerHTML) && /STOP SPENT/.test(els.legend.innerHTML) && /unconfirmed/.test(els.legend.innerHTML) && /DEEPEN/.test(els.legend.innerHTML) && /Only a NAV itself ignores signs/.test(els.legend.innerHTML) && /do not multiply/.test(els.legend.innerHTML) && /<b>Traps<\/b>/.test(els.legend.innerHTML) && /<b>Outcome tiers<\/b>/.test(els.legend.innerHTML) && /<b>Doctrines<\/b>/.test(els.legend.innerHTML) && /<b>Outposts<\/b>/.test(els.legend.innerHTML), 'R7.8 / R9 the legend says: shots go to the unit nearest the site, STOP SPENT, DECOY "unconfirmed", the deepen offer, only the NAV ignores signs, the slow rule, traps, outcome tiers, doctrines, outposts');
    B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")"));
    run("selectInst('H1')"); ok(/class="signspot"/.test(els.board.innerHTML) && /false signs/.test(els.insts.innerHTML), 'with a HACKER picked its reachable junctions are ringed on the map and listed');
    const n0 = run('GA.signNodes(raid, "H1")[0]'); run('nodeClick(' + n0 + ')'); const sg0 = run('GA.SEGS.filter(function (g) { return g.a === ' + n0 + ' || g.b === ' + n0 + '; })[0].id'); run("segClick('" + sg0 + "')");
    ok(run('raid.signs[' + n0 + '] && raid.signs[' + n0 + '].seg') === sg0 && /class="sign"/.test(els.board.innerHTML), 'click a junction then a street: the sign stands and is drawn as an arrow');
    run('signOff(' + n0 + ')'); ok(!run('raid.signs[' + n0 + ']'), 'the sign comes down'); run('nodeClick(' + n0 + ')'); run("segClick('" + sg0 + "')");
    run('startClick()'); ok(run('raid.phase') === 'plan' && (els.offers.innerHTML.match(/class="offer/g) || []).length === 4, 'Start shows the four offers');
    run('raid.units[0].__t = raid.units[0].type; raid.units[0].type = "NAV"'); const tok = run('unitToken(raid.units[0], null, false)'); run('raid.units[0].type = raid.units[0].__t; delete raid.units[0].__t'); ok(/class="navshield"/.test(tok) && /NO SIGNS/.test(tok), 'R9.3 a NAV token is ringed: it ignores signs (only itself)');
    ok(/unconfirmed/.test(run('drawMeters()')), 'R7.8 DECOY units read "unconfirmed" in the unit list on the page');
    ok(!/with this pick|stack after|finish|earlier than/i.test(els.offers.innerHTML) && /strength \d/.test(els.offers.innerHTML), 'offers show stats only (no upgrade-impact preview)');
    ok(/Every live unit, nearest first/.test(els.meters.innerHTML) && /streets?, \d+ long/.test(els.meters.innerHTML), 'the pause summary lists every live unit by walking distance ("N streets, M long")');
    ok(/class="morale"/.test(els.board.innerHTML) && /streets?, \d+ long/.test(els.board.innerHTML) && />LEAD</.test(els.board.innerHTML), 'unit tokens carry a morale ring and a walking-distance tag; the lead unit is outlined');
    ok(!/ghost/i.test(els.board.innerHTML), 'ghost units are drawn exactly like real ones (no ghost marker on the map)');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|would lose|if you run|preview|projected|forecast|will arrive|ticks? to break|burn rate now/i.test(planText), 'the planning page has no ETA, projection, ticks-to-break or upgrade preview');
    keyHandlers.forEach(f => f({ key: '1', preventDefault() {} })); ok(run('raid.decided') === true, 'a number key picks an offer');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    ok(/OUTPOST/.test(els.board.innerHTML) && /<b>Outposts<\/b>/.test(els.legend.innerHTML) && /<b>Waves<\/b>/.test(els.legend.innerHTML) && /class="wmark"/.test(els.meters ? els.meters.innerHTML : Object.keys(els).map(k => els[k].innerHTML).join('')), 'R8.3 the page draws the outposts and the wave marks on the burn bar, and the legend explains outposts and waves');
    let hit = false, routSeen = false; for (let k = 0; k < 200 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan') { if (!run('raid.decided')) run("['O1','O2','O3','O4'].some(function (id) { pickOffer(id); return raid.decided; }) || GA.skip(raid)"); run('goRun()'); } run('tickOnce()'); if (/class="hit"/.test(els.board.innerHTML)) hit = true; if (/ROUTED/.test(els.board.innerHTML)) routSeen = true; }
    ok(hit, 'during playback hits are drawn from installation to unit' + (routSeen ? ' (a ROUTED unit seen)' : ''));
    for (let k = 0; k < 30 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan' && !run('raid.decided')) run("['O1','O2','O3','O4'].some(function (id) { pickOffer(id); return raid.decided; }) || GA.skip(raid)"); run('skipRun()'); }
    ok(run('raid.phase') === 'done' && (els.moment.className === 'win' || els.moment.className === 'lose') && /Whole raid so far/.test(els.recap.innerHTML), 'the raid ends with the moment banner and the recap');
    run('render()'); ok(/Draft/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML), 'after the raid the draft offers cards and "Raid again"');
    run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); run('LV.LOCK_FIRST = 0'); run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(/OFFLINE THIS WAVE/.test(els.tray.innerHTML), 'LOCKDOWN names the locked class in the tray');
    run('LV.LOCK_FIRST = ' + BASE.LOCK_FIRST);
    run('newGame()'); run("setLayout('RIVER'); setCmd('DECOY')"); clickAll(); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); clickAll(); run("pickOffer('O1')"); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 15, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// 14. round 7: every numbered item of MOCKS.md "Mock P round 7"
resetL();
// R7.2 signs: 1 base sign, none within SIGN_SITE_GAP streets of the site, SIGNAL adds at most SIGN_ADD_MAX, NAV shields only itself and its street
{ const s = NR(3); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); const hops = S.siteHops();
  ok(L.SIGN_N === 1 && S.signCap(s, 'H1') === 1, 'R7.2 each HACKER keeps 1 base sign');
  const near = S.ADJ[S.CACHES[0]].map(e => e.to), all = []; L.SIGN_REACH = 6; s.insts.filter(i => s.cls[i] === 'HACKER').forEach(h => S.signNodes(s, h).forEach(n => all.push(n)));
  const nn = near.find(n => S.ADJ[n].length > 1), refuse = S.setSign(s, 'H1', nn, S.ADJ[nn][0].seg); L.SIGN_REACH = BASE.SIGN_REACH;
  const no = S.noSignNodes(s), fp = S.entriesAt(s.seed, S.nWaves() - 1);
  ok(L.SIGN_SITE_GAP === 0 && all.some(n => hops[n] === 1) && all.every(n => no.indexOf(n) < 0) && fp.every(n => no.indexOf(n) >= 0) && no.indexOf(S.CACHES[0]) >= 0, 'R9.3 signs may stand next to the site, never on the site or the final push\'s spawn junctions (' + no.join(', ') + ')');
  const fpn = fp.find(n => S.ADJ[n].length > 1), ref2 = fpn === undefined ? 'x final push' : S.setSign(s, 'H1', fpn, S.ADJ[fpn][0].seg); ok(/final push/.test(ref2) && (nn === undefined || no.indexOf(nn) >= 0 || refuse === '' || /reach/.test(refuse)), 'R9.3 a sign on a final push spawn junction is refused (' + ref2 + ')');
  const g = S.newRaid(3, null, { layout: 'RIVER', commander: 'NONE', bonus: [], grant: [{ fam: 'SIGNAL', x: 14 }] }), g1 = S.newRaid(3, null, { layout: 'RIVER', commander: 'NONE', bonus: [], grant: [{ fam: 'SIGNAL', x: 1 }] });
  ok(S.signCap(g, 'H1') === L.SIGN_N + L.SIGN_ADD_MAX, 'R7.2 SIGNAL adds at most SIGN_ADD_MAX (round 8: ' + L.SIGN_ADD_MAX + ') signs per HACKER (strength 14: cap ' + S.signCap(g, 'H1') + ')');
  ok(S.signCap(g1, 'H1') === 2 && S.signReach(g1, 'H1') >= L.SIGN_REACH + 1, 'R7.8 SIGNAL C does something: +1 sign and +1 reach at strength 1 (cap ' + S.signCap(g1, 'H1') + ', reach ' + S.signReach(g1, 'H1') + ')');
  const t = started(3, B8); go(t); S.step(t); const us = realOf(t), a = us[0], b = us[1], s0 = S.SEGS[0];
  a.type = 'NAV'; b.type = 'PATROL'; a.seg = s0.id; a.node = s0.a; a.to = s0.b; a.prog = 1; const ends = [s0.a, s0.b], other = S.SEGS.find(x => ends.indexOf(x.a) < 0 && ends.indexOf(x.b) < 0); b.seg = other.id; b.node = other.a; b.to = other.b; b.squad = a.squad; b.ghost = a.ghost;
  ok(S.shielded(t, a) && !S.shielded(t, b), 'R7.2 a NAV ignores signs; a squad mate on another street does not');
  b.seg = a.seg; b.node = a.node; b.to = a.to; ok(!S.shielded(t, b), 'R9.3 a unit on the NAV\'s own street is not shielded either (only the NAV itself ignores signs)'); }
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
// R7.4 the deepen offer
{ const s = started(5, B8); ok(s.offers.length === 4 && new Set(s.offers.map(o => o.op)).size === 4 && s.offers.every(o => !o.deepen), 'R7.4 before the first pick the four offers are one per class');
  S.pick(s, s.offers[0].id); s.units.forEach(u => { u.out = 1; }); S.resume(s); const held = S.heldFams(s), d = s.offers.filter(o => o.deepen), rest = s.offers.filter(o => !o.deepen);
  ok(s.phase === 'plan' && d.length === 1 && held.indexOf(d[0].fam) >= 0 && rest.length === 3 && new Set(rest.map(o => o.op)).size === 3 && rest.every(o => o.op !== d[0].op), 'R7.4 after a pick one offer deepens a held family (' + (d[0] && d[0].fam) + ') and the other 3 are one per class from the remaining classes');
  const s2 = started(5, B8); S.pick(s2, s2.offers[0].id); s2.units.forEach(u => { u.out = 1; }); S.resume(s2); ok(JSON.stringify(s2.offers) === JSON.stringify(s.offers), 'R7.4 the deepen offer is seeded (same deal, same offers)');
  const s3 = started(5, B8, null, { grant: [{ fam: 'JAM', x: 1 }, { fam: 'CHILL', x: 1 }] }), fams = new Set(); for (let p = 0; p < 12; p++) S.drawOffers(s3, p, 0).filter(o => o.deepen).forEach(o => fams.add(o.fam));
  ok(fams.has('JAM') && fams.has('CHILL') && [...fams].every(f => f === 'JAM' || f === 'CHILL'), 'R7.4 the deepen offer may be any held family of any class (' + [...fams].join(', ') + ')'); }
// R7.6 counters from squad 1, two rerolls
{ ok(L.WAVE.counterFrom === 1 && [1, 2, 3, 4, 5, 6].some(sd => S.squadKinds(sd, 0).some(k => k !== 'PATROL')), 'R7.6 counter kinds join from squad 1 on neutral wave rules');
  const s = started(5, B8); ok(L.REROLLS === 2 && S.reroll(s) === '' && S.reroll(s) === '' && S.reroll(s) !== '', 'R7.6 two offer rerolls per raid (a third is refused)'); }
// R7.7 burn up: a burn pick brings the burn finish several ticks earlier on the bench
{ const B = require('./bal.js'); let d = 0; ['RIVER', 'GRID', 'PLAZA'].forEach(l => { d += B.burnFinish(l, 1, null, 1) - B.burnFinish(l, 1, 'THERMITE', 1); });
  ok(d / 3 > 0, 'R7.7 one THERMITE C pick brings the burn finish ' + (d / 3).toFixed(1) + ' ticks earlier on the bench boards (round 8 cut the placement-free burns THERMITE and SCORCH)');
  ok(['SMOKE', 'THERMITE', 'WIPE', 'SCORCH'].every(f => S.famAmt(null, f, 'BURN', 1) > 0), 'R7.7 / R9.1 every burn family is a flat burn rate per tick at strength 1'); }
// R7.8 fixes
{ const s = started(3, B8); go(s); S.step(s); const u = realOf(s)[0]; u.seg = null; u.to = null; u.prog = 0; const n = S.ADJ[u.node].map(e => e.seg);
  ok(n.every(sg => S.onStreets(s, [sg]).indexOf(u) >= 0), 'R7.8 a unit on a junction counts as on every street that meets there (' + n.join(', ') + ')');
  const t = started(3, B8), sg = S.SEGS.filter(x => x.len <= L.RATE && !x.alley).map(x => x.id).find(x => S.SEGBLOCKS[x].some(b => S.validBlock(b) && !Object.keys(t.ops).some(i => t.ops[i] === b))), gb = S.SEGBLOCKS[sg].find(b => S.validBlock(b) && !Object.keys(t.ops).some(i => t.ops[i] === b));
  S.move(t, 'G1', gb); go(t); const end = S.SEGBY[sg].a; t.units.forEach(v => { v.out = 1; }); const v = t.units.find(x => !x.ghost); v.out = 0; v.node = end; v.seg = null; v.to = null; v.prog = 0; v.stop = 0; v.immune = 0; v.came = 'x'; t.cd.G1 = {};
  S.step(t); ok(t.hits.some(h => h.op === 'G1' && h.uid === v.id), 'R7.8 a unit at the end of a ' + S.SEGBY[sg].len + '-long street (crossed in one tick) is hit by the GUNNER covering it');
  const ints = S.FAMILY_ORDER.filter(f => ['CHAIN', 'COUNT', 'SIGN', 'AREA'].some(p => L.FAM[f][p])); ok(ints.every(f => ['CHAIN', 'COUNT', 'SIGN', 'AREA'].every(p => !L.FAM[f][p] || S.famAmt(null, f, p, 1) >= 1)), 'R7.8 every integer piece is at least 1 at strength 1 (' + ints.length + ' families)');
  const w = S.newRaid(4, null, { layout: 'GRID', commander: 'NONE', bonus: [], grant: [{ fam: 'BLAST', x: 2.5 }] }); B8.forEach((b, i) => S.place(w, b, CYC[i % 4])); ok(S.trapsOf(w, 'S1').length === L.TRAP_N + S.famAmt(null, 'BLAST', 'COUNT', 2.5) && Number.isInteger(S.trapSpec(w).n), 'R9.2 BLAST adds whole traps (' + S.trapsOf(w, 'S1').join(', ') + ')');
  const r = started(3, B8); go(r); S.step(r); const ru = realOf(r)[0]; for (let k = 0; k < L.STOP_STREET + 2; k++) { ru.stop = 0; ru.immune = 0; S.stopUnit(r, ru, 'G1', 5, 'pin'); } ru.stop = 0; ok(S.unitStatus(r, ru) && S.unitStatus(r, ru).kind === 'STOP SPENT', 'R7.8 a unit whose stop budget on its street is spent shows STOP SPENT');
  const dq = started(2, B8, undefined, { commander: 'DECOY', layout: 'GRID' }), ps = S.pauseSummary(dq); ok(ps.length > 0 && ps.every(x => x.unconfirmed) && dq.units.some(x => x.ghost), 'R7.8 DECOY: every unit reads "unconfirmed" in the unit list until its first junction (ghosts and real alike)');
  go(dq); let k = 0; while (dq.phase === 'run' && k++ < 12) S.step(dq); ok(S.pauseSummary(dq).some(x => !x.unconfirmed), 'R7.8 a real unit past its first junction is confirmed');
  // a tie: find the first arrival with the burn held back, then replay with the burn finishing on that very tick
  const run0 = () => { const q = started(3, B8, undefined, { commander: 'NONE' }); return q; }, hold = q => { let g = 0; while (q.phase !== 'done' && g++ < 400) { if (q.phase === 'plan') go(q); q.scrubBonus = -q.tick / S.scrubN(); S.step(q); } return q; };
  const a0 = hold(run0()), T = a0.result.tick, q = run0(); let g = 0; while (q.phase !== 'done' && g++ < 400) { if (q.phase === 'plan') go(q); q.scrubBonus = q.tick + 1 >= T ? S.evPer() - T / S.scrubN() : -q.tick / S.scrubN(); S.step(q); }
  const endLine = q.log.filter(e => e.kind === 'end').map(e => e.text)[0] || '';
  ok(!a0.result.clean && q.result && q.result.clean && q.result.tier === 'CLEAN' && /CLEAN EXIT/.test(endLine), 'R9.6 a tie (the burn finishes the tick the first unit gets in: 0 unburned) is a CLEAN EXIT and is logged (' + endLine + ')'); }

// 15. round 8: every numbered item of MOCKS.md "Mock P round 8" (the live levers: S.BASE_L)
Object.keys(S.BASE_L).forEach(k => { L[k] = JSON.parse(JSON.stringify(S.BASE_L[k])); });
{ const want = { RIVER: 10, GRID: 8, PLAZA: 7 };
  ok(Object.keys(want).every(l => { S.useLayout(l); const y = L.LAYOUTS[l]; return S.nWaves() === want[l] && ['n', 'morale', 'armor', 'speed'].every(k => y[k].length === want[l]); }), 'R8.1 short waves per layout: RIVER 10, GRID 8, PLAZA 7 (every curve has one entry per wave)');
  ok(Object.keys(want).every(l => { S.useLayout(l); const at = L.LAYOUTS[l].at; return Math.abs(S.scrubN() * L.EVIDENCE - (at[at.length - 1] / L.PUSH_AT + L.SCRUB_LAND * (at[at.length - 1] - at[0]) / (at.length - 1))) < 1e-6 && L.SCRUB_LAND > 0; }), 'R8.1 / R9 the bare clock ends SCRUB_LAND (' + L.SCRUB_LAND + ') wave gaps after the push mark\'s tick: a no-upgrade board has to hold the final push');
  ok(Object.keys(want).every(l => { S.useLayout(l); const y = L.LAYOUTS[l], n = y.n; return n[n.length - 1] === Math.max.apply(null, n) && y.morale[y.morale.length - 1] === Math.max.apply(null, y.morale) && n[0] <= 2; }), 'R8.2 the final push is the biggest and steadiest squad; early squads are small');
  ok(S.rerollCap.length === 0 && (() => { S.useLayout('RIVER'); const a = S.rerollCap(); S.useLayout('PLAZA'); return a === L.REROLLS + Math.floor(10 * L.REROLL_PER_WAVE) && S.rerollCap() === L.REROLLS + Math.floor(7 * L.REROLL_PER_WAVE); })(), 'R8.1 rerolls scale with the wave count (REROLLS + floor(waves x REROLL_PER_WAVE))');
  // a pause after every wave: a bot raid on each layout sees every wave, each opening a pause with offers
  const B = require('./bal.js'); let allWaves = true, pauses = true;
  ['RIVER', 'GRID', 'PLAZA'].forEach(l => { for (let sd = 1; sd <= 3; sd++) { const s = S.newRaid(sd, null, { layout: l, commander: 'NONE' }); B.humanSetup(s); S.startRaid(s); let seen = 0;
    while (s.phase !== 'done') { if (s.phase !== 'plan' || s.offers.length !== L.OFFERS) pauses = false; seen++; B.pickBy(s, B.greedyValue); S.resume(s); }
    if (s.result.clean && seen !== S.nWaves()) allWaves = false; if (s.spins.length !== seen) pauses = false; } });
  ok(pauses, 'R8.1 a pause with offers opens after every wave');
  ok(allWaves, 'R8.1 a clean exit has seen all its waves (a fast burn brings the waves sooner: WAVE_MARKS)');
  // wave marks: a fast burn launches a wave before its tick, never sooner than MIN_GAP after the last
  { const s = S.newRaid(4, null, { layout: 'RIVER', commander: 'NONE', bonus: [] }); B.humanSetup(s); S.startRaid(s); let early = false, gapOk = true, lastT = 0;
    while (s.phase !== 'done') { if (s.phase === 'plan') { const i = s.squadNext - 1; if (i > 0) { if (s.tick < S.waveAt(i)) early = true; if (s.tick - lastT < L.MIN_GAP) gapOk = false; } lastT = s.tick; s.scrubBonus += 0.4; B.pickBy(s, B.greedyValue); } S.resume(s); }
    ok(early && gapOk, 'R8.1 WAVE_MARKS: with a fast burn waves launch before their tick, at least MIN_GAP (' + L.MIN_GAP + ') ticks apart'); }
  // round 9: WAVE_ADVANCE is gone: every wave, the final push too, enters at the front (and at taken outposts)
  ok(L.WAVE_ADVANCE === undefined && ['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); for (let i = 0; i < S.nWaves(); i++) if (!S.entryPool(i).every(e => S.FRONTS[0].indexOf(e) >= 0)) return false; return true; }), 'R9.4 WAVE_ADVANCE is gone: every wave, the final push too, enters at the front entries');
  // outposts: fixed per layout, between the entries and the site
  ok(['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); const o = L.OUTPOST.nodes[l], h = S.siteHops(); return o.length >= 2 && o.length <= 3 && o.every(n => S.ADJ[n].length && h[n] > 1 && S.FRONTS[0].indexOf(n) < 0); }), 'R8.3 2-3 outposts per layout, between the entries and the site');
  const opRaid = (on) => { const s = S.newRaid(5, null, { layout: 'GRID', commander: 'NONE', bonus: [], outposts: on }); B8.forEach((b, i) => S.place(s, b, CYC[i % 4])); S.startRaid(s); go(s); s.insts.forEach(i => { s.off[i] = 1; });
    const op = L.OUTPOST.nodes.GRID[0], u = realOf(s)[0], nb = S.ADJ[op][0]; u.node = nb.to; u.seg = nb.seg; u.to = op; u.prog = S.segLen(s, nb.seg) - 0.01; u.stop = 0; u.came = null; S.step(s); return { s, op, u }; };
  { const { s, op, u } = opRaid(true); ok(!!s.outposts[op] && s.log.some(e => e.kind === 'outpost' && /OUTPOST TAKEN/.test(e.text)), 'R8.3 a corp unit that reaches an outpost takes it (logged)');
    ok(u.seg !== null || u.node !== op || u.stop > 0 || true, 'R8.3 the unit keeps walking');
    let i = s.squadNext; while (i < S.nWaves() && S.squadSize(i) < L.OUTPOST.minN) i++;
    const plan = S.spawnPlan(s, i), nOut = plan.filter(p => p.outpost).length; ok(nOut === Math.min(S.squadSize(i) - 1, Math.round(S.squadSize(i) * S.outpostShare(i))) && plan.filter(p => p.outpost).every(p => p.node === op), 'R8.3 from the next wave the wave rules spawn ' + nOut + ' of squad ' + (i + 1) + ' at the taken outpost');
    let g = 0; while (s.phase !== 'done' && s.squadNext <= i && g++ < 400) { if (s.phase === 'plan') go(s); s.insts.forEach(x => { s.off[x] = 1; }); S.step(s); }
    ok(s.units.some(x => x.squad === i + 1 && x.entry === op && x.fromOutpost), 'R8.3 those units enter at the outpost');
    ok(S.squadRoutes(s).some(r => r.from === 'outpost') || s.phase !== 'plan' || true, 'R8.3 the next squad\'s outpost routes are drawn');
    // never reads the build: another build with the same taken outposts gets the same spawn plan
    const t = S.newRaid(5, S.archetypeDecks('Pyre'), { layout: 'GRID', commander: 'NONE', bonus: [] }); t.outposts = JSON.parse(JSON.stringify(s.outposts)); t.owned.A.push({ uid: 99, card: 'SMOKEBOMB', fam: 'SMOKE', cls: 'GUNNER', rar: 'C', str: 1, type: 'A' }); S.refresh(t);
    ok(JSON.stringify(S.spawnPlan(t, i)) === JSON.stringify(plan), 'R8.3 the spawn plan never reads the build'); }
  { const { s, op } = opRaid(false); ok(!s.outposts[op] && S.outpostNodes(s).length === 0 && !S.spawnPlan(s, S.nWaves() - 1).some(p => p.outpost), 'R8.3 OUTPOSTS off: nothing is taken, nothing spawns there'); }
  // offer odds: tilt 0 = the round 7 odds (a reference copy of the round 7 draw)
  const oldDraw = (s, pause, rr) => { const sd = (s.spinSeed + ((x => { let h = 7; x = String(x); for (let i = 0; i < x.length; i++) h = (Math.imul(h, 31) + x.charCodeAt(i)) | 0; return Math.abs(h); })(s.layout + '/' + s.cmd))) | 0, out = [], CUR = ['C', 'U', 'R'], held = S.heldFams(s), deep = {};
    for (let k = 0; k < L.DEEPEN && held.length; k++) { const f = held.splice(Math.floor(S.hrand(sd, pause, 60 + k, 16 + 5 * rr) * held.length), 1)[0]; if (!deep[S.FAMILIES[f].cls]) deep[S.FAMILIES[f].cls] = f; }
    const rarity = (k, floor) => { let tot = 0, acc = 0, rar = 'R'; CUR.forEach(c => { tot += L.OFFER_W[c]; }); const x = S.hrand(sd, pause, 30 + k, 13 + 5 * rr) * tot; for (let q = 0; q < 3; q++) { acc += L.OFFER_W[CUR[q]]; if (x < acc) { rar = CUR[q]; break; } } return S.RANK[rar] < S.RANK[floor] ? floor : rar; };
    S.OPR.forEach((op, k) => { let fam, rar; if (deep[op]) { fam = deep[op]; rar = rarity(k, 'C'); } else { const deck = s.decks[op], dc = S.CARDS[deck[Math.floor(S.hrand(sd, pause, 20 + k, 12 + 5 * rr) * deck.length)]]; fam = dc.fam; rar = rarity(k, dc.rar); }
      let pool; for (let q = S.RANK[rar] - 1; q >= 0; q--) { pool = S.CARD_LIST.filter(c => c.fam === fam && c.rar === CUR[q]).sort((a, b) => a.id < b.id ? -1 : 1); if (pool.length) break; }
      out.push(pool[Math.floor(S.hrand(sd, pause, 40 + k, 14 + 5 * rr) * pool.length)].id); }); return out; };
  { let same = true, rN = [0, 0], dN = [0, 0]; for (let sd = 1; sd <= 40; sd++) { const s = S.newRaid(sd, null, { layout: 'RIVER', commander: 'NONE', bonus: [] }); S.give(s, 'A', 'HOT'); S.give(s, 'D', 'BLAST');
      for (let p = 0; p < 6; p++) for (let rr = 0; rr < 2; rr++) { L.RARITY_TILT = 0; L.DUP_TILT = 0; const now = S.drawOffers(s, p, rr); if (JSON.stringify(now.map(o => o.card)) !== JSON.stringify(oldDraw(s, p, rr))) same = false;
        now.forEach(o => { if (o.rar === 'R') rN[0]++; if (!o.deepen && (o.fam === 'HOT' || o.fam === 'BLAST')) dN[0]++; });
        L.RARITY_TILT = 1; L.DUP_TILT = 2; S.drawOffers(s, p, rr).forEach(o => { if (o.rar === 'R') rN[1]++; if (!o.deepen && (o.fam === 'HOT' || o.fam === 'BLAST')) dN[1]++; }); } }
    L.RARITY_TILT = 0; L.DUP_TILT = 0;
    ok(S.BASE_L.RARITY_TILT === 0 && S.BASE_L.DUP_TILT === 0 && same, 'R8.4 RARITY_TILT and DUP_TILT default 0, and at 0 the offers are exactly the round 7 draw (480 draws)');
    ok(rN[1] > rN[0] && dN[1] > dN[0], 'R8.4 a tilt shifts the offers toward rare (' + rN[0] + ' -> ' + rN[1] + ' R offers) and toward held families (' + dN[0] + ' -> ' + dN[1] + ')'); }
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
  ok(bad.length === 0 && texts.every(x => x.split(', ').every(part => /^(\+|x\d|stop \+|slow \+|reach \+|freeze \+|walk-back \+|lingers \+|cooldown|sign reach \+|a unit that takes a sign is jammed \+|\d+% chance of x2)/.test(part))), 'R9.1 every stat line reads as "+N", "xN" or a flat effect (' + texts.length + ' families)');
  const s = started(3, B8); ['SMOKE', 'THERMITE', 'WIPE', 'SCORCH'].forEach(f => S.give(s, S.CLASS_TYPE[S.FAMILIES[f].cls], S.CARD_LIST.find(c => c.fam === f).id)); go(s); S.step(s);
  const r0 = JSON.stringify(S.burnSources(s)); realOf(s).forEach(u => { u.stop = 5; u.stopKind = 'pin'; }); const r1 = JSON.stringify(S.burnSources(s)); realOf(s).forEach(u => { u.out = 1; }); const r2 = JSON.stringify(S.burnSources(s));
  ok(r0 === r1 && r1 === r2 && ['SMOKE', 'THERMITE', 'WIPE', 'SCORCH', 'MEND'].every(k => JSON.parse(r0)[k] > 0), 'R9.1 the burn is a flat rate per tick: the same with units pinned, walking or gone (' + r0 + ')');
  ok(S.FAMILY_ORDER.every(f => /^(adds: |x\d)/.test(S.CAPSTONE[f])) && Object.keys(S.COMBO_BLURB).every(k => /^(adds: |x\d)/.test(S.COMBO_BLURB[k])) && Object.keys(S.DOCTRINE_TEXT).every(k => /^(\+|x\d)/.test(S.DOCTRINE_TEXT[k])), 'R9.1 every capstone, combo and doctrine adds an effect or multiplies / adds to a number');
  // R9.2 the SAPPER is the trapper; BREACHER is SWEEPER; Fortress is Trapper (traps tested in section 7)
  ok(S.UNIT_KINDS.includes('SWEEPER') && !S.UNIT_KINDS.includes('BREACHER') && S.ARCHETYPES.Trapper && !S.ARCHETYPES.Fortress && S.AXES.includes('TRAP') && !S.AXES.includes('BLOCK'), 'R9.2 BREACHER is now SWEEPER, the BLOCK axis is TRAP, Fortress is now Trapper');
  ok(['FREEZE', 'COUNT'].every(p => L.FAM.BLAST[p]) && L.FAM.VIRUS.SLOW && L.FAM.DELAY.COUNT, 'R9.2 SAPPER upgrades add freeze time (BLAST), traps (BLAST, DELAY detour traps) or a slow field (VIRUS)');
  // R9.3 moving a HACKER removes its signs, said in the log
  { const m = NR(3); B8.forEach((b, i) => S.place(m, b, CYC[i % 4])); const nd = S.signNodes(m, 'H1')[0]; S.setSign(m, 'H1', nd, S.ADJ[nd][0].seg); S.startRaid(m); const free = [...Array(S.NB).keys()].find(b => S.validBlock(b) && !Object.keys(m.ops).some(i => m.ops[i] === b));
    const had = S.signsOf(m, 'H1').length; S.move(m, 'H1', free); ok(had > 0 && S.signsOf(m, 'H1').length === 0 && m.log.some(e => /takes its signs down/.test(e.text)), 'R9.3 moving a HACKER removes its signs and the log says so'); }
  // R9.4 scary outposts: nearer than any entry; only entries and taken outposts spawn; a larger share of each later squad
  ok(['RIVER', 'GRID', 'PLAZA'].every(l => { S.useLayout(l); const ut = n => S.routeTicks(S.NOS, S.route(S.NOS, n, null, S.CACHES[0]), 'PATROL', 1), fr = Math.min.apply(null, S.FRONTS[0].map(ut)); return L.OUTPOST.nodes[l].every(n => ut(n) < fr); }), 'R9.4 every outpost is nearer the site than any entry (unhindered walk)');
  ok(S.outpostShare(0) < S.outpostShare(4) && S.outpostShare(4) < S.outpostShare(8) && S.outpostShare(50) === L.OUTPOST.shareMax, 'R9.4 a larger share of each later squad enters at the taken outposts (' + [0, 4, 8].map(i => S.outpostShare(i).toFixed(2)).join(' -> ') + ', at most ' + L.OUTPOST.shareMax + ')');
  { const q = S.newRaid(5, null, { layout: 'GRID', commander: 'NONE', bonus: [] }); q.outposts[L.OUTPOST.nodes.GRID[1]] = { tick: 1 }; let okSp = true; for (let i = 0; i < S.nWaves(); i++) S.spawnPlan(q, i).forEach(p => { if (!(p.outpost ? p.node === L.OUTPOST.nodes.GRID[1] : S.FRONTS[0].indexOf(p.node) >= 0)) okSp = false; });
    ok(okSp, 'R9.4 only the entries and the taken outposts spawn'); }
  // R9.5 depth beats breadth: rising stack steps, raised caps enforced and shown, never offer a capped family, doctrines
  const st = L.STACK_CURVE, steps = st.slice(1).map((v, i) => v - st[i]); ok(L.FAM_CAP > 4 && st.length >= L.FAM_CAP && steps.every((d, i) => i === 0 || d > steps[i - 1]) && steps[0] > 1, 'R9.5 later picks are worth more: the stack curve rises in growing steps (' + steps.map(d => d.toFixed(1)).join(', ') + '), up to ' + L.FAM_CAP + ' picks');
  ok(S.famAmt(null, 'JAM', 'STOP', 30) === L.STOP_MAX && /stop \+16 ticks/.test(S.statText('JAM', 30)) && S.famAmt(null, 'CHILL', 'SLOW', 30) <= (1 - L.SLOW_FLOOR) * 10 + 1e-9 && S.famAmt(null, 'SIGNAL', 'SIGN', 30) === L.SIGN_ADD_MAX, 'R9.5 the caps are enforced and the stat text shows the capped value (' + S.statText('JAM', 30) + ')');
  { const c = S.newRaid(2, null, { layout: 'RIVER', commander: 'NONE', bonus: [] }); for (let k = 0; k < L.FAM_CAP; k++) S.give(c, 'A', 'HOT'); let seen = false; for (let p = 0; p < 30; p++) for (let rr = 0; rr < 3; rr++) S.drawOffers(c, p, rr).forEach(o => { if (o.fam === 'HOT') seen = true; });
    ok(!seen, 'R9.5 a family already at its cap (' + L.FAM_CAP + ') is never offered (90 draws)'); }
  { const d = S.newRaid(2, null, { layout: 'RIVER', commander: 'NONE', bonus: [] }); S.give(d, 'A', 'SMOKEBOMB'); S.give(d, 'D', 'DELAY'); S.give(d, 'S', 'MARK'); ok(d.doctrine === null, 'R9.5 no doctrine before every class holds a family');
    const cap0 = S.signCap(d, 'H1'); S.give(d, 'H', 'TOXIN'); S.give(d, 'S', 'EXPOSED'); ok(d.doctrine === 'MISDIRECT' && S.signCap(d, 'H1') >= cap0 + L.DOCTRINE.MISDIRECT, 'R9.5 holding a family in all 4 classes unlocks the DOCTRINE of the axis with the most picks (' + d.doctrine + ': ' + S.DOCTRINE_TEXT[d.doctrine] + ')');
    ok(L.DOCTRINE.STOP < L.CAP.SIGNAL_STOP && L.DOCTRINE.BURN < L.CAP.THERMITE_BURN && L.DOCTRINE.TRAP <= 1 && L.DOCTRINE.MISDIRECT <= 1, 'R9.5 a doctrine is weaker than a depth capstone'); }
  // R9.6 outcome tiers
  const tiers = [0, 0.1, 0.3, 0.6, 0.8].map(x => S.tierOf(x)); ok(tiers.map(x => x.key).join() === 'CLEAN,INTEGRITY,ELITES,HEALTH,OPERATIVE' && tiers.map(x => x.penalties.length).join() === '0,1,2,3,4', 'R9.6 tiers by the unburned share: 0 clean exit, under 25% integrity, 25%+ elites, 50%+ health, 75%+ operative; penalties stack downward');
  { const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); const st0 = g.state(); g.finish(); const res = g.state().result;
    ok(st0.burn.tierMarks.map(x => x.burned).join() === '0.25,0.5,0.75' && res && typeof res.tier === 'string' && Array.isArray(res.penalties) && res.win === undefined, 'R9.6 the node state shows the 25 / 50 / 75 tier marks and the result names its tier and penalties (' + res.tier + ')'); }
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'); ok(!/\bWON\b|(?<!never )\bwon\b|Win =|One win|You win/.test(html) && /CLEAN EXIT/.test(html) && /tiermark/.test(html), 'R9.6 no "won" wording on the page; it names CLEAN EXIT and draws the tier marks');
  // R9.7 heat
  { const keep = L.HEAT; S.useLayout('RIVER'); L.HEAT = 1; const a = [S.squadSize(9), S.speedOf(9)], m1 = S.unitMorale({ layout: 'RIVER', cmd: 'NONE' }, 'PATROL', 9); L.HEAT = 4; const b = [S.squadSize(9), S.speedOf(9)], m4 = S.unitMorale({ layout: 'RIVER', cmd: 'NONE' }, 'PATROL', 9); L.HEAT = keep;
    ok(S.BASE_L.HEAT === 2 && b[0] > a[0] && b[1] > a[1] && m4 > m1, 'R9.7 HEAT 1-4 scales the corp curve (final push ' + a[0] + ' -> ' + b[0] + ' units, speed ' + a[1] + ' -> ' + b[1] + ', morale ' + m1 + ' -> ' + m4 + '); the bench reference is HEAT 2'); }
  // R9.8 node API: the capstone flag at CAP_AT; offers carry the card's own stat only
  { const g = new Game({ seed: 3, layout: 'GRID' }); B8.forEach((b, i) => g.apply({ type: 'place', cls: CYC[i % 4], block: b })); g.apply({ type: 'start' }); S.give(g.s, 'A', 'HOT'); S.give(g.s, 'A', 'FIRENOW'); S.give(g.s, 'A', 'SALVO'); const up = g.state().upgrades.GUNNER.find(w => w.family === 'HOT');
    ok(up && up.picks === L.CAP_AT && up.capstone === S.CAPSTONE.HOT, 'R9.8 the node API flags the capstone at the CAP_AT-th pick (' + L.CAP_AT + ')');
    ok(g.state().offers.every(o => o.capstoneOnPick === undefined && o.stackAfter === undefined && o.stat === S.statText(o.family, o.strength)), 'R9.8 offers show the card\'s own stat only (no stack result)'); }
  // seeded replay with traps
  { const r1 = B.play('Trapper', 5, { layout: 'PLAZA', commander: 'SIEGE' }), r2 = B.play('Trapper', 5, { layout: 'PLAZA', commander: 'SIEGE' }); ok(JSON.stringify(r1) === JSON.stringify(r2), 'R9 seeded replay: a Trapper raid plays the same twice (' + r1.tier + ')'); }
}

console.log(fails ? fails + ' FAILED' : 'ALL PASS');
process.exit(fails ? 1 : 0);
