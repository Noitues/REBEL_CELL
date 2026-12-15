// Node check for Mock P (Class Installations). Usage: node check.js [--log]   (exit 0 = pass). No browser needed: the page is exercised through a stub DOM.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./class_sim.js');
const L = S.LEVERS, BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.scrubBonus, s.tick, s.will, s.van.hp, s.firedLog, s.spins, s.coreLog, s.owned, s.corpN, s.hackN, s.jackFired, s.ops, s.blocks, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
const CYC = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];   // class order of the placements: ids G1 S1 H1 F1 G2 S2 H2 F2 (types A D S H)
/** A started raid with installations on the given blocks (classes cycle GUNNER SAPPER HACKER FIXER). */
function started(seed, blocks, decks, opts) { const s = S.newRaid(seed, decks, opts); blocks.forEach((b, i) => { const r = S.place(s, b, CYC[i % 4]); if (r) throw new Error(r); }); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
const PA = (() => { for (let b = 0; b < S.NB - 1; b++) if (b % 6 < 5 && S.BLOCKSEGS[b].some(x => S.BLOCKSEGS[b + 1].includes(x))) return [b, b + 1]; })();
const touches = (a, b) => S.BLOCKSEGS[a].some(x => S.BLOCKSEGS[b].includes(x));
function fillers(avoid, n) { const out = []; for (let b = S.NB - 1; b >= 0 && out.length < n; b--) if (avoid.indexOf(b) < 0 && avoid.concat(out).every(x => !touches(x, b))) out.push(b); return out; }
/** A raid with installations of class ca on pa and cb on pb, the other six (the remaining class quota) on fillers far away. */
function pairRaid(seed, pa, pb, ca, cb) {
  const s = S.newRaid(seed), f = fillers([pa, pb], 6), rest = []; S.OPR.forEach(c => { for (let k = 0; k < 2; k++) rest.push(c); }); rest.splice(rest.indexOf(ca), 1); rest.splice(rest.indexOf(cb), 1);
  S.place(s, pa, ca); S.place(s, pb, cb); f.forEach((b, i) => S.place(s, b, rest[i])); const r = S.startRaid(s); if (r) throw new Error(r); return s;
}
const farFrom = a => { for (let b = 0; b < S.NB; b++) if (b !== a && !touches(a, b)) return b; };
const idsOf = (s, c) => s.insts.filter(i => s.cls[i] === c);
const clear = s => { s.units.forEach(u => { u.out = 1; }); };
const nextPause = s => { clear(s); s.van.hp = 1e9; S.resume(s); };
const routesKey = x => JSON.stringify(S.squadRoutes(x).map(y => y.nodes));

// 1. the district, the crew, the cards
{ ok(S.R === 7 && S.NB === 36 && S.BRIDGES.length === 2 && S.FRONTS[0].length >= 4, 'mock N\'s district: 6x6 blocks (' + S.SEGS.length + ' street segments), river with 2 bridges, an entry pool of ' + S.FRONTS[0].length + ' nodes');
  ok(S.OPR.join() === 'GUNNER,SAPPER,HACKER,FIXER' && S.OPR.every(k => S.STARTER[k].length === 6 && S.STARTER[k].every(id => S.CARDS[id].cls === k)), 'four operatives, each with a 6-card starter deck of its own class');
  ok(Object.keys(S.CARDS).every(id => S.CARDS[id].str === ({ C: 1, U: 2, R: 3 })[S.CARDS[id].rar]) && S.CARD_LIST.length === 58, 'rarity sets strength (common 1, uncommon 2, rare 3) over the ' + S.CARD_LIST.length + ' cards of the 12 raid families');
  const dataDir = path.join(__dirname, '..', 'export_fourwedge', 'data');
  if (fs.existsSync(path.join(dataDir, 'families.json')) && fs.existsSync(path.join(dataDir, 'cards.json'))) {
    const fam = JSON.parse(fs.readFileSync(path.join(dataDir, 'families.json'), 'utf8')).families, cards = JSON.parse(fs.readFileSync(path.join(dataDir, 'cards.json'), 'utf8')).cards, names = {};
    Object.keys(fam).forEach(k => { names[fam[k].name] = fam[k].cls; });
    ok(S.FAMILY_ORDER.length === 12 && S.FAMILY_ORDER.every(n => names[n] === S.FAMILIES[n].cls), 'the real family names of families.json, three per class: ' + S.FAMILY_ORDER.join(' '));
    const exp = Object.keys(cards).filter(k => names[cards[k].family] && 'CUR'.indexOf(cards[k].rarity) >= 0).map(k => cards[k].id + ':' + cards[k].family + ':' + cards[k].rarity).sort().join(' ');
    ok(exp === S.CARD_LIST.map(c => c.id + ':' + c.fam + ':' + c.rar).sort().join(' '), 'the card list equals cards.json (family, rarity) for the 12 raid families');
  } else ok(true, '(cards.json not found, data comparison skipped)');
  ok(S.CORE.length === 12 && ['REINFORCE', 'ARMOR', 'HACK', 'RUSH', 'SIGHT', 'EMP'].every(n => S.CORE.some(w => S.coreName(w) === n)), 'the corp pool is mock N\'s (REINFORCE, ARMOR, HACK, RUSH, SIGHT, EMP and a quiet wedge that is never drawn)');
  ok(L.SQUAD_AT.length === 5 && Object.keys(S.COMBOS).length === 6, 'five pauses (five squads) so a build can grow; six combos');
  ok(S.OPR.every(c => S.TYPE_CLASS[S.CLASS_TYPE[c]] === c) && S.counter('A', 'H') === 2 && S.counter('A', 'D') === 0.5, 'each class has one corp unit type it beats x2 and one that beats it x0.5 (the counter cycle stays on the corp units)'); }

// 2. installations are the operative classes; the count of a class is its operative's level
{ const s = S.newRaid(1); ok(s.n === 8 && S.totalLevels(s.levels) === 8 && s.insts.join() === 'G1,G2,S1,S2,H1,H2,F1,F2' && s.insts.every(i => s.itype[i] === S.CLASS_TYPE[s.cls[i]]), 'installations are classes: 2 GUNNER, 2 SAPPER, 2 HACKER, 2 FIXER (= the four operative levels, 8 in all), each with its class\'s fixed type');
  S.place(s, 7, 'GUNNER'); ok(S.place(s, 7, 'SAPPER') !== '' && S.startRaid(s) !== '' && s.phase === 'setup', 'a rooftop holds one installation; the raid will not start until all 8 are placed');
  S.place(s, 9, 'GUNNER'); ok(/All 2 GUNNER/.test(S.place(s, 14, 'GUNNER')), 'a third GUNNER is refused: a class has as many installations as its operative\'s level');
  CYC.slice(1).forEach((c, i) => { S.place(s, B8[2 + i * 2], c); S.place(s, B8[3 + i * 2], c); }); ok(S.place(s, 35, 'FIXER') !== '' && S.startRaid(s) === '' && s.phase === 'plan', 'with all 8 placed the raid starts at pause 1; a ninth is refused');
  const t = S.newRaid(1, undefined, { levels: { GUNNER: 3, SAPPER: 1, HACKER: 2, FIXER: 2 } }); ok(t.n === 8 && idsOf(t, 'GUNNER').length === 3 && idsOf(t, 'SAPPER').length === 1, 'the count of a class follows that operative\'s level (3 / 1 / 2 / 2)'); }

// 3. each class has a fixed job that works before any upgrade
{ const s = S.newRaid(2); S.place(s, 14, 'SAPPER'); const w = S.wallsOf(s, 'S1'); ok(w.length === 1 && S.mine(s, 'S1').indexOf(w[0]) >= 0 && s.blocks[w[0]].max === L.WALL_HP && s.blocks[w[0]].dmg === 0, 'SAPPER: its barricade (size ' + L.WALL_HP + ') stands on one street of its zone as soon as it is placed, with no upgrade');
  const other = S.mine(s, 'S1').filter(x => x !== w[0])[0]; ok(S.setWall(s, 'S1', other) === '' && S.wallsOf(s, 'S1').join() === other && !s.blocks[w[0]], 'the player aims it: the barricade moves to the street chosen');
  const outside = S.SEGS.map(x => x.id).filter(x => S.mine(s, 'S1').indexOf(x) < 0)[0]; ok(/streets around/.test(S.setWall(s, 'S1', outside)), 'a street outside its zone is refused with the reason');
  S.place(s, 15, 'SAPPER'); ok(S.wallsOf(s, 'S1').length === 1 && S.wallsOf(s, 'S2').length === 1 && S.wallsOf(s, 'S1')[0] !== S.wallsOf(s, 'S2')[0], 'two SAPPERs never wall the same street');
  const t = started(2, B8); const u = t.units[0], sg = S.wallsOf(t, 'S1')[0]; t.units.forEach((x, i) => { if (i) x.out = 1; }); u.seg = sg; u.node = S.SEGBY[sg].a; u.to = S.SEGBY[sg].b; u.prog = S.SEGBY[sg].len; u.ct = 'H'; const d0 = t.blocks[sg].dmg; S.forceCore(t, 'LULL'); S.skip(t); S.begin(t); t.insts.forEach(i => { if (t.cls[i] !== 'SAPPER') t.off[i] = 1; }); S.step(t);
  ok(u.stall >= 1 && t.blocks[sg] && t.blocks[sg].dmg > d0 && !u.atSite, 'a unit that reaches the barricade stops there and breaks it (barricade hit points)'); }
{ const s = started(3, B8); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); const g = 'G1', z = S.mine(s, g)[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'S'; S.step(s);
  ok(u.stop > 0 && u.stop <= L.GUN_PIN && s.cd[g].PIN === L.GUN_CD && !(s.stack.A.length), 'GUNNER: with no upgrade it pins a unit on its streets for ' + u.stop + ' ticks, then cools down (' + s.cd[g].PIN + ')'); }
{ const s = started(3, B8); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); const h = 'H1', z = S.mine(s, h)[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'D'; S.step(s);
  ok(u.stop > 0 && u.jamStop === 1 && u.stop >= L.HACK_JAM - 1, 'HACKER: with no upgrade it jams one unit for a long stop (' + u.stop + ' ticks)');
  let found = null; for (let sd = 1; sd <= 12 && !found; sd++) { for (const e of S.entriesAt(sd, 0)) { const t = S.newRaid(sd); const r0 = S.route(t, e, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]); const hb = S.SEGBLOCKS[sg][0]; const t2 = pairRaid(sd, hb, farFrom(hb), 'HACKER', 'FIXER'); const nx = S.route(t2, e, 'PATROL', 45); if (S.segBetween(nx[0], nx[1]) !== sg) continue; S.forceCore(t2, 'LULL'); S.skip(t2); S.begin(t2); S.step(t2); const un = t2.units.filter(x => x.entry === e && x.type === 'PATROL')[0]; if (un && t2.spoofs > 0) { found = { t2, un, sg }; break; } } }
  ok(found && found.un.seg !== found.sg && /SPOOF/.test(found.t2.log.map(x => x.text).join(' ')), 'HACKER spoof: a unit about to enter a street of its zone from a junction is sent down the other branch' + (found ? ' (deal ' + found.t2.seed + ')' : '')); }
{ const s = started(3, B8); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); s.units.forEach(x => { x.out = 1; }); S.step(s); const quiet = s.scrubBonus;
  const t = started(3, B8); S.forceCore(t, 'LULL'); S.skip(t); S.begin(t); t.units.forEach((x, i) => { if (i) x.out = 1; }); const u = t.units[0], z = S.mine(t, 'F1')[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; S.step(t);
  ok(quiet > 0 && Math.abs(quiet - 2 * L.FIX_SCRUB) < 1e-9 && t.scrubBonus < quiet, 'FIXER: with no upgrade each one scrubs ' + L.FIX_SCRUB + ' evidence a tick while no unit is in its zone (' + quiet.toFixed(2) + ' from both), less when a unit stands in one');
  const r = started(3, B8); S.forceCore(r, 'LULL'); S.skip(r); S.begin(r); r.units.forEach(x => { x.out = 1; });
  const near = [].concat.apply([], idsOf(r, 'FIXER').map(f => S.mine(r, f).concat([].concat.apply([], S.mine(r, f).map(x => S.adjacentSegs(x)))))); const target = Object.keys(r.blocks).filter(sg => near.indexOf(sg) >= 0)[0];
  if (target) { r.blocks[target].dmg = 3; S.step(r); ok(r.blocks[target].dmg < 3, 'FIXER mend: a damaged barricade on or next to its streets that nobody is breaking is repaired a little every tick'); } else ok(true, '(no barricade next to a FIXER in this layout, mend skipped)'); }

// 3b. round 2: every unit has a will; stalls drain it, x2 from a counter, x0.5 when resisted; at 0 it breaks and walks out
{ const mkU = (ct, kind) => { const s = started(3, B8); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); s.insts.forEach(i => { s.off[i] = 1; }); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], z = S.mine(s, 'G1')[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = ct; u.stop = 5; u.stopBy = 'G1'; u.pinned = true; return { s, u }; };
  const dr = ct => { const { s, u } = mkU(ct); const w0 = u.will; S.step(s); return { d: w0 - u.will, s, u }; };
  const x2 = dr('H'), x1 = dr('S'), xh = dr('D');
  ok(x2.d === 2 * L.WILL_TICK && x1.d === L.WILL_TICK && xh.d === 0.5 * L.WILL_TICK, 'a stall tick drains the unit\'s will: x2 when the GUNNER beats its type (' + x2.d + '), 1 when neutral (' + x1.d + '), x0.5 when it resists (' + xh.d + ')');
  ok(x2.s.hits.length === 1 && x2.s.hits[0].op === 'G1' && x2.s.hits[0].uid === x2.u.id && x2.s.hits[0].c === 2 && x2.s.hits[0].drain === x2.d && xh.s.hits[0].c === 0.5 && x1.s.hits[0].c === 1, 'every drain is a hit event (installation, unit, amount, multiplier) for the page to draw');
  ok(S.unitStatus(x2.s, x2.u).kind === 'PINNED' && S.unitStatus(x2.s, x2.u).n === 4, 'a pinned unit shows PINNED with its countdown');
  const w = (() => { const s = started(3, B8); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); s.insts.forEach(i => { s.off[i] = 1; }); s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], sg = S.wallsOf(s, 'S1')[0]; u.seg = sg; u.node = S.SEGBY[sg].a; u.to = S.SEGBY[sg].b; u.prog = S.SEGBY[sg].len; u.ct = 'A'; const w0 = u.will; S.step(s); return { d: w0 - u.will, s, u }; })();
  ok(w.d === 2 * L.WILL_TICK && w.s.hits[0].op === 'S1' && S.unitStatus(w.s, w.u).kind === 'WALLED' && S.unitStatus(w.s, w.u).n >= 1, 'a unit held at a SAPPER barricade loses will every tick (x2 for a type the SAPPER beats) and shows WALLED with the ticks left');
  const b = mkU('H'), u = b.u; u.will = 1.5; S.step(b.s);
  ok(u.broke > 0 && u.will === 0 && !u.out && S.liveUnits(b.s).indexOf(u) < 0 && /BROKE/.test(b.s.log.map(e => e.text).join(' ')) && S.unitStatus(b.s, u).kind === 'BROKE' && b.s.rep.GUNNER.broken === 1, 'at 0 will a unit BREAKS (logged, tagged BROKE, counted for the class that broke it) and is no longer a live target');
  L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; L.ROUT_LEFT = -1; b.s.van.hp = 1e9; let steps = 0; while (!u.out && steps++ < 300) { b.s.units.forEach(x => { if (x !== u) x.out = 1; }); if (b.s.phase === 'plan') { S.skip(b.s); S.begin(b.s); b.s.insts.forEach(i => { b.s.off[i] = 1; }); } else S.step(b.s); } resetL();
  ok(u.out > 0 && !u.atSite && b.s.arrival === null, 'a broken unit walks back out along its streets and leaves the map; it never reaches the site (' + steps + ' ticks)');
  ok(u.node === u.entry, 'it leaves at the entry it came in by (no kills)');
  const m = mkU('S'); const sum = () => m.s.units.reduce((a, x) => a + (x.out || x.broke ? 0 : x.will), 0) + [1, 2, 3, 4].slice(m.s.squadNext - 1).reduce((a, q) => a + S.squadTypes(q).reduce((c, t) => c + L.WILL_UNIT[t], 0), 0);
  S.step(m.s); ok(Math.abs(m.s.will - sum()) < 1e-9 && m.s.will === S.willMeter(m.s) && m.s.will < m.s.willMax, 'the ROUT meter is the sum of the remaining unit will of all squads, those still to come included (' + m.s.will + ' of ' + m.s.willMax + ')');
  const rp = x2.s.rep.GUNNER; ok(rp.drain === 2 && rp.x2 === 2 && rp.ticks === 1 && x1.s.rep.GUNNER.x2 === 0, 'the after-run report counts per class: will drained, of which from x2 counters, ticks stalled, units broken');
  ok(S.beaterClass('H') === 'GUNNER' && S.resistClass('H') === 'HACKER' && S.beaterClass('D') === 'HACKER', 'the beating and resisted class of every unit type is known for the tooltips and the briefing');
  const k = mkU('H'); k.s.cd.G1.PIN = 99; k.s.cd.G2.PIN = 99; k.u.stop = 0; k.u.pinned = false; k.s.slow = {}; const hot = S.newRaid(3); ok(S.LEVERS.WILL_TICK > 0 && Object.keys(S.LEVERS.WILL_UNIT).join() === 'PATROL,SCOUT,BREACHER' && hot.willMax === [0, 1, 2, 3, 4].reduce((a, q) => a + S.squadTypes(q).reduce((c, t) => c + L.WILL_UNIT[t], 0), 0), 'the will levers are in LEVERS (per unit type), and the meter starts at the sum of every squad\'s will'); }

// 4. the corp routes are drawn from setup on; they redraw with the barricades
{ const s = S.newRaid(4), r = S.squadRoutes(s); ok(r.length >= 3 && r.every(x => x.nodes[x.nodes.length - 1] === S.CACHES[0]) && [...new Set(r.map(x => x.squad))].sort().join() === '1,2' && r.every(x => x.from === 'entry'), 'at setup every known squad\'s route is drawn (squads 1 and 2, from their entries to the site, numbered by squad): ' + r.length + ' lines');
  ok(!('eta' in r[0]) && !('ticks' in r[0]) && !S.eta && !S.preview, 'a route is a line of nodes: no ETA, no ticks, no outcome');
  const use = {}; r.forEach(x => { for (let k = 0; k + 1 < x.nodes.length; k++) { const sg = S.segBetween(x.nodes[k], x.nodes[k + 1]); use[sg] = (use[sg] || 0) + 1; } }); const top = Object.keys(use).sort((a, b) => use[b] - use[a] || (a < b ? -1 : 1))[0];
  const hb = S.SEGBLOCKS[top][0], before = routesKey(s); S.place(s, hb, 'SAPPER'); ok(S.wallsOf(s, 'S1').length === 1 && routesKey(s) !== before, 'placing a SAPPER walls a street it covers and the drawn routes change at once (during setup)');
  const aimed = S.mine(s, 'S1').filter(x => S.wallsOf(s, 'S1').indexOf(x) < 0 && !s.blocks[x])[0], k1 = routesKey(s); S.setWall(s, 'S1', aimed); ok(S.wallsOf(s, 'S1').join() === aimed && routesKey(s) !== k1, 'aiming the barricade at another street redraws the routes again');
  const t = started(4, B8), rr = S.squadRoutes(t); ok(t.phase === 'plan' && new Set(rr.map(x => x.squad)).size >= 2 && rr.some(x => x.from === 'entry' && x.squad === 2) && rr.some(x => x.from === 'unit' && x.squad === 1), 'at a pause the squad on the map keeps its drawn route and the squad that enters next is drawn from its entries');
  const k2 = routesKey(t), sap = idsOf(t, 'SAPPER')[0], free = Array.from({ length: S.NB }, (_, b) => b).filter(b => Object.keys(t.ops).every(i => t.ops[i] !== b)); let changed = false; for (const b of free) { const c = S.clone(t); S.move(c, sap, b); if (routesKey(c) !== k2) { changed = true; break; } } ok(changed, 'moving a SAPPER at a pause rebuilds its barricade in the new zone and the routes redraw');
  const bare = S.newRaid(5); let minT = 1e9; S.FRONTS[0].forEach(e => S.SQUAD_TYPES.forEach(ty => { minT = Math.min(minT, S.routeTicks(bare, S.route(bare, e, ty, 45), ty)); })); ok(minT > L.SQUAD_AT[1], 'a unit is never past the backline before the first pause ends: the shortest bare route from any entry takes ' + minT + ' ticks (the first pause ends at ' + L.SQUAD_AT[1] + ')'); }

// 5. moves at a pause
{ const s = started(5, B8), g = 'G1', free = [2, 20, 33, 34];
  ok(S.movesLeft(s) === L.MOVES && L.MOVES === 2, 'two moves per pause');
  const q = S.newRaid(5); S.place(q, 7, 'GUNNER'); ok(/at a pause/.test(S.move(q, 'G1', 3)), 'installations do not move during setup (they are placed or taken back there)');
  S.give(s, 'A', 'FOLLOWUP'); ok(S.move(s, g, free[0]) === '' && s.ops[g] === free[0] && S.movesLeft(s) === 1 && s.stack.A.length === 1 && s.landed[g] === s.stack.A[0], 'a move puts the installation on a free rooftop; its upgrades stay with the class (they are on the GUNNER class, not on the rooftop)');
  ok(/already an installation/.test(S.move(s, 'S1', B8[2])) && /already stands/.test(S.move(s, 'S1', s.ops.S1)) && S.move(s, 'S1', free[1]) === '' && /No move left/.test(S.move(s, 'H1', free[2])), 'a drop on an occupied rooftop or the same rooftop is refused, and a third move is refused with the reason');
  ok(S.undo(s) && s.ops.S1 === B8[1] && S.movesLeft(s) === 1 && S.undo(s) && s.ops[g] === B8[0] && S.movesLeft(s) === 2, 'undo takes each move back (rooftop, wall and move count)');
  const k = started(5, B8); S.skip(k); ok(S.movesLeft(k) === L.MOVES + L.SKIP_MOVE, 'skipping the pick gives one extra move (' + S.movesLeft(k) + ')');
  S.move(s, g, free[0]); S.pick(s, s.offers[0].id); nextPause(s); ok(s.phase === 'plan' && S.movesLeft(s) === L.MOVES, 'the move allowance returns at the next pause');
  const c = pairRaid(1, PA[0], PA[1], 'GUNNER', 'SAPPER'); S.give(c, 'A', 'FOLLOWUP'); S.give(c, 'D', 'BLAST'); const wasLive = !!S.liveCombos(c).KILLBOX; S.move(c, 'S1', farFrom(PA[0]) === PA[1] ? 35 : farFrom(PA[0])); ok(wasLive && !S.liveCombos(c).KILLBOX, 'moving an installation off the shared street ends a combo (placement matters)'); }

// 6. offers: three per pause, one per operative, seeded and shown before acting; they go to the class
{ const a = started(3, B8), b = started(3, B8), c = started(4, B8), view = s => JSON.stringify([s.offers, s.core]);
  ok(view(a) === view(b) && view(a) !== view(c), 'offers are seeded by the deal: same deal same offers, another deal other offers');
  ok(a.phase === 'plan' && a.offers.length === 3 && new Set(a.offers.map(o => o.op)).size === 3 && a.tick === 0 && /Offers:/.test(a.log.map(e => e.text).join(' ')), 'pause 1 shows 3 offers from 3 different operatives before the player acts');
  ok(a.offers.every(o => S.FAMILIES[o.fam].cls === o.op && o.type === S.CLASS_TYPE[o.op] && S.CARDS[o.card].fam === o.fam && S.CARDS[o.card].rar === o.rar), 'each offer is a family of its operative\'s class, a real card of that family and rarity, and goes to that class');
  ok(a.offers.map(o => o.id).join() === 'O1,O2,O3', 'offers are identified in a fixed order (O1, O2, O3)');
  const rar = { C: 0, U: 0, R: 0 }; for (let sd = 1; sd <= 40; sd++) { const s = started(sd, B8); s.offers.forEach(o => rar[o.rar]++); } ok(rar.C > rar.U && rar.U > 0 && rar.R > 0, 'rarities C / U / R all appear, commons most (' + rar.C + ' / ' + rar.U + ' / ' + rar.R + ' in 40 deals)');
  const d = S.starterDecks(); d.GUNNER = ['AIM']; d.SAPPER = ['BLAST']; d.HACKER = ['MARK', 'MARK', 'MARK']; d.FIXER = ['DRAIN', 'DRAIN', 'DRAIN'];
  let only = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8, d); s.offers.forEach(o => { if (!{ AIM: 1, BLAST: 1, MARK: 1, DRAIN: 1 }[o.fam]) only = false; }); } ok(only, 'offers are drawn from the operatives\' decks (a thinned deck only offers its own families)'); }

// 7. a pick installs on its class for the raid and stacks
{ const s = started(5, B8), o = s.offers[1];
  ok(S.begin(s) !== '' && s.phase === 'plan', 'Run is refused until a pick or a skip is made, with the reason');
  ok(S.pick(s, o.id) === '' && s.decided && s.owned[o.type].length === 1 && s.stack[o.type][0].fam === o.fam && s.stack[o.type][0].str === o.str, 'a pick installs the offer on its class as a lasting upgrade');
  ok(/already chose/.test(S.pick(s, s.offers[0].id)), 'a second pick in the same pause is refused with the reason');
  ok(S.undo(s) && !s.decided && s.owned[o.type].length === 0 && s.stack[o.type].length === 0, 'undo takes the pick back');
  S.pick(s, o.id); nextPause(s); ok(s.phase === 'plan' && s.owned[o.type].some(p => p.card === o.card) && !s.decided && s.offers.length === 3, 'the pick persists into the next pause, which brings 3 new offers');
  const t = started(6, B8); S.give(t, 'A', 'FOLLOWUP'); ok(t.stack.A[0].str === 1, 'a common is strength 1'); S.give(t, 'A', 'RAMPAGE'); ok(t.stack.A.length === 1 && t.stack.A[0].n === 2 && t.stack.A[0].str === 3 && t.stack.A[0].rar === 'U', 'a second pick of the same family on the same class stacks: one effect, strength 1 + 2 = 3');
  S.give(t, 'A', 'BREACH'); ok(t.stack.A[0].str === L.STR_MAX && t.stack.A[0].n === 3, 'strength is the sum up to ' + L.STR_MAX);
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
    const s = pairRaid(1, pa, pb, pc[0], pc[1]); S.forceCore(s, 'LULL'); S.give(s, S.CLASS_TYPE[S.FAMILIES[g[0]].cls], c(g[0]).id); S.give(s, S.CLASS_TYPE[S.FAMILIES[g[1]].cls], c(g[1]).id); if (S.liveCombos(s)[k] && S.comboStatus(s, k).state === 'live') { n++; names.push(S.COMBOS[k]); } });
  ok(n === 6, 'all six combos (' + names.join(', ') + ') go live when their two classes\' signature families sit on touching installations (' + n + '/6)');
  const pinned = withBlast => { const s = pairRaid(1, pa, pb, 'GUNNER', 'SAPPER'); S.give(s, 'A', 'FOLLOWUP'); S.give(s, 'D', withBlast ? 'BLAST' : 'VIRUS'); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); s.units.forEach((u, i) => { if (i) u.out = 1; }); const u = s.units[0], z = S.shared(s, 'G1', 'S1')[0];
    u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = S.SEGBY[z].len; u.ct = 'S'; s.blocks[z] = { dmg: 0, max: 99, src: 'X', op: 'S1', opn: 'SAPPER', type: 'D', inst: 'S1' }; S.step(s); return u.stop; };
  const pa1 = pinned(false), pb1 = pinned(true); ok(pa1 > 0 && pb1 >= pa1 * 2, 'the live KILL BOX pins a unit held at a barricade much longer than the plain pin (' + pb1 + ' ticks instead of ' + pa1 + ')'); }

// 9. reroll once per raid
{ const s = started(7, B8), before = JSON.stringify(s.offers);
  ok(S.rerollsLeft(s) === 1 && S.reroll(s) === '' && JSON.stringify(s.offers) !== before && S.rerollsLeft(s) === 0 && s.offers.length === 3, 'the reroll draws 3 new offers');
  ok(/spent/.test(S.reroll(s)), 'a second reroll in the same raid is refused with the reason');
  const t = started(7, B8), t2 = started(7, B8); S.reroll(t); S.reroll(t2); ok(JSON.stringify(t.offers) === JSON.stringify(t2.offers), 'the rerolled offers are seeded too');
  S.pick(s, s.offers[0].id); nextPause(s); ok(s.phase === 'plan' && S.rerollsLeft(s) === 0 && /spent/.test(S.reroll(s)), 'the reroll is once per raid, not once per pause');
  const k = started(7, B8); ok(S.skip(k) === '' && k.decided && k.pickedId === null && k.owned.A.length + k.owned.D.length + k.owned.S.length + k.owned.H.length === 0, 'skipping takes no upgrade'); }

// 10. the corp gains one visible buff per pause, announced a pause ahead, and it stacks
{ L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; L.ROUT_LEFT = -1; let announced = true, quiet = true, varied = new Set(), diff = true;
  for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); s.van.hp = 1e9; for (let p = 0; p < L.SQUAD_AT.length; p++) { const b = S.buffAt(sd, p); if (b === 'LULL') quiet = false; if (p && b === S.buffAt(sd, p - 1)) diff = false; varied.add(S.coreName(b)); if (s.core !== b) announced = false; if (p < L.SQUAD_AT.length - 1) { clear(s); S.resume(s); } } }
  ok(announced && quiet && diff && varied.size >= 4, 'the buff of every pause is known a pause ahead (buffAt), never the quiet wedge, never the same twice in a row, and it varies (' + [...varied].join(' ') + ')');
  const mk = () => { const s = started(8, B8); S.give(s, 'A', 'FOLLOWUP'); S.give(s, 'D', 'VIRUS'); S.give(s, 'S', 'MARK'); S.give(s, 'H', 'DRAIN'); S.pick(s, s.offers[0].id); return s; };
  { const s = mk(); S.forceCore(s, 'REINFORCE'); const n0 = s.units.length; S.begin(s); ok(s.units.length === n0 + L.EXTRA_UNITS && s.corpN.REINFORCE === 1, 'buff REINFORCE: an extra corp unit joins and the buff is counted'); }
  { const pin = arm => { const s = mk(); S.forceCore(s, arm ? 'ARMOR' : 'LULL'); S.begin(s); const id = idsOf(s, 'GUNNER')[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], z = S.mine(s, id)[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'S'; S.step(s); return u.stop; };
    const g0 = L.GUN_PIN; L.GUN_PIN = 5; const a = pin(false), b = pin(true); L.GUN_PIN = g0; ok(a > 0 && b > 0 && b < a, 'buff ARMOR: our effects weaken (pin ' + a + ' ticks -> ' + b + ')'); }
  { const s = mk(); s.van.hp = 1e9; S.forceCore(s, 'ARMOR'); S.begin(s); clear(s); S.resume(s); S.pick(s, s.offers[0].id); S.forceCore(s, 'ARMOR'); S.begin(s); clear(s); S.resume(s); S.pick(s, s.offers[0].id); S.forceCore(s, 'LULL'); S.begin(s);
    ok(s.corpN.ARMOR === 2 && s.armor === true, 'corp buffs stack and persist: ARMOR x2 after two landings, still in force on a later quiet round'); }
  { const s = mk(); s.van.hp = 1e9; S.forceCore(s, 'HACK:A'); const offA = idsOf(s, 'GUNNER'); ok(offA.every(i => s.off[i]) && s.insts.filter(i => s.cls[i] !== 'GUNNER').every(i => !s.off[i]), 'buff HACK GUNNER: every GUNNER installation is offline, the other classes work');
    S.begin(s); ok(s.hackN.A === 1, 'the landed HACK is counted'); clear(s); S.resume(s); S.pick(s, s.offers[0].id); S.forceCore(s, 'LULL'); S.begin(s); const id = offA[0];
    const t0 = s.roundT0; s.tick = t0; const early = !S.acts(s, id); s.tick = t0 + L.HACK_TICKS * s.hackN.A; ok(early && S.acts(s, id), 'an earlier HACK still bites the first ' + (L.HACK_TICKS * s.hackN.A) + ' ticks of a later round, then the class comes back'); }
  { const fw = pairRaid(8, PA[0], PA[1], 'HACKER', 'FIXER'); S.give(fw, 'S', 'HAYWIRE'); S.give(fw, 'H', 'TURRET'); S.forceCore(fw, 'HACK:S'); ok(!!fw.jack.FIREWALL && fw.insts.every(i => !fw.off[i]), 'the FIREWALL combo (HAYWIRE + REWIRE on touching installations) blocks a corp HACK');
    const nf = pairRaid(8, PA[0], PA[1], 'HACKER', 'FIXER'); S.give(nf, 'S', 'HAYWIRE'); S.forceCore(nf, 'HACK:S'); ok(!nf.jack.FIREWALL && nf.insts.some(i => nf.off[i]), 'without it the same HACK takes the class offline'); }
  { const mv = rush => { const s = mk(); S.forceCore(s, rush ? 'RUSH' : 'LULL'); S.begin(s); S.step(s); return s.units[0].prog; }; const a = mv(false), b = mv(true); ok(b > a && Math.abs(b / a - (1 + L.RUSH_STEP)) < 1e-9, 'buff RUSH: corp units move faster (' + a + ' -> ' + b + ' per tick)'); }
  { const nav = sight => { const s = mk(); S.forceCore(s, sight ? 'SIGHT' : 'LULL'); S.begin(s); const r0 = S.route(s, 3, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]); s.blocks[sg] = { dmg: 0, max: 200, src: 'DELAY', op: 'S1', opn: 'SAPPER', type: 'D', hidden: true }; return { r0: r0.join(), r1: S.route(s, 3, 'PATROL', 45).join(), sight: s.sight }; };
    const a = nav(false), b = nav(true); ok(a.sight === false && b.sight === true && a.r1 === a.r0 && b.r1 !== b.r0, 'buff SIGHT: a hidden barricade is invisible to the corp nav until SIGHT has landed'); }
  { const s = S.newRaid(2); [7, 8, 13, 20, 26, 5, 35, 3].forEach((b, i) => S.place(s, b, CYC[i % 4])); S.startRaid(s); S.forceCore(s, 'EMP');
    const dense = S.densest2x2(s).slice().sort().join(), want = ['G1', 'S1', 'H1'].sort().join(); ok(dense === want && s.insts.every(i => !!s.off[i] === (want.split(',').indexOf(i) >= 0)), 'buff EMP knocks out the densest 2x2 cluster (' + dense + ') and nothing else'); } }

// 11. entries change per pause and are shown a pause ahead
{ L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; L.ROUT_LEFT = -1; let diff = true, two = true, ahead = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); s.van.hp = 1e9; for (let p = 0; p < L.SQUAD_AT.length; p++) { const e = S.entriesAt(sd, p); if (e.length !== L.ENTRIES_PER) two = false; if (p > 0 && e.join() === S.entriesAt(sd, p - 1).join()) diff = false; if (JSON.stringify(s.entries) !== JSON.stringify(e)) ahead = false; if (p < L.SQUAD_AT.length - 1) { clear(s); S.resume(s); } } }
  ok(two && diff && ahead, 'corp entries are ' + L.ENTRIES_PER + ' nodes per pause, a different pair each pause, and the squad appears exactly at the entries that were telegraphed');
  resetL(); ok(L.SQUAD_N[0] <= 3 && L.SQUAD_N[1] <= 4 && S.squadTypes(0).length === L.SQUAD_N[0], 'gentler corp: the first squads are small (' + L.SQUAD_N.join(' ') + ' units)'); }

// 12. a barricade reroutes a unit
{ const s = S.newRaid(11); S.place(s, 7, 'GUNNER'); const e = S.entriesAt(11, 0)[0], r0 = S.route(s, e, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]);
  s.blocks[sg] = { dmg: 0, max: 200, src: 'VIRUS', op: 'S1', opn: 'SAPPER', type: 'D' }; const r1 = S.route(s, e, 'PATROL', 45);
  ok(r1 && r0.join() !== r1.join() && S.segBetween(r1[0], r1[1]) !== sg, 'a barricade on the first street of the shortest path reroutes the unit the long way (' + r0.length + ' -> ' + r1.length + ' nodes)'); }

// 13. each of the three win paths can end a raid; a raid with none ends at the first arrival
{ const base = () => { resetL(); L.SCRUB_N = 1000; L.UPLINK_HP = 100000; L.ROUT_LEFT = -1; };
  base(); { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'arrive' && !s.result.win && s.result.lost >= 7 && s.result.lost <= 10 && /reaches the site/.test(s.log[s.log.length - 1].text), 'with all three paths out of reach the first corp arrival ends the raid and costs the unscrubbed evidence (lost ' + s.result.lost + ')'); }
  base(); L.SCRUB_N = 1; { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'hold' && s.result.win && s.result.lost === 0, 'HOLD: the scrub finishes before the first arrival (tick ' + s.result.tick + ')'); }
  base(); { const s = started(9, B8); S.pick(s, s.offers[0].id); S.begin(s); L.ROUT_LEFT = 0.95; s.units.forEach(u => { u.will = 0.5; }); s.units[0].stop = 5; s.units[0].stopBy = 'G1'; S.step(s); ok(s.phase === 'done' && s.result.kind === 'rout' && s.result.win && s.result.lost === 0, 'ROUT: stall drains unit will until the corp will meter falls to its line, and the squads pull back'); }
  base(); { const s = S.newRaid(9); const vb = S.SEGBLOCKS[s.van.seg][0], rest = ['GUNNER', 'SAPPER', 'SAPPER', 'HACKER', 'HACKER', 'FIXER', 'FIXER']; S.place(s, vb, 'GUNNER'); B8.filter(b => b !== vb).slice(0, 7).forEach((b, i) => S.place(s, b, rest[i])); S.startRaid(s); S.forceCore(s, 'LULL'); s.van.hp = 1; S.skip(s); S.begin(s); S.step(s);
    ok(s.phase === 'done' && s.result.kind === 'uplink' && s.result.win && /command van/.test(s.log[s.log.length - 1].text), 'BURN THE UPLINK: installations whose zone touches the van destroy it (even with no upgrade) and the raid is called off'); }
  resetL(); }

// 14. five pauses play out; replay: same script, same raid; a different deal differs
{ L.SCRUB_N = 1e6; L.FIX_SCRUB = 0; L.ROUT_LEFT = -1; const s = started(12, B8); s.van.hp = 1e9; let pauses = 1; while (s.phase !== 'done') { clear(s); S.resume(s); if (s.phase === 'plan') pauses++; } resetL(); ok(pauses === 5 && s.spins.length === 5, 'a raid with the corp held off sees all 5 pauses and 5 sets of offers (' + pauses + ')'); }
const SCRIPT = { setup: B8.map((b, i) => [b, CYC[i % 4]]), pauses: [{ pick: 1 }, { reroll: true, pick: 0, moves: [['G1', 20]] }, { skip: true, moves: [['S1', 2], ['H1', 33]] }, { pick: 2 }, {}] };
{ const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT), c = S.playScript(4, SCRIPT);
  ok(digest(a) === digest(b), 'the scripted raid (picks, a reroll, a skip, moves) replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' effects)');
  ok(digest(a) !== digest(c), 'a different deal gives a different raid'); }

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
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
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
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.briefing(run('raid.seed')).squads.every(q => els.brief.innerHTML.indexOf('Squad ' + q.squad + ' ') >= 0) && /GUNNER<\/b> x2 on HEAL units, x0.5 on DEFEND/.test(els.brief.innerHTML), 'the start screen shows the corp briefing (unit types per squad) and each class\'s counter (x2 and x0.5 unit types)');
    ok(/FIRST ENTRY/.test(bd) && /NEXT PAUSE/.test(bd) && /FIRST BUFF/.test(els.tray.innerHTML) && /NEXT PAUSE/.test(els.tray.innerHTML), 'the map marks this pause\'s corp entries and the next pause\'s one pause ahead; the tray announces the corp buffs the same way');
    const routes0 = (bd.match(/class="route"/g) || []).length; ok(routes0 >= 3 && /font-weight="800"[^>]*>1<\/text>/.test(bd) && /font-weight="800"[^>]*>2<\/text>/.test(bd), 'at setup the corp routes are drawn as numbered grease-pencil lines (' + routes0 + ' lines, squads 1 and 2)');
    run("pickType('SAPPER'); blockClick(7)"); ok(run('raid.ops.S1') === 7 && run('raid.itype.S1') === 'D' && /Placed a SAPPER/.test(run('msg')) && run('selInst') === 'S1', 'setup: pick a class, click a rooftop: the installation stands there (a SAPPER is selected to aim)');
    ok(/Aim S1/.test(els.insts.innerHTML), 'the aim chips of the selected SAPPER are listed'); const rk = els.board.innerHTML; const zone0 = run('GA.mine(raid, "S1").filter(function (x) { return GA.wallsOf(raid, "S1").indexOf(x) < 0 && !raid.blocks[x]; })[0]'); run("segClick('" + zone0 + "')"); ok(/barricade is aimed/.test(run('msg')) && run('GA.wallsOf(raid, "S1")[0]') === zone0 && els.board.innerHTML !== rk, 'click a street of its zone: the barricade is aimed there and the map redraws');
    run("segClick('" + run('GA.SEGS.filter(function (x) { return GA.mine(raid, "S1").indexOf(x.id) < 0; })[0].id') + "')"); ok(run('msgBad') === true && /streets around/.test(run('msg')), 'a street outside the zone is refused with the reason');
    run('startClick()'); ok(run('raid.phase') === 'setup' && /more installation/.test(run('msg')), 'Start is refused until all are placed, with the reason');
    run('undoPlay()'); ok(run('raid.wallTarget.S1') !== zone0, 'Undo takes the aim back');
    run('newGame()'); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(run('raid.phase') === 'plan' && /pickOffer\('O1'\)/.test(els.offers.innerHTML), 'all 8 placed: Start shows the three offers');
    const of = els.offers.innerHTML;
    ok((of.match(/class="offer/g) || []).length === 3 && /pickOffer\('O2'\)/.test(of) && /pickOffer\('O3'\)/.test(of) && S.OPR.filter(o => of.indexOf(o) >= 0).length >= 3 && /goes to/.test(of) && /strength \d/.test(of) && /(COMMON|UNCOMMON|RARE)/.test(of), 'three offer cards: family, rarity, strength, the operative and the class each goes to');
    ok(!/reel|nudge|hold/i.test(els.offerbtns.innerHTML + of), 'no reels, holds or nudges anywhere');
    const bld = els.build.innerHTML; ok((bld.match(/class="tc/g) || []).length === 4 && S.OPR.every(c => bld.indexOf(c) >= 0) && /PIN:/.test(bld) && /WALL:/.test(bld) && Object.keys(S.COMBOS).every(k => bld.indexOf(S.COMBOS[k]) >= 0) && /needs /.test(bld), 'the build panel shows the four classes with their fixed jobs and upgrades and all six combos (live, one piece away or needed)');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|you lose|would lose|evidence lost|lost \d|if you run|preview|projected|forecast|will arrive/i.test(planText), 'during planning the page text has no ETA, no projection and no preview');
    run('goRun()'); ok(run('raid.phase') === 'plan' && /Pick one/.test(run('msg')) && run('msgBad') === true, 'Run before a pick is refused on the page with the reason');
    run('pickOffer(\'O1\')'); const o1 = run('raid.offers[0]'); ok(run('raid.decided') === true && run('raid.owned.' + o1.type + '.length') === 1 && /installed on/.test(run('msg')) && /TAKEN/.test(els.offers.innerHTML), 'click an offer: it installs on its class, the card is marked TAKEN');
    run("pickOffer('O2')"); ok(/already chose/.test(run('msg')) && run('msgBad') === true, 'a second pick is refused on the page with the reason');
    run('undoPlay()'); ok(run('raid.decided') === false, 'Undo takes the pick back'); run('rerollClick()'); ok(run('raid.rerolls') === 1, 'the reroll button draws new offers'); run('rerollClick()'); ok(/spent/.test(run('msg')) && run('msgBad') === true, 'a second reroll is refused with the reason');
    run('skipClick()'); ok(run('raid.decided') === true && run('GA.movesLeft(raid)') === 3, 'the skip button gives up the pick for an extra move'); run('undoPlay()');
    run('tipBlock(3)'); const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && els.zg3.style.display === 'block' && timers >= 1, 'hover only shows a pre-drawn zone outline through a debounce timer, never rebuilding the board'); run('tipBlock(4)'); ok(els.zg3.style.display === 'none' && els.zg4.style.display === 'block', 'the hover outline follows the rooftop');
    { const uid = run('raid.units[0].id'), b0 = els.board.innerHTML; run('tipUnit(' + uid + ')'); ok(els.board.innerHTML === b0 && /Beaten x2 by \w+; resists \w+ \(x0.5\)/.test(els.tip.textContent), 'hovering a unit shows its type, what beats it (x2) and what it resists (x0.5) without rebuilding the board');
      const gi = run('raid.insts.filter(function (i) { return raid.ops[i] !== null; })[0]'), gb = run('raid.ops.' + gi); run('raid.units[0].seg = GA.mine(raid, "' + gi + '")[0]; raid.units[0].node = GA.SEGBY[raid.units[0].seg].a; raid.units[0].to = GA.SEGBY[raid.units[0].seg].b'); run('tipBlock(' + gb + ')'); const g0 = els['ug' + uid].style; ok(els.board.innerHTML === b0 && (g0.display === 'none' || g0.display === 'block'), 'hovering an installation only toggles the pre-drawn glow rings of units in its zone (gold if it beats them, grey if they resist)'); }
    const rt0 = (els.board.innerHTML.match(/<polyline class="route" points="[^"]*"/g) || []).join();
    run('blockClick(7)'); ok(run('selInst') === 'G1' && /picked up/.test(run('msg')), 'plan: click an installation to pick it up'); run('blockClick(20)'); ok(run('raid.ops.G1') === 20 && run('raid.moved') === 1 && /moved to rooftop 20/.test(run('msg')), 'click a free rooftop: it moves there (one move used)');
    run('blockClick(9)'); run('blockClick(2)'); ok(run('raid.ops.S1') === 2 && run('raid.moved') === 2, 'a second move');
    const rt1 = (els.board.innerHTML.match(/<polyline class="route" points="[^"]*"/g) || []).join(); ok(rt0 !== rt1, 'moving installations redraws the routes on the map');
    run('blockClick(14)'); run('blockClick(33)'); ok(run('msgBad') === true && /No move left/.test(run('msg')) && run('raid.ops.H1') === 14, 'a third move is refused with the reason');
    run('undoPlay()'); run('undoPlay()'); ok(run('raid.moved') === 0 && run('raid.ops.S1') === 9 && run('raid.ops.G1') === 7, 'Undo takes the moves back');
    ok(/class="band"[^>]*stroke-width="12" stroke-opacity="0.4"/.test(els.board.innerHTML), 'every installation draws a zone band in its class color'); ok(/CORP VAN/.test(els.board.innerHTML) && /\(\w+ unit\)/.test(els.board.innerHTML), 'the van is on the map and every corp unit carries its type icon');
    ok(/HOLD/.test(els.meters.innerHTML) && /ROUT/.test(els.meters.innerHTML) && /UPLINK/.test(els.meters.innerHTML) && !/ETA/.test(els.meters.innerHTML), 'all three win meters are shown (progress only)');
    run('raid.will = raid.willMax * LV.ROUT_LEFT; drawMeters(); render()'); ok(/class="meter pulse"><b>ROUT/.test(els.meters.innerHTML), 'a meter within 20% of done pulses'); run('raid.will = raid.willMax; render()');
    ok(Object.keys(S.COMBOS).every(k => els.legend.innerHTML.indexOf(S.COMBOS[k]) >= 0) && /Corp buffs/.test(els.tray.innerHTML), 'the six-combo legend and the corp buff tray are on the page');
    keyHandlers.forEach(f => f({ key: '2', preventDefault() {} })); ok(run('raid.decided') === true && run('raid.pickedId') === 'O2', 'the number keys pick an offer');
    ok((els.board.innerHTML.match(/class="mpip"/g) || []).length === 8 * 5 && /class="pip on"/.test(els.build.innerHTML), 'map icons and the build panel show the stack pips');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    ok(/BUILD going into the run/.test(els.log.innerHTML) && /CORP BUFF lands/.test(els.log.innerHTML) && /PICK /.test(els.log.innerHTML), 'at Run the log says what was picked, the build, and what the corp gained');
    run('pickOffer(\'O1\')'); ok(/Picks are for the pause/.test(run('msg')), 'picks are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2 && run('raid.owned.A.length + raid.owned.D.length + raid.owned.S.length + raid.owned.H.length') === 1, 'it runs to the next pause, with the earlier pick kept and three new offers');
    run('skipRun()'); ok(/Pick one of the offers/.test(run('msg')), 'skipping ahead without a pick is refused with the reason');
    ok(/buff/.test(els.tray.innerHTML) && run('Object.keys(raid.corpN).length') >= 1, 'the corp buff tray shows what the corp has landed so far');
    let lit = false, hitDrawn = false, hitX2 = false; run("pickOffer('O1')"); run('goRun()'); for (let k = 0; k < 60 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/class="hit"/.test(els.board.innerHTML) && /-[\d.]+ will<\/text>/.test(els.board.innerHTML)) hitDrawn = true; if (/>x2<\/text>/.test(els.board.innerHTML)) hitX2 = true; if (/PIN|JACK|MEND|SPOOF|F-UP|HOT|AIM|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|COMBO/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the carried effect');
    ok(hitDrawn, 'during playback every hit is drawn: a line from the installation to the unit and a floating "-N will"' + (hitX2 ? ' (a gold x2 seen)' : ''));
    const bd2 = els.board.innerHTML; ok(/class="will"/.test(bd2) && /weak to /.test(bd2) && /<title>\w+ #\d+ \(\w+ unit\), will \d+\/\d+; beaten x2 by \w+/.test(bd2) && /class="wallbar"/.test(bd2), 'unit tokens carry a will ring, a weak-to pip and a tooltip; barricades carry a hit point bar');
    for (let k = 0; k < 12 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan' && !run('raid.decided')) run("pickOffer('O1')"); if (run('raid.phase') === 'plan' && !run('raid.decided')) run('skipClick()'); run('skipRun()'); } ok(run('raid.phase') === 'done' && els.banner.textContent.length > 10 && els.log.innerHTML.length > 200 && /drained \d+ will/.test(els.recap.innerHTML) && /broke \d+ unit/.test(els.recap.innerHTML) && run('raid.recaps.length') >= 1, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(els.moment.className === 'win' || els.moment.className === 'lose', 'the end of the raid shows a big moment banner (' + els.moment.className + ': ' + els.moment.innerHTML.replace(/<[^>]*>/g, ' ').slice(0, 60) + ')');
    ['hold', 'rout', 'uplink'].forEach(k => { run("raid.result = { kind: '" + k + "', win: true, tick: 7, lost: 0 }; raid.phase = 'done'; drawMoment()"); ok(els.moment.className === 'win' && els.moment.innerHTML.indexOf(S.WIN_KINDS[k] + '!') === 0, 'win path ' + k + ' ends the raid with the banner "' + S.WIN_KINDS[k] + '!"'); });
    run("raid.result = { kind: 'arrive', win: false, tick: 9, lost: 4 }; drawMoment()"); ok(els.moment.className === 'lose' && /CORP REACHED/.test(els.moment.innerHTML), 'a lost raid shows its own banner');
    run('render()'); ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML) && /Corp briefing/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal, the briefing and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run('draft.offers.GUNNER[0]'); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card changes the deck the offers are drawn from');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 5, 'removing a card thins the deck'); run("takeCard('HACKER','" + run('draft.offers.HACKER[0]') + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'setup' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted decks');
    clickAll(); B8.forEach((b, i) => run("pickType('" + CYC[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); clickAll(); run('skipClick()'); run('skipRun()'); run("pickOffer('O1')"); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 15, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}
resetL();
if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
