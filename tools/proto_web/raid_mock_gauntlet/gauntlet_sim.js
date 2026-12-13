// Mock F: Gauntlet (Loop Hero). Pure deterministic sim (no DOM, no Math.random; seeded LCG for the deal). Works in node and in the page (global GA).
(function (root) {
  'use strict';
  var INTEL_START = 8, PULL = 2, PLAYS = 3, MAX_T = 120, NWAVES = 3, MEND = 2, ROWS = 4, COLS = 6, LEN = ROWS * COLS, END = LEN - 1;
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value (x2)
  function mult(att, def) { if (!att || !def) return 1; return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }
  function counterOf(t) { for (var k in BEATS) if (BEATS[k] === t) return k; return ''; }
  function hitVal(base, m) { return Math.max(1, Math.round(base * m)); }
  function mtxt(m) { return m === 2 ? ' x2 (counter)' : (m === 0.5 ? ' x0.5 (resisted)' : ''); }

  // ---- the route: one fixed snake of 24 street tiles, p0 (corp edge) to p23 (site door) ----
  function pathXY(i) { var r = Math.floor(i / COLS), c = i % COLS; if (r % 2 === 1) c = COLS - 1 - c; return { r: r, c: c, x: 90 + c * 105, y: 52 + r * 117 }; }
  var PATH = []; for (var pi = 0; pi < LEN; pi++) { var q = pathXY(pi); PATH.push(Object.freeze({ id: 'p' + pi, i: pi, r: q.r, c: q.c, x: q.x, y: q.y })); }
  function idxAt(r, c) { var k = r * COLS + (r % 2 === 1 ? COLS - 1 - c : c); return k; }
  // 12 slots beside the route: gap g (below row g) x 3 columns pairs. A slot reaches the route tiles of the rows above and below it.
  var SLOTS = [];
  for (var g = 0; g < ROWS; g++) for (var j = 0; j < 3; j++) {
    var reach = []; [g, g + 1].forEach(function (r) { if (r < ROWS) [2 * j, 2 * j + 1].forEach(function (c) { reach.push(idxAt(r, c)); }); });
    reach.sort(function (a, b) { return a - b; });
    SLOTS.push({ id: 's' + g + j, g: g, j: j, x: 90 + (2 * j + 0.5) * 105, y: 52 + g * 117 + 58, reach: reach, adj: [] });
  }
  SLOTS.forEach(function (a) { SLOTS.forEach(function (b) { if (a !== b && ((a.g === b.g && Math.abs(a.j - b.j) === 1) || (a.j === b.j && Math.abs(a.g - b.g) === 1))) a.adj.push(b.id); }); a.adj.sort(); });
  function slotOf(id) { for (var i = 0; i < SLOTS.length; i++) if (SLOTS[i].id === id) return SLOTS[i]; return null; }
  function pathId(id) { return id && id[0] === 'p' && /^p\d+$/.test(id) ? +id.slice(1) : -1; }

  var TILES = {
    ambush: { name: 'AMBUSH', short: 'AMBUSH', type: 'A', hp: 9, desc: 'ATTACK: 3 dmg to the front unit passing in reach, each tick.' },
    jam: { name: 'JAMMER FIELD', short: 'JAMMER', type: 'S', hp: 6, desc: 'STATUS: stuns the front unit passing in reach for a tick (1 dmg, x2 on DEFEND).' },
    safe: { name: 'SAFEHOUSE', short: 'SAFE', type: 'H', hp: 9, desc: 'HEAL: mends itself and every tile touching it (and barricades in reach), 2 per tick.' },
    cache: { name: 'INTEL CACHE', short: 'CACHE', type: '', hp: 5, desc: 'RISK / REWARD: +3 credits per wave it survives, but the corp sends an extra squad every wave it stands.' },
    barricade: { name: 'BARRICADE', short: 'BARRICADE', type: 'D', hp: 8, desc: 'DEFEND, ON the route: units stop and break it (8 HP). Stays between waves.' }
  };
  var CARDS = { ambush: { name: 'AMBUSH', route: false }, jam: { name: 'JAMMER FIELD', route: false }, safe: { name: 'SAFEHOUSE', route: false }, cache: { name: 'INTEL CACHE', route: false }, barricade: { name: 'BARRICADE', route: true } };
  Object.keys(CARDS).forEach(function (k) { CARDS[k].desc = TILES[k].desc; });
  // Deal: 12 cards over 3 waves, every wave hand has an AMBUSH
  var PILE_REST = ['ambush', 'barricade', 'barricade', 'barricade', 'safe', 'safe', 'jam', 'jam', 'cache'];
  var OPS = { GUNNER: { name: 'GUNNER', type: 'A', blurb: 'Stands on an AMBUSH: +2 damage.' }, SAPPER: { name: 'SAPPER', type: 'D', blurb: 'Stands on any tile or barricade: +4 HP and repairs 2 per tick.' },
    FIXER: { name: 'FIXER', type: 'H', blurb: 'Stands on a SAFEHOUSE: its mending doubles.' }, HACKER: { name: 'HACKER', type: 'S', blurb: 'Stands on a JAMMER FIELD: it stuns 2 units per tick.' } };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  var FORT = 4, BLOCK_HP = 8, CACHE_CR = 3;
  var UNITS = { GRUNT: { type: 'A', hp: 5, dmg: 2 }, SHIELD: { type: 'D', hp: 8, dmg: 1 }, MEDIC: { type: 'H', hp: 5, dmg: 1, heal: 2 }, TECH: { type: 'S', hp: 4, dmg: 2 }, BRUTE: { type: 'A', hp: 10, dmg: 4 } };
  var START = [['s30', 'ambush']]; // the cell's standing tile beside the site door
  var WAVES = [
    [[0, 'GRUNT'], [2, 'GRUNT'], [4, 'SHIELD'], [7, 'GRUNT'], [9, 'GRUNT']],
    [[0, 'GRUNT'], [2, 'TECH'], [4, 'GRUNT'], [6, 'MEDIC'], [8, 'SHIELD'], [10, 'GRUNT'], [12, 'TECH']],
    [[0, 'BRUTE'], [3, 'GRUNT'], [5, 'TECH'], [7, 'MEDIC'], [9, 'GRUNT'], [11, 'SHIELD'], [13, 'BRUTE'], [15, 'GRUNT']]
  ];
  var CACHE_SQUAD = [[1, 'GRUNT'], [3, 'GRUNT']];

  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  function nextRand(s) { s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0; return s.rng; }
  function shuffle(s, arr) { var a = arr.slice(); for (var i = a.length - 1; i > 0; i--) { var j = nextRand(s) % (i + 1), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function log(s, kind, text, extra) { var e = { kind: kind, wave: s.wave + 1, tick: s.tick, text: text }; if (extra) for (var k in extra) e[k] = extra[k]; s.events.push(e); return e; }
  function mkTile(kind) { var t = TILES[kind]; return { kind: kind, type: t.type, hp: t.hp, max: t.hp, fort: false }; }

  function newRaid(seed) {
    var s = { seed: seed | 0, rng: (Math.imul(seed | 0, 2654435761) + 12345) >>> 0, wave: 0, phase: 'plan', intel: INTEL_START, tick: 0, over: false, won: false, tiles: {}, blocks: {}, ops: {},
      hand: [], plays: 0, units: [], pending: [], events: [], nextUid: 1, snaps: [], playLog: [], assignLog: [], killed: 0, lost: 0, credits: 0, hands: [] };
    OP_ORDER.forEach(function (k) { s.ops[k] = { at: null, down: 0 }; });
    START.forEach(function (x) { s.tiles[x[0]] = mkTile(x[1]); });
    var rest = shuffle(s, PILE_REST); for (var w = 0; w < NWAVES; w++) { var h = ['ambush'].concat(rest.slice(w * 3, w * 3 + 3)); s.hands.push(shuffle(s, h)); }
    deal(s); return s;
  }
  function deal(s) { s.hand = s.hands[s.wave].map(function (k) { return { kind: k, used: false }; }); s.plays = 0; s.snaps = []; }

  // ---- cards ----
  function targets(s, hi) {
    var h = s.hand[hi]; if (!h || h.used) return [];
    if (h.kind === 'barricade') { var o = []; for (var i = 1; i < END; i++) if (!s.blocks['p' + i]) o.push('p' + i); return o; }
    return SLOTS.map(function (x) { return x.id; });
  }
  function snapshot(s) { var c = clone(s); c.snaps = []; return c; }
  function restore(s, c) { var sn = s.snaps; Object.keys(s).forEach(function (k) { delete s[k]; }); Object.keys(c).forEach(function (k) { s[k] = c[k]; }); s.snaps = sn; }
  function manned(s, target) { for (var k in s.ops) if (s.ops[k].at === target) return k; return null; }
  function releaseOps(s, target) { for (var k in s.ops) if (s.ops[k].at === target) s.ops[k].at = null; }
  /** Play hand card hi on target t (slot id, or route tile id for a barricade). Returns '' or the reason it was refused. */
  function play(s, hi, t) {
    if (s.phase !== 'plan' || s.over) return 'Not in the planning phase.';
    if (s.plays >= PLAYS) return 'You already played ' + PLAYS + ' cards this wave.';
    var h = s.hand[hi]; if (!h || h.used) return 'That card is already played.';
    if (targets(s, hi).indexOf(t) < 0) return 'Not a legal target for ' + CARDS[h.kind].name + '.';
    s.snaps.push(snapshot(s)); h.used = true; s.plays++;
    if (h.kind === 'barricade') s.blocks[t] = { hp: BLOCK_HP, max: BLOCK_HP, fort: false };
    else { if (s.tiles[t]) { releaseOps(s, "tile:" + t); } s.tiles[t] = mkTile(h.kind); } // replacing an old tile is a swap, not a loss
    s.playLog.push({ wave: s.wave + 1, card: h.kind, target: t }); return '';
  }
  /** Take back the last card of this wave's planning. */
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var c = s.snaps.pop(); restore(s, c); return true; }
  function holder(s, target) { return target.slice(0, 4) === 'tile' ? s.tiles[target.slice(5)] : s.blocks[target.slice(4)]; }
  function legalAssign(s, op) {
    var out = []; if (s.ops[op].down > 0) return out;
    SLOTS.forEach(function (b) { var p = s.tiles[b.id]; if (!p) return; var k = p.kind;
      if ((op === 'SAPPER' && k !== 'cache') || (op === 'GUNNER' && k === 'ambush') || (op === 'FIXER' && k === 'safe') || (op === 'HACKER' && k === 'jam')) out.push('tile:' + b.id); });
    if (op === 'SAPPER') Object.keys(s.blocks).sort().forEach(function (id) { out.push('blk:' + id); });
    return out;
  }
  function unman(s, op) { var o = s.ops[op]; if (o.at && op === 'SAPPER') { var p = holder(s, o.at); if (p && p.fort) { p.fort = false; p.max -= FORT; p.hp = Math.min(p.hp, p.max); } } o.at = null; }
  /** Put operative op on target ('tile:s11' / 'blk:p5') or take it off (null). Returns '' or the reason it was refused. */
  function assign(s, op, target) {
    if (s.phase !== 'plan') return 'Operatives can only be moved between waves.'; var o = s.ops[op]; if (!o) return 'Unknown operative.';
    if (target === null) { unman(s, op); return ''; }
    if (o.down > 0) return op + ' is knocked out for this wave.';
    if (legalAssign(s, op).indexOf(target) < 0) return op + ' cannot stand there. ' + OPS[op].blurb;
    var cur = manned(s, target); if (cur && cur !== op) return 'Already manned by ' + cur + '.';
    unman(s, op); o.at = target; s.assignLog.push({ wave: s.wave + 1, op: op, target: target });
    if (op === 'SAPPER') { var p = holder(s, target); if (p && !p.fort) { p.fort = true; p.max += FORT; p.hp += FORT; } }
    return '';
  }
  function opAtTile(s, id) { return manned(s, 'tile:' + id); }

  // ---- the wave ----
  function waveList(s, w) { var l = WAVES[Math.min(w, NWAVES - 1)].map(function (x) { return { t: x[0], u: x[1] }; }); return l; }
  function cacheCount(s) { var n = 0; for (var k in s.tiles) if (s.tiles[k].kind === 'cache') n++; return n; }
  function incoming(s) { var l = waveList(s, s.wave).map(function (x) { var u = UNITS[x.u]; return { name: x.u, type: u.type, t: x.t, hp: u.hp, extra: false }; });
    for (var i = 0; i < cacheCount(s); i++) CACHE_SQUAD.forEach(function (x) { var u = UNITS[x[1]]; l.push({ name: x[1], type: u.type, t: x[0], hp: u.hp, extra: true }); });
    return l.sort(function (a, b) { return a.t - b.t; }); }
  /** Start the wave: the corp moves in at p0. */
  function startWave(s) {
    if (s.phase !== 'plan' || s.over) return false;
    s.phase = 'run'; s.tick = 0; s.units = []; s.snaps = [];
    s.pending = incoming(s).map(function (x) { return { t: x.t, u: x.name }; });
    var ext = cacheCount(s) * CACHE_SQUAD.length;
    log(s, 'wave', 'WAVE ' + (s.wave + 1) + ' starts: ' + s.pending.length + ' corp units' + (ext ? ' (' + ext + ' of them drawn by your intel cache)' : '') + ', intel ' + s.intel + '/' + INTEL_START + '.'); return true;
  }
  function live(s) { return s.units.filter(function (u) { return !u.dead && !u.gone; }); }
  function inReach(s, reach) { return live(s).filter(function (u) { return reach.indexOf(u.idx) >= 0; }); }
  function front(list) { return list.slice().sort(function (a, b) { return b.idx - a.idx || a.id - b.id; }); }
  function adjTiles(s, b, kinds) { return b.adj.filter(function (a) { var p = s.tiles[a]; return p && kinds.indexOf(p.kind) >= 0; }); }
  function blackoutAt(s, idx) { return SLOTS.some(function (b) { var p = s.tiles[b.id]; return p && p.kind === 'jam' && b.reach.indexOf(idx) >= 0 && adjTiles(s, b, ['safe']).length > 0; }); }
  function killUnit(s, u, by) { u.dead = true; s.killed++; log(s, 'kill', u.name + '#' + u.id + ' is down (' + by + ').', { unit: u.id }); }
  function hurtTile(s, id, dmg) {
    var p = s.tiles[id], b = slotOf(id); if (!p) return; p.hp -= dmg;
    if (p.hp <= 0) { log(s, 'posdown', TILES[p.kind].short + '@' + id + ' is overrun.', { at: id }); var op = opAtTile(s, id);
      if (op) { s.ops[op].at = null; s.ops[op].down = 1; log(s, 'opdown', op + ' is knocked out (back after next wave).'); } delete s.tiles[id]; s.lost++; }
  }
  function killBoxAt(s, b) { // a barricade in this ambush's reach with a unit stopped at it
    return live(s).some(function (u) { return u.blocked && b.reach.indexOf(u.idx) >= 0; });
  }
  function hitUnit(s, b, u, base, bonuses, kind) {
    var m = mult(TILES[kind].type, u.type), tot = base; bonuses.forEach(function (x) { tot += x.v; });
    var dmg = hitVal(tot, m), parts = base + bonuses.map(function (x) { return ' +' + x.v + ' ' + x.why; }).join('');
    u.hp -= dmg; log(s, 'hit', TILES[kind].short + '@' + b.id + ' hits ' + u.name + '#' + u.id + ' (' + TYPE_NAME[u.type] + '): ' + parts + mtxt(m) + ' = ' + dmg, { by: 'tile', at: b.id, unit: u.id, num: dmg });
    if (u.hp <= 0) killUnit(s, u, TILES[kind].short + '@' + b.id);
  }
  function tileAct(s, b) {
    var p = s.tiles[b.id]; if (!p) return; var op = opAtTile(s, b.id), z = front(inReach(s, b.reach));
    if (p.kind === 'ambush') { if (!z.length) return; var bon = []; if (op === 'GUNNER') bon.push({ v: 2, why: 'GUNNER' });
      if (adjTiles(s, b, ['ambush']).length) bon.push({ v: 2, why: 'crossfire' }); if (killBoxAt(s, b)) bon.push({ v: 2, why: 'kill box' });
      var tgt = z.filter(function (u) { return u.blocked; })[0] && bon.some(function (x) { return x.why === 'kill box'; }) ? z.filter(function (u) { return u.blocked; })[0] : z[0];
      hitUnit(s, b, tgt, 3, bon, 'ambush'); }
    else if (p.kind === 'jam') { var n = op === 'HACKER' ? 2 : 1, left = n;
      z.forEach(function (u) { if (left <= 0 || u.dead || u.stun > 0 || u.imm > 0) return; left--; var bo = adjTiles(s, b, ['safe']).length > 0; u.stun = bo ? 2 : 1;
        log(s, 'stun', 'JAMMER@' + b.id + ' stuns ' + u.name + '#' + u.id + (bo ? ' for 2 ticks (blackout)' : ' for 1 tick'), { by: 'tile', at: b.id, unit: u.id }); hitUnit(s, b, u, 1, [], 'jam'); }); }
    else if (p.kind === 'safe') { var amt = op === 'FIXER' ? 4 : 2;
      [b.id].concat(b.adj).forEach(function (id) { var q = s.tiles[id]; if (q && q.hp < q.max) { var h = Math.min(amt, q.max - q.hp); q.hp += h; log(s, 'heal', 'SAFE@' + b.id + ' mends ' + TILES[q.kind].short + '@' + id + ': +' + h, { by: 'tile', at: b.id, num: h }); } });
      b.reach.forEach(function (i) { var bk = s.blocks['p' + i]; if (bk && bk.hp < bk.max) { var h = Math.min(amt, bk.max - bk.hp); bk.hp += h; log(s, 'heal', 'SAFE@' + b.id + ' mends the barricade on p' + i + ': +' + h, { by: 'tile', at: b.id, num: h }); } }); }
    var q2 = s.tiles[b.id]; if (op === 'SAPPER' && q2 && q2.hp < q2.max) { var h2 = Math.min(2, q2.max - q2.hp); q2.hp += h2; log(s, 'heal', 'SAPPER mends ' + TILES[q2.kind].short + '@' + b.id + ': +' + h2, { by: 'tile', at: b.id, num: h2 }); }
  }
  function strike(s, u) { // a unit hits the weakest tile beside the street it stands on (lowest HP, then id)
    if (u.dmg <= 0 || u.dead) return;
    var cand = SLOTS.filter(function (b) { return s.tiles[b.id] && b.reach.indexOf(u.idx) >= 0; }).sort(function (a, b) { return s.tiles[a.id].hp - s.tiles[b.id].hp || (a.id < b.id ? -1 : 1); });
    if (!cand.length) return;
    var b = cand[0], p = s.tiles[b.id], m = mult(u.type, p.type), bo = blackoutAt(s, u.idx), dmg = hitVal(bo ? u.dmg * 0.5 : u.dmg, m);
    log(s, 'hit', u.name + '#' + u.id + ' hits ' + TILES[p.kind].short + '@' + b.id + (p.type ? ' (' + TYPE_NAME[p.type] + ')' : '') + ': ' + u.dmg + (bo ? ' x0.5 (blackout)' : '') + mtxt(m) + ' = ' + dmg, { by: 'unit', unit: u.id, at: b.id, num: dmg });
    hurtTile(s, b.id, dmg);
  }
  function unitAct(s, u) {
    if (u.stun > 0) { u.stun--; if (u.stun === 0) u.imm = 1; return; }
    if (u.imm > 0) u.imm--;
    if (u.heal) { var al = live(s).filter(function (a) { return a !== u && a.hp < a.max && Math.abs(a.idx - u.idx) <= 2; }).sort(function (a, b) { return (a.hp / a.max) - (b.hp / b.max) || a.id - b.id; })[0];
      if (al && !blackoutAt(s, u.idx)) { var h = Math.min(u.heal, al.max - al.hp); al.hp += h; log(s, 'heal', u.name + '#' + u.id + ' mends ' + al.name + '#' + al.id + ': +' + h, { by: 'unit', unit: u.id, num: h }); return; } }
    if (u.idx === END) { u.pull++; if (u.pull >= PULL) { u.gone = true; s.intel = Math.max(0, s.intel - 1); log(s, 'intel', u.name + '#' + u.id + ' finished pulling at the site door and slipped away: intel -1 (' + s.intel + ' left).', { unit: u.id }); return; } strike(s, u); return; }
    var nx = u.idx + 1, blk = s.blocks['p' + nx];
    if (blk && blk.hp > 0) { u.blocked = true; var m = mult(u.type, 'D'), dmg = hitVal(u.dmg, m); blk.hp -= dmg;
      log(s, 'hit', u.name + '#' + u.id + ' hits the barricade on p' + nx + ' (DEFEND): ' + u.dmg + mtxt(m) + ' = ' + dmg + ' (' + Math.max(0, blk.hp) + '/' + blk.max + ' left)', { by: 'unit', unit: u.id, path: 'p' + nx, num: dmg });
      if (blk.hp <= 0) { log(s, 'broke', 'The barricade on p' + nx + ' is broken.', { path: 'p' + nx }); delete s.blocks['p' + nx]; releaseOps(s, 'blk:p' + nx); } return; }
    u.blocked = false; u.idx = nx; strike(s, u);
  }
  /** One tick of the wave: tiles act on units passing them, then units act. */
  function step(s) {
    if (s.phase !== 'run') return; var tk = s.tick;
    s.pending.filter(function (x) { return x.t === tk; }).forEach(function (x) { var t = UNITS[x.u];
      var u = { id: s.nextUid++, name: x.u, type: t.type, hp: t.hp, max: t.hp, dmg: t.dmg, heal: t.heal || 0, idx: 0, stun: 0, imm: 0, pull: 0, blocked: false, dead: false, gone: false };
      s.units.push(u); log(s, 'land', x.u + '#' + u.id + ' (' + TYPE_NAME[u.type] + ') steps onto p0.', { unit: u.id }); });
    s.pending = s.pending.filter(function (x) { return x.t !== tk; });
    SLOTS.forEach(function (b) { tileAct(s, b); });
    for (var k in s.blocks) if (manned(s, 'blk:' + k) === 'SAPPER' && s.blocks[k].hp < s.blocks[k].max) s.blocks[k].hp = Math.min(s.blocks[k].max, s.blocks[k].hp + 2);
    s.units.slice().forEach(function (u) { if (!u.dead && !u.gone) unitAct(s, u); });
    s.tick++;
    if (s.intel <= 0) return endWave(s);
    if (!s.pending.length && !live(s).length) return endWave(s);
    if (s.tick >= MAX_T) { live(s).forEach(function (u) { u.gone = true; }); return endWave(s); }
  }
  function endWave(s) {
    s.phase = 'plan';
    var ca = cacheCount(s); if (ca && s.intel > 0) { s.credits += CACHE_CR * ca; log(s, 'cache', 'Intel cache pays out: +' + (CACHE_CR * ca) + ' credits (' + s.credits + ' total).'); }
    if (s.intel <= 0) { s.over = true; s.won = false; s.phase = 'done'; log(s, 'end', 'THE SITE FALLS: the corp pulled everything.'); return; }
    if (s.wave + 1 >= NWAVES) { s.over = true; s.won = true; s.phase = 'done'; log(s, 'end', 'SITE HELD with ' + s.intel + '/' + INTEL_START + ' intel left.'); s.wave++; return; }
    s.wave++;
    for (var k in s.tiles) { var p = s.tiles[k]; if (p.hp < p.max) p.hp = Math.min(p.max, p.hp + MEND); }
    for (var b in s.blocks) { var q = s.blocks[b]; if (q.hp < q.max) q.hp = Math.min(q.max, q.hp + MEND); }
    OP_ORDER.forEach(function (o) { if (s.ops[o].down > 0) s.ops[o].down--; });
    log(s, 'wave', 'Wave ' + s.wave + ' over. Tiles mend ' + MEND + '. Draw your next hand.'); deal(s);
  }
  /** Start (if needed) and run the current wave to its end. */
  function runWave(s) { if (s.phase === 'plan') startWave(s); var g = 0; while (s.phase === 'run' && g++ < 400) step(s); return s; }
  function covering(s, idx) { return SLOTS.filter(function (b) { return s.tiles[b.id] && b.reach.indexOf(idx) >= 0; }); }
  /** Replay a scripted raid: plays [{wave, card, target}] and assigns [{wave, op, target}]. */
  function playRaid(plays, seed, assigns) {
    var s = newRaid(seed || 1);
    while (!s.over) {
      plays.filter(function (p) { return p.wave === s.wave + 1; }).forEach(function (p) { var i = -1; s.hand.forEach(function (h, k) { if (i < 0 && !h.used && h.kind === p.card) i = k; }); if (i >= 0) play(s, i, p.target); });
      (assigns || []).filter(function (a) { return a.wave === s.wave + 1; }).forEach(function (a) { assign(s, a.op, a.target); });
      runWave(s);
    }
    return s;
  }
  var API = { INTEL_START: INTEL_START, PULL: PULL, PLAYS: PLAYS, NWAVES: NWAVES, MEND: MEND, END: END, LEN: LEN, ROWS: ROWS, COLS: COLS, TYPE_NAME: TYPE_NAME, mult: mult, counterOf: counterOf, PATH: PATH, SLOTS: SLOTS, slotOf: slotOf, pathId: pathId,
    TILES: TILES, CARDS: CARDS, OPS: OPS, OP_ORDER: OP_ORDER, UNITS: UNITS, WAVES: WAVES, FORT: FORT, BLOCK_HP: BLOCK_HP, CACHE_CR: CACHE_CR, newRaid: newRaid, targets: targets, play: play, undo: undo, assign: assign, legalAssign: legalAssign, manned: manned,
    opAtTile: opAtTile, holder: holder, incoming: incoming, startWave: startWave, step: step, runWave: runWave, covering: covering, playRaid: playRaid, clone: clone, adjTiles: adjTiles, killBoxAt: killBoxAt, blackoutAt: blackoutAt, cacheCount: cacheCount, live: live };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.GA = API;
})(typeof window !== 'undefined' ? window : this);
