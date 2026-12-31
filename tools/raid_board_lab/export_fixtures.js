// Plays raids of the browser build with its own rules and writes what a raid board has to draw, frame by frame.
//   node tools/raid_board_lab/export_fixtures.js <folder with the browser build's .js files> <output folder> [raids | turn | dark | orders | wall | cut | drop | found | burned | spoils | stay | hand | late | extras | works | book
//   | fell | held | hq0 | hqfalls | moved | two | jamheld | gatecrowd | gateplan | gatebreak | full | grid | world | backfire | boomerang | busy | crush | good | marketday | mutiny | panic | spill
//   | stampede | wipeout | site_freight | site_harbor | site_market
//   | card_spike | card_ghost | card_overclock | card_rewire | card_kill]
//   world: world_1.json, the districts of one campaign. id = the rules' number, blocks = indices into city.json's blocks, takes = what of the boss a won tier 3 site switches off, tier 0 = no netrun there.
// Output: city.json (streets, blocks, buildings, river: the same for every raid) and one raid_*.json per raid.
// The frames follow RaidBoardModel (scripts/ui/raid_board/raid_board_model.gd). The GDScript core has to fill the
// same fields later, so these files are also its first golden record.
// Fields of the endings, all read from the rules' own state (none is worked out here):
//   result (frames of a raid that is over, and the spoils frames after it), beside the old ones: what closeRaid does,
//   run on a copy of the campaign:
//     hq {before, cost, back, after}; lost_upgrade: the id of the upgrade lost, or '';
//     places [{name, taken, burned, fell_step}], in the order of `places`: taken = not held after; burned = its ground is
//     nobody's after the raid (false: the corp's), which says nothing of how much was found; fell_step only in the
//     last raid (the rules keep no step elsewhere); holds: true when the HQ was a target (last raid) and still stands;
//     people [{who, gone}]: the crew who are no longer there: gone = true when taken, false when they stayed behind.
//   keep[].piece, built.piece: what made the play: JAM, FOAM, ORDERS, FIRE, DARK, YARD (any dropped container: the
//     rules' BOX), BLOCK (their WALL), GATE, BRIDGE.
// Fields of the moments in the streets (only on frames where there is something to say):
//   thrown [{unit, combo, corner, came, street}]: the truck of BACKFIRE and the bike of WIPEOUT. The rules put them out
//     where they are and hold no landing place: corner = where, came = the corner it drove from, street = the roadblock
//     it was ramming (-1 none).
//   along [{by, us}]: units a runner took along (rules' `along`). boat {took, round}: evidence the HARBOR boat took.
//   by [{act, who?, site?, names?}]: who did what since the last frame: act again (FIXER), moved (GUNNER; outside the
//     last raid the rules do not say whose move it was, `who` is the GUNNER in the crew), boat (HARBOR), stall (MARKET),
//     container (FREIGHT); names: the staffed places of that kind.
//   groups_known (every frame): the groups the player knows of, by the rules' `known`: those on the streets and the next to
//     come; a group stays known when all of it is out.
//   targets[].id (top of the file): the district's number in the rules' world of this campaign (your HQ 0).
//   stalls: the streets where the MARKET has thrown a stall. event (top of the file): the frame the recording is about.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const src = path.resolve(process.argv[2]), out = path.resolve(process.argv[3]);
const ctx = vm.createContext({ console, Date, performance });
vm.runInContext('var self = globalThis, window = globalThis;', ctx);
['growth', 'raid', 'fw', 'streetgen', 'street', 'joined'].forEach(f => vm.runInContext(fs.readFileSync(path.join(src, f + '.js'), 'utf8') + (f === 'fw' ? '\n;globalThis.FW = FW;' : ''), ctx, { filename: f + '.js' }));
const S = ctx.SlowBurn, J = ctx.Joined(S, ctx.Street(ctx.FW, ctx.StreetGen, ctx.Growth), ctx.Growth), C = S.CITY;

const ONLY = process.argv[4], wants = k => !ONLY || ONLY === k;
const BOARD_PAD = 900; // metres of city round a raid's streets

function city() {
  return {
    build: J.BUILD, kinds: ['street', 'avenue', 'alley', 'bridge', 'overpass', 'tunnel'],
    nodes: [].concat(...C.nodes), streets: C.edges.map(e => [e.a, e.b, ['street', 'avenue', 'alley', 'bridge', 'overpass', 'tunnel'].indexOf(e.kind)].concat(e.via)),
    blocks: S.LOTS.map(l => [].concat(...l.pts)), buildings: C.buildings, river: C.river, decks: C.decks,
  };
}

let mineOf = []; // the districts of the raid that is being written, HQ first
let RICH = false; // frames that also say what may be done by hand, and why not: slow, only for the short turns that show it
/** What stands in the streets from earlier raids. */
const works = m => ({ dead: m.edges.filter(e => e.kind === 'dead').map(e => e.i), rubble: [...m.slow], oneway: [...m.one].map(([e, from]) => [e, from]), grid: [...m.jam], steel: m.leaves });
/** Why a piece may not go there, as the sign the board shows for it. */
const signOf = no => /here\.$/.test(no) && !/GATE|closed/.test(no) ? 'taken' : /closed|for good|container/.test(no) ? 'closed' : /GATE/.test(no) ? 'taken' : /Corp ground/.test(no) ? 'corp' : /No more in the DMZ/.test(no) ? 'full' : /itself/.test(no) ? 'site' : /seals|no way/.test(no) ? 'seal' : 'near';
const refused = (l, why) => { const o = {}; l.forEach(i => { const no = why(i); if (no) o[i] = signOf(no); }); return o; };
/** What may be done by hand now. moves: [roadblock, the streets it may be driven to]. */
function hand(s, m) {
  const on = s.phase === 'plan' || s.phase === 'run', E = m.edges.map(e => e.i), N = m.nodes.map(n => n.i);
  const moves = s.phase === 'run' ? s.blocks.filter(e => !S.noMove(s, e)).map(e => [e, E.filter(to => S.apart(s, e, to) <= S.driveFar(s, e) && !S.drive(S.copy(s), e, to))]).filter(q => q[1].length) : [];
  return { no_streets: on ? refused(E, e => S.noNewBlock(s, e)) : {}, no_corners: on ? refused(N, n => S.trapsAt(s, n).length ? 'A trap is here.' : S.noTrap(s, n, 'FOAM')) : {}, moves, placed: on ? { roadblocks: s.placed.blocks.slice(), traps: s.placed.traps.map(t => t.n) } : { roadblocks: [], traps: [] } };
}
const ends = new WeakMap();
/** The rules' names of pieces that the board calls otherwise. */
const PIECE = { BOX: 'YARD', WALL: 'BLOCK' };
/** What the raid that is over leaves, by the rules' closeRaid on a copy of the campaign. */
function ending(s) {
  if (ends.has(s)) return ends.get(s);
  const c = JSON.parse(JSON.stringify(Object.assign({}, camp, { s: null }))); c.s = s; c.phase = 'raid';
  const no = S.closeRaid(c); if (no) throw new Error('closeRaid: ' + no); const r = c.results[c.results.length - 1], home = S.G.worldOf(c.seed).home;
  const o = {
    hq: { before: s.hq, cost: r.cost, back: r.back, after: c.hq }, lost_upgrade: r.took || '',
    places: s.places.map(p => { const g = s.goals && s.goals.find(q => q.d === p.d); return { name: S.siteName(s.world, p.d), taken: p.d === home ? c.hq <= 0 : !c.held.includes(p.d), burned: c.open.includes(p.d), fell_step: g && g.fell ? g.fell : null }; }),
    holds: !!s.goals && c.hq > 0,
    people: camp.crew.filter(q => !c.crew.some(x => x.sign === q.sign)).map(q => ({ who: q.sign, gone: !s.left.some(x => x.sign === q.sign) })),
  };
  ends.set(s, o); return o;
}
const before = new WeakMap();
/** Who did what since the last frame of this raid, from what the rules noted. */
function doers(s, ev) {
  const now = { mended: (s.mended || []).length, gunned: (s.gunned || []).length, rearmed: !!s.rearmed, moved: s.moved || 0, thrown: (s.thrown || []).length, yard: s.yard || 0, shut: s.shut.length }, was = before.get(s), l = [];
  before.set(s, now);
  const cls = k => s.crew.find(q => q.kind === k), site = (act, k) => ({ act, site: k, names: s.places.filter(p => p.kind === k && S.staffed(s, p.d)).map(p => S.siteName(s.world, p.d)) });
  if ((ev || []).some(e => e.type === 'boat')) l.push(site('boat', 'HARBOR'));
  if (!was) return l;
  if (now.mended > was.mended) l.push({ act: 'again', who: s.mended[now.mended - 1] }); else if (now.rearmed && !was.rearmed && cls('FIXER')) l.push({ act: 'again', who: cls('FIXER').sign });
  if (now.gunned > was.gunned) l.push({ act: 'moved', who: s.gunned[now.gunned - 1] }); else if (now.moved > was.moved && !s.goals && cls('GUNNER')) l.push({ act: 'moved', who: cls('GUNNER').sign });
  if (now.thrown > was.thrown) l.push(site('stall', 'MARKET'));
  if (now.yard < was.yard && now.shut > was.shut) l.push(site('container', 'FREIGHT'));
  return l;
}
/** The question when they stand at a site: who may stay, what it burns, and whether they are lost in any case. */
function ask(s, m) {
  if (s.phase !== 'stay') return {}; const a = S.asked(s), end = s.goals ? s.goals.length : 0;
  return a ? { who: a.who, target: a.i, burns: a.burns, lost_anyway: false } : { who: s.who, target: end, burns: Math.min(s.ev, S.stayBurns(s)), lost_anyway: !!S.choice(s).leave.gone };
}

/** What else is in hand: DOUBLE UP and TRIPWIRES (left, and the traps they may go on), a container of the FREIGHT YARD (its streets, and which roadblock has to go for one that would leave no way), REROUTE (each trap and where it may go), traps the FIXER can set again, cards that can still be burned, steps that burn double, traps the RADIO MAST still gives for the DMZ (a trap laid with one is `free`). */
function extras(s, m) {
  const on = s.phase === 'plan' || s.phase === 'run', run = s.phase === 'run', E = m.edges.map(e => e.i), N = m.nodes.map(n => n.i), may = f => s.traps.filter(t => { const c = S.copy(s); c.ghost = true; return !f(c, t.n); }).map(t => t.n), opens = e => S.inYard(s, e) ? S.openers(s, e) : [];
  const yard = run && s.yard > 0 ? E.filter(e => !S.why(s, { yard: e }) || opens(e).length) : [], again = run && S.canAgain(s) ? S.sprungAt(s) : [];
  return {
    double: { left: on ? s.twin || 0 : 0, corners: on && s.twin > 0 ? may(S.twin) : [] }, wire: { left: on ? s.wires || 0 : 0, corners: on && s.wires > 0 ? may(S.wire) : [] },
    yard: { left: s.yard || 0, streets: yard, instead: yard.filter(e => S.why(s, { yard: e })).map(e => [e, opens(e)]) },
    reroute: { left: s.rewire || 0, from: run && s.rewire > 0 ? s.traps.filter(t => !t.cool).map(t => [t.n, N.filter(n => { const c = S.copy(s); c.ghost = true; return !S.rewire(c, t.n, n); })]).filter(q => q[1].length) : [] },
    again: again.map(n => [n, (s.traps.find(t => t.n === n) || s.fired.filter(t => t.n === n).slice(-1)[0]).kind]), cards: run && !s.sacrificed ? s.cards.slice() : [], fast: s.fast || 0, radio: { left: on ? s.radio || 0 : 0 },
  };
}

const carriedIn = l => S.distinct(l).map(k => ({ id: k, rank: S.rankIn(l, k) }));
/** The named combos the campaign has seen before this raid. */
const known = () => [...new Set((camp && camp.combos || []).map(q => q.kind).filter(S.isNamed))];
/** The words and pieces of the twelve combos, the upgrades, the units, the classes and the sites (RaidBoardBook). */
function book() {
  const other = { CRUSH: 'STUCK', GOOD: 'TRUCK', BACKFIRE: 'TRUCK', WIPEOUT: 'BIKE', STAMPEDE: 'WALL', BUSY: 'SCOUT', MUTINY: 'COMMANDER', SPILL: 'BIKE', PANIC: 'DARK', BOOMERANG: 'JAM', MARKETDAY: 'STALL', WILDFIRE: 'FOAM' }, first = { BUSY: 'ANY' };
  return {
    build: J.BUILD, most: S.LEVERS.MAX_PICKS, ranks: S.LEVERS.RANKS,
    combos: S.NAMED.map(k => ({ id: k, name: S.COMBO[k].name, pieces: [first[k] || S.COMBO[k].on[0], other[k]], how: S.TWELVE[k], says: [0, 1, 2, 3].map(n => S.comboLine(k, n)), upgrade: S.COMBO[k].fam })),
    upgrades: S.POWERS.map(k => ({ id: k, name: S.POWER[k].name, cls: S.POWER[k].cls || '', says: [1, 2, 3].map(n => S.POWER[k].say(n)), cards: [1, 2, 3].map(n => n > 1 ? S.POWER[k].more(n) + '.' : S.POWER[k].say(1)) })),
    units: Object.keys(S.UNIT).map(k => ({ id: k, name: S.UNIT[k].name, says: S.UNIT[k].say })), classes: S.CLASSES.map(k => ({ id: k, name: S.CLASS[k].name, brings: S.CLASS[k].brings, roadblocks: S.CLASS[k].blocks, says: S.CLASS[k].hold() })),
    sites: S.SITES.map(k => ({ id: k, name: S.SITE[k].name, says: S.SITE[k].say(1) })), works: S.WORKS.map(k => ({ id: k, name: S.WORK[k].name, says: S.WORK[k].say() })), cards: Object.keys(S.CARDS).map(k => ({ id: k, name: S.CARDS[k].name, says: S.CARDS[k].say().replace(/^./, c => c.toUpperCase()) + '.' })),
  };
}

function board(s, name) {
  const m = S.mapOf(s), w = S.G.worldOf(s.world), g = S.G.groundOf(w, s.streets.held || [], s.streets.open || []), site = w.districts[s.places[0].d];
  const xs = m.nodes.map(n => n.x), ys = m.nodes.map(n => n.y), mine = [w.home].concat(s.streets.held || []);
  mineOf = mine; const start = m.nodes[m.entry], house = w.districts.find(d => C.nodes[d.site][0] === start.x && C.nodes[d.site][1] === start.y);
  return {
    name, build: J.BUILD, seed: s.seed, raid: s.raid, hard: s.hard, last: !!s.goals, pad: BOARD_PAD,
    box: [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)], blocks: Array.from(g.lots),
    corners: m.nodes.map(n => [n.x, n.y, m.zone[n.i], n.tunnel >= 0 ? 1 : 0]), streets: m.edges.map(e => ({ a: e.a, b: e.b, kind: e.kind, city: e.city, zone: m.lane[e.i] })),
    entry: m.entry, joins: m.joins, start: house ? S.siteName(s.world, house.i) : '',
    targets: s.goals ? s.goals.map(q => ({ corner: q.n, kind: q.kind, name: S.siteName(s.world, q.d), id: q.d })).concat({ corner: m.exit, kind: 'HQ', name: 'HQ', id: w.home }) : [{ corner: m.exit, kind: site.kind, name: S.siteName(s.world, site.i), id: site.i }],
    sites: mine.map(d => ({ x: C.nodes[w.districts[d].site][0], y: C.nodes[w.districts[d].site][1], kind: d === w.home ? 'HQ' : w.districts[d].kind, name: S.siteName(s.world, d) })), places: s.places.map(p => ({ site: mine.indexOf(p.d), must: !!p.must })),
    works: works(m),
    crew: s.crew.map(q => ({ sign: q.sign, cls: q.kind })), features: m.features.map(f => ({ type: f.type, street: f.edges[0] })), steel: [...m.steel],
    evidence: s.start, bands: S.bandsOf(s),
    carried: carriedIn(s.power), known: known(), trap_words: Object.fromEntries(S.KINDS.map(k => [k, S.trapSay(s, k)])),
  };
}

const areas = l => l.filter(z => z.len === undefined || z.len > 0).map(z => ({ at: z.n, area: z.area, left: z.len === undefined ? 0 : z.len }));
/** The corners a unit that was sent back still walks, nearest first. */
const wayBack = u => { const l = []; for (let t = u.trail && u.trail.p; t && l.length < u.back; t = t.p) l.push(t.n); return l; };
function frame(s, ev, did) {
  const m = S.mapOf(s), shut = o => Object.keys(o).filter(k => o[k] > 0).map(k => [+k, o[k]]), lead = S.front(s), P = S.live(s);
  const rush = u => s.phase === 'done' && s.safe && !u.out && u.n >= 0; // all burned: they still run on to the site
  const where = u => ({
    id: u.id, kind: u.kind, group: u.from, corner: rush(u) ? m.exit : u.n, came: u.trail && u.trail.p ? u.trail.p.n : -1, wait: u.n < 0 ? (u.from > s.round ? -1 : u.wait) : 0, out: !!u.out, hold: u.hold, by: u.by || '', back: u.back || 0,
    ...(u.back > 0 ? { way_back: wayBack(u) } : {}), ...(rush(u) ? { way_in: S.route(s, u).slice(1) } : {}),
    slow: u.goo || 0, smash: u.smash ? u.smash.e : -1, ...(u.smash ? { smash_left: u.smash.left } : {}), ...(u.jam > 0 ? { stuck: u.jam } : {}), ...(u.cut ? { cut: u.cut } : {}), dark: u.n >= 0 && s.dark.some(z => z.area.includes(u.n)), cuts: !!u.cut, next: (() => { if (u.out || u.n < 0) return -1; const r = S.route(s, u); return r.length > 1 ? r[1] : -1; })(),
  });
  const heads = [lead].concat(s.goals ? [1, 2].map(g => P.find(u => u.from === g && u.n >= 0)) : []).filter((u, i, l) => u && l.indexOf(u) === i);
  const did9 = doers(s, ev), along = (ev || []).filter(e => e.type === 'along').map(e => ({ by: e.u, us: e.us.slice() })), boat = (ev || []).find(e => e.type === 'boat');
  const thrown = [].concat(...(ev || []).filter(e => e.type === 'combo' && (e.combo.kind === 'BACKFIRE' || e.combo.kind === 'WIPEOUT')).map(e => e.combo.us.map(i => { const u = s.units[i]; return { unit: i, combo: e.combo.kind, corner: u.n, came: u.trail && u.trail.p ? u.trail.p.n : -1, street: u.smash ? u.smash.e : -1 }; })));
  return {
    ...(did9.length ? { by: did9 } : {}), ...(along.length ? { along } : {}), ...(boat ? { boat: { took: boat.by, round: s.round } } : {}), ...(thrown.length ? { thrown } : {}), ...((s.thrown || []).length ? { stalls: s.thrown.slice() } : {}),
    groups_known: [...new Set(S.known(Object.assign({}, s, { units: s.units.map(u => Object.assign({}, u, { out: false })) })).map(u => u.from))].sort(),
    phase: s.phase, round: s.round, step: s.steps, evidence: s.ev, stock: { roadblocks: S.blocksLeft(s), traps: Object.assign({}, s.kit) }, routes: heads.map(u => S.route(s, u)),
    units: s.units.map(where), roadblocks: s.blocks.slice(), traps: s.traps.map(t => ({ corner: t.n, kind: t.kind, wired: !!t.wired, cool: t.cool || 0, twin: !!t.twin, found: !!t.found, ...(t.free ? { free: true } : {}) })), used: s.used.slice(), wrecks: s.wrecks.slice(), containers: s.shut.slice(),
    closed_corners: shut(s.closedN), closed_streets: shut(s.closedE), jams: areas(s.jams.concat(s.doors)), foams: areas(s.foams), fires: areas(s.fires), dark: areas(s.dark).map((z, i) => Object.assign(z, { left: z.left - (s.dark[i].age || 0) })),
    slots: s.phase === 'plan' || RICH && s.phase === 'run' && !S.noHand(s, 'trap') ? m.nodes.filter(n => !s.traps.some(t => t.n === n.i) && !S.noTrap(s, n.i, 'FOAM')).map(n => n.i) : [], open_streets: s.phase === 'plan' || RICH && s.phase === 'run' && !S.noHand(s, 'block') ? m.edges.filter(e => !S.noNewBlock(s, e.i)).map(e => e.i) : [],
    gates: s.gates.map(g => ({ streets: g.es, open: g.open, may: !S.noGate(s, g.es[0]) })), posts: s.crew.filter(q => s.at[q.sign] !== undefined).map(q => [q.sign, mineOf.indexOf(s.at[q.sign])]), ask: ask(s, m),
    reaches: s.phase === 'run' ? S.watch(s).map(w => ({ ...(w.x.trap !== undefined ? { trap: w.x.trap } : w.x.feature !== undefined ? { feature: w.x.feature } : { yard: w.x.yard }), us: w.us })) : [], ...(RICH ? { ...hand(s, m), extras: extras(s, m) } : {}),
    used_up: { roadblock: s.phase === 'run' && !!S.noHand(s, 'block'), trap: s.phase === 'run' && !!S.noHand(s, 'trap') },
    ...((ev || []).some(e => e.type === 'loose') ? { freed: ev.filter(e => e.type === 'loose').map(e => [e.u, e.by]) } : {}), // held units a commander set free, and which one
    fell: s.goals ? s.goals.map(g => g.fell ? 1 : 0) : [], did: did || '', combos: (ev || []).filter(e => e.type === 'combo').map(e => ({ kind: e.combo.kind, word: S.isNamed(e.combo.kind) ? S.COMBO[e.combo.kind].name : '', corner: e.combo.n === undefined ? -1 : e.combo.n, street: e.combo.e === undefined ? -1 : e.combo.e, us: e.combo.us })), result: s.phase === 'done' ? { left: s.ev, share: s.result.cost, back: s.result.back || 0, clean: s.result.clean, late: !!s.result.late, stayed: s.result.stayed, who: s.who || '', gone: !!s.result.gone, ...ending(s) } : {},
  };
}

/** A plain player: roadblocks where they lengthen the way most, traps on the way ahead, each sprung when it reaches the most. */
function play(s, stays, posts) {
  const f = [], shot = (ev, did) => f.push(frame(s, ev, did)); board(s, ''); if (posts) { shot(null, ''); for (const q of s.crew.slice()) { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') { S.post(s, p.d, q.sign); shot(null, 'post'); } } } if (s.phase === 'crew') s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  if (!posts) shot(null, '');
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'stay') { S.stay(s, !!stays); shot(null, 'stay'); continue; }
    if (s.phase === 'plan') {
      for (let k = 0; k < 6; k++) { const b = S.bestStreet(s), e = b && (b.street !== undefined ? b.street : b.e); if (e === undefined || e === null || S.block(s, e)) break; shot(null, 'roadblock'); }
      const u = S.front(s), way = u ? S.route(s, u) : [], kinds = ['FOAM', 'JAM', 'DARK', 'FIRE', 'ORDERS']; let laid = 0;
      for (let i = 3; i < way.length - 1 && laid < 3; i += 2) { const k = kinds.find(q => s.kit[q] > 0 && !s.traps.some(t => t.kind === q)) || kinds.find(q => s.kit[q] > 0); if (k && !S.trap(s, way[i], k)) { laid++; shot(null, 'trap'); } }
      if (S.start(s)) break; shot(null, 'start'); continue;
    }
    const w = S.watch(s).map(q => ({ q, v: S.worthNow(s, q.x).first + q.us.length })).sort((a, b) => b.v - a.v)[0];
    if (w && w.v >= 3) { const had = (s.combo || []).length; if (!S.fire(s, w.q.x).err) { shot((s.combo || []).slice(had).map(c => ({ type: 'combo', combo: c })), w.q.x.trap !== undefined ? 'trap_sprung' : 'feature'); if (s.phase !== 'run') continue; } }
    const ev = S.step(s); shot(ev, 'step');
  }
  return f;
}

fs.mkdirSync(out, { recursive: true });
const write = (n, o) => { fs.writeFileSync(path.join(out, n), JSON.stringify(o)); console.log(n, fs.statSync(path.join(out, n)).size); };
if (wants('raids')) write('city.json', city());
if (wants('book')) write('book.json', book());

/** Raid number `raid` (0 to 3) on the ground and with the crew a campaign has at `jump` (false, 'raid2' or 'last'). */
let dealt = null; // what the raid that is played was given: {seed, opts}
let camp = null; // the campaign of the raid that is played
/** After the raid: which plays may be kept, and where each would go; then the board with the first of them built. */
function picked(s) {
  const f = phase => ({ ...frame(s, null, phase), phase, units: [], routes: [], roadblocks: [], traps: [], reaches: [] }), l = [], c = Object.assign({}, camp, { raid: camp.raid + 1, dealt: camp.dealt || 0 });
  for (let n = s.result.up || 0; n > 0; n--) {
    S.offerPicks(c); if (!c.offer.length) break; const o = { offer: c.offer.map(k => ({ id: k, rank: S.nextRank(c, k), full: S.mustDrop(c, k) })), carried: carriedIn(c.power) }; l.push({ ...f('gain'), ...o });
    const k = c.offer.find(q => S.mustDrop(c, q)) || c.offer[0], drop = S.mustDrop(c, k) ? S.distinct(c.power)[0] : ''; c.power = (drop ? c.power.filter(x => x !== drop) : c.power).concat(k); l.push({ ...f('gained'), ...o, took: { id: k, drop }, carried: carriedIn(c.power) });
  }
  return l;
}
let two = false; // ask for the second work too
function kept(s, c = camp, not = []) {
  if (s.result.leaves === 0) return []; // after the last raid the rules leave no work
  const m = S.mapOf(s), l = []; S.playsOf(s).forEach(q => { if (l.length >= S.LEVERS.PLAYS || not.includes(q.kind) || l.some(x => x.kind === q.kind)) return; let at = null; try { at = S.suggest(c, q); } catch (e) { return; } if (!at) return;
    const o = at.n !== undefined ? { piece: PIECE[q.piece] || q.piece, kind: q.kind, corner: m.nodes.findIndex(n => n.city === at.n), street: -1 } : { piece: PIECE[q.piece] || q.piece, kind: q.kind, corner: -1, street: m.edges.findIndex(e => e.city === at.e) };
    const all = (S.whole(c, at) || {}).all, N = c => m.nodes.findIndex(n => n.city === c), E = c => m.edges.findIndex(e => e.city === c); if (o.corner < 0 && o.street < 0) return; o.at = at;
    o.all = (q.kind === 'RUBBLE' ? m.edges.filter(e => e.a === o.corner || e.b === o.corner).map(e => [e.i, -1]) : q.kind === 'GRID' ? (all || [at.n]).map(c => [N(c), -1]) : q.kind === 'ONEWAY' ? (all || [[at.e, at.from]]).map(x => [E(x[0]), N(x[1])]) : (all || [at.e]).map(c => [E(c), -1])).filter(x => x[0] >= 0 && (q.kind !== 'ONEWAY' || x[1] >= 0)); if (o.all.length) l.push(o); });
  const ats = l.map(o => o.at); l.forEach(o => delete o.at);
  if (!l.length) return []; const f = phase => ({ ...frame(s, null, phase), phase, units: [], routes: [], roadblocks: s.blocks.filter(e => m.steel.has(e)), traps: [], reaches: [] }); const out = [{ ...f('keep'), keep: l }, { ...f('kept'), built: l[0] }];
  // after a hard raid burned clean the rules let two be kept (`leaves`): the second is asked with the first one built
  if (s.result.leaves > 1 && !not.length && two) out.push(...kept(s, Object.assign({}, c, { lasting: c.lasting.concat(S.whole(c, ats[0])) }), [l[0].kind]));
  return out;
}

function setUp(seed, jump, raid, built) {
  const c = J.begin(seed, jump).c, w = S.G.worldOf(c.seed); let base, target = S.G.drawSite(w, c.held, c.seed);
  if (raid === S.LEVERS.RAIDS - 1) {
    for (const q of S.G.lastPairs(w, c.held, c.seed)) { base = S.G.drawLast(w, c.held, c.open, c.seed, q.pair, { lasting: c.lasting, view: q.view }); if (base) break; }
    if (!base) return null; target = base.pair[0];
  }
  if (built) built(c, target, base);
  camp = c;
  dealt = { seed: S.raidSeed(c.seed, raid), opts: JSON.parse(JSON.stringify({ raid, hard: raid > 0, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target, base, crew: c.crew, standing: c.standing, hq: c.hq })) };
  return S.newRaid(dealt.seed, JSON.parse(JSON.stringify(dealt.opts)));
}
// Three points of a campaign: the first raid, a middle raid and the last one (two sites, then the HQ). Of the seeds
// tried, the one whose raid shows the most combos, named ones first, is kept: the board has to be able to show them.
const SEEDS = 12;
if (wants('raids')) [['first', false, 0], ['middle', 'raid2', 1], ['last', 'last', 3]].forEach(([name, jump, raid]) => {
  let best = null;
  for (let seed = 1; seed <= SEEDS; seed++) {
    let s; try { s = setUp(seed, jump, raid); } catch (e) { continue; } /* a seed whose streets let nobody through */ if (!s) continue;
    const frames = play(s), kinds = new Set([].concat(...frames.map(q => q.combos.map(c => c.kind)))), worth = [...kinds].reduce((n, k) => n + (S.isNamed(k) ? 3 : 1), 0);
    if (!best || worth > best.worth) best = { seed, s, frames, kinds, worth };
  }
  const o = board(best.s, name); o.campaign_seed = best.seed; o.frames = best.frames; write('raid_' + name + '.json', o);
  const e = o.frames[o.frames.length - 1]; console.log('  campaign seed', best.seed, '|', o.frames.length, 'frames, ends', e.phase, '| evidence', e.evidence, 'of', o.evidence, '| combos', [...best.kinds].join(' '));
});

/** One whole turn for the mock (raid_turn_mock.gd): FOAM on corner `at` of their way, CAR FIRE on the next, each sprung with units in it. */
function turn(s, at) {
  board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did)), combos = n => (s.combo || []).slice(n).map(c => ({ type: 'combo', combo: c }));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); }); shot(null, '');
  for (let k = 0; k < 2; k++) { const b = S.bestStreet(s), e = b && (b.street !== undefined ? b.street : b.e); if (e === undefined || e === null || S.block(s, e)) break; shot(null, 'roadblock'); }
  const way = S.route(s, S.front(s)); S.trap(s, way[at], 'FOAM'); shot(null, 'trap'); S.trap(s, way[at + 1], 'FIRE'); shot(null, 'trap'); S.start(s); shot(null, 'start');
  const spring = kind => { const t = s.traps.find(q => q.kind === kind), n = (s.combo || []).length; S.fire(s, { trap: t.n }); shot(combos(n), 'trap_sprung'); };
  for (let g = 0, burns = 0; g < 60 && s.phase === 'run' && burns < 5; g++) {
    if (s.traps.length === 2) { const w = S.watch(s).find(q => q.x.trap !== undefined && s.traps.find(t => t.n === q.x.trap).kind === 'FOAM'); if (w && w.us.length >= 2) spring('FOAM'); }
    else if (s.traps.length === 1) spring('FIRE');
    if (!s.traps.length) burns++;
    shot(S.step(s), 'step');
  }
  return f;
}
/** One campaign's whole city: every district with its number in the rules, what its site is, its tier and which blocks are its ground. */
if (wants('world')) {
  const g = J.begin(1, false), c = g.c, w = S.G.worldOf(c.seed), t = g.city;
  write('world_1.json', {
    build: J.BUILD, campaign_seed: 1, world: c.seed, home: w.home, start: w.start, held: c.held, boss: t.boss,
    districts: w.districts.map(d => ({ id: d.i, kind: d.i === w.home ? 'HQ' : d.kind, name: d.i === w.home ? 'HQ' : S.siteName(c.seed, d.i), x: C.nodes[d.site][0], y: C.nodes[d.site][1], corner: d.site, house: d.house, tier: t.tier[d.i] || 0, takes: t.off[d.i] || '', next: d.next, blocks: d.lots })),
  });
}
if (wants('turn')) { const s = setUp(1, false, 0), f = turn(s, 5), o = board(s, 'turn'); o.campaign_seed = 1; o.frames = f; write('raid_turn.json', o); console.log('  combos', [].concat(...f.map(q => q.combos.map(c => c.kind))).join(' ')); }

/** A short turn for the look of two traps: `first` on corner `at` of their way, `then` `gap` corners on; the second springs `wait` steps after the first. Null when `combo` does not come of it. */
function pair(s, first, then, at, gap, wait, combo, most) {
  board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  if (s.phase !== 'plan') return null; const way = S.route(s, S.front(s)); if (!way[at + gap] || S.trap(s, way[at], first) || S.trap(s, way[at + gap], then)) return null; if (S.start(s)) return null; shot(null, 'start');
  let sprung = -1;
  for (let g = 0; g < most && s.phase === 'run'; g++) {
    const t = s.traps.find(q => q.kind === (sprung < 0 ? first : then)), w = t && S.watch(s).find(q => q.x.trap === t.n), n = (s.combo || []).length;
    if (sprung < 0 && w && w.us.length >= 2) { S.fire(s, { trap: t.n }); sprung = g; shot(null, 'trap_sprung'); }
    else if (sprung >= 0 && g === sprung + wait) { if (!w) return null; S.fire(s, { trap: t.n }); const l = (s.combo || []).slice(n); if (!l.some(c => c.kind === combo)) return null; shot(l.map(c => ({ type: 'combo', combo: c })), 'trap_sprung'); for (let k = 0; k < 6; k++) shot(S.step(s), 'step'); return f; }
    shot(S.step(s), 'step');
  }
  return null;
}
/** The frames round the first one of a plain player's raid for which `is` (frame, the one before) holds. */
function round(s, is, before, after) { const f = play(s), i = f.findIndex((q, k) => k && is(q, f[k - 1])); return i < before ? null : f.slice(i - before, i + after); }
/** A truck rams a roadblock open: it is still there afterwards. */
const rammed = (q, p) => q.did === 'step' && p.units.some(u => u.kind === 'TRUCK' && u.smash >= 0 && !u.out && !q.units[u.id].out && !q.roadblocks.includes(u.smash) && !q.containers.includes(u.smash));
const outs = (q, p) => q.units.filter(u => u.out && !p.units[u.id].out);
/** A container comes down on units. */
const crushed = (q, p) => q.did === 'feature' && q.containers.length > p.containers.length && outs(q, p).length > 0;
/** The end of a raid, `is` its result. */
const ended = (s, is, stays) => { const f = play(s, stays), q = f[f.length - 1]; return q.phase === 'done' && is(q.result) ? f.slice(-7).concat(picked(s), kept(s)) : null; };
const kindsNear = l => { const q = l.find(x => x.did === 'trap_sprung' && x.combos.length) || l[Math.min(6, l.length - 1)]; return new Set(q.units.filter(u => u.corner >= 0 && !u.out && (u.hold || u.back || u.smash >= 0)).map(u => u.kind)).size * 10 + q.units.filter(u => u.hold || u.back).length; };
/** Of the campaigns tried, the turn with the most kinds of units in it. */
function pick(name, run) {
  if (!wants(name)) return;
  let best = null, oops = false; const t0 = Date.now();
  for (const [jump, raid] of run.raids || (run.first ? [[false, 0]] : []).concat(run.only ? [] : [['raid2', 1], ['raid2', 2]])) for (let seed = 1; seed <= run.seeds; seed++) for (const how of run.ways) {
    let s, f; try { s = setUp(seed, jump, raid, run.built); f = s && run.go(s, how); } catch (e) { if (!oops) console.log("  skipped:", String(e.stack).slice(0, 300)); oops = true; continue; } if (!f) continue;
    const v = kindsNear(f) + (run.worth ? run.worth(f) : 0); if (!best || v > best.v) best = { v, seed, s, f, how, raid, dealt };
  }
  if (!best) return console.log(name, 'nothing'); const o = board(best.s, name); o.campaign_seed = best.seed; o.frames = best.f; write('raid_' + name + '.json', o);
  if (run.order) { const { lasting, held, open, world, map, ...base } = best.s.streets; write('order_' + name + '.json', { ...best.dealt, opts: { ...best.dealt.opts, base } }); } // for a raid by the game's own rules
  console.log('  seed', best.seed, 'raid', best.raid, 'way', best.how.join(), 'worth', best.v, '|', best.f.map(q => q.did + (q.combos.length ? ':' + q.combos.map(c => c.kind) : '')).join(' '), (Date.now() - t0) + 'ms');
}
const WAYS = []; for (const at of [4, 6]) for (const gap of [-1, 1, 2]) for (const wait of [1, 2]) WAYS.push([at, gap, wait]);
pick('dark', { seeds: 5, ways: WAYS, go: (s, w) => pair(s, 'DARK', 'JAM', w[0], w[1], w[2], 'PINNED', 24) });
pick('orders', { seeds: 5, ways: WAYS, go: (s, w) => pair(s, 'JAM', 'ORDERS', w[0], w[1], w[2], 'STAMPEDE', 24) });
const ONCE = [[0]];
pick('wall', { seeds: 5, ways: ONCE, go: s => round(s, rammed, 6, 4) });
/** A scout has cut a trap in two: it bit once a step, now the trap is gone and nobody sprang it. */
const cutThrough = (q, p) => q.did === 'step' && p.units.some(u => u.cut === 1 && !q.units[u.id].cut && p.traps.some(t => t.corner === u.corner) && !q.traps.some(t => t.corner === u.corner));
pick('cut', { seeds: 6, ways: ONCE, first: true, go: s => round(s, cutThrough, 5, 3) });
pick('drop', { seeds: 8, ways: ONCE, go: s => round(s, crushed, 4, 5), worth: f => outs(f[4], f[3]).length * 100 });
pick('found', { seeds: 5, ways: ONCE, go: s => ended(s, r => !r.clean && !r.stayed) });
pick('stay', { seeds: 12, ways: ONCE, first: true, go: s => ended(s, r => r.stayed, true) });
pick('burned', { seeds: 12, ways: ONCE, first: true, go: s => ended(s, r => r.clean) });
/** The same raid by a crew that carries as many upgrades as it may and has landed combos before: given to it after the raid, so only the panels show it. */
const loaded = (c, s) => { for (let l; S.distinct(c.power).length < S.LEVERS.MAX_PICKS && (l = S.canGet(c).fresh).length;) c.power = c.power.concat(l[c.power.length * 2 % l.length]); c.power = c.power.concat(c.power[0]); s.power = c.power; c.combos = ['SPILL', 'WIPEOUT', 'PANIC', 'MARKETDAY'].map(kind => ({ kind })); };
pick('spoils', { seeds: 7, ways: ONCE, first: true, only: true, go: s => { const f = play(s); if (!f[f.length - 1].result.clean) return null; loaded(camp, s); return f.slice(-7).concat(picked(s), kept(s)); } });

/** Everything a player does by hand, one frame each: crew to their posts, a roadblock, one taken back, traps, then a roadblock driven elsewhere, a held one, a trap sprung. */
function byHand(s) {
  board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did)); shot(null, '');
  for (const q of s.crew.slice()) { if (s.phase !== 'crew') break; const p = s.places.find(x => !S.staffed(s, x.d)); if (p) { S.post(s, p.d, q.sign); shot(null, 'post'); } }
  if (s.phase !== 'plan') return null;
  const best = () => { const b = S.bestStreet(s); return b ? b.e : -1; }, a = best(); if (a < 0 || S.block(s, a)) return null; shot(null, 'roadblock'); S.block(s, a); shot(null, 'taken_back'); S.block(s, a); shot(null, 'roadblock');
  const way = S.route(s, S.front(s)); let laid = 0; for (let i = 4; i < way.length - 1 && laid < 2; i += 2) { const k = ['FOAM', 'JAM', 'FIRE', 'DARK', 'ORDERS'].filter(q => s.kit[q] > 0)[laid]; if (k && !S.trap(s, way[i], k)) { laid++; shot(null, 'trap'); } }
  if (S.start(s) || s.phase !== 'run') return null; shot(null, 'start'); let moved = false, held = false, sprung = false;
  for (let g = 0; g < 14 && s.phase === 'run' && !(moved && held && sprung); g++) {
    shot(S.step(s), 'step'); if (s.phase !== 'run') break;
    if (!moved) { const q = hand(s, mOf(s)).moves[0]; if (q && g > 0) { moved = !S.drive(s, q[0], q[1][0]); if (moved) shot(null, 'moved'); continue; } }
    if (!held && g > 1) { const e = best(); if (e >= 0 && !S.canBlock(s, e) && !S.block(s, e)) { held = true; shot(null, 'roadblock'); continue; } held = !S.blocksLeft(s); }
    const w = S.watch(s).find(q => q.x.trap !== undefined && q.us.length > 1); if (w && !sprung) { S.fire(s, w.x); sprung = true; shot((s.combo || []).slice(-1).map(c => ({ type: 'combo', combo: c })), 'trap_sprung'); }
  }
  if (s.phase === 'run') shot(S.step(s), 'step'); return moved && sprung ? f : null;
}
const mOf = s => S.mapOf(s);
RICH = true; pick('hand', { seeds: 5, ways: ONCE, first: true, go: byHand });
/** The third raid of a campaign from the first post to what is kept: four in the crew, a commander, three groups, every kind of trap laid if it can be. */
pick('late', { seeds: 24, ways: ONCE, raids: [['raid2', 2]], order: true, go: s => { if (s.crew.length < 4) return null; const f = play(s, false, true), q = f[f.length - 1]; if (q.phase !== 'done' || !q.units.some(u => u.kind === 'COMMANDER' && u.came >= 0) || new Set(q.units.filter(u => u.came >= 0).map(u => u.group)).size < 3) return null; return f.concat(picked(s), kept(s)); },
  worth: f => new Set([].concat(...f.map(q => q.traps.map(t => t.kind)))).size * 40 + new Set([].concat(...f.map(q => q.combos.filter(c => c.word).map(c => c.kind)))).size * 10 });
/** A GUNNER on duty drives a roadblock elsewhere, and the frame says who did it. */
const gunner = c => { c.crew = c.crew.map((q, i) => i ? q : Object.assign({}, q, { kind: 'GUNNER' })); };
pick('moved', { seeds: 12, ways: ONCE, built: gunner, go: s => { const f = byHand(s); if (!f) return null; const i = f.findIndex(q => q.did === 'moved' && (q.by || []).some(b => b.act === 'moved')); return i < 3 ? null : f.slice(i - 3, i + 4); } });
/** What is in hand besides roadblocks and traps, one frame each: a trap doubled, one wired, a container dropped, a sprung trap set again, a card burned and the two traps it moves. */
function extraPieces(s) {
  board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did)); for (const q of s.crew.slice().sort((a, b) => (b.kind === 'FIXER') - (a.kind === 'FIXER'))) { if (s.phase !== 'crew') break; const p = s.places.find(x => !S.staffed(s, x.d)); if (p) S.post(s, p.d, q.sign); }
  if (s.phase !== 'plan' || !s.crew.some(q => q.kind === 'FIXER')) return null; s.yard = Math.max(1, s.yard || 0); s.cards = ['SPIKE', 'REWIRE', 'KILL']; shot(null, '');
  const way = S.route(s, S.front(s)); let laid = []; for (let i = 3; i < way.length - 1 && laid.length < 3; i += 2) { const k = ['FOAM', 'JAM', 'FIRE', 'DARK', 'ORDERS'].filter(q => s.kit[q] > 0)[laid.length]; if (k && !S.trap(s, way[i], k)) { laid.push(way[i]); shot(null, 'trap'); } }
  if (laid.length < 3 || S.twin(s, laid[0])) return null; shot(null, 'doubled'); if (S.wire(s, laid[2])) return null; shot(null, 'wired'); if (S.start(s)) return null; shot(null, 'start'); let sprung = false, again = false, dropped = false;
  for (let g = 0; g < 18 && s.phase === 'run'; g++) {
    const x = dropped ? null : extras(s, mOf(s)).yard.streets.map(e => ({ e, v: S.why(s, { yard: e }) ? -1 : S.victims(s, e).length })).sort((a, b) => b.v - a.v || a.e - b.e)[0];
    if (x && x.v >= (g > 3 ? 0 : 1)) { const n = (s.combo || []).length; if (S.fire(s, { yard: x.e }).err) return null; dropped = true; shot((s.combo || []).slice(n).map(c => ({ type: 'combo', combo: c })), 'container'); }
    else if (!sprung) { const w = S.watch(s).find(q => q.x.trap !== undefined && q.us.length); if (w) { S.fire(s, w.x); sprung = true; shot(null, 'trap_sprung'); } }
    else if (!again) { const n = S.canAgain(s) ? S.sprungAt(s)[0] : undefined; if (n === undefined || S.rearm(s, n)) return null; again = true; shot(null, 'again'); }
    if (dropped && again && s.traps.some(t => !t.cool)) { if (S.sacrifice(s, 'REWIRE').err) return null; shot(null, 'burned'); const q = extras(s, mOf(s)).reroute.from[0]; if (!q || S.rewire(s, q[0], q[1][0])) return null; shot(null, 'rerouted'); shot(S.step(s), 'step'); return f; }
    if (s.phase === 'run') shot(S.step(s), 'step');
  }
  return null;
}
const power = c => { c.power = ['DOUBLE', 'WIRES']; c.crew = c.crew.map((q, i) => i ? q : Object.assign({}, q, { kind: 'FIXER' })); };
pick('extras', { seeds: 12, ways: ONCE, built: power, go: extraPieces, worth: f => f.reduce((n, q) => n + q.combos.length * 5, 0) - f.length });
/** Builds one work of each kind where this raid walks. */
function build(c, target, base) {
  let probe; try { probe = S.newRaid(1, { raid: 1, hard: true, power: c.power, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target, crew: c.crew }); } catch (e) { return; }
  const m = S.mapOf(probe), way = S.route(probe, S.front(probe)), near = m.edges.slice().sort((p, q) => Math.min(...way.map(n => m.hop(n)[p.a])) - Math.min(...way.map(n => m.hop(n)[q.a])) || p.i - q.i);
  for (const kind of ['STEEL', 'RUBBLE', 'ONEWAY', 'GRID', 'DEAD']) for (const e of near) {
    const q = kind === 'RUBBLE' || kind === 'GRID' ? { kind, n: m.nodes[e.a].city } : { kind, e: e.city, ...(kind === 'ONEWAY' ? { from: m.nodes[e.a].city } : {}) };
    if (S.noWork(Object.assign({}, c, { runs: [], base: null }), q)) continue; const had = c.lasting; c.lasting = had.concat(S.whole(c, q)); try { S.newRaid(1, { raid: 1, hard: true, power: c.power, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target, crew: c.crew }); break; } catch (x) { c.lasting = had; }
  }
}
if (wants('works')) {
  let best = null; for (let seed = 1; seed <= 6; seed++) { let s; try { s = setUp(seed, 'raid2', 1, build); } catch (e) { console.log("  skipped:", String(e.stack).slice(0, 300)); continue; } if (!s) continue; const w = works(S.mapOf(s)), v = Object.values(w).filter(l => l.length).length; if (!best || v > best.v) best = { v, seed, s }; }
  const s = best.s, f = []; const o = board(s, 'works'); s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); }); const shot = (ev, did) => f.push(frame(s, ev, did)); shot(null, '');
  for (const g of s.gates.slice()) if (!S.gate(s, g.es[0])) { shot(null, 'gate'); break; } S.start(s); shot(null, 'start'); for (let k = 0; k < 8 && s.phase === 'run'; k++) shot(S.step(s), 'step');
  for (const g of s.gates.slice()) if (!S.gate(s, g.es[0])) { shot(null, 'gate'); break; }
  o.campaign_seed = best.seed; o.frames = f; write('raid_works.json', o); console.log('  seed', best.seed, JSON.stringify(o.works), f.map(q => q.did + ':' + q.phase).join(' '));
}

// The endings and the moments the storyboards still lacked.
RICH = false; // no hand-made moves in these
const LAST = [['last', 3]];
/** A place of the last raid falls. */
pick('fell', { seeds: 12, ways: ONCE, raids: LAST, go: s => round(s, (q, p) => q.fell.some((f, i) => f && !p.fell[i]), 4, 4) });
// No plain player burns everything in the last raid or in a hard one: these two set how much evidence is left
// before they walk; how it ends and what it leaves is the rules'.
/** The last raid burned clean: the HQ stands. */
pick('held', { seeds: 12, ways: [[60], [75], [90]], raids: LAST, go: (s, w) => { s.ev = w[0]; const l = ended(s, r => r.clean); return l && !l.slice(3, 7).some(q => ['', 'roadblock', 'trap', 'start'].includes(q.did)) ? l : null; } });
/** The HQ goes down: the campaign is set up with one percent of it left, the rest is the rules'. */
pick('hq0', { seeds: 12, ways: ONCE, built: c => { c.hq = 1; }, go: s => { const f = play(s), e = f[f.length - 1].result; return e.hq && e.hq.after === 0 ? f.slice(-7) : null; } });
/** The last raid is lost and the HQ goes down with it: few percent of it are left before the raid, the rest is the rules'. */
pick('hqfalls', { seeds: 12, ways: ONCE, raids: LAST, built: c => { c.hq = 5; }, go: s => { const f = play(s), e = f[f.length - 1].result; return e && e.hq && e.hq.after === 0 && f[f.length - 1].fell.some(x => x) ? f.slice(-9) : null; } });
/** A hard raid burned clean: two upgrades, then two works. */
pick('two', { seeds: 12, ways: [[24], [32], [40]], go: (s, w) => { if (!s.hard) return null; s.ev = w[0]; two = true; try { const l = ended(s, r => r.clean && s.result.up > 1 && s.result.leaves > 1); return l && l.filter(q => q.phase === 'gain').length > 1 && l.filter(q => q.phase === 'keep').length > 1 ? l : null; } finally { two = false; } } });

/** A unit is held on the corner of the jam itself. */
const jamHeld = (q, p) => q.jams.some(z => q.units.some(u => !u.out && u.hold > 0 && u.corner === z.at && !p.units.some(v => v.id === u.id && v.hold > 0 && v.corner === z.at)));
/** A JAM laid on their way `at` corners on and sprung when one of them stands on it next. */
function jamOn(s, at) {
  board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  if (s.phase !== 'plan') return null; const n = S.route(s, S.front(s))[at]; if (n === undefined || S.trap(s, n, 'JAM') || S.start(s)) return null; shot(null, 'start');
  for (let g = 0; g < 30 && s.phase === 'run'; g++) {
    if (s.traps.some(t => t.kind === 'JAM' && t.n === n && !t.cool) && s.units.some(u => !u.out && u.n === n)) { const had = (s.combo || []).length; if (!S.fire(s, { trap: n }).err) shot((s.combo || []).slice(had).map(c => ({ type: 'combo', combo: c })), 'trap_sprung'); }
    if (s.phase === 'run') shot(S.step(s), 'step');
  }
  const i = f.findIndex((q, k) => k && jamHeld(q, f[k - 1])); return i < 4 ? null : f.slice(i - 4, i + 4);
}
pick('jamheld', { seeds: 12, ways: [[3], [4], [5], [6]], first: true, go: (s, w) => jamOn(s, w[0]) });

/** A raid through this campaign's works: its gates worked by `gates` before each step. */
function walk(s, plan, gates) {
  board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  if (s.phase !== 'plan') return null; shot(null, ''); if (plan) plan(s, shot); if (S.start(s)) return null; shot(null, 'start');
  for (let g = 0; g < 60 && (s.phase === 'run' || s.phase === 'stay'); g++) {
    if (s.phase === 'stay') { S.stay(s, false); shot(null, 'stay'); continue; }
    if (gates) gates(s, shot); shot(S.step(s), 'step');
  }
  return f;
}
const around = (f, is) => { const i = f ? f.findIndex((q, k) => k >= 4 && is(q, f[k - 1])) : -1; return i < 4 ? null : f.slice(i - 4, i + 4); };
const RAIDS_WITH_WORKS = [['raid2', 1], ['raid2', 2]];
/** A gate is opened in the planning and shut when the rules say that a crowd is caught by it. */
const openAll = (s, shot) => s.gates.slice().forEach(g => { if (!g.open && !S.gate(s, g.es[0])) shot(null, 'gate'); });
const shutOnCrowd = (s, shot) => { for (const g of s.gates.slice()) { if (!g.open) continue; const c = S.copy(s), n = (s.combo || []).length; c.ghost = true; c.combo = []; if (S.gate(c, g.es[0]) || !c.combo.some(q => q.kind === 'GATEJAM')) continue; S.gate(s, g.es[0]); shot((s.combo || []).slice(n).map(q => ({ type: 'combo', combo: q })), 'gate'); return; } };
pick('gatecrowd', { seeds: 12, ways: ONCE, raids: RAIDS_WITH_WORKS, built: build, go: s => around(walk(s, openAll, shutOnCrowd), q => q.did === 'gate' && q.combos.some(c => c.kind === 'GATEJAM')) });
/** Gates worked in the planning, twice at most, and only where the line of a group then runs another way. */
const roads = s => JSON.stringify(frame(S.copy(s), null, '').routes);
const gatesPlanned = (s, shot) => { let n = 0; for (const g of s.gates.slice()) { if (n >= 2) return; const c = S.copy(s); if (S.gate(c, g.es[0]) || roads(c) === roads(s) || S.gate(s, g.es[0])) continue; n++; shot(null, 'gate'); } };
const gatedPlan = f => { const i = f ? f.findIndex((q, k) => k && q.phase === 'plan' && q.did === 'gate' && JSON.stringify(q.routes) !== JSON.stringify(f[k - 1].routes)) : -1; return i < 1 ? null : f.slice(i - 1, i + 6); };
pick('gateplan', { seeds: 12, ways: ONCE, raids: RAIDS_WITH_WORKS, built: build, go: s => gatedPlan(walk(s, gatesPlanned)), worth: f => f.filter(q => q.did === 'gate').length * 100 });
/** A truck breaks a shut gate open. */
const leaves = s => [].concat(...S.mapOf(s).leaves);
pick('gatebreak', { seeds: 12, ways: ONCE, raids: RAIDS_WITH_WORKS, built: build, go: s => { const es = leaves(s); return around(play(s), (q, p) => es.some(e => p.roadblocks.includes(e) && !q.roadblocks.includes(e) && p.units.some(u => u.kind === 'TRUCK' && u.smash === e))); } });
/** A unit comes to a stop in a gridlock. */
pick('grid', { seeds: 12, ways: ONCE, raids: RAIDS_WITH_WORKS, built: build, go: s => { const at = [...S.mapOf(s).jam]; return around(play(s), (q, p) => q.units.some(u => !u.out && u.stuck && at.includes(u.corner) && !p.units[u.id].stuck)); } });

// The moments of the combos and of the sites (docs/storyboards/raid/group_3_combos.md): a raid with the pieces that one
// combo needs, laid and sprung by chance from a fixed draw, until the rules call it.
let R0 = 1; const rnd = () => (R0 = (R0 * 48271) % 2147483647) / 2147483647;
const kit = o => Object.assign({ FOAM: 0, JAM: 0, DARK: 0, FIRE: 0, ORDERS: 0 }, o);
// what each needs (walls: roadblocks first; yard, market: the site's piece in hand; held: roadblocks held back for a late
// one), then the campaign seed, the raid and the draw that are played, and the frames kept before the moment
const COMBOS = {
  BACKFIRE: { kit: kit({ FIRE: 3 }), walls: 4 }, WIPEOUT: { kit: kit({ FOAM: 3 }), walls: 2 }, STAMPEDE: { kit: kit({ JAM: 2, ORDERS: 2 }), walls: 2 },
  BOOMERANG: { kit: kit({ FOAM: 2, ORDERS: 3 }), walls: 2 }, PANIC: { kit: kit({ DARK: 2, ORDERS: 3 }), walls: 2 }, MARKETDAY: { kit: kit({ JAM: 3 }), walls: 1, market: 1 },
  SPILL: { kit: kit({ JAM: 1 }), walls: 1, held: 3 }, BUSY: { kit: kit({ JAM: 3 }), walls: 2 }, MUTINY: { kit: kit({ DARK: 2, ORDERS: 3 }), walls: 2 },
  CRUSH: { kit: kit({ FOAM: 3 }), walls: 2, yard: 1 }, GOOD: { kit: kit({ JAM: 1 }), walls: 2, yard: 1 },
};
const AT = { BACKFIRE: [4, 2, 1, 8], WIPEOUT: [1, 1, 1, 8], STAMPEDE: [3, 2, 5, 8], BOOMERANG: [7, 1, 1, 8], PANIC: [6, 1, 5, 5], MARKETDAY: [2, 1, 2, 5], SPILL: [4, 2, 2, 8], BUSY: [7, 2, 5, 5], MUTINY: [1, 2, 1, 8], CRUSH: [2, 2, 3, 8], GOOD: [6, 1, 3, 8] };
const edgesOf = s => S.mapOf(s).edges.map(e => e.i), newCombos = (s, n) => (s.combo || []).slice(n).map(c => ({ type: 'combo', combo: c }));
const passed = (s, e) => { const q = S.mapOf(s).edges[e]; return s.units.some(u => !u.out && u.n >= 0 && (u.n === q.a || u.n === q.b)); };
/** The raid of combo K with draw r: {f: its frames, at: the frame of the combo}, or null. */
function aim(s, K, r) {
  const P = COMBOS[K]; R0 = r * 7919 + 17; board(s, ''); const f = [], shot = (ev, d) => f.push(frame(s, ev, d));
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); }); if (s.phase !== 'plan') return null;
  const plan = () => {
    Object.assign(s.kit, P.kit); if (s.bag) s.bag = [].concat(...Object.keys(P.kit).map(k => Array(P.kit[k]).fill({ kind: k, who: s.crew[0].sign }))); if (P.market) { s.sites = Object.assign({}, s.sites, { MARKET: 1 }); s.market = 1; } if (P.yard) s.yard = 1;
    for (let k = 0; k < P.walls; k++) { const b = S.bestStreet(s), e = b && (b.street !== undefined ? b.street : b.e); if (e === undefined || e === null || e < 0 || S.block(s, e)) break; }
    const way = S.route(s, S.front(s)), kinds = [].concat(...Object.keys(P.kit).map(k => Array(P.kit[k]).fill(k))).sort(() => rnd() - 0.5); let i = 2 + Math.floor(rnd() * 3);
    for (const k of kinds) { if (i >= way.length - 1) break; S.trap(s, way[i], k); i += 1 + Math.floor(rnd() * 2); }
    if (S.start(s)) return false; shot(null, 'start'); return true;
  };
  if (!plan()) return null;
  const E = edgesOf(s), on = () => { for (let k = 0; k < 6 && s.phase === 'run'; k++) shot(S.step(s), 'step'); };
  for (let g = 0; g < 160 && (s.phase === 'run' || s.phase === 'plan'); g++) {
    if (s.phase === 'plan' && !plan()) return null;
    const acts = S.watch(s).map(q => q.x); if (P.yard && s.yard > 0) E.forEach(e => { if (!S.why(s, { yard: e })) acts.push({ yard: e }); }); if (P.held && !S.noHand(s, 'block')) E.forEach(e => { if (!S.canBlock(s, e)) acts.push({ wall: e }); });
    let best = null;
    for (const x of acts) { const c = S.copy(s); c.combo = []; try { if (x.wall !== undefined) { if (S.block(c, x.wall)) continue; } else if (S.fire(c, x).err) continue; } catch (e) { continue; } const l = c.combo.filter(q => q.kind === K); if (l.length && (!best || l[0].us.length > best.v)) best = { x, v: l[0].us.length }; }
    if (best && K !== 'BOOMERANG') { const x = best.x, n = (s.combo || []).length; if (x.wall !== undefined) S.block(s, x.wall); else S.fire(s, x); shot(newCombos(s, n), x.wall !== undefined ? 'roadblock' : x.yard !== undefined ? 'container' : x.feature !== undefined ? 'feature' : 'trap_sprung'); const at = f.length - 1; on(); return { f, at }; }
    // not yet: a stall for MARKET DAY, or one of the traps that may help
    if (P.market && s.market > 0) { const T = s.traps.filter(t => !t.cool); for (const e of E.filter(e => T.some(t => S.reach(s, t).includes(S.mapOf(s).edges[e].a) || S.reach(s, t).includes(S.mapOf(s).edges[e].b)))) if (!S.canBlock(s, e) && passed(s, e)) { S.block(s, e); shot(null, 'roadblock'); break; } }
    const kindAt = q => s.traps.find(t => t.n === q.x.trap).kind, w = S.watch(s).filter(q => q.x.trap !== undefined && !(K === 'BOOMERANG' && kindAt(q) !== 'ORDERS') && !(['PANIC', 'MUTINY', 'STAMPEDE'].includes(K) && kindAt(q) === 'ORDERS') && !['WIPEOUT', 'BACKFIRE', 'BUSY', 'MARKETDAY', 'SPILL'].includes(K));
    if (w.length && rnd() < 0.55) { const n = (s.combo || []).length; if (!S.fire(s, w[0].x).err) shot(newCombos(s, n), 'trap_sprung'); if (s.phase !== 'run') continue; }
    const ev = S.step(s); shot(ev, 'step'); if ((ev || []).some(e => e.type === 'combo' && e.combo.kind === K)) { const at = f.length - 1; on(); return { f, at }; }
  }
  return null;
}
const moment = (name, s, seed, f, event) => { const o = board(s, name); o.campaign_seed = seed; o.event = event; o.frames = f; write('raid_' + name + '.json', o); };
RICH = false;
Object.keys(COMBOS).forEach(K => {
  const name = K.toLowerCase(), a = AT[K]; if (!wants(name) || !a) return;
  const [seed, raid, r, keep] = a, s = setUp(seed, 'raid2', raid), q = s && aim(s, K, r); if (!q) return console.log(name, 'nothing');
  const from = Math.max(0, q.at - keep); moment(name, s, seed, q.f.slice(from), q.at - from);
});

/** The fullest map: they still run from a BLIND PANIC as the next group comes, and in that planning a trap of every kind is laid on the ways of all, and roadblocks. */
if (wants('full')) (() => {
  const KINDS = ['FOAM', 'JAM', 'FIRE', 'DARK', 'ORDERS'], out = s => s.units.filter(u => !u.out && u.n >= 0); let best = null;
  for (const raid of [2, 1]) for (let seed = 1; seed <= 12; seed++) for (let r = 1; r <= 4; r++) {
    let s, q; try { s = setUp(seed, 'raid2', raid); q = s && aim(s, 'PANIC', r); } catch (e) { continue; } if (!q || s.phase !== 'plan') continue;
    const f = q.f, shot = (ev, d) => f.push(frame(s, ev, d)), had = f.length - 1, turned = out(s).filter(u => f[had].units.some(x => x.id === u.id && x.back > 0)).length; if (!turned) continue;
    const stock = kit({ FOAM: 2, JAM: 2, FIRE: 2, DARK: 2, ORDERS: 2 }); Object.assign(s.kit, stock); if (s.bag) s.bag = [].concat(...KINDS.map(k => [1, 2].map(() => ({ kind: k, who: s.crew[0].sign }))));
    const ways = out(s).map(u => S.route(s, u)).filter(w => w && w.length > 2); let n = 0;
    for (let i = 1; i < 14 && n < 10; i++) for (const w of ways) { if (n >= 10 || i >= w.length - 1) continue; const k = KINDS[n % 5]; if (s.kit[k] > 0 && !S.trap(s, w[i], k)) { n++; shot(null, 'trap'); } }
    for (let k = 0; k < 8; k++) { const b = S.bestStreet(s), e = b && (b.street !== undefined ? b.street : b.e); if (e === undefined || e === null || e < 0 || S.block(s, e)) break; shot(null, 'roadblock'); }
    const at = f.length - 1, z = f[at], kinds = new Set(z.traps.map(t => t.kind)).size; if (S.start(s)) continue; shot(null, 'start'); for (let k = 0; k < 4 && s.phase === 'run'; k++) shot(S.step(s), 'step');
    const v = kinds * 1000 + z.traps.length * 20 + z.roadblocks.length * 20 + out(s).length * 5 + z.dark.length * 30 + (s.hard ? 200 : 0); if (!best || v > best.v) best = { v, s, seed, f: f.slice(Math.max(0, q.at - 1)), at, raid, r, kinds, turned };
  }
  if (!best) return console.log('full nothing'); const at = best.f.findIndex((q, i) => q.phase === 'plan' && best.f[i + 1] && best.f[i + 1].did === 'start'); moment('full', best.s, best.seed, best.f, at);
  const z = best.f[at]; console.log('  full: seed', best.seed, 'raid', best.raid, 'draw', best.r, 'turn', at, 'kinds', best.kinds, 'traps', z.traps.map(t => t.kind).join(' '), 'roadblocks', z.roadblocks.length, 'dark', z.dark.length, 'units', z.units.filter(u => !u.out).length, 'turned', best.turned, best.f.map(q => q.did + ':' + q.phase[0]).join(' '));
})();

/** The raids, as [seed, jump, raid], that have each kind of site with somebody on it. */
function withSite(kind) {
  const l = [];
  for (const [jump, raid] of [[false, 0], ['raid2', 1], ['raid2', 2], ['last', 3]]) for (let seed = 1; seed <= SEEDS; seed++) { let s; try { s = setUp(seed, jump, raid); } catch (e) { continue; } if (!s) continue; board(s, ''); s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); }); if (s.sites[kind]) l.push([seed, jump, raid]); }
  return l;
}
/** A raid that has started, for a site's moment: go(s, f, shot, done) calls done(the frame of the moment) when it is there. */
function siteMoment(name, kind, go) {
  if (!wants(name)) return;
  for (const [seed, jump, raid] of withSite(kind)) {
    const s = setUp(seed, jump, raid); board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did)); let found = -1;
    s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); }); if (S.start(s)) continue; shot(null, 'start');
    go(s, f, shot, at => { found = at; }); if (found < 0) continue;
    const from = Math.max(0, found - 4); return moment(name, s, seed, f.slice(from), found - from);
  }
  console.log(name, 'nothing');
}
/** A container or a late roadblock at once, three steps after it. */
const then = (s, f, shot, done, did) => { shot(null, did); const at = f.length - 1; for (let k = 0; k < 3; k++) shot(S.step(s), 'step'); done(at); };
siteMoment('site_market', 'MARKET', (s, f, shot, done) => {
  for (let g = 0; g < 30 && s.phase === 'run'; g++) {
    if (g > 3) for (const e of edgesOf(s)) { const q = S.mapOf(s).edges[e]; if (!S.canBlock(s, e) && s.units.filter(u => !u.out && u.n >= 0 && [q.a, q.b].includes(u.n)).length >= 2) { S.block(s, e); return then(s, f, shot, done, 'roadblock'); } }
    shot(S.step(s), 'step');
  }
});
siteMoment('site_freight', 'FREIGHT', (s, f, shot, done) => {
  for (let g = 0; g < 30 && (s.phase === 'run' || s.phase === 'plan' && !S.start(s)); g++) {
    if (g > 2) for (const e of edgesOf(s)) if (s.yard > 0 && !S.why(s, { yard: e }) && S.victims(s, e).length === 1 && s.units[S.victims(s, e)[0].id].kind === 'TROOPER') { S.fire(s, { yard: e }); return then(s, f, shot, done, 'container'); }
    shot(S.step(s), 'step');
  }
});
if (wants('site_harbor')) (() => {
  for (const [seed, jump, raid] of withSite('HARBOR')) {
    const s = setUp(seed, jump, raid), f = play(s), i = f.findIndex((q, k) => k >= 6 && q.round > f[k - 1].round && q.did === 'step');
    if (i >= 0) return moment('site_harbor', s, seed, f.slice(i - 5, i + 4), 5);
  }
  console.log('site_harbor nothing');
})();

// The five command cards (docs/storyboards/raid/burn_card.md): one state in the second round of a middle raid with many
// on the streets, each card burned in it. The hand is set up so that it holds the card; what it does is the rules'.
const CARD_IDS = ['SPIKE', 'GHOST', 'OVERCLOCK', 'REWIRE', 'KILL'];
/** A middle raid walked to that state: {s, f: its frames, shot}, or null. */
function atCards(seed, k) {
  let s; try { s = setUp(seed, 'raid2', 1); } catch (e) { return null; } if (!s) return null; board(s, ''); const f = [], shot = (ev, did) => f.push(frame(s, ev, did));
  s.cards = CARD_IDS.filter(q => q !== k).slice(0, 2).concat(k);
  s.crew.forEach(q => { const p = s.places.find(x => !S.staffed(s, x.d)); if (p && s.phase === 'crew') S.post(s, p.d, q.sign); });
  if (s.phase !== 'plan') return null; const way = S.route(s, S.front(s)); let laid = 0; for (let i = 5; i < way.length - 1 && laid < 2; i += 3) { const t = ['FOAM', 'JAM', 'FIRE', 'DARK', 'ORDERS'].filter(q => s.kit[q] > 0)[laid]; if (t && !S.trap(s, way[i], t)) laid++; }
  if (S.start(s)) return null; shot(null, 'start');
  for (let g = 0; g < 60 && s.phase !== 'done' && s.phase !== 'stay' && !(s.phase === 'run' && s.round >= 1 && S.onMap(s).length >= 10); g++) { if (s.phase === 'plan') { S.start(s); shot(null, 'start'); } else shot(S.step(s), 'step'); }
  return s.phase === 'run' && s.traps.some(t => !t.cool) ? { s, f, shot } : null;
}
let cardSeed = 0; // the campaign whose state has the most kinds and units on the streets
function bestCardSeed() {
  let best = null; for (let seed = 1; seed <= 6 && !cardSeed; seed++) { const q = atCards(seed, CARD_IDS[0]); if (!q) continue; const on = S.onMap(q.s), v = new Set(on.map(u => u.kind)).size * 5 + on.length; if (!best || v > best.v) best = { v, seed }; }
  return cardSeed || (cardSeed = best ? best.seed : -1);
}
RICH = true; // the frames have to say which cards are in hand
CARD_IDS.forEach(k => {
  const name = 'card_' + k.toLowerCase(); if (!wants(name)) return;
  const seed = bestCardSeed(), q = atCards(seed, k); if (!q) return console.log(name, 'nothing'); const { s, f, shot } = q;
  const r = S.sacrifice(s, k); if (r.err) return console.log(name, r.err); shot(null, 'burned'); const burn = f.length - 1;
  if (k === 'REWIRE') { const m = extras(s, mOf(s)).reroute.from[0]; if (m && !S.rewire(s, m[0], m[1][Math.floor(m[1].length / 2)])) shot(null, 'rerouted'); }
  for (let i = 0; i < 10 && (s.phase === 'run' || s.phase === 'plan'); i++) { if (s.phase === 'plan') { if (S.start(s)) break; shot(null, 'start'); } else shot(S.step(s), 'step'); }
  const from = Math.max(0, burn - 3); moment(name, s, seed, f.slice(from), burn - from);
});
