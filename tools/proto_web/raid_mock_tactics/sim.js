// Mock B: Into the Breach-lite raid sim. Pure, deterministic, no DOM. Works in node and in the browser.
(function (root) {
'use strict';

// ---- tuning levers (all numbers live here) ----
var CFG = {
  W: 10, H: 10, TURNS: 8, HQ: 6, MOVE: 2,
  BLOCK: { x0: 3, y0: 3, x1: 6, y1: 6 },            // the site block (walls)
  CARS: [[2, 7], [7, 2]],                            // parked cars (walls, push targets)
  SPOTS: [[2, 4], [5, 2], [7, 5]],                   // intel spots on the block edge
  START: [[3, 8], [4, 8], [5, 8], [6, 8]],
  OPS: {
    gunner: { hp: 4, name: 'GUNNER', type: 'ATTACK' },
    sapper: { hp: 4, name: 'SAPPER', type: 'DEFEND' },
    hacker: { hp: 3, name: 'HACKER', type: 'STATUS' },
    fixer:  { hp: 3, name: 'FIXER',  type: 'HEAL' }
  },
  ORDER: ['gunner', 'sapper', 'hacker', 'fixer'],
  GUNNER_DMG: 3, GUNNER_RANGE: 3, SHOT_DMG: 1, SHOT_RANGE: 2,
  BARRICADE_HP: 2, BARRICADE_RANGE: 2,
  HACK_RANGE: 3, COLLIDE_DMG: 1,
  HEAL_OP: 2, HEAL_RANGE: 2,
  UNITS: {
    grunt:  { hp: 3, move: 2, dmg: 1, letter: 'G' },
    rusher: { hp: 2, move: 3, dmg: 1, letter: 'R' },
    heavy:  { hp: 5, move: 1, dmg: 2, letter: 'H' }
  },
  // units that arrive at the end of turn t (shown one turn ahead); index 0 = on the board at start
  WAVES: [
    ['grunt'], [], ['rusher'], ['grunt'], ['heavy'], ['grunt'], ['rusher', 'grunt'], []
  ]
};
var DIRS = [[0, -1], [1, 0], [0, 1], [-1, 0]]; // N E S W, fixed order for ties

function K(x, y) { return x + ',' + y; }
function clone(o) { return JSON.parse(JSON.stringify(o)); }

function rnd(s) { // mulberry32 on s.rng; used only to lay out the entry schedule
  s.rng = (s.rng + 0x6D2B79F5) >>> 0;
  var t = s.rng;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}

function entryCells() {
  var c = [], i;
  for (i = 1; i <= 8; i++) { c.push([i, 0]); }
  for (i = 1; i <= 8; i++) { c.push([0, i]); c.push([9, i]); }
  return c;
}

function newState(seed) {
  var s = { seed: seed, rng: seed >>> 0, turn: 1, hq: CFG.HQ, over: null, nextId: 1,
    walls: {}, units: [], bars: [], ops: [], spawns: [], log: [], events: [] };
  var x, y;
  for (x = CFG.BLOCK.x0; x <= CFG.BLOCK.x1; x++) for (y = CFG.BLOCK.y0; y <= CFG.BLOCK.y1; y++) s.walls[K(x, y)] = 1;
  CFG.CARS.forEach(function (c) { s.walls[K(c[0], c[1])] = 1; });
  CFG.ORDER.forEach(function (id, i) {
    s.ops.push({ id: id, hp: CFG.OPS[id].hp, max: CFG.OPS[id].hp, pos: CFG.START[i].slice(), moved: false, acted: false, down: false });
  });
  var ents = entryCells(), used = {};
  CFG.WAVES.forEach(function (w, t) {
    w.forEach(function (type) {
      var c, n = 0;
      do { c = ents[Math.floor(rnd(s) * ents.length)]; n++; } while (used[K(c[0], c[1]) + ':' + (t % 2)] && n < 20);
      used[K(c[0], c[1]) + ':' + (t % 2)] = 1;
      s.spawns.push({ t: t, type: type, cell: c });
    });
  });
  spawnAt(s, 0);
  plan(s);
  return s;
}

// ---- lookups ----
function inb(x, y) { return x >= 0 && y >= 0 && x < CFG.W && y < CFG.H; }
function isWall(s, x, y) { return !inb(x, y) || !!s.walls[K(x, y)]; }
function unitAt(s, x, y) { for (var i = 0; i < s.units.length; i++) { var u = s.units[i]; if (u.pos[0] === x && u.pos[1] === y) return u; } return null; }
function opAt(s, x, y) { for (var i = 0; i < s.ops.length; i++) { var o = s.ops[i]; if (!o.down && o.pos[0] === x && o.pos[1] === y) return o; } return null; }
function barAt(s, x, y) { for (var i = 0; i < s.bars.length; i++) { var b = s.bars[i]; if (b.pos[0] === x && b.pos[1] === y) return b; } return null; }
function spotAt(x, y) { for (var i = 0; i < CFG.SPOTS.length; i++) if (CFG.SPOTS[i][0] === x && CFG.SPOTS[i][1] === y) return i; return -1; }
function free(s, x, y) { return !isWall(s, x, y) && !unitAt(s, x, y) && !opAt(s, x, y) && !barAt(s, x, y); }
function man(a, b) { return Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]); }
function ev(s, e) { s.events.push(e); }
function say(s, t) { s.log.push('T' + s.turn + ' ' + t); }

// ---- spawns ----
function spawnAt(s, t) {
  s.spawns.forEach(function (sp) {
    if (sp.t !== t) return;
    var c = sp.cell, q = [c], seen = {}, found = null;
    seen[K(c[0], c[1])] = 1;
    while (q.length && !found) { // nearest free cell to the telegraphed entry, fixed neighbor order
      var cur = q.shift();
      if (free(s, cur[0], cur[1])) { found = cur; break; }
      DIRS.forEach(function (d) {
        var nx = cur[0] + d[0], ny = cur[1] + d[1];
        if (inb(nx, ny) && !seen[K(nx, ny)]) { seen[K(nx, ny)] = 1; q.push([nx, ny]); }
      });
    }
    var def = CFG.UNITS[sp.type];
    s.units.push({ id: s.nextId++, type: sp.type, hp: def.hp, max: def.hp, pos: found.slice(), stunned: false, displaced: false, intent: null });
    ev(s, { k: 'spawn', cell: found, type: sp.type });
  });
}

// ---- corp intent planning ----
function bfsPath(s, from, to) { // walls only; fixed neighbor order
  var q = [from], par = {}, key = K(from[0], from[1]);
  par[key] = null;
  while (q.length) {
    var cur = q.shift();
    if (cur[0] === to[0] && cur[1] === to[1]) break;
    for (var i = 0; i < 4; i++) {
      var nx = cur[0] + DIRS[i][0], ny = cur[1] + DIRS[i][1], nk = K(nx, ny);
      if (isWall(s, nx, ny) || nk in par) continue;
      par[nk] = cur; q.push([nx, ny]);
    }
  }
  var path = [], c = to;
  if (!(K(to[0], to[1]) in par)) return null;
  while (c && !(c[0] === from[0] && c[1] === from[1])) { path.unshift(c); c = par[K(c[0], c[1])]; }
  return path;
}

function planUnit(s, u) {
  var def = CFG.UNITS[u.type];
  if (spotAt(u.pos[0], u.pos[1]) >= 0) return { to: u.pos.slice(), path: [], attack: null, dmg: def.dmg, pull: true };
  var best = null, bestLen = 1e9;
  CFG.SPOTS.forEach(function (sp, i) {
    var occ = unitAt(s, sp[0], sp[1]);
    var p = bfsPath(s, u.pos, sp);
    if (!p) return;
    var len = p.length + (occ && occ !== u ? 100 : 0);
    if (len < bestLen) { bestLen = len; best = p; }
  });
  var cur = u.pos.slice(), path = [], attack = null;
  if (best) {
    for (var i = 0; i < best.length && i < def.move; i++) {
      var c = best[i];
      if (barAt(s, c[0], c[1]) || opAt(s, c[0], c[1])) { attack = c.slice(); break; }
      if (unitAt(s, c[0], c[1])) break;
      cur = c.slice(); path.push(c.slice());
    }
  }
  var pull = spotAt(cur[0], cur[1]) >= 0;
  if (!attack && !pull) {
    var tgt = null;
    DIRS.forEach(function (d) {
      var o = opAt(s, cur[0] + d[0], cur[1] + d[1]);
      if (o && (!tgt || o.hp < tgt.hp)) tgt = o;
    });
    if (tgt) attack = tgt.pos.slice();
  }
  if (pull) attack = null;
  return { to: cur, path: path, attack: attack, dmg: def.dmg, pull: pull };
}

function plan(s) {
  s.units.forEach(function (u) { u.intent = planUnit(s, u); u.displaced = false; });
}

// ---- damage helpers ----
function hurtUnit(s, u, n, why) {
  u.hp -= n;
  ev(s, { k: 'hit', cell: u.pos.slice(), amt: n, on: 'unit' });
  say(s, u.type.toUpperCase() + ' -' + n + ' (' + why + ')');
  if (u.hp <= 0) {
    s.units.splice(s.units.indexOf(u), 1);
    ev(s, { k: 'kill', cell: u.pos.slice() });
    say(s, u.type.toUpperCase() + ' destroyed');
  }
}
function hurtBar(s, b, n, why) {
  b.hp -= n;
  ev(s, { k: 'hit', cell: b.pos.slice(), amt: n, on: 'bar' });
  say(s, 'barricade -' + n + ' (' + why + ')');
  if (b.hp <= 0) { s.bars.splice(s.bars.indexOf(b), 1); say(s, 'barricade falls'); }
}
function hurtOp(s, o, n, why) {
  o.hp -= n;
  ev(s, { k: 'hit', cell: o.pos.slice(), amt: n, on: 'op' });
  say(s, CFG.OPS[o.id].name + ' -' + n + ' (' + why + ')');
  if (o.hp <= 0) { o.hp = 0; o.down = true; say(s, CFG.OPS[o.id].name + ' is down'); }
}

// ---- player actions ----
function liveOp(s, id) { for (var i = 0; i < s.ops.length; i++) if (s.ops[i].id === id && !s.ops[i].down) return s.ops[i]; return null; }

/** Cells the operative may move to (up to MOVE steps through free cells), including the current cell. */
function reach(s, id) {
  var o = liveOp(s, id);
  if (!o || o.moved || o.acted || s.over) return [];
  var out = [o.pos.slice()], seen = {}, q = [[o.pos[0], o.pos[1], 0]];
  seen[K(o.pos[0], o.pos[1])] = 1;
  while (q.length) {
    var c = q.shift();
    if (c[2] >= CFG.MOVE) continue;
    DIRS.forEach(function (d) {
      var nx = c[0] + d[0], ny = c[1] + d[1], k = K(nx, ny);
      if (seen[k] || !free(s, nx, ny)) return;
      seen[k] = 1; out.push([nx, ny]); q.push([nx, ny, c[2] + 1]);
    });
  }
  return out;
}

function lineHit(s, o, dir, range) { // first thing in a straight line
  for (var i = 1; i <= range; i++) {
    var x = o.pos[0] + dir[0] * i, y = o.pos[1] + dir[1] * i;
    if (isWall(s, x, y) || barAt(s, x, y) || opAt(s, x, y)) return null;
    var u = unitAt(s, x, y);
    if (u) return u;
  }
  return null;
}

function pushDir(o, u) {
  var dx = u.pos[0] - o.pos[0], dy = u.pos[1] - o.pos[1];
  if (Math.abs(dx) >= Math.abs(dy)) return [dx >= 0 ? 1 : -1, 0];
  return [0, dy >= 0 ? 1 : -1];
}

/** Previewed outcome of a push: { to, collide } so the UI can show the exact number before the click. */
function pushPreview(s, o, u) {
  var d = pushDir(o, u), nx = u.pos[0] + d[0], ny = u.pos[1] + d[1];
  if (free(s, nx, ny)) return { to: [nx, ny], collide: 0, with: null };
  var other = unitAt(s, nx, ny), b = barAt(s, nx, ny);
  return { to: null, collide: CFG.COLLIDE_DMG, with: other ? 'unit' : b ? 'barricade' : opAt(s, nx, ny) ? 'operative' : 'wall', cell: [nx, ny] };
}

/** Legal targets for one action kind: shot, role (gunner/sapper/fixer), push / stun (hacker). Each: {cell, text}. */
function targets(s, id, kind) {
  var o = liveOp(s, id), out = [];
  if (!o || o.acted || s.over) return out;
  var isGun = (id === 'gunner' && kind === 'role');
  if (kind === 'shot' || isGun) {
    var dmg = isGun ? CFG.GUNNER_DMG : CFG.SHOT_DMG, rng = isGun ? CFG.GUNNER_RANGE : CFG.SHOT_RANGE;
    DIRS.forEach(function (d) {
      var u = lineHit(s, o, d, rng);
      if (u) out.push({ cell: u.pos.slice(), text: '-' + Math.min(dmg, u.hp) + (u.hp <= dmg ? ' KILL' : '') });
    });
  } else if (id === 'sapper' && kind === 'role') {
    for (var x = 0; x < CFG.W; x++) for (var y = 0; y < CFG.H; y++) {
      if (man(o.pos, [x, y]) <= CFG.BARRICADE_RANGE && free(s, x, y)) out.push({ cell: [x, y], text: 'wall ' + CFG.BARRICADE_HP });
    }
  } else if (id === 'hacker' && (kind === 'push' || kind === 'stun')) {
    s.units.forEach(function (u) {
      if (man(o.pos, u.pos) > CFG.HACK_RANGE) return;
      if (kind === 'stun') { out.push({ cell: u.pos.slice(), text: 'STUN' }); return; }
      var p = pushPreview(s, o, u);
      out.push({ cell: u.pos.slice(), text: p.to ? 'push' : 'crash -' + p.collide + (p.with === 'unit' ? ' x2' : '') });
    });
  } else if (id === 'fixer' && kind === 'role') {
    s.ops.forEach(function (t) {
      if (t.down || t.hp >= t.max || man(o.pos, t.pos) > CFG.HEAL_RANGE) return;
      out.push({ cell: t.pos.slice(), text: '+' + Math.min(CFG.HEAL_OP, t.max - t.hp) });
    });
    s.bars.forEach(function (b) {
      if (b.hp >= CFG.BARRICADE_HP || man(o.pos, b.pos) > CFG.HEAL_RANGE) return;
      out.push({ cell: b.pos.slice(), text: 'wall ' + CFG.BARRICADE_HP });
    });
  }
  return out;
}

function move(s, id, cell) {
  var o = liveOp(s, id);
  if (!o) return false;
  var ok = reach(s, id).some(function (c) { return c[0] === cell[0] && c[1] === cell[1]; });
  if (!ok) return false;
  o.pos = cell.slice(); o.moved = true;
  return true;
}

function act(s, id, kind, cell) {
  var o = liveOp(s, id);
  if (!o) return false;
  var t = targets(s, id, kind).filter(function (q) { return q.cell[0] === cell[0] && q.cell[1] === cell[1]; })[0];
  if (!t) return false;
  var u = unitAt(s, cell[0], cell[1]), nm = CFG.OPS[id].name + ' ';
  if (kind === 'shot' || (id === 'gunner' && kind === 'role')) {
    hurtUnit(s, u, kind === 'shot' ? CFG.SHOT_DMG : CFG.GUNNER_DMG, nm + (kind === 'shot' ? 'shot' : 'attack'));
  } else if (id === 'sapper') {
    s.bars.push({ pos: cell.slice(), hp: CFG.BARRICADE_HP });
    ev(s, { k: 'bar', cell: cell.slice() }); say(s, nm + 'drops a barricade');
  } else if (kind === 'stun') {
    u.stunned = true; ev(s, { k: 'stun', cell: u.pos.slice() }); say(s, nm + 'stuns ' + u.type.toUpperCase());
  } else if (kind === 'push') {
    var p = pushPreview(s, o, u);
    if (p.to) { u.pos = p.to; u.displaced = true; say(s, nm + 'pushes ' + u.type.toUpperCase()); }
    else {
      say(s, nm + 'slams ' + u.type.toUpperCase() + ' into ' + (p.with === 'operative' ? 'an ' : 'a ') + p.with);
      var other = unitAt(s, p.cell[0], p.cell[1]), b = barAt(s, p.cell[0], p.cell[1]);
      var self = u;
      if (other) hurtUnit(s, other, CFG.COLLIDE_DMG, 'collision');
      if (b) hurtBar(s, b, CFG.COLLIDE_DMG, 'collision');
      if (s.units.indexOf(self) >= 0) hurtUnit(s, self, CFG.COLLIDE_DMG, 'collision');
    }
  } else if (id === 'fixer') {
    var tgt = opAt(s, cell[0], cell[1]), br = barAt(s, cell[0], cell[1]);
    if (tgt) { var h = Math.min(CFG.HEAL_OP, tgt.max - tgt.hp); tgt.hp += h; ev(s, { k: 'heal', cell: cell.slice(), amt: h }); say(s, nm + 'heals ' + CFG.OPS[tgt.id].name + ' +' + h); }
    else if (br) { br.hp = CFG.BARRICADE_HP; ev(s, { k: 'heal', cell: cell.slice(), amt: 0 }); say(s, nm + 'repairs the barricade'); }
  }
  o.acted = true; o.moved = true;
  return true;
}

// ---- corp phase ----
function execUnit(s, u) {
  if (s.units.indexOf(u) < 0) return;
  var nm = u.type.toUpperCase();
  if (u.stunned) { say(s, nm + ' is stunned, intent cancelled'); u.stunned = false; return; }
  var it = u.intent;
  if (u.displaced) { it = planUnit(s, u); say(s, nm + ' was pushed and re-aims'); }
  var i;
  for (i = 0; i < it.path.length; i++) {
    var c = it.path[i];
    if (!free(s, c[0], c[1])) break;
    u.pos = c.slice();
  }
  if (it.pull && spotAt(u.pos[0], u.pos[1]) >= 0) {
    s.hq -= 1; ev(s, { k: 'intel', cell: u.pos.slice() }); say(s, nm + ' pulls intel, HQ -1');
    return;
  }
  if (it.attack && man(u.pos, it.attack) === 1) {
    var o = opAt(s, it.attack[0], it.attack[1]), b = barAt(s, it.attack[0], it.attack[1]);
    if (o) hurtOp(s, o, it.dmg, nm + ' attack');
    else if (b) hurtBar(s, b, it.dmg, nm + ' attack');
    else say(s, nm + ' swings at nothing');
  }
}

/** End the player phase: corp executes shown intents in unit id order, new units arrive, next turn is planned. */
function endTurn(s) {
  if (s.over) return;
  s.events = [];
  s.units.slice().sort(function (a, b) { return a.id - b.id; }).forEach(function (u) { execUnit(s, u); });
  spawnAt(s, s.turn);
  if (s.hq <= 0) { s.hq = 0; s.over = 'lost'; say(s, 'SITE FALLS: intel gone'); return; }
  if (s.ops.every(function (o) { return o.down; })) { s.over = 'lost'; say(s, 'SITE FALLS: crew down'); return; }
  if (s.turn >= CFG.TURNS) { s.over = 'held'; say(s, 'SITE HELD'); return; }
  s.turn++;
  s.ops.forEach(function (o) { o.moved = false; o.acted = false; });
  plan(s);
}

// ---- game wrapper with undo inside a turn ----
function Game(seed) { this.s = newState(seed); this.hist = []; this.cmds = []; }
Game.prototype.do = function (c) {
  var s = this.s, snap = clone(s), ok = false;
  if (c.c === 'move') ok = move(s, c.op, c.cell);
  else if (c.c === 'act') ok = act(s, c.op, c.kind, c.cell);
  else if (c.c === 'end') { ok = !s.over; if (ok) { endTurn(s); this.hist = []; this.cmds.push(c); return true; } }
  if (ok) { this.hist.push(snap); this.cmds.push(c); }
  return ok;
};
Game.prototype.undo = function () {
  if (!this.hist.length) return false;
  this.s = this.hist.pop(); this.cmds.pop();
  return true;
};
function hash(s) { // small stable digest of the final state
  var str = JSON.stringify([s.turn, s.hq, s.over, s.ops.map(function (o) { return [o.id, o.hp, o.pos]; }), s.units.map(function (u) { return [u.type, u.hp, u.pos]; }), s.bars, s.log.length]);
  var h = 2166136261;
  for (var i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; }
  return h.toString(16);
}
function replay(seed, cmds) {
  var g = new Game(seed);
  cmds.forEach(function (c) { g.do(c); });
  return g.s;
}

// ---- bots (balance + sample raids); policy level sets how sensible the play is ----
function allPlays(s, id) { // every (move, action) the operative can pick
  var plays = [], o = liveOp(s, id);
  if (!o) return plays;
  var start = o.pos.slice();
  reach(s, id).forEach(function (c) {
    var snap = clone(s);
    if (c[0] !== start[0] || c[1] !== start[1]) move(snap, id, c);
    plays.push({ cell: c, act: null });
    var kinds = id === 'hacker' ? ['shot', 'push', 'stun'] : ['shot', 'role'];
    kinds.forEach(function (k) {
      targets(snap, id, k).forEach(function (t) { plays.push({ cell: c, act: { kind: k, cell: t.cell } }); });
    });
  });
  return plays;
}
function scorePlay(s, id, p) {
  var t = clone(s), hp0 = t.ops.reduce(function (a, o) { return a + o.hp; }, 0);
  var en0 = t.units.reduce(function (a, u) { return a + u.hp; }, 0);
  var me = liveOp(t, id), st = me.pos;
  if (p.cell[0] !== st[0] || p.cell[1] !== st[1]) move(t, id, p.cell);
  if (p.act) act(t, id, p.act.kind, p.act.cell);
  var mid = clone(t);
  // preview the corp phase with the other operatives idle (they may still add value)
  endTurnQuiet(mid);
  var hp1 = mid.ops.reduce(function (a, o) { return a + o.hp; }, 0);
  var en1 = t.units.reduce(function (a, u) { return a + u.hp; }, 0);
  var downs = mid.ops.filter(function (o) { return o.down; }).length;
  return 1.5 * (en0 - en1) - 4 * (CFG.HQ - mid.hq) - 1.5 * (hp0 - hp1) - 3 * downs
    + (mid.over === 'lost' ? -50 : 0) - 0.05 * minSpotDist(t, me.pos);
}
function endTurnQuiet(s) { var turn = s.turn; endTurn(s); s.turn = turn; }
function minSpotDist(s, pos) { var m = 99; CFG.SPOTS.forEach(function (sp) { m = Math.min(m, man(pos, sp)); }); return m; }

/** level: 'expert' greedy; 'sensible' greedy with misplays; 'careless' near-random. */
function botTurn(g, level, rng) {
  CFG.ORDER.forEach(function (id) {
    if (g.s.over || !liveOp(g.s, id)) return;
    var plays = allPlays(g.s, id), pick;
    if (!plays.length) return;
    if (level === 'careless') {
      pick = plays[Math.floor(rng() * plays.length)];
    } else {
      var sc = plays.map(function (p) { return { p: p, v: scorePlay(g.s, id, p) + rng() * 0.01 }; });
      sc.sort(function (a, b) { return b.v - a.v; });
      var k = 0;
      if (level === 'sensible' && rng() < SENS_MISS) k = Math.min(sc.length - 1, 1 + Math.floor(rng() * SENS_TOPK));
      pick = sc[k].p;
    }
    var o = liveOp(g.s, id);
    if (pick.cell[0] !== o.pos[0] || pick.cell[1] !== o.pos[1]) g.do({ c: 'move', op: id, cell: pick.cell });
    if (pick.act) g.do({ c: 'act', op: id, kind: pick.act.kind, cell: pick.act.cell });
  });
  g.do({ c: 'end' });
}
var SENS_MISS = 0.35, SENS_TOPK = 6;
function setSensible(miss, topk) { SENS_MISS = miss; SENS_TOPK = topk; }
function playBot(seed, level, rngSeed) {
  var g = new Game(seed), st = { rng: rngSeed >>> 0 };
  var r = function () { return rnd(st); };
  var guard = 0;
  while (!g.s.over && guard++ < 20) botTurn(g, level, r);
  return g;
}

var API = { CFG: CFG, Game: Game, newState: newState, reach: reach, targets: targets, move: move, act: act, endTurn: endTurn,
  hash: hash, replay: replay, playBot: playBot, setSensible: setSensible, liveOp: liveOp, unitAt: unitAt, opAt: opAt, barAt: barAt,
  spotAt: spotAt, isWall: isWall, pushPreview: pushPreview, DIRS: DIRS, entryCells: entryCells };
if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.TacSim = API;
})(typeof window !== 'undefined' ? window : this);
