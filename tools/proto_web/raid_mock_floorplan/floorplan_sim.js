// Mock C: floor plan. Pure deterministic sim (no RNG, tick based). Works in node and the browser.
(function (root) {
  'use strict';
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value: DEFEND>ATTACK>HEAL>STATUS>DEFEND
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var HQ_START = 6, BREACH = 14, MAX_TICKS = 160, JAM_RANGE = 4;
  var DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]]; // E S W N
  // L-shaped 6x5 floor plan: '#' room, 'C' core room (nothing can be placed there), '.' outside.
  var GRID = ['###...', '###...', '##C###', '######', '######'];
  var W = 6, H = 5, CORE = [2, 2];
  var DOORS = [
    { id: 0, name: 'North door', entry: [1, 0], dir: 3 },
    { id: 1, name: 'East door', entry: [5, 3], dir: 0 },
    { id: 2, name: 'South door', entry: [1, 4], dir: 1 }];

  // Pieces. cells: local offsets. stars: {c: local cell, d: direction index, fx: buff for the neighbor across that edge}.
  var FX = {
    dmg: 'neighbor deals +1 damage', hp: 'neighbor gets +4 HP', regen: 'neighbor heals 1 HP every 5 ticks',
    haste: 'neighbor cooldown -1 tick', armor: 'neighbor takes 1 less per hit (min 1)'
  };
  var PIECES = {
    GUNNER:   { id: 'GUNNER', kind: 'operative', type: 'A', hp: 10, dmg: 3, cd: 4, range: 5, cells: [[0, 0], [0, 1]],
                stars: [{ c: [0, 0], d: 0, fx: 'dmg' }], ability: 'Rifle: hits the nearest door front card from up to 5 cells' },
    SAPPER:   { id: 'SAPPER', kind: 'operative', type: 'D', hp: 16, dmg: 2, cd: 5, range: 2, cells: [[0, 0], [1, 0], [0, 1], [1, 1]],
                stars: [{ c: [1, 0], d: 0, fx: 'hp' }], ability: 'Breaker: hits a door front card within 2 cells' },
    FIXER:    { id: 'FIXER', kind: 'operative', type: 'H', hp: 9, dmg: 0, cd: 5, range: 99, cells: [[0, 0], [0, 1], [1, 1]],
                stars: [{ c: [0, 0], d: 0, fx: 'regen' }], ability: 'Patch: heals the most hurt piece +3' },
    HACKER:   { id: 'HACKER', kind: 'operative', type: 'S', hp: 8, dmg: 1, cd: 6, range: 4, cells: [[0, 0]],
                stars: [{ c: [0, 0], d: 0, fx: 'haste' }], ability: 'ICE: 1 damage and the door front card loses 3 ticks of cooldown' },
    TURRET:   { id: 'TURRET', kind: 'gear', type: 'A', hp: 6, dmg: 2, cd: 3, range: 4, cells: [[0, 0]],
                stars: [], ability: 'Auto-fires at the nearest door front card within 4 cells' },
    BARRICADE:{ id: 'BARRICADE', kind: 'gear', type: 'D', hp: 14, dmg: 0, cd: 0, range: 0, cells: [[0, 0], [1, 0]],
                stars: [{ c: [0, 0], d: 3, fx: 'armor' }, { c: [1, 0], d: 3, fx: 'armor' }], ability: 'Blocks a door entry and soaks hits' },
    JAMMER:   { id: 'JAMMER', kind: 'gear', type: 'S', hp: 5, dmg: 0, cd: 0, range: 0, cells: [[0, 0]],
                stars: [], ability: 'Slows corp cards at doors within 4 cells (attack cooldown x1.5)' }
  };
  var ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER', 'TURRET', 'BARRICADE', 'JAMMER'];
  var UNITS = {
    grunt:  { id: 'grunt',  name: 'Grunt',  type: 'A', hp: 9,  dmg: 3, cd: 4, ability: '' },
    shield: { id: 'shield', name: 'Shield', type: 'D', hp: 14, dmg: 2, cd: 5, ability: '' },
    medic:  { id: 'medic',  name: 'Medic',  type: 'H', hp: 6,  dmg: 1, cd: 5, ability: 'Heals its door front card +2 every 6 ticks' },
    jammer: { id: 'jammer', name: 'Jammer', type: 'S', hp: 6,  dmg: 2, cd: 5, ability: 'Its hits also freeze the target 2 ticks' }
  };
  var WAVES = [
    [['grunt', 'grunt'], ['shield'], ['grunt', 'medic']],
    [['grunt', 'jammer', 'grunt'], ['grunt', 'grunt', 'shield'], ['shield', 'medic', 'grunt']],
    [['shield', 'grunt', 'medic', 'grunt'], ['jammer', 'grunt', 'grunt'], ['grunt', 'shield', 'jammer']]
  ];

  function mult(att, def) { return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }
  function dist(a, b) { return Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]); }
  function valid(x, y) { return x >= 0 && y >= 0 && x < W && y < H && GRID[y].charAt(x) === '#'; }

  // Rotated, normalized shape (bounding box at 0,0). rot = quarter turns clockwise.
  function shape(id, rot) {
    var P = PIECES[id], cells = P.cells.map(function (c) { return [c[0], c[1]]; });
    var stars = P.stars.map(function (s) { return { c: [s.c[0], s.c[1]], d: s.d, fx: s.fx }; });
    for (var r = 0; r < ((rot % 4) + 4) % 4; r++) {
      cells = cells.map(function (c) { return [-c[1], c[0]]; });
      stars = stars.map(function (s) { return { c: [-s.c[1], s.c[0]], d: (s.d + 1) % 4, fx: s.fx }; });
    }
    var mx = Math.min.apply(null, cells.map(function (c) { return c[0]; })), my = Math.min.apply(null, cells.map(function (c) { return c[1]; }));
    cells = cells.map(function (c) { return [c[0] - mx, c[1] - my]; });
    stars = stars.map(function (s) { return { c: [s.c[0] - mx, s.c[1] - my], d: s.d, fx: s.fx }; });
    return { cells: cells, stars: stars };
  }
  // Absolute cells + stars of a placement {x,y,rot} (x,y = top-left of the bounding box).
  function placed(id, p) {
    var s = shape(id, p.rot);
    return { cells: s.cells.map(function (c) { return [c[0] + p.x, c[1] + p.y]; }),
             stars: s.stars.map(function (t) { return { c: [t.c[0] + p.x, t.c[1] + p.y], d: t.d, fx: t.fx }; }) };
  }
  // Can this piece go here, given the other placed pieces? Returns '' if fine else the reason.
  function whyNot(id, p, plan) {
    var cells = placed(id, p).cells, k;
    for (k = 0; k < cells.length; k++) {
      if (!valid(cells[k][0], cells[k][1])) return 'outside the floor plan or on the core room';
    }
    for (var oid in plan) {
      if (oid === id) continue;
      var oc = placed(oid, plan[oid]).cells;
      for (k = 0; k < cells.length; k++) for (var j = 0; j < oc.length; j++) {
        if (cells[k][0] === oc[j][0] && cells[k][1] === oc[j][1]) return 'overlaps ' + oid;
      }
    }
    return '';
  }
  function ownerAt(plan, x, y, skipId) {
    for (var i = 0; i < ORDER.length; i++) {
      var id = ORDER[i]; if (!plan[id] || id === skipId) continue;
      var cs = placed(id, plan[id]).cells;
      for (var k = 0; k < cs.length; k++) if (cs[k][0] === x && cs[k][1] === y) return id;
    }
    return null;
  }
  // Star links: every star whose neighbor cell holds another placed piece buffs that piece.
  function links(plan) {
    var out = [];
    ORDER.forEach(function (id) {
      if (!plan[id]) return;
      placed(id, plan[id]).stars.forEach(function (s) {
        var nx = s.c[0] + DIRS[s.d][0], ny = s.c[1] + DIRS[s.d][1];
        var to = ownerAt(plan, nx, ny, id);
        out.push({ from: id, to: to, fx: s.fx, c: s.c, d: s.d, active: !!to });
      });
    });
    return out;
  }

  function newRaid() { return { hq: HQ_START, wave: 0, over: false, won: false, resting: [], history: [] }; }

  function mkPiece(id, p) {
    var P = PIECES[id], pl = placed(id, p);
    return { id: id, kind: P.kind, type: P.type, hp: P.hp, max: P.hp, dmg: P.dmg, cd: P.cd, range: P.range, cdc: 0, delay: 0,
             cells: pl.cells, alive: true, buf: { dmg: 0, hp: 0, regen: 0, haste: 0, armor: 0 }, ability: P.ability };
  }
  function mkCard(uid, n) {
    var U = UNITS[uid];
    return { uid: n, id: uid, name: U.name, type: U.type, hp: U.hp, max: U.hp, dmg: U.dmg, cd: U.cd, cdc: 0, hcd: 0, delay: 0, ability: U.ability, alive: true };
  }

  // Start a wave from a plan {PIECEID: {x,y,rot}}. Throws on an invalid or resting piece.
  function startWave(raid, plan) {
    if (raid.over) throw new Error('raid is over');
    var ids = Object.keys(plan);
    ids.forEach(function (id) {
      if (!PIECES[id]) throw new Error('unknown piece ' + id);
      if (raid.resting.indexOf(id) >= 0) throw new Error(id + ' is resting this wave');
      var why = whyNot(id, plan[id], plan); if (why) throw new Error(id + ': ' + why);
    });
    var pieces = ORDER.filter(function (id) { return plan[id]; }).map(function (id) { return mkPiece(id, plan[id]); });
    var byId = {}; pieces.forEach(function (p) { byId[p.id] = p; });
    links(plan).forEach(function (l) {
      if (!l.to) return; var b = byId[l.to].buf;
      if (l.fx === 'dmg') b.dmg += 1; else if (l.fx === 'hp') { b.hp += 4; byId[l.to].hp += 4; byId[l.to].max += 4; }
      else if (l.fx === 'regen') b.regen += 1; else if (l.fx === 'haste') b.haste += 1; else if (l.fx === 'armor') b.armor += 1;
    });
    var n = 0;
    var doors = WAVES[raid.wave].map(function (q, i) { return { id: i, queue: q.map(function (u) { return mkCard(u, n++); }), bar: 0, blocked: false, slowed: false }; });
    return { raid: raid, plan: plan, pieces: pieces, byId: byId, doors: doors, tick: 0, over: false, events: [], intelLost: 0, ko: [] };
  }

  function effCd(p) { return Math.max(2, p.cd - p.buf.haste); }
  function nearestPiece(w, entry) {
    var best = null, bd = 1e9;
    w.pieces.forEach(function (p) { if (!p.alive) return; p.cells.forEach(function (c) { var d = dist(c, entry); if (d < bd) { bd = d; best = p; } }); });
    return best;
  }
  function pieceDist(p, entry) { var bd = 1e9; p.cells.forEach(function (c) { var d = dist(c, entry); if (d < bd) bd = d; }); return bd; }

  // Advance one tick. Returns the events of this tick (each has kind, text, and for hits: src, dst, n).
  function step(w) {
    if (w.over) return [];
    w.tick++; var t = w.tick, evs = [];
    function ev(kind, text, x) { var e = x || {}; e.kind = kind; e.text = 't' + t + ' ' + text; e.t = t; evs.push(e); w.events.push(e); return e; }
    // regen from FIXER stars
    if (t % 5 === 0) w.pieces.forEach(function (q) {
      if (q.alive && q.buf.regen > 0 && q.hp < q.max) { q.hp = Math.min(q.max, q.hp + q.buf.regen); ev('heal', q.id + ' regen +' + q.buf.regen + ' (FIXER star)', { dst: q.id, n: q.buf.regen, team: 'op' }); }
    });
    // pieces act
    w.pieces.forEach(function (a) {
      if (!a.alive || a.cd === 0) return;
      if (a.delay > 0) { a.delay--; return; }
      var ec = effCd(a); a.cdc = Math.min(ec, a.cdc + 1);
      if (a.cdc < ec) return;
      if (a.id === 'FIXER') {
        var tgt = null; w.pieces.forEach(function (q) { if (q.alive && q.hp < q.max && (!tgt || q.hp / q.max < tgt.hp / tgt.max)) tgt = q; });
        if (!tgt) return;
        var h = Math.min(3, tgt.max - tgt.hp); tgt.hp += h; a.cdc = 0;
        ev('heal', 'FIXER patches ' + tgt.id + ' +' + h, { src: a.id, dst: tgt.id, n: h, team: 'op' }); return;
      }
      var door = null, dd = 1e9;
      w.doors.forEach(function (dr) { if (!dr.queue.length) return; var x = pieceDist(a, DOORS[dr.id].entry); if (x <= a.range && x < dd) { dd = x; door = dr; } });
      if (!door) return;
      var c = door.queue[0], base = a.dmg + a.buf.dmg, m = mult(a.type, c.type);
      var dmg = Math.max(1, Math.ceil(base * m)); c.hp -= dmg; a.cdc = 0;
      var extra = '';
      if (a.id === 'HACKER') { c.delay += 3; extra = ' and freezes it 3 ticks'; }
      ev('hit', a.id + ' hits ' + c.name + ' (' + DOORS[door.id].name.split(' ')[0] + '): ' + base + (a.buf.dmg ? ' (incl. +' + a.buf.dmg + ' star)' : '') +
         ' x' + m + (m === 2 ? ' (counter)' : m === 0.5 ? ' (resisted)' : '') + ' = ' + dmg + extra,
         { src: a.id, dst: 'c' + c.uid, door: door.id, n: dmg, mult: m, team: 'op' });
    });
    // corp acts
    w.doors.forEach(function (dr) {
      var entry = DOORS[dr.id].entry;
      dr.slowed = w.pieces.some(function (q) { return q.alive && q.id === 'JAMMER' && pieceDist(q, entry) <= JAM_RANGE; });
      dr.queue.forEach(function (c, qi) {
        if (!c.alive) return;
        if (c.id === 'medic') {
          c.hcd++;
          if (c.hcd >= 6) { var f = dr.queue[0]; if (f.hp < f.max) { var h = Math.min(2, f.max - f.hp); f.hp += h; c.hcd = 0; ev('heal', 'Medic heals ' + f.name + ' +' + h, { src: 'c' + c.uid, dst: 'c' + f.uid, n: h, team: 'corp', door: dr.id }); } }
        }
        if (qi !== 0) return;
        if (c.delay > 0) { c.delay--; return; }
        var ec = dr.slowed ? Math.ceil(c.cd * 1.5) : c.cd;
        c.cdc = Math.min(ec, c.cdc + 1);
        if (c.cdc < ec) return;
        var tg = nearestPiece(w, entry); if (!tg) return;
        c.cdc = 0;
        var m = mult(c.type, tg.type), dmg = Math.max(1, Math.ceil(c.dmg * m)), arm = 0;
        if (tg.buf.armor > 0) { dmg = Math.max(1, dmg - tg.buf.armor); arm = tg.buf.armor; }
        tg.hp -= dmg;
        var extra = '';
        if (c.id === 'jammer') { tg.delay += 2; extra = ' and freezes it 2 ticks'; }
        ev('hit', c.name + ' (' + DOORS[dr.id].name.split(' ')[0] + ') hits ' + tg.id + ': ' + c.dmg + ' x' + m + (m === 2 ? ' (counter)' : m === 0.5 ? ' (resisted)' : '') +
           (arm ? ' -' + arm + ' (barricade star)' : '') + ' = ' + dmg + extra, { src: 'c' + c.uid, dst: tg.id, door: dr.id, n: dmg, mult: m, team: 'corp' });
      });
    });
    // deaths
    w.pieces.forEach(function (q) { if (q.alive && q.hp <= 0) { q.alive = false; q.hp = 0; w.ko.push(q.id); ev('ko', q.id + ' is knocked out (rests next wave)', { dst: q.id }); } });
    w.doors.forEach(function (dr) {
      var before = dr.queue.length;
      dr.queue = dr.queue.filter(function (c) { if (c.hp <= 0) { c.alive = false; ev('ko', c.name + ' (' + DOORS[dr.id].name.split(' ')[0] + ') is down', { dst: 'c' + c.uid }); return false; } return true; });
      if (dr.queue.length !== before) dr.bar = 0;
    });
    // breach: the front card pushes toward the core room unless a piece stands on the entry cell
    w.doors.forEach(function (dr) {
      if (!dr.queue.length) { dr.blocked = false; return; }
      var entry = DOORS[dr.id].entry;
      dr.blocked = w.pieces.some(function (q) { return q.alive && q.cells.some(function (c) { return c[0] === entry[0] && c[1] === entry[1]; }); });
      dr.bar += dr.blocked ? 1 : 3; // a piece on the entry cell slows the push to a third, it does not stop it
      if (dr.bar >= BREACH * 3) {
        var c = dr.queue.shift(); dr.bar = 0; w.raid.hq = Math.max(0, w.raid.hq - 1); w.intelLost++;
        ev('intel', c.name + ' (' + DOORS[dr.id].name.split(' ')[0] + ') reaches the core room: intel -1 (' + w.raid.hq + ' left)', { dst: 'c' + c.uid, door: dr.id });
      }
    });
    var left = 0; w.doors.forEach(function (dr) { left += dr.queue.length; });
    if (w.raid.hq <= 0 || left === 0 || t >= MAX_TICKS) {
      if (left > 0 && w.raid.hq > 0) {
        w.doors.forEach(function (dr) { dr.queue.forEach(function (c) { if (w.raid.hq > 0) { w.raid.hq--; w.intelLost++; ev('intel', c.name + ' swarms in at the end: intel -1', { dst: 'c' + c.uid }); } }); dr.queue = []; });
      }
      w.over = true;
      var r = w.raid; r.history.push({ wave: r.wave + 1, intelLost: w.intelLost, ticks: t, ko: w.ko.slice() });
      r.resting = w.ko.slice(); r.wave++;
      if (r.hq <= 0) { r.over = true; r.won = false; } else if (r.wave >= WAVES.length) { r.over = true; r.won = true; }
      ev('end', 'Wave ' + r.wave + ' over after ' + t + ' ticks. Intel ' + r.hq + '/' + HQ_START + (r.over ? (r.won ? '. SITE HELD.' : '. SITE FALLS.') : ''));
    }
    return evs;
  }
  function playWave(raid, plan) { var w = startWave(raid, plan); while (!w.over) step(w); return w; }
  function playRaid(plan) { var raid = newRaid(), ws = []; while (!raid.over) { var pl = {}; for (var id in plan) if (raid.resting.indexOf(id) < 0) pl[id] = plan[id]; ws.push(playWave(raid, pl)); } return { raid: raid, waves: ws }; }

  var api = { BEATS: BEATS, TYPE_NAME: TYPE_NAME, HQ_START: HQ_START, BREACH: BREACH, MAX_TICKS: MAX_TICKS, GRID: GRID, W: W, H: H, CORE: CORE, DOORS: DOORS, PIECES: PIECES, ORDER: ORDER,
    UNITS: UNITS, WAVES: WAVES, FX: FX, DIRS: DIRS, mult: mult, shape: shape, placed: placed, whyNot: whyNot, ownerAt: ownerAt, links: links, valid: valid,
    newRaid: newRaid, startWave: startWave, step: step, playWave: playWave, playRaid: playRaid, effCd: effCd };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.FloorSim = api;
})(typeof window !== 'undefined' ? window : this);
