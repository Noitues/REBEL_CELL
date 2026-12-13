// Mock E: Building Under Siege. Pure deterministic sim (no DOM, no randomness). Works in node and in the page (global SG).
(function (root) {
  'use strict';
  var BEAT = 5, PULL = 3, KO_TICKS = 6, MAX_WT = 45, INTEL_START = 5, POWER_TOTAL = 6, POWER_CAP = 3, REACTOR_BONUS = 1;
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value (x2)
  function mult(att, def) { return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }
  function counterOf(t) { for (var k in BEATS) if (BEATS[k] === t) return k; return ''; }
  function hitVal(base, m) { return Math.max(1, Math.round(base * m)); }
  var ROOMS = { ROOF: { name: 'ROOF' }, UPPER: { name: 'UPPER FLOOR' }, CORE: { name: 'SERVER CORE' }, LOBBY: { name: 'LOBBY' }, GARAGE: { name: 'GARAGE' }, POWER: { name: 'POWER ROOM' },
    OUT_R: { name: 'roof breach', out: true }, OUT_L: { name: 'lobby breach', out: true }, OUT_G: { name: 'garage breach', out: true } };
  var ROOM_ORDER = ['ROOF', 'UPPER', 'CORE', 'LOBBY', 'GARAGE', 'POWER', 'OUT_R', 'OUT_L', 'OUT_G'];
  var INNER = ['ROOF', 'UPPER', 'CORE', 'LOBBY', 'GARAGE', 'POWER'];
  // doors: id, the two rooms, max HP
  var DOORS = [{ id: 'RU', a: 'ROOF', b: 'UPPER', max: 9, name: 'roof hatch' }, { id: 'UC', a: 'UPPER', b: 'CORE', max: 9, name: 'core door (upper)' },
    { id: 'UL', a: 'UPPER', b: 'LOBBY', max: 9, name: 'stair door' }, { id: 'LG', a: 'LOBBY', b: 'GARAGE', max: 9, name: 'garage door' },
    { id: 'GC', a: 'GARAGE', b: 'CORE', max: 9, name: 'core door (garage)' }, { id: 'GP', a: 'GARAGE', b: 'POWER', max: 9, name: 'power room door' },
    { id: 'BR', a: 'OUT_R', b: 'ROOF', max: 10, name: 'roof breach' }, { id: 'BL', a: 'OUT_L', b: 'LOBBY', max: 10, name: 'lobby door' }, { id: 'BG', a: 'OUT_G', b: 'GARAGE', max: 10, name: 'garage shutter' }];
  var SYSTEMS = { turret: { name: 'TURRET', type: 'A', room: 'LOBBY', op: 'GUNNER', desc: 'shoots the lobby and its breach: 1+2 dmg per bar, +2 manned' },
    locks: { name: 'DOOR LOCKS', type: 'D', room: 'CORE', op: 'SAPPER', desc: 'every damaged door regains 1 HP per bar every 2nd tick (x2 manned)' },
    med: { name: 'MED BAY', type: 'H', room: 'UPPER', op: 'FIXER', desc: 'heals crew in the upper floor 1 per bar per tick (x2 manned)' },
    jam: { name: 'JAMMER', type: 'S', room: 'ROOF', op: 'HACKER', desc: 'stuns the toughest corp unit for 2 ticks every (5 - bars) ticks; manned: reaches every room' } };
  var SYS_ORDER = ['turret', 'locks', 'med', 'jam'];
  var OPS = { GUNNER: { name: 'GUNNER', type: 'A', hp: 10, dmg: 3, start: 'UPPER', blurb: 'ATTACK 3. Boosts the turret.' },
    SAPPER: { name: 'SAPPER', type: 'D', hp: 14, dmg: 2, start: 'UPPER', blurb: 'DEFEND 2. Repairs 3 door HP per tick in its room; boosts door locks.' },
    FIXER: { name: 'FIXER', type: 'H', hp: 10, dmg: 2, start: 'UPPER', blurb: 'HEAL 2. Heals 3 per tick in its room; boosts the med bay.' },
    HACKER: { name: 'HACKER', type: 'S', hp: 8, dmg: 2, start: 'UPPER', blurb: 'STATUS 2. Boosts the jammer: it reaches every room.' } };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  var UNITS = { GRUNT: { name: 'GRUNT', type: 'A', hp: 8, dmg: 3 }, SHIELD: { name: 'SHIELD', type: 'D', hp: 12, dmg: 2 }, MEDIC: { name: 'MEDIC', type: 'H', hp: 7, dmg: 2, heal: 2 },
    TECH: { name: 'TECH', type: 'S', hp: 6, dmg: 2 }, BRUTE: { name: 'BRUTE', type: 'A', hp: 12, dmg: 4 } };
  var ENTRY = { R: 'OUT_R', L: 'OUT_L', G: 'OUT_G' };
  var WAVES = [
    [{ t: 0, at: 'L', u: 'GRUNT' }, { t: 3, at: 'L', u: 'GRUNT' }, { t: 1, at: 'G', u: 'SHIELD' }, { t: 5, at: 'G', u: 'GRUNT' }],
    [{ t: 0, at: 'R', u: 'TECH' }, { t: 1, at: 'L', u: 'SHIELD' }, { t: 3, at: 'L', u: 'MEDIC' }, { t: 2, at: 'G', u: 'GRUNT' }, { t: 4, at: 'G', u: 'TECH' }, { t: 6, at: 'G', u: 'GRUNT' }],
    [{ t: 0, at: 'R', u: 'GRUNT' }, { t: 3, at: 'R', u: 'TECH' }, { t: 0, at: 'L', u: 'BRUTE' }, { t: 2, at: 'L', u: 'MEDIC' }, { t: 4, at: 'L', u: 'SHIELD' }, { t: 1, at: 'G', u: 'SHIELD' }, { t: 3, at: 'G', u: 'TECH' }, { t: 5, at: 'G', u: 'BRUTE' }]
  ];

  function door(s, id) { for (var i = 0; i < s.doors.length; i++) if (s.doors[i].id === id) return s.doors[i]; return null; }
  function doorsOf(s, room) { return s.doors.filter(function (d) { return d.a === room || d.b === room; }); }
  function other(d, room) { return d.a === room ? d.b : d.a; }
  function byId(s, id) { for (var i = 0; i < s.crew.length; i++) if (s.crew[i].id === id) return s.crew[i]; return null; }
  function ev(s, kind, room, text, extra) { var e = { kind: kind, tick: s.tick, wave: s.wave, room: room, text: 't' + s.tick + ' ' + text }; if (extra) for (var k in extra) e[k] = extra[k]; s.events.push(e); return e; }

  function newRaid() {
    var s = { tick: 0, wave: 0, wt: 0, intel: INTEL_START, over: false, won: false, events: [], uid: 0, pending: [], corp: [],
      power: { turret: 1, locks: 1, med: 2, jam: 2 }, doors: DOORS.map(function (d) { return { id: d.id, a: d.a, b: d.b, max: d.max, name: d.name, hp: d.max }; }),
      crew: OP_ORDER.map(function (id) { var o = OPS[id]; return { id: id, name: o.name, type: o.type, hp: o.hp, max: o.hp, dmg: o.dmg, room: o.start, dest: o.start, ko: 0 }; }) };
    startWave(s); return s;
  }
  function startWave(s) {
    s.wt = 0; s.corp = [];
    s.pending = WAVES[s.wave].map(function (w, i) { return { t: w.t, at: w.at, u: w.u, i: i }; });
    s.pending.sort(function (a, b) { return a.t - b.t || a.i - b.i; });
    ev(s, 'wave', 'ROOF', 'WAVE ' + (s.wave + 1) + ' of ' + WAVES.length + ' incoming (' + s.pending.length + ' units)');
  }
  function atBeat(s) { return !s.over && s.wt % BEAT === 0; }
  function powerUsed(s) { return SYS_ORDER.reduce(function (a, k) { return a + s.power[k]; }, 0); }
  function reactor(s) { return s.crew.some(function (q) { return q.ko === 0 && q.room === 'POWER' && q.dest === 'POWER'; }) ? REACTOR_BONUS : 0; }
  function powerCap(s) { return POWER_TOTAL + reactor(s); }
  function setPower(s, sys, bars) {
    if (!SYSTEMS[sys]) return 'unknown system';
    bars = Math.max(0, Math.min(POWER_CAP, bars)); var rest = powerUsed(s) - s.power[sys];
    if (rest + bars > powerCap(s)) return 'Only ' + powerCap(s) + ' power bars to share: lower another system first';
    s.power[sys] = bars; return '';
  }
  function bump(s, sys, dir) { return setPower(s, sys, s.power[sys] + dir); }
  // a crew member leaving the power room can drop the cap under what is allocated: strip bars from the last system until it fits
  function enforcePower(s) {
    var i = SYS_ORDER.length - 1;
    while (powerUsed(s) > powerCap(s) && i >= 0) {
      if (s.power[SYS_ORDER[i]] > 0) { s.power[SYS_ORDER[i]]--; ev(s, 'power', 'POWER', 'reactor offline: ' + SYSTEMS[SYS_ORDER[i]].name + ' loses a bar'); } else i--; }
  }
  function pathRooms(from, to) { // BFS over inner rooms (crew), neighbor order fixed
    if (from === to) return []; var prev = {}, q = [from]; prev[from] = null;
    while (q.length) {
      var c = q.shift(); if (c === to) break;
      DOORS.forEach(function (d) { var n = d.a === c ? d.b : (d.b === c ? d.a : null); if (n && !ROOMS[n].out && !(n in prev)) { prev[n] = c; q.push(n); } });
    }
    if (!(to in prev)) return null; var p = [], c2 = to; while (c2 !== from) { p.unshift(c2); c2 = prev[c2]; } return p;
  }
  function order(s, id, room) {
    var q = byId(s, id); if (!q) return 'no such operative';
    if (!ROOMS[room] || ROOMS[room].out) return 'unknown room';
    if (q.ko > 0) return q.name + ' is knocked out and cannot move';
    if (pathRooms(q.room, room) === null) return 'no way there';
    q.dest = room; return '';
  }
  function eta(s, id, room) { var q = byId(s, id), p = pathRooms(q.room, room); return p ? p.length : 0; }
  // corp route to the core: cheapest by door HP; returns the list of {door, to} hops
  function route(s, from) {
    var dist = {}, prev = {}, done = {}; ROOM_ORDER.forEach(function (r) { dist[r] = 1e9; }); dist[from] = 0;
    for (;;) {
      var best = null; ROOM_ORDER.forEach(function (r) { if (!done[r] && dist[r] < 1e9 && (best === null || dist[r] < dist[best])) best = r; });
      if (best === null || best === 'CORE') break; done[best] = true;
      s.doors.forEach(function (d) {
        if (d.a !== best && d.b !== best) return; var n = other(d, best); if (n === 'POWER' || done[n]) return;
        var c = dist[best] + 1 + d.hp; if (c < dist[n]) { dist[n] = c; prev[n] = { from: best, door: d }; } });
    }
    if (dist.CORE >= 1e9) return []; var p = [], c2 = 'CORE'; while (c2 !== from) { var pv = prev[c2]; p.unshift({ door: pv.door, to: c2 }); c2 = pv.from; } return p;
  }
  function unitsIn(s, room) { return s.corp.filter(function (u) { return !u.dead && u.room === room; }); }
  function crewIn(s, room) { return s.crew.filter(function (q) { return q.ko === 0 && q.room === room && q.dest === room; }); }
  function manned(s, sys) { var q = byId(s, SYSTEMS[sys].op); return q.ko === 0 && q.room === SYSTEMS[sys].room && q.dest === q.room; }
  function minBy(list, key) { var b = null; list.forEach(function (x) { if (b === null || key(x) < key(b)) b = x; }); return b; }
  function tag(m) { return ' x' + m + (m === 2 ? ' (counter)' : m === 0.5 ? ' (resisted)' : ''); }
  function hitUnit(s, who, whoType, base, u) {
    var m = mult(whoType, u.type), v = hitVal(base, m); u.hp -= v;
    ev(s, 'hit', u.room, who + ' hits ' + u.name + '#' + u.id + ' (' + TYPE_NAME[u.type] + '): ' + base + tag(m) + ' = ' + v, { n: v, m: m, to: 'corp' });
  }
  function hitCrew(s, u, q) {
    var m = mult(u.type, q.type), v = hitVal(u.dmg, m); q.hp -= v;
    ev(s, 'hit', q.room, u.name + '#' + u.id + ' hits ' + q.name + ' (' + TYPE_NAME[q.type] + '): ' + u.dmg + tag(m) + ' = ' + v, { n: v, m: m, to: 'crew' });
  }
  function hitDoor(s, u, d) {
    var m = mult(u.type, 'D'), v = hitVal(u.dmg, m); d.hp = Math.max(0, d.hp - v);
    ev(s, 'hit', u.room, u.name + '#' + u.id + ' hits ' + d.name + ' (DEFEND): ' + u.dmg + tag(m) + ' = ' + v, { n: v, m: m, to: 'door', door: d.id });
    if (d.hp === 0) ev(s, 'breach', u.room, d.name.toUpperCase() + ' BREACHED by ' + u.name + '#' + u.id, { door: d.id });
  }
  function step(s) {
    if (s.over) return;
    // 1. landings
    while (s.pending.length && s.pending[0].t <= s.wt) {
      var p = s.pending.shift(), ud = UNITS[p.u];
      s.corp.push({ id: ++s.uid, name: ud.name, type: ud.type, hp: ud.hp, max: ud.hp, dmg: ud.dmg, heal: ud.heal || 0, room: ENTRY[p.at], stun: 0, pull: 0, dead: false });
      ev(s, 'land', ENTRY[p.at], ud.name + '#' + s.uid + ' (' + TYPE_NAME[ud.type] + ', best counter ' + TYPE_NAME[counterOf(ud.type)] + ') lands at the ' + ROOMS[ENTRY[p.at]].name);
    }
    var alive = function () { return s.corp.filter(function (u) { return !u.dead; }); };
    // 2. systems
    var pw = s.power;
    if (pw.turret > 0) {
      var tgt = minBy(alive().filter(function (u) { return u.room === 'LOBBY' || u.room === 'OUT_L'; }), function (u) { return u.hp * 100 + u.id; });
      if (tgt) hitUnit(s, 'TURRET', 'A', 1 + 2 * pw.turret + (manned(s, 'turret') ? 2 : 0), tgt);
    }
    if (pw.locks > 0 && s.wt % 2 === 1) {
      var reg = pw.locks * (manned(s, 'locks') ? 2 : 1);
      s.doors.forEach(function (d) { if (d.hp > 0 && d.hp < d.max) { var b0 = d.hp; d.hp = Math.min(d.max, d.hp + reg); ev(s, 'fix', d.a, 'locks restore ' + d.name + ' +' + (d.hp - b0) + ' [door ' + d.hp + '/' + d.max + ']', { n: d.hp - b0 }); } });
    }
    if (pw.med > 0) {
      var mv = pw.med * (manned(s, 'med') ? 2 : 1);
      crewIn(s, 'UPPER').forEach(function (q) { if (q.hp < q.max) { var b1 = q.hp; q.hp = Math.min(q.max, q.hp + mv); ev(s, 'heal', 'UPPER', 'med bay heals ' + q.name + ' +' + (q.hp - b1) + ' = ' + q.hp + '/' + q.max, { n: q.hp - b1 }); } });
    }
    if (pw.jam > 0 && s.wt % (5 - pw.jam) === 0) {
      var big = manned(s, 'jam');
      var jt = minBy(alive().filter(function (u) { return u.stun === 0 && (big || u.room === 'ROOF' || u.room === 'OUT_R' || u.room === 'UPPER'); }), function (u) { return -u.hp * 100 + u.id; });
      if (jt) { jt.stun = 2; ev(s, 'stun', jt.room, 'JAMMER stuns ' + jt.name + '#' + jt.id + ' for 2 ticks', { n: 2 }); }
    }
    // 3. crew
    s.crew.forEach(function (q) {
      if (q.ko > 0) { q.ko--; if (q.ko === 0) { q.hp = Math.ceil(q.max * 0.6); q.room = 'UPPER'; q.dest = 'UPPER'; ev(s, 'back', 'UPPER', q.name + ' is back in the upper floor at ' + q.hp + '/' + q.max); enforcePower(s); } return; }
      if (q.room !== q.dest) { var pr = pathRooms(q.room, q.dest); if (pr && pr.length) { q.room = pr[0]; ev(s, 'move', q.room, q.name + ' moves to the ' + ROOMS[q.room].name); enforcePower(s); } return; }
      var foes = unitsIn(s, q.room); if (!foes.length) doorsOf(s, q.room).forEach(function (d) { var o = other(d, q.room); if (ROOMS[o].out) foes = foes.concat(unitsIn(s, o)); }); // shoots at its own breach point
      if (q.id === 'FIXER') {
        var hurt = minBy(crewIn(s, q.room).filter(function (x) { return x.hp < x.max; }), function (x) { return x.hp * 10 + OP_ORDER.indexOf(x.id); });
        if (hurt) { var b2 = hurt.hp; hurt.hp = Math.min(hurt.max, hurt.hp + 3); ev(s, 'heal', q.room, 'FIXER heals ' + hurt.name + ' +' + (hurt.hp - b2) + ' = ' + hurt.hp + '/' + hurt.max, { n: hurt.hp - b2 }); return; }
      }
      if (foes.length) { hitUnit(s, q.name, q.type, q.dmg, minBy(foes, function (u) { return u.hp * 100 + u.id; })); return; }
      if (q.id === 'SAPPER') {
        var dd = minBy(doorsOf(s, q.room).filter(function (d) { return d.hp < d.max; }), function (d) { return d.hp * 100 + s.doors.indexOf(d); });
        if (dd) { var b3 = dd.hp; dd.hp = Math.min(dd.max, dd.hp + 3); ev(s, 'fix', q.room, 'SAPPER repairs ' + dd.name + ' +' + (dd.hp - b3) + ' [door ' + dd.hp + '/' + dd.max + ']', { n: dd.hp - b3 }); }
      }
    });
    s.corp.forEach(function (u) { if (!u.dead && u.hp <= 0) { u.dead = true; ev(s, 'ko', u.room, u.name + '#' + u.id + ' is destroyed in the ' + ROOMS[u.room].name); } });
    // 4. corp
    s.corp.forEach(function (u) {
      if (u.dead) return;
      if (u.stun > 0) { u.stun--; ev(s, 'stunned', u.room, u.name + '#' + u.id + ' is stunned and loses its action'); return; }
      if (u.heal) {
        var al = minBy(unitsIn(s, u.room).filter(function (x) { return x.hp < x.max && x !== u; }), function (x) { return x.hp * 100 + x.id; });
        if (al) { var b4 = al.hp; al.hp = Math.min(al.max, al.hp + u.heal); ev(s, 'heal', u.room, u.name + '#' + u.id + ' heals ' + al.name + '#' + al.id + ' +' + (al.hp - b4), { n: al.hp - b4 }); return; }
      }
      var cr = crewIn(s, u.room);
      if (cr.length) { hitCrew(s, u, minBy(cr, function (q) { return q.hp * 10 + OP_ORDER.indexOf(q.id); })); return; }
      if (u.room === 'CORE') {
        u.pull++; ev(s, 'pull', 'CORE', u.name + '#' + u.id + ' pulling intel at the server core (' + u.pull + '/' + PULL + ')');
        if (u.pull >= PULL) { s.intel--; u.dead = true; ev(s, 'intel', 'CORE', u.name + '#' + u.id + ' finished pulling intel at the server core and escapes: intel -1 (' + s.intel + '/' + INTEL_START + ')'); }
        return;
      }
      var rt = route(s, u.room); if (!rt.length) return; var hop = rt[0];
      if (hop.door.hp > 0) { hitDoor(s, u, hop.door); return; }
      u.room = hop.to; ev(s, 'move', u.room, u.name + '#' + u.id + ' enters the ' + ROOMS[u.room].name);
    });
    // 5. KO / deaths from the corp phase
    s.crew.forEach(function (q) { if (q.ko === 0 && q.hp <= 0) { q.ko = KO_TICKS; q.hp = 0; q.dest = q.room; ev(s, 'ko', q.room, q.name + ' is knocked out in the ' + ROOMS[q.room].name + ' (back in ' + KO_TICKS + ' ticks)'); enforcePower(s); } });
    // 6. end checks
    s.tick++; s.wt++;
    var left = alive().length + s.pending.length;
    if (s.intel <= 0) { s.over = true; s.won = false; ev(s, 'end', 'CORE', 'The site falls: no intel left'); return; }
    if (left === 0 || s.wt >= MAX_WT) {
      if (left) { s.intel = Math.max(0, s.intel - left); alive().forEach(function (u) { u.dead = true; }); s.pending = []; ev(s, 'intel', 'CORE', left + ' stragglers drag the wave out: intel -' + left); }
      if (s.intel <= 0) { s.over = true; s.won = false; ev(s, 'end', 'CORE', 'The site falls: no intel left'); return; }
      if (s.wave >= WAVES.length - 1) { s.over = true; s.won = true; ev(s, 'end', 'CORE', 'Building held with ' + s.intel + '/' + INTEL_START + ' intel'); return; }
      repair(s); s.wave++; startWave(s);
    }
  }
  function repair(s) {
    s.doors.forEach(function (d) { d.hp = Math.min(d.max, d.hp + Math.ceil(d.max * 0.7)); });
    s.crew.forEach(function (q) { if (q.ko > 0) { q.ko = 0; q.hp = Math.ceil(q.max * 0.6); q.room = 'UPPER'; q.dest = 'UPPER'; } else q.hp = Math.min(q.max, q.hp + Math.ceil(q.max / 2)); });
    enforcePower(s);
    ev(s, 'repair', 'UPPER', 'between waves: doors regain 70% of their HP, crew regain half their HP, knocked out crew are back');
  }
  function runToBeat(s) { do { step(s); } while (!s.over && !atBeat(s)); }
  // script entries at a global tick: {tick, kind:'move', id, room} or {tick, kind:'pow', sys, bars}; issued at that beat before it resumes
  function playRaid(script) {
    var s = newRaid(), g = 0;
    while (!s.over && g++ < 200) {
      var here = script.filter(function (o) { return o.tick === s.tick; });
      here.forEach(function (o) { if (o.kind !== "pow") order(s, o.id, o.room); });
      here.filter(function (o) { return o.kind === "pow" && o.bars < s.power[o.sys]; }).forEach(function (o) { setPower(s, o.sys, o.bars); }); // lower first, then raise, so the cap never blocks a re-split
      here.filter(function (o) { return o.kind === "pow" && o.bars >= s.power[o.sys]; }).forEach(function (o) { setPower(s, o.sys, o.bars); });
      runToBeat(s);
    }
    return s;
  }
  function incoming(s) { // the whole current wave is shown ahead, with times
    return WAVES[s.wave].map(function (w) { return { t: w.t, at: w.at, u: w.u, in: Math.max(0, w.t - s.wt), landed: w.t < s.wt }; });
  }
  var api = { BEAT: BEAT, PULL: PULL, KO_TICKS: KO_TICKS, INTEL_START: INTEL_START, POWER_TOTAL: POWER_TOTAL, POWER_CAP: POWER_CAP, TYPE_NAME: TYPE_NAME, ROOMS: ROOMS, ROOM_ORDER: ROOM_ORDER, INNER: INNER,
    DOORS: DOORS, SYSTEMS: SYSTEMS, SYS_ORDER: SYS_ORDER, OPS: OPS, OP_ORDER: OP_ORDER, UNITS: UNITS, WAVES: WAVES, ENTRY: ENTRY, mult: mult, counterOf: counterOf, newRaid: newRaid, byId: byId, door: door,
    order: order, eta: eta, setPower: setPower, bump: bump, powerUsed: powerUsed, powerCap: powerCap, atBeat: atBeat, step: step, runToBeat: runToBeat, playRaid: playRaid,
    route: route, unitsIn: unitsIn, crewIn: crewIn, manned: manned, incoming: incoming, pathRooms: pathRooms };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.SG = api;
})(typeof window !== 'undefined' ? window : this);
