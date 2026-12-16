// Node check for Mock P round 5 (Class Installations: one win, burn the evidence; burn upgrade families; the node API). Usage: node check.js [--log]   (exit 0 = pass). No browser needed: the page is exercised through a stub DOM.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./class_sim.js');
const L = S.LEVERS, BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.scrubBonus, s.tick, s.will, s.firedLog, s.spins, s.cmdLog, s.owned, s.jackFired, s.ops, s.blocks, s.layout, s.cmd, s.bonus, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
const CYC = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];   // class order of the placements: ids G1 S1 H1 F1 G2 S2 H2 F2 (types A D S H)
/** A new raid on a fixed test stage: the RIVER map, the quiet DECOY commander (it only draws a route), no bonus rooftops, unless opts say otherwise. */
const NR = (seed, decks, opts) => S.newRaid(seed, decks, Object.assign({ layout: 'RIVER', commander: 'DECOY', bonus: [] }, opts));
/** A started raid with installations on the given blocks (classes cycle GUNNER SAPPER HACKER FIXER). */
function started(seed, blocks, decks, opts) { const s = NR(seed, decks, opts); blocks.forEach((b, i) => { const r = S.place(s, b, CYC[i % 4]); if (r) throw new Error(r); }); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
/** Test shortcut for "a pick is taken, then Run" (nothing picked): the page never offers a skip. */
const go = s => { s.decided = true; s.pickedId = null; return S.begin(s); };
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
const PA = (() => { for (let b = 0; b < S.NB - 1; b++) if (b % 6 < 5 && S.BLOCKSEGS[b].some(x => S.BLOCKSEGS[b + 1].includes(x))) return [b, b + 1]; })();
const touches = (a, b) => S.BLOCKSEGS[a].some(x => S.BLOCKSEGS[b].includes(x));
function fillers(avoid, n) { const out = []; for (let b = S.NB - 1; b >= 0 && out.length < n; b--) if (avoid.indexOf(b) < 0 && avoid.concat(out).every(x => !touches(x, b))) out.push(b); return out; }
/** A raid with installations of class ca on pa and cb on pb, the other six (the remaining class quota) on fillers far away. */
function pairRaid(seed, pa, pb, ca, cb, opts) {
  const s = NR(seed, undefined, opts), f = fillers([pa, pb], 6), rest = []; S.OPR.forEach(c => { for (let k = 0; k < 2; k++) rest.push(c); }); rest.splice(rest.indexOf(ca), 1); rest.splice(rest.indexOf(cb), 1);
  S.place(s, pa, ca); S.place(s, pb, cb); f.forEach((b, i) => S.place(s, b, rest[i])); const r = S.startRaid(s); if (r) throw new Error(r); return s;
}
const farFrom = a => { for (let b = 0; b < S.NB; b++) if (b !== a && !touches(a, b)) return b; };
const idsOf = (s, c) => s.insts.filter(i => s.cls[i] === c);
const clear = s => { s.units.forEach(u => { u.out = 1; }); };
const nextPause = s => { clear(s); S.resume(s); };
const routesKey = x => JSON.stringify(S.squadRoutes(x).map(y => y.nodes));
/** Put unit u on street sg at the given progress (a test stage). */
const stage = (u, sg, prog) => { u.seg = sg; u.node = S.SEGBY[sg].a; u.to = S.SEGBY[sg].b; u.prog = prog || 0; };
/** Run a raid from setup to its end by a bot that clears the board at each pause (corp held off). */
resetL();


// 1. the district, the crew, the cards
{ ok(S.R === 7 && S.NB === 36 && S.BRIDGES.length === 2 && S.FRONTS[0].length >= 4, 'mock N\'s district: 6x6 blocks (' + S.SEGS.length + ' street segments), river with 2 bridges, an entry pool of ' + S.FRONTS[0].length + ' nodes');
  ok(S.OPR.join() === 'GUNNER,SAPPER,HACKER,FIXER' && S.OPR.every(k => S.STARTER[k].length === 8 && S.STARTER[k].every(id => S.CARDS[id].cls === k)), 'four operatives, each with an 8-card starter deck of its own class (six plain cards plus two of its burn family)');
  ok(Object.keys(S.CARDS).every(id => S.CARDS[id].str === ({ C: 1, U: 2, R: 3 })[S.CARDS[id].rar]) && S.CARD_LIST.length === 74, 'rarity sets strength (common 1, uncommon 2, rare 3) over the ' + S.CARD_LIST.length + ' cards of the 12 raid families plus the 4 burn families');
  const dataDir = path.join(__dirname, '..', 'export_fourwedge', 'data');
  if (fs.existsSync(path.join(dataDir, 'families.json')) && fs.existsSync(path.join(dataDir, 'cards.json'))) {
    const fam = JSON.parse(fs.readFileSync(path.join(dataDir, 'families.json'), 'utf8')).families, cards = JSON.parse(fs.readFileSync(path.join(dataDir, 'cards.json'), 'utf8')).cards, names = {};
    Object.keys(fam).forEach(k => { names[fam[k].name] = fam[k].cls; });
    ok(S.FAMILY_ORDER.length === 16 && S.FAMILY_ORDER.slice(0, 12).every(n => names[n] === S.FAMILIES[n].cls) && S.FAMILY_ORDER.slice(12).join() === 'SMOKE,THERMITE,WIPE,SCORCH' && S.FAMILY_ORDER.slice(12).every(n => !names[n]), 'the 12 real family names of families.json, three per class, plus the 4 burn families added in round 4: ' + S.FAMILY_ORDER.join(' '));
    const exp = Object.keys(cards).filter(k => names[cards[k].family] && 'CUR'.indexOf(cards[k].rarity) >= 0).map(k => cards[k].id + ':' + cards[k].family + ':' + cards[k].rarity).sort().join(' ');
    ok(exp === S.CARD_LIST.filter(c => !!names[c.fam]).map(c => c.id + ':' + c.fam + ':' + c.rar).sort().join(' '), 'the card list equals cards.json (family, rarity) for the 12 raid families (the burn cards are new)');
  } else ok(true, '(cards.json not found, data comparison skipped)');
    ok(!S.CORE && !S.buffAt && !S.forceCore && !S.coreName && !('RUSH_STEP' in L) && !('ARMOR_STEP' in L), 'the random corp buff pool is gone (commanders replace it)');
  ok(S.nWaves() === 5 && Object.keys(S.COMBOS).length === 6, 'the RIVER map has five waves (five pauses) so a build can grow; six combos');
  ok(S.OPR.every(c => S.TYPE_CLASS[S.CLASS_TYPE[c]] === c) && S.counter('A', 'H') === 2 && S.counter('A', 'D') === 0.5, 'each class has one corp unit type it beats x2 and one that beats it x0.5 (the counter cycle stays on the corp units)'); }

// 2. installations are the operative classes; the count of a class is its operative's level
{ const s = NR(1); ok(s.n === 8 && S.totalLevels(s.levels) === 8 && s.insts.join() === 'G1,G2,S1,S2,H1,H2,F1,F2' && s.insts.every(i => s.itype[i] === S.CLASS_TYPE[s.cls[i]]), 'installations are classes: 2 GUNNER, 2 SAPPER, 2 HACKER, 2 FIXER (= the four operative levels, 8 in all), each with its class\'s fixed type');
  S.place(s, 7, 'GUNNER'); ok(S.place(s, 7, 'SAPPER') !== '' && S.startRaid(s) !== '' && s.phase === 'setup', 'a rooftop holds one installation; the raid will not start until all 8 are placed');
  S.place(s, 9, 'GUNNER'); ok(/All 2 GUNNER/.test(S.place(s, 14, 'GUNNER')), 'a third GUNNER is refused: a class has as many installations as its operative\'s level');
  CYC.slice(1).forEach((c, i) => { S.place(s, B8[2 + i * 2], c); S.place(s, B8[3 + i * 2], c); }); ok(S.place(s, 35, 'FIXER') !== '' && S.startRaid(s) === '' && s.phase === 'plan', 'with all 8 placed the raid starts at pause 1; a ninth is refused');
  const t = NR(1, undefined, { levels: { GUNNER: 3, SAPPER: 1, HACKER: 2, FIXER: 2 } }); ok(t.n === 8 && idsOf(t, 'GUNNER').length === 3 && idsOf(t, 'SAPPER').length === 1, 'the count of a class follows that operative\'s level (3 / 1 / 2 / 2)'); }

// 3. each class has a fixed job that works before any upgrade
{ const s = NR(2); S.place(s, 14, 'SAPPER'); const w = S.wallsOf(s, 'S1'); ok(w.length === 1 && S.mine(s, 'S1').indexOf(w[0]) >= 0 && s.blocks[w[0]].max === L.WALL_HP && s.blocks[w[0]].dmg === 0, 'SAPPER: its barricade (size ' + L.WALL_HP + ') stands on one street of its zone as soon as it is placed, with no upgrade');
  const other = S.mine(s, 'S1').filter(x => x !== w[0])[0]; ok(S.setWall(s, 'S1', other) === '' && S.wallsOf(s, 'S1').join() === other && !s.blocks[w[0]], 'the player aims it: the barricade moves to the street chosen');
  const outside = S.SEGS.map(x => x.id).filter(x => S.mine(s, 'S1').indexOf(x) < 0)[0]; ok(/streets around/.test(S.setWall(s, 'S1', outside)), 'a street outside its zone is refused with the reason');
  S.place(s, 15, 'SAPPER'); ok(S.wallsOf(s, 'S1').length === 1 && S.wallsOf(s, 'S2').length === 1 && S.wallsOf(s, 'S1')[0] !== S.wallsOf(s, 'S2')[0], 'two SAPPERs never wall the same street');
  const t = started(2, B8); const u = t.units[0], sg = S.wallsOf(t, 'S1')[0]; t.units.forEach((x, i) => { if (i) x.out = 1; }); u.seg = sg; u.node = S.SEGBY[sg].a; u.to = S.SEGBY[sg].b; u.prog = S.SEGBY[sg].len; u.ct = 'H'; const d0 = t.blocks[sg].dmg; go(t); t.insts.forEach(i => { if (t.cls[i] !== 'SAPPER') t.off[i] = 1; }); S.step(t);
  ok(u.stall >= 1 && t.blocks[sg] && t.blocks[sg].dmg > d0 && !u.atSite, 'a unit that reaches the barricade stops there and breaks it (barricade hit points)'); }
{ const s = started(3, B8); go(s); const g = 'G1', z = S.mine(s, g)[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'S'; S.step(s);
  ok(u.stop > 0 && u.stop <= L.GUN_PIN && s.cd[g].PIN === L.GUN_CD && !(s.stack.A.length), 'GUNNER: with no upgrade it pins a unit on its streets for ' + u.stop + ' ticks, then cools down (' + s.cd[g].PIN + ')'); }
{ const s = started(3, B8); go(s); const h = 'H1', z = S.mine(s, h)[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'D'; S.step(s);
  ok(u.stop > 0 && u.jamStop === 1 && u.stop >= L.HACK_JAM - 1, 'HACKER: with no upgrade it jams one unit for a long stop (' + u.stop + ' ticks)');
  // round 5: the HACKER's spoof is AIMED (no automatic spoof): a branch round its zone; units that reach that junction take it; the drawn routes redraw
  let found = null; for (let sd = 1; sd <= 12 && !found; sd++) { for (const e of S.entriesAt(sd, 0)) { const t = NR(sd), r0 = S.route(t, e, 'PATROL', 45), nat = S.segBetween(r0[0], r0[1]); for (const ed of S.ADJ[e]) { const g = ed.seg; if (g === nat || S.SEGBY[g].alley) continue; const hb = S.SEGBLOCKS[g].filter(b => S.validBlock(b))[0]; if (hb === undefined) continue;
        const a = pairRaid(sd, hb, farFrom(hb), 'HACKER', 'FIXER'), b = pairRaid(sd, hb, farFrom(hb), 'HACKER', 'FIXER'); if (S.setSpoof(a, 'H1', g) !== '') continue; const ra = JSON.stringify(S.squadRoutes(a).map(y => y.nodes)), rb = JSON.stringify(S.squadRoutes(b).map(y => y.nodes)); if (ra === rb) continue;
        go(a); go(b); S.step(a); S.step(b); const ua = a.units.filter(x => x.entry === e && x.type === 'PATROL')[0], ub = b.units.filter(x => x.entry === e && x.type === 'PATROL')[0]; if (ua && ub && a.spoofs > 0 && ua.seg === g) { found = { a, b, ua, ub, g, e, ra, rb }; break; } } if (found) break; } }
  ok(found && found.ub.seg !== found.g && !found.b.spoofs, 'HACKER spoof is AIMED: aimed at street ' + (found && found.g) + ', the unit at junction ' + (found && found.e) + ' takes it; with no aim nothing is spoofed (no automatic spoof)' + (found ? ' (deal ' + found.a.seed + ')' : ''));
  ok(found && found.ra !== found.rb && /SPOOF: .* is sent down/.test(found.a.log.map(x => x.text).join(' ')) && /to node \d+ instead of/.test(found.a.log.map(x => x.text).join(' ')), 'the aimed spoof redraws the corp routes live, and the log says where the unit was sent');
  { const t = NR(3); S.place(t, 7, 'HACKER'); ok(S.setSpoof(t, 'H1', S.mine(t, 'H1')[0]) === '' && t.spoofAim.H1 === S.mine(t, 'H1')[0] && /streets around/.test(S.setSpoof(t, 'H1', S.SEGS.map(x => x.id).filter(x => S.mine(t, 'H1').indexOf(x) < 0)[0])) && /placed HACKER/.test(S.setSpoof(t, 'S1', 'h0_0')) && S.setSpoof(t, 'H1', null) === '' && t.spoofAim.H1 === null && (S.setSpoof(t, 'H1', S.mine(t, 'H1')[0]), S.move(t, 'H1', 20) === '' && t.spoofAim.H1 === null), 'aiming: a street of its zone only, a placed HACKER only, null clears it, and moving the installation clears the aim'); }
  { const sp = pairRaid(1, PA[0], PA[1], 'HACKER', 'FIXER'); let never = true; const g0 = S.mine(sp, 'H1')[0]; for (let k = 0; k < 4; k++) { let guard = 0; while (sp.phase !== 'done' && guard++ < 30) { go(sp); while (sp.phase === 'run') S.step(sp); } break; } ok(!sp.spoofs, 'an unaimed HACKER never spoofs over a whole raid (' + (sp.spoofs || 0) + ' spoofs)'); } }
{ const s = started(3, B8); go(s); s.units.forEach(x => { x.out = 1; }); S.step(s); const quiet = s.scrubBonus;
  const t = started(3, B8); go(t); t.units.forEach((x, i) => { if (i) x.out = 1; }); const u = t.units[0], z = S.mine(t, 'F1')[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; S.step(t);
  ok(quiet > 0 && Math.abs(quiet - 2 * L.FIX_SCRUB) < 1e-9 && t.scrubBonus < quiet, 'FIXER: with no upgrade each one scrubs ' + L.FIX_SCRUB + ' evidence a tick while no unit is in its zone (' + quiet.toFixed(2) + ' from both), less when a unit stands in one');
  const r = started(3, B8); go(r); r.units.forEach(x => { x.out = 1; });
  const near = [].concat.apply([], idsOf(r, 'FIXER').map(f => S.mine(r, f).concat([].concat.apply([], S.mine(r, f).map(x => S.adjacentSegs(x)))))); const target = Object.keys(r.blocks).filter(sg => near.indexOf(sg) >= 0)[0];
  if (target) { r.blocks[target].dmg = 3; S.step(r); ok(r.blocks[target].dmg < 3, 'FIXER mend: a damaged barricade on or next to its streets that nobody is breaking is repaired a little every tick'); } else ok(true, '(no barricade next to a FIXER in this layout, mend skipped)'); }

// 3b. round 2: every unit has a will; stalls drain it, x2 from a counter, x0.5 when resisted; at 0 it breaks and walks out
{ const mkU = (ct, kind) => { const s = started(3, B8); go(s); s.insts.forEach(i => { s.off[i] = 1; }); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], z = S.mine(s, 'G1')[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = ct; u.stop = 5; u.stopBy = 'G1'; u.pinned = true; return { s, u }; };
  const dr = ct => { const { s, u } = mkU(ct); const w0 = u.will; S.step(s); return { d: w0 - u.will, s, u }; };
  const x2 = dr('H'), x1 = dr('S'), xh = dr('D');
  ok(x2.d === 2 * L.WILL_TICK && x1.d === L.WILL_TICK && xh.d === 0.5 * L.WILL_TICK, 'a stall tick drains the unit\'s will: x2 when the GUNNER beats its type (' + x2.d + '), 1 when neutral (' + x1.d + '), x0.5 when it resists (' + xh.d + ')');
  ok(x2.s.hits.length === 1 && x2.s.hits[0].op === 'G1' && x2.s.hits[0].uid === x2.u.id && x2.s.hits[0].c === 2 && x2.s.hits[0].drain === x2.d && xh.s.hits[0].c === 0.5 && x1.s.hits[0].c === 1, 'every drain is a hit event (installation, unit, amount, multiplier) for the page to draw');
  ok(S.unitStatus(x2.s, x2.u).kind === 'PINNED' && S.unitStatus(x2.s, x2.u).n === 4, 'a pinned unit shows PINNED with its countdown');
  const w = (() => { const s = started(3, B8); go(s); s.insts.forEach(i => { s.off[i] = 1; }); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], sg = S.wallsOf(s, 'S1')[0]; u.seg = sg; u.node = S.SEGBY[sg].a; u.to = S.SEGBY[sg].b; u.prog = S.SEGBY[sg].len; u.ct = 'A'; const w0 = u.will; S.step(s); return { d: w0 - u.will, s, u }; })();
  ok(w.d === 2 * L.WILL_TICK && w.s.hits[0].op === 'S1' && S.unitStatus(w.s, w.u).kind === 'WALLED' && S.unitStatus(w.s, w.u).n === 0, 'a unit held at a SAPPER barricade loses will every tick (x2 for a type the SAPPER beats) and shows WALLED (no ticks-to-break number)');
  const b = mkU('H'), u = b.u; u.will = 1.5; S.step(b.s);
  ok(u.broke > 0 && u.will === 0 && !u.out && S.liveUnits(b.s).indexOf(u) < 0 && /BROKE/.test(b.s.log.map(e => e.text).join(' ')) && S.unitStatus(b.s, u).kind === 'BROKE' && b.s.rep.GUNNER.broken === 1, 'at 0 will a unit BREAKS (logged, tagged BROKE, counted for the class that broke it) and is no longer a live target');
  L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; let steps = 0; while (!u.out && steps++ < 300) { b.s.units.forEach(x => { if (x !== u) x.out = 1; }); if (b.s.phase === 'plan') { go(b.s); b.s.insts.forEach(i => { b.s.off[i] = 1; }); } else S.step(b.s); } resetL();
  ok(u.out > 0 && !u.atSite && b.s.arrival === null, 'a broken unit walks back out along its streets and leaves the map; it never reaches the site (' + steps + ' ticks)');
  ok(u.node === u.entry, 'it leaves at the entry it came in by (no kills)');
  const m = mkU('S'); const sum = () => m.s.units.reduce((a, x) => a + (x.out || x.broke ? 0 : x.will), 0) + [1, 2, 3, 4].slice(m.s.squadNext - 1).reduce((a, q) => a + S.squadTypes(q).reduce((c, t) => c + S.unitWill(m.s, t, q), 0), 0);
  S.step(m.s); ok(Math.abs(m.s.will - sum()) < 1e-9 && m.s.will === S.willMeter(m.s) && m.s.will < m.s.willMax, 'the corp will meter is the sum of the remaining unit will of all squads, those still to come included (' + m.s.will + ' of ' + m.s.willMax + ')');
  const rp = x2.s.rep.GUNNER; ok(rp.drain === 2 && rp.x2 === 2 && rp.ticks === 1 && x1.s.rep.GUNNER.x2 === 0, 'the after-run report counts per class: will drained, of which from x2 counters, ticks stalled, units broken');
  ok(S.beaterClass('H') === 'GUNNER' && S.resistClass('H') === 'HACKER' && S.beaterClass('D') === 'HACKER', 'the beating and resisted class of every unit type is known for the tooltips and the briefing');
  const k = mkU('H'); k.s.cd.G1.PIN = 99; k.s.cd.G2.PIN = 99; k.u.stop = 0; k.u.pinned = false; k.s.slow = {}; const hot = NR(3); ok(S.LEVERS.WILL_TICK > 0 && Object.keys(S.LEVERS.WILL_UNIT).join() === 'PATROL,SCOUT,BREACHER' && hot.willMax === [0, 1, 2, 3, 4].reduce((a, q) => a + S.squadTypes(q).reduce((c, t) => c + S.unitWill(hot, t, q), 0), 0), 'the will levers are in LEVERS (per unit type), and the meter starts at the sum of every squad\'s will'); }

// 4. the corp routes are drawn from setup on; they redraw with the barricades
{ const s = NR(4, undefined, { commander: 'LOCKDOWN' }), r = S.squadRoutes(s); ok(r.length >= 3 && r.every(x => x.nodes[x.nodes.length - 1] === S.CACHES[0]) && [...new Set(r.map(x => x.squad))].sort().join() === '1,2' && r.every(x => x.from === 'entry'), 'at setup every known squad\'s route is drawn (squads 1 and 2, from their entries to the site, numbered by squad): ' + r.length + ' lines');
  ok(!('eta' in r[0]) && !('ticks' in r[0]) && !S.eta && !S.preview, 'a route is a line of nodes: no ETA, no ticks, no outcome');
  const use = {}; r.forEach(x => { for (let k = 0; k + 1 < x.nodes.length; k++) { const sg = S.segBetween(x.nodes[k], x.nodes[k + 1]); use[sg] = (use[sg] || 0) + 1; } }); const top = Object.keys(use).sort((a, b) => use[b] - use[a] || (a < b ? -1 : 1))[0];
  const hb = S.SEGBLOCKS[top][0], before = routesKey(s); S.place(s, hb, 'SAPPER'); ok(S.wallsOf(s, 'S1').length === 1 && routesKey(s) !== before, 'placing a SAPPER walls a street it covers and the drawn routes change at once (during setup)');
  const aimed = S.mine(s, 'S1').filter(x => S.wallsOf(s, 'S1').indexOf(x) < 0 && !s.blocks[x])[0], k1 = routesKey(s); S.setWall(s, 'S1', aimed); ok(S.wallsOf(s, 'S1').join() === aimed && routesKey(s) !== k1, 'aiming the barricade at another street redraws the routes again');
  const t = started(4, B8), rr = S.squadRoutes(t); ok(t.phase === 'plan' && new Set(rr.map(x => x.squad)).size >= 2 && rr.some(x => x.from === 'entry' && x.squad === 2) && rr.some(x => x.from === 'unit' && x.squad === 1), 'at a pause the squad on the map keeps its drawn route and the squad that enters next is drawn from its entries');
  const k2 = routesKey(t), sap = idsOf(t, 'SAPPER')[0], free = Array.from({ length: S.NB }, (_, b) => b).filter(b => Object.keys(t.ops).every(i => t.ops[i] !== b)); let changed = false; for (const b of free) { const c = S.clone(t); S.move(c, sap, b); if (routesKey(c) !== k2) { changed = true; break; } } ok(changed, 'moving a SAPPER at a pause rebuilds its barricade in the new zone and the routes redraw');
  const bare = NR(5); let minT = 1e9; S.FRONTS[0].forEach(e => S.SQUAD_TYPES.forEach(ty => { minT = Math.min(minT, S.routeTicks(bare, S.route(bare, e, ty, 45), ty)); })); ok(minT > S.waveAt(1), 'a unit is never past the backline before the first pause ends: the shortest bare route from any entry takes ' + minT + ' ticks (the first pause ends at ' + S.waveAt(1) + ')'); }

// 5. free placement: unlimited moves at setup and at every pause; no move limit, no skip-for-a-move
{ const s = started(5, B8), g = 'G1', free = [2, 20, 33, 34];
  ok(!('MOVES' in L) && !('SKIP_MOVE' in L) && !S.movesLeft && s.moved === undefined && s.moveBonus === undefined, 'the move limit is gone: no MOVES, SKIP_MOVE, movesLeft or move counter');
  const q = NR(5); S.place(q, 7, 'GUNNER'); S.place(q, 9, 'SAPPER'); let all = true, here = 7; for (let k = 0; k < 12; k++) { const to = [3, 20, 25, 32][k % 4]; if (S.move(q, 'G1', to) !== '') all = false; here = to; } ok(all && q.ops.G1 === here && q.phase === 'setup', 'setup: a placed installation moves to any free rooftop any number of times (12 moves in a row)');
  ok(/already an installation/.test(S.move(q, 'G1', 9)) && /already stands/.test(S.move(q, 'G1', q.ops.G1)) && /Pick a placed/.test(S.move(q, 'G2', 4)), 'a drop on an occupied rooftop, the same rooftop, or an unplaced installation is refused with the reason');
  S.give(s, 'A', 'FOLLOWUP'); let n = 0; for (let k = 0; k < 14; k++) { if (S.move(s, [g, 'S1', 'H1', 'F1'][k % 4], [2, 20, 33, 34, 3, 25, 26, 32, 1, 12, 19, 4, 11, 27][k]) === '') n++; } ok(n === 14 && s.phase === 'plan', 'at a pause any number of moves are taken (14 in a row), all free');
  ok(S.undo(s) && S.undo(s) && S.undo(s), 'undo takes moves back one by one');
  const w = started(5, B8); S.move(w, g, free[0]); ok(w.ops[g] === free[0] && w.stack.A.length === 0, 'a move puts the installation on a free rooftop');
  const t = started(5, B8); S.give(t, 'A', 'FOLLOWUP'); S.move(t, g, free[0]); ok(t.ops[g] === free[0] && t.stack.A.length === 1 && t.landed[g] === t.stack.A[0], 'its upgrades stay with its class (on the GUNNER class, not on the rooftop)');
  const sp = NR(5, undefined, { commander: 'LOCKDOWN' }), sp0 = routesKey(sp); S.place(sp, 14, 'SAPPER'); const k1 = routesKey(sp); let changed = false; for (let b = 0; b < S.NB && !changed; b++) { if (!S.validBlock(b) || b === 14) continue; const c = S.clone(sp); if (S.move(c, 'S1', b) === '' && routesKey(c) !== k1 && S.wallsOf(c, 'S1').length === 1) { changed = true; S.move(sp, 'S1', b); } } ok(changed && routesKey(sp) !== k1 && S.wallsOf(sp, 'S1').length === 1, 'moving a SAPPER at setup rebuilds its barricade in its new zone and the routes redraw live');
  const pl = started(5, B8); S.give(pl, 'A', 'FOLLOWUP'); S.pick(pl, pl.offers[0].id); S.move(pl, g, free[0]); nextPause(pl); ok(pl.phase === 'plan' && pl.ops[g] === free[0], 'a moved installation stays where it was put at the next pause');
  const c = pairRaid(1, PA[0], PA[1], 'GUNNER', 'SAPPER'); S.give(c, 'A', 'FOLLOWUP'); S.give(c, 'D', 'BLAST'); const wasLive = !!S.liveCombos(c).KILLBOX; S.move(c, 'S1', farFrom(PA[0]) === PA[1] ? 35 : farFrom(PA[0])); ok(wasLive && !S.liveCombos(c).KILLBOX, 'moving an installation off the shared street ends a combo (placement matters)');
  ok(Object.keys(S).every(k => !/uplink|van/i.test(k)) && !('UPLINK_HP' in L) && !('HACK_X' in L) && Object.keys(S.WIN_KINDS).join() === 'burn' && !('van' in s), 'no BURN THE UPLINK anywhere in the sim: no van, no UPLINK_HP, one win kind (BURN)'); }


// 6. offers: three per pause, one per operative, seeded and shown before acting; they go to the class
{ const a = started(3, B8), b = started(3, B8), c = started(4, B8), view = s => JSON.stringify([s.offers, s.cmd]);
  ok(view(a) === view(b) && view(a) !== view(c), 'offers are seeded by the deal: same deal same offers, another deal other offers');
  ok(a.phase === 'plan' && a.offers.length === 4 && a.offers.map(o => o.op).join() === 'GUNNER,SAPPER,HACKER,FIXER' && a.tick === 0 && /Offers:/.test(a.log.map(e => e.text).join(' ')), 'pause 1 shows 4 offers, exactly one per class (GUNNER, SAPPER, HACKER, FIXER), before the player acts');
  ok(a.offers.every(o => S.FAMILIES[o.fam].cls === o.op && o.type === S.CLASS_TYPE[o.op] && S.CARDS[o.card].fam === o.fam && S.CARDS[o.card].rar === o.rar), 'each offer is a family of its operative\'s class, a real card of that family and rarity, and goes to that class');
  ok(a.offers.map(o => o.id).join() === 'O1,O2,O3,O4', 'offers are identified in a fixed order (O1 to O4, class order)');
  { const mix = (lay, cmd) => JSON.stringify(started(3, B8, undefined, { layout: lay, commander: cmd }).offers.map(o => o.card)); ok(mix('RIVER', 'DECOY') !== mix('RIVER', 'SIEGE') && mix('RIVER', 'DECOY') !== mix('GRID', 'DECOY') && mix('RIVER', 'DECOY') === mix('RIVER', 'DECOY'), 'offers mix in the layout and the commander: the same deal on another map or against another commander draws other offers (still seeded)'); }
  { const fams = new Set(), rars = new Set(); for (let sd = 1; sd <= 30; sd++) started(sd, B8).offers.forEach(o => { fams.add(o.fam); rars.add(o.rar); }); ok(fams.size >= 10 && rars.size === 3, 'offers are random in family (' + fams.size + ' different families in 30 deals) and in rarity (C, U, R all appear)'); }
  const rar = { C: 0, U: 0, R: 0 }; for (let sd = 1; sd <= 40; sd++) { const s = started(sd, B8); s.offers.forEach(o => rar[o.rar]++); } ok(rar.C > rar.U && rar.U > 0 && rar.R > 0, 'rarities C / U / R all appear, commons most (' + rar.C + ' / ' + rar.U + ' / ' + rar.R + ' in 40 deals)');
  const d = S.starterDecks(); d.GUNNER = ['AIM']; d.SAPPER = ['BLAST']; d.HACKER = ['MARK', 'MARK', 'MARK']; d.FIXER = ['DRAIN', 'DRAIN', 'DRAIN'];
  let only = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8, d); s.offers.forEach(o => { if (!{ AIM: 1, BLAST: 1, MARK: 1, DRAIN: 1 }[o.fam]) only = false; }); } ok(only, 'offers are drawn from the operatives\' decks (a thinned deck only offers its own families)'); }

// 7. a pick installs on its class for the raid and stacks
{ const s = started(5, B8), o = s.offers[1];
  ok(S.begin(s) !== '' && s.phase === 'plan', 'Run is refused until a pick or a skip is made, with the reason');
  ok(S.pick(s, o.id) === '' && s.decided && s.owned[o.type].length === 1 && s.stack[o.type][0].fam === o.fam && s.stack[o.type][0].str === o.str, 'a pick installs the offer on its class as a lasting upgrade');
  ok(/already chose/.test(S.pick(s, s.offers[0].id)), 'a second pick in the same pause is refused with the reason');
  ok(S.undo(s) && !s.decided && s.owned[o.type].length === 0 && s.stack[o.type].length === 0, 'undo takes the pick back');
  S.pick(s, o.id); nextPause(s); ok(s.phase === 'plan' && s.owned[o.type].some(p => p.card === o.card) && !s.decided && s.offers.length === 4, 'the pick persists into the next pause, which brings 4 new offers');
  const t = started(6, B8); S.give(t, 'A', 'FOLLOWUP'); ok(t.stack.A[0].str === 1, 'a common is strength 1'); S.give(t, 'A', 'RAMPAGE'); ok(t.stack.A.length === 1 && t.stack.A[0].n === 2 && t.stack.A[0].str === 3.75 && t.stack.A[0].rar === 'U', 'a second pick of the same family on the same class stacks: one effect, the picks\' average strength (1.5) x ' + L.STACK_CURVE[1] + ' = 3.75');
  S.give(t, 'A', 'BREACH'); ok(t.stack.A[0].n === 3 && t.stack.A[0].str === 9, 'three picks (1, 2, 3): average 2 x ' + L.STACK_CURVE[2] + ' = 9');
  { const cs = n => { const q = started(6, B8); for (let k = 0; k < n; k++) S.give(q, 'A', 'FOLLOWUP'); return q.stack.A[0].str; }; ok(cs(1) === 1 && cs(2) === 2.5 && cs(3) === 4.5 && L.STACK_CURVE.join() === '1,2.5,4.5', 'STACK_CURVE: the same family stacked on one class is x1, x2.5, x4.5 for 1, 2, 3 picks of the same strength (' + [cs(1), cs(2), cs(3)].join(', ') + ')');
    const stat = n => { const q = started(6, B8); for (let k = 0; k < n; k++) S.give(q, 'A', 'SMOKEBOMB'); return S.tv(L.BURN_PIN, q.stack.A[0].str); }; ok(Math.abs(stat(3) / stat(1) - 4.5) < 1e-9 && Math.abs(stat(2) / stat(1) - 2.5) < 1e-9, 'the stat itself grows by the curve (a burn stat x2.5 for two picks, x4.5 for three): picking the same family again beats spreading');
    L.STR_MAX = 6; const q = started(6, B8); ['BREACH', 'SPOILS', 'MOMENTUM'].forEach(c => S.give(q, 'A', c)); ok(q.stack.A[0].str === 6, 'strength is capped at STR_MAX (' + q.stack.A[0].str + ')'); resetL(); }
  const c = started(6, B8); c.offers[0] = { id: 'O1', op: 'HACKER', cls: 'HACKER', fam: 'MARK', rar: 'C', str: 1, card: 'MARK', type: 'S' }; for (let k = 0; k < 3; k++) S.give(c, 'S', 'MARK');
  ok(/stacked 3 deep/.test(S.pick(c, 'O1')) && c.owned.S.length === 3 && !c.decided, 'the cap is ' + L.FAM_CAP + ' picks of one family per class: a fourth is refused with the reason');
  const u = started(6, B8); S.give(u, 'A', 'FOLLOWUP'); S.give(u, 'D', 'FOLLOWUP'); ok(u.stack.A[0].uid !== u.stack.D[0].uid, 'the same family on two classes is two separate upgrades');
  const w = started(6, B8); S.give(w, 'A', 'FOLLOWUP'); S.give(w, 'A', 'HOT'); ok(w.stack.A.length === 2 && w.landed.G1 === w.stack.A[1] && w.landed.G2 === w.stack.A[1] && !w.landed.S1, 'a class holds several families; every installation of the class carries them, other classes carry none'); }

// 8. combos: only on a shared street
{ const [pa, pb] = PA, far = farFrom(pa);
  const near = pairRaid(1, pa, pb, 'GUNNER', 'SAPPER'); S.give(near, 'A', 'FOLLOWUP'); S.give(near, 'D', 'BLAST');
  const live = S.liveCombos(near), sh = S.shared(near, 'G1', 'S1');
  ok(sh.length > 0 && live.KILLBOX && live.KILLBOX.join() === sh.slice().sort().join() && Object.keys(live).length === 1, 'KILL BOX (FOLLOW-UP + BLAST) is live on exactly the street the GUNNER and the SAPPER share (' + sh.join() + ')');
  ok(S.comboOn(near, 'KILLBOX', sh[0]) && S.mine(near, 'G1').filter(x => sh.indexOf(x) < 0).every(x => !S.comboOn(near, 'KILLBOX', x)), 'streets covered by only one of them are not in the combo');
  const apart = pairRaid(1, pa, far, 'GUNNER', 'SAPPER'); S.give(apart, 'A', 'FOLLOWUP'); S.give(apart, 'D', 'BLAST');
  ok(!touches(pa, far) && Object.keys(S.liveCombos(apart)).length === 0 && S.comboStatus(apart, 'KILLBOX').state === 'apart', 'both families owned, but installations that share no street: no combo (the build panel says so)');
  const one = pairRaid(1, pa, pb, 'GUNNER', 'SAPPER'); S.give(one, 'A', 'FOLLOWUP'); const st = S.comboStatus(one, 'KILLBOX'); ok(st.state === 'one' && st.need === 'BLAST', 'one piece owned: the build panel says which piece is missing (' + st.need + ')');
  const sigs = Object.keys(S.COMBO_PAIRS); let n = 0, names = [];
  sigs.forEach(k => { const g = S.COMBO_SIG[k], pc = S.COMBO_PAIRS[k], c = fam => S.CARD_LIST.filter(x => x.fam === fam && x.rar === 'C')[0] || S.CARD_LIST.filter(x => x.fam === fam)[0];
    const s = pairRaid(1, pa, pb, pc[0], pc[1]); S.give(s, S.CLASS_TYPE[S.FAMILIES[g[0]].cls], c(g[0]).id); S.give(s, S.CLASS_TYPE[S.FAMILIES[g[1]].cls], c(g[1]).id); if (S.liveCombos(s)[k] && S.comboStatus(s, k).state === 'live') { n++; names.push(S.COMBOS[k]); } });
  ok(n === 6, 'all six combos (' + names.join(', ') + ') go live when their two classes\' signature families sit on touching installations (' + n + '/6)');
  const pinned = withBlast => { const s = pairRaid(1, pa, pb, 'GUNNER', 'SAPPER'); S.give(s, 'A', 'FOLLOWUP'); S.give(s, 'D', withBlast ? 'BLAST' : 'VIRUS'); go(s); s.units.forEach((u, i) => { if (i) u.out = 1; }); const u = s.units[0], z = S.shared(s, 'G1', 'S1')[0];
    u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = S.SEGBY[z].len; u.ct = 'S'; s.blocks[z] = { dmg: 0, max: 99, src: 'X', op: 'S1', opn: 'SAPPER', type: 'D', inst: 'S1' }; S.step(s); return u.stop; };
  const pa1 = pinned(false), pb1 = pinned(true); ok(pa1 > 0 && pb1 >= pa1 * 2, 'the live KILL BOX pins a unit held at a barricade much longer than the plain pin (' + pb1 + ' ticks instead of ' + pa1 + ')'); }

// 9. reroll once per raid
{ const s = started(7, B8), before = JSON.stringify(s.offers);
  ok(S.rerollsLeft(s) === 1 && S.reroll(s) === '' && JSON.stringify(s.offers) !== before && S.rerollsLeft(s) === 0 && s.offers.length === 4 && s.offers.map(o => o.op).join() === 'GUNNER,SAPPER,HACKER,FIXER', 'the reroll redraws all 4 offers (still one per class)');
  ok(/spent/.test(S.reroll(s)), 'a second reroll in the same raid is refused with the reason');
  const t = started(7, B8), t2 = started(7, B8); S.reroll(t); S.reroll(t2); ok(JSON.stringify(t.offers) === JSON.stringify(t2.offers), 'the rerolled offers are seeded too');
  S.pick(s, s.offers[0].id); nextPause(s); ok(s.phase === 'plan' && S.rerollsLeft(s) === 0 && /spent/.test(S.reroll(s)), 'the reroll is once per raid, not once per pause');
  const k = started(7, B8); ok(/Take one/.test(S.skip(k)) && !k.decided, 'there is no skipping: a pick is taken each pause (the pass exists only when every offer is stacked to the cap)');
  k.offers.forEach(x => { for (let q = 0; q < L.FAM_CAP; q++) S.give(k, x.type, x.card); }); ok(S.autoPick(k) === null && S.skip(k) === '' && k.decided && k.pickedId === null, 'when no offer can be taken the pass is allowed'); }

// 10. commanders: one per raid, a fixed stated rule, never reads the build; no random corp buffs
{ const seen = {}; for (let sd = 1; sd <= 40; sd++) seen[S.commanderOf(sd)] = 1; ok(Object.keys(seen).sort().join() === 'DECOY,LOCKDOWN,OVERWATCH,SIEGE' && S.COMMANDERS.length === 4, 'the four commanders (LOCKDOWN, DECOY, OVERWATCH, SIEGE) all come up from the seed');
  const a = S.newRaid(7, undefined, { layout: 'RIVER' }), b = S.newRaid(7, undefined, { layout: 'RIVER' }), c = S.newRaid(7, undefined, { layout: 'RIVER', commander: 'SIEGE' });
  ok(a.cmd === b.cmd && a.cmd === S.commanderOf(7) && c.cmd === 'SIEGE' && S.setCommander(a, 'OVERWATCH') === '' && a.cmd === 'OVERWATCH' && /setup/.test(S.setCommander(started(7, B8), 'SIEGE')) && S.COMMANDERS.every(n => S.CMD_INFO[n].rule && S.CMD_INFO[n].sticker), 'the commander is seeded, overridable at setup only, and each has a stated rule and a sticker');
  const x = started(7, B8, undefined, { commander: 'OVERWATCH' }), y = started(7, [2, 3, 8, 12, 17, 22, 27, 33], undefined, { commander: 'OVERWATCH' }); ok(JSON.stringify(x.ow) === JSON.stringify(y.ow) && S.lockClassAt.length === 2 && S.owSpotAt.length === 2 && S.commanderOf.length === 1 && S.decoyEntryAt.length === 2, 'commanders never read the build: the same deal and pause give the same rule whatever is built (their rules are functions of the seed and the pause only)');
  // LOCKDOWN
  L.LOCK_FIRST = 0; const lk = started(3, B8, undefined, { commander: 'LOCKDOWN' }), lc = lk.lock; let rot = true; for (let p = 0; p < 4; p++) if (S.lockClassAt(3, p) === S.lockClassAt(3, p + 1)) rot = false;
  ok(S.OPR.indexOf(lc) >= 0 && lk.insts.every(i => !!lk.off[i] === (lk.cls[i] === lc)) && new Set([0, 1, 2, 3].map(p => S.lockClassAt(3, p))).size === 4 && rot, 'LOCKDOWN: one class is offline for the wave (' + lc + '), the other three work; the rotation is a different class each pause');
  { let sdLock = 0, sdFree = 0; for (let sd = 1; sd <= 40; sd++) { if (S.lockClassAt(sd, 0) === 'GUNNER' && !sdLock) sdLock = sd; if (S.lockClassAt(sd, 0) !== 'GUNNER' && !sdFree) sdFree = sd; }
    const mk = sd => { const s = started(sd, B8, undefined, { commander: 'LOCKDOWN' }); go(s); s.units.forEach((u, i) => { if (i) u.out = 1; }); const u = s.units[0]; stage(u, S.mine(s, 'G1')[0], 0); u.ct = 'S'; S.step(s); return { u, s }; };
    const a1 = mk(sdLock), a2 = mk(sdFree); ok(a1.s.off.G1 && a1.u.stop === 0 && !a2.s.off.G1 && a2.u.stop > 0, 'a LOCKDOWN class does not act (the locked GUNNER of deal ' + sdLock + ' pins nothing, the working GUNNER of deal ' + sdFree + ' does)'); }
  { const s = started(3, B8, undefined, { commander: 'LOCKDOWN' }); const l0 = s.lock; go(s); clear(s); S.resume(s); ok(s.phase === 'plan' && s.lock !== l0 && s.lock === S.lockClassAt(3, 1) && s.insts.every(i => !!s.off[i] === (s.cls[i] === s.lock)), 'the next pause locks a different class (' + l0 + ' then ' + s.lock + ')'); }
  { let sdH = 0; for (let sd = 1; sd <= 40 && !sdH; sd++) if (S.lockClassAt(sd, 0) === 'HACKER') sdH = sd;
    const fw = fire => { const s = pairRaid(sdH, PA[0], PA[1], 'HACKER', 'FIXER', { commander: 'LOCKDOWN' }); S.give(s, 'S', 'HAYWIRE'); if (fire) S.give(s, 'H', 'TURRET'); return s; };
    const a = fw(true), b = fw(false); ok(!!a.jack.FIREWALL && a.insts.every(i => !a.off[i]) && !b.jack.FIREWALL && b.insts.some(i => b.off[i]), 'the FIREWALL combo (HAYWIRE + REWIRE on touching installations) shields a class from a LOCKDOWN; without it the class is offline'); }
  resetL(); const k1 = started(3, B8, undefined, { commander: 'LOCKDOWN' }); ok(L.LOCK_FIRST >= 1 && k1.lock === null && Object.keys(k1.off).length === 0, 'LOCK_FIRST: by default the first wave is never locked (a lever; 0 = locked from the very first wave)');
  // DECOY
  { const s = started(4, B8, undefined, { commander: 'DECOY' }), tr = S.entriesAt(4, s.squadNext), r = S.squadRoutes(s).filter(q => q.from === 'entry' && q.squad === s.squadNext + 1), starts = r.map(q => q.nodes[0]);
    ok(r.length === L.ENTRIES_PER + 1 && starts.filter(e => tr.indexOf(e) < 0).length === 1 && starts.indexOf(S.decoyEntryAt(4, s.squadNext)) >= 0 && r.every(q => !q.fake) && !('decoy' in r[0]), 'DECOY: each pause one extra route is drawn for the next squad, exactly like the real ones (no marking), from an entry that squad does not use');
    const dec = S.decoyEntryAt(4, s.squadNext); L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; go(s); while (s.phase === 'run') S.step(s);
    const after = S.squadRoutes(s).filter(q => q.fake); ok(s.phase === 'plan' && after.length === 1 && after[0].nodes[0] === dec && after[0].squad === 2 && s.units.filter(u => u.squad === 2).every(u => u.entry !== dec), 'the false route is never walked: once its wave has spawned it is shown crossed out (fake) and no unit entered there'); resetL();
    const s2 = started(4, B8, undefined, { commander: 'DECOY' }); L.SCRUB_N = 1e6; let never = true, pauses = 0; while (s2.phase !== 'done' && pauses < 8) { s2.units.forEach(u => { if (S.entriesAt(s2.seed, u.squad - 1).indexOf(u.entry) < 0) never = false; }); go(s2); clear(s2); S.resume(s2); pauses++; } resetL(); ok(never && pauses === 5, 'every unit of every squad enters at one of that squad\'s true entries, never at a decoy entry (' + pauses + ' pauses)'); }
  // OVERWATCH
  { const ov = started(3, B8, undefined, { commander: 'OVERWATCH' }); ok(ov.ow && ov.ow.r >= 0 && ov.ow.r + L.OW_SIZE <= S.NBC && ov.ow.c + L.OW_SIZE <= S.NBC && [0, 1, 2, 3].every(p => { const a = S.owSpotAt(3, p), b = S.owSpotAt(3, p + 1); return a.r !== b.r || a.c !== b.c; }), 'OVERWATCH: a 2x2-block square on the map that moves to a new seeded spot each pause');
    const drainAt = (cmd, inside) => { const s = started(3, B8, undefined, { commander: cmd }); go(s); s.insts.forEach(i => { s.off[i] = 1; }); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; const o = s.ow || { r: 1, c: 1 }; const inBox = p => p.r >= o.r && p.r <= o.r + L.OW_SIZE && p.c >= o.c && p.c <= o.c + L.OW_SIZE; const segIn = S.SEGS.filter(g => inBox(S.nrc(g.a)) && inBox(S.nrc(g.b)))[0].id, segOut = S.SEGS.filter(g => !inBox(S.nrc(g.a)) && !inBox(S.nrc(g.b)))[0].id;
      stage(u, inside ? segIn : segOut, 0); u.ct = 'S'; u.stop = 5; u.stopBy = 'G1'; u.pinned = true; const w0 = u.will; S.step(s); return { d: w0 - u.will, inside: S.inOverwatch(s, u) }; };
    const i1 = drainAt('OVERWATCH', true), o1 = drainAt('OVERWATCH', false), n1 = drainAt('SIEGE', true); ok(i1.inside && !o1.inside && i1.d === L.WILL_TICK * L.OW_HALF && o1.d === L.WILL_TICK && n1.d === L.WILL_TICK, 'OVERWATCH halves the will drain of units inside its square only (inside ' + i1.d + ', outside ' + o1.d + ', another commander ' + n1.d + ')'); }
  // SIEGE
  { const wall = cmd => { const s = started(2, B8, undefined, { commander: cmd }); go(s); s.insts.forEach(i => { s.off[i] = 1; }); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], sg = S.wallsOf(s, 'S1')[0]; stage(u, sg, S.SEGBY[sg].len); u.ct = 'S'; const d0 = s.blocks[sg].dmg; S.step(s); return s.blocks[sg].dmg - d0; };
    const a = wall('SIEGE'), b = wall('DECOY'); ok(b > 0 && Math.abs(a / b - L.SIEGE_X) < 1e-9, 'SIEGE doubles the damage corp units do to a barricade (' + b + ' -> ' + a + ' per tick)');
    const s = started(2, B8, undefined, { commander: 'SIEGE' }), d = started(2, B8, undefined, { commander: 'DECOY' }); ok(S.breachOf(s, 'PATROL') === L.SIEGE_X * S.breachOf(d, 'PATROL'), 'the corp nav and the WALLED countdown use the doubled breaking speed'); } }


// 11. entries change per pause and are shown a pause ahead
{ L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; let diff = true, two = true, ahead = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); for (let p = 0; p < S.nWaves(); p++) { const e = S.entriesAt(sd, p); if (e.length !== L.ENTRIES_PER) two = false; if (p > 0 && e.join() === S.entriesAt(sd, p - 1).join()) diff = false; if (JSON.stringify(s.entries) !== JSON.stringify(e)) ahead = false; if (p < S.nWaves() - 1) { clear(s); S.resume(s); } } }
  ok(two && diff && ahead, 'corp entries are ' + L.ENTRIES_PER + ' nodes per pause, a different pair each pause, and the squad appears exactly at the entries that were telegraphed');
  resetL(); ok(L.LAYOUTS.RIVER.n[0] <= 3 && L.LAYOUTS.RIVER.n[1] <= 4 && S.squadTypes(0).length === L.LAYOUTS.RIVER.n[0] && S.LAYOUT_NAMES.every(n => L.LAYOUTS[n].n[0] <= 4), 'gentler corp: the first squads are small (RIVER ' + L.LAYOUTS.RIVER.n.join(' ') + ' units)'); }

// 12. a barricade reroutes a unit
{ const s = NR(11); S.place(s, 7, 'GUNNER'); const e = S.entriesAt(11, 0)[0], r0 = S.route(s, e, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]);
  s.blocks[sg] = { dmg: 0, max: 200, src: 'VIRUS', op: 'S1', opn: 'SAPPER', type: 'D' }; const r1 = S.route(s, e, 'PATROL', 45);
  ok(r1 && r0.join() !== r1.join() && S.segBetween(r1[0], r1[1]) !== sg, 'a barricade on the first street of the shortest path reroutes the unit the long way (' + r0.length + ' -> ' + r1.length + ' nodes)'); }

// 13. one win: the burn (scrub) of all evidence finishes before any corp unit reaches the site; the first arrival before that costs the unscrubbed evidence. No ROUT anywhere.
{ const base = () => { resetL(); L.SCRUB_N = 1000; };
  base(); { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'arrive' && !s.result.win && s.result.lost >= 7 && s.result.lost <= 10 && /reaches the site/.test(s.log[s.log.length - 1].text), 'with the burn out of reach the first corp arrival ends the raid and costs the unscrubbed evidence (lost ' + s.result.lost + ')'); }
  base(); L.SCRUB_N = 1; { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'burn' && s.result.win && s.result.lost === 0 && S.scrubbed(s) >= S.evPer(), 'BURN: the burn finishes before the first arrival (tick ' + s.result.tick + ')'); }
  resetL();
  const srcs = ['class_sim.js', 'index.html', 'bal.js', 'README.md'].map(n => fs.readFileSync(path.join(__dirname, n), 'utf8')), rx = /\bROUT(_DRAIN)?\b|routNeed|routReady|ROUT meter|HOLD:/;
  ok(srcs.every(x => !rx.test(x.replace(/no ROUT|ROUT is gone|ROUT removed|ROUT\) removed|without ROUT/g, ''))) && !('ROUT_DRAIN' in L) && !S.routNeed && !S.routReady, 'no ROUT anywhere: not in the sim, the page, the bots or the README (no ROUT_DRAIN, no rout meter, no rout banner)');
  // all units out (broken or gone) after the last spawn does not end the raid: the burn still has to finish, and that is the only win
  { const s = started(9, B8); let guard = 0; while (s.phase !== 'done' && guard++ < 40) { clear(s); S.resume(s); } ok(s.phase === 'done' && s.result.kind === 'burn' && s.result.win, 'all units out after the last spawn is not a win: the raid runs on until the burn finishes (tick ' + s.result.tick + ')'); }
  // a win is only ever by the burn: over a spread of deals, layouts and commanders every win is kind burn with the evidence all burned, and a loss is an arrival
  { let wins = 0, bad = 0, n = 0; S.LAYOUT_NAMES.forEach(lay => S.COMMANDERS.forEach(cmd => { for (let sd = 1; sd <= 4; sd++) { const s = S.newRaid(sd, undefined, { layout: lay, commander: cmd }); const fr = []; for (let b = 0; b < S.NB && fr.length < 8; b++) if (S.validBlock(b)) fr.push(b * 1); fr.forEach((b, i) => S.place(s, b, CYC[i % 4])); S.startRaid(s); while (s.phase !== 'done') S.resume(s); n++; if (s.result.win) { wins++; if (s.result.kind !== 'burn' || S.scrubbed(s) < S.evPer()) bad++; } else if (s.result.kind !== 'arrive') bad++; } })); ok(bad === 0 && wins > 0 && wins < n, 'over ' + n + ' raids every win is by the burn (' + wins + ' wins) and every loss is an arrival'); }
  { const s = started(9, B8); go(s); s.units.forEach(u => { u.will = 0.5; }); s.units[0].stop = 5; s.units[0].stopBy = 'G1'; S.step(s); ok(s.phase === 'run', 'breaking units never ends the raid: units break and walk out, the raid goes on'); }
  // the no-upgrade burn lands in the last wave: last tick + SCRUB_LAND x the average gap, between the last wave and the end of the raid, derived per layout
  resetL(); S.LAYOUT_NAMES.forEach(lay => { const at = L.LAYOUTS[lay].at, last = at[at.length - 1], gap = (last - at[0]) / (at.length - 1), want = Math.ceil(last + L.SCRUB_LAND * gap - 1e-9);
    const s = S.newRaid(2, undefined, { layout: lay, commander: 'DECOY', bonus: [], noPicks: true, levels: { GUNNER: 2, SAPPER: 2, HACKER: 2, FIXER: 0 } }); const fr = []; for (let b = 0; b < S.NB && fr.length < 6; b++) if (S.validBlock(b)) fr.push(b); fr.forEach((b, i) => S.place(s, b, ['GUNNER', 'SAPPER', 'HACKER'][i % 3])); S.startRaid(s);
    let guard = 0; while (s.phase !== 'done' && guard++ < 40) { clear(s); S.resume(s); }
    ok(s.result.win && s.result.tick === want && s.result.tick > last && s.result.tick <= last + gap && Math.abs(S.scrubNOf(lay) * L.EVIDENCE - (last + L.SCRUB_LAND * gap)) < 1e-9, lay + ': with no upgrades, no FIXER and no bonus rooftops the burn finishes at tick ' + s.result.tick + ' = last wave ' + last + ' + ' + L.SCRUB_LAND + ' x gap ' + gap.toFixed(1)); });
  ok(Object.keys(L.LAYOUTS).every(n => !('scrub' in L.LAYOUTS[n])) && L.SCRUB_LAND === 0.5 && L.SCRUB_N === 0, 'the burn rate is derived from SCRUB_LAND (0.5), no hand-set rate per layout');
  resetL(); }

// 13a. every class has a burn family that speeds the burn, tied to its job; the starter decks hold them so offers carry them; one SCORCH / SMOKE... card per rarity
{ resetL(); const stageBurn = (cls, give) => { const s = started(3, B8); if (give) S.give(s, S.CLASS_TYPE[cls], give); go(s); s.units.forEach((x, i) => { if (i) x.out = 1; }); return s; };
  const delta = (cls, give, prep) => { const s = stageBurn(cls, give); prep(s); const b0 = s.scrubBonus; S.step(s); return s.scrubBonus - b0; };
  const pin = s => { const u = s.units[0], z = S.mine(s, 'G1')[0]; stage(u, z, 0); u.stop = 40; u.pinned = true; u.stopBy = 'G1'; };
  const jam = s => { const u = s.units[0], z = S.mine(s, 'H1')[0]; stage(u, z, 0); u.stop = 40; u.jamStop = 1; u.stopBy = 'H1'; };
  const quiet = s => { s.units.forEach(x => { x.out = 1; }); };
  const d = [['GUNNER', 'SMOKEBOMB', pin], ['GUNNER', 'WHITEOUT', pin], ['SAPPER', 'FUSE', s => {}], ['SAPPER', 'INFERNO', s => {}], ['HACKER', 'FORMAT', jam], ['HACKER', 'ZEROFILL', jam], ['FIXER', 'KINDLE', quiet], ['FIXER', 'PYRE', quiet]];
  const out = d.map(([c, card, prep]) => [c + ' ' + card, delta(c, null, prep), delta(c, card, prep)]);
  ok(out.every(x => x[2] > x[1] + 1e-9) && out.filter(x => /SMOKEBOMB|FUSE|FORMAT|KINDLE/.test(x[0])).every((x, i) => x[2] > x[1]), 'each class\'s burn family adds burn per tick tied to its job (SMOKE: pinned units; THERMITE: standing walls; WIPE: jammed units; SCORCH: the quiet-street scrub): ' + out.map(x => x[0] + ' +' + (x[2] - x[1]).toFixed(3)).join(', '));
  { const w = (c, card, prep) => delta(c, card, prep) - delta(c, null, prep); ok(w('GUNNER', 'WHITEOUT', pin) > w('GUNNER', 'SMOKEBOMB', pin) && w('SAPPER', 'INFERNO', s => {}) > w('SAPPER', 'FUSE', s => {}) && w('HACKER', 'ZEROFILL', jam) > w('HACKER', 'FORMAT', jam) && w('FIXER', 'PYRE', quiet) > w('FIXER', 'KINDLE', quiet), 'a rarer card burns more (strength 1 / 2 / 3)'); }
  { const dr = (card) => { const s = stageBurn('FIXER', card); const u = s.units[0], z = S.mine(s, 'F1')[0]; stage(u, z, 0); u.stop = 40; u.stopBy = 'G1'; const b0 = s.scrubBonus; S.step(s); return s.scrubBonus - b0; }; ok(dr('DRAIN') > dr(null) && dr('LIFELINE') > dr('DRAIN'), 'FIXER DRAIN (the existing burn family): stall dealt in its zone scrubs evidence faster, rarer more'); }
  ok(S.OPR.every(c => ['SMOKE', 'THERMITE', 'WIPE', 'SCORCH', 'DRAIN'].some(f => S.FAMILIES[f].cls === c && S.STARTER[c].some(id => S.CARDS[id].fam === f))) && S.OPR.filter(c => S.STARTER[c].some(id => ({ GUNNER: 'SMOKE', SAPPER: 'THERMITE', HACKER: 'WIPE', FIXER: 'SCORCH' })[c] === S.CARDS[id].fam)).length === 4, 'every class has a burn family in its starter deck, so it shows up in offers');
  // round 5: no prediction of our side anywhere: the sim has no projected finish, and a burn upgrade shows as a stat (burn rate) only
  { ok(S.burnFinish === undefined && S.projectedFinish === undefined, 'no projected finish function exists in the sim (round 5)'); const s = started(3, B8); const r0 = S.burnRate(s); S.give(s, 'A', 'RAMPAGE'); ok(S.burnRate(s) === r0 && typeof r0 === 'number', 'burnRate is the current stat only: a non-burn pick does not change it, and nothing projects a finish (' + r0.toFixed(3) + ' per tick)'); }
  { const st = S.statText('THERMITE', 2); ok(/\+[\d.]+ burn per/.test(st) && /THERMITE|wall/.test(st + S.FAMILIES.THERMITE.blurb) && !/finish|earlier|tick[s]? sooner/.test(st), 'offers and upgrades show stats only: "' + st + '"'); }
  resetL(); }

// 13b. layouts: RIVER 5 waves, GRID 4, PLAZA 3: each loads, routes, and has a wave table
{ const info = []; S.LAYOUT_NAMES.forEach(n => { const s = NR(1, undefined, { layout: n }); let minT = 1e9, routable = true; S.FRONTS[0].forEach(e => S.SQUAD_TYPES.forEach(ty => { const r = S.route(s, e, ty, S.CACHES[0]); if (!r) routable = false; else minT = Math.min(minT, S.routeTicks(s, r, ty)); }));
    let valid = 0; for (let b = 0; b < S.NB; b++) if (S.validBlock(b)) valid++; info.push(n + ' ' + S.nWaves() + ' waves, ' + valid + ' rooftops');
    ok(routable && minT > S.waveAt(1) && valid >= 8 && S.nWaves() === L.LAYOUTS[n].at.length && S.SEGS.length > 40 && S.SEGBLOCKS[S.SEGS[0].id].length >= 1 && S.BRIDGES.length === (n === 'RIVER' ? 2 : 0) && (S.RIVER_ROW >= 0) === (n === 'RIVER'), n + ' loads and routes: every entry reaches the site, no unit is past the backline before the first pause ends (shortest route ' + minT + ' ticks), ' + valid + ' rooftops'); });
  ok(S.LAYOUT_NAMES.map(n => L.LAYOUTS[n].at.length).join() === '5,4,3', 'RIVER 5 waves, GRID 4, PLAZA 3');
  const pz = NR(1, undefined, { layout: 'PLAZA' }); ok(!S.validBlock(Math.floor(S.NBC / 2) * S.NBC + Math.floor(S.NBC / 2)) && /plaza|streets/.test(S.place(pz, Math.floor(S.NBC / 2) * S.NBC + Math.floor(S.NBC / 2), 'GUNNER')) && S.place(pz, 0, 'GUNNER') === '', 'PLAZA: the square in the middle has no streets and takes no installation');
  const a = NR(5), b = NR(5, undefined, { layout: 'GRID' }); ok(S.newRaid(5).layout === S.newRaid(5).layout && S.LAYOUT_NAMES.indexOf(S.newRaid(5).layout) >= 0 && a.layout === 'RIVER' && b.layout === 'GRID' && (() => { const seen = {}; for (let sd = 1; sd <= 30; sd++) seen[S.newRaid(sd).layout] = 1; return Object.keys(seen).length === 3; })(), 'the layout is seeded by the deal (all three come up) and overridable at setup');
  S.newRaid(1, undefined, { layout: 'RIVER' }); }

// 13c. bonus rooftops: 2 to 3 per layout, AMP and OVERCLOCK change the numbers
{ let okn = true, kinds = {}; S.LAYOUT_NAMES.forEach(n => { for (let sd = 1; sd <= 12; sd++) { const s = S.newRaid(sd, undefined, { layout: n }), ks = Object.keys(s.bonus); if (ks.length < 2 || ks.length > 3 || ks.some(k => !S.validBlock(+k))) okn = false; ks.forEach(k => { kinds[s.bonus[k]] = 1; }); if (JSON.stringify(s.bonus) !== JSON.stringify(S.newRaid(sd, undefined, { layout: n }).bonus)) okn = false; } });
  ok(okn && kinds.AMP && kinds.OVERCLOCK && L.BONUS_AMP === 0.2 && L.BONUS_SPEED === 0.2, 'every layout has 2-3 seeded bonus rooftops on rooftops with streets, AMP and OVERCLOCK both come up, levers BONUS_AMP 0.2 and BONUS_SPEED 0.2');
  const dr = amp => { const s = started(3, B8, undefined, { bonus: amp ? [{ block: B8[0], kind: 'AMP' }] : [] }); go(s); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; stage(u, S.mine(s, 'G1')[0], 0); u.ct = 'S'; u.stop = 5; u.stopBy = 'G1'; u.pinned = true; const w0 = u.will; S.step(s); return { d: w0 - u.will, s }; };
  const p0 = dr(false), p1 = dr(true); ok(Math.abs(p1.d / p0.d - (1 + L.BONUS_AMP)) < 1e-9 && p1.s.rep.GUNNER.bonus > 0 && p0.s.rep.GUNNER.bonus === 0, 'AMP: the installation on it drains ' + p0.d + ' -> ' + p1.d + ' will a tick (+20%) and the per-class report counts it as "from bonus" (' + p1.s.rep.GUNNER.bonus.toFixed(2) + ')');
  const cd = oc => { const s = started(3, B8, undefined, { bonus: oc ? [{ block: B8[0], kind: 'OVERCLOCK' }] : [] }); go(s); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; stage(u, S.mine(s, 'G1')[0], 0); u.ct = 'S'; S.step(s); return s.cd.G1.PIN; };
  ok(cd(false) === L.GUN_CD && cd(true) < L.GUN_CD, 'OVERCLOCK: the installation on it acts faster, its cooldown is shorter (' + cd(false) + ' -> ' + cd(true) + ' ticks)');
  const fx = oc => { const s = started(3, B8, undefined, { bonus: oc ? [{ block: B8[3], kind: 'OVERCLOCK' }] : [] }); go(s); s.units.forEach(x => { x.out = 1; }); S.step(s); return s.scrubBonus; }; ok(fx(true) > fx(false), 'OVERCLOCK also speeds a FIXER\'s scrub (' + fx(false).toFixed(3) + ' -> ' + fx(true).toFixed(3) + ' evidence a tick)'); }


// 14. five pauses play out; replay: same script, same raid; a different deal differs
{ L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; const s = started(12, B8); let pauses = 1; while (s.phase !== 'done') { clear(s); S.resume(s); if (s.phase === 'plan') pauses++; } resetL(); ok(pauses === 5 && s.spins.length === 5, 'a raid with the corp held off sees all 5 pauses and 5 sets of offers (' + pauses + ')'); }
const SCRIPT = { setup: B8.map((b, i) => [b, CYC[i % 4]]), setupMoves: [['G1', 20], ['G1', 8], ['G1', 7], ['S1', 3], ['S1', 9]], pauses: [{ pick: 1, moves: [['G1', 20], ['H1', 3], ['H1', 14], ['S1', 2], ['S1', 9], ['G1', 7]] }, { reroll: true, pick: 0, moves: [['G1', 20]] }, { moves: [['S1', 2], ['H1', 33]] }, { pick: 2 }, {}] };
{ const a = S.playScript(3, SCRIPT, undefined, { layout: 'RIVER' }), b = S.playScript(3, SCRIPT, undefined, { layout: 'RIVER' }), c = S.playScript(4, SCRIPT, undefined, { layout: 'RIVER' });
  ok(digest(a) === digest(b), 'the scripted raid (picks, a reroll, many free moves at setup and at pauses) replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' effects)');
  ok(digest(a) !== digest(c), 'a different deal gives a different raid'); }
{ const B = require('./bal.js'); let same = true, n = 0; B.CELLS.forEach(c => { const r1 = B.play('greedy', 3, 0, undefined, { layout: c.layout, commander: c.cmd }), r2 = B.play('greedy', 3, 0, undefined, { layout: c.layout, commander: c.cmd }); n++; if (JSON.stringify(r1) !== JSON.stringify(r2)) same = false; }); ok(same && n === 12, 'seeded replay: a bot raid in each of the 12 layout x commander cells replays to the same result twice');
  const bonusCell = B.CELLS[0]; ok(B.CELLS.length === 12, 'bal.js plays 3 layouts x 4 commanders = 12 cells'); }

// 15. nothing predictive is on offer during planning
{ ok(!S.eta && !S.preview && !S.project && !S.forecast, 'the sim API has no ETA, preview or projection function for a page to show'); }


// 16. page smoke with a stub DOM: load index.html, click every handler
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, timers = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'class_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx); run("setLayout('RIVER'); setCmd('DECOY')");
    const seen = new Set(); let clicked = 0;
    const clickAll = () => { const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/on(?:click|mousedown)="[^"]*"/g) || []).forEach(m => { const c = m.slice(m.indexOf('"') + 1, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); clicked++; run(c); })); };
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, ''))); (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked' + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 7 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    ok(/@media \(min-width: 1100px\)[^}]*#main \{ flex-direction: row/.test(html) && /#main \{ display: flex; flex-direction: column/.test(html) && /id="mapcol"/.test(html) && /id="offercol"/.test(html), 'layout: map and the offer / build panel side by side from 1100 px, stacked below that');
    const bd = els.board.innerHTML;
    ok(!/<(g|span)[^>]*onclick=/.test(bd + els.insts.innerHTML) && /onmousedown=/.test(bd) && /onmousedown=/.test(els.insts.innerHTML), 'board and chip handlers fire on mousedown (a redraw between down and up cannot lose a click)');
    ok(/blockClick\(35\)/.test(bd) && /zg0/.test(bd) && /zg35/.test(bd) && !/zg3" style="display:block/.test(bd) && /segClick\(/.test(bd), '36 rooftops have a handler and a pre-drawn hidden zone outline; streets are clickable to aim a barricade');
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.briefing(run('raid.seed')).squads.every(q => els.brief.innerHTML.indexOf('Squad ' + q.squad + ' ') >= 0) && /GUNNER<\/b> x2 on HEAL units, x0.5 on DEFEND/.test(els.brief.innerHTML) && /Corp commander: DECOY/.test(els.brief.innerHTML), 'the start screen shows the corp commander (sticker, name, rule), the corp briefing (unit types per squad) and each class\'s counter (x2 and x0.5 unit types)');
    ok(/FIRST ENTRY/.test(bd) && /NEXT PAUSE/.test(bd) && /Corp commander DECOY/.test(els.tray.innerHTML), 'the map marks this pause\'s corp entries and the next pause\'s one pause ahead; the tray names the commander and its rule');
    const routes0 = (bd.match(/class="route"/g) || []).length; ok(routes0 >= 3 && /font-weight="800"[^>]*>1<\/text>/.test(bd) && /font-weight="800"[^>]*>2<\/text>/.test(bd), 'at setup the corp routes are drawn as numbered grease-pencil lines (' + routes0 + ' lines, squads 1 and 2)');
    run("pickType('SAPPER'); blockClick(7)"); ok(run('raid.ops.S1') === 7 && run('raid.itype.S1') === 'D' && /Placed a SAPPER/.test(run('msg')) && run('selInst') === 'S1', 'setup: pick a class, click a rooftop: the installation stands there (a SAPPER is selected to aim)');
    ok(/Aim S1/.test(els.insts.innerHTML), 'the aim chips of the selected SAPPER are listed'); const rk = els.board.innerHTML; const zone0 = run('GA.mine(raid, "S1").filter(function (x) { return GA.wallsOf(raid, "S1").indexOf(x) < 0 && !raid.blocks[x]; })[0]'); run("segClick('" + zone0 + "')"); ok(/barricade is aimed/.test(run('msg')) && run('GA.wallsOf(raid, "S1")[0]') === zone0 && els.board.innerHTML !== rk, 'click a street of its zone: the barricade is aimed there and the map redraws');
    run("segClick('" + run('GA.SEGS.filter(function (x) { return GA.mine(raid, "S1").indexOf(x.id) < 0; })[0].id') + "')"); ok(run('msgBad') === true && /streets around/.test(run('msg')), 'a street outside the zone is refused with the reason');
    run('startClick()'); ok(run('raid.phase') === 'setup' && /more installation/.test(run('msg')), 'Start is refused until all are placed, with the reason');
    run('undoPlay()'); ok(run('raid.wallTarget.S1') !== zone0, 'Undo takes the aim back');
    run('newGame()'); run("setLayout('RIVER'); setCmd('DECOY')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(run('raid.phase') === 'plan' && /pickOffer\('O1'\)/.test(els.offers.innerHTML), 'all 8 placed: Start shows the four offers');
    const of = els.offers.innerHTML;
    ok((of.match(/class="offer/g) || []).length === 4 && /pickOffer\('O4'\)/.test(of) && S.OPR.every(o => of.indexOf(S.TYPE_CLASS[S.CLASS_TYPE[o]]) >= 0) && /goes to/.test(of) && /strength \d/.test(of) && /(COMMON|UNCOMMON|RARE)/.test(of) && /(burn|slow|pin|wall|jam|stop|kill|scrub)/i.test(of) && !/finish|earlier than|result/i.test(of), 'four offer cards, one per class: family, rarity, strength, the stat line (no effect on the result), the class each goes to');
    ok(!/reel|nudge|hold/i.test(els.offerbtns.innerHTML + of), 'no reels, holds or nudges anywhere');
    const bld = els.build.innerHTML; ok((bld.match(/class="tc/g) || []).length === 4 && S.OPR.every(c => bld.indexOf(c) >= 0) && /PIN:/.test(bld) && /WALL:/.test(bld) && Object.keys(S.COMBOS).every(k => bld.indexOf(S.COMBOS[k]) >= 0) && /needs /.test(bld), 'the build panel shows the four classes with their fixed jobs and upgrades and all six combos (live, one piece away or needed)');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|you lose|would lose|evidence lost|lost \d|if you run|preview|projected (arrival|corp|result|outcome)|forecast|will arrive/i.test(planText), 'during planning the page text has no ETA, no corp prediction and no outcome preview (the burn bar shows rates only)');
    run('goRun()'); ok(run('raid.phase') === 'plan' && /Pick one/.test(run('msg')) && run('msgBad') === true, 'Run before a pick is refused on the page with the reason');
    run('pickOffer(\'O1\')'); const o1 = run('raid.offers[0]'); ok(run('raid.decided') === true && run('raid.owned.' + o1.type + '.length') === 1 && /installed on/.test(run('msg')) && /TAKEN/.test(els.offers.innerHTML), 'click an offer: it installs on its class, the card is marked TAKEN');
    run("pickOffer('O2')"); ok(/already chose/.test(run('msg')) && run('msgBad') === true, 'a second pick is refused on the page with the reason');
    run('undoPlay()'); ok(run('raid.decided') === false, 'Undo takes the pick back'); run('rerollClick()'); ok(run('raid.rerolls') === 1, 'the reroll button draws new offers'); run('rerollClick()'); ok(/spent/.test(run('msg')) && run('msgBad') === true, 'a second reroll is refused with the reason');
    ok(!/skipClick|Skip the pick/.test(els.offerbtns.innerHTML + html) && typeof run('typeof skipClick') === 'string' && run('typeof skipClick') === 'undefined', 'there is no SKIP button or handler: a pick is taken each pause');
    run('tipBlock(3)'); const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && els.zg3.style.display === 'block' && timers >= 1, 'hover only shows a pre-drawn zone outline through a debounce timer, never rebuilding the board'); run('tipBlock(4)'); ok(els.zg3.style.display === 'none' && els.zg4.style.display === 'block', 'the hover outline follows the rooftop');
    { const uid = run('raid.units[0].id'), b0 = els.board.innerHTML; run('tipUnit(' + uid + ')'); ok(els.board.innerHTML === b0 && /Beaten x2 by \w+; resists \w+ \(x0.5\)/.test(els.tip.textContent), 'hovering a unit shows its type, what beats it (x2) and what it resists (x0.5) without rebuilding the board');
      const gi = run('raid.insts.filter(function (i) { return raid.ops[i] !== null; })[0]'), gb = run('raid.ops.' + gi); run('raid.units[0].seg = GA.mine(raid, "' + gi + '")[0]; raid.units[0].node = GA.SEGBY[raid.units[0].seg].a; raid.units[0].to = GA.SEGBY[raid.units[0].seg].b'); run('tipBlock(' + gb + ')'); const g0 = els['ug' + uid].style; ok(els.board.innerHTML === b0 && (g0.display === 'none' || g0.display === 'block'), 'hovering an installation only toggles the pre-drawn glow rings of units in its zone (gold if it beats them, grey if they resist)'); }
    const rt0 = (els.board.innerHTML.match(/<polyline class="route" points="[^"]*"/g) || []).join();
    run('blockClick(7)'); ok(run('selInst') === 'G1' && /picked up/.test(run('msg')), 'plan: click an installation to pick it up'); run('blockClick(20)'); ok(run('raid.ops.G1') === 20&& /moved to rooftop 20/.test(run('msg')), 'click a free rooftop: it moves there (one move used)');
    run('blockClick(9)'); run('blockClick(2)'); ok(run('raid.ops.S1') === 2, 'a second move');
    const rt1 = (els.board.innerHTML.match(/<polyline class="route" points="[^"]*"/g) || []).join(); ok(rt0 !== rt1, 'moving installations redraws the routes on the map');
    for (let k = 0; k < 6; k++) { run('blockClick(' + (k % 2 ? 14 : 33) + ')'); run('blockClick(' + (k % 2 ? 34 : 14 + 0) + ')'); }
    run('blockClick(14)'); run('blockClick(33)'); ok(run('msgBad') === false && run('raid.ops.H1') === 33 && !/No move left/.test(run('msg')), 'a third move (and more) is taken: moves are free and unlimited');
    run('blockClick(33)'); run('blockClick(34)'); run('blockClick(34)'); run('blockClick(14)'); for (let k = 0; k < 10; k++) run('undoPlay()'); ok(run('raid.ops.S1') === 9 && run('raid.ops.G1') === 7 && run('raid.ops.H1') === 14, 'Undo takes the moves back');
    ok(/class="band"[^>]*stroke-width="12" stroke-opacity="0.4"/.test(els.board.innerHTML), 'every installation draws a zone band in its class color'); ok(!/CORP VAN/.test(els.board.innerHTML) && /\(\w+ unit\)/.test(els.board.innerHTML), 'no van on the map; every corp unit carries its type icon');
    { const m = els.meters.innerHTML; ok(/BURN/.test(m) && !/ROUT|HOLD/.test(m) && !/UPLINK/.test(m + html) && !/projected|finishmark|finlab/.test(m + html) && /Burn rate now/.test(m) && (m.match(/class="wavemark"/g) || []).length === L.LAYOUTS[run('raid.layout')].at.length && !/leadmark|leadlab|arrival tick|lead unit t\d/.test(m + html) && /fewest streets/.test(m) && !/ETA/.test(m), 'the burn bar shows burned evidence, the burn rate and the wave marks (' + L.LAYOUTS[run('raid.layout')].at.length + '); no arrival-tick mark for either side, no projected finish anywhere on the page'); }
    { const m0 = els.meters.innerHTML; run('window.__keep = raid; raid = GA.clone(raid); GA.give(raid, "D", "INFERNO"); render()'); const m1 = els.meters.innerHTML; ok(m0 === m1 || !/projected/.test(m1), 'an upgrade picked does not change what the burn bar projects (it projects nothing)'); run('raid = window.__keep; render()'); }
    ok(/streets? to site/.test(els.board.innerHTML) && /stroke-dasharray="6 4"/.test(els.board.innerHTML) && />LEAD</.test(els.board.innerHTML), 'every live unit carries a "N streets to site" tag and the lead unit is outlined');
    ok(!/ticks? to break|t\)<|BARRICADE \d/i.test(els.board.innerHTML + els.tip.textContent), 'no "N ticks to break" text on the board');
    ok(['PATROL', 'SCOUT', 'BREACHER'].every(k => els.legend.innerHTML.indexOf(k) >= 0 && els.legend.innerHTML.indexOf(S.UT[k].blurb.slice(0, 20)) >= 0), 'the legend explains PATROL, SCOUT and BREACHER');
    ok(Object.keys(S.COMBOS).every(k => els.legend.innerHTML.indexOf(S.COMBOS[k]) >= 0) && /Corp commander/.test(els.tray.innerHTML), 'the six-combo legend and the commander tray are on the page');
    keyHandlers.forEach(f => f({ key: '2', preventDefault() {} })); ok(run('raid.decided') === true && run('raid.pickedId') === 'O2', 'the number keys pick an offer');
    ok((els.board.innerHTML.match(/class="mpip"/g) || []).length === 8 * 5 && /class="pip on"/.test(els.build.innerHTML), 'map icons and the build panel show the stack pips');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    ok(/BUILD going into the run/.test(els.log.innerHTML) && /COMMANDER DECOY/.test(els.log.innerHTML) && /PICK /.test(els.log.innerHTML), 'at Run the log says what was picked, the build, and the commander\'s rule');
    run('pickOffer(\'O1\')'); ok(/Picks are for the pause/.test(run('msg')), 'picks are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2 && run('raid.owned.A.length + raid.owned.D.length + raid.owned.S.length + raid.owned.H.length') === 1, 'it runs to the next pause, with the earlier pick kept and three new offers');
    run('skipRun()'); ok(/Pick one of the offers/.test(run('msg')), 'skipping ahead without a pick is refused with the reason');
    ok(/DECOY/.test(els.tray.innerHTML) && /false/.test(els.tray.innerHTML), 'the commander tray states the DECOY rule');
    let lit = false, hitDrawn = false, hitX2 = false; run("pickOffer('O1')"); run('goRun()'); for (let k = 0; k < 60 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/class="hit"/.test(els.board.innerHTML) && /-[\d.]+ will<\/text>/.test(els.board.innerHTML)) hitDrawn = true; if (/>x2<\/text>/.test(els.board.innerHTML)) hitX2 = true; if (/PIN|JACK|MEND|SPOOF|F-UP|HOT|AIM|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|COMBO/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the carried effect');
    ok(hitDrawn, 'during playback every hit is drawn: a line from the installation to the unit and a floating "-N will"' + (hitX2 ? ' (a gold x2 seen)' : ''));
    const bd2 = els.board.innerHTML; ok(/class="will"/.test(bd2) && /weak to /.test(bd2) && /<title>\w+ #\d+ \(\w+ unit\), will \d+\/\d+; beaten x2 by \w+/.test(bd2) && /class="wallbar"/.test(bd2), 'unit tokens carry a will ring, a weak-to pip and a tooltip; barricades carry a hit point bar');
    for (let k = 0; k < 12 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan' && !run('raid.decided')) run("pickOffer('O1')"); run('skipRun()'); } ok(run('raid.phase') === 'done' && els.banner.textContent.length > 10 && els.log.innerHTML.length > 200 && /drained \d+ will/.test(els.recap.innerHTML) && /broke \d+ unit/.test(els.recap.innerHTML) && run('raid.recaps.length') >= 1, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(els.moment.className === 'win' || els.moment.className === 'lose', 'the end of the raid shows a big moment banner (' + els.moment.className + ': ' + els.moment.innerHTML.replace(/<[^>]*>/g, ' ').slice(0, 60) + ')');
    ['burn'].forEach(k => { run("raid.result = { kind: '" + k + "', win: true, tick: 7, lost: 0 }; raid.phase = 'done'; drawMoment()"); ok(els.moment.className === 'win' && els.moment.innerHTML.indexOf(S.WIN_KINDS[k] + '!') === 0, 'win path ' + k + ' ends the raid with the banner "' + S.WIN_KINDS[k] + '!"'); });
    run("raid.result = { kind: 'arrive', win: false, tick: 9, lost: 4 }; drawMoment()"); ok(els.moment.className === 'lose' && /CORP REACHED/.test(els.moment.innerHTML), 'a lost raid shows its own banner');
    run('render()'); ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML) && /Corp briefing/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal, the briefing and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run('draft.offers.GUNNER[0]'); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card changes the deck the offers are drawn from');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 7, 'removing a card thins the deck'); run("takeCard('HACKER','" + run('draft.offers.HACKER[0]') + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'setup' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted decks');
    // round 3 page: layouts, commanders, bonus rooftops, free placement at setup
        run('newGame()'); run("setLayout('GRID'); setCmd('LOCKDOWN')"); ok(run('raid.layout') === 'GRID' && run('GA.NB') === 36 && !/RIVER \(bridges only\)/.test(els.board.innerHTML) && /Corp commander: LOCKDOWN/.test(els.brief.innerHTML) && /onmousedown="setLayout\('PLAZA'\)"/.test(els.brief.innerHTML), 'setup: the layout picker switches the map (GRID: no river) and the commander picker switches the commander');
        run("setLayout('PLAZA')"); ok(run('GA.NB') === 25 && /PLAZA<\/text>/.test(els.board.innerHTML) && /blockClick\(24\)/.test(els.board.innerHTML), 'PLAZA: a 5x5 rooftop map with the plaza square drawn at the middle'); run('blockClick(12)'); ok(run('msgBad') === true && /plaza/.test(run('msg')), 'a click on the plaza is refused with the reason');
        ok(/>AMP<\/text>|>OVERCLOCK<\/text>/.test(els.board.innerHTML) && /(AMP|OVERCLOCK) at rooftop/.test(els.brief.innerHTML), 'bonus rooftops are drawn with a sticker and named on the briefing');
        run("setLayout('RIVER'); setCmd('OVERWATCH')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); const bonus0 = els.board.innerHTML; run('startClick()'); ok(/OVERWATCH: half drain/.test(els.board.innerHTML) && /NEXT PAUSE/.test(els.board.innerHTML) && /HELICOPTER/.test(els.tray.innerHTML), 'OVERWATCH: the map draws the watched 2x2-block square with a rotor sticker, and next pause\'s spot dotted');
        run("blockClick(7)"); run("blockClick(2)"); run("blockClick(2)"); run("blockClick(3)"); run('undoPlay()'); run('undoPlay()'); ok(run('raid.ops.G1') === 7, 'free moves and undo work on the page at a pause');
        run('newGame()'); run("setLayout('RIVER'); setCmd('SIEGE')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(/SIEGE x2/.test(els.board.innerHTML), 'SIEGE: a wall shows "SIEGE x2" on its hit point bar');
        run('newGame()'); run("setLayout('RIVER'); setCmd('DECOY')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); run('pickOffer("O1")'); run('skipRun()'); ok(run('raid.phase') === 'plan' && /FALSE<\/text>/.test(els.board.innerHTML), 'DECOY: once its wave has spawned the false route is shown crossed out (FALSE)');
        run('LV.LOCK_FIRST = 0'); run('newGame()'); run("setLayout('RIVER'); setCmd('LOCKDOWN')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(/LOCKED/.test(els.board.innerHTML) && /OFFLINE THIS WAVE/.test(els.tray.innerHTML), 'LOCKDOWN: the locked class is greyed with a padlock and LOCKED on the map, and named in the tray'); run('LV.LOCK_FIRST = 1');
    clickAll(); run("setLayout('RIVER')"); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); clickAll(); run('skipRun()'); run("pickOffer('O1')"); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 15, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}
// 20. the node API a critic plays through (node_api.js): new raid, legal moves, apply, full visible state; same moves, same raid
{ resetL(); const { Game } = require('./node_api.js');
  const play = (opts, seedMoves) => { const g = new Game(opts); let n = 0, firstLegal = null; const kinds = new Set(); while (!g.done && n++ < 300) { const lg = g.legal(); lg.forEach(x => kinds.add(x.type)); if (!firstLegal) firstLegal = lg; let m; const pl = lg.filter(x => x.type === 'place');
      if (pl.length) m = { type: 'place', cls: pl[0].cls, block: pl[0].blocks[(n * 3) % pl[0].blocks.length] }; else if (lg.some(x => x.type === 'start')) m = { type: 'start' }; else if (lg.some(x => x.type === 'pick')) m = lg.filter(x => x.type === 'pick').sort((a, b) => (a.rarity < b.rarity ? 1 : -1))[0]; else if (lg.some(x => x.type === 'run')) m = { type: 'run' }; else return { g, stuck: true, kinds };
      const r = g.apply(m); if (!r.ok) return { g, err: r.error, m, kinds }; } return { g, kinds, firstLegal }; };
  const a = play({ seed: 5, layout: 'PLAZA', commander: 'OVERWATCH' }), b = play({ seed: 5, layout: 'PLAZA', commander: 'OVERWATCH' });
  ok(!a.stuck && !a.err && a.g.done && JSON.stringify(a.g.state()) === JSON.stringify(b.g.state()) && JSON.stringify(a.g.history()) === JSON.stringify(b.g.history()), 'node API: the same options and moves give the same raid twice (result tick ' + a.g.state().result.tick + ')');
  const g = new Game({ seed: 2, layout: 'RIVER', commander: 'DECOY' }), st = g.state();
  ok(JSON.stringify(JSON.parse(JSON.stringify(st))) === JSON.stringify(st) && st.phase === 'setup' && st.installations.length === 8 && st.burn.projectedFinish === undefined && st.burn.noUpgradeFinish === undefined && st.burn.ratePerTick > 0 && st.burn.waveTicks.length === 5 && st.routes.length >= 3 && st.briefing.length === 5 && st.bonusRooftops.length === 0 || st.bonusRooftops.length >= 2, 'node API: the state is plain JSON with phase, burn (rate, wave ticks; no projected finish), installations, routes, briefing, commander, offers, units');
  const before = JSON.stringify(g.state()), bad = g.apply({ type: 'place', cls: 'GUNNER', block: 999 }), bad2 = g.apply({ type: 'run' }), bad3 = g.apply({ type: 'warp' });
  ok(!bad.ok && !bad2.ok && !bad3.ok && bad.error && JSON.stringify(g.state()) === before, 'node API: an illegal move returns {ok:false, error} and changes nothing');
  const lg = g.legal(); ok(lg.some(x => x.type === 'place' && x.blocks.length > 20) && lg.some(x => x.type === 'layout') && lg.some(x => x.type === 'commander') && !lg.some(x => x.type === 'start'), 'node API: at setup legal() lists place / layout / commander and no start until every installation is placed');
  S.OPR.forEach(c => { for (let k = 0; k < 2; k++) g.apply({ type: 'place', cls: c, block: g.legal().filter(x => x.type === 'place' && x.cls === c)[0].blocks[0] }); });
  ok(g.legal().some(x => x.type === 'start') && g.apply({ type: 'start' }).ok && g.state().phase === 'plan' && g.state().offers.length === 4 && g.state().offers.map(o => o.forClass).join() === 'GUNNER,SAPPER,HACKER,FIXER' && g.state().offers.every(o => o.stat) && g.state().corpClock && g.state().corpClock.streetsToSite >= 1 && g.state().units.every(u => u.streetsToSite >= 0) && g.legal().some(x => x.type === 'move' && x.blocks.length > 10) && g.legal().some(x => x.type === 'pick') && g.legal().some(x => x.type === 'reroll') && !g.legal().some(x => x.type === 'run'), 'node API: at the pause legal() lists moves (free, any number), the four picks, the reroll; run waits for a pick');
  const r1 = g.apply({ type: 'pick', offer: 'O1' }); ok(r1.ok && r1.events.length > 0 && g.legal().some(x => x.type === 'run') && !g.legal().some(x => x.type === 'pick'), 'node API: apply returns the new log lines; after the pick, run is legal and picks are not');
  { const sp = g.legal().filter(x => x.type === 'spoof'); ok(sp.length > 0 && sp[0].segs.length > 0 && g.apply({ type: 'spoof', inst: sp[0].inst, seg: sp[0].segs[0] }).ok && g.state().installations.filter(i => i.id === sp[0].inst)[0].spoofAim === sp[0].segs[0] && !g.apply({ type: 'spoof', inst: sp[0].inst, seg: 'nope' }).ok && g.apply({ type: 'spoof', inst: sp[0].inst, seg: null }).ok, 'node API: the spoof move aims a HACKER at a street of its zone (null clears), and refuses other streets'); }
  g.apply({ type: 'run' }); ok(g.state().tick > 0 || g.done, 'node API: run goes to the next pause (tick ' + g.state().tick + ', phase ' + g.state().phase + ')');
  { const h = Game.replay({ seed: 5, layout: 'PLAZA', commander: 'OVERWATCH' }, a.g.history()); ok(JSON.stringify(h.state().result) === JSON.stringify(a.g.state().result), 'node API: Game.replay of the move history gives the same result'); }
  ok(!/Math\.random/.test((fs.readFileSync(path.join(__dirname, 'node_api.js'), 'utf8') + fs.readFileSync(path.join(__dirname, 'class_sim.js'), 'utf8')).replace(/no Math\.random/g, '')), 'node API and sim use no Math.random'); }
resetL();
// 21. round 5 corp side: first arrival after pause 2, the final push, the corp curve, FIXER slow, burn numbers in the log
{ resetL(); const { Game } = require('./node_api.js'); const runOut = (seed, lay, cmd) => { const q = S.newRaid(seed, undefined, { layout: lay, commander: cmd, noPicks: true }); const fr = []; for (let b = 0; b < S.NB && fr.length < 8; b++) if (S.validBlock(b)) fr.push(b); q.insts.forEach((i, k) => S.place(q, fr[k], S.OPR[k % 4])); S.startRaid(q); let gd = 0; while (q.phase !== 'done' && gd++ < 60) S.resume(q); return q; };
  let early = 0, runs = 0, lossT = [], logs = [];
  S.LAYOUT_NAMES.forEach(lay => S.COMMANDERS.forEach(cmd => { for (let sd = 1; sd <= 5; sd++) { const g = runOut(sd, lay, cmd), r = g.result; runs++; S.useLayout(lay); if (r && !r.win) { lossT.push(r.tick); if (r.tick < S.waveAt(L.FIRST_ARRIVAL_MIN - 1)) early++; } logs.push(g.log.map(x => x.text).join(' ')); } }));
  ok(runs === 60 && lossT.length > 0 && early === 0, 'FIRST_ARRIVAL_MIN (' + L.FIRST_ARRIVAL_MIN + '): over 60 raids with no upgrades no unit ever reaches the site before pause ' + L.FIRST_ARRIVAL_MIN + ' (' + lossT.length + ' arrivals, earliest tick ' + Math.min.apply(null, lossT) + ')');
  S.LAYOUT_NAMES.forEach(lay => { S.useLayout(lay); const last = S.nWaves() - 1, fp = S.entryPool(last), ent = S.entriesAt(3, last);
    ok(S.isFinalPush(last) && !S.isFinalPush(0) && ent.length > 0 && ent.every(e => fp.indexOf(e) >= 0) && fp.length <= L.NEAR_POOL && fp.length >= 1, lay + ': the last squad is a FINAL PUSH entering from the ' + fp.length + ' near nodes [' + fp.join(',') + '] (entries ' + ent.join(',') + ')'); });
  { S.useLayout('RIVER'); const near = S.entryPool(S.nWaves() - 1), first = S.entryPool(0); ok(near.length > 0 && first.length > 0 && near.join() !== first.join(), 'RIVER: the first squad enters from ' + first.join(',') + ', the final push from other, nearer nodes ' + near.join(',')); }
  S.LAYOUT_NAMES.forEach(lay => { const c = L.LAYOUTS[lay], w = c.will, n = c.n, sp = c.speed; ok(w.length === c.at.length && n.length === c.at.length && sp.length === c.at.length && w[w.length - 1] >= 2.4 * w[0] && n[n.length - 1] >= 1.8 * n[0] && sp[sp.length - 1] > sp[0], lay + ': the corp curve is per wave levers: will x ' + w.join('/') + ', count ' + n.join('/') + ', speed x ' + sp.join('/')); });
  { S.useLayout('RIVER'); const a = S.newRaid(4, undefined, { layout: 'RIVER', commander: 'DECOY' }), b = S.newRaid(4, undefined, { layout: 'RIVER', commander: 'DECOY' }); S.give(b, 'A', 'RAMPAGE'); S.give(b, 'D', 'BREACH'); let same = true; for (let q = 0; q < S.nWaves(); q++) if (S.squadTypes(q).map(t => S.unitWill(b, t, q)).join() !== S.squadTypes(q).map(t => S.unitWill(a, t, q)).join()) same = false; ok(same, 'the corp curve never reads the build: the same unit will with and without picks'); }
  { const f = () => { const s = started(3, B8, undefined, { layout: 'RIVER' }); go(s); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], z = S.mine(s, 'F1')[0]; stage(u, z, 0); const p0 = u.prog; S.step(s); return u.prog - p0; };
    L.FIX_SLOW = 0.8; const slow = f(); L.FIX_SLOW = 1; const none = f(); resetL(); ok(slow < none && Math.abs(slow / none - 0.8) < 1e-6, 'FIXER base slow (FIX_SLOW 0.8): a unit on a FIXER street walks 0.8 of the distance per tick (' + slow.toFixed(2) + ' vs ' + none.toFixed(2) + ')'); }
  { const txt = logs.join(' '); ok(/MEND \(F\d\): \+[\d.]+ evidence burned/.test(txt) && /BURN this wave \(ticks \d+ to \d+\): clock \+/.test(txt), 'the log gives numbers for burn gains (MEND +x per tick, a per-wave BURN summary)'); }
  { const g = new Game({ seed: 4, layout: 'RIVER', commander: 'DECOY' }); S.OPR.forEach(c => { for (let k = 0; k < 2; k++) g.apply({ type: 'place', cls: c, block: g.legal().filter(x => x.type === 'place' && x.cls === c)[0].blocks[k * 7] }); }); g.apply({ type: 'start' });
    const r = g.state().routes; ok(r.filter(x => x.from === 'entry').length > 0, 'DECOY: the routes start from marked entries'); const lead = g.state().corpClock; ok(lead.leadUnit !== null && lead.streetsToSite >= 1 && lead.unhinderedArrivalTick === undefined && g.state().units.every(u => u.unhinderedArrivalTick === undefined) && g.state().units.filter(u => u.streetsToSite !== null).every(u => u.streetsToSite >= lead.streetsToSite), 'the lead unit is the one with the fewest streets to site (' + lead.streetsToSite + '); no arrival tick in the state'); }
}
resetL();
if (LOG) S.playScript(3, SCRIPT, undefined, { layout: 'RIVER' }).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
