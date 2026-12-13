// Mock H: Street Gauntlet v2. Pure deterministic sim (no DOM, no Math.random; seeded LCG for the deal). Works in node and in the page (global GT).
(function (root) {
  'use strict';
  var INTEL_START = 8, PULL = 2, PLAYS = 3, MAX_T = 90, SPOOF_WAVES = 2, BLOCK_HP = 8, SLOW_ADD = 2, REPAIR = 5, NWAVES = 3, FORT = 4;
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value (x2)
  function mult(att, def) { return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }
  function counterOf(t) { for (var k in BEATS) if (BEATS[k] === t) return k; return ''; }
  function hitVal(base, m) { return Math.max(1, Math.round(base * m)); }
  function mtxt(m) { return m === 2 ? ' x2 (counter)' : (m === 0.5 ? ' x0.5 (resisted)' : ''); }

  // The street network never changes shape. Coordinates are for the page (viewBox 720 x 480).
  var NODES = [{ id: 'E1', x: 30, y: 90 }, { id: 'E2', x: 30, y: 390 }, { id: 'N1', x: 180, y: 90 }, { id: 'N2', x: 360, y: 90 }, { id: 'N3', x: 540, y: 90 },
    { id: 'M1', x: 180, y: 240 }, { id: 'M2', x: 360, y: 240 }, { id: 'M3', x: 540, y: 240 }, { id: 'S1', x: 180, y: 390 }, { id: 'S2', x: 360, y: 390 }, { id: 'S3', x: 540, y: 390 }, { id: 'SITE', x: 680, y: 240 }];
  var ENTRIES = ['E1', 'E2'];
  function seg(id, a, b, len, kind, name, locked) { return { id: id, a: a, b: b, len: len, kind: kind, name: name, locked: !!locked }; }
  var SEGS = [seg('r1', 'E1', 'N1', 3, 'road', 'North Rd (west)'), seg('r2', 'N1', 'N2', 3, 'road', 'North Rd'), seg('r3', 'N2', 'N3', 3, 'road', 'North Rd (east)'), seg('r4', 'N3', 'SITE', 3, 'road', 'Site Ave (north)'),
    seg('r5', 'E2', 'S1', 3, 'road', 'South Rd (west)'), seg('r6', 'S1', 'S2', 3, 'road', 'South Rd'), seg('r7', 'S2', 'S3', 3, 'road', 'South Rd (east)'), seg('r8', 'S3', 'SITE', 3, 'road', 'Site Ave (south)'),
    seg('r9', 'N1', 'M1', 2, 'road', 'Pine St (north)'), seg('r10', 'M1', 'S1', 2, 'road', 'Pine St (south)'), seg('r11', 'M1', 'M2', 3, 'road', 'Main St (west)'), seg('r12', 'M2', 'M3', 3, 'road', 'Main St (east)'),
    seg('r13', 'M3', 'SITE', 3, 'road', 'Main St gate'), seg('r14', 'N2', 'M2', 2, 'road', 'Cedar St (north)'), seg('r15', 'M2', 'S2', 2, 'road', 'Cedar St (south)'), seg('r16', 'N3', 'M3', 2, 'road', 'Elm St (north)'),
    seg('r17', 'M3', 'S3', 2, 'road', 'Elm St (south)'),
    seg('a1', 'N1', 'M2', 2, 'alley', 'Cable Alley (gate)', true), seg('a2', 'S1', 'M2', 2, 'alley', 'Dock Alley (gate)', true), seg('g1', 'N2', 'M3', 2, 'garage', 'Parking garage cut-through', true)];
  // buildings beside the route: the segments each overlooks (reach) and the buildings it touches (adj). 'SITE' = the site door itself.
  var BLDGS = [{ id: 'B1', name: 'Bank tower', x: 270, y: 165, reach: ['r2', 'r9', 'r11', 'r14', 'a1'], adj: ['B2'] },
    { id: 'B2', name: 'Corner cafe', x: 450, y: 165, reach: ['r3', 'r12', 'r14', 'r16', 'g1'], adj: ['B1', 'B3'] },
    { id: 'B3', name: 'Hotel', x: 615, y: 165, reach: ['r4', 'r13', 'r16', 'SITE'], adj: ['B2'] },
    { id: 'B4', name: 'Dock shed', x: 270, y: 315, reach: ['r6', 'r10', 'r11', 'r15', 'a2'], adj: ['B5'] },
    { id: 'B5', name: 'Pharmacy', x: 450, y: 315, reach: ['r7', 'r12', 'r15', 'r17'], adj: ['B4', 'B6'] },
    { id: 'B6', name: 'Apartments', x: 615, y: 315, reach: ['r8', 'r13', 'r17', 'SITE'], adj: ['B5'] },
    { id: 'B7', name: 'Print shop', x: 270, y: 35, reach: ['r1', 'r2'], adj: ['B8'] }, { id: 'B8', name: 'Billboard block', x: 450, y: 35, reach: ['r2', 'r3'], adj: ['B7', 'B11'] },
    { id: 'B11', name: 'Tram depot', x: 615, y: 35, reach: ['r3', 'r4'], adj: ['B8'] },
    { id: 'B9', name: 'Laundromat', x: 270, y: 445, reach: ['r5', 'r6'], adj: ['B10'] }, { id: 'B10', name: 'Warehouse', x: 450, y: 445, reach: ['r6', 'r7'], adj: ['B9', 'B12'] },
    { id: 'B12', name: 'Cold store', x: 615, y: 445, reach: ['r7', 'r8'], adj: ['B10'] }];
  var PTYPES = { sniper: { name: 'SNIPER ROOF', short: 'SNIPER', type: 'A', hp: 9, desc: 'ATTACK: 4 dmg to the front unit in reach each tick' },
    rig: { name: 'RIGGED STOREFRONT', short: 'RIG', type: 'A', hp: 7, desc: 'ATTACK burst: 7 dmg to EVERY unit in reach, once per wave, when 2+ units are in reach (or the last one is)' },
    safe: { name: 'SAFE APARTMENT', short: 'SAFE', type: 'H', hp: 10, desc: 'HEAL: mends itself, touching positions and barricades in reach, 2 per tick' },
    jam: { name: 'ANTENNA JAMMER', short: 'JAMMER', type: 'S', hp: 7, desc: 'STATUS: stuns the front unit in reach each tick (1 dmg, x2 on DEFEND)' } };
  var CARDS = { spoof: { name: 'SPOOF', street: true, desc: 'False intel: the corp nav treats a street as closed for ' + SPOOF_WAVES + ' waves (corp TECH scouts ignore it).' },
    block: { name: 'BLOCK', street: true, desc: 'Barricade / burning car: ' + BLOCK_HP + ' HP, physically closed. Units stop and break it. Stays.' },
    slow: { name: 'SLOW', street: true, desc: 'Hack the traffic lights: +' + SLOW_ADD + ' ticks to cross this street (the nav sees it). Stays.' },
    open: { name: 'OPEN', street: true, desc: 'Unlock an alley gate or the parking garage for everyone: a new, shorter route.' },
    sniper: { name: 'OCCUPY: SNIPER ROOF', street: false, pos: 'sniper', desc: PTYPES.sniper.desc }, rig: { name: 'OCCUPY: RIGGED STOREFRONT', street: false, pos: 'rig', desc: PTYPES.rig.desc },
    safe: { name: 'OCCUPY: SAFE APARTMENT', street: false, pos: 'safe', desc: PTYPES.safe.desc }, jam: { name: 'OCCUPY: ANTENNA JAMMER', street: false, pos: 'jam', desc: PTYPES.jam.desc } };
  var STREET_PILE = ['spoof', 'spoof', 'spoof', 'block', 'block', 'block', 'slow', 'slow', 'open', 'open'];
  var POS_PILE = ['sniper', 'sniper', 'sniper', 'rig', 'rig', 'safe', 'jam', 'jam'];
  var OPS = { GUNNER: { name: 'GUNNER', type: 'A', blurb: 'Mans a SNIPER (+2 dmg) or RIG (+3 burst).' }, SAPPER: { name: 'SAPPER', type: 'D', blurb: 'Fortifies a position or a barricade (+' + FORT + ' HP, repairs 2 per tick).' },
    FIXER: { name: 'FIXER', type: 'H', blurb: 'Mans a SAFE apartment: its mending doubles.' }, HACKER: { name: 'HACKER', type: 'S', blurb: 'Mans a JAMMER: it stuns 2 units per tick.' } };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  var UNITS = { GRUNT: { type: 'A', hp: 5, dmg: 2 }, SHIELD: { type: 'D', hp: 8, dmg: 1 }, MEDIC: { type: 'H', hp: 5, dmg: 1, heal: 2 }, TECH: { type: 'S', hp: 4, dmg: 2, scout: true }, BRUTE: { type: 'A', hp: 9, dmg: 4 } };
  var START = [['B3', 'sniper'], ['B6', 'jam']]; // the cell's fortified neighborhood: positions that persist between raids
  var WAVES = [
    [{ t: 0, e: 'E1', u: 'GRUNT' }, { t: 1, e: 'E1', u: 'GRUNT' }, { t: 3, e: 'E1', u: 'SHIELD' }, { t: 4, e: 'E1', u: 'GRUNT' }, { t: 6, e: 'E1', u: 'GRUNT' }],
    [{ t: 0, e: 'E1', u: 'TECH' }, { t: 1, e: 'E1', u: 'GRUNT' }, { t: 3, e: 'E1', u: 'MEDIC' }, { t: 0, e: 'E2', u: 'SHIELD' }, { t: 2, e: 'E2', u: 'GRUNT' }, { t: 4, e: 'E2', u: 'GRUNT' }, { t: 6, e: 'E2', u: 'TECH' }],
    [{ t: 0, e: 'E1', u: 'BRUTE' }, { t: 2, e: 'E1', u: 'GRUNT' }, { t: 4, e: 'E1', u: 'TECH' }, { t: 5, e: 'E1', u: 'MEDIC' }, { t: 7, e: 'E1', u: 'GRUNT' },
      { t: 0, e: 'E2', u: 'GRUNT' }, { t: 2, e: 'E2', u: 'BRUTE' }, { t: 4, e: 'E2', u: 'SHIELD' }, { t: 6, e: 'E2', u: 'TECH' }, { t: 8, e: 'E2', u: 'GRUNT' }, { t: 5, e: 'E2', u: 'SHIELD' }]
  ];

  function segOf(id) { for (var i = 0; i < SEGS.length; i++) if (SEGS[i].id === id) return SEGS[i]; return null; }
  function bldgOf(id) { for (var i = 0; i < BLDGS.length; i++) if (BLDGS[i].id === id) return BLDGS[i]; return null; }
  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  function nextRand(s) { s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0; return s.rng; }
  function shuffle(s, arr) { var a = arr.slice(); for (var i = a.length - 1; i > 0; i--) { var j = nextRand(s) % (i + 1), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }

  function newRaid(seed) {
    var s = { seed: seed | 0, rng: (Math.imul(seed | 0, 2654435761) + 12345) >>> 0, wave: 0, phase: 'plan', intel: INTEL_START, tick: 0, over: false, won: false, spoofs: [], blocks: {}, slows: {}, opens: {}, pos: {},
      ops: {}, hand: [], plays: 0, units: [], pending: [], events: [], nextUid: 1, snaps: [], playLog: [], assignLog: [], killed: 0, lost: 0 };
    OP_ORDER.forEach(function (k) { s.ops[k] = { at: null, down: 0 }; });
    START.forEach(function (x) { var pt = PTYPES[x[1]]; s.pos[x[0]] = { kind: x[1], type: pt.type, hp: pt.hp, max: pt.hp, fired: false }; });
    s.pileS = shuffle(s, STREET_PILE); s.pileP = shuffle(s, POS_PILE); deal(s); return s;
  }
  function deal(s) {
    s.hand = []; s.plays = 0; s.snaps = [];
    for (var i = 0; i < 2; i++) s.hand.push({ kind: s.pileS.shift(), used: false });
    for (var j = 0; j < 2; j++) s.hand.push({ kind: s.pileP.shift(), used: false }); // street ops first, then positions
  }
  function log(s, kind, text, extra) { var e = { kind: kind, wave: s.wave + 1, tick: s.tick, text: text }; if (extra) for (var k in extra) e[k] = extra[k]; s.events.push(e); return e; }

  // ----- the corp's nav: shortest route to the site given what it believes -----
  function isOpen(s, id) { return !!s.opens[id]; }
  function spoofed(s, id) { return s.spoofs.some(function (p) { return p.seg === id; }); }
  function passable(s, sg) { return !sg.locked || isOpen(s, sg.id); }
  function cost(s, sg) { return sg.len + (s.slows[sg.id] ? SLOW_ADD : 0); }
  function usable(s, sg, scout) { return passable(s, sg) && (scout || !spoofed(s, sg.id)); }
  function distTo(s, scout) { // Dijkstra from the site over what the nav believes (scouts ignore spoofs; nobody sees barricades)
    var d = {}, done = {}; NODES.forEach(function (n) { d[n.id] = Infinity; }); d.SITE = 0;
    for (var it = 0; it < NODES.length; it++) {
      var best = null; NODES.forEach(function (n) { if (!done[n.id] && d[n.id] < Infinity && (best === null || d[n.id] < d[best])) best = n.id; });
      if (best === null) break; done[best] = true;
      SEGS.forEach(function (sg) { if (!usable(s, sg, scout)) return;
        var o = sg.a === best ? sg.b : (sg.b === best ? sg.a : null); if (o && d[best] + cost(s, sg) < d[o]) d[o] = d[best] + cost(s, sg); });
    }
    return d;
  }
  function pick(s, node, scout, d) { // best segment out of a node, ties lowest segment id (SEGS order)
    var best = null, bv = Infinity;
    SEGS.forEach(function (sg) { if (!usable(s, sg, scout)) return; var o = sg.a === node ? sg.b : (sg.b === node ? sg.a : null); if (!o) return;
      var v = cost(s, sg) + d[o]; if (v < bv) { bv = v; best = sg; } });
    return best;
  }
  function nextSeg(s, node, scout) { var d = distTo(s, scout); if (d[node] === Infinity) { scout = true; d = distTo(s, true); } return pick(s, node, scout, d); }
  /** The route (segment ids) the nav takes from an entry to the site right now. */
  function route(s, entry, scout) {
    var d = distTo(s, scout), node = entry, out = [], g = 0; if (d[entry] === Infinity) { scout = true; d = distTo(s, true); }
    while (node !== 'SITE' && g++ < 30) { var b = pick(s, node, scout, d); if (!b) break; out.push(b.id); node = b.a === node ? b.b : b.a; }
    return out;
  }
  function routeTicks(s, ids) { return ids.reduce(function (a, id) { return a + cost(s, segOf(id)); }, 0); }
  function covering(s, segId) { return BLDGS.filter(function (b) { return s.pos[b.id] && b.reach.indexOf(segId) >= 0; }); }

  // ----- cards -----
  function targets(s, hi) {
    var h = s.hand[hi]; if (!h || h.used) return [];
    var out = [], c = h.kind;
    if (c === 'spoof') SEGS.forEach(function (g) { if (passable(s, g) && !spoofed(s, g.id)) out.push(g.id); });
    else if (c === 'block') SEGS.forEach(function (g) { if (passable(s, g) && !s.blocks[g.id]) out.push(g.id); });
    else if (c === 'slow') SEGS.forEach(function (g) { if (passable(s, g) && !s.slows[g.id]) out.push(g.id); });
    else if (c === 'open') SEGS.forEach(function (g) { if (g.locked && !isOpen(s, g.id)) out.push(g.id); });
    else BLDGS.forEach(function (b) { if (!s.pos[b.id]) out.push(b.id); });
    return out;
  }
  function snapshot(s) { var c = clone(s); c.snaps = []; return c; }
  function restore(s, c) { var sn = s.snaps; Object.keys(s).forEach(function (k) { delete s[k]; }); Object.keys(c).forEach(function (k) { s[k] = c[k]; }); s.snaps = sn; }
  /** Play hand card hi on target t. Returns '' or the reason it was refused. */
  function play(s, hi, t) {
    if (s.phase !== 'plan' || s.over) return 'Not in the planning phase.';
    if (s.plays >= PLAYS) return 'You already played ' + PLAYS + ' cards this wave.';
    var h = s.hand[hi]; if (!h || h.used) return 'That card is already played.';
    if (targets(s, hi).indexOf(t) < 0) return 'Not a legal target for ' + CARDS[h.kind].name + '.';
    s.snaps.push(snapshot(s)); h.used = true; s.plays++; var c = h.kind;
    if (c === 'spoof') s.spoofs.push({ seg: t, left: SPOOF_WAVES });
    else if (c === 'block') s.blocks[t] = { hp: BLOCK_HP, max: BLOCK_HP };
    else if (c === 'slow') s.slows[t] = true;
    else if (c === 'open') s.opens[t] = true;
    else { var pt = PTYPES[CARDS[c].pos]; s.pos[t] = { kind: CARDS[c].pos, type: pt.type, hp: pt.hp, max: pt.hp, fired: false }; }
    s.playLog.push({ wave: s.wave + 1, card: c, target: t }); return '';
  }
  /** Take back the last card of this wave's planning. */
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var c = s.snaps.pop(); restore(s, c); return true; }
  function holder(s, target) { var t = target.slice(0, 3) === 'pos' ? s.pos[target.slice(4)] : s.blocks[target.slice(4)]; return t || null; }
  function manned(s, target) { for (var k in s.ops) if (s.ops[k].at === target) return k; return null; }
  function legalAssign(s, op) {
    var out = []; if (s.ops[op].down > 0) return out;
    BLDGS.forEach(function (b) { var p = s.pos[b.id]; if (!p) return; var k = p.kind;
      if (op === 'SAPPER' || (op === 'GUNNER' && (k === 'sniper' || k === 'rig')) || (op === 'FIXER' && k === 'safe') || (op === 'HACKER' && k === 'jam')) out.push('pos:' + b.id); });
    if (op === 'SAPPER') SEGS.forEach(function (g) { if (s.blocks[g.id]) out.push('blk:' + g.id); });
    return out;
  }
  function unman(s, op) { var o = s.ops[op]; if (o.at && op === 'SAPPER') { var p = holder(s, o.at); if (p && p.fort) { p.fort = false; p.max -= FORT; p.hp = Math.min(p.hp, p.max); } } o.at = null; }
  /** Put operative op on target ('pos:B1' / 'blk:r11') or take it off (null). Returns '' or the reason it was refused. */
  function assign(s, op, target) {
    if (s.phase !== 'plan') return 'Operatives can only be moved between waves.'; var o = s.ops[op]; if (!o) return 'Unknown operative.';
    if (target === null) { unman(s, op); return ''; }
    if (o.down > 0) return op + ' is knocked out for this wave.';
    if (legalAssign(s, op).indexOf(target) < 0) return op + ' cannot man that. ' + OPS[op].blurb;
    var cur = manned(s, target); if (cur && cur !== op) return 'Already manned by ' + cur + '.';
    unman(s, op); o.at = target; s.assignLog.push({ wave: s.wave + 1, op: op, target: target });
    if (op === 'SAPPER') { var p = holder(s, target); if (p && !p.fort) { p.fort = true; p.max += FORT; p.hp += FORT; } }
    return '';
  }
  function opAt(s, bid) { return manned(s, 'pos:' + bid); }

  // ----- the wave -----
  function incoming(w) { return WAVES[w].map(function (x) { var u = UNITS[x.u]; return { name: x.u, type: u.type, entry: x.e, t: x.t, scout: !!u.scout, hp: u.hp }; }); }
  /** Start the wave: the corp moves in. */
  function startWave(s) {
    if (s.phase !== 'plan' || s.over) return false;
    s.phase = 'run'; s.tick = 0; s.units = []; s.snaps = [];
    s.pending = WAVES[s.wave].map(function (x) { return { t: x.t, e: x.e, u: x.u }; });
    BLDGS.forEach(function (b) { var p = s.pos[b.id]; if (p) p.fired = false; });
    log(s, 'wave', 'WAVE ' + (s.wave + 1) + ' starts: ' + s.pending.length + ' corp units, intel ' + s.intel + '/' + INTEL_START + '.'); return true;
  }
  function live(s) { return s.units.filter(function (u) { return !u.dead && !u.gone; }); }
  function zoneUnits(s, b) { return live(s).filter(function (u) { return u.zone && b.reach.indexOf(u.zone) >= 0; }); }
  function front(list) { return list.slice().sort(function (a, b) { return b.adv - a.adv || a.id - b.id; }); }
  function adjPos(s, b, kinds) { return b.adj.filter(function (a) { var p = s.pos[a]; return p && kinds.indexOf(p.kind) >= 0; }); }
  function blackout(s, zone) { return BLDGS.some(function (b) { var p = s.pos[b.id]; return p && p.kind === 'jam' && b.reach.indexOf(zone) >= 0 && adjPos(s, b, ['jam']).length > 0; }); }
  function killUnit(s, u, by) { u.dead = true; s.killed++; log(s, 'kill', u.name + '#' + u.id + ' is down (' + by + ').', { unit: u.id }); }
  function hurtPos(s, bid, dmg) {
    var p = s.pos[bid], b = bldgOf(bid); if (!p) return; p.hp -= dmg;
    if (p.hp <= 0) { log(s, 'posdown', PTYPES[p.kind].short + '@' + b.name + ' is overrun.', { at: bid }); var op = opAt(s, bid);
      if (op) { s.ops[op].at = null; s.ops[op].down = 1; log(s, 'opdown', op + ' is knocked out (back after next wave).'); } delete s.pos[bid]; s.lost++; }
  }
  function arrive(s, u) { u.node = u.seg2; u.last = u.seg; u.seg = null; u.zone = u.node === 'SITE' ? 'SITE' : u.last; if (u.node === 'SITE') u.pull = PULL; }
  function unitAct(s, u) {
    if (u.stun > 0) { u.stun--; return; }
    if (u.pull > 0) { u.pull--; if (u.pull === 0) { u.gone = true; s.intel--; log(s, 'intel', u.name + '#' + u.id + ' finished pulling intel and slipped away: intel -1 (' + s.intel + ' left).', { unit: u.id }); } return; }
    if (u.seg) { u.prog++; u.adv++; if (u.prog >= cost(s, segOf(u.seg))) arrive(s, u); else u.zone = u.seg; return shoot(s, u); }
    if (u.node === 'SITE') return;
    var nx = nextSeg(s, u.node, !!UNITS[u.name].scout); if (!nx) return;
    var blk = s.blocks[nx.id];
    if (blk && blk.hp > 0) { // stopped by a barricade: it breaks it instead of shooting
      u.zone = nx.id; var m = mult(u.type, 'D'), dmg = hitVal(u.dmg, m); blk.hp -= dmg;
      log(s, 'hit', u.name + '#' + u.id + ' hits the barricade on ' + nx.name + ' (DEFEND): ' + u.dmg + mtxt(m) + ' = ' + dmg + ' (' + Math.max(0, blk.hp) + '/' + blk.max + ' left)', { by: 'unit', unit: u.id, seg: nx.id, num: dmg });
      if (blk.hp <= 0) { log(s, 'broke', 'The barricade on ' + nx.name + ' is broken.', { seg: nx.id }); delete s.blocks[nx.id]; for (var k in s.ops) if (s.ops[k].at === 'blk:' + nx.id) s.ops[k].at = null; }
      return;
    }
    u.seg = nx.id; u.seg2 = nx.a === u.node ? nx.b : nx.a; u.prog = 1; u.adv++; u.node = null; u.zone = nx.id;
    if (u.prog >= cost(s, nx)) arrive(s, u);
    shoot(s, u);
  }
  function shoot(s, u) {
    if (!u.zone || u.dead) return;
    if (u.heal) { if (blackout(s, u.zone)) return;
      var al = live(s).filter(function (a) { return a.zone === u.zone && a.hp < a.max; }).sort(function (a, b) { return (a.hp / a.max) - (b.hp / b.max) || a.id - b.id; })[0];
      if (al) { var h = Math.min(u.heal, al.max - al.hp); al.hp += h; log(s, 'heal', u.name + '#' + u.id + ' mends ' + al.name + '#' + al.id + ': +' + h, { by: 'unit', unit: u.id, num: h }); return; } }
    var cand = BLDGS.filter(function (b) { return s.pos[b.id] && b.reach.indexOf(u.zone) >= 0; }).sort(function (a, b) { return s.pos[a.id].hp - s.pos[b.id].hp || (a.id < b.id ? -1 : 1); });
    if (!cand.length || u.dmg <= 0) return;
    var b = cand[0], p = s.pos[b.id], m = mult(u.type, p.type), bo = blackout(s, u.zone), dmg = hitVal(bo ? u.dmg * 0.5 : u.dmg, m);
    log(s, 'hit', u.name + '#' + u.id + ' hits ' + PTYPES[p.kind].short + '@' + b.name + ' (' + TYPE_NAME[p.type] + '): ' + u.dmg + (bo ? ' x0.5 (blackout)' : '') + mtxt(m) + ' = ' + dmg, { by: 'unit', unit: u.id, at: b.id, num: dmg });
    hurtPos(s, b.id, dmg);
  }
  function hitUnit(s, b, u, base, bonuses, kind) { // a position hits a unit: every number is logged on the position
    var m = mult(PTYPES[kind].type, u.type), tot = base; bonuses.forEach(function (x) { tot += x.v; });
    var dmg = hitVal(tot, m), parts = base + bonuses.map(function (x) { return ' +' + x.v + ' ' + x.why; }).join('');
    u.hp -= dmg; log(s, 'hit', PTYPES[kind].short + '@' + b.name + ' hits ' + u.name + '#' + u.id + ' (' + TYPE_NAME[u.type] + '): ' + parts + mtxt(m) + ' = ' + dmg, { by: 'pos', at: b.id, unit: u.id, num: dmg });
    if (u.hp <= 0) killUnit(s, u, PTYPES[kind].short + '@' + b.name);
  }
  function posAct(s, b) {
    var p = s.pos[b.id]; if (!p) return; var op = opAt(s, b.id), z = front(zoneUnits(s, b)), kb = adjPos(s, b, ['jam']).length > 0;
    if (p.kind === 'sniper') { if (!z.length) return; var bon = []; if (op === 'GUNNER') bon.push({ v: 2, why: 'GUNNER' }); if (adjPos(s, b, ['sniper', 'rig']).length) bon.push({ v: 2, why: 'crossfire' });
      if (z[0].stun > 0 && kb) bon.push({ v: 2, why: 'kill box' }); hitUnit(s, b, z[0], 4, bon, 'sniper'); }
    else if (p.kind === 'rig') { if (p.fired || !z.length) return; if (z.length < 2 && (s.pending.length || live(s).length > z.length)) return; p.fired = true; var bn = []; if (op === 'GUNNER') bn.push({ v: 3, why: 'GUNNER' }); if (adjPos(s, b, ['sniper', 'rig']).length) bn.push({ v: 3, why: 'crossfire' });
      log(s, 'rig', 'RIG@' + b.name + ' goes off!', { at: b.id });
      z.forEach(function (u) { if (!u.dead) hitUnit(s, b, u, 7, u.stun > 0 && kb ? bn.concat([{ v: 2, why: 'kill box' }]) : bn, 'rig'); }); }
    else if (p.kind === 'jam') { var n = op === 'HACKER' ? 2 : 1; z.slice(0, n).forEach(function (u) { u.stun = Math.max(u.stun, 1); hitUnit(s, b, u, 1, [], 'jam'); }); }
    else if (p.kind === 'safe') { var amt = op === 'FIXER' ? 4 : 2;
      [b.id].concat(b.adj).forEach(function (id) { var q = s.pos[id]; if (q && q.hp < q.max) { var h = Math.min(amt, q.max - q.hp); q.hp += h; log(s, 'heal', 'SAFE@' + b.name + ' mends ' + PTYPES[q.kind].short + '@' + bldgOf(id).name + ': +' + h, { by: 'pos', at: b.id, num: h }); } });
      SEGS.forEach(function (g) { var bk = s.blocks[g.id]; if (bk && b.reach.indexOf(g.id) >= 0 && bk.hp < bk.max) { var h = Math.min(amt, bk.max - bk.hp); bk.hp += h; log(s, 'heal', 'SAFE@' + b.name + ' mends the barricade on ' + g.name + ': +' + h, { by: 'pos', at: b.id, num: h }); } }); }
    var q2 = s.pos[b.id]; if (op === 'SAPPER' && q2 && q2.hp < q2.max) { var h2 = Math.min(2, q2.max - q2.hp); q2.hp += h2; log(s, 'heal', 'SAPPER mends ' + PTYPES[q2.kind].short + '@' + b.name + ': +' + h2, { by: 'pos', at: b.id, num: h2 }); }
  }
  /** One tick of the wave (units act, then positions). */
  function step(s) {
    if (s.phase !== 'run') return; var tk = s.tick;
    s.pending.filter(function (x) { return x.t === tk; }).forEach(function (x) { var t = UNITS[x.u];
      var u = { id: s.nextUid++, name: x.u, type: t.type, hp: t.hp, max: t.hp, dmg: t.dmg, heal: t.heal || 0, entry: x.e, node: x.e, seg: null, seg2: null, prog: 0, adv: 0, stun: 0, pull: 0, zone: null, last: null, dead: false, gone: false };
      s.units.push(u); log(s, 'land', x.u + '#' + u.id + ' (' + TYPE_NAME[u.type] + ') enters at ' + x.e + '.', { unit: u.id }); });
    s.pending = s.pending.filter(function (x) { return x.t !== tk; });
    s.units.slice().forEach(function (u) { if (!u.dead && !u.gone) unitAct(s, u); });
    for (var k in s.blocks) if (manned(s, 'blk:' + k) === 'SAPPER' && s.blocks[k].hp < s.blocks[k].max) s.blocks[k].hp = Math.min(s.blocks[k].max, s.blocks[k].hp + 2);
    BLDGS.forEach(function (b) { posAct(s, b); });
    s.tick++;
    if (s.intel <= 0) { s.intel = 0; s.over = true; s.won = false; s.phase = 'done'; log(s, 'end', 'The site falls: no intel left.'); return; }
    if (!live(s).length && !s.pending.length) endWave(s);
    else if (s.tick >= MAX_T) { live(s).forEach(function (u) { u.gone = true; s.intel--; }); s.pending = []; if (s.intel <= 0) { s.intel = 0; s.over = true; s.won = false; s.phase = 'done'; log(s, 'end', 'The site falls: no intel left.'); } else endWave(s); }
  }
  function endWave(s) {
    log(s, 'end', 'Wave ' + (s.wave + 1) + ' over after ' + s.tick + ' ticks: intel ' + s.intel + '/' + INTEL_START + '.');
    if (s.wave + 1 >= NWAVES) { s.over = true; s.won = s.intel > 0; s.phase = 'done'; log(s, 'end', s.won ? 'SITE HELD with ' + s.intel + '/' + INTEL_START + ' intel.' : 'The site falls.'); return; }
    s.wave++; s.phase = 'plan'; s.tick = 0; s.units = [];
    s.spoofs.forEach(function (p) { p.left--; });
    s.spoofs.filter(function (p) { return p.left <= 0; }).forEach(function (p) { log(s, 'spoof', 'The corp patched its maps: the false intel on ' + segOf(p.seg).name + ' has expired.'); });
    s.spoofs = s.spoofs.filter(function (p) { return p.left > 0; });
    BLDGS.forEach(function (b) { var p = s.pos[b.id]; if (p) { p.hp = Math.min(p.max, p.hp + REPAIR); p.fired = false; } });
    for (var k in s.blocks) s.blocks[k].hp = Math.min(s.blocks[k].max, s.blocks[k].hp + REPAIR);
    OP_ORDER.forEach(function (o) { if (s.ops[o].down > 0) s.ops[o].down--; });
    deal(s);
  }
  function runWave(s) { startWave(s); var g = 0; while (s.phase === 'run' && g++ < 400) step(s); }
  /** Play a whole raid from a script: per wave {plays:[[handIdx,target]...], assigns:[[op,target]...]}. */
  function playRaid(script, seed) {
    var s = newRaid(seed === undefined ? 1 : seed);
    for (var w = 0; w < NWAVES && !s.over; w++) { var sc = script[w] || {};
      (sc.plays || []).forEach(function (p) { play(s, p[0], p[1]); }); (sc.assigns || []).forEach(function (a) { assign(s, a[0], a[1]); });
      runWave(s); }
    return s;
  }
  var api = { INTEL_START: INTEL_START, PLAYS: PLAYS, NWAVES: NWAVES, PULL: PULL, SPOOF_WAVES: SPOOF_WAVES, BLOCK_HP: BLOCK_HP, TYPE_NAME: TYPE_NAME, mult: mult, counterOf: counterOf, NODES: NODES, ENTRIES: ENTRIES, SEGS: SEGS, BLDGS: BLDGS, START: START,
    PTYPES: PTYPES, CARDS: CARDS, OPS: OPS, OP_ORDER: OP_ORDER, UNITS: UNITS, WAVES: WAVES, segOf: segOf, bldgOf: bldgOf, clone: clone, newRaid: newRaid, route: route, routeTicks: routeTicks, covering: covering, targets: targets,
    play: play, undo: undo, assign: assign, legalAssign: legalAssign, manned: manned, opAt: opAt, incoming: incoming, startWave: startWave, step: step, runWave: runWave, playRaid: playRaid, cost: cost, spoofed: spoofed, blackout: blackout, passable: passable, live: live };
  [NODES, SEGS, BLDGS].forEach(function (a) { a.forEach(function (x) { Object.freeze(x); }); Object.freeze(a); }); // the real streets never change shape
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.GT = api;
})(typeof window !== 'undefined' ? window : this);
